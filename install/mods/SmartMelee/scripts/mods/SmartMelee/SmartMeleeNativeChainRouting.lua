-- Responsibility: Parser-backed multi-step route discovery, native start witness, input execution and tactical candidate
-- Refactored from SmartMeleeNativeChainSolver_08.lua, source lines 293-577; load order preserved.
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local lifecycle_stat146 = assert(mod._sms._lifecycle_stat146, "SmartMelee lifecycle stats missing")
    local lifecycle_finite146 = assert(mod._sms._lifecycle_finite146, "SmartMelee lifecycle finite missing")
    -- HOTFIX146 CHAIN ACTION PROOF: a bounded source graph is a ROUTE, never an
    -- execution receipt. This planner accepts only parser-backed native edges.
    -- Every successive step must be acknowledged by ActionHandler with a fresh
    -- start_t before another input can be written. No shared player state.
    -- ETAP3: Resolve native parser keys, not action-name substrings. The parser
    -- dictates the physical raw input, including a simultaneous held guard.
    local native_chain_keys146={
        'special_action','special_action_hold','block','start_attack',
        'light_attack','heavy_attack','start_attack_special',
        'light_attack_special','heavy_attack_special','push','push_follow_up',
        'push_follow_up_release','push_follow_up_early_release',
        'special_action_release','block_release','attack_release',
        'special_action_start','special_action_light','special_action_heavy',
        'special_action_push','special_action_execute','block_hold','stab','bash',
    }
    local native_chain_allowed146={
        weapon_extra_pressed=true,weapon_extra_hold=true,weapon_extra_release=true,
        action_one_pressed=true,action_one_hold=true,action_one_release=true,
        action_two_hold=true,action_two_pressed=true,
    }
    local function chain_link_items146(value)
        if type(value)~='table' then return nil,0 end
        if type(value.action_name)=='string' then return value,1 end
        return value,#value
    end
    local function native_parser_step146(template,actions,from,key,link,lookup)
        if type(link)~='table' or type(link.action_name)~='string'
            or type(actions[link.action_name])~='table' then return nil end
        if template.name=='powermaul_p3_m1' and actions[link.action_name].kind=='toggle_special' then
            return nil
        end
        local definition=template.action_inputs and template.action_inputs[key]
        local seq=type(definition)=='table' and definition.input_sequence or nil
        local observed_settings21
        local resolver=mod._sms.action_timing and mod._sms.action_timing.resolve_input_sequence21
        if resolver then seq,observed_settings21=resolver(template,key) end
        if type(seq)~='table' then return nil end
        local a,b=seq[1],seq[2]
        local raw,value,release,min_hold,release_window,guard,multi_release,auto_complete,nested_mode
        -- Native ActionInputParser evaluates nested input_mode="all" as AND,
        -- while nil/"any" uses OR. Default melee setup uses nil; forcesword
        -- uses "all". Writing BOTH false with owned synthetic holds satisfies
        -- either documented mode without releasing manual/Defense inputs.
        -- Never infer aliases, unsupported modes or an unowned release.
        if type(a)=='table' and a.inputs~=nil then
            if key~='push_follow_up_release' or b~=nil or seq[3]~=nil
                or (a.input_mode~=nil and a.input_mode~='all' and a.input_mode~='any')
                or type(a.inputs)~='table' or #a.inputs~=2
                or a.input~=nil or a.input_alias~=nil or a.input_setting~=nil
                or a.hold_input~=nil or a.hold_input_alias~=nil or a.duration~=nil
                or a.condition_func~=nil or a.auto_complete~=nil then return nil end
            local keys={}
            for i=1,2 do
                local item=a.inputs[i]
                if type(item)~='table' or type(item.input)~='string'
                    or item.value~=false or not native_chain_allowed146[item.input]
                    or item.input_alias~=nil or item.input_setting~=nil
                    or item.hold_input~=nil or item.condition_func~=nil
                    or (lookup and not lookup[item.input]) or keys[item.input] then
                    return nil
                end
                keys[item.input]=true
            end
            if not keys.action_one_hold or not keys.action_two_hold then return nil end
            local w=a.time_window
            if w~=nil and (type(w)~='number' or w~=w or w<0
                or (w~=math.huge and not lifecycle_finite146(w))) then return nil end
            raw=a.inputs[1].input;value=false;release=false;min_hold=0;multi_release=true
            nested_mode=a.input_mode=='all' and 'all' or 'any'
        else
            if type(a)~='table' or type(a.input)~='string'
                or not native_chain_allowed146[a.input] or type(a.value)~='boolean'
                or a.condition_func~=nil or a.input_setting~=nil
                or a.input_alias~=nil or a.hold_input_alias~=nil
                or (lookup and not lookup[a.input]) then return nil end
            raw=a.input;value=a.value;release=b~=nil
            guard=type(a.hold_input)=='string' and a.hold_input or nil
            if a.hold_input~=nil and not guard then return nil end
            if guard and guard~=raw and guard~='action_two_hold' then return nil end
            if guard and (not native_chain_allowed146[guard]
                or (lookup and not lookup[guard])) then return nil end
            if b~=nil then
                if type(b)~='table' or b.input~=a.input
                    or a.value~=true or b.value~=false or seq[3]~=nil
                    or b.input_alias~=nil or b.hold_input_alias~=nil or b.duration~=nil
                    or b.inputs~=nil or b.condition_func~=nil or b.input_setting~=nil then return nil end
                if lookup and not lookup[b.input] then return nil end
                if b.hold_input and b.hold_input~=guard and b.hold_input~=a.input then
                    return nil -- cannot prove a second simultaneous hold
                end
            end
            local duration=tonumber(a.duration) or 0
            if not lifecycle_finite146(duration) or duration<0 or duration>1.5 then return nil end
            min_hold=0
            if b then
                local timing=mod._sms.action_timing
                local observed=timing and timing.native_input_duration146
                    and timing.native_input_duration146(template,key,a.input)
                if not lifecycle_finite146(observed) or observed<0 or observed>1.5 then
                    return nil
                end
                min_hold=math.max(observed,_fixed_step()*1.1)
            elseif a.value==true then
                min_hold=duration
            end
            -- Native ActionInputParser opens the release time_window AFTER the
            -- first duration. auto_complete can start the target natively
            -- before SmartMelee writes an explicit synthetic release.
            if b and b.time_window~=nil then
                local w=tonumber(b.time_window)
                if not w or w~=w or w<0 or (w~=math.huge and not lifecycle_finite146(w)) then
                    return nil
                end
                if w~=math.huge then release_window=w end
            end
            auto_complete=b and b.auto_complete==true or nil
        end
        local req=link.running_action_state_requirement
        if req~=nil and type(req)~='table' then return nil end
        local native_min=tonumber(link.start_time) or 0
        if not lifecycle_finite146(native_min) or native_min<0 then return nil end
        return {from=from,to=link.action_name,key=key,raw=raw,value=value,
            release=release,minimum_hold=min_hold,release_window=release_window,
            native_min=native_min,multi_release=multi_release,
            nested_mode=nested_mode,auto_complete=auto_complete,
            guard_raw=guard and guard~=raw and guard or nil,
            state_requirement=req,native_link=link,observed_settings21=observed_settings21}
    end
    local route_trace146={}
    local route_trace_serial146=0
    local function live_diagnostics_enabled_next4()
        -- DMF setting belongs ONLY to SmartMelee, never to Core or SmartAiming.
        -- Older archives may not provide mod:get: diagnostics then stay OFF.
        local feature=type(get_mod)=='function' and get_mod('SmartMelee') or nil
        if not feature or type(feature.get)~='function' then return false end
        local ok,enabled=pcall(feature.get,feature,'smart_melee_next4_live_diagnostics')
        return ok and enabled==true
    end
    local live_trace_counts_next4={captured=0,logged=0,evicted=0,stages21={}}
    local function late_bins_r11() return {n=0,on_frame=0,le100=0,gt100=0,sum=0,max=0} end
    local pipeline_r3={stages={},rejections={},cancels={},reason_count=0,late_r11=late_bins_r11()}
    function mod._sms.reset_pipeline_r3()
        pipeline_r3={stages={},rejections={},cancels={},reason_count=0,late_r11=late_bins_r11()}
    end
    -- R11 13: time between the native opening of a chain transition (chain
    -- window, and for a release also the parser's minimum hold) and our
    -- transition write. Up to one fixed frame is native-bound; more is time
    -- the program left unused. Once per route step; idle roots excluded.
    function mod._sms.note_chain_late_r11(tx,ws,step,fixed_t)
        local timing=mod._sms.action_timing
        if type(tx)~='table' or type(ws)~='table' or type(step)~='table' or not timing
            or not timing.chain_due_r11 or tx.late_r11_step==tx.step then return end
        tx.late_r11_step=tx.step
        local start,at=tonumber(ws.action_start_t),tonumber(fixed_t)
        local due=timing.chain_due_r11(ws,step.native_link,step.raw)
        if not start or not at or not due then return end
        local open=start+due
        local hold_at,hold_min=tonumber(tx.hold_started_fixed21),tonumber(step.minimum_hold)
        if step.release and hold_at and hold_min then open=math.max(open,hold_at+hold_min) end
        local late=math.max(0,at-open)
        if late~=late or late>3 then return end
        local bins=pipeline_r3.late_r11
        local frame=type(_fixed_step)=='function' and tonumber(_fixed_step()) or 1/30
        bins.n=bins.n+1;bins.sum=bins.sum+late
        if late>bins.max then bins.max=late end
        if late<=frame+1e-4 then bins.on_frame=bins.on_frame+1
        elseif late<=.1 then bins.le100=bins.le100+1
        else bins.gt100=bins.gt100+1 end
    end
    local function bump_r3(t,key) t[key]=(t[key] or 0)+1 end
    function mod._sms.pipeline_cancel_r3(reason)
        bump_r3(pipeline_r3.cancels,reason or 'unspecified')
    end
    function mod._sms.pipeline_summary_r3()
        return pipeline_r3
    end
    local target_fields22={'decision_id22','plan_generation22','source_generation22',
        'source_at22','source_domain22','epoch22','clock_generation22','source_action22',
        'source_start_t22','source_context_id22','selected_action22','geometry22','needs_turn22',
        'turn_yaw22','native_reach22','offensive_value22','value_kind22','candidate_count22',
        'reticle_distance22','target_distance22','target_id22','target_breed22','target_stage22','actual_yaw22',
        'target_angle22','los22','first_surface22','previous_target_id22','manual_override22','defense_veto22','source_kind22'}
    function mod._sms.copy_target_proof_next22(destination,source)
        if not destination or not source then return end
        for i=1,#target_fields22 do local key=target_fields22[i];destination[key]=source[key] end
        if source.unit then
            destination.target_id22=tostring(source.unit)
            destination.target_breed22=source.name or 'UNKNOWN'
            destination.target_distance22=source.distance
            destination.target_angle22=source.error
        end
    end
    local function trace_native_chain146(stage,tx,ws,now,step,reason,contacts,kills)
        if not tx then return end
        bump_r3(pipeline_r3.stages,stage)
        if stage=='UNMATCHED' or stage=='INPUT_REJECTED' or stage=='CANCELLED' then
            local key=type(reason)=='string' and reason or 'UNKNOWN'
            -- Limit storage and exclude arbitrary messages from console summaries.
            if #key>80 or not key:match('^[%w_%-]+$') then key='OTHER' end
            if not pipeline_r3.rejections[key] and key~='OTHER' then
                if pipeline_r3.reason_count>=24 then key='OTHER'
                else pipeline_r3.reason_count=pipeline_r3.reason_count+1 end
            end
            bump_r3(pipeline_r3.rejections,key)
        end
        local automatic=tx.input_source23=='melee_trigger' or tx.trigger_owned==true
        local canonical=({AUTO_REQUESTED='AUTO_REQUESTED',AUTO_INPUT_ACCEPTED='AUTO_INPUT_ACCEPTED',
            AUTO_NATIVE_STARTED='AUTO_NATIVE_STARTED',MANUAL_NATIVE_STARTED='MANUAL_NATIVE_STARTED',
            CONTACT_OBSERVED='CONTACT_OBSERVED',DAMAGE_ATTRIBUTED='DAMAGE_ATTRIBUTED',
            UNMATCHED='UNMATCHED',UNKNOWN='UNKNOWN'})[stage]
        if not canonical then
            if stage=='CONTACT' then canonical='CONTACT_OBSERVED'
            elseif stage=='INPUT_REJECTED' then canonical='UNMATCHED'
            elseif automatic and stage=='INPUT_REQUESTED' then canonical='AUTO_REQUESTED'
            elseif automatic and (stage=='INPUT_SENT' or stage=='INPUT_WRITTEN' or stage=='HOLD_STARTED') then canonical='AUTO_INPUT_ACCEPTED'
            elseif automatic and (stage=='NATIVE_START' or stage=='NATIVE_ACTION_STARTED') then canonical='AUTO_NATIVE_STARTED'
            else canonical='UNKNOWN' end
        end
        local event={event_id=tx.event_id,stage=stage,t=now,
            stage21=canonical,request_id21=tx.request_id21 or 'UNKNOWN',time_domain21='main',
            planned_action21=tx.planned_action21 or tx.action or tx.goal or 'UNKNOWN',
            planned_kind21=tx.planned_kind21 or 'UNKNOWN',
            accepted_action21=tx.accepted_action21 or 'UNKNOWN',
            accepted_phase21=tx.accepted_phase21 or 'UNKNOWN',accepted_sequence21=tx.accepted_sequence21,
            observed_action21=tx.observed_action21 or 'UNKNOWN',observed_kind21=tx.observed_kind21 or 'UNKNOWN',
            correlation21=tx.correlation21 or 'UNKNOWN',
            damage21=tx.damage21,damage_provenance21=tx.damage_provenance21,
            template=tx.template_name or tx.template or 'UNKNOWN',route_origin=tx.route_origin,
            target_breed='UNKNOWN', -- no target-specific contact proof
            action=step and step.to or tx.goal,
            before_action=ws and ws.action_name or 'UNKNOWN',
            parser_key=step and step.key or tx.native_parser_key_next14 or 'UNKNOWN',
            parser_raw=step and step.raw or tx.raw or 'UNKNOWN',
            owner=automatic and 'SmartMelee/CoreInputCache' or tx.manual_witness21 and 'PHYSICAL_LMB_WITNESSED' or 'UNKNOWN',
            native_start_t=tx.observed_native_start21 or (stage=='NATIVE_ACTION_STARTED' and tx.last_native_start) or 'UNKNOWN',
            native_time_domain21='fixed',
            reason=reason or '-',observed_steps=tx.observed or 0,
            evidence=stage=='INPUT_ACCEPTED' and 'ACTION_HANDLER_ADMISSION_ONLY'
                or stage=='INPUT_REQUESTED' and 'REQUEST_NOT_YET_WRITTEN'
                or (stage=='HOLD_STARTED' or stage=='INPUT_WRITTEN') and 'CORE_INPUT_CACHE_WRITE_NOT_NATIVE_START'
                or stage=='NATIVE_ACTION_STARTED' and 'ACTION_HANDLER_START_OBSERVED'
                or stage=='NATIVE_START' and 'NATIVE_LOCAL_SWEEP_START'
                or canonical=='AUTO_REQUESTED' and 'REQUEST_NOT_YET_WRITTEN'
                or canonical=='AUTO_INPUT_ACCEPTED' and 'CORE_INPUT_CACHE_WRITE_NOT_NATIVE_START'
                or canonical=='MANUAL_NATIVE_STARTED' and 'PHYSICAL_WITNESS_AND_NATIVE_IDENTITY'
                or canonical=='DAMAGE_ATTRIBUTED' and 'LOCAL_NATIVE_REPORT_NOT_SERVER_CONFIRMATION'
                or canonical=='CONTACT_OBSERVED' and 'LOCAL_SWEEP_ANY_TARGET'
                or 'UNKNOWN',
            contact=contacts and 'LOCAL_SWEEP_ANY_TARGET' or 'UNKNOWN',
            contacts=contacts,kills=kills,effect='UNKNOWN'}
        event.observed_contact_target22='UNKNOWN'
        for i=1,#target_fields22 do local key=target_fields22[i];event[key]=tx[key] end
        if tx.target_stage22 then event.evidence='SOURCE_GEOMETRY_PROPOSAL_NOT_NATIVE_CONTACT' end
        -- Existing bounded route history remains readable without enabling the
        -- expensive console log. No per-frame diagnostics or user IDs.
        route_trace146[#route_trace146+1]=event
        live_trace_counts_next4.captured=live_trace_counts_next4.captured+1
        local counts=live_trace_counts_next4.stages21
        counts[canonical]=(counts[canonical] or 0)+1
        if #route_trace146>48 then
            table.remove(route_trace146,1)
            live_trace_counts_next4.evicted=live_trace_counts_next4.evicted+1
        end
        -- NEXT4 changes the formerly unconditional route console spam into
        -- explicit opt-in. No new hooks or game-state mutations are installed.
        if live_diagnostics_enabled_next4() and type(mod.info)=='function' then
            live_trace_counts_next4.logged=live_trace_counts_next4.logged+1
            mod:info('SMARTMELEE_NEXT22 event_id=%s stage=%s template=%s action=%s parser=%s raw=%s owner=%s native_start=%s reason=%s evidence=%s contact=%s effect=UNKNOWN request_id=%s stage21=%s planned_kind=%s observed_kind=%s decision_id=%s plan_generation=%s source_generation=%s source_main=%s epoch=%s geometry=%s selected_action=%s native_reach=%s target_distance=%s reticle_distance=%s needs_turn=%s actual_yaw=%s candidate_count=%s proposed_target=%s previous_target=%s target_angle=%s los=%s first_surface=%s manual_override=%s defense_veto=%s observed_contact_target=UNKNOWN',
                tostring(event.event_id),tostring(stage),tostring(event.template),
                tostring(event.action),tostring(event.parser_key),tostring(event.parser_raw),
                tostring(event.owner),tostring(event.native_start_t),tostring(event.reason),
                tostring(event.evidence),tostring(event.contact),tostring(event.request_id21),
                tostring(canonical),tostring(event.planned_kind21),tostring(event.observed_kind21),
                tostring(event.decision_id22 or 'UNKNOWN'),tostring(event.plan_generation22 or 'UNKNOWN'),
                tostring(event.source_generation22 or 'UNKNOWN'),tostring(event.source_at22 or 'UNKNOWN'),
                tostring(event.epoch22 or 'UNKNOWN'),tostring(event.geometry22 or 'UNKNOWN'),
                tostring(event.selected_action22 or 'UNKNOWN'),tostring(event.native_reach22 or 'UNKNOWN'),
                tostring(event.target_distance22 or 'UNKNOWN'),tostring(event.reticle_distance22 or 'UNKNOWN'),
                tostring(event.needs_turn22),tostring(event.actual_yaw22 or 'UNKNOWN'),
                tostring(event.candidate_count22 or 'UNKNOWN'),tostring(event.target_id22 or 'UNKNOWN'),
                tostring(event.previous_target_id22 or 'UNKNOWN'),tostring(event.target_angle22 or 'UNKNOWN'),
                tostring(event.los22 or 'UNKNOWN'),tostring(event.first_surface22),
                tostring(event.manual_override22 or 'UNKNOWN'),tostring(event.defense_veto22 or 'UNKNOWN'))
        end
    end
    mod._sms.trace_swing146=trace_native_chain146
    local target_events22={}
    function mod._sms.target_event_next22(stage,status,ws,now,reason,actual_yaw)
        if not status or not status.decision_id22 then return end
        stage=({MELEE_NO_TURN_NEEDED='NO_TURN',MELEE_TURN_REQUESTED='TURN_REQUESTED'})[stage] or stage
        if not ({SELECTED=true,NO_TURN=true,TURN_REQUESTED=true,VETOED=true,PREINPUT_VALIDATED=true})[stage] then return end
        local key=table.concat({tostring(status.decision_id22),tostring(status.selected_action22),
            tostring(status.geometry22),tostring(status.epoch22),tostring(reason or '-')},'|')
        local old=target_events22[stage]
        -- Five fixed slots; repeated sensor generations of the same decision
        -- do not flood the ring. Actual turn steps are sampled at most 4/s.
        if old and old.key==key and (stage~='TURN_REQUESTED' or not lifecycle_finite146(now)
            or (now>=old.at and now-old.at<.25)) then return end
        target_events22[stage]={key=key,at=lifecycle_finite146(now) and now or 0}
        local event={template_name=ws and ws.template_name or 'UNKNOWN',route_origin='primary_target_proposal'}
        mod._sms.copy_target_proof_next22(event,status)
        event.target_stage22=stage
        event.actual_yaw22=lifecycle_finite146(actual_yaw) and actual_yaw or 'UNKNOWN'
        local why=tostring(reason or '')
        event.manual_override22=(why:find('manual',1,true)~=nil) and true or 'UNKNOWN'
        event.defense_veto22=(why:find('defense',1,true)~=nil) and true or 'UNKNOWN'
        trace_native_chain146('TARGET_'..stage,event,ws,now,nil,reason)
    end
    local function swing_outcome(tx,t,step,hits,kills)
        if not lifecycle_finite146(hits) or hits<1 or hits>255 or hits%1~=0 then return end
        trace_native_chain146('CONTACT',tx,nil,t,step,'ActionSweep local contacts',hits)
        if lifecycle_finite146(kills) and kills>=1 and kills<=hits and kills%1==0 then
            -- A local ActionSweep return value is not authoritative evidence
            -- of per-victim server HP/damage. Preserve the count, not a false
            -- SERVER_EFFECT acknowledgement.
            trace_native_chain146('LOCAL_SWEEP_KILL_COUNT',tx,nil,t,step,
                'local sweep kill count; server effect UNKNOWN',hits,kills)
        end
    end
    mod._sms.swing_outcome146=swing_outcome
    -- The Core-owned ActionSweep hook supplies the exact local sweep instance,
    -- equipped template and native action generation. A count has no victim ID.
    function mod._sms.route_contact146(tx,action,start_t,context_id,hits,t,kills)
        if tx~=mod._smart_melee_chain_tx146 or tx.phase~='RECOVERY' or tx.contact_seen
            or tx.goal~=action or tx.last_native_start~=start_t or tx.context_id~=context_id
            or not lifecycle_finite146(hits) or hits<1 or hits>255 or hits%1~=0 then return end
        tx.contact_seen=true
        swing_outcome(tx,t,tx.path[#tx.path],hits,kills)
    end
    function mod._sms.native_chain_recent_events146()
        local result={}
        for i=1,#route_trace146 do
            local item={}
            for key,value in pairs(route_trace146[i]) do item[key]=value end
            result[i]=item
        end
        return result
    end
    function mod._sms.next4_live_diagnostics()
        local copied=mod._sms.native_chain_recent_events146()
        return {build='SMARTMELEE_NEXT4',enabled=live_diagnostics_enabled_next4(),
            capacity=48,captured=live_trace_counts_next4.captured,
            evicted=live_trace_counts_next4.evicted,
            logged=live_trace_counts_next4.logged,
            stages21=live_trace_counts_next4.stages21,
            event_scope='LOCAL_ROUTE_OR_SWEEP_ONLY',
            actionhandler='ONLY_ON_POSITIVE_NATIVE_ADMISSION',
            native_runtime='ONLY_WITH_NATIVE_ACTION_START_OBSERVED',
            contact='LOCAL_SWEEP_ANY_TARGET_OR_UNKNOWN',
            server_effect='UNKNOWN',events=copied}
    end
    local route_totals146={searches=0,truncated_searches=0,max_visited=0}
    local route_last146={visited=0,inspected=0,parsed=0,truncated=false,reason='not-run'}
    function mod._sms.native_route_diagnostics146()
        return {visited=route_last146.visited,inspected=route_last146.inspected,
            parsed=route_last146.parsed,truncated=route_last146.truncated,
            reason=route_last146.reason,found=route_last146.found,
            searches=route_totals146.searches,truncated_searches=route_totals146.truncated_searches,
            max_visited=route_totals146.max_visited}
    end
    -- Scan every valid edge of the reachable native action graph, once per
    -- tactical decision. There is no first-N pairs() or arbitrary first-16
    -- siblings. The explicit CPU emergency ceilings are reported as TRUNCATED,
    -- never misreported as proof that a legal path does not exist.
    -- Ordered marks use the same decision-local scalar setup and fixed-time
    -- resolver as the primary and fallback planners. The route BFS ends at
    -- its first projected sweep; the existing melee engine owns later hits.
    -- An unknown transition never becomes a parser-backed executable path.
    local function ordered_route_step27(actions,ctx,state,edge)
        local target=actions[edge.to]
        if type(target)~='table' or type(state)~='table' then return nil end
        local kind=edge.key=='light_attack' and 'light' or edge.key=='heavy_attack' and 'heavy'
            or edge.key=='push_follow_up' and 'push_follow_up' or 'special'
        local graph_edge={source_action=edge.from,action_name=edge.to,chain_key=edge.key,
            entry=edge.native_link,kind=kind}
        if target.kind=='sweep' then
            local value=mod._sms.phase_root_route23(actions,graph_edge,nil,ctx,state)
            if value then return {terminal=true,value=value} end
            return nil
        end
        local next_state=mod._sms.ordered_setup_state27(actions,ctx,state,graph_edge)
        if not next_state then return nil end
        return {state=next_state}
    end
    local function route_state_key27(state)
        return mod._sms.route_state_key27(state)
    end
    local function route_owned_releases_next4(path)
        local owned={}
        for i=1,#path do
            local step=path[i]
            if step.multi_release then
                if not owned.action_one_hold or not owned.action_two_hold then return false end
                owned.action_one_hold=nil;owned.action_two_hold=nil
            elseif step.release then
                -- The executor acquires and releases its own HOLD within this step.
                if step.guard_raw then owned[step.guard_raw]=true end
            elseif step.value==false then
                if not owned[step.raw] then return false end
                owned[step.raw]=nil
            else
                if step.guard_raw then owned[step.guard_raw]=true end
                if step.value==true and (step.raw=='action_one_hold'
                    or step.raw=='action_two_hold' or step.raw=='weapon_extra_hold') then
                    owned[step.raw]=true
                end
            end
        end
        return true
    end
    local function native_route_search146(ws,lookup,max_steps,goal,require_special,stop18,ctx27)
        local template=ws and ws.template
        local actions=template and template.actions
        local from=ws and ws.action_name
        if type(actions)~='table' or type(template.action_inputs)~='table'
            or type(from)~='string' or type(actions[from])~='table'
            or (goal and type(actions[goal])~='table') then
            return nil,'unknown-native-root'
        end
        local limit=math.max(1,math.min(5,tonumber(max_steps) or 4))
        -- NEXT4: a source action can be reached both through ordinary attacks
        -- and after a native activation. Deduplicating by action NAME alone
        -- wrongly discards the special lane even when it has different input
        -- history. Keep two bounded graph states only for special route search.
        local ordered=type(mod._sms.ordered_mark27)=='function' and mod._sms.ordered_mark27(template.name)
        local projected
        if ordered then
            if not ctx27 or not ctx27.ordered_native27 or ctx27.weapon_template~=template or ctx27.root_action~=from
                or not ctx27.fixed_identity25 or not ctx27._planner_budget45 then return nil,'ordered-context-unknown' end
            projected={node=from,path={},elapsed=0,prev_hit_delay=0,contact_slot24=ctx27.contact_slot24,
                powered=ctx27.runtime_special_active,special_expiry=ctx27.hammer146 and ctx27.hammer146.expires}
        end
        local queue={{name=from,path={},has_special=false,projected=projected}}
        local head=1
        local root_key=require_special and (from..'|0') or from
        if ordered then root_key=root_key..'|'..route_state_key27(projected) end
        local visited={[root_key]=true}
        local routes={}
        local node_budget=2048
        local edge_budget=8192
        local info={visited=0,inspected=0,parsed=0,truncated=false,found=false}
        local found
        local player_ctx=ws.action and _local_player_ctx_raw()
        local timing=mod._sms.action_timing
        if not player_ctx or type(timing)~='table' or type(timing.fixed_time)~='function'
            or type(timing.native_admission146)~='function' then return nil,'native-route-context-unknown' end
        local fixed_t=timing.fixed_time(ws,_now())
        if type(fixed_t)~='number' then return nil,'native-route-clock-unknown' end
        while head<=#queue do
            if stop18 and stop18() then return nil,"shared-budget-deferred" end
            if info.visited>=node_budget or info.inspected>=edge_budget then
                info.truncated=true;break
            end
            local node=queue[head];head=head+1
            info.visited=info.visited+1
            if #node.path<limit then
                local links=actions[node.name] and actions[node.name].allowed_chain_actions
                if type(links)=='table' then
                    for k=1,#native_chain_keys146 do
                        local key=native_chain_keys146[k]
                        local entries,count=chain_link_items146(links[key])
                        for n=1,count do
                            if stop18 and stop18() then return nil,"shared-budget-deferred" end
                            if info.inspected>=edge_budget then info.truncated=true;break end
                            local item=entries.action_name and entries or entries[n]
                            info.inspected=info.inspected+1
                            local edge=native_parser_step146(template,actions,node.name,key,item,lookup)
                            -- Only the initial node has a currently observable native branch.
                            -- Future branches are revalidated at the time of their input.
                            if edge and #node.path==0 then
                                local legal=timing.native_admission146(ws,player_ctx,key,edge.to,fixed_t,edge.raw)
                                if legal~=true then edge=nil end -- current live admission only at first step
                            end
                            local projection
                            if edge and ordered then
                                projection=ordered_route_step27(actions,ctx27,node.projected,edge)
                                if not projection then edge=nil
                                elseif projection.terminal then edge.ordered_value27=projection.value end
                            end
                            if edge then
                                info.parsed=info.parsed+1
                                -- Normal graph searches must not pay for the
                                -- extra special-history state on every edge.
                                local has_special=require_special and
                                    (node.has_special or key=='special_action'
                                        or key=='special_action_hold'
                                        or key=='start_attack_special'
                                        or key=='light_attack_special'
                                        or key=='heavy_attack_special'
                                        or key=='special_action_release') or false
                                local seen_key=require_special
                                    and (edge.to..(has_special and '|1' or '|0')) or edge.to
                                if ordered then seen_key=seen_key..'|'..route_state_key27(projection.state) end
                                -- A release without an acquired hold cannot
                                -- claim a goal ahead of a legal hold+release
                                -- to the same action (two-handed chain sword).
                                local eligible=true
                                if require_special and has_special and (edge.value==false or edge.multi_release) then
                                    local test={}
                                    for j=1,#node.path do test[j]=node.path[j] end
                                    test[#test+1]=edge
                                    eligible=route_owned_releases_next4(test)
                                end
                                if eligible and ((edge.to==goal and (not require_special or has_special))
                                    or ordered and projection.terminal or not visited[seen_key]) then
                                    local path={}
                                    for j=1,#node.path do path[j]=node.path[j] end
                                    path[#path+1]=edge
                                    if not require_special or has_special then
                                        -- For selected ordered routes, compare only phase-qualified
                                        -- final sweeps, retaining the best of distinct setup paths.
                                        local old=routes[edge.to]
                                        local a=edge.ordered_value27
                                        local b=old and old[#old].ordered_value27
                                        if not ordered or not old or a and (not b or
                                            a.projected_lethal and (not b.projected_lethal or a.projected_lethal<b.projected_lethal)
                                            or not a.projected_lethal and not b.projected_lethal and a.value>b.value) then
                                            routes[edge.to]=path
                                        end
                                        if edge.to==goal then found=path;break end
                                    end
                                    if not visited[seen_key] and (not ordered or projection.state) then
                                        visited[seen_key]=true
                                        queue[#queue+1]={name=edge.to,path=path,
                                            has_special=has_special,projected=projection and projection.state}
                                    end
                                end
                            end
                        end
                        if found or info.truncated then break end
                    end
                end
            end
            if found or info.truncated then break end
        end
        info.found=found~=nil or (not goal and next(routes)~=nil)
        info.reason=info.truncated and 'route-search-budget-truncated'
            or info.found and 'source-parser-route'
            or 'no-parser-route'
        route_last146=info
        route_totals146.searches=route_totals146.searches+1
        route_totals146.max_visited=math.max(route_totals146.max_visited,info.visited)
        if info.truncated then route_totals146.truncated_searches=route_totals146.truncated_searches+1 end
        if goal then return found,info.reason end
        return routes,info.reason
    end
    function mod._sms.native_chain_route146(ws,goal,lookup,max_steps,ctx27)
        return native_route_search146(ws,lookup,max_steps,goal,nil,nil,ctx27)
    end
    function mod._sms.native_chain_special_routes_next4(ws,lookup,max_steps,stop18,ctx27)
        return native_route_search146(ws,lookup,max_steps,nil,true,stop18,ctx27)
    end
    -- NEXT3: when Core's canonical cache setter rejects one of a two-key
    -- push-followup releases, cancellation is NOT proof that both owned keys
    -- are already false. Keep a narrowly leased cleanup request and retry
    -- only through the same Core InputService callback on a subsequent frame.
    -- Never synthesize a release for a human/Defense-owned hold.
    local function owned_channel_taken146(raw)
        if raw=='action_one_hold' and mod._physical_lmb_held==true then return true end
        if raw=='action_two_hold' and (mod._physical_rmb_held==true
            or mod._auto_block_required==true or now<(mod._input_veto_until or 0)) then return true end
        return false
    end
    function mod._sms.flush_owned_native_releases146(ws,now,lookup,write)
        local lease=mod._smart_melee_native_release_pending146
        if not lease then return false end
        if not ws or ws.slot~=lease.slot or ws.template~=lease.template_ref
            or ws.template_name~=lease.template_name
            or (mod._intent_epoch or 0)~=lease.epoch then
            -- The new weapon/player owner must never receive the old hold.
            mod._smart_melee_native_release_pending146=nil
            return false
        end
        for raw in pairs(lease.keys) do
            if owned_channel_taken146(raw) then
                lease.keys[raw]=nil -- a physical or Defense owner took priority
            elseif type(lookup)=='table' and lookup[raw] and type(write)=='function'
                and write(raw,false)==true then
                lease.keys[raw]=nil -- ACK only our own successful cache write
            end
        end
        if not next(lease.keys) then
            mod._smart_melee_native_release_pending146=nil
        end
        return true -- reserve this input frame for cleanup, not new offense
    end
    function mod._sms.cancel_native_chain146(reason,ws,now,release)
        local tx=mod._smart_melee_chain_tx146
        if not tx then return end
        local pending={}
        local function owned_release(raw)
            if not raw or owned_channel_taken146(raw) then return end
            if type(release)~='function' or release(raw,false)~=true then
                pending[raw]=true
            end
        end
        owned_release(tx.held_raw)
        if tx.held_guard_raw~=tx.held_raw then
            owned_release(tx.held_guard_raw)
        end
        if next(pending) then
            -- Pending cleanup is tied to this exact weapon and intent epoch.
            -- If release is unavailable here, the canonical callback will
            -- retry before any subsequent SmartMelee offensive input.
            mod._smart_melee_native_release_pending146={
                template_ref=tx.template_ref,template_name=tx.template_name,
                slot=tx.slot,epoch=tx.epoch,keys=pending}
        end
        local handoff=reason=='native-continuation-admitted18'
        trace_native_chain146(handoff and 'RECOVERY_HANDOFF' or 'CANCELLED',tx,ws,now or tx.last_seen_t or tx.started_at,
            tx.path and tx.path[math.min(tx.step or 1,#tx.path)],reason)
        local stage=handoff and 'CHAIN_RECOVERY_HANDOFF' or reason=='complete' and 'CHAIN_RECOVERY_OBSERVED'
            or reason=='timeout' and 'CHAIN_TIMEOUT' or 'CHAIN_CANCELLED'
        mod._sms.special_event146(stage,ws,now or tx.last_seen_t or tx.started_at,tx.goal)
        mod._smart_melee_chain_last146={stage=stage,goal=tx.goal,
            event_id=tx.event_id,route_origin=tx.route_origin,
            input_owner='SmartMelee/CoreInputCache',last_native_start=tx.last_native_start,
            template_name=tx.template_name,observed_steps=tx.observed or 0,
            planned_steps=#tx.path,contact=tx.contact_seen and 'LOCAL_SWEEP_ANY_TARGET' or 'UNKNOWN',damage='UNKNOWN',
            reason=reason,observed_at=now or tx.last_seen_t}
        mod._smart_melee_chain_tx146=nil
    end
    -- Only a real native ActionSweep envelope from the equipped template
    -- may authorize an attack. action_reach() is a UI/preview tuning value
    -- and deliberately must never arm a damaging combat transaction.
    function mod._sms.verified_sweep_reach146(ws,action)
        if not ws or type(ws.template)~='table' or type(action)~='table'
            or action.kind~='sweep' then return nil,'not-native-melee-sweep' end
        local source=mod._sms.reach20
        if not source or type(source.action)~='function' then
            return nil,'native-geometry-unavailable'
        end
        local ok,r,why=pcall(source.action,source,action,ws.template)
        if not ok or not lifecycle_finite146(r) or r<=0 then
            return nil,ok and (why or 'unverified-native-reach') or 'native-reach-error'
        end
        return r,'native-sweep-envelope'
    end
    -- R19: SmartAiming's approach lead (a closing target inside the sweep
    -- by its native damage window, at most 1.2 m) is the only reach credit.
    function mod._sms.approach_lead_r19(status)
        local lead=type(status)=='table' and tonumber(status.approach_lead_r19)
        if not lifecycle_finite146(lead) or lead<=0 then return 0 end
        return math.min(1.2,lead)
    end
    function mod._sms.sweep_target146(ws,action,status)
        local reach,why=mod._sms.verified_sweep_reach146(ws,action)
        if not reach then return false,why end
        if not status or not status.unit or status.reachable~=true or status.hard_wall
            or status.structural_los=='HARD_BLOCKED' or HEALTH_ALIVE[status.unit]==false then
            return false,'target-blocked'
        end
        local d=lifecycle_finite146(tonumber(status.distance))
        if not d or d<0 or d-mod._sms.approach_lead_r19(status)>reach then return false,'outside-native-sweep' end
        return true,'native-sweep-envelope'
    end
    -- All route edges must be present in the *currently equipped* weapon's
    -- ActionHandler graph and have a native, parseable input sequence.
    local function admitted_native_route146(ws,path,goal)
        local template=ws.template
        local actions=template and template.actions
        if type(actions)~='table' or type(template.action_inputs)~='table'
            or type(goal)~='string' then return false end
        local from=ws.action_name
        for i=1,#path do
            local step=path[i]
            if type(step)~='table' or step.from~=from
                or type(step.key)~='string' or type(step.to)~='string'
                or type(actions[from])~='table' or type(actions[step.to])~='table' then
                return false
            end
            local chain=actions[from].allowed_chain_actions
            local list,count=chain_link_items146(chain and chain[step.key])
            local accepted=false
            for j=1,count do
                local link=list.action_name and list or list[j]
                local parsed=native_parser_step146(template,actions,from,step.key,link,nil)
                if parsed and parsed.to==step.to and parsed.raw==step.raw
                    and parsed.value==step.value and parsed.release==step.release
                    and parsed.multi_release==step.multi_release
                    and parsed.auto_complete==step.auto_complete
                    and parsed.minimum_hold==step.minimum_hold
                    and parsed.release_window==step.release_window
                    and parsed.native_min==step.native_min
                    and parsed.guard_raw==step.guard_raw
                    and parsed.nested_mode==step.nested_mode
                    and parsed.state_requirement==step.state_requirement then
                    -- Execute the canonical equipped link, including its timing table.
                    path[i]=parsed
                    accepted=true;break
                end
            end
            if not accepted then return false end
            from=step.to
        end
        return from==goal
    end
    -- Planning may reject impossible owned releases before choosing a target,
    -- but arming a SOURCE-VALID route remains legal; the actual writer owns the
    -- authoritative release veto in native_chain_tick146. This preserves the
    -- older public begin() contract and the ETAP4 regression fixtures.
    function mod._sms.begin_native_chain146(ws,path,goal,status,now)
        -- Never carry an obsolete release lease into another equipped weapon.
        -- No old synthetic input may be emitted against that new owner.
        local pending=mod._smart_melee_native_release_pending146
        if pending and ws and (ws.slot~=pending.slot
            or ws.template~=pending.template_ref
            or ws.template_name~=pending.template_name
            or (mod._intent_epoch or 0)~=pending.epoch) then
            mod._smart_melee_native_release_pending146=nil
            pending=nil
        end
        if pending then
            return false,'prior-owned-hold-not-yet-cleared'
        end
        if mod._smart_melee_chain_tx146 or not ws or not ws.melee
            or type(path)~='table' or #path==0 or #path>5
            or not lifecycle_finite146(now) or not lifecycle_finite146(ws.action_start_t)
            or not status or not status.unit or status.reachable~=true
            or type(path[1])~='table' or type(path[#path])~='table'
            or path[1].from~=ws.action_name or path[#path].to~=goal
            or (type(status)=='table' and status.t~=nil and
                (not lifecycle_finite146(status.t) or now<status.t or now-status.t>.20)) then
            return false,'chain-root-or-target-unverified'
        end
        if not admitted_native_route146(ws,path,goal) then
            return false,'native-route-parser-rejected'
        end
        if mod._sms.native16 then
            for i=1,#path do
                local step=path[i]
                local valid,why=mod._sms.native16.transition(
                    ws.template,step.from,step.key,step.to,nil,step.observed_settings21)
                if valid~=true then return false,why or 'native-route-unverified' end
            end
        end
        if status.structural_los=='HARD_BLOCKED' or status.hard_wall==true
            or HEALTH_ALIVE and HEALTH_ALIVE[status.unit]==false then
            return false,'native-route-target-blocked'
        end
        local goal_action=ws.template.actions[goal]
        local goal_reach,why=mod._sms.verified_sweep_reach146(ws,goal_action)
        local distance=tonumber(status.distance)
        if not goal_reach or not lifecycle_finite146(distance) or distance<0 then
            return false,why or 'native-goal-distance-unverified'
        end
        if distance-mod._sms.approach_lead_r19(status)>goal_reach then return false,'outside-native-goal-reach' end
        local step_geometry={}
        for index,step in ipairs(path) do
            local action=ws.template.actions[step.to]
            if action.kind=='sweep' then
                local reach=action==goal_action and goal_reach or mod._sms.verified_sweep_reach146(ws,action)
                if not reach then return false,'native-step-reach-unverified' end
                step_geometry[index]={action=action,reach=reach}
            end
        end
        local ctx=_local_player_ctx_raw and _local_player_ctx_raw()
        if ws.action and (not ctx or not ctx.unit or ws.clock_generation==nil
            or ws.action_simulation_generation==nil or not lifecycle_finite146(ws.action_context_id146)) then
            return false,'native-route-scope-unavailable'
        end
        route_trace_serial146=route_trace_serial146+1
        local tx={path=path,goal=goal,step=1,phase='READY',
            event_id=string.format('SMS5-%08d',route_trace_serial146),
            request_id21=string.format('RQ21-R%08d',route_trace_serial146),
            planned_action21=goal,
            planned_kind21=({light_attack='light',heavy_attack='heavy',light_attack_special='light',
                heavy_attack_special='heavy',push_follow_up='push_follow_up'})[path[#path].key] or 'special',
            route_origin='native.allowed_chain_actions+action_inputs',
            template_ref=ws.template,
            template_name=ws.template_name,slot=ws.slot,epoch=mod._intent_epoch or 0,
            target=status.unit,started_at=now,last_seen_t=now,
            clock_generation21=mod.smart_time and mod.smart_time:generation(),
            simulation139=ws.action_simulation_generation,owner139=ctx and ctx.unit,
            trigger_owned=mod._melee_trigger23 and mod._melee_trigger23.active~=nil,
            pre_start=ws.action_start_t,last_native_start=ws.action_start_t,
            context_id=ws.action_context_id146,
            observed=0,deadline=now+math.min(9,math.max(2.0,#path*1.65)),
            step_geometry=step_geometry,goal_reach=goal_reach,goal_reach_evidence='native-sweep-envelope',
            native_contract='SOURCE_1.14.3_CLIENT_UNVERIFIED'}
        mod._sms.copy_target_proof_next22(tx,status)
        mod._smart_melee_chain_tx146=tx
        trace_native_chain146('ROUTE_SELECTED',tx,ws,now,path[1],'parser-backed route')
        mod._sms.special_event146('CHAIN_ROUTE_SELECTED',ws,now,goal)
        return true,'native-route-armed'
    end
    local function observe_native_chain_start146(tx,step,ws,now,native_clock)
        tx.observed=tx.observed+1
        tx.last_native_start=native_clock
        tx.observed_native_start21=native_clock
        tx.observed_action21=ws.action_name
        tx.observed_kind21=mod._sms.swing_telemetry and mod._sms.swing_telemetry.native_kind21
            and mod._sms.swing_telemetry.native_kind21(ws.template,step.from,ws.action_name) or 'UNKNOWN'
        tx.correlation21='NATIVE_ROUTE_STEP_IDENTITY'
        tx.context_id=ws.action_context_id146
        tx.last_observed_at=now
        tx.last_observed_fixed21=ws.action_start_t
        tx.step=tx.step+1
        tx.phase=tx.step>#tx.path and 'RECOVERY' or 'READY'
        tx.held_from=tx.held_from or now
        trace_native_chain146('NATIVE_ACTION_STARTED',tx,ws,now,step,'ActionHandler start_t')
        mod._sms.special_event146(tx.phase=='RECOVERY' and
            'CHAIN_FINAL_NATIVE_START' or 'CHAIN_INTERMEDIATE_NATIVE_START',ws,now,step.to)
    end
    local function route_scope139(tx,ctx,ws,now)
        local clock=mod.smart_time
        return tx and ctx and ctx.unit==tx.owner139 and ws and ws.action
            and ws.template==tx.template_ref and ws.slot==tx.slot and ws.melee==true
            and tx.epoch==(mod._intent_epoch or 0) and lifecycle_finite146(now)
            and now>=tx.started_at and now<tx.deadline
            and clock and tx.clock_generation21~=nil and tx.clock_generation21==ws.clock_generation
            and tx.clock_generation21==clock:generation() and tx.simulation139~=nil
            and tx.simulation139==ws.action_simulation_generation
            and tx.simulation139==clock:simulation_generation()
            and ws.action.current_action_name==ws.action_name and ws.action.start_t==ws.action_start_t
            and ws.action.action_context_id==ws.action_context_id146
            and lifecycle_finite146(ws.action_start_t) and lifecycle_finite146(ws.action_context_id146)
    end
    local function record_route_step139(tx,step,ws,now)
        -- Called only AFTER the actual Core batch commits the final parser
        -- input for this step. No invented accepted release on auto-complete.
        if not ws.action then return end
        local ctx=_local_player_ctx_raw and _local_player_ctx_raw()
        if not route_scope139(tx,ctx,ws,now) then return end
        local raw={[step.raw]=true}
        if step.multi_release then raw.action_one_hold=true;raw.action_two_hold=true end
        local r={event_id=tx.event_id,request_id21=tx.request_id21,input_source23=tx.trigger_owned and 'melee_trigger' or 'physical_lmb',
            route_receipt139=true,route_origin=tx.route_origin,template_ref=tx.template_ref,
            template_name=tx.template_name,template=tx.template_name,slot21=tx.slot,
            owner139=tx.owner139,clock139=tx.clock_generation21,simulation139=tx.simulation139,
            epoch146=tx.epoch,pre_start=ws.action_start_t,pre_context=ws.action_context_id146,
            pre_action21=ws.action_name,start=now,action=step.to,goal=step.to,target=tx.target,
            planned_action21=tx.goal,planned_kind21=tx.planned_kind21,accepted_action21=step.to,
            accepted_phase21='native_route_step',native_parser_key_next14=step.key,
            native_raw_inputs_next13=raw,native_auto_complete_next13=false}
        mod._sms.copy_target_proof_next22(r,tx)
        tx.step_receipt139=r
    end
    local function route_start_matches139(tx,r,component,now)
        return r and component and lifecycle_finite146(now) and now>=r.start and now-r.start<=1.6
            and component.current_action_name==r.action and lifecycle_finite146(component.start_t)
            and component.start_t>r.pre_start and r.native_raw_inputs_next13[component.used_input]==true
            and mod._sms.fresh_context_r6 and mod._sms.fresh_context_r6(r.pre_context,component.action_context_id)
    end
    function mod._sms.trigger_chain_owned18(ctx,ws,now)
        local tx=mod._smart_melee_chain_tx146
        if not tx or tx.trigger_owned~=true or not route_scope139(tx,ctx,ws,now)
            or HEALTH_ALIVE and HEALTH_ALIVE[tx.target]==false then return nil end
        if tx.phase=='AWAIT_START' then
            local receipt=tx.step_receipt139
            if not receipt or now>tx.step_deadline then return nil end
            if route_start_matches139(tx,receipt,ws.action,now) then return tx end
        elseif tx.phase=='RECOVERY' and ws.action_name~=tx.goal then return nil
        elseif tx.phase=='READY' then
            local step=tx.path[tx.step]
            if step and step.release and step.auto_complete and tx.hold_step==tx.step
                and ws.action_name==step.to and ws.action_start_t>tx.last_native_start
                and mod._sms.fresh_context_r6(tx.context_id,ws.action_context_id146)
                and (ws.action_used_input146==step.raw or ws.action_used_input146=='NO_RAW_INPUT') then return tx end
        end
        if ws.action_start_t==tx.last_native_start and ws.action_context_id146==tx.context_id then return tx end
    end
    function mod._sms.chain_recovery_handoff18(tx,ctx,ws,status,now)
        if not tx or tx.phase~='RECOVERY' or tx.held_raw or tx.held_guard_raw or not status or status.unit~=tx.target
            or ws.action_name~=tx.goal or ws.action_start_t~=tx.last_native_start
            or ws.action_context_id146~=tx.context_id or not route_scope139(tx,ctx,ws,now) then return false end
        local timing=mod._sms.action_timing
        local action=ws.template.actions[tx.goal]
        local elapsed=timing and timing.native_elapsed21 and timing.native_elapsed21(ws,now)
        if not action or action.kind~='sweep' or not elapsed or not timing.offensive_departure143
            or not timing.offensive_departure143(ws,ctx,action,nil,elapsed,nil,_fixed_step()) then return false end
        local probe=mod._sms.legal_root_probe_next22 and mod._sms.legal_root_probe_next22(ws,ctx,now)
        local fixed=timing.fixed_time(ws,now)
        local distance=tonumber(status.distance)
        if not probe or not fixed or not distance then return false end
        for _,candidate in ipairs(probe.actions) do
            local edge=candidate.edge
            if not candidate.continuation_only22 and distance<=candidate.reach then
                local key=edge.start_action and (edge.start_chain_key or 'start_attack') or candidate.parser_key
                local valid,raw=timing.native_attack_protocol146(ws.template,key,ctx)
                if valid==true and timing.native_admission146(ws,ctx,key,edge.start_action or candidate.action_name,fixed,raw)==true then
                    mod._sms.cancel_native_chain146('native-continuation-admitted18',ws,now)
                    return true
                end
            end
        end
        return false
    end
    -- One observer and one receipt: use the existing ActionSweep hook's own
    -- native component, never promote a planner's expected destination.
    function mod._sms.route_sweep_intent139(tx,owner,component,template,now)
        local r=tx and tx.step_receipt139
        local clock=mod.smart_time
        if tx~=mod._smart_melee_chain_tx146 or not r or tx.trigger_owned~=true
            or (tx.phase~='AWAIT_START' and tx.phase~='RECOVERY')
            or r.observed or r.action~=tx.goal or template~=tx.template_ref
            or owner~=tx.owner139 or r.owner139~=owner or r.slot21~='slot_primary'
            or r.epoch146~=(mod._intent_epoch or 0) or not clock
            or r.clock139~=clock:generation() or r.simulation139~=clock:simulation_generation()
            or not route_start_matches139(tx,r,component,now) then return nil end
        return r
    end
    -- A denied new request can still settle a previously accepted edge.
    -- Held channels cannot be renewed in this observation-only path.
    function mod._sms.observe_denied_route139(ctx,ws,now)
        local tx=mod._smart_melee_chain_tx146
        if not route_scope139(tx,ctx,ws,now) or tx.held_raw or tx.held_guard_raw then return false end
        if tx.phase=='AWAIT_START' then
            local step=tx.path[tx.step]
            local r=tx.step_receipt139
            if not step or not r or now>tx.step_deadline then return false end
            if route_start_matches139(tx,r,ws.action,now) then
                observe_native_chain_start146(tx,step,ws,now,ws.action_start_t)
                return true
            end
            return ws.action_name==r.pre_action21 and ws.action_start_t==r.pre_start
                and ws.action_context_id146==r.pre_context
        end
        if tx.phase=='RECOVERY' then
            if ws.action_name==tx.goal and ws.action_start_t==tx.last_native_start
                and ws.action_context_id146==tx.context_id then return true end
            mod._sms.cancel_native_chain146(tx.window_observed and 'complete' or 'native-recovery-ended',ws,now)
            return false
        end
        return false
    end
    -- Written in the SAME canonical SmartMelee input ownership lane, never
    -- in another input hook. nil -> no owned route; false -> owned but waiting;
    -- true -> the parser received the legal synthetic request (NOT native ACK).
    function mod._sms.native_chain_tick146(ws,status,now,lookup,write,write_batch)
        local tx=mod._smart_melee_chain_tx146
        if not tx then return nil end
        local step=tx.path[tx.step]
        if ws and ws.action then
            local ctx=_local_player_ctx_raw and _local_player_ctx_raw()
            if not route_scope139(tx,ctx,ws,now) or type(write_batch)~='function' then
                mod._sms.cancel_native_chain146('native-route-scope-unavailable',ws,now)
                return false
            end
            -- Keep every live route write in the existing Core batch API.
            -- The raw writer remains only for legacy offline fixtures.
            write=function(key,value) return write_batch({{key=key,value=value}},tx)==true end
        end
        -- R11 3: an automatic dodge uses only dodge/move channels; the native
        -- route continues through it (SmartDefense never plans a dodge into a
        -- disallow_dodging sticky sweep).
        local defense_takeover=mod._physical_rmb_held==true
            or mod._auto_block_required==true or mod._pending_block_unit~=nil
            or mod._parry_request==true
            or mod._auto_push_request==true or mod._voltaic_request==true
        if defense_takeover then
            mod._sms.cancel_native_chain146('defense-owner',ws,now,write)
            return false
        end
        if type(lookup)~='table' or type(write)~='function' then
            mod._sms.cancel_native_chain146('native-input-unavailable',ws,now,write)
            return false
        end
        local trigger=mod._melee_trigger23
        local admission=tx.trigger_owned and trigger and trigger.active
        local competing_primary=admission and admission.primary143 and admission.commit_frame143==trigger.frame139
            and admission.status.unit==tx.target and (admission.route141==tx or tx.started_at==now)
        if not ws or not ws.melee or not lifecycle_finite146(now)
            or now<tx.started_at or now>=tx.deadline
            or ws.template_name~=tx.template_name or ws.slot~=tx.slot
            or (tx.template_ref and ws.template~=tx.template_ref)
            or (mod._intent_epoch or 0)~=tx.epoch
            or type(status)~='table' or status.unit~=tx.target or status.reachable~=true
            or status.structural_los=='HARD_BLOCKED' or status.hard_wall==true
            or (status.t~=nil and (not lifecycle_finite146(status.t)
                or now<status.t or now-status.t>.20))
            or not lifecycle_finite146(tonumber(status.distance))
            or tonumber(status.distance)<0
            or (type(tx.goal_reach)=='number' and tonumber(status.distance)>tx.goal_reach)
            or (mod._physical_lmb_held==true and not competing_primary)
            or (HEALTH_ALIVE and HEALTH_ALIVE[tx.target]==false) then
            local expired=lifecycle_finite146(now) and now>=tx.deadline
            mod._sms.cancel_native_chain146(expired and 'timeout' or 'owner-target-change',ws,now,write)
            return false
        end
        -- Clock changes invalidate ALL phases, including observations in
        -- AWAIT_START, auto-completion and RECOVERY, before any ACK is counted.
        if tx.clock_generation21 and (not mod.smart_time
            or tx.clock_generation21~=mod.smart_time:generation()) then
            mod._sms.cancel_native_chain146('clock-generation-changed',ws,now,write)
            return false
        end
        tx.last_seen_t=now
        local native_clock=lifecycle_finite146(ws.action_start_t)
        if step and ws.action_name==step.to and native_clock and native_clock>tx.last_native_start
            and ((tx.context_id~=nil and (not ws.action_context_id146 or ws.action_context_id146==tx.context_id))
                or (ws.action_used_input146 and ws.action_used_input146~=step.raw
                    and not (step.multi_release and ws.action_used_input146=='action_two_hold')
                    and not (step.auto_complete and ws.action_used_input146=='NO_RAW_INPUT'))) then
            mod._sms.cancel_native_chain146('native-generation-or-input-mismatch',ws,now,write)
            return false
        end
        if tx.phase=='RECOVERY' then
            if ws.action_name==tx.goal and native_clock==tx.last_native_start then
                local action=ws.template and ws.template.actions
                    and ws.template.actions[tx.goal]
                local end_t=lifecycle_finite146(action and action.damage_window_end)
                    or lifecycle_finite146(action and action.damage_window_start)
                local scale=lifecycle_finite146(ws.time_scale) or 1
                if scale<=0 then scale=1 end
                local timing21=mod._sms.action_timing
                local elapsed21=timing21 and timing21.native_elapsed21 and timing21.native_elapsed21(ws,now)
                if elapsed21==nil and ws.action==nil then elapsed21=now-(tx.last_observed_at or now) end
                if end_t and end_t>=0 and not tx.window_observed
                    and elapsed21 and elapsed21>=end_t/scale then
                    tx.window_observed=true
                    trace_native_chain146('DAMAGE_WINDOW_ELAPSED_NOT_CONTACT',tx,ws,now,
                        tx.path[#tx.path],'window elapsed; actual hit unknown')
                    mod._sms.special_event146('CHAIN_WINDOW_OBSERVED',ws,now,tx.goal)
                end
                return false
            end
            mod._sms.cancel_native_chain146(tx.window_observed and 'complete'
                or 'native-action-ended-before-window',ws,now,write)
            return false
        end
        if not step then mod._sms.cancel_native_chain146('missing-step',ws,now,write);return false end
        local timing=mod._sms.action_timing
        if step.observed_settings21 then
            local current=timing and timing.observed_input_settings21
                and timing.observed_input_settings21(ws.template,step.key,_local_player_ctx_raw())
            local same=type(current)=='table'
            for key,value in pairs(step.observed_settings21) do
                if not current or current[key]~=value then same=false;break end
            end
            if not same then
                mod._sms.cancel_native_chain146('native-setting-changed-or-unobservable',ws,now,write)
                return false
            end
        end
        -- Native ActionInputParser can auto_complete a heavy release after
        -- its time window. The resulting fresh ActionHandler start is valid
        -- without a synthetic release, but the old held button must be freed.
        if tx.phase=='READY' and step.release and step.auto_complete
            and tx.hold_step==tx.step and ws.action_name==step.to
            and native_clock and native_clock>tx.last_native_start+0.000001 then
            if tx.held_raw and write(tx.held_raw,false)~=true then
                mod._sms.cancel_native_chain146('auto-complete-release-failed',ws,now,write)
                return false
            end
            tx.held_raw=nil
            observe_native_chain_start146(tx,step,ws,now,native_clock)
            return false
        end
        if tx.phase=='AWAIT_START' then
            local same=ws.action_name==step.to
            local fresh=native_clock and tx.pre_start and native_clock>tx.pre_start+0.000001
                and native_clock>(tx.last_native_start or -math.huge)+0.000001
            if same and fresh then
                if ws.action and not route_start_matches139(tx,tx.step_receipt139,ws.action,now) then
                    mod._sms.cancel_native_chain146('native-route-readback-unverified',ws,now,write)
                    return false
                end
                if tx.primed_extra17 and tx.held_raw=="weapon_extra_hold" then
                    if write("weapon_extra_hold",true)~=true then
                        mod._sms.cancel_native_chain146("windup-hold-lost",ws,now,write)
                        return false
                    end
                end
                observe_native_chain_start146(tx,step,ws,now,native_clock)
                return false -- next input only on a later engine frame
            end
            if now>tx.step_deadline then
                mod._sms.cancel_native_chain146(same and 'start-unverified' or 'native-start-timeout',ws,now,write)
                return false
            end
            if ws.action_name~=step.from and ws.action_name~=step.to then
                mod._sms.cancel_native_chain146('unexpected-native-transition',ws,now,write)
                return false
            end
            if tx.held_guard_raw and (not lookup[tx.held_guard_raw]
                or write(tx.held_guard_raw,true)~=true) then
                mod._sms.cancel_native_chain146('guard-hold-lost',ws,now,write)
                return false
            end
            if tx.held_raw and (not lookup[tx.held_raw]
                or write(tx.held_raw,true)~=true) then
                mod._sms.cancel_native_chain146('native-hold-lost',ws,now,write)
                return false
            end
            return false
        end
        if ws.action_name~=step.from or not native_clock
            or native_clock~=tx.last_native_start then
            mod._sms.cancel_native_chain146('source-generation-changed',ws,now,write)
            return false
        end
        if not lookup[step.raw] or (step.guard_raw and not lookup[step.guard_raw])
            or (step.multi_release and not lookup.action_two_hold)
            or type(write)~='function' then
            mod._sms.cancel_native_chain146('native-input-unavailable',ws,now,write)
            return false
        end
        local next_action=ws.template.actions[step.to]
        local geometry=tx.step_geometry and tx.step_geometry[tx.step]
        if not next_action or (next_action.kind=='sweep' and (not geometry or geometry.action~=next_action
            or tonumber(status.distance)>geometry.reach)) then
            mod._sms.cancel_native_chain146('step-outside-native-sweep',ws,now,write)
            return false
        end
        -- Native phase and raw parser HOLD durations share FIXED time;
        -- transaction watchdogs above deliberately remain in MAIN.
        local elapsed
        -- ActionHandler can veto a parser-backed edge because of cooldown,
        -- resource, runtime branch selection or current input owner. Known
        -- negative is authoritative. Nil means unavailable in an offline
        -- harness: it is NOT reported as native approval.
        local fixed_t=timing and timing.fixed_time(ws,now)
        if not fixed_t then return false end
        if timing.native_elapsed21 then elapsed=timing.native_elapsed21(ws,now)
        elseif not ws.action and fixed_t>=ws.action_start_t then elapsed=fixed_t-ws.action_start_t end
        if not elapsed then return false end
        local running=ws.template.actions[ws.action_name]
        if running and running.kind=='sweep' and not timing.offensive_departure143(
            ws,_local_player_ctx_raw(),running,step.native_link,elapsed,step.raw,_fixed_step()) then
            return false
        end
        -- Order the receipts chronologically: a REQUEST is not yet an
        -- ActionHandler admission, and an admission is not a cache write.
        if tx.next4_input_requested_step~=tx.step then
            tx.next4_input_requested_step=tx.step
            trace_native_chain146('INPUT_REQUESTED',tx,ws,now,step,
                'parser-backed request; cache write not yet attempted')
        end
        local live_admission,admission_reason
        if timing.native_admission146 then
            live_admission,admission_reason=timing.native_admission146(ws,_local_player_ctx_raw(),
                step.key,step.to,fixed_t,step.raw)
        end
        if tx.primed_extra17==tx.step and tx.held_raw==step.raw and step.release then
            -- Continue only the synthetic hold acquired with the verified
            -- special press. The native chain window controls release, not
            -- the onset of the parser's duration timer.
            local open=live_admission and timing.native_chain_window146
                and timing.native_chain_window146(ws,step.native_link,step.raw,fixed_t-ws.action_start_t)
            if not open then
                if write(step.raw,true)~=true then mod._sms.cancel_native_chain146('hold-lost',ws,now,write) end
                return false
            end
        end
        if live_admission~=true then -- NEXT5: no writer without positive ActionHandler admission
            tx.native_denied=(tx.native_denied or 0)+1
            if tx.next4_last_denied_step~=tx.step then
                tx.next4_last_denied_step=tx.step
                trace_native_chain146('INPUT_REJECTED',tx,ws,now,step,
                    admission_reason or 'ActionHandler false or native validation unavailable')
            end
            return false
        end
        if live_admission==true and tx.next4_last_admitted_step~=tx.step then
            tx.next4_last_admitted_step=tx.step
            trace_native_chain146('INPUT_ACCEPTED',tx,ws,now,step,
                'native admission only, input/cache/start still unconfirmed')
        end
        -- Conditional transitions need observed ActionHandler state, not a
        -- guessed combo index. Do not send a blocked edge while state changes.
        if step.state_requirement then
            local timing=mod._sms.action_timing
            local state=timing and timing.runtime_state
                and timing.runtime_state(ws,nil,fixed_t) or nil
            local accepted=timing and timing.requirement
                and timing.requirement({running_action_state_requirement=step.state_requirement},state)
            if accepted~=true then -- NEXT5: unknown runtime state cannot satisfy a required state
                tx.state_waits=(tx.state_waits or 0)+1
                return false
            end
        end
        if step.native_link and mod._sms.action_timing
            and mod._sms.action_timing.native_chain_window146 then
            local legal=mod._sms.action_timing.native_chain_window146(ws,step.native_link,
                step.raw,fixed_t-ws.action_start_t)
            if legal~=true then return false end
        end
        if elapsed+_fixed_step()*.35<step.native_min then
            -- NEXT5: native parser's multi-input state must be retained by the
            -- *same* owner on each fixed frame. A missing/denied hold write is
            -- loss of ownership, not a reason to wait with a stale synthetic key.
            if tx.held_guard_raw and (not lookup[tx.held_guard_raw]
                or write(tx.held_guard_raw,true)~=true) then
                mod._sms.cancel_native_chain146('native-min-guard-lost',ws,now,write)
                return false
            end
            if tx.held_raw and (not lookup[tx.held_raw]
                or write(tx.held_raw,true)~=true) then
                mod._sms.cancel_native_chain146('native-min-hold-lost',ws,now,write)
                return false
            end
            return false
        end
        if step.multi_release then
            -- Only a previously OBSERVED native push-follow-up path may own
            -- both synthetic holds. If a route begins at its release node,
            -- these buttons belong to the user/Defense, never this engine.
            if tx.held_raw~='action_one_hold'
                or tx.held_guard_raw~='action_two_hold' then
                mod._sms.cancel_native_chain146('nested-release-not-owned',ws,now,write)
                return false
            end
            -- ActionInputParser:_evaluate_input(input_mode=all) evaluates
            -- both raw booleans in one frame, not sequential buffer frames.
            local one,two=false,false
            if type(write_batch)=='function' then
                -- Core preflights BOTH old owned HOLDs before either release.
                -- A denied second channel leaves the first unchanged.
                local committed=write_batch({
                    {key='action_one_hold',value=false},
                    {key='action_two_hold',value=false}},tx)
                one,two=committed==true,committed==true
            elseif not ws.action then
                -- Original historical fixture has no installed Core writer.
                one=write('action_one_hold',false)==true
                two=write('action_two_hold',false)==true
            end
            if not one or not two then
                mod._sms.cancel_native_chain146('nested-release-write-failed',ws,now,write)
                return false
            end
            tx.held_raw=nil
            tx.held_guard_raw=nil
            tx.phase='AWAIT_START'
            tx.pre_start=native_clock
            tx.step_deadline=now+math.min(1.7,math.max(.48,step.native_min+.55))
            record_route_step139(tx,step,ws,now)
            trace_native_chain146('INPUT_WRITTEN',tx,ws,now,step,
                'parser input_mode='..tostring(step.nested_mode)..' (two owned releases)')
            mod._sms.special_event146('CHAIN_NATIVE_INPUT_WRITTEN',ws,now,step.to)
            return true
        end
        if step.guard_raw and not write(step.guard_raw,true) then
            mod._sms.cancel_native_chain146('guard-write-failed',ws,now,write)
            return false
        end
        if step.guard_raw then tx.held_guard_raw=step.guard_raw end
        if step.release then
            if tx.hold_step~=tx.step then
                if write(step.raw,true)~=true then
                    mod._sms.cancel_native_chain146('hold-write-failed',ws,now,write);return false
                end
                tx.hold_step=tx.step;tx.hold_started_at=now
                tx.hold_started_fixed21=fixed_t
                tx.held_raw=step.raw
                trace_native_chain146('HOLD_STARTED',tx,ws,now,step,'waiting for minimum native duration')
                mod._sms.special_event146('CHAIN_HOLD_STARTED',ws,now,step.to)
                return true
            end
            local held
            if timing.fixed_since21 then
                held=timing.fixed_since21(ws,tx.hold_started_fixed21,now,tx.clock_generation21)
            elseif not ws.action then held=now-tx.hold_started_at end
            if type(held)~='number' then
                mod._sms.cancel_native_chain146('native-hold-clock-unavailable',ws,now,write)
                return false
            end
            if step.release_window and held
                > step.minimum_hold+step.release_window then
                mod._sms.cancel_native_chain146('native-parser-release-window-expired',ws,now,write)
                return false
            end
            if held<step.minimum_hold then
                if write(step.raw,true)~=true then
                    mod._sms.cancel_native_chain146('hold-lost',ws,now,write)
                end
                return false
            end
        end
        if step.value==false and not step.release and
            tx.held_raw~=step.raw and tx.held_guard_raw~=step.raw then
            mod._sms.cancel_native_chain146('release-not-owned',ws,now,write)
            return false
        end
        if tx.step==#tx.path and step.key=='special_action' and step.value==true
            and mod._sms.special_pending136 and mod._sms.special_pending136() then
            mod._sms.cancel_native_chain146('special-readback-pending',ws,now,write)
            return false
        end
        local follow=tx.path[tx.step+1]
        local prime=step.key=="special_action" and step.raw=="weapon_extra_pressed" and step.value==true
            and next_action.kind=="windup" and next_action.activate_special_during_windup==true
            and follow and follow.key=="heavy_attack_special" and follow.release
            and follow.raw=="weapon_extra_hold" and follow.minimum_hold>0
        if prime then
            if type(write_batch)~="function" or not write_batch({{key=step.raw,value=true},
                {key=follow.raw,value=true}},tx) then
                mod._sms.cancel_native_chain146("windup-press-hold-denied",ws,now,write)
                return false
            end
            tx.primed_extra17=tx.step+1
            tx.hold_step,tx.held_raw=tx.step+1,follow.raw
            tx.hold_started_at,tx.hold_started_fixed21=now,fixed_t
        elseif write(step.raw,not step.release and step.value)~=true then
            mod._sms.cancel_native_chain146('input-write-failed',ws,now,write)
            return false
        end
        if step.release or step.value==false then
            if tx.held_guard_raw==step.raw then tx.held_guard_raw=nil end
            if tx.held_raw==step.raw then tx.held_raw=nil end
        elseif step.value==true and
            (step.raw=='action_one_hold' or step.raw=='weapon_extra_hold'
                or step.raw=='action_two_hold') then
            tx.held_raw=step.raw
        end
        tx.phase='AWAIT_START'
        tx.pre_start=native_clock
        tx.step_deadline=now+math.min(1.7,math.max(.48,step.native_min+.55))
        record_route_step139(tx,step,ws,now)
        mod._sms.note_chain_late_r11(tx,ws,step,fixed_t)
        trace_native_chain146('INPUT_WRITTEN',tx,ws,now,step,'native parser input written, not ACK')
        mod._sms.special_event146('CHAIN_NATIVE_INPUT_WRITTEN',ws,now,step.to)
        if tx.step==#tx.path and step.key=='special_action'
            and mod._sms.note_special_injected then
            -- Retain existing direct-sweep observation in the common executor.
            mod._sms.note_special_injected(ws,{kind='special',
                action_name=step.to,chain_key=step.key,
                _sms_special_behavior='direct'},now)
        end
        return true
    end
    -- Project a parser path to its FIRST contact. Charge clocks start when
    -- the writer obtains admission, after the source action can be left.
    -- Live state, costs and the exact native edge are checked again at input.
    function mod._sms.route_contact142(ws,ctx,path)
        local dt=ctx.fixed_step27
        local age=ctx.root_exact_elapsed24
        local scale=ws.time_scale
        local timing=mod._sms.action_timing
        if not ctx.fixed_identity25 or not lifecycle_finite146(dt) or dt<=0
            or not lifecycle_finite146(age) or age<0 or not lifecycle_finite146(scale) or scale<=0
            or not timing or not timing.native_chain_window146 or ctx.weapon_template~=ws.template then return end
        local actions=ws.template.actions
        local name,at=ws.action_name,0
        local tick=mod._sms.fixed_tick25
        local resource=ctx.powered_resource146
        local balance=resource and resource.balance
        local powered=ctx.runtime_special_active
        for i,part in ipairs(path) do
            local source,target=actions[name],actions[part.to]
            local link=part.native_link
            if part.from~=name or not source or not target or not link or link.action_name~=part.to
                or not part.raw or ctx._planner_budget45 and ctx._planner_budget45.stop() then return end
            local begin=at-age
            local earliest=math.max(age,part.native_min or 0)
            if source.kind=='sweep' then
                local _,exit=mod._sms.contact_window25(source,begin,scale,ctx)
                if not exit then return end
                earliest=math.max(earliest,exit+dt-begin)
            elseif source.kind=='activate_special' or source.kind=='toggle_special'
                or source.kind=='toggle_special_with_block' or source.kind=='weapon_shout'
                or source.kind=='push' then
                local effect=mod._sms.event_delay142(source,scale,false)
                if not effect then return end
                earliest=math.max(earliest,tick(effect,dt,false)+dt)
            end
            local owner={template=ws.template,action_name=name,time_scale=scale}
            local sample=tick(earliest,dt,false)
            if not sample then return end
            local open,wait=timing.native_chain_window146(owner,link,part.raw,sample)
            if not open and not lifecycle_finite146(wait) then return end
            local request=tick(sample+(wait or 0),dt,false)
            if not request then return end
            local release=tick(request+(part.minimum_hold or 0),dt,false)
            if not release or not timing.native_chain_window146(owner,link,part.raw,release)
                or part.release_window and release-request>(part.minimum_hold or 0)+part.release_window
                or i==1 and ctx.root_native_end25 and begin+release>ctx.root_native_end25
                or lifecycle_finite146(source.total_time) and release>source.total_time/scale then return end
            if resource and resource.class=='WeaponSpecialBlockCharges' then
                balance=mod._sms.project_special_balance146(resource,balance,target,powered)
                if balance==nil then return end
            end
            if target.kind=='activate_special' or target.kind=='toggle_special' then
                if powered then return end
                powered=true
            end
            at=begin+release
            if at<0 and at>-.000001 then at=0 end
            scale=mod._sms.action_time_scale18(ctx,target,at,true)
            if not lifecycle_finite146(scale) or scale<=0 then return end
            if target.kind=='sweep' then
                if i~=#path then return end
                return mod._sms.contact_window25(target,at,scale,ctx)
            end
            name,age=part.to,0
        end
    end
    local function route_fits142(ctx,contact)
        if not lifecycle_finite146(contact) or contact<0 or ctx.defense_selected146
            or ctx.defense_requested146 or ctx.defense_native_started146 then return false end
        if ctx.imminent_tti==nil then return not ctx.incoming_proven end
        local response=ctx.defense_response_time or ctx.defense_plan_response_time146
        return lifecycle_finite146(ctx.imminent_tti) and lifecycle_finite146(response) and response>=0
            and lifecycle_finite146(ctx.fixed_step27) and ctx.fixed_step27>0
            and contact+response+ctx.fixed_step27<ctx.imminent_tti
    end
    function mod._sms.chain_tactical_candidate146(ws,ctx,plan)
        -- A safe autonomous route is ONLY considered with a real, current
        -- surface or reticle target and no imminent defensive preemption.
        if not ws or not ws.melee or not ctx
            or not ctx.status or not ctx.status.unit or ctx.status.reachable~=true
            or not (ctx.reticle_checked==true and ctx.reticle_hit_zone~=nil
                or ctx.status.first_surface22==true and ctx.status.geometry22=="A"
                    and ctx.status.structural_los~="HARD_BLOCKED" and not ctx.status.hard_wall)
            or ctx.suppress_special or ctx.force_normal_attack or ctx.special_ready==false
            or ctx.other_urgent141==true or not route_fits142(ctx,0) then return nil end
        if mod._smart_melee_chain_tx146 or mod._smart_melee_special_hold_action
            or mod._physical_lmb_held==true
            or mod._smart_melee_charge_lock then return nil end
        local actions=ws.template and ws.template.actions or {}
        local root=actions[ws.action_name]
        local first=plan and plan.first
        local normal_from_sweep=root and root.kind=='sweep' and first
            and (first.kind=='light' or first.kind=='heavy')
        local nvalue=0
        if plan then
            local normal=plan.first and actions[plan.first.action_name]
            if not normal then return nil end
            local features,damage
            nvalue,features,damage=mod._sms.attack_utility(normal,mod._sms.scoring_powered_m02(ctx),ctx)
            if not lifecycle_finite146(nvalue) or (damage and damage.phase_unknown22) then return nil end
        end
        local distance=tonumber(ctx.status.distance)
        local observed_t=ctx.status.t
        local current_t=tonumber(ctx.now) or _now()
        if not lifecycle_finite146(distance) or distance<0
            or (observed_t~=nil and (not lifecycle_finite146(observed_t)
                or current_t<observed_t or current_t-observed_t>.20)) then return nil end
        distance=distance-mod._sms.approach_lead_r19(ctx.status)
        -- NEXT4: do not look only at the final raw input. Force Sword and
        -- other activation -> windup -> L/H routes finish with action_one_hold,
        -- so the old check silently excluded them. Require a PROVEN native
        -- special step somewhere in the same bounded, parser-backed path.
        local budget=ctx._planner_budget45
        if budget and budget.stop() then return nil end
        local routes=mod._sms.native_chain_special_routes_next4(ws,nil,4,budget and budget.stop,ctx)
        if type(routes)~='table' then return nil end
        if ctx.ordered_native27 then
            local baseline=first and mod._sms.phase_root_route23(actions,first,nil,ctx)
            if not baseline then
                local frontier=mod._sms.ordered_frontier27(actions,ctx,{node=ctx.root_action,path={},elapsed=0,
                    prev_hit_delay=0,contact_slot24=ctx.contact_slot24,powered=ctx.runtime_special_active})
                baseline=frontier and frontier.phase_frontier23
            end
            if not baseline then return nil end
            local best
            for name,path in pairs(routes) do
                if budget and budget.stop() then return nil end
                local action=actions[name]
                local final=path[#path]
                local value=final and final.ordered_value27
                if value and type(action)=='table' and action.kind=='sweep' and route_owned_releases_next4(path)
                    and not (normal_from_sweep and path[1].key=='block')
                    and route_fits142(ctx,value.contact) then
                    local reach=mod._sms.verified_sweep_reach146(ws,action)
                    local wins=value.projected_lethal and (not baseline.projected_lethal or value.projected_lethal<baseline.projected_lethal)
                        or not baseline.projected_lethal and not value.projected_lethal and value.value>baseline.value
                    if reach and reach>=distance and wins and (not best or value.value>best.score) then
                        best={path=path,goal=name,action=action,score=value.value,estimated_first_hit=value.contact,
                            score_basis='ordered-native-shared-phase-route27'}
                    end
                end
            end
            return best
        end
        local names={}
        for name,path in pairs(routes) do
            if type(name)=='string' and #path>=1 and #path<=4 then
                names[#names+1]=name
            end
        end
        table.sort(names) -- deterministic ties; source graph, not pairs() order
        local best,score=nil,0
        for i=1,#names do
            if budget and budget.stop() then return nil end
            local name=names[i]
            local action=actions[name]
            local path=routes[name]
            -- A certified continuation from the current sweep has priority
            -- over optional offense that would open by cancelling into guard.
            if not (normal_from_sweep and path[1].key=='block')
                and route_owned_releases_next4(path) and type(action)=='table' and action.kind=='sweep'
                and (action.damage_window_start~=nil or action.damage_window_end~=nil) then
                local reach=mod._sms.verified_sweep_reach146(ws,action)
                if reach and reach>=distance then
                    local powered=mod._sms.scoring_powered_m02(ctx) or action.activate_special_during_sweep==true
                    local value,features,damage=mod._sms.attack_utility(action,powered,ctx)
                    if features and features.direct and lifecycle_finite146(value)
                        and not (damage and damage.phase_unknown22) then
                        -- Conservative sequence value: first-hit utility must
                        -- repay the entire activation + native parser hold cost.
                        -- This is a planning estimate, NOT runtime admission.
                        local cost=mod._sms.route_contact142(ws,ctx,path)
                        -- A slow special is not worth losing a safe one-shot
                        -- Light. Penalize risk before the first hit; keep
                        -- offense out of emergency-defense windows.
                        if route_fits142(ctx,cost) then
                            local adjusted=value/(1+cost)
                            if adjusted>math.max(0,nvalue)*1.10+0.5 and adjusted>score then
                                best={path=path,goal=name,action=action,
                                    score=adjusted,estimated_first_hit=cost,
                                    score_basis='native-special-full-sequence'}
                                score=adjusted
                            end
                        end
                    end
                end
            end
        end
        return best
    end


end
