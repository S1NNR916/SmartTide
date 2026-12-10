-- Responsibility: Native special ACK event model and separate followup/recovery lifecycle
-- Refactored from SmartMeleeNativeChainSolver_08.lua, source lines 5-292; load order preserved.
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function mod._sms.special_input_buffer(ws, edge)
        local inputs = ws and ws.template and ws.template.action_inputs or nil
        local key = edge and edge.chain_key or "special_action"
        local def = type(inputs) == "table" and inputs[key] or nil
        local value = type(def) == "table" and tonumber(def.buffer_time) or nil
        if value == nil and key ~= "special_action" then
            local fallback = type(inputs) == "table" and inputs.special_action or nil
            value = type(fallback) == "table" and tonumber(fallback.buffer_time) or nil
        end
        value = value or CFG.SMART_MELEE_SOLVER_SPECIAL_BUFFER_FALLBACK
        return math.max(0.04, math.min(CFG.SMART_MELEE_SOLVER_SPECIAL_BUFFER_MAX, value))
    end

    function mod._sms.special_chain_ready(ws, edge, wait)
        if wait == nil then return false, mod._sms.special_input_buffer(ws, edge) end
        local buffer = mod._sms.special_input_buffer(ws, edge)
        return wait <= buffer + _fixed_step() * 0.35 + 0.004, buffer
    end

    -- HOTFIX146 lifecycle telemetry: only source-native changes can advance the
    -- transaction. An input request, a graph edge or an animation does not prove
    -- effect, damage, contact, legal follow-up or recovery. This observer NEVER
    -- injects an action and retains no synthetic held key.
    local function lifecycle_stat146(key)
        local s=mod._smart_melee_lifecycle_stats146
        if not s then s={native_effect_ack=0,followup_native_start=0,
            recovery_transition=0,effect_consumed=0,interrupted=0,
            timeout=0,owner_cancel=0};mod._smart_melee_lifecycle_stats146=s end
        s[key]=(s[key] or 0)+1
    end
    local function lifecycle_finite146(x)
        return type(x)=='number' and x==x and x~=math.huge and x~=-math.huge and x or nil
    end
    -- A known false is a valid native toggle state; Lua's `and value or nil`
    -- expression silently converts false to nil and invalidates that evidence.
    local function native_slot_bool146(slot)
        if slot and type(slot.special_active)=='boolean' then
            return slot.special_active
        end
        return nil
    end
    -- Local bounded event trail. No unit, owner, camera, SteamID, whitelist,
    -- server damage, or target identifiers are retained. Events are emitted
    -- only on transitions, never in the per-frame predictor.
    function mod._sms.special_event146(stage,ws,now,action)
        if not lifecycle_finite146(now) then return end
        local ring=mod._smart_melee_native_events146
        if not ring then ring={};mod._smart_melee_native_events146=ring end
        if #ring>=24 then table.remove(ring,1) end
        local generation=mod._smart_melee_special_generation146 or 0
        local name=tostring(action or (ws and ws.action_name) or 'unknown')
        -- Two consecutive polls of the same stage/action/generation are not
        -- two independent native starts. Keep only transitions in this ring.
        local prior=ring[#ring]
        if prior and prior.stage==stage and prior.action==name
            and prior.generation==generation and math.abs(now-prior.at)<0.006 then return end
        ring[#ring+1]={stage=tostring(stage or 'UNKNOWN'),
            weapon=tostring(ws and ws.template_name or 'unknown'),
            action=name,at=now,generation=generation,
            owner_epoch=mod._intent_epoch or 0,
            native_start_t=lifecycle_finite146(ws and ws.action_start_t)}
    end
    -- Direct special sweeps do not set a lasting powered flag. Follow the
    -- actual ActionHandler action through its source damage WINDOW and the
    -- subsequent native action transition. Neither is proof of contact.
    function mod._sms.clear_direct_recovery146()
        if mod._smart_melee_direct_recovery146 then
            mod._smart_melee_direct_recovery146=nil
            lifecycle_stat146('direct_owner_cancel')
        end
    end
    function mod._sms.observe_direct_recovery146(ws,now)
        local tx=mod._smart_melee_direct_recovery146
        if not tx then return end
        if not lifecycle_finite146(now) or now<(tx.window_seen_at or tx.native_start_at or now)
            or not ws or not ws.melee or ws.template_name~=tx.template_name
            or (tx.slot~=nil and tx.slot~=ws.slot)
            or tx.epoch~=(mod._intent_epoch or 0) then
            mod._smart_melee_direct_recovery146=nil
            lifecycle_stat146('direct_owner_cancel')
            return
        end
        local same_action=ws.action_name==tx.action_name
            and ws.action_start_t==tx.native_action_start
            and ws.action_context_id146==tx.native_context146
        local timing=mod._sms.action_timing
        if same_action and ws.action and timing and timing.sweep_state143 then
            local state,_,allow_chain=timing.sweep_state143(ws,_local_player_ctx_raw())
            if state=='after_damage_window' and not tx.window_seen_at then
                tx.window_seen_at=now
                lifecycle_stat146('direct_damage_window_observed')
            end
            if allow_chain~=true then
                tx.awaiting_native_chain146=true
                return true
            end
        end
        if now>=tx.expires_at and (same_action or not tx.awaiting_native_chain146) then
            mod._smart_melee_direct_recovery146=nil
            lifecycle_stat146('direct_recovery_timeout')
            return
        end
        if not tx.window_seen_at then
            -- Shock/Power Maul direct specials have their own native-start
            -- watcher. Keep observing until the actual source damage window;
            -- an immediate ACK must NOT count as a contact-capable sweep.
            if not same_action then
                mod._smart_melee_direct_recovery146=nil
                lifecycle_stat146('direct_interrupted_or_unconfirmed')
                return
            end
            local scale=lifecycle_finite146(ws.time_scale) or 1
            if scale<=0 then scale=1 end
            local elapsed=timing and timing.native_elapsed21 and timing.native_elapsed21(ws,now)
            if elapsed==nil and ws.action==nil and tx.native_start_at then elapsed=now-tx.native_start_at end
            if elapsed and tx.native_window_end
                and elapsed>=tx.native_window_end/scale then
                tx.window_seen_at=now
                lifecycle_stat146('direct_damage_window_observed')
                return false
            end
            return true -- prevent competing synthetic input before native window
        end
        if same_action then return end
        -- This is an action-state transition after an OBSERVED damage window,
        -- not a synthetic action, attack report, contact or HIT/MISS.
        mod._smart_melee_direct_lifecycle_last146={
            stage='NATIVE_DIRECT_ACTION_TRANSITION',template_name=tx.template_name,
            action_name=tx.action_name,next_action=ws.action_name,
            damage_window_observed=true,contact='UNKNOWN',damage='UNKNOWN',
            observed_at=now,
        }
        lifecycle_stat146('direct_recovery_transition')
        mod._sms.special_event146('DIRECT_RECOVERY',ws,now,tx.action_name)
        mod._smart_melee_direct_recovery146=nil
    end

    function mod._sms.clear_special_followup146(reason)
        if mod._smart_melee_special_followup146 then
            lifecycle_stat146(reason=='timeout' and 'timeout' or 'owner_cancel')
        end
        mod._smart_melee_special_followup146=nil
    end
    function mod._sms.source_followup_chain146(actions,first,last)
        if type(actions)~='table' or not actions[first] or not actions[last]
            or first==last then return false,'missing-or-same-action' end
        local explored={}
        local function walk(name,remaining)
            if name==last then return true end
            if remaining==0 or explored[name] then return false end
            explored[name]=true
            local action=actions[name]
            local chains=action and action.allowed_chain_actions
            if type(chains)=='table' then
                for key,links in pairs(chains) do
                    if type(key)=='string' and type(links)=='table' then
                        local count=links.action_name and 1 or #links
                        for i=1,count do
                            local node=links.action_name and links or links[i]
                            local next_name=type(node)=='table' and node.action_name
                            if type(next_name)=='string' and actions[next_name]
                                and (next_name==last or walk(next_name,remaining-1)) then
                                explored[name]=nil
                                return true
                            end
                        end
                    end
                end
            end
            explored[name]=nil
            return false
        end
        return walk(first,3), 'native-graph-max-3'
    end
    -- A path existing somewhere in the source graph does NOT prove that the
    -- intermediate actions were observed in this particular transaction.
    -- A single native edge is only evidence after both action state and its
    -- strictly increasing ActionHandler generation were sampled.
    function mod._sms.source_direct_transition146(actions,from,to)
        if type(actions)~='table' or type(from)~='string' or type(to)~='string'
            or from==to or type(actions[from])~='table'
            or type(actions[to])~='table' then return false,nil end
        local chains=actions[from].allowed_chain_actions
        if type(chains)~='table' then return false,nil end
        for input,links in pairs(chains) do
            if type(input)=='string' and type(links)=='table' then
                if links.action_name==to then return true,input end
                for i=1,#links do
                    if type(links[i])=='table' and links[i].action_name==to then
                        return true,input
                    end
                end
            end
        end
        return false,nil
    end
    function mod._sms.observe_special_followup146(ws,now)
        local s=mod._smart_melee_special_followup146
        if not s then return false end
        if not lifecycle_finite146(now) or now<s.ack_at or not ws or not ws.melee
            or ws.template_name~=s.template_name or (s.slot~=nil and s.slot~=ws.slot)
            or s.epoch~=(mod._intent_epoch or 0) then
            mod._sms.clear_special_followup146('owner_change')
            return false
        end
        if now>=s.expires_at then
            mod._sms.special_event146('FOLLOWUP_TIMEOUT',ws,now,s.special_action)
            mod._sms.clear_special_followup146('timeout')
            return false
        end
        local actions=ws.template and ws.template.actions or {}
        local current=ws.action_name
        local native=actions[current]
        if not s.followup_action then
            -- A pre-existing sweep with a familiar name cannot become the
            -- native follow-up to a newly ACKed activation. Native clocks
            -- are in the ActionHandler domain, NOT in _now()'s domain.
            local current_clock=lifecycle_finite146(ws.action_start_t)
            local ack_clock=lifecycle_finite146(s.ack_action_start)
            local fresh=current_clock and ack_clock
                and current_clock>ack_clock+0.000001
            local origin=s.observed_chain_action146 or s.special_action
            local baseline=s.observed_chain_clock146 or ack_clock
            local new_generation=current_clock and baseline
                and current_clock>baseline+0.000001
            local direct,input=mod._sms.source_direct_transition146(actions,origin,current)
            local source_legal=current~=origin and native and fresh
                and new_generation and direct
            if source_legal and native.kind=='sweep' then
                s.followup_action=current
                s.followup_action_start=ws.action_start_t
                s.followup_seen_at=now
                s.followup_source_input146=input
                lifecycle_stat146('followup_native_start')
                mod._sms.special_event146('FOLLOWUP_NATIVE_START',ws,now,current)
            elseif source_legal and not s.followup_action then
                -- The observed intermediate link may be reused ONLY within
                -- this same weapon/epoch and this same monotonic native clock.
                -- No hit or attack start is credited here.
                s.observed_chain_action146=current
                s.observed_chain_clock146=current_clock
                mod._sms.special_event146('FOLLOWUP_CHAIN_STEP_OBSERVED',ws,now,current)
            elseif current~=origin and native and fresh
                and not s.unrelated_reported146 then
                s.unrelated_reported146=true
                -- An indirect graph path is still insufficient if all the
                -- intermediate actions were not actually sampled. Such a gap
                -- remains UNKNOWN rather than a fabricated native follow-up.
                local reachable=mod._sms.source_followup_chain146(actions,origin,current)
                mod._sms.special_event146(reachable and
                    'FOLLOWUP_INTERMEDIATE_UNVERIFIED' or
                    'FOLLOWUP_SOURCE_UNVERIFIED',ws,now,current)
            end
            -- Re-activation is suppressed only while awaiting a legal follow-up.
            return s.followup_action==nil
        end
        local wave=s.template_name=='forcesword_2h_p1_m1' or s.template_name=='forcesword_2h_p1_m2'
        if not s.effect_consumed and s.observed_active==true and ws.slot_component
            and ws.slot_component.special_active==false then
            s.effect_consumed=true
            lifecycle_stat146(wave and 'wave_primer_ended_unknown19' or
                s.crusher135 and 'crusher_effect_ended_unknown135' or 'effect_consumed')
        end
        if current==s.followup_action and ws.action_start_t==s.followup_action_start then
            -- The action must remain in its native generation long enough for
            -- the source contact window. This is *WINDOW* evidence only; it
            -- cannot be reported as contact, damage, stagger, or a kill.
            local active_action=actions[s.followup_action]
            local scale=lifecycle_finite146(ws.time_scale) or 1
            if scale<=0 then scale=1 end
            local end_t=lifecycle_finite146(active_action and active_action.damage_window_end)
                or lifecycle_finite146(active_action and active_action.damage_window_start)
            local timing=mod._sms.action_timing
            local elapsed=timing and timing.native_elapsed21 and timing.native_elapsed21(ws,now)
            if elapsed==nil and ws.action==nil then elapsed=now-s.followup_seen_at end
            if not s.window_observed_at146 and end_t and end_t>=0
                and elapsed and elapsed >= end_t/scale then
                s.window_observed_at146=now
                s.native_window_elapsed21=elapsed
                mod._sms.special_event146('FOLLOWUP_WINDOW_OBSERVED',ws,now,s.followup_action)
                lifecycle_stat146('followup_damage_window_observed')
            end
            return false
        end
        local finished=actions[s.followup_action]
        local scale=lifecycle_finite146(ws.time_scale) or 1
        if scale<=0 then scale=1 end
        local elapsed=s.native_window_elapsed21
            or (ws.action==nil and now-s.followup_seen_at)
        local window=lifecycle_finite146(finished and finished.damage_window_end)
            or lifecycle_finite146(finished and finished.damage_window_start)
        -- No damage/contact claim: this is only evidence that the native action
        -- advanced past its source damage window and entered another state.
        if s.window_observed_at146 and elapsed and window and window>=0
            and elapsed>=window/scale then
            lifecycle_stat146('recovery_transition')
            mod._sms.special_event146('FOLLOWUP_RECOVERY',ws,now,s.followup_action)
            mod._smart_melee_special_lifecycle_last146={stage='NATIVE_RECOVERY_TRANSITION',
                template_name=s.template_name,special_action=s.special_action,
                followup_action=s.followup_action,effect_consumed=(wave or s.crusher135) and "UNKNOWN" or s.effect_consumed==true,
                wave_effect=wave and "UNKNOWN" or nil,
                observed_at=now,damage='UNKNOWN',contact='UNKNOWN'}
        else
            lifecycle_stat146('interrupted')
            mod._sms.special_event146('FOLLOWUP_INTERRUPTED',ws,now,s.followup_action)
            mod._smart_melee_special_lifecycle_last146={stage='INTERRUPTED_AFTER_FOLLOWUP',
                template_name=s.template_name,observed_at=now,damage='UNKNOWN'}
        end
        mod._smart_melee_special_followup146=nil
        return false
    end

    -- Intentional internal cross-module dependencies (same native lifecycle).
    mod._sms._lifecycle_stat146 = lifecycle_stat146
    mod._sms._lifecycle_finite146 = lifecycle_finite146
    mod._sms._native_slot_bool146 = native_slot_bool146

end
