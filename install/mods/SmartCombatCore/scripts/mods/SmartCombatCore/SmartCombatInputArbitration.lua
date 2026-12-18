-- Smart Family v4.7.10.47; original part 15, subpart 1 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local evidence_keys146={'immediate','hound_primary','burster','direct_dodge','hard','ranged','melee'}
    -- The single SmartDefense owner publishes separate PLAN/SELECTED/REQUESTED/
    -- NATIVE_STARTED evidence.  Planning never implies native start or effect.
    -- SmartMelee consumes read-only evidence; no new input or camera owner.
    local function witness_time146(v)
        return type(v)=='number' and v==v and v>-math.huge and v<math.huge and v or nil
    end
    -- The InputService parser and this module use the main clock; the
    -- WeaponActionComponent.start_t belongs to the native fixed-action clock.
    -- They are NEVER compared with one another. Instead capture the native
    -- action generation just BEFORE the synthetic cache write and require a
    -- NEW native generation during a subsequent ActionHandler observation.
    local function native_generation146(ws)
        if not ws then return nil,nil end
        local id=witness_time146(ws.action_context_id146)
        local started=witness_time146(ws.action_start_t)
        return id,started
    end
    function mod._sms_defense_block_selected141(now,ws,rec)
        mod._sms_native_block_witness146=ws and rec and {
            unit=rec.unit,at=now,owner_epoch=mod._intent_epoch or 0,
            weapon_template=ws.template,weapon_slot=ws.slot,
            threat_seen_t=rec.last_seen_t,threat_tti=rec.tti,
            admitted=true,selected=true,requested=false,native_started=false,
            provenance_required146=true,provenance_verified146=false,
            effect_observed=false,stage='BLOCK_SELECTED',source='CURRENT_NATIVE_BLOCK_PLAN_NOT_EFFECT'
        } or nil
    end
    function mod._sms_defense_input_requested146(now,ctx,ws)
        local w=mod._sms_native_block_witness146
        local watch=mod._sd_block_watch
        if not w or w.selected~=true or w.owner_epoch~=(mod._intent_epoch or 0)
            or w.weapon_slot~=(ws and ws.slot) or w.weapon_template~=(ws and ws.template)
            or not watch or watch.rec==nil or watch.rec.unit~=w.unit
            or not witness_time146(now) or now<w.at or now>=(mod._block_hold_until or 0)
            or mod._physical_rmb_held==true then return false end
        if w.requested==true then
            return witness_time146(w.requested_at)~=nil
                and witness_time146(w.request_id146)~=nil
                and watch.request_id146==w.request_id146
        end
        -- Core passes the native snapshot used at the cache write boundary.
        local pre_id,pre_start=native_generation146(ws)
        local clock=mod.smart_time
        local fixed=clock and witness_time146(clock:now('fixed'))
        local ext=ctx and ScriptUnit.has_extension(ctx.unit,'weapon_system')
        if not fixed or not ext or not ext._action_handler or pre_id==nil
            or ws.action_name=='action_block' or w~=mod._sms_native_block_witness146
            or watch~=mod._sd_block_watch then
            return false
        end
        mod._sms_block_request_seq146=(mod._sms_block_request_seq146 or 0)+1
        local seq=mod._sms_block_request_seq146
        w.requested=true
        w.requested_at=now
        w.request_id146=seq
        w.input_pre_action146=ws.action_name
        w.input_pre_native_id146=pre_id
        w.input_pre_native_start146=pre_start
        w.input_player146,w.input_handler146=ctx.unit,ext._action_handler
        w.input_fixed146,w.input_generation146,w.input_simulation146=fixed,clock:generation(),clock:simulation_generation()
        w.native_started=false
        w.provenance_verified146=false
        w.stage='BLOCK_REQUESTED'
        watch.request_id146=seq
        watch.input_committed_at146=now
        watch.input_pre_action146=ws.action_name
        watch.input_pre_native_id146=pre_id
        watch.input_pre_native_start146=pre_start
        watch.native_observed_after_request146=false
        if mod._sd_trace23 then mod._sd_trace23('INPUT_ACCEPTED',watch.rec,'BLOCK','core-cache-write-correlated') end
        return true
    end
    function mod._sms_defense_native_started146(now,ctx,ws,watch)
        local w=mod._sms_native_block_witness146
        if not w or w.requested~=true or w.selected~=true
            or not witness_time146(w.request_id146)
            or not witness_time146(w.requested_at)
            or w.owner_epoch~=(mod._intent_epoch or 0)
            or not ws or ws.slot~=w.weapon_slot or ws.template~=w.weapon_template
            or not watch or watch.rec==nil or watch.rec.unit~=w.unit
            or watch.request_id146~=w.request_id146
            or watch.input_committed_at146~=w.requested_at
            or watch.confirmed~=true or ws.action_name~='action_block'
            or mod._physical_rmb_held==true
            or not witness_time146(now) or now<w.requested_at
            or now-w.requested_at>0.35 or now<w.at then return false end
        local current_id,current_start=native_generation146(ws)
        local ext=ctx and ctx.unit==w.input_player146 and ScriptUnit.has_extension(ctx.unit,'weapon_system')
        local clock=mod.smart_time
        local handler=ext and ext._action_handler
        local lane=handler and handler._registered_components and handler._registered_components.weapon_action
        local component=lane and lane.component
        if current_id==nil or current_id==w.input_pre_native_id146 or not current_start
            or not witness_time146(w.input_fixed146)
            or current_start<w.input_fixed146 or ws.action_used_input146~='action_two_hold'
            or not handler or handler~=w.input_handler146 or not component
            or component.current_action_name~=ws.action_name or component.action_context_id~=current_id
            or component.start_t~=current_start or component.used_input~=ws.action_used_input146
            or not clock or clock:generation()~=w.input_generation146
            or clock:simulation_generation()~=w.input_simulation146 then
            w.native_start_unverified_reason146='NATIVE_GUARD_INPUT_OR_CONTEXT_MISMATCH'
            return false
        end
        if not w.native_started and mod.info then
            mod:info("SURVIVAL14609 BLOCK_START request_id=%s select_to_observe_ms=%.3f commit_to_observe_ms=%.3f",
                tostring(w.request_id146),(now-w.at)*1000,(now-w.requested_at)*1000)
        end
        w.native_started=true
        w.native_start_t=current_start
        w.native_action_context_id146=current_id
        w.native_started_observed_at146=now
        w.provenance_verified146=true
        w.provenance_reason146='NATIVE_BLOCK_HOLD_AND_CONTEXT_MATCH'
        w.stage='NATIVE_BLOCK_STARTED'
        watch.native_observed_after_request146=true
        local policy=mod.smart_survival14608
        if policy and policy.rear_counter_from_guard14616 then
            mod._sms_rear_counter14616=policy.rear_counter_from_guard14616(w,watch.rec,now)
        end
        return true
    end
    local dodge_tested,interrupt_tested={},{}
    local function live_request(flag,at,ttl,now)
        return flag==true and type(at)=='number' and now>=at and now-at<=ttl
    end
    function mod._survival_input_due14617(now)
        return (mod._auto_block_required and now<(mod._block_hold_until or 0))
            or (mod._dodge_request==true and _dodge_request_window14615(now))
            or (live_request(mod._slide_request,mod._slide_request_t,CFG.DODGE_REQUEST_TTL,now)
                and now<(mod._slide_hold_until or 0))
            or live_request(mod._parry_request,mod._parry_request_t,.16,now)
            or (_ranged_push_input_due25 and _ranged_push_input_due25(now))
            or (mod._auto_push_kind~='counter' and live_request(mod._auto_push_request,mod._auto_push_request_t,.24,now)
                and _remaining_defense_tti14617(mod._auto_push_rec,now)~=nil)
            or (mod._voltaic_request==true and mod._v47_f_request_unit~=nil
                and live_request(true,mod._voltaic_request_t,CFG.VOLTAIC_REQUEST_TTL,now))
    end
    local function threat_time(rec,now)
        local prediction=mod.smart_global_threat146
        if prediction and prediction.remaining146 then return prediction.remaining146(rec,now) end
        return rec and tonumber(rec.tti)
    end
    -- NEXT27 CORE-B: keep the existing two-stage Burster input lease across
    -- render/fixed interleaves. The first guard frame must not be restarted by
    -- another arbiter read, and its original TTL must never be extended.
    local function burster_context27(ctx,ws,now,target)
        local ext=ctx and ScriptUnit.has_extension(ctx.unit,"weapon_system")
        local clock=mod.smart_time
        if not ctx or not ws or not ext or not ext._action_handler
            or not witness_time146(now) then return nil end
        local fixed=clock and clock:now("fixed")
        return {unit=ctx.unit,target=target,template=ws.template,slot=ws.slot,
            handler=ext._action_handler,epoch=mod._intent_epoch or 0,at=now,
            generation=clock and clock:generation(),
            simulation=clock and clock:simulation_generation(),fixed=fixed}
    end
    function mod._burster_push_context_current27(ctx,ws,now)
        local lease=mod._burster_push_context27
        local ext=ctx and ScriptUnit.has_extension(ctx.unit,"weapon_system")
        local clock=mod.smart_time
        local fixed=clock and clock:now("fixed")
        return lease~=nil and mod._auto_push_request==true
            and mod._auto_push_kind=="burster" and ctx and ws and ws.melee
            and witness_time146(now)~=nil and now>=lease.at and now-lease.at<=0.24
            and mod._auto_push_request_t==lease.at and mod._auto_push_unit==lease.target
            and mod._auto_push_rec and mod._auto_push_rec.unit==lease.target
            and lease.unit==ctx.unit and lease.template==ws.template and lease.slot==ws.slot
            and lease.epoch==(mod._intent_epoch or 0)
            and ext and lease.handler==ext._action_handler
            and (not clock or lease.generation==clock:generation()
                and lease.simulation==clock:simulation_generation()
                and fixed~=nil and lease.fixed~=nil and fixed>=lease.fixed)
    end
    local function optional_finish20(ctx,ws,rec,t)
        local services=mod.smart_runtime_services
        local budget=services and services.budget
        if not budget or type(mod._melee49_finish)~="function" then return false end
        local stop,token=budget:begin_optional("SmartDefense.FinishForecast20",.001)
        if stop() then budget:finish_optional(token);return false end
        local ok,value=pcall(mod._melee49_finish,ctx,ws,rec,t,stop)
        local expired=stop()
        local valid=budget:finish_optional(token)
        return ok and not expired and valid==true and value==true
    end

    local function guard_due(t,ws,rec,plan,tti,multi)
        local policy=mod._melee49_policy
        if not policy or not policy.guard_due or not plan or not ws.melee
            or not _opt("smart_melee_aggressive_v49",true) or mod._physical_rmb_held
            or mod._pending_block_unit or not _current_action_settings then return true end
        local action=_current_action_settings(ws)
        if not action then return true end
        local window=_melee_engage_window(rec,plan,multi)
        if policy.guard_due(rec,action.kind,plan,tti,window) then return true end
        -- Never give away the last legal guard edge. The native projection
        -- checks the next fixed sample, branch expiry and action end.
        local next_wait=_chain_wait(ws,"block",t,"action_block",0)
        return not witness_time146(next_wait) or next_wait<0 or next_wait+window>=tti
    end

    function _arbiter(t, ctx)
        -- A previous selected witness may survive just long enough for the
        -- real input parser and ActionHandler to observe its action generation.
        local previous=mod._sms_native_block_witness146
        local watch=mod._sd_block_watch
        if previous and (not witness_time146(t) or not witness_time146(previous.at)
            or t<previous.at or (not watch or not watch.confirmed)
                and (t-(previous.requested_at or t)>0.35 or t>(mod._block_hold_until or 0)+0.035)
            or previous.owner_epoch~=(mod._intent_epoch or 0)
            or not watch or not watch.rec or watch.rec.unit~=previous.unit
            or watch.owner_epoch146~=(mod._intent_epoch or 0)) then
            mod._sms_native_block_witness146=nil
        end
        mod._sms_native_block_plan146=nil
        local summary=mod._summary
        if summary then
            for _,key in ipairs(evidence_keys146) do
                local rec=summary[key]
                local duration_age=rec and mod.smart_time and mod.smart_time:record_elapsed(rec,t)
                    or rec and rec.tti_domain==nil and type(rec.last_seen_t)=='number' and t-rec.last_seen_t
                if rec and (rec.alive==false or (type(rec.tti)=='number' and type(duration_age)=='number'
                    and duration_age>=rec.tti)
                    or (rec.last_seen_t~=nil
                    and mod.smart_tactics141 and not mod.smart_tactics141.current_threat146(rec,t))) then
                    summary[key]=nil
                    mod._force_scan=true
                end
            end
        end
        local ws = _weapon_state(ctx)
        if mod._sd_expire_reservation_r7 then mod._sd_expire_reservation_r7(t,ctx,ws) end
        if not ws then return end
        mod._sg_prepare_block_profile(ctx, ws, t)
        -- A previous block pulse against another enemy must not suppress a
        -- native-unblockable Daemonhost dodge once its own strike is committed.
        local imminent_dh=mod._summary and mod._summary.melee
        local dh_tti=threat_time(imminent_dh,t)
        local dh_dodge_preempts_block = imminent_dh and dh_tti and imminent_dh.tags and imminent_dh.tags.witch
            and imminent_dh.target_me and imminent_dh.committed and imminent_dh.intersects
            and dh_tti>0 and dh_tti<=0.82
            and mod.daemonhost_policy and mod.daemonhost_policy.attackable(imminent_dh.unit,imminent_dh.breed)
        local crossing=mod._summary and (mod._summary.hard or mod._summary.burster)
        local eta17=threat_time(crossing,t)
        if eta17 and eta17>0 and eta17<=_dodge_tti_limit(crossing) and crossing.committed and crossing.intersects then
            dh_dodge_preempts_block=true
        end
        local runtime_owned=_sd_block_runtime_tick(t,ctx,ws,dh_dodge_preempts_block)
        _sd_guard_release_tick(t,ctx,ws)
        _sd_hold_continuous_guard(t,ctx,ws)
        if not dh_dodge_preempts_block and runtime_owned then
            if mod._sd_bump then mod._sd_bump("melee49_finish_skipped_runtime") end
            return
        end
        local skill = _skill_active_from_smartpet()
        -- Read from the current shared native scanner. This is advice to the
        -- existing input owner, never a second writer or a second threat sensor.
        local survival = mod.smart_survival14608 and
            mod.smart_survival14608.select(mod._threat_ranked,t,16) or nil
        mod._survival_decision14608=survival
        local top = mod._summary and mod._summary.immediate
        if survival and survival.record then
            top=survival.record
        end
        local prediction=mod.smart_global_threat146
        local top_tti=top and prediction and prediction.remaining146
            and prediction.remaining146(top,t)
            or survival and survival.record==top and survival.tti or nil

        -- A selected swing keeps its own tiny pulse across the scan cadence, but NEVER owns the
        -- next swing. When the pulse expires, immediately return LMB to the player, force a fresh
        -- threat scan and leave exactly one release/fixed-frame gap before another RMB pulse.
        local block_hold_active = ws.melee and t < (mod._block_hold_until or 0)
        mod._auto_block_required = block_hold_active
        mod._block_reason = block_hold_active and mod._block_hold_reason or nil
        if not block_hold_active and mod._block_pulse_was_active then
            mod._block_pulse_was_active = false
            -- An expired normal pulse cannot release a still-active hard owner.
            mod._sd_release_block_veto134()
            mod._force_scan = true
        end
        if not block_hold_active and t >= (mod._block_hold_until or 0) then
            mod._block_hold_reason = nil
        end

        -- Intelligent Chat/UI Guard: while gameplay input is owned by chat/menu/overlay/focus loss,
        -- Only arm a real melee block when Threat Engine proves the current hit is blockable
        -- and the normal action chain can enter block in time. Stop pending ranged offense.
        if mod._sg_ui_guard_active() then
            local chat_melee = mod._summary and mod._summary.melee or nil
            local chat_plan = chat_melee and mod._sd_high_confidence_auto_block(ctx, ws, chat_melee)
                and _block_plan(ctx, ws, chat_melee, t) or nil
            local chat_tti=threat_time(chat_melee,t)
            if ws.melee and chat_tti and chat_plan and chat_plan.ready and not chat_plan.too_late then
                mod._auto_block_required = true
                mod._block_reason = chat_melee
                if not block_hold_active and t >= (mod._block_rearm_after or 0) then
                    _arm_block_hold(t, chat_melee, (mod._summary.melee_count or 0) > 1, chat_tti)
                elseif not block_hold_active then
                    mod._auto_block_required=false
                    mod._block_reason=nil
                end
            end
            mod._parry_request = false
            mod._dodge_request = false
            mod._slide_request = false
            _clear_auto_push()
            _cancel_ranged_push25(t,ctx,ws)
            mod._shotgun_special_request = false
            mod._shotgun_special_unit = nil
            mod._shotgun_special_action = nil
            mod._shotgun_special_template = nil
            mod._shotgun_special_reason = nil
            mod._shotgun_special_normal_hits = nil
            mod._voltaic_request = false
        mod._v45_external_f_reason = nil
            mod._pending_push = nil
            return
        end

        -- Native Daemonhost melee/combo explicitly ignores block; preserve HP and
        -- corruption by dodging a CONFIRMED imminent swing rather than holding RMB.
        -- This only runs AFTER host aggro, and only while it actually attacks us.
        local dh_melee=mod._summary and mod._summary.melee
        if dh_melee and dh_tti and dh_melee.tags and dh_melee.tags.witch
            and dh_melee.target_me and dh_melee.committed and dh_melee.intersects
            and dh_tti>0
            and mod.daemonhost_policy and mod.daemonhost_policy.attackable(dh_melee.unit,dh_melee.breed)
            and dh_tti<=0.82 then
            if skill then
                local released=_request_smartpet_preempt("SmartDefense:daemonhost-melee")
                if not released then return end
                mod._force_scan=true
            end
            if _request_dodge(ctx,dh_melee,0.82) then
                _arm_input_veto(t,math.min(0.42,dh_tti+0.08),dh_melee)
                mod._sd_bump("daemonhost_dodge_request")
                return
            end
        end
        if skill then
            if top and top.committed and top_tti then
                local required = _skill_reaction_lead(skill, top)
                if top_tti <= required then
                    local released = _request_smartpet_preempt("SmartDefense:" .. tostring(top.family))
                    if released then
                        mod._force_scan = true
                        _dbg("preempt %s/%s: TTI=%.3f required=%.3f", tostring(skill.kind), tostring(top.family), top_tti, required)
                        -- Dodge/Voltaic do not need a melee weapon. For a hard disabler do not
                        -- waste another scan after SmartPet has released its skill transaction.
                        if top.hard_disabler or top.family == "burster" or top.family == "sniper" then
                            if _request_dodge(ctx,top) or (top.family~="mutant" and
                                _voltaic_policy(top)=="interrupt" and _request_voltaic(ctx,top)) then
                                _arm_input_veto(t,math.min(0.32,top_tti+0.08),top)
                                return
                            end
                        end
                    end
                end
            end
            return
        end

        -- An accepted Push remains observable even when the next threat scan
        -- temporarily reports stagger/recovery instead of a committed top.
        if mod._sd_burster_tick27 and mod._sd_burster_tick27(ctx,ws,t) then return end

        if mod.physical_sprint17 and mod.physical_sprint17(ctx.unit,t)
            and not (crossing and eta17 and eta17<=_dodge_tti_limit(crossing)) and not (top and (top.hard_disabler or top.dodge_only or top.family=="burster" or top.family=="sniper")) then
            -- R11 8: native Dodge.check fails while sprinting (the sprinting state has no dodge
            -- transition); such a request only expires. Dodge only when sprint is not native.
            if top and top.committed and top.intersects and top.target_me and top_tti and top_tti<=_dodge_tti_limit(top)
                and not top.is_horde then
                local ude=_unit_data and _unit_data(ctx.unit)
                local sprint=ude and ude:read_component('sprint_character_state')
                if sprint and not sprint.is_sprinting and not sprint.is_sprint_jumping then
                    _request_dodge(ctx,top)
                else
                    mod._sd_bump("sprint_dodge_native_impossible_r11")
                end
            end
            return
        end
        if not top or not top.committed then
            -- Contact and shell requests share the existing writer. Neither
            -- request fires a round or displaces a committed threat.
            if mod._sd_request_contact49 and mod._sd_request_contact49(ctx,ws,t) then return end
            if mod._sd_request_shotgun_special and mod._sd_request_shotgun_special(ctx, ws, t) then return end
            -- A previously armed short block hold is still intentional; otherwise release all
            -- ownership immediately so SmartDefense never becomes a passive combat autopilot.
            return
        end

        -- NEXT23: the existing exact finish-plus-guard budget must run before
        -- ordinary block selection as well. It independently rejects manual
        -- guard, critical/heavy/unknown attacks and any other live threat.
        local finish_checked
        if not block_hold_active and top.family=='melee' and type(mod._melee49_finish)=='function' then
            finish_checked=top
        end
        if finish_checked and optional_finish20(ctx,ws,finish_checked,t) then
            if mod._sd_trace23 then mod._sd_trace23('DEFENSE_PLANNED',top,'CONTINUE_ATTACK','native-finish-and-guard-fit') end
            return
        end

        -- HOTFIX146 TTI response arbitration. The verified native melee block
        -- starts through SmartDefense's EXISTING `_arm_block_hold`/ActionHandler;
        -- the global read-only adviser never presses RMB itself. No invented
        -- weapon-first-hit timing, no generic ranged dodge from a score.
        -- Cost is bounded to the already-selected close committed swing.
        -- NEXT23: a live guard already owns its request and native-start witness.
        -- Re-arming here erased that provenance on every render frame and also
        -- returned before concurrent hard threats could reach their own branch.
        if not block_hold_active and t >= (mod._block_rearm_after or 0)
            and top.family=='melee' and ws.melee and top.target_me==true
            and top.intersects==true and top_tti and top_tti<=0.46
            and type(top.last_seen_t)=='number' and t>=top.last_seen_t
            and t-top.last_seen_t<=0.25
            and mod.smart_global_threat146 and mod.smart_global_threat146.response146
            and (not _opt or _opt("auto_block",true))
            and mod._sd_high_confidence_auto_block(ctx,ws,top) then
            local native_plan=_block_plan(ctx,ws,top,t)
            if native_plan and native_plan.ready and not native_plan.too_late then
                local wait=witness_time146(native_plan.wait)
                local lead=witness_time146(native_plan.lead)
                -- Unknown/native-invalid lead is NOT a zero-second defense.
                local defense_start=wait and lead and wait>=0 and lead>=0
                    and wait+lead<math.huge and wait+lead or nil
                -- The earliest block input is not necessarily the earliest
                -- *effective* guard. Include native reaction lead when present.
                local legal=defense_start~=nil and defense_start<top_tti
                if legal then
                    -- Available legal response is useful to planner, but is NOT
                    -- a selected/requested/started defense.  Do not publish a
                    -- selected witness until response advice explicitly agrees.
                    mod._sms_native_block_plan146={unit=top.unit,at=t,
                        owner_epoch=mod._intent_epoch or 0,
                        weapon_template=ws.template,weapon_slot=ws.slot,
                        threat_seen_t=top.last_seen_t,threat_tti=top.tti,
                        legal=true,response_s=defense_start,
                        stage='BLOCK_PLAN_LEGAL',
                        source='NATIVE_BLOCK_PLAN_FORECAST_ONLY'}
                end
                local response='UNKNOWN'
                local shared_api=mod.smart_api
                if shared_api and type(shared_api.response_advice146)=='function' then
                    local ok,value=pcall(shared_api.response_advice146,shared_api,top,t,{
                        defense_admitted=legal,defense_start_s=defense_start})
                    response=ok and value or 'UNKNOWN'
                else
                    -- Compatibility for older native controller harnesses;
                    -- real runtime always uses the single typed FeatureBridge.
                    response=mod.smart_global_threat146.response146(top,t,{
                        defense_admitted=legal,defense_start_s=defense_start})
                end
                local due=guard_due(t,ws,top,native_plan,top_tti,(mod._summary.melee_count or 0)>1)
                if legal and due and response=='DEFEND_CANDIDATE' and not block_hold_active
                    and (mod._summary.melee_count or 0)==1 and not (top.tags and top.tags.witch)
                    and _can_parry then
                    local parry,plan,alternative=_can_parry(ctx,ws,top)
                    if alternative then return end
                    if parry then
                        _arm_input_veto(t,math.min(0.30,top_tti+0.06),top)
                        _prepare_parry_request146(ctx,ws,top,t,plan)
                        return
                    end
                end
                if legal and due and response=='DEFEND_CANDIDATE' and mod._sd_heuristic_block_gate_open(top,t) then
                    mod._auto_block_required=true
                    mod._block_reason=top
                    _arm_block_hold(t,top,(mod._summary.melee_count or 0)>1,top_tti)
                    if mod._sms_native_block_witness146 then
                        mod._sms_native_block_witness146.response_s=defense_start
                    end
                    mod._sd_bump('tti_native_block_preempt146')
                    return
                end
                -- A new, authoritative response can revoke an earlier
                -- unstarted synthetic block choice.  Keep any old input
                -- history inside SmartDefense's own ActionHandler watcher.
                local old=mod._sms_native_block_witness146
                if old and old.unit==top.unit and old.native_started~=true then
                    mod._sms_native_block_witness146=nil
                end
            end
        end

        -- HOTFIX146_08: prioritize the earlier confirmed disabler across
        -- families. Hound in a proven push cone still uses the existing native
        -- push-first path below; no manual inputs or cooldowns are bypassed.
        for rec in pairs(dodge_tested) do dodge_tested[rec]=nil end
        for rec in pairs(interrupt_tested) do interrupt_tested[rec]=nil end
        local function defend(rec,interrupt)
            local tried=interrupt and interrupt_tested or dodge_tested
            local left=threat_time(rec,t)
            if not left or tried[rec] then return false end
            tried[rec]=true
            local accepted
            if interrupt then
                accepted=rec.family~='mutant' and _voltaic_policy(rec)=='interrupt'
                    and _request_voltaic(ctx,rec)
            else
                accepted=_request_dodge(ctx,rec)
            end
            if accepted then
                _arm_input_veto(t,math.min(CFG.HARD_INPUT_VETO_TTI,math.max(0.08,left+0.06)),rec)
            end
            return accepted
        end
        local urgent = survival and survival.record or nil
        if urgent and survival.action=='DEFEND_OR_INTERRUPT' and survival.tti
            and survival.tti<=_dodge_tti_limit(urgent)
            and (urgent.family=='mutant' or urgent.family=='trapper'
                or (urgent.family=='hound' and not _hound_push_possible(ctx,ws,urgent))) then
            if defend(urgent,false) then
                mod._sd_bump('survival14608_native_dodge_requested')
                return
            end
            if defend(urgent,true) then
                mod._sd_bump('survival14608_native_ability_requested')
                return
            end
        end

        -- Hound primary target: PUSH first only if the player is already on melee and the
        -- pounce is inside the real push cone. A Hound behind the player is never camera-snapped:
        -- radial Voltaic or a geometry-checked dodge owns that case instead.
        local hound = mod._summary.hound_primary
        -- The native Hound impact deadline moves with its scan timestamp.
        -- A push is not legal merely because an old 0.2s TTI is still stored.
        local hound_tti=threat_time(hound,t)
        if hound and hound_tti and hound_tti>0
            and hound_tti <= CFG.HOUND_PUSH_TTI then
            if _hound_push_possible(ctx, ws, hound) then
                local safety, timing, cause = _push_safety(ctx, ws, t)
                local cause_tti=threat_time(cause,t)
                if timing and (safety=="beneficial" or safety=="neutral") then
                    local tactics141=mod.smart_tactics141
                    if tactics141 then
                        local dodge_ok=_dodge_escape_available(ctx,hound)
                        local push_impact=timing and ((timing.start_wait or 0)
                            +(timing.damage_time or 0)) or nil
                        local pressure=(mod._summary and tonumber(mod._summary.melee_count)) or 0
                        local selected141,reason141=tactics141.hound_choice({
                            push_ready=timing~=nil,push_safe=safety~="unsafe",
                            push_impact=push_impact,tti=hound_tti,dodge_ready=dodge_ok,
                            concurrent_attacks=pressure,escape_clears_multiple=pressure>=2
                        })
                        if selected141=='dodge' and defend(hound,false) then
                            mod._elite141_hound_escape=(mod._elite141_hound_escape or 0)+1
                            mod._elite141_hound_why=reason141
                            if mod._elite141_stats then
                                mod._elite141_stats.hound_escape_requests=(mod._elite141_stats.hound_escape_requests or 0)+1
                            end
                            return
                        end
                    end
                    if mod._auto_push_request and mod._auto_push_unit==hound.unit then return end
                    if not mod._auto_push_request
                        and (timing.start_wait or 0)+timing.damage_time+CFG.PUSH_SAFETY_MARGIN<hound_tti
                        and _arm_auto_push(hound,"hound",t) then
                        if mod._sd_trace23 then mod._sd_trace23('DEFENSE_PLANNED',hound,'PUSH','native-hound-push-window') end
                        _arm_input_veto(t,math.min(CFG.HARD_INPUT_VETO_TTI,hound_tti+0.06),hound)
                        return
                    end
                elseif timing and cause_tti
                    and cause_tti + CFG.BLOCK_POST_HIT_GRACE + (timing.start_wait or 0) + timing.damage_time + CFG.PUSH_SAFETY_MARGIN < hound_tti
                    and mod._sd_high_confidence_auto_block(ctx, ws, cause) then
                    -- Multi-threat sequencing: eat the earlier normal swing on block, then let
                    -- the next fixed-frame/scan arm the Hound push if it can still land in time.
                    mod._auto_block_required = true
                    mod._block_reason = cause
                    _arm_block_hold(t, cause, true, cause_tti)
                    return
                end
            end
            if _request_ranged_push(ctx, ws, hound) then return end
            if defend(hound,false) then return end
            if defend(hound,true) then return end
        end

        -- Mutant / Poxburster / Sniper are dodge-owned. Do not spend Voltaic on a Mutant just
        -- because it shares the generic hard-disabler bucket. This mirrors SmartPet's mature policy.
        local direct = mod._summary.direct_dodge
        local direct_tti=threat_time(direct,t)
        local burster_early_push136 = direct_tti and direct.family == "burster"
            and direct.committed and direct.intersects
            and direct_tti <= 1.40 and direct.distance
            and ws.melee and direct.breed and direct.breed.always_stagger_on_melee_push == true
        if direct_tti and (direct_tti <= _dodge_tti_limit(direct)
            or burster_early_push136)
            and (direct.family~="torment_nova" or _dodge_escape_available(ctx,direct)) then
            if direct.family == "burster" and ws.melee and direct.breed
                and direct.breed.always_stagger_on_melee_push then
                -- A native Push may arm explosion; it is not neutralization.
                -- Keep the Burster request kind distinct from Hound and let
                -- SmartDefense compare movement with a proven Push/escape plan.
                local prev=mod._burster_push_attempted98 and mod._burster_push_attempted98[direct.unit]
                local timing=_push_timing(ws)
                local bb=BLACKBOARDS and BLACKBOARDS[direct.unit]
                local stagger=bb and bb.stagger
                local previously_staggered=stagger and (tonumber(stagger.num_triggered_staggers) or 0)>0
                -- HOTFIX140: according to patch 1.12.0 even the first melee
                -- push can start a Poxburster's explosion. Dodge to a verified
                -- reachable side/back first; pushing is last-resort when there
                -- is no actually COMMITTABLE escape with current manual WASD.
                local dodge_usable140 = _dodge_escape_available(ctx, direct)
                local plan27=mod._sd_burster_plan27 and mod._sd_burster_plan27(ctx,ws,direct,t,timing)
                local push_policy27=plan27 and (plan27.response=="PUSH" or plan27.response=="PUSH_THEN_ESCAPE")
                    or not mod._sd_burster_plan27 and not dodge_usable140
                local valid=not prev and not previously_staggered and direct.intersects
                    and push_policy27
                    and timing and _push_would_neutralize(ctx,timing,direct)
                    and (timing.start_wait or 0)+timing.damage_time+CFG.PUSH_SAFETY_MARGIN < direct_tti
                if valid then
                    local safety=_push_safety(ctx,ws,t)
                    if safety ~= "unsafe" then
                        if mod._auto_push_request and mod._auto_push_kind=="burster"
                            and mod._auto_push_unit==direct.unit
                            and mod._burster_push_context_current27(ctx,ws,t) then return end
                        if mod._auto_push_kind=="burster" then _clear_auto_push() end
                        local lease27=burster_context27(ctx,ws,t,direct.unit)
                        if not lease27 or not _arm_auto_push(direct,"burster",t) then
                            mod._force_scan=true
                            defend(direct,false)
                            return
                        end
                        if mod._sd_burster_event17 then mod._sd_burster_event17(direct.unit,"BURSTER_PUSH_REQUESTED","core-armed") end
                        mod._burster_push_context27=lease27
                        if mod._sd_trace23 then mod._sd_trace23('DEFENSE_PLANNED',direct,'PUSH','native-burster-push-window') end
                        _arm_input_veto(t,math.min(CFG.HARD_INPUT_VETO_TTI,direct_tti+0.06),direct)
                        mod._sd_bump("burster_native_push_armed98")
                        mod:info("SMARTDEFENSE BURSTER136 push-armed tti=%.3f dist=%.2f source=native-melee-push",
                            direct_tti, direct.distance or -1)
                        return
                    end
                end
                if mod._auto_push_request and mod._auto_push_kind=="burster"
                    and mod._auto_push_unit==direct.unit then
                    _clear_auto_push();mod._burster_push_context27=nil
                end
                if not direct._burster136_push_veto_logged then
                    direct._burster136_push_veto_logged=true
                    mod:info("SMARTDEFENSE BURSTER136 push-veto dist=%.2f tti=%.3f native_profile=%s previous=%s staggered=%s; trying dodge",
                        direct.distance or -1, direct.tti or -1,
                        tostring(timing and _burster_push_profile_proven97(timing)),
                        tostring(prev == true), tostring(previously_staggered))
                end
            end
            if defend(direct,false) then return end
            if direct.family == "burster" and ws.ranged then
                -- A gun cannot perform a fictional RMB+LMB melee push. Use only a live
                -- ranged special action with a proven native melee-push damage profile.
                -- Otherwise the dodge/escape remains the viable automatic defense.
                if _request_ranged_push(ctx, ws, direct) then return end
            end
        end

        -- Trapper and non-primary Hound are F-first because radial Voltaic can save the player
        -- without requiring the threat to be in view. If F cannot legally fire, dodge is the
        -- immediate fallback. Mutant never enters this branch.
        local hard = mod._summary.hard
        local hard_tti=threat_time(hard,t)
        if hard_tti and hard_tti<=_dodge_tti_limit(hard) then
            -- Disablers own movement first. Voltaic remains a fallback if a legal dodge path is
            -- unavailable, instead of delaying the evasive input until the last ~0.5 s.
            if defend(hard,false) then return end
            if defend(hard,true) then return end
        end

        -- Ranged panic is deliberately selective: ordinary gunfire does not steal normal play,
        -- but a committed Sniper shot, close Flamer/Shotgunner, multiple targeted shooters, or
        -- ranged pressure while toughness/HP is already collapsing may spend a dodge. Targeting
        -- is 360-degree/server-derived; this never rotates yaw/pitch.
        local ranged = mod._summary.ranged
        local ranged_tti=threat_time(ranged,t)
        if ranged_tti and _ranged_panic_worth_dodge(ctx, ranged, ws.reloading) then
            if not dodge_tested[ranged] and _request_dodge(ctx, ranged) then
                _arm_input_veto(t,math.min(ws.reloading and CFG.RELOAD_RANGED_DODGE_TTI or CFG.RANGED_PANIC_TTI,
                    math.max(0.12,ranged_tti+0.06)))
                if ws.reloading then mod._sd_bump("reload_dodge_requests") end
                return
            end
        end

        -- V4.4.21: during a real ranged reload the player cannot use melee block. Protect the
        -- reload with a normal geometry-checked dodge before the ordinary horde last-moment
        -- window. This is the only path allowed to spend dodge on the opaque close-horde fallback.
        local reload_melee = mod._summary.melee
        local reload_tti=ws.reloading and threat_time(reload_melee,t)
        if reload_tti and reload_melee.committed and reload_tti<=CFG.RELOAD_MELEE_DODGE_TTI then
            if _request_dodge(ctx, reload_melee, CFG.RELOAD_MELEE_DODGE_TTI) then
                mod._sd_bump("reload_dodge_requests")
                return
            end
        end

        -- V4.5.21: generic native block-counter is legal only from an ALREADY ACTIVE block.
        -- Manual RMB may repeatedly exploit a native push/push-attack. SmartDefense may attempt
        -- exactly one PROVEN direct damaging counter per defensive block pulse; push-only weapons
        -- remain under the ordinary defensive push/block policies. No block-for-offense path exists.
        -- Hard/ranged emergency branches above still outrank every counter.
        if not mod._auto_push_request and type(_melee_block_counter_possible)=="function" then
            local counter, counter_source, counter_profile = _melee_block_counter_possible(ctx, ws, t)
            if counter then
                if counter_source == "smart" then
                    _arm_input_veto(t, math.min(0.24, math.max(0.14, (counter.tti or 0) + 0.04)))
                end
                _arm_auto_push(counter, "counter", t, counter_source, counter_profile)
                if mod._sd_trace23 then mod._sd_trace23('DEFENSE_PLANNED',counter,'COUNTER','native-active-block-counter') end
                return
            end
        end

        -- Do not refresh a melee block while the current pulse is still held. Hard/ranged
        -- emergency branches above were still allowed to preempt it; ordinary melee waits for
        -- the pulse to expire, which guarantees an actual release window between auto-blocks.
        if block_hold_active then
            if mod._sd_bump then mod._sd_bump("melee49_finish_skipped_hold") end
            return
        end

        local melee = mod._summary.melee
        local melee_tti=threat_time(melee,t)
        if melee_tti and (melee.target_me~=true or melee.intersects~=true or melee.committed~=true
            or mod._sd_live_local_attack146 and not mod._sd_live_local_attack146(melee,t)) then
            melee_tti=nil
        end
        if melee_tti and melee~=finish_checked and type(mod._melee49_finish)=="function"
            and optional_finish20(ctx,ws,melee,t) then return end
        if melee_tti and type(CFG.MELEE_MONITOR_TTI)=="number"
            and melee_tti<=CFG.MELEE_MONITOR_TTI then
            local scarce = _dodge_budget_scarce(ctx)
            local count, blockable, earliest, block_plan, latest_tti = _melee_pressure(ctx, ws, t)

            -- Overlapping melee is still resolved by the EARLIEST individual impact. Never hold
            -- RMB through the whole cluster: protect swing A, release, let the player's attack resume,
            -- then the next scan may pulse again for swing B/C.
            if count >= 2 then
                local cause = earliest or melee
                local cause_tti=earliest and threat_time(earliest,t) or melee_tti
                if blockable==count and not guard_due(t,ws,cause,block_plan,cause_tti,true) then
                    mod._sd_bump("melee_guard_wait_native_window")
                    return
                end
                if _melee_horde_push_possible(ctx, ws, cause, count, t) then
                    _arm_input_veto(t, math.min(0.26, math.max(0.16, cause_tti + 0.04)))
                    _arm_auto_push(cause, "melee", t)
                    if mod._sd_trace23 then mod._sd_trace23('DEFENSE_PLANNED',cause,'PUSH','two-native-neutralizable-threats') end
                    return
                end
                local multi_engage = block_plan and _melee_engage_window(cause, block_plan, true)
                    or CFG.MELEE_MULTI_LAST_MOMENT_MAX
                -- Do not consume the player's LMB during the mandatory release gap between
                -- two automatic block pulses. Input ownership begins only when this swing can
                -- actually arm its own RMB pulse (or when a legal chain wait below requires it).
                if block_plan and not block_plan.too_late then
                    if block_plan.ready and cause_tti and cause_tti <= multi_engage then
                        if t >= (mod._block_rearm_after or 0) then
                            if mod._sd_heuristic_block_gate_open(cause, t) then
                                mod._sd_bump("block_armed")
                                mod._auto_block_required = true
                                mod._block_reason = cause
                                _arm_block_hold(t, cause, false, cause_tti)
                                return
                            end
                            mod._sd_bump("block_rearm_suppressed")
                            return
                        else
                            mod._sd_bump("block_rearm_suppressed")
                        end
                    end
                    -- The current attack animation has a legal block chain soon enough. Stop
                    -- accepting more LMB/hold now so the next block window is not re-queued away.
                    if block_plan.wait and block_plan.wait > 0 and block_plan.wait + block_plan.lead < (cause_tti or 99) then
                        _reserve_block(cause, t, ctx, ws)
                        _arm_input_veto(t, math.min(0.24, block_plan.wait + block_plan.lead + 0.05),nil,"pending_block")
                        return
                    end
                    -- If every live swing in this cluster has a legal block plan, do not spend
                    -- a dodge merely because the last-moment block window has not opened yet.
                    if blockable == count and block_plan.ready then
                        return
                    end
                end
                -- If only some of the cluster is actually blockable (backstab/unblockable/heavy),
                -- a geometry-checked dodge is safer than pretending RMB covers the whole horde.
                if blockable < count then
                    if _request_ranged_push(ctx, ws, cause) then return end
                    -- Ordinary horde may dodge only at the final moment; do not spend movement
                    -- simply because one member of a noisy cluster lacked a proven block plan.
                    local urgent_dodge=cause and _dodge_tti_limit(cause,ws)
                    if cause_tti and cause_tti<=urgent_dodge then
                        if _request_rear_forward_slide(ctx, ws, cause) then return end
                        if _request_dodge(ctx, cause, urgent_dodge) then return end
                    else
                        mod._sd_bump("horde_dodge_suppressed")
                    end
                end
                -- R6 live log 2026-12-17 (late=38 of 92 windows): a "too late"
                -- forecast used to leave the player with NO defense at all.
                -- Native ActionBlock.start sets is_blocking on its first fixed
                -- frame, and heuristic impact clocks are conservative, so a
                -- legal block started now still beats taking the hit. Only a
                -- block that the native chain cannot start yet stays refused.
                if block_plan and block_plan.too_late and blockable > 0 and ws.melee
                    and cause_tti and cause_tti > 0
                    and (tonumber(block_plan.wait) or 0) <= _fixed_step() * 0.75 + 0.005
                    and t >= (mod._block_rearm_after or 0)
                    and mod._sd_heuristic_block_gate_open(cause, t) then
                    mod._sd_bump("block_late_attempt_r6")
                    mod._auto_block_required = true
                    mod._block_reason = cause
                    _arm_block_hold(t, cause, false, cause_tti)
                    return
                end
            end

            -- Single, well-measured non-horde swing: use a real weapon parry when the CURRENT
            -- template exposes it and timing is provably ready. Veto LMB for the tiny critical
            -- window so the parry edge cannot lose to a queued attack.
            local single_plan = _opt("auto_block", true) and mod._sd_high_confidence_auto_block(ctx, ws, melee)
                and _block_plan(ctx, ws, melee, t) or nil
            if count<=1 and not guard_due(t,ws,melee,single_plan,melee_tti,false) then
                mod._sd_bump("melee_guard_wait_native_window")
                return
            end
            if count <= 1 and not (melee.tags and melee.tags.witch) then
                local parry,plan,alternative=_can_parry(ctx,ws,melee)
                if alternative then return end
                if parry then
                    _arm_input_veto(t, math.max(0.14, math.min(CFG.CRITICAL_INPUT_VETO_TTI, melee_tti + 0.08)))
                    _prepare_parry_request146(ctx,ws,melee,t,plan)
                    return
                end
            end

            mod._sd_bump("melee_windows")
            if not ws.melee then mod._sd_bump("melee_while_ranged") end
            mod._sd_bump("block_considered")
            if not single_plan then
                mod._sd_bump("block_no_plan")
                if not ws.melee then mod._sd_bump("block_no_plan_ranged")
                elseif not melee.target_me or not melee.committed or not melee.intersects then
                    mod._sd_bump("block_no_plan_untargeted")
                elseif melee.timing_confidence ~= "exact" and melee.timing_confidence ~= "heuristic"
                    and melee.timing_confidence ~= "predicted" then
                    mod._sd_bump("block_no_plan_unknown_timing")
                elseif not _blockability_proven(ctx, ws, melee) then
                    mod._sd_bump("block_no_plan_geometry")
                else mod._sd_bump("block_no_plan_chain") end
            elseif single_plan.too_late then mod._sd_bump("block_too_late")
            elseif single_plan.ready then mod._sd_bump("block_ready") end
            if single_plan and not single_plan.too_late then
                -- Take ownership earlier than V4.3.16 once impact is inside the reaction budget.
                -- For horde swings, the fail-soft blockability probe above allows normal client
                -- replication gaps without guessing against elite/monster overheads.
                local engage_window = _melee_engage_window(melee, single_plan, false)
                if _is_horde_fallback_pulse(melee) then
                    engage_window = math.min(0.38, engage_window)
                end
                if single_plan.ready and melee_tti <= engage_window then
                    if t >= (mod._block_rearm_after or 0) then
                        if mod._sd_heuristic_block_gate_open(melee, t) then
                            mod._sd_bump("block_armed")
                            mod._auto_block_required = true
                            mod._block_reason = melee
                            _arm_block_hold(t, melee, false, melee_tti)
                            return
                        end
                        mod._sd_bump("block_rearm_suppressed")
                        return
                    else
                        mod._sd_bump("block_rearm_suppressed")
                    end
                end
                if single_plan.wait and single_plan.wait > 0 and single_plan.wait + single_plan.lead < melee_tti then
                    if melee_tti <= CFG.MELEE_LAST_MOMENT_MAX + 0.06 then
                        _reserve_block(melee, t, ctx, ws)
                        _arm_input_veto(t, math.min(0.18, single_plan.wait + single_plan.lead + 0.04),nil,"pending_block")
                    end
                    return
                end
                -- A READY block plan outside the final press window means "wait to block", not
                -- "fall through to dodge". The old fallthrough is why normal melee could spend
                -- a dodge at ~0.6 s even though a legal block was already known.
                if single_plan.ready then
                    return
                end
            end

            if _request_ranged_push(ctx, ws, melee) then return end
            -- Block/parry cannot be proven in time. Ordinary horde may spend dodge only in the
            -- final ~0.28 s; never dodge merely because budget is available farther out. Elites
            -- and other non-horde melee retain the configured broader emergency window.
            local dodge_limit = _dodge_tti_limit(melee,ws)
            local evaded_r6=false
            if melee_tti <= dodge_limit then
                -- An attempted but native-rejected dodge is NOT a defense
                -- commitment. Do not steal camera/fire ownership if neither
                -- a legal slide nor a legal dodge could be queued.
                local accepted=_request_rear_forward_slide(ctx,ws,melee)
                    or _request_dodge(ctx,melee,dodge_limit)
                if accepted then
                    evaded_r6=true
                    _arm_input_veto(t,math.min(CFG.CRITICAL_INPUT_VETO_TTI,melee_tti+0.08))
                end
            elseif melee.is_horde then
                mod._sd_bump("horde_dodge_suppressed")
            elseif not scarce and melee_tti <= math.min(CFG.MELEE_MONITOR_TTI, dodge_limit + 0.12) then
                if _request_rear_forward_slide(ctx, ws, melee) then evaded_r6=true
                elseif _request_dodge(ctx, melee, dodge_limit) then evaded_r6=true end
            end
            -- R6: a "too late" block forecast is not a native limit. When no
            -- slide/dodge was queued and the native chain admits block now,
            -- start the guard anyway; the native server decides the hit.
            if not evaded_r6 and single_plan and single_plan.too_late and ws.melee
                and melee_tti > 0
                and (tonumber(single_plan.wait) or 0) <= _fixed_step() * 0.75 + 0.005
                and t >= (mod._block_rearm_after or 0)
                and mod._sd_heuristic_block_gate_open(melee, t) then
                mod._sd_bump("block_late_attempt_r6")
                mod._auto_block_required = true
                mod._block_reason = melee
                _arm_block_hold(t, melee, false, melee_tti)
                return
            end
        end
    end

    -- Protect a clearly unsafe LMB without turning SmartDefense into an aim/attack bot. This
    -- veto is fail-closed and only applies to a PROVEN local-player-targeted exact melee impact.
    -- It asks a narrow question: if the user's new attack starts now, will the runtime action
    -- chain prevent a proven block from becoming available before that impact? The LMB is never
    -- queued; the player may press again after the danger passes.
end
