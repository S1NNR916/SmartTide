-- Responsibility: One canonical InputService owner lane and native L/H/interrupt cancellation state machine
-- Refactored from SmartMeleeInputAndAttackExecution_02.lua, source lines 5-778; load order preserved.
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    -- One bounded cancellation path for ALL native melee input transactions.
    -- A physical guard, weapon/mode change or defense takeover must not leave
    -- an old special/charge/forced fallback waiting to emit after ownership returns.
    -- No native input is sent by this cleanup; the player and defense keep control.
    local function _sms_cancel_owned_input146(input_cache,lookup,index,reason_r3,ctx,ws,now)
        local had=mod._smart_melee_charge_lock or mod._smart_melee_direct_pending146
            or mod._smart_melee_shock_pending137 or mod._smart_melee_special_post
            or mod._smart_melee_force_normal_attack or mod._smart_melee_special_hold_action
            or mod._smart_melee_unresolved_windup146
            or mod._smart_melee_special_followup146
            or mod._smart_melee_direct_recovery146
            or mod._smart_melee_chain_tx146 or mod._smart_melee_normal_pending146
            or mod._smart_melee_release_receipt46
        if not had then return end
        if mod._sms and mod._sms.pipeline_cancel_r3 then
            mod._sms.pipeline_cancel_r3(reason_r3)
        end
        local transient=reason_r3=='automatic-mode-ended' or reason_r3=='defense-or-support-owner'
            or reason_r3=='trigger-commit-veto' or reason_r3=='native-sprinting'
            or (reason_r3=='manual-rmb-or-input-veto' and mod._physical_rmb_held==false)
        local preserved=mod._sms.relinquish_charge138 and mod._sms.relinquish_charge138(ctx,ws,now,reason_r3)
        if not preserved then mod._smart_melee_charge_lock=nil end
        -- An emitted native release is readback-only, not an input owner. Do not
        -- let a denied next intent erase the same-action replay fence.
        if not transient or mod._physical_rmb_held~=false then
            mod._smart_melee_release_receipt46=nil
            mod._smart_melee_unresolved_windup146=nil
        elseif mod._smart_melee_release_receipt46 then
            mod._smart_melee_release_receipt46.lock=nil
        end
        if mod._sms and mod._sms.clear_direct_recovery146 then
            mod._sms.clear_direct_recovery146()
        else
            mod._smart_melee_direct_recovery146=nil
        end

        local keep135=mod._sms and mod._sms.cancel_special_post135 and mod._sms.cancel_special_post135(reason_r3,transient)
        if not keep135 then
            mod._smart_melee_special_post=nil
            mod._smart_melee_direct_pending146=nil
            mod._smart_melee_shock_pending137=nil
        end
        if mod._sms and mod._sms.clear_special_followup146 then
            mod._sms.clear_special_followup146('manual_or_defense_cancel')
        else
            mod._smart_melee_special_followup146=nil
        end
        mod._smart_melee_normal_pending146=nil
        if mod._sms and mod._sms.clear_owned_special_hold146 then
            mod._sms.clear_owned_special_hold146()
        else
            mod._smart_melee_special_hold_until=0
            mod._smart_melee_special_hold_action=nil
            mod._smart_melee_special_hold_start146=nil
            mod._smart_melee_special_hold_template146=nil
            mod._smart_melee_special_hold_slot146=nil
            mod._smart_melee_special_hold_epoch146=nil
            mod._smart_melee_special_hold_chain146=nil
            mod._smart_melee_special_hold_observed146=nil
        end
        if mod._sms and mod._sms.cancel_native_chain146 then
            mod._sms.cancel_native_chain146('manual_or_defense_cancel',nil,_now(),
                function(key,value)
                    if input_cache and lookup and lookup[key] then
                        return _cache_set(input_cache,lookup,key,index,value)==true
                    end
                    return false
                end)
        end
        if not (transient and mod._physical_rmb_held==false and mod._smart_melee_force_normal_template) then
            mod._smart_melee_force_normal_attack=false
            mod._smart_melee_force_normal_template=nil
        end
        mod._smart_melee_plan_cache_key=nil
        mod._smart_melee_plan_next_t=0
        mod._smart_melee_graph_probe146=nil
    end

    -- A synthetic start_attack is a request for a native windup, not proof of
    -- which windup ActionHandler selected. Several templates use a different
    -- start from the idle action_input_hierarchy than from action_wield.
    -- Retain the selected L/H intent, but resolve the attack from the ACTUAL
    -- observed windup and its own legal native chain; never reuse a cached
    -- attack name from the speculative root after a branch mismatch.
    local function _sms_finite_time146(value)
        return type(value) == 'number' and value == value
            and value ~= math.huge and value ~= -math.huge
    end

    local function auto_charge138(lock)
        return lock and lock.request21 and lock.request21.input_source23=='melee_trigger'
    end
    local function request_scope139(lock,ctx,ws)
        if not auto_charge138(lock) or not ctx or not ctx.unit or not ws then
            return false,'missing-context'
        end
        local r=lock.request21
        if lock.owner137~=ctx.unit or r.template_ref~=ws.template or lock.slot~=ws.slot
            or r.slot21~=ws.slot or r.owner_unit21~=ctx.unit or r.epoch146~=(mod._intent_epoch or 0) then return false,'owner-scope-mismatch' end
        if not mod.smart_time or lock.clock_generation21==nil or lock.clock_generation21~=ws.clock_generation
            or r.clock_generation21~=lock.clock_generation21 or lock.clock_generation21~=mod.smart_time:generation() then return false,'clock-mismatch' end
        if lock.simulation137==nil or lock.simulation137~=ws.action_simulation_generation
            or r.simulation_generation21~=lock.simulation137 or not mod.smart_time.simulation_generation
            or lock.simulation137~=mod.smart_time:simulation_generation() then return false,'simulation-mismatch' end
        if type(r.request_id21)~='string' or type(r.accepted_phases21)~='table' then return false,'request-identity-unknown' end
        return true
    end
    -- ActionHandler.add_component uses the native unset sentinel, not a
    -- real action timestamp. Accept only the complete initial identity.
    function mod._sms.initial_native_root140(ws)
        local a=ws and ws.action
        local unset=NetworkConstants and NetworkConstants.fixed_time_offset_unset
        return a~=nil and type(unset)=='number' and unset==unset
            and a.current_action_name=='none' and a.previous_action_name=='none'
            and a.action_context_id==0 and a.used_input=='NO_RAW_INPUT'
            and a.start_t==unset and a.end_t==unset
            and ws.action_name=='none' and ws.action_context_id146==0
            and ws.action_start_t==unset and ws.action_used_input146=='NO_RAW_INPUT'
    end
    local function native_snapshot139(ws)
        if not ws or not ws.action then return false,'native-snapshot-unknown' end
        if (not _sms_finite_time146(ws.action_start_t) and not mod._sms.initial_native_root140(ws)) or not _sms_finite_time146(ws.action_context_id146)
            or ws.action_context_id146%1~=0 or ws.action_context_id146<0 then return false,'native-identity-unknown' end
        if ws.action.current_action_name~=ws.action_name or ws.action.start_t~=ws.action_start_t
            or ws.action.action_context_id~=ws.action_context_id146 then return false,'native-snapshot-mismatch' end
        return true
    end
    local function windup_scope138(lock,ctx,ws)
        local ok,why=request_scope139(lock,ctx,ws)
        if not ok then return false,why end
        ok,why=native_snapshot139(ws)
        if not ok then return false,why end
        if lock.request21.accepted_phases21.hold~=true then
            return false,'hold-not-accepted'
        end
        return true
    end
    function mod._sms.same_owned_windup138(lock,ctx,ws)
        local ok,why=windup_scope138(lock,ctx,ws)
        if not ok then return false,why end
        local r,w=lock.request21,lock.native_witness138
        if not w or w.request_id~=r.request_id21 then return false,'missing-native-witness' end
        if w.action~=ws.action_name or w.start~=ws.action_start_t or w.context~=ws.action_context_id146 then
            return false,'native-action-mismatch'
        end
        local action=_current_action_settings(ws)
        if not action or (action.kind~='windup' and action.kind~='block_windup') then return false,'not-current-windup' end
        if r.accepted_phases21.release==true then return false,'release-already-written' end
        if lock.input_lost138 then return false,'input-relinquished' end
        return true,'same-owned-windup'
    end
    function mod._sms.observe_owned_windup138(lock,ctx,ws,now)
        local ok,why=windup_scope138(lock,ctx,ws)
        if not ok then return false,why end
        if lock.native_witness138 then return mod._sms.same_owned_windup138(lock,ctx,ws) end
        local r=lock.request21
        if lock.input_lost138 or r.accepted_phases21.release==true then return false,'input-relinquished' end
        local current=_current_action_settings(ws)
        if not current or (current.kind~='windup' and current.kind~='block_windup') then return false,'not-current-windup' end
        local edge=lock.edge
        local timing=mod._sms.action_timing
        if not edge or not _sms_finite_time146(now) or not _sms_finite_time146(lock.selected_t)
            or now<lock.selected_t or now-lock.selected_t>.45 or not _sms_finite_time146(lock.selected_fixed_t21)
            or (not _sms_finite_time146(r.pre_start) and not (r.pre_initial140==true
                and NetworkConstants and r.pre_start==NetworkConstants.fixed_time_offset_unset
                and r.pre_action21=='none' and r.pre_context21==0))
            or ws.action_start_t<=r.pre_start
            or ws.action_start_t<lock.selected_fixed_t21
            or not mod._sms.fresh_context_r6(r.pre_context21,ws.action_context_id146) then
            return false,'start-not-correlated'
        end
        local fixed=timing and timing.fixed_time(ws,now)
        if not _sms_finite_time146(fixed) or fixed<ws.action_start_t then return false,'native-clock-unknown' end
        local key=edge.start_chain_key or (edge._sms_special_lane and 'start_attack_special' or 'start_attack')
        local valid,raw=timing.native_attack_protocol146(ws.template,key,ctx)
        if valid~=true or type(raw)~='string' or raw~=ws.action_used_input146 then return false,'native-start-input-mismatch' end
        if edge.start_action~=ws.action_name and lock.reconciled_native_start146~=ws.action_name then
            if not mod._sms.reconcile_started_windup146(ws,lock,now,ctx) then return false,'native-branch-unverified' end
        end
        lock.native_witness138={request_id=r.request_id21,action=ws.action_name,start=ws.action_start_t,context=ws.action_context_id146}
        return true,'native-windup-observed'
    end
    -- Once a frame has relinquished hold it cannot be replayed just because
    -- the same status returns. The existing lock may remain as observation.
    function mod._sms.relinquish_charge138(ctx,ws,now,reason)
        local lock=mod._smart_melee_charge_lock
        if not auto_charge138(lock) then return false end
        -- R19: count why an accepted hold ends without our release (existing
        -- PIPELINE_R3 owned_cancel_reasons; once per lock, no new collector).
        if not lock.input_lost138 and not lock.lost_counted_r19 and lock.request21.accepted_phases21
            and lock.request21.accepted_phases21.hold==true and lock.request21.accepted_phases21.release~=true
            and mod._sms.pipeline_cancel_r3 then
            lock.lost_counted_r19=true
            mod._sms.pipeline_cancel_r3('hold-lost-'..tostring(reason or 'unspecified'))
        end
        if ctx and ws and lock.owner137==ctx.unit and lock.request21.template_ref==ws.template
            and lock.slot==ws.slot and lock.request21.epoch146==(mod._intent_epoch or 0) then
            local ok=windup_scope138(lock,ctx,ws)
            local w=lock.native_witness138
            -- Preserve a bound readback, not a new attribution on takeover.
            if ok and w and w.action==ws.action_name and w.start==ws.action_start_t and w.context==ws.action_context_id146 then
                lock.input_lost138=true;lock.relinquished_reason138=reason
                return true
            end
        end
        local scope=request_scope139(lock,ctx,ws)
        if scope and not lock.native_witness138 and _sms_finite_time146(now)
            and _sms_finite_time146(lock.selected_t) and now>=lock.selected_t and now-lock.selected_t<=.45 then
            lock.input_lost138=true;lock.relinquished_reason138=reason
            return true
        end
        mod._smart_melee_charge_lock=nil
        return false
    end
    -- Service observation even on denied trigger frames. No cache writes.
    local function release_receipt138(ctx,ws,now,locked)
        return {template=ws.template_name,template_ref=ws.template,slot=ws.slot,
            owner138=ctx.unit,epoch=mod._intent_epoch or 0,action=ws.action_name,start=ws.action_start_t,
            context138=ws.action_context_id146,clock138=ws.clock_generation,simulation138=ws.action_simulation_generation,
            at=now,lock=locked}
    end
    function mod._sms.unresolved_scope139(ctx,ws)
        return {template_name=ws.template_name,template_ref=ws.template,slot=ws.slot,
            action_name=ws.action_name,action_start_t=ws.action_start_t,context138=ws.action_context_id146,
            owner138=ctx and ctx.unit,epoch138=mod._intent_epoch or 0,
            clock138=ws.clock_generation,simulation138=ws.action_simulation_generation}
    end
    function mod._sms.same_unresolved139(r,ctx,ws)
        return r and ctx and ws and r.template_name==ws.template_name and r.template_ref==ws.template
            and r.slot==ws.slot and r.action_name==ws.action_name and r.action_start_t==ws.action_start_t
            and r.context138==ws.action_context_id146 and r.owner138==ctx.unit
            and r.epoch138==(mod._intent_epoch or 0) and r.clock138==ws.clock_generation
            and r.simulation138==ws.action_simulation_generation
            and mod.smart_time and r.clock138==mod.smart_time:generation()
            and r.simulation138==mod.smart_time:simulation_generation()
    end
    function mod._sms.observe_release_fence138(ctx,ws,now)
        local r=mod._smart_melee_release_receipt46
        if not r or not ctx or not ws then return false end
        local same=r.template==ws.template_name and r.slot==ws.slot and r.epoch==(mod._intent_epoch or 0)
            and r.action==ws.action_name and r.start==ws.action_start_t
            and r.template_ref==ws.template and r.owner138==ctx.unit
            and r.context138==ws.action_context_id146 and r.clock138==ws.clock_generation
            and r.simulation138==ws.action_simulation_generation
            and mod.smart_time and r.clock138==mod.smart_time:generation()
            and r.simulation138==mod.smart_time:simulation_generation()
        if same and now>=r.at and now-r.at<=1 then return true end
        if same and now>=r.at then
            mod._smart_melee_unresolved_windup146=mod._sms.unresolved_scope139(ctx,ws)
        end
        if mod._smart_melee_charge_lock==r.lock then mod._smart_melee_charge_lock=nil end
        mod._smart_melee_release_receipt46=nil
        return same
    end
    -- Phase classification is observation only. Pending means the start batch
    -- was accepted, but the original native root is still present. It grants
    -- no lease; Trigger and Core must separately admit any next hold.
    function mod._sms.charge_phase139(lock,ctx,ws,now)
        local ok,why=request_scope139(lock,ctx,ws)
        if not ok then return 'NATIVE_SCOPE_ENDED',why end
        ok,why=native_snapshot139(ws)
        if not ok then return 'NATIVE_SCOPE_UNKNOWN',why end
        local r,w=lock.request21,lock.native_witness138
        if w and (w.action~=ws.action_name or w.start~=ws.action_start_t or w.context~=ws.action_context_id146) then
            return 'NATIVE_SCOPE_ENDED','native-action-changed'
        end
        if not w and (not _sms_finite_time146(now) or not _sms_finite_time146(lock.selected_t)
            or now<lock.selected_t or now-lock.selected_t>.45) then return 'NATIVE_SCOPE_ENDED','start-timeout' end
        if lock.input_lost138 then return 'INPUT_RELINQUISHED' end
        if r.accepted_phases21.release==true then return 'OBSERVATION_ONLY' end
        if r.accepted_phases21.hold~=true then return 'INPUT_NOT_ADMITTED','hold-not-accepted' end
        if not w and r.pre_start==ws.action_start_t and r.pre_context21==ws.action_context_id146
            and r.pre_action21==ws.action_name then return 'NATIVE_START_PENDING' end
        local owned,reason=mod._sms.observe_owned_windup138(lock,ctx,ws,now)
        if owned then return 'EXISTING_COMMITMENT' end
        return 'NATIVE_SCOPE_UNKNOWN',reason
    end
    function mod._sms.observe_charge_lifecycle138(ctx,ws,now)
        mod._sms.observe_release_fence138(ctx,ws,now)
        local lock=mod._smart_melee_charge_lock
        if not auto_charge138(lock) then return end
        local phase,why=mod._sms.charge_phase139(lock,ctx,ws,now)
        if phase=='NATIVE_SCOPE_ENDED' then mod._smart_melee_charge_lock=nil
        elseif phase=='NATIVE_SCOPE_UNKNOWN' or phase=='INPUT_NOT_ADMITTED' then
            -- Unknown is never re-admitted on a later frame after hold loss.
            lock.input_lost138=true;lock.relinquished_reason138=why
        end
        return phase
    end

    -- Called once on exit from the existing Core callback, after every writer.
    -- A cache receipt is not a native ACK. Verify the final channel and its
    -- actual producer; do not generate or restore input here.
    function mod._sms.settle_charge_frame139(ctx,ws,now,cache,index,lookup)
        local lock=mod._smart_melee_charge_lock
        if not auto_charge138(lock) or lock.input_lost138 then return end
        local r=lock.request21
        if not r.accepted_phases21 or r.accepted_phases21.release==true then return end
        local phase=mod._sms.charge_phase139(lock,ctx,ws,now)
        if phase~='NATIVE_START_PENDING' and phase~='EXISTING_COMMITMENT' then
            if r.accepted_phases21.hold==true then
                lock.input_lost138=true;lock.relinquished_reason138='final-hold-scope-not-confirmed'
            end
            return
        end
        local claim=mod._sms_input_claim_next6
        local trigger=mod._melee_trigger23
        local frame=trigger and trigger.frame139
        local raw=lock.edge and lock.edge._sms_special_lane and 'weapon_extra_hold' or 'action_one_hold'
        if not claim or not frame or claim.frame139~=frame or claim.cache~=cache or claim.index~=index or claim.template~=ws.template
            or claim.slot~=ws.slot or claim.epoch~=(mod._intent_epoch or 0)
            or not claim.owned or claim.owned[raw]~=true
            or not claim.producers140 or claim.producers140[raw]~=r
            or not mod._sms.attack_request_scope139(ws,now,r)
            or type(lookup)~='table' or _cache_get(cache,lookup,raw,index)~=true then
            mod._sms.relinquish_charge138(ctx,ws,now,'hold-not-committed-this-frame')
        else
            lock.last_hold_frame139=frame
        end
    end

    function mod._sms.reconcile_started_windup146(ws, locked, now, player_ctx)
        if not locked or locked.native_witness138 or locked.input_lost138 or not locked.edge or not ws or not ws.template or not ws.template.actions
            or (locked.kind ~= 'light' and locked.kind ~= 'heavy')
            or locked.template_name ~= ws.template_name
            or locked.slot ~= ws.slot
            or not _sms_finite_time146(locked.selected_t)
            or not _sms_finite_time146(now)
            or now < locked.selected_t or now - locked.selected_t > 0.45 then
            return nil
        end
        local action=_current_action_settings(ws)
        if not action or (action.kind ~= 'windup' and action.kind ~= 'block_windup') then
            return nil
        end
        local old=locked.edge
        if type(old.start_action)~="string" or old.start_action == ws.action_name
            or locked.reconciled_native_start146 then return nil end
        if ws.action then
            -- Rebinding is only for the single, observed transition belonging
            -- to the existing start receipt, never a later unrelated windup.
            local receipt=locked.request21
            local fresh=mod._sms.fresh_context_r6
            if not receipt or receipt.template_ref~=ws.template
                or receipt.epoch146~=(mod._intent_epoch or 0)
                or (receipt.slot21 and receipt.slot21~=ws.slot)
                or not receipt.accepted_phases21 or receipt.accepted_phases21.hold~=true
                or not _sms_finite_time146(receipt.pre_start)
                or not _sms_finite_time146(ws.action_start_t)
                or ws.action_start_t<=receipt.pre_start
                or not fresh or not fresh(receipt.pre_context21,ws.action_context_id146) then return nil end
            local timing=mod._sms.action_timing
            local key=old.start_chain_key or (old._sms_special_lane and 'start_attack_special' or 'start_attack')
            if not timing or not timing.native_attack_protocol146 then return nil end
            local valid,raw=timing.native_attack_protocol146(ws.template,key,player_ctx)
            if valid~=true or type(raw)~='string' or ws.action_used_input146~=raw then return nil end
        end
        local special=old._sms_special_lane == true
        local key=(locked.kind == 'heavy' and 'heavy_attack' or 'light_attack')
            .. (special and '_special' or '')
        local choices=mod._sms.decision_edges(ws.template.actions, ws.action_name)
        local selected, count=nil,0
        for i=1,#choices do
            local candidate=choices[i]
            if candidate.kind == locked.kind and candidate.chain_key == key
                and (candidate._sms_special_lane == true) == special
                and type(ws.template.actions[candidate.action_name]) == 'table' then
                local eligible=true
                local timing=mod._sms.action_timing
                if timing and timing.native_condition146 then
                    local good=timing.native_condition146(ws,player_ctx,
                        ws.template.actions[candidate.action_name],timing.fixed_time(ws,now))
                    if good ~= true then eligible=false end
                end
                if eligible then
                    count=count+1
                    selected=candidate
                end
            end
        end
        -- Ambiguous inputs and unexpected stance transitions must fail closed.
        if count ~= 1 then return nil end
        locked.edge=selected
        locked.reconciled_native_start146=ws.action_name
        if locked.plan then
            -- A reconciled branch is not a new scored forecast. Do not mutate
            -- the cached original plan or carry its prediction to another move.
            local plan={}
            for k,v in pairs(locked.plan) do plan[k]=v end
            plan.first=selected
            plan.aim_action=ws.template.actions[selected.action_name]
            plan.aim_action_name=selected.action_name
            if old.action_name~=selected.action_name then
                plan.decision_engine=nil
                plan.score=nil
            end
            locked.plan=plan
        end
        return selected
    end

    -- The *last* synthetic write must be backed by both the actual native
    -- InputParser protocol and the current ActionHandler branch. Core's
    -- _chain_wait is a timing helper: an entry and wait=0 are not admission.
    -- For old OFFLINE harnesses without ws.action, keep their mock-only path;
    -- live snapshots must have a positive runtime validator result.
    local function _sms_attack_admitted_next3(ws, ctx, key, expected, now)
        if not ws or not ws.action then return true end
        local function denied21(reason)
            mod._smart_melee_native_veto146=reason
            if mod._sms.attack_input_result21 then
                mod._sms.attack_input_result21(ws,now,nil,false,reason)
            end
            return false
        end
        local timing=mod._sms and mod._sms.action_timing
        if not timing or type(timing.native_attack_protocol146)~='function'
            or type(timing.native_admission146)~='function'
            or type(timing.fixed_time)~='function' then
            return denied21('native-execution-validator-missing')
        end
        local valid,raw,reason=timing.native_attack_protocol146(ws.template,key)
        if valid~=true or type(raw)~='string' then
            return denied21(reason or 'native-attack-parser-unavailable')
        end
        local t=timing.fixed_time(ws,now)
        if not t then
            return denied21('native-fixed-clock-unavailable')
        end
        -- An ambiguous starting windup cannot be claimed as the chosen edge.
        -- Require the selected native root, not an arbitrary template name.
        if (key=='start_attack' or key=='start_attack_special')
            and type(expected)~='string' then
            return denied21('native-start-windup-unknown')
        end
        local allowed,why=timing.native_admission146(ws,ctx,key,expected,t,raw)
        if allowed~=true then
            return denied21(why or 'native-handler-unobservable')
        end
        return true
    end

    -- NEXT3: Core's generic _chain_wait() contains a legacy mapping for
    -- light_attack -> action_one_release and special-light -> extra_release.
    -- The equipped native InputParser often uses *_hold=false instead. For
    -- input-specific native chain_time/chain_until tables, resolve the REAL
    -- parser raw and ask the live ActionHandler before trusting any timing.
    -- A Core 'wait=0' can be wrong in either direction; an entry is not ACK.
    local function _sms_chain_wait_next3(ws,key,now,expected)
        local wait,entry=_chain_wait(ws,key,now,expected)
        if not ws or not ws.action or not entry then return wait,entry end
        if type(entry.chain_time)~='table' and type(entry.chain_until)~='table' then
            return wait,entry
        end
        local timing=mod._sms and mod._sms.action_timing
        if not timing or not timing.parser_raw or not timing.native_chain_window146
            or not timing.native_admission146 or not timing.fixed_time then
            return nil,entry
        end
        local raw=timing.parser_raw(ws.template,key)
        local fixed=timing.fixed_time(ws,now)
        local native_elapsed=_sd_weapon_action_elapsed(ws,now)
        if not raw or not fixed or native_elapsed==nil then return nil,entry end
        local accepted=timing.native_admission146(ws,_local_player_ctx_raw(),
            key,expected,fixed,raw)
        if accepted~=true then return nil,entry end
        local elapsed=timing.real_elapsed and timing.real_elapsed(ws,native_elapsed)
            or native_elapsed/math.max(.1,tonumber(ws.time_scale) or 1)
        local legal,remaining=timing.native_chain_window146(ws,entry,raw,elapsed)
        if legal==true then
            mod._smart_melee_native_veto146=nil -- earlier Core alias veto superseded by exact raw
            return 0,entry
        end
        return legal==false and remaining or nil,entry
    end

    function _smart_melee_apply_input(input_cache, lookup, index, now, ctx, ws, training, physical)
        if not ws or not ws.melee then
            _sms_cancel_owned_input146(input_cache,lookup,index,'not-melee',ctx,ws,now)
            return false
        end
        -- Native state can outlive the player or the focused game window.
        -- Neither event authorizes a previously buffered special release.
        if not ctx or not ctx.unit or (HEALTH_ALIVE and HEALTH_ALIVE[ctx.unit]==false)
            or (mod._sg_ui_guard_active and mod._sg_ui_guard_active()) then
            _sms_cancel_owned_input146(input_cache,lookup,index,'local-context-or-ui',ctx,ws,now)
            return false
        end
        -- NEXT5: cleanup of a partially emitted special/push must be
        -- serviced before selecting any new offense, without another hook.
        if mod._sms and mod._sms.flush_special_orphan_hold_next5
            and mod._sms.flush_special_orphan_hold_next5(
                ws,now,lookup,input_cache,index) then return false end
        if mod._sms and mod._sms.flush_push_orphan_guard_next5
            and mod._sms.flush_push_orphan_guard_next5(
                ws,now,lookup,input_cache,index) then return false end
        -- Cleanup of a partially rejected owned nested release has priority
        -- over initiating any new attack. Only this existing Core cache lane
        -- may retry. Slot, epoch and physical input owners are rechecked.
        if mod._smart_melee_native_release_pending146 and mod._sms
            and mod._sms.flush_owned_native_releases146 then
            local did_cleanup=mod._sms.flush_owned_native_releases146(ws,now,lookup,
                function(key,value)
                    return lookup and lookup[key]
                        and _cache_set(input_cache,lookup,key,index,value)==true
                end)
            if did_cleanup then return false end
        end
        local ok_unit,ude=pcall(ScriptUnit.has_extension,ctx.unit,'unit_data_system')
        if not ok_unit or (ws.action and not ude) then
            -- Live native component failure is UNKNOWN, not permission to write.
            _sms_cancel_owned_input146(input_cache,lookup,index,'unit-data-unavailable',ctx,ws,now)
            return false -- native-unit-state-unavailable
        end
        if ude then
            if type(ude.read_component)~='function' then
                _sms_cancel_owned_input146(input_cache,lookup,index,'component-reader-unavailable',ctx,ws,now)
                return false
            end
            local ok_state,state,sprint=pcall(function()
                return ude:read_component('character_state'),ude:read_component('sprint_character_state')
            end)
            local ok_resim,resim=pcall(function()
                return type(ude.is_resimulating)=='function' and ude:is_resimulating()
                    or ude.is_resimulating==true
            end)
            if not ok_state or not state or not ok_resim or resim then
                _sms_cancel_owned_input146(input_cache,lookup,index,'native-state-or-resimulation',ctx,ws,now)
                return false
            end
            -- R19: the trigger admitted THIS frame's attack in sprint only
            -- after the native sprint availability of its windup and sweeps;
            -- ActionHandler then starts it or the queued input ends sprint.
            local t19=mod._melee_trigger23
            local a19=t19 and t19.active
            local sprint_attack19=a19 and a19.sprint19==true and a19.owner==ctx.unit and a19.at==now
            if state.state_name=='sprinting' and not sprint_attack19 then
                -- physical-sprint-native-passthrough: Core has already sampled
                -- manual LMB and sprint. Never synthesize an offense edge, mask
                -- SHIFT, or claim a native hit; vanilla ActionInputParser may
                -- independently cause sprint->walking for that physical input.
                local t=mod._melee_trigger23
                if t and t.observe_native_state then t:observe_native_state(ctx,ws,now,'sprinting') end
                _sms_cancel_owned_input146(input_cache,lookup,index,'native-sprinting',ctx,ws,now)
                return false
            end
            -- R11 3: an owned hold/combo survives a dodge, slide, jump or fall;
            -- native processes weapon actions in those states (no state gate in
            -- ActionHandler._validate_action), so releasing here broke the combo.
            local state_r11=state.state_name
            if not sprint_attack19 and ((state_r11~='walking' and state_r11~='dodging' and state_r11~='sliding'
                and state_r11~='jumping' and state_r11~='falling') or sprint and
                (sprint.is_sprinting==true or sprint.is_sprint_jumping==true)) then
                _sms_cancel_owned_input146(input_cache,lookup,index,'native-not-walking',ctx,ws,now)
                return false
            end
        end
        -- The entire L/H windup transaction belongs to the weapon SLOT and
        -- template which issued the initial native input. Identically named
        -- actions on another inventory slot cannot inherit its charge/release.
        mod._sms.observe_charge_lifecycle138(ctx,ws,now)
        local charge_owner=mod._smart_melee_charge_lock
        if charge_owner and charge_owner.input_lost138 then return false end
        if charge_owner and (charge_owner.template_name~=ws.template_name
            or charge_owner.slot~=ws.slot
            or not _sms_finite_time146(charge_owner.selected_t)
            or not _sms_finite_time146(now)
            or now+0.001<charge_owner.selected_t
            or (charge_owner.clock_generation21 and mod.smart_time
                and charge_owner.clock_generation21~=mod.smart_time:generation())) then
            _sms_cancel_owned_input146(input_cache,lookup,index,'weapon-slot-clock-changed',ctx,ws,now)
            return false
        end
        -- The player owns every input after leaving auto mode. A pending
        -- synthetic hold must not reappear if auto mode is enabled later.
        if mod._smart_melee_rmb_mode ~= true then
            _sms_cancel_owned_input146(input_cache,lookup,index,'automatic-mode-ended',ctx,ws,now)
            return false
        end
        if mod._auto_push_request and mod._auto_push_kind == "counter" and mod._auto_push_source == "manual"
            and not mod._physical_rmb_held then
            _clear_auto_push()
        end
        local input_trigger=mod._melee_trigger23
        local owner=input_trigger and input_trigger:busy(now) or mod._smartmelee_input_owner141(now)
        if owner then
            _sms_cancel_owned_input146(input_cache,lookup,index,'defense-or-support-owner',ctx,ws,now)
            return false
        end
        -- R11 8: a push_follow_up into a native target finder (Force Greatsword) flings only at
        -- action_end; releasing LMB earlier is its stop_input (hold_input_released, no fling).
        do
            local pf=mod._smart_melee_push_follow_r11
            if pf and pf.action==ws.action_name and type(ws.action_start_t)=='number'
                and ws.action_start_t>=pf.start and ws.action_start_t<=pf.start+1.2 and lookup.action_one_hold then
                local actions=ws.template and ws.template.actions
                local a=actions and actions[ws.action_name]
                if a and a.kind=='target_finder' then
                    return _cache_set(input_cache,lookup,'action_one_hold',index,true)==true
                end
            end
        end

        if charge_owner and auto_charge138(charge_owner)
            and mod._sms.charge_phase139(charge_owner,ctx,ws,now)=='NATIVE_START_PENDING' then
            local trigger=mod._melee_trigger23
            local a=trigger and trigger.active
            local edge=charge_owner.edge
            local plan=charge_owner.plan
            if not a or a.commitment139~=charge_owner or not plan or not edge
                or not trigger:commit(ctx,ws,now,a.status,plan.aim_action) then
                mod._sms.relinquish_charge138(ctx,ws,now,'pending-hold-not-admitted')
                return false
            end
            local key=edge.start_chain_key or (edge._sms_special_lane and 'start_attack_special' or 'start_attack')
            if not _sms_attack_admitted_next3(ws,ctx,key,edge.start_action,now) then
                mod._sms.relinquish_charge138(ctx,ws,now,'pending-native-admission-denied')
                return false
            end
            local raw=edge._sms_special_lane and 'weapon_extra_hold' or 'action_one_hold'
            local accepted=lookup[raw] and _sms_batch_write_next6(input_cache,lookup,index,now,ws,
                {{key=raw,value=true}},charge_owner.request21)
            if not accepted then mod._sms.relinquish_charge138(ctx,ws,now,'pending-hold-write-denied') end
            return accepted==true
        end
        -- NEXT46: a release is an intent, not a native transition. Never
        -- regenerate it, or re-hold the same windup, on parser polling.
        if mod._sms.observe_release_fence138(ctx,ws,now) then return false end
        -- Continue an already OWNED, source-rooted multi-step native sequence
        -- before reconsidering a fresh offensive plan. An input owner, defense
        -- or manual takeover above can cancel it at any time.
        if mod._smart_melee_chain_tx146 and mod._sms.native_chain_tick146 then
            local tx_status=mod._sms.status(now)
            local trigger=mod._melee_trigger23
            if trigger and trigger.active then
                tx_status=trigger.active.status
                local tx=mod._smart_melee_chain_tx146
                local step=tx.path[tx.step]
                local action=step and ws.template.actions[step.to]
                local sweep=action and action.kind=='sweep' and action or ws.template.actions[tx.goal]
                if not trigger:commit(ctx,ws,now,tx_status,sweep) then
                    _sms_cancel_owned_input146(input_cache,lookup,index,'trigger-commit-veto',ctx,ws,now)
                    return false
                end
                tx_status=trigger.active.status
            end
            if mod._smart_melee_chain_tx146.trigger_owned and not (trigger and trigger.active) then
                mod._sms.cancel_native_chain146('trigger-permission-expired',ws,now)
                return false
            end
            local answer=mod._sms.native_chain_tick146(ws,tx_status,now,lookup,
                function(key,value)
                    return _cache_set(input_cache,lookup,key,index,value)==true
                end,
                function(ops,route)
                    if type(mod.smartmelee_input_batch_next6)~='function' then return nil end
                    return mod.smartmelee_input_batch_next6(input_cache,lookup,index,
                        ws,ops,now,{ctx=ctx,epoch=mod._intent_epoch or 0,
                            slot=ws.slot,template=ws.template,native_admitted=true,
                            release_route=route})
                end)
            if answer~=nil then return answer end
        end
        -- Finish a previous automated hold through the weapon's own release
        -- transition. Do not fire a defensive/utility special just to release it.
        local owned_hold=mod._smart_melee_special_hold_action
        if owned_hold then
            -- In particular, a different weapon may define the SAME action
            -- name. No hold, delayed release or grace pulse may cross slots.
            if (mod._sms.owns_special_hold146 and not mod._sms.owns_special_hold146(ws))
                or type(now)~='number' or now~=now or now==math.huge or now==-math.huge
                or (mod._smart_melee_special_hold_start146 and
                    (now+0.001<mod._smart_melee_special_hold_start146 or
                     now-mod._smart_melee_special_hold_start146>2.5)) then
                _sms_cancel_owned_input146(input_cache,lookup,index,'special-hold-context',ctx,ws,now)
                return false
            end
            if ws.action_name==owned_hold then
                -- The first synthetic press is NOT evidence that the native
                -- special-start action ran. Once observed, the hold must be
                -- present for at least one parser frame before native release.
                if mod._smart_melee_special_hold_chain146
                    and not mod._smart_melee_special_hold_observed146 then
                    mod._smart_melee_special_hold_observed146=now
                    mod._smart_melee_special_hold_until=math.max(
                        mod._smart_melee_special_hold_until or 0,now+_fixed_step()*1.5)
                end
                local settings=_current_action_settings(ws)
                if now<(mod._smart_melee_special_hold_until or math.huge) then
                    -- A selected special guard is one bounded transaction. Do
                    -- not resume offense or forget its raw hold between frames.
                    if lookup.weapon_extra_hold then
                        _cache_set(input_cache,lookup,'weapon_extra_hold',index,true)
                    end
                    return true
                end
                -- Slabshield native action_weapon_special is a BLOCK with
                -- stop_input='special_action_release'. It has no corresponding
                -- allowed_chain_actions entry; treating it as a chain leaves
                -- the player stuck in special guard without the release key.
                if settings and settings.stop_input=='special_action_release' then
                    local edge={kind='special_release',chain_key='special_action_release',
                        action_name=owned_hold}
                    local released=mod._sms.special_input(input_cache,lookup,index,now,edge,ws)
                    if released then return true end
                    -- Never synthesize an unrecognized input. Give control
                    -- back if the only release input is not observable.
                    mod._sms.clear_owned_special_hold146()
                    return false
                end
                local releases=mod._sms.chain_entries(settings,'special_action_release')
                if #releases>0 then
                    for i=1,#releases do
                        local target=releases[i].action_name
                        if ws.template.actions and ws.template.actions[target] then
                            local wait,entry=_sms_chain_wait_next3(ws,'special_action_release',now,target)
                            if entry then
                                local edge={kind='special_release',chain_key='special_action_release',
                                    action_name=target,_sms_native_chain_admitted=true}
                                if mod._sms.special_chain_ready(ws,edge,wait)
                                    and mod._sms.special_input(input_cache,lookup,index,now,edge,ws) then
                                    return true
                                end
                            end
                        end
                    end
                    -- A state-dependent chain may be blocked; do not force it.
                    -- Bounded extra wait avoids turning a momentary delay into
                    -- an unending synthetic special hold.
                    local overdue=now-(mod._smart_melee_special_hold_until or now)
                    if overdue<0.65 then
                        if lookup.weapon_extra_hold then
                            _cache_set(input_cache,lookup,'weapon_extra_hold',index,true)
                        end
                        return true
                    end
                end
                mod._sms.clear_owned_special_hold146()
                return false
            end
            -- A prior hold is not owned once a different native action starts.
            -- In particular do not replay its delayed release on a new weapon.
            if mod._smart_melee_special_hold_start146 and
                (ws.action_name==nil or ws.action_name=='none' or ws.action_name=='action_wield') and
                now-mod._smart_melee_special_hold_start146<0.30 then
                -- One buffered native start may take a few parser frames.
                if lookup.weapon_extra_hold then
                    _cache_set(input_cache,lookup,'weapon_extra_hold',index,true)
                end
                return true
            end
            mod._sms.clear_owned_special_hold146()
        end
        -- When a source windup is ambiguous or rejected, never replace the
        -- committed L/H with a newly scored attack midway through that windup.
        -- Leave the native action to recover, or hand control back to the player.
        local unresolved=mod._smart_melee_unresolved_windup146
        if unresolved then
            if mod._sms.same_unresolved139(unresolved,ctx,ws) then
                return false
            end
            mod._smart_melee_unresolved_windup146=nil
        end
        local trigger23=mod._melee_trigger23
        local auto23=trigger23 and trigger23.active
        local status, status_reason
        if auto23 then status=auto23.status
        else status,status_reason=mod._sms.status(now) end
        local aim_ready = status ~= nil
        if status_reason == "unavailable" then aim_ready = true end
        if status and status.unit then mod._smart_melee_target_unit = status.unit end

        local charge26=mod._sms.power_charge26
        local windup138=_current_action_settings(ws)
        if auto23 and windup138 and (windup138.kind=='windup' or windup138.kind=='block_windup') then
            local lock=mod._smart_melee_charge_lock
            if not mod._smart_melee_chain_tx146 and not mod._sms.observe_owned_windup138(lock,ctx,ws,now) then
                return false
            end
        end
        if charge26 then
            local handled=charge26.pending_input(input_cache,lookup,index,ws,status,now,ctx,auto23)
            if handled~=nil then return handled end
        end
        -- NEXT46: preserve the already admitted move across native windup.
        -- Replanning may yield nil at the cooperative deadline, or choose a
        -- different route; neither invalidates an existing native commitment.
        local committed46=mod._smart_melee_charge_lock
        local native46=_current_action_settings(ws)
        local committed_plan46=committed46 and committed46.plan and committed46.edge
            and (committed46.kind=='light' or committed46.kind=='heavy')
            and native46 and (native46.kind=='windup' or native46.kind=='block_windup')
            and (not committed46.target19 or status and status.unit==committed46.target19
                and HEALTH_ALIVE[committed46.target19]) and committed46.plan
        local plan = committed_plan46 or (auto23 and auto23.plan or mod._sms.update_plan(ws, status, now))
        if not plan and charge26 then plan=charge26.saved_plan(ws,status,now) end
        if plan and plan.aim_action and ws.action and mod._sms.action_timing
            and mod._sms.action_timing.sprint_action_readiness146 then
            local ready=mod._sms.action_timing.sprint_action_readiness146(ws,ctx,plan.aim_action,now)
            if ready~=true then
                -- Suppress only SmartMelee-generated input, never raw physical
                -- LMB: ActionHandler alone determines the native transition.
                _sms_cancel_owned_input146(input_cache,lookup,index,'native-sprint-readiness',ctx,ws,now)
                return false
            end
        end
        -- Hold the chosen move across native start-attack -> windup. A fresh target
        -- evaluation must not silently change the charge after the player action began.
        if ws.action_name ~= mod._smart_melee_last_runtime_action then
            mod._smart_melee_last_runtime_action = ws.action_name
            local runtime_settings=_current_action_settings(ws)
            if not runtime_settings or (runtime_settings.kind~="windup" and runtime_settings.kind~="block_windup") then
                mod._smart_melee_charge_lock = nil
            end
        end
        -- Once a buffered Weapon Special has been emitted, do not race it with a synthetic L/H on
        -- the following frame. Wait until special_post_policy observes the real runtime ACK or turns
        -- the transaction into an explicit normal-L/H fallback. Defense ownership above can still
        -- interrupt this wait when a real incoming hit requires it.
        if mod._smart_melee_special_post ~= nil or
            (mod._sms.direct_post146 and mod._sms.direct_post146(ws,now)) or
            (mod._sms.shock_direct_post137 and mod._sms.shock_direct_post137(ws, now)) then
            _smart_melee_suppress_lmb(input_cache, lookup, index)
            return false
        end
        -- The observer follows the actual terminal independently. Preserve
        -- the final sweep overlap, then let the ordinary native chain checks
        -- admit a follow-up when the current template permits one.
        local current = _current_action_settings(ws)
        local timing=mod._sms.action_timing
        local recovering=mod._smart_melee_direct_recovery146
        if recovering and ws.action_name==recovering.action_name
            and ws.action_start_t==recovering.native_action_start
            and ws.action_context_id146==recovering.native_context146
            and recovering.template_name==ws.template_name
            and recovering.epoch==(mod._intent_epoch or 0) then
            local sweep_state,allow_chain
            if ws.action and timing and timing.sweep_state143 then
                local state,_,allowed=timing.sweep_state143(ws,ctx)
                sweep_state,allow_chain=state,allowed
                if current and current.kind=='sweep' and allow_chain~=true then return false end
            end
            if not recovering.window_seen_at or not current or not timing or not timing.departure_ready
                or not timing.departure_ready(current,nil,
                    timing.real_elapsed(ws,_sd_weapon_action_elapsed(ws,now)),ws.time_scale,nil,_fixed_step(),sweep_state) then
                _smart_melee_suppress_lmb(input_cache, lookup, index)
                return false
            end
        end
        -- Optional route/reset/special inputs share the same damage-window
        -- boundary as normal L/H. Their native early links may be legal even
        -- while the ongoing sweep can still hit. Defense runs upstream.
        local departure=plan and plan.first
        local optional=plan and plan.chain_route146 or departure
            and departure.kind~='light' and departure.kind~='heavy'
            and departure.kind~='push_follow_up'
        if optional and current and current.kind=='sweep' and timing and timing.offensive_departure143
            and not timing.offensive_departure143(ws,ctx,current,nil,
                timing.real_elapsed(ws,_sd_weapon_action_elapsed(ws,now)),nil,_fixed_step()) then
            return false
        end
        -- New tactical chain goal must be proven in the CURRENT source root,
        -- not an arbitrary action name from an old planned combo. It is armed
        -- only while this canonical offense lane owns the native input.
        if not committed_plan46 and plan and plan.chain_route146 and mod._sms.begin_native_chain146 then
            local route=plan.chain_route146
            -- A source route is not executable if an input in a LATER step is
            -- absent from the live input-service cache. Reject before arming
            -- or committing a fresh ownership token; never leave a half-chain.
            local all_available=type(route.path)=='table' and #route.path>0
            if all_available then
                for i=1,#route.path do
                    local edge=route.path[i]
                    if not edge or not lookup[edge.raw] or (edge.guard_raw and not lookup[edge.guard_raw])
                        or (edge.multi_release and not lookup.action_two_hold) then
                        all_available=false
                        break
                    end
                end
            end
            if all_available then
                local first_step=route.path and route.path[1]
                if auto23 and not trigger23:commit(ctx,ws,now,status,route.action,first_step and first_step.key) then
                    return false
                end
                local admitted=mod._sms.begin_native_chain146(ws,route.path,route.goal,status,now)
                if admitted then
                    mod._smart_melee_plan_cache_key=nil
                    return mod._sms.native_chain_tick146(ws,status,now,lookup,
                        function(key,value)
                            return _cache_set(input_cache,lookup,key,index,value)==true
                        end,
                        function(ops,route)
                            if type(mod.smartmelee_input_batch_next6)~='function' then return nil end
                            return mod.smartmelee_input_batch_next6(input_cache,lookup,index,
                                ws,ops,now,{ctx=ctx,epoch=mod._intent_epoch or 0,
                                    slot=ws.slot,template=ws.template,native_admitted=true,
                                    release_route=route})
                        end)==true
                end
            end
        end
        if not plan or not plan.first or plan.first.kind=='native_route' then return false end
        local fresh_plan27=plan
        local edge = plan.first
        local locked = mod._smart_melee_charge_lock
        -- A committed native windup may not silently migrate into another
        -- windup without a fresh start/ACK and an explicit player choice.
        if locked and locked.reconciled_native_start146
            and ws.action_name~=locked.reconciled_native_start146 then
            mod._smart_melee_charge_lock=nil
            _smart_melee_suppress_lmb(input_cache,lookup,index)
            return false
        end
        -- Re-evaluate at a legal windup boundary when the user changes target or
        -- the existing victim dies. Do not reset/charge a new native action here.
        if locked and locked.target19 then
            if not status then
                if auto_charge138(locked) then
                    mod._sms.relinquish_charge138(ctx,ws,now,'target-status-unknown')
                    return false
                end
                mod._smart_melee_charge_lock=nil;locked=nil
            elseif status.unit~=locked.target19 or HEALTH_ALIVE[locked.target19]==false then
                if auto_charge138(locked) then
                    mod._sms.relinquish_charge138(ctx,ws,now,'target-changed-or-dead')
                    return false
                end
                mod._smart_melee_charge_lock=nil;locked=nil
            end
        end
        if locked and locked.template_name == ws.template_name and
            (locked.kind == "heavy" or locked.kind == "light") and locked.edge and
            _current_action_settings(ws) and (_current_action_settings(ws).kind=="windup" or _current_action_settings(ws).kind=="block_windup") then
            -- A stance/branch change can invalidate the original windup's edge.
            -- Keep a commitment only while that exact native chain still exists.
            local key=locked.edge.chain_key or (locked.kind=="heavy" and "heavy_attack" or "light_attack")
            if locked.edge._sms_special_lane and not locked.edge.chain_key then key=key.."_special" end
            local _,native_entry=_sms_chain_wait_next3(ws,key,now,locked.edge.action_name)
            if not native_entry or (locked.edge.start_action and
                    locked.edge.start_action ~= ws.action_name) then
                -- An entry can exist but still refer to the WRONG windup:
                -- _chain_wait returns (nil, entry) for native-branch-mismatch.
                -- Resolve against the actual observed ActionHandler windup.
                local rebound=mod._sms.reconcile_started_windup146(ws,locked,now,ctx)
                if rebound then
                    key=rebound.chain_key
                    _,native_entry=_sms_chain_wait_next3(ws,key,now,rebound.action_name)
                else
                    native_entry=nil -- no silent fallback to the wrong edge
                end
            end
            if native_entry then
                edge=locked.edge;plan=locked.plan or plan
                mod._smart_melee_plan=plan
            else
                -- Stop synthetic input after an unrecognized/ambiguous native
                -- start, rather than silently choosing a new heavy attack.
                if locked.edge.start_action and
                    locked.edge.start_action ~= ws.action_name then
                    mod._smart_melee_unresolved_windup146=mod._sms.unresolved_scope139(ctx,ws)
                    mod._smart_melee_charge_lock=nil
                    _smart_melee_suppress_lmb(input_cache,lookup,index)
                    return false
                end
                mod._smart_melee_charge_lock=nil;locked=nil
                if committed_plan46 then
                    -- Native branch disappeared: do not replay the obsolete
                    -- edge, or start a different route in this windup.
                    mod._smart_melee_unresolved_windup146=mod._sms.unresolved_scope139(ctx,ws)
                    _smart_melee_suppress_lmb(input_cache,lookup,index)
                    return false
                end
            end
        end
        if charge26 then
            plan=charge26.refine(ws,status,now,ctx,plan,fresh_plan27)
            if plan.power_charge26_cancel then
                return charge26.cancel(input_cache,lookup,index,ws,now,plan.power_charge26_cancel)
            end
            edge=plan.first
            locked=mod._smart_melee_charge_lock
        end
        if current and timing and timing.offensive_departure143
            and (edge.kind=='light' or edge.kind=='heavy' or edge.kind=='push_follow_up')
            and not timing.offensive_departure143(ws,ctx,current,edge.start_entry or edge.entry,
                timing.real_elapsed and timing.real_elapsed(ws,_sd_weapon_action_elapsed(ws,now))
                    or _sd_weapon_action_elapsed(ws,now),
                timing.parser_raw(ws.template,edge.start_chain_key or edge.chain_key or edge.kind),_fixed_step()) then
            return true -- wait without issuing an early offensive chain input
        end
        local actions = ws.template and ws.template.actions or {}
        local aim_action = actions[edge.action_name] or plan.aim_action
        local edge_action = edge and actions[edge.action_name] or nil
        local special_behavior = (edge.kind == "special" or edge.kind == "special_hold")
            and (edge._sms_special_behavior or mod._sms.special_behavior(edge, edge_action, actions, plan.context)) or nil
        if special_behavior=="activation" and plan.context.persistent_mode_after_action18
            and (not ws.slot_component or ws.slot_component.special_active~=false) then
            mod._smart_melee_plan_cache_key=nil
            return false
        end
        -- No automatic start/continuation based on the wide preview sensor or a
        -- stale plan. Physical LMB uses the same canonical native executor below.
        if auto23 then
            local attack_action = aim_action and aim_action.kind=="sweep" and aim_action or plan.aim_action
            local chain_key=edge.start_chain_key or edge.chain_key
            if not trigger23:commit(ctx,ws,now,status,attack_action,chain_key) then
                trigger23.previous=auto23
                trigger23:cancel_if_owned(ctx,ws,now,physical,input_cache,lookup,index)
                return false
            end
        end
        -- Normalize before resource vetoes too: a manual hold must not race the
        -- same policy that makes auto input wait for a safe fallback plan.
        if aim_ready and (edge.kind=="light" or edge.kind=="heavy") then
            _smart_melee_suppress_lmb(input_cache,lookup,index)
        end
        edge._sms_special_behavior = special_behavior
        if edge._sms_special_lane and mod._sms.is_mechanicus_power_sword_template(plan.context) then
            local committed=current and (current.kind=="windup" or current.kind=="block_windup") and
                (current.activate_special_during_windup==true or current.start_input=="start_attack_special")
            if not committed then
                local live=mod._sms.runtime_special_state(ws)
                local budget_ctx={}
                for k,v in pairs(plan.context or {}) do budget_ctx[k]=v end
                budget_ctx.special_charges=live.charges
                budget_ctx.special_charge_required=live.required
                budget_ctx.special_max_charges=live.max_charges
                budget_ctx.special_lane_committed=false
                budget_ctx.now=now
                budget_ctx.status=status
                budget_ctx.target_health=mod._sms.target_health and status and mod._sms.target_health(status.unit)
                    or budget_ctx.target_health
                local reserve,budget=(mod._sms.economy19 or mod._sms.policy18).reserve(budget_ctx)
                local admissible=not mod._sms.economy19 or mod._sms.economy19.validate(budget_ctx,edge,plan.decision_engine)
                if budget<=0 or live.ready==false or not admissible then
                    mod._smart_melee_plan=nil;mod._smart_melee_plan_cache_key=nil
                    mod._smart_melee_charge_lock=nil
                    mod._smart_melee_force_normal_attack=true
                    if now>=(mod._resource_veto_log18 or 0) then
                        mod._resource_veto_log18=now+1
                        mod:info("SMARTMELEE RESOURCE18 veto-new-spend charges=%s reserve=%s",
                            tostring(live.charges),tostring(reserve))
                    end
                    return false
                end
            end
        end
        -- A missing SmartAiming target must never consume a real physical LMB merely
        -- because the Arc solver happened to plan a non-executable energise action.
        if special_behavior == "activation" and not aim_ready
            and mod._sms.is_arc_maul_template(plan.context) then return false end
        -- Special transactions suppress competing primary input only once
        -- their own native key batch has succeeded.
        if (edge._sms_special_lane and edge.kind~="special" and edge.kind~="special_hold")
            or edge.kind == "reset" or edge.kind == "push" then
            _smart_melee_suppress_lmb(input_cache, lookup, index)
        end
        -- Arc manual-off must also work when there is no valid aiming target.
        if not aim_ready and special_behavior ~= "deactivation" then return false end
        local setup_edge = special_behavior == "activation"
        local preparation_edge = setup_edge or special_behavior == "mode_toggle"
            or special_behavior == "deactivation"
        local damaging=not preparation_edge and aim_action and aim_action.kind=='sweep'
        if damaging and not mod._sms.sweep_target146(ws,aim_action,status) then
            if charge26 and locked and locked.charge26 then
                return charge26.cancel(input_cache,lookup,index,ws,now,'out-of-reach')
            end
            return false
        end
        if preparation_edge and status and aim_action and tonumber(status.distance)
            and tonumber(status.distance)>mod._sms.aim_distance(aim_action)+.05 then return false end
        if not current then
            if edge.kind == "special" or edge.kind == "special_hold" then
                return mod._sms.special_input(input_cache, lookup, index, now, edge, ws, plan.context)
            end
            if (edge.kind == "light" or edge.kind == "heavy") and now >= (mod._smart_melee_attack_next_t or 0) then
                local start_key=edge.start_chain_key or (edge._sms_special_lane and 'start_attack_special' or 'start_attack')
                local request=mod._sms.request_attack21 and mod._sms.request_attack21(ws,edge,now,plan)
                if ws.action and not request then return false end
                if not _sms_attack_admitted_next3(ws,ctx,start_key,edge.start_action,now) then
                    if mod._sms.attack_input_result21 then mod._sms.attack_input_result21(ws,now,nil,false,mod._smart_melee_native_veto146 or 'native-start-admission-denied') end
                    return false
                end
                local transaction={template_name=ws.template_name,kind=edge.kind,edge=edge,plan=plan,
                    request21=request,
                    selected_t=now,selected_fixed_t21=timing and timing.fixed_time(ws,now),
                    clock_generation21=mod.smart_time and mod.smart_time:generation(),
                    simulation137=ws.action_simulation_generation,owner137=ctx.unit,
                    slot=ws.slot,target19=status and status.unit}
                mod._smart_melee_charge_lock=transaction
                local started
                if edge._sms_special_lane then
                    started=_smart_melee_press_special_attack(input_cache, lookup, index, now, edge.kind == "heavy", ws, edge,request)
                else
                    started=_smart_melee_press_attack(input_cache, lookup, index, now, edge.kind == "heavy", ws, edge,request)
                end
                if not started and mod._smart_melee_charge_lock==transaction then
                    mod._smart_melee_charge_lock=nil
                end
                return started==true
            end
            return false
        end

        if current.kind == "windup" or current.kind == "block_windup" then
            local attack_request139
            if (edge.kind=='light' or edge.kind=='heavy') and mod._sms.request_attack21 then
                attack_request139=mod._sms.request_attack21(ws,edge,now,plan,locked)
                if ws.action and not attack_request139 then return false end
            end
            if ws.action and (edge.kind=='light' or edge.kind=='heavy') then
                local key=edge.chain_key or (edge.kind=='heavy' and 'heavy_attack' or 'light_attack')
                local valid=timing and timing.native_attack_protocol146
                    and timing.native_attack_protocol146(ws.template,key)
                if valid~=true then
                    mod._smart_melee_native_veto146='native-windup-parser-unsupported'
                    if mod._sms.attack_input_result21 then mod._sms.attack_input_result21(ws,now,nil,false,mod._smart_melee_native_veto146) end
                    _sms_cancel_owned_input146(input_cache,lookup,index,'windup-parser-unsupported',ctx,ws,now)
                    return false
                end
            end
            -- A light is still a hold-until-native-release transaction. Auto input
            -- must not release early, and physical LMB must not turn it into heavy.
            if edge.kind=="light" or edge.kind=="heavy" then
                local key=edge._sms_special_lane and "weapon_extra_hold" or "action_one_hold"
                -- Cache ownership is scoped to this fixed-frame index. Refresh
                -- the hold through the same Core transaction as its release;
                -- a raw TRUE write has no lease and is correctly rejected as
                -- foreign input when the selected Light/Heavy releases it.
                if not lookup[key] or not _sms_batch_write_next6(
                    input_cache,lookup,index,now,ws,{{key=key,value=true}},attack_request139) then
                    return false
                end
            end
            if edge._sms_special_lane then
                local chain_key = edge.chain_key or (edge.kind == "heavy" and "heavy_attack_special" or "light_attack_special")
                local wait, entry = _sms_chain_wait_next3(ws, chain_key, now, edge.action_name)
                if entry then
                    local ready = wait ~= nil and wait <= _fixed_step() * 0.80 + 0.006
                    if edge.kind == "heavy" then
                        local p3_ctx = plan and plan.context or nil
                        local p3 = mod._sms.is_mechanicus_power_sword_template(p3_ctx)
                        local target_hold = 0
                        local engine_hold = plan.decision_engine and tonumber(edge._sms_charge_hold) or
                            (locked and locked.edge and tonumber(locked.edge._sms_charge_hold))
                        if engine_hold then
                            target_hold = math.max(0.05,engine_hold)
                        elseif p3 then
                            local scene = p3_ctx.scene or {}
                            local durable = p3_ctx.monster or p3_ctx.captain_like or p3_ctx.hard_armor
                                or (tonumber(scene.boss) or 0) > 0 or (tonumber(scene.hard) or 0) > 0
                            local elite = p3_ctx.high or (tonumber(scene.elite) or 0) > 0
                            target_hold = durable and CFG.SMART_MELEE_POWER_SWORD_CHARGE_BOSS
                                or (elite and CFG.SMART_MELEE_POWER_SWORD_CHARGE_ELITE
                                    or CFG.SMART_MELEE_POWER_SWORD_CHARGE_OTHER)
                        end
                        local scale=tonumber(ws.time_scale)
                        local domain=(p3 or edge._sms_charge_clock26=='fixed') and 'fixed' or 'action'
                        local elapsed
                        if domain=='fixed' then
                            elapsed=charge26 and charge26.elapsed(ws,now)
                        else
                            elapsed=_sd_weapon_action_elapsed(ws,now)
                        end
                        target_hold = mod._sms.adaptive_charge_hold(ws, edge, ctx,
                            plan and plan.context, now, target_hold)
                        -- A first legal heavy chain (0.8s for the opening p3 windup) is NOT
                        -- the fully-charged attack. Hold until the tactical windup target.
                        local discharge=ready and timing and timing.hold_threshold138
                            and timing.hold_threshold138(elapsed,target_hold,scale,_fixed_step(),domain)==true
                        if discharge and timing and timing.native_hold_ready146 then
                            local hold_ready=timing.native_hold_ready146(ws.template,'heavy_attack_special',
                                'weapon_extra_hold',locked and (locked.selected_fixed_t21
                                    or (ws.action==nil and locked.selected_t)),timing.fixed_time(ws,now),_fixed_step())
                            if hold_ready~=true then discharge=false end
                        end
                        if discharge and mod._sms.economy19 and edge._sms_future_stacks19 then
                            local be=ctx and ctx.unit and ScriptUnit.has_extension(ctx.unit,"buff_system")
                            local actual=mod._sms.economy19.live_stacks(be)
                            mod._last_charge_evidence19={expected=edge._sms_future_stacks19,observed=actual,
                                elapsed=elapsed,hold=target_hold,at=now}
                            local grace_end=math.min(target_hold+.12,tonumber(edge._sms_charge_deadline26) or math.huge)
                            if actual and actual<edge._sms_future_stacks19 and elapsed<grace_end then discharge=false end
                        end
                        if discharge then
                            discharge = mod._sms.release_state_gate(ws, entry, ctx, now, true,'weapon_extra_hold')
                        end
                        if discharge and not _sms_attack_admitted_next3(ws,ctx,chain_key,edge.action_name,now) then
                            _sms_cancel_owned_input146(input_cache,lookup,index,'special-discharge-admission',ctx,ws,now)
                            return false
                        end
                        if not discharge and lookup.weapon_extra_hold
                            and not _sms_batch_write_next6(input_cache,lookup,index,now,ws,
                                {{key='weapon_extra_hold',value=true}},attack_request139) then return false end
                        if discharge then
                            if not (p3 and locked and locked.release_requested26) then
                                if p3 then mod:info("SMARTMELEE POWER-SWORD charged-heavy elapsed=%.3f target=%.3f action=%s",
                                    elapsed, target_hold, tostring(edge.action_name or "-")) end
                            end
                            -- Keep the selected move until the native sweep acknowledges it.
                            local released=_smart_melee_release_special_attack(input_cache, lookup, index, true, ws, edge, now,plan,attack_request139)
                            if not released then return false end
                            if p3 and locked and locked.charge26 and not locked.release_requested26 then
                                locked.release_requested26=now
                                local evidence=mod._last_charge_evidence19 or {}
                                mod:info("SMARTMELEE CHARGE26 release-request action=%s elapsed_real=%.3f hold_real=%.3f expected_stacks=%s observed_stacks=%s",
                                    tostring(edge.action_name),elapsed,target_hold,
                                    tostring(edge._sms_future_stacks19),tostring(evidence.observed))
                            end
                            if not p3 then mod._smart_melee_charge_lock=nil end
                            if not (locked and locked.release_requested26) then
                                mod._smart_melee_release_receipt46=release_receipt138(ctx,ws,now,locked)
                            end
                            return released
                        end
                        return true
                    elseif ready and mod._sms.release_state_gate(ws, entry, ctx, now, true,mod._sms.action_timing.parser_raw(ws.template,'light_attack_special')) then
                        if not _sms_attack_admitted_next3(ws,ctx,chain_key,edge.action_name,now) then
                            _sms_cancel_owned_input146(input_cache,lookup,index,'special-light-admission',ctx,ws,now)
                            return false
                        end
                        local new_release=not (locked and locked.charge26 and locked.release_requested26)
                        local released=_smart_melee_release_special_attack(input_cache, lookup, index, false, ws, edge, now,plan,attack_request139)
                        if not released then return false end
                        if new_release then
                            if locked and locked.charge26 then
                                locked.release_requested26=now
                                mod:info("SMARTMELEE CHARGE26 release-request action=%s kind=quick elapsed_real=%.3f",
                                    tostring(edge.action_name),charge26.elapsed(ws,now) or 0)
                            end
                        end
                        if not (locked and locked.release_requested26) then
                            mod._smart_melee_release_receipt46=release_receipt138(ctx,ws,now,locked)
                        end
                        return released
                    end
                end
                return false
            end

            -- Standard LMB windup.
            if edge.kind == "heavy" then
                local wait, entry = _sms_chain_wait_next3(ws, "heavy_attack", now, edge.action_name)
                if entry then
                    local ready = wait ~= nil and wait <= _fixed_step() * 0.80 + 0.006
                    local hold = plan.decision_engine and tonumber(edge._sms_charge_hold) or
                        (locked and locked.edge and tonumber(locked.edge._sms_charge_hold))
                    if hold then
                        local scale = tonumber(ws.time_scale)
                        local elapsed = _sd_weapon_action_elapsed(ws, now)
                        hold = mod._sms.adaptive_charge_hold(ws, edge, ctx, plan and plan.context, now, hold)
                        ready = ready and _sms_finite_time146(scale) and scale>0
                            and _sms_finite_time146(elapsed) and elapsed>=0 and _sms_finite_time146(hold)
                            and timing and timing.hold_threshold138
                            and timing.hold_threshold138(elapsed,hold,scale,_fixed_step(),'action')==true
                    end
                    if ready and timing and timing.native_hold_ready146 then
                        local hold_ready=timing.native_hold_ready146(ws.template,'heavy_attack',
                            'action_one_hold',locked and (locked.selected_fixed_t21
                                or (ws.action==nil and locked.selected_t)),timing.fixed_time(ws,now),_fixed_step())
                        if hold_ready~=true then ready=false end
                    end
                    if ready then ready = mod._sms.release_state_gate(ws, entry, ctx, now, true,'action_one_hold') end
                    if ready and not _sms_attack_admitted_next3(ws,ctx,'heavy_attack',edge.action_name,now) then
                        _sms_cancel_owned_input146(input_cache,lookup,index,'heavy-admission',ctx,ws,now)
                        return false
                    end
                    if not lookup.action_one_hold then return false end
                    local ops={{key='action_one_hold',value=not ready}}
                    if ready and lookup.action_one_release then
                        ops[#ops+1]={key='action_one_release',value=true}
                    end
                    if not _sms_batch_write_next6(input_cache,lookup,index,now,ws,ops,attack_request139) then return false end
                    if ready then
                        mod._sms.note_attack_intent(ws,edge,now,plan,attack_request139)
                        -- Native action change clears the commitment after acknowledgement.
                        mod._sms.note_normal_attack_injected(ws, edge, now)
                        mod._sms.swing_input_written146(ws,edge,now,'action_one_hold')
                        mod._smart_melee_release_receipt46=release_receipt138(ctx,ws,now,locked)
                    _mark_injection("smart-melee-heavy-release")
                    end
                    return true
                end
            elseif edge.kind == "light" then
                local wait, entry = _sms_chain_wait_next3(ws, "light_attack", now, edge.action_name)
                if entry and wait ~= nil and wait <= _fixed_step() * 0.80 + 0.006
                    and mod._sms.release_state_gate(ws, entry, ctx, now, true,mod._sms.action_timing.parser_raw(ws.template,'light_attack')) then
                    if not _sms_attack_admitted_next3(ws,ctx,'light_attack',edge.action_name,now) then
                        _sms_cancel_owned_input146(input_cache,lookup,index,'light-admission',ctx,ws,now)
                        return false
                    end
                    if not lookup.action_one_hold then return false end
                    local ops={{key='action_one_hold',value=false}}
                    if lookup.action_one_release then
                        ops[#ops+1]={key='action_one_release',value=true}
                    end
                    if not _sms_batch_write_next6(input_cache,lookup,index,now,ws,ops,attack_request139) then return false end
                    mod._sms.note_attack_intent(ws,edge,now,plan,attack_request139)
                    -- Keep the selected light until the native action acknowledges it.
                    mod._sms.note_normal_attack_injected(ws, edge, now)
                    mod._sms.swing_input_written146(ws,edge,now,'action_one_hold')
                    mod._smart_melee_release_receipt46=release_receipt138(ctx,ws,now,locked)
                    _mark_injection("smart-melee-light-release")
                    return true
                end
            end
            -- A legal weapon-special can also branch from some windups.
            if edge.kind == "special" or edge.kind == "special_hold" or edge.kind == "special_release" then
                local wait, entry = _sms_chain_wait_next3(ws, edge.chain_key, now, edge.action_name)
                local ready = entry and mod._sms.special_chain_ready(ws, edge, wait)
                if ready then
                    edge._sms_runtime_wait = wait
                    return mod._sms.special_input(input_cache, lookup, index, now, edge, ws, plan.context)
                end
            end
            return false
        end

        if current.kind == "block" then
            if edge.kind == "push" then
                local wait, entry = _sms_chain_wait_next3(ws, "push", now, edge.action_name)
                if entry and wait ~= nil and wait <= _fixed_step() * 0.80 + 0.006 then
                    return mod._sms.push_input(input_cache, lookup, index, now, ws, edge)
                end
                return false
            elseif edge.kind == "special" or edge.kind == "special_hold" then
                local wait, entry = _sms_chain_wait_next3(ws, edge.chain_key, now, edge.action_name)
                local ready = entry and mod._sms.special_chain_ready(ws, edge, wait)
                if ready then
                    edge._sms_runtime_wait = wait
                    return mod._sms.special_input(input_cache, lookup, index, now, edge, ws, plan.context)
                end
            end
            -- For L/H after a reset, release the one short block pulse. The native action parser
            -- returns to the base/start-attack lane and the plan is rebuilt next frame.
            return false
        end

        if current.kind == "push" then
            if edge.kind == "push_follow_up" then
                -- R11 8: native push_follow_up is a duration element (0.25-0.3 s) that starts
                -- with the push input; one frame without action_one_hold stops it for good.
                -- Hold LMB on every frame from push start, not one frame at chain time.
                local _,entry=_sms_chain_wait_next3(ws,'push_follow_up',now,edge.action_name)
                if not entry then return false end
                local timing=mod._sms.action_timing
                local elapsed=timing and timing.native_elapsed21 and timing.native_elapsed21(ws,now)
                local def=ws.template and ws.template.action_inputs and ws.template.action_inputs.push_follow_up
                local el=def and def.input_sequence and def.input_sequence[1]
                local duration=type(el)=='table' and tonumber(el.duration) or 0.3
                local buffer=tonumber(def and def.buffer_time) or 0.3
                if not elapsed or elapsed>duration+buffer+_fixed_step() then return false end
                local pf=mod._smart_melee_push_follow_r11
                local holding=pf and pf.start==ws.action_start_t
                local reachable=holding or mod._sms.follow_reachable(ws, edge.action_name, now)
                if reachable and lookup.action_one_hold and
                    _cache_set(input_cache, lookup, "action_one_hold", index, true)==true then
                    if not holding then
                        mod._smart_melee_push_follow_r11={start=ws.action_start_t,action=edge.action_name}
                        _mark_injection("smart-melee-push-follow")
                    end
                    return true
                end
            end
            return false
        end

        if edge.kind == "special" or edge.kind == "special_hold" then
            local wait, entry = _sms_chain_wait_next3(ws, edge.chain_key, now, edge.action_name)
            local ready = entry and mod._sms.special_chain_ready(ws, edge, wait)
            if ready then
                edge._sms_runtime_wait = wait
                return mod._sms.special_input(input_cache, lookup, index, now, edge, ws, plan.context)
            end
            return false
        end

        if edge.kind == "reset" and now >= (mod._smart_melee_block_cancel_until or 0) then
            local wait, entry = _sms_chain_wait_next3(ws, "block", now, edge.action_name)
            if entry and wait ~= nil and wait <= _fixed_step() * 0.80 + 0.006 then
                -- A reset must actually request native block; a pressed-only
                -- write cannot complete this transition or arm its cooldown.
                if not lookup.action_two_hold or
                    _cache_set(input_cache, lookup, "action_two_hold", index, true)~=true then
                    return false
                end
                if lookup.action_two_pressed then _cache_set(input_cache, lookup, "action_two_pressed", index, true) end
                if lookup.action_two_release then _cache_set(input_cache, lookup, "action_two_release", index, false) end
                mod._smart_melee_block_cancel_until = now + CFG.SMART_MELEE_RMB_BLOCK_CANCEL_HOLD
                _mark_injection("smart-melee-block-cancel")
                return true
            end
            return false
        end

        if edge.kind == "push" and _is_block_action_name(ws.action_name) then
            return mod._sms.push_input(input_cache, lookup, index, now, ws, edge)
        end

        -- From a completed Lx/Hx action, the solver's edge contains both the actual next damage
        -- action and the intermediate native start windup. We only synthesize the real LMB start;
        -- the following frame sees that windup and releases the COMMITTED Light/Heavy at its native gate.
        if edge.kind == "light" or edge.kind == "heavy" then
            local start_key = edge.start_chain_key or (edge._sms_special_lane and "start_attack_special" or "start_attack")
            local request=mod._sms.request_attack21 and mod._sms.request_attack21(ws,edge,now,plan)
            if ws.action and not request then return false end
            local wait, entry = _sms_chain_wait_next3(ws, start_key, now, edge.start_action)
            if entry and wait ~= nil and wait <= _fixed_step() * 0.80 + 0.006
                and now >= (mod._smart_melee_attack_next_t or 0) then
                if not _sms_attack_admitted_next3(ws,ctx,start_key,edge.start_action,now) then
                    if mod._sms.attack_input_result21 then mod._sms.attack_input_result21(ws,now,nil,false,mod._smart_melee_native_veto146 or 'native-start-admission-denied') end
                    return false
                end
                local transaction={template_name=ws.template_name,kind=edge.kind,edge=edge,plan=plan,
                    request21=request,
                    selected_t=now,selected_fixed_t21=timing and timing.fixed_time(ws,now),
                    clock_generation21=mod.smart_time and mod.smart_time:generation(),
                    simulation137=ws.action_simulation_generation,owner137=ctx.unit,
                    slot=ws.slot,target19=status and status.unit}
                mod._smart_melee_charge_lock=transaction
                local started
                if edge._sms_special_lane then
                    started=_smart_melee_press_special_attack(input_cache, lookup, index, now, edge.kind == "heavy", ws, edge,request)
                else
                    started=_smart_melee_press_attack(input_cache, lookup, index, now, edge.kind == "heavy", ws, edge,request)
                end
                if not started and mod._smart_melee_charge_lock==transaction then
                    mod._smart_melee_charge_lock=nil
                end
                return started==true
            end
        end
        return false
    end


end
