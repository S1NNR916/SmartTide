-- Responsibility: Source/parser admission, special hold ownership and safe synthetic special/push sequences
-- Refactored from SmartMeleeInputAndAttackExecution_01.lua, source lines 66-459; load order preserved.
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    -- NEXT5: A native special/push can require two cache writes in one frame,
    -- while the canonical Core setter exposes no transactional batch/rollback.
    -- If the first synthetic hold was written but the second press or the
    -- immediate rollback was rejected, retain ONLY a short, owner-scoped
    -- cleanup lease and retry in the existing Core InputService lane.
    -- NEXT6: Core is the ONE owner of fixed-frame compound cache writes.
    -- Native admission is checked by the caller before this API is used.
    local function core_batch_next6(cache,lookup,index,ws,now,ops)
        if type(mod.smartmelee_input_batch_next6)~='function' then return nil,'core-api-unavailable' end
        return mod.smartmelee_input_batch_next6(cache,lookup,index,ws,ops,now,{
            ctx=_local_player_ctx_raw(),epoch=mod._intent_epoch or 0,
            slot=ws.slot,template=ws.template,native_admitted=true})
    end

    local function next5_orphan_owner_taken(kind)
        if mod._physical_rmb_held==true or mod._physical_lmb_held==true
            or mod._auto_block_required==true or mod._pending_block_unit~=nil
            or mod._parry_request==true or mod._dodge_request==true
            or mod._auto_push_request==true or mod._voltaic_request==true then
            return true
        end
        return false
    end

    local function next5_orphan_lease(ws,now)
        if not ws or type(now)~='number' or now~=now then return nil end
        return {template_ref=ws.template,template_name=ws.template_name,
            slot=ws.slot,epoch=mod._intent_epoch or 0,created_at=now}
    end

    local function next5_flush_orphan(field,kind,raw,ws,now,lookup,input_cache,index)
        local lease=mod[field]
        if not lease then return false end
        -- Stale, cross-weapon, manual/Defense and expired leases may NEVER
        -- write into the new owner's cache. Expiration bounds retries.
        if not ws or ws.template~=lease.template_ref
            or ws.template_name~=lease.template_name or ws.slot~=lease.slot
            or (mod._intent_epoch or 0)~=lease.epoch
            or type(now)~='number' or now~=now
            or now<lease.created_at or now-lease.created_at>0.35
            or next5_orphan_owner_taken(kind) then
            mod[field]=nil
            return false
        end
        if lookup and lookup[raw]
            and _cache_set(input_cache,lookup,raw,index,false)==true then
            mod[field]=nil
        end
        return true -- reserve this frame even on unsuccessful cache release
    end

    function mod._sms.flush_special_orphan_hold_next5(ws,now,lookup,input_cache,index)
        return next5_flush_orphan('_smart_melee_special_orphan_hold_next5',
            'special','weapon_extra_hold',ws,now,lookup,input_cache,index)
    end

    function mod._sms.flush_push_orphan_guard_next5(ws,now,lookup,input_cache,index)
        return next5_flush_orphan('_smart_melee_push_orphan_guard_next5',
            'push','action_two_hold',ws,now,lookup,input_cache,index)
    end

    function mod._sms.clear_owned_special_hold146()
        mod._smart_melee_special_hold_action=nil
        mod._smart_melee_special_hold_until=0
        mod._smart_melee_special_hold_start146=nil
        mod._smart_melee_special_hold_fixed_start21=nil
        mod._smart_melee_special_hold_clock_generation21=nil
        mod._smart_melee_special_hold_template146=nil
        mod._smart_melee_special_hold_slot146=nil
        mod._smart_melee_special_hold_epoch146=nil
        mod._smart_melee_special_hold_observed146=nil
        mod._smart_melee_special_hold_chain146=nil
        mod._smart_melee_special_hold_pre_start146=nil
        mod._smart_melee_special_hold_native_start146=nil
    end

    function mod._sms.owns_special_hold146(ws)
        if not ws or not mod._smart_melee_special_hold_action then return false end
        local template=mod._smart_melee_special_hold_template146
        local slot=mod._smart_melee_special_hold_slot146
        if template and ws.template_name~=template then return false end
        if slot and ws.slot~=slot then return false end
        if mod._smart_melee_special_hold_epoch146~=nil
            and mod._smart_melee_special_hold_epoch146~=(mod._intent_epoch or 0) then
            return false
        end
        if mod._smart_melee_special_hold_clock_generation21 and mod.smart_time
            and mod._smart_melee_special_hold_clock_generation21~=mod.smart_time:generation() then return false end
        return true
    end

    -- NATIVE_EXECUTION146: a special started by a PRESSED edge may own a second
    -- native RELEASE chain. Power-maul shields use this graph (pressed ->
    -- special_start -> hold true/false -> activation). Do not confuse this with
    -- a standalone toggle, direct sweep, or client-side activation ACK.
    function mod._sms.special_second_stage146(ws,edge,lookup)
        if not ws or not edge or edge.kind~='special' or
            edge.chain_key~='special_action' then return nil end
        local actions=ws.template and ws.template.actions
        local inputs=ws.template and ws.template.action_inputs
        local start=actions and actions[edge.action_name]
        local root=actions and actions[ws.action_name]
        if type(start)~='table' then return nil end
        local found=false
        if type(root)=='table' then
            local links=root.allowed_chain_actions and root.allowed_chain_actions.special_action
            if type(links)=='table' then
                if links.action_name==edge.action_name then found=true
                else
                    for i=1,#links do
                        if type(links[i])=='table' and links[i].action_name==edge.action_name then
                            found=true;break
                        end
                    end
                end
            end
        elseif ws.action_name=='none' and start.start_input=='special_action' then
            -- Some legal native modes (Transonic default activation) start
            -- directly from the hierarchy while ActionHandler has no current
            -- action. This is NOT permission to synthesize a root by name:
            -- the exact parser input must be present in native hierarchy.
            for _,node in ipairs(ws.template.action_input_hierarchy or {}) do
                if type(node)=='table' and node.input=='special_action' then
                    found=true;break
                end
            end
        end
        if not found then return nil end
        local release=start.allowed_chain_actions and start.allowed_chain_actions.special_action_release
        if type(release)~='table' then return nil end
        local targets=release.action_name and {release} or release
        local final
        for i=1,#targets do
            local name=targets[i] and targets[i].action_name
            if name and actions[name] then
                if final then return nil end -- ambiguous native second stage
                final=name
            end
        end
        if not final then return nil end
        local def=inputs and inputs.special_action_release
        local seq=def and def.input_sequence
        local first,second=seq and seq[1],seq and seq[2]
        if type(first)~='table' or first.input~='weapon_extra_hold'
            or first.value~=true or type(second)~='table'
            or second.input~='weapon_extra_hold' or second.value~=false
            or seq[3]~=nil or not (lookup and lookup.weapon_extra_hold) then
            return nil -- never invent an input protocol
        end
        local duration,why=mod._sms.action_timing.native_input_duration146(
            ws.template,'special_action_release','weapon_extra_hold')
        if type(duration)~='number' or duration<0 or duration>1.5 then return nil end
        return {final_action=final,minimum_hold=duration,reason=why}
    end

    -- LIVE146 NEXT: authorize an automated special from the CURRENT source-native
    -- action graph AND from its input parser, not from a target action name alone.
    -- This is intentionally independent of the historical 149-case fixture,
    -- which calls the executor from the non-existent action `none`.
    function mod._sms.special_native_admission146(ws, edge, lookup)
        if not ws or not edge or not ws.melee or type(ws.template)~='table' then
            return false,'missing-weapon'
        end
        local actions=ws.template.actions
        local inputs=ws.template.action_inputs
        if type(actions)~='table' or type(inputs)~='table' then
            return false,'missing-native-template'
        end
        local target=actions[edge.action_name]
        local current=actions[ws.action_name]
        local idle=ws.action_name=='none' or ws.action_name==nil
        if type(target)~='table' or (not idle and type(current)~='table') then
            return false,'missing-native-action-root'
        end
        if edge.source_action and edge.source_action~=ws.action_name
            and not (idle and edge.source_action=='action_wield') then
            return false,'stale-special-source-action'
        end
        local key=edge.chain_key or target.start_input or 'special_action'
        local definition=inputs[key]
        local sequence=type(definition)=='table' and definition.input_sequence or nil
        local timing=mod._sms.action_timing
        local observed_settings21
        if timing and timing.resolve_input_sequence21 then
            sequence,observed_settings21=timing.resolve_input_sequence21(ws.template,key,_local_player_ctx_raw())
        end
        local first=type(sequence)=='table' and sequence[1] or nil
        local second=type(sequence)=='table' and sequence[2] or nil
        local wanted=edge.kind=='special_hold' and 'weapon_extra_hold' or 'weapon_extra_pressed'
        if (observed_settings21 or edge.sphere142) and edge.kind~='special_hold' and first
            and (first.input=='weapon_extra_pressed' or first.input=='weapon_extra_hold') then
            wanted=first.input
        end
        if type(first)~='table' or first.input~=wanted or first.value~=true
            or first.inputs or first.input_setting or first.hold_input_alias or first.condition_func
            or ((observed_settings21 or edge.sphere142) and edge.kind~='special_hold'
                and first.duration~=nil and first.duration~=0)
            or (first.hold_input and first.hold_input~=wanted)
            or second~=nil or not (lookup and lookup[wanted]) then
            return false,'native-input-protocol'
        end
        local fixed_t=timing.fixed_time(ws,_now())
        if idle then
            if target.start_input~=key then return false,'idle-input-mismatch' end
            local base=false
            for _,node in ipairs(ws.template.action_input_hierarchy or {}) do
                if node.input==key then base=true;break end
            end
            if not base then return false,'idle-input-outside-hierarchy' end
            local legal,reason=timing.native_admission146(ws,_local_player_ctx_raw(),key,edge.action_name,fixed_t,wanted)
            return legal==true,reason,legal==true and wanted or nil
        end
        local links=current.allowed_chain_actions
        local chain=type(links)=='table' and links[key] or nil
        local legal=false
        if type(chain)=='table' then
            if chain.action_name==edge.action_name then legal=true
            else
                for i=1,#chain do
                    local item=chain[i]
                    if type(item)=='table' and item.action_name==edge.action_name then
                        legal=true;break
                    end
                end
            end
        end
        if not legal then return false,'not-in-current-native-chain' end
        local wait=tonumber(edge._sms_runtime_wait)
        if wait and (wait~=wait or wait<0 or
            wait>mod._sms.special_input_buffer(ws,edge)+_fixed_step()*0.35+0.004) then
            return false,'native-input-window'
        end
        local admitted,reason=timing.native_admission146(ws,_local_player_ctx_raw(),key,edge.action_name,fixed_t,wanted)
        if admitted~=true then return false,reason or 'native-admission-unavailable' end
        return true,'native-chain-and-parser',wanted
    end

    -- Source-rooted Transonic toggles share the weapon-extra parser input,
    -- but the desired activation/deactivation is chosen by the live native
    -- slot mode. Both action_wield and attack chains can expose BOTH action
    -- names; the parser/slot state decides which one is legal now.
    function mod._sms.transonic_toggle_admission146(ws,edge,lookup)
        if not ws or not edge or not ws.slot_component or not ws.template
            or type(ws.template.actions)~='table'
            or ws.template.weapon_special_class~='WeaponSpecialActivateToggle' then
            return false,'transonic-missing-native-state'
        end
        local action=ws.template.actions[edge.action_name]
        if not action or action.kind~='toggle_special_with_block' then
            return false,'transonic-not-native-toggle'
        end
        local wants_active=edge.action_name=='action_special_activate'
        local wants_inactive=edge.action_name=='action_special_deactivate'
        if not wants_active and not wants_inactive then
            return false,'transonic-unknown-toggle-branch'
        end
        if type(ws.slot_component.special_active)~='boolean' then
            return false,'transonic-native-mode-unknown'
        end
        if (wants_active and ws.slot_component.special_active)
            or (wants_inactive and not ws.slot_component.special_active) then
            return false,'transonic-native-mode-already-set'
        end
        local probe={kind='special',action_name=edge.action_name,
            chain_key='special_action',source_action=ws.action_name}
        return mod._sms.special_native_admission146(ws,probe,lookup)
    end

    function mod._sms.special_input(input_cache, lookup, index, now, edge, ws, plan_context)
        local behavior=edge and edge._sms_special_behavior
        if behavior=='activation' and mod._sms.crusher_special_ready135
            and not mod._sms.crusher_special_ready135(ws) then return false end
        local selected_raw21
        if edge and edge.kind=='special_release' then
            local owned=mod._smart_melee_special_hold_action
            if not owned or not ws or not ws.template or not ws.template.action_inputs
                or not ws.template.action_inputs.special_action_release then return false end
            if ws.action_name~=owned or not mod._sms.owns_special_hold146(ws) then return false end
            -- A release must belong to the native start after our first PRESS.
            -- The matching action name can be an OLD or replicated state.
            local prior=mod._smart_melee_special_hold_pre_start146
            if prior~=nil then
                local current=ws.action_start_t
                if type(current)~='number' or current~=current
                    or current<=prior+0.000001 then return false end
                local seen=mod._smart_melee_special_hold_native_start146
                if seen~=nil and seen~=current then return false end
                mod._smart_melee_special_hold_native_start146=current
            elseif ws.action_start_t==nil then
                return false -- no native generation evidence
            end
            if mod._smart_melee_special_hold_chain146
                and edge.action_name~=mod._smart_melee_special_hold_chain146 then return false end
            local settings=ws.template.actions and ws.template.actions[ws.action_name]
            local stop=settings and settings.stop_input=='special_action_release'
            if not stop and not edge._sms_native_chain_admitted then
                return false -- a native stop or an admitted chain is mandatory
            end
            local timing=mod._sms.action_timing
            local release_input=ws.template.action_inputs.special_action_release
            local sequence=release_input and release_input.input_sequence
            local first=type(sequence)=='table' and sequence[1] or nil
            local second=type(sequence)=='table' and sequence[2] or nil
            -- Native input setups use two *different* release protocols:
            --  * slabshield: one raw weapon_extra_release=true;
            --  * powermaul shield: hold weapon_extra_hold for >=.25 sec,
            --    then weapon_extra_hold=false in the same buffered sequence.
            -- Never substitute one protocol for the other.
            local release_key,release_value
            if first and first.value==true and first.input=='weapon_extra_release'
                and second==nil then
                release_key='weapon_extra_release';release_value=true
            elseif first and first.value==true and first.input=='weapon_extra_hold'
                and type(second)=='table' and second.input=='weapon_extra_hold'
                and second.value==false then
                release_key='weapon_extra_hold';release_value=false
            else
                return false -- unrecognized native parser sequence
            end
            if not lookup[release_key] then return false end
            local ready=timing and timing.native_hold_ready146 and
                timing.native_hold_ready146(ws.template,'special_action_release',
                    first.input,mod._smart_melee_special_hold_fixed_start21
                        or (ws.action==nil and mod._smart_melee_special_hold_start146),
                    timing.fixed_time(ws,now),_fixed_step())
            if ready~=true then return false end
            local ops={{key=release_key,value=release_value}}
            if release_key=='weapon_extra_release' and lookup.weapon_extra_hold then
                ops[#ops+1]={key='weapon_extra_hold',value=false}
            end
            local released=_sms_batch_write_next6(input_cache,lookup,index,now,ws,ops)
            if released then
                if mod._sms.special_event146 then
                    mod._sms.special_event146('SPECIAL_NATIVE_RELEASE',ws,now,edge.action_name)
                end
                mod._sms.clear_owned_special_hold146()
                _mark_injection('smart-melee-special-native-release')
            end
            return released
        end
        if behavior=='unknown' or behavior=='utility' or behavior=='parry' then return false end
        local same_owned_hold=edge and edge.kind=='special_hold'
            and mod._smart_melee_special_hold_action==edge.action_name
            and mod._sms.owns_special_hold146(ws)
        -- A manual or late native start may outlive the input transaction.
        -- Its slot can still read inactive until the actual activation frame.
        -- Leave the native action alone. Owned release/hold is handled above.
        if not same_owned_hold and ws and ws.template and ws.template.actions
            and (behavior=='activation' or behavior=='mode_toggle' or behavior=='deactivation') then
            local running=ws.template.actions[ws.action_name]
            local kind=running and running.kind
            if kind=='activate_special' or kind=='toggle_special' or kind=='toggle_special_with_block' then
                mod._smart_melee_special_admission146='native-special-running'
                mod._smart_melee_plan_cache_key=nil
                return false
            end
            if behavior=='mode_toggle' and ws.template_name=='crowbar_p1_m1' then
                local victim=edge.crowbar_target143
                if not victim or not HEALTH_ALIVE[victim] or victim~=mod._smart_melee_target_unit
                    or not plan_context or not plan_context.status or plan_context.status.unit~=victim
                    or plan_context.weapon_template~=ws.template or type(plan_context.runtime_special_active)~='boolean'
                    or not ws.action then return false end
            end
            if behavior=='mode_toggle' and plan_context and plan_context.runtime_special_active~=nil
                and (not ws.slot_component or ws.slot_component.special_active~=plan_context.runtime_special_active) then
                mod._smart_melee_special_admission146='native-mode-changed'
                mod._smart_melee_plan_cache_key=nil
                return false
            end
        end
        -- Re-read the slot at emission. A toggle selected before a manual
        -- activation can otherwise turn the player's power OFF.
        if not same_owned_hold and behavior=='activation' then
            local slot=ws and ws.slot_component
            local state=slot and ws.template and mod._sms.runtime_special_state(ws)
            if not state or slot.special_active~=false or not state.ready
                or state.charge_gated and state.max_charges and state.charges>state.max_charges then
                mod._smart_melee_special_admission146=slot and slot.special_active==true
                    and 'already-active' or 'activation-slot-or-balance-unverified'
                mod._smart_melee_plan_cache_key=nil
                return false
            end
        end
        if not same_owned_hold and mod._sms.special_pending136 and mod._sms.special_pending136() then return false end
        local actions=ws and ws.template and ws.template.actions
        local action=edge and actions and actions[edge.action_name]
        local sphere=action and action.kind=="weapon_shout" and ws.template.weapon_special_class=="WeaponSpecialHitChargesDecreaseWithTime"
        if sphere or edge and edge.sphere142 then
            if not sphere or not edge.sphere142 or behavior~="direct" or not mod._sms.weapon_exceptions
                or not mod._sms.weapon_exceptions.sphere_shout142(ws,plan_context,action,HEALTH_ALIVE) then
                mod._smart_melee_special_admission146="shout-target-cost-or-owner-changed"
                return false
            end
        end
        if action and action.kind=="activate_special"
            and ws.template.weapon_special_class=="WeaponSpecialKillCountCharges" then
            local slot=ws.slot_component
            local resource=plan_context and plan_context.powered_resource146
            local fresh=mod._sms.runtime_special_state(ws,true).resource
            if not (resource and fresh and resource.class=="WeaponSpecialKillCountCharges"
                and plan_context.weapon_template==ws.template and resource.template_name==ws.template_name
                and fresh.template_name==resource.template_name and fresh.slot==resource.slot
                and fresh.context==resource.context and fresh.start==resource.start
                and fresh.clock==resource.clock and fresh.simulation==resource.simulation
                and fresh.owner_epoch==resource.owner_epoch
                and slot and slot.special_active==false and fresh.balance>=0
                and fresh.balance==resource.balance and slot.num_special_charges==resource.balance) then
                mod._smart_melee_special_admission146="wave-resource-owner-or-balance-changed"
                mod._smart_melee_plan_cache_key=nil
                return false
            end
        end
        if ws and ws.template_name=="powermaul_p3_m1" and action and action.kind=="toggle_special" then
            local slot=ws.slot_component
            local wanted=behavior=='deactivation'
            if not slot or slot.special_active~=wanted
                or not wanted and behavior~='activation'
                or wanted and (not plan_context or not mod._sms.arc_should_deactivate(plan_context,now,ws)) then
                return false
            end
            if not wanted then
                local tweak=ws.template and ws.template.weapon_special_tweak_data
                local required=tweak and tweak.num_charges_to_activate
                local charges=slot.num_special_charges
                if type(required)~="number" or required~=required or required<=0 or required==math.huge
                    or type(charges)~="number" or charges~=charges or charges==math.huge or charges<required then
                    mod._smart_melee_special_admission146="arc-native-charge-unavailable11"
                    return false
                end
            end
        end
        if not same_owned_hold and action and action.charge_template
            and (behavior=='activation' or action.kind=='activate_special') then
            local timing=mod._sms.action_timing
            local safe,reason
            if timing and timing.immediate_peril146 then
                safe,reason=timing.immediate_peril146(ws,_local_player_ctx_raw(),action,1)
            end
            if safe~=true then
                mod._smart_melee_special_admission146=reason or 'peril-owner-unknown'
                return false
            end
        end
        -- Apply the new strict action-graph gate to DIRECT sweeps and held
        -- specials. Activation/toggle families retain their existing separate
        -- native slot/ACK arbitration: changing those here would block legal
        -- idle activation on templates whose runtime exposes no action root.
        local transonic_toggle146=behavior=='mode_toggle' and edge and ws
            and ws.template and ws.template.weapon_special_class=='WeaponSpecialActivateToggle'
            and type(ws.template.actions)=='table'
            and ws.template.actions[edge.action_name]
            and ws.template.actions[edge.action_name].kind=='toggle_special_with_block'
        if transonic_toggle146 then
            local admitted,reason,raw=mod._sms.transonic_toggle_admission146(ws,edge,lookup)
            if not admitted then
                mod._smart_melee_special_admission146=reason
                return false
            end
            selected_raw21=raw
        elseif not same_owned_hold and (behavior=='direct' or edge.kind=='special_hold'
            or (ws and ws.action)) then
            local admitted,reason,raw=mod._sms.special_native_admission146(ws,edge,lookup)
            if not admitted then
                mod._smart_melee_special_admission146=reason
                return false
            end
            selected_raw21=raw
        end
        local mode_switch = edge and edge._sms_special_behavior == "mode_toggle"
        if mode_switch and now < (mod._smart_melee_mode_switch_next_t or 0) then return false end
        if edge and edge.kind == "special_hold" then
            local same_hold = mod._smart_melee_special_hold_action == edge.action_name
                and mod._sms.owns_special_hold146(ws)
                and now < (mod._smart_melee_special_hold_until or 0)
            if not same_hold and now < (mod._smart_melee_special_next_t or 0) then return false end
            -- Input admission must precede state ownership. When the channel
            -- is absent or another owner vetoes injection, no fabricated
            -- special is pending and no rearm timer is consumed.
            if not lookup.weapon_extra_hold then return false end
            local injected = _sms_batch_write_next6(input_cache,lookup,index,now,ws,
                {{key='weapon_extra_hold',value=true}})
            if not injected then return false end
            _smart_melee_suppress_lmb(input_cache,lookup,index)
            if not same_hold then
                mod._smart_melee_special_hold_action = edge.action_name
                mod._smart_melee_special_hold_template146 = ws and ws.template_name or nil
                mod._smart_melee_special_hold_slot146 = ws and ws.slot or nil
                mod._smart_melee_special_hold_epoch146=mod._intent_epoch or 0
                mod._smart_melee_special_hold_start146=now
                mod._smart_melee_special_hold_fixed_start21=mod._sms.action_timing.fixed_time(ws,now)
                mod._smart_melee_special_hold_clock_generation21=mod.smart_time and mod.smart_time:generation()
                mod._smart_melee_special_hold_pre_start146=ws and ws.action_start_t or nil
                mod._smart_melee_special_hold_native_start146=nil
                mod._smart_melee_special_hold_until = now + CFG.SMART_MELEE_SOLVER_SPECIAL_HOLD_MAX
                mod._smart_melee_special_next_t = mod._smart_melee_special_hold_until + CFG.SMART_MELEE_SOLVER_SPECIAL_REARM
                mod._sms.note_special_injected(ws, edge, now)
                mod:info("SMARTMELEE SPECIAL inject template=%s behavior=%s action=%s wait=%s buffer=%.3f hold=true",
                    tostring(ws and ws.template_name or ""), tostring(edge and edge._sms_special_behavior or "unknown"),
                    tostring(edge and edge.action_name or "-"),
                    tostring(edge and edge._sms_runtime_wait or "-"),
                    mod._sms.special_input_buffer(ws, edge))
                mod._smart_melee_plan_cache_key = nil
                mod._smart_melee_plan_next_t = 0
            end
            _mark_injection("smart-melee-special-hold")
            return true
        end
        if now < (mod._smart_melee_special_next_t or 0) then return false end
        -- A native two-step start must have an observable release channel
        -- BEFORE the first key is sent. Never leave a shield charge stuck.
        local requires_followup=edge and ws and ws.template and ws.template.actions
            and ws.template.actions[edge.action_name]
        requires_followup=requires_followup and requires_followup.allowed_chain_actions
            and requires_followup.allowed_chain_actions.special_action_release
        local second_stage=mod._sms.special_second_stage146(ws,edge,lookup)
        if requires_followup and not second_stage then
            mod._smart_melee_special_admission146='native-release-chain-unavailable'
            return false
        end
        mod._sms.clear_owned_special_hold146()
        -- Native two-stage activation requires the raw hold and press in the
        -- SAME fixed-frame input buffer. Arm the hold FIRST. If that channel
        -- fails, do not emit a standalone press (which would start an
        -- unfinishable native action). Never own a pending hold on partial
        -- cache writes; a failed pressed edge attempts to clear our hold.
        local injected=false
        if sphere then
            if not second_stage or selected_raw21~="weapon_extra_hold" then return false end
            injected=_sms_batch_write_next6(input_cache,lookup,index,now,ws,{{key=selected_raw21,value=true}})
            second_stage=nil -- native action_end owns release, never request the next paid stage
        elseif second_stage then
            if selected_raw21 and selected_raw21~='weapon_extra_pressed' then
                mod._smart_melee_special_admission146='conditional-two-stage-start-unsupported'
                return false
            end
            if not lookup.weapon_extra_pressed or not lookup.weapon_extra_hold then
                mod._smart_melee_special_admission146='native-two-stage-input-missing'
                return false
            end
            local core_result,why=core_batch_next6(input_cache,lookup,index,ws,now,{
                {key='weapon_extra_hold',value=true},
                {key='weapon_extra_pressed',value=true}})
            if core_result~=nil then
                if core_result~=true then
                    mod._smart_melee_special_admission146=why or 'core-batch-denied'
                    return false
                end
                injected=true
            else
                -- Historical offline mocks predate Core's installed contract.
                -- In LIVE (ws.action), refuse legacy non-atomic fallback.
                if ws.action then
                    mod._smart_melee_special_admission146='core-batch-unavailable'
                    return false
                end
                if _cache_set(input_cache,lookup,'weapon_extra_hold',index,true)~=true then
                    mod._smart_melee_special_admission146='native-two-stage-hold-unavailable'
                    return false
                end
                injected=_cache_set(input_cache,lookup,'weapon_extra_pressed',index,true)==true
                if not injected then
                    if _cache_set(input_cache,lookup,'weapon_extra_hold',index,false)~=true then
                        mod._smart_melee_special_orphan_hold_next5=next5_orphan_lease(ws,now)
                    end
                    mod._smart_melee_special_admission146='native-two-stage-press-unavailable'
                    return false
                end
            end
        else
            local raw=selected_raw21 or 'weapon_extra_pressed'
            if lookup[raw] then
                local ops={{key=raw,value=true}}
                if raw~='weapon_extra_hold' and lookup.weapon_extra_hold then
                    ops[#ops+1]={key='weapon_extra_hold',value=false}
                end
                injected=_sms_batch_write_next6(input_cache,lookup,index,now,ws,ops)
            end
        end
        if injected then
            _smart_melee_suppress_lmb(input_cache,lookup,index)
            if second_stage then
                -- Own the pending native hold, but do not ACK its effect.
                -- The observed start in _02 validates its identity before release.
                mod._smart_melee_special_hold_action=edge.action_name
                mod._smart_melee_special_hold_template146=ws.template_name
                mod._smart_melee_special_hold_slot146=ws.slot
                mod._smart_melee_special_hold_epoch146=mod._intent_epoch or 0
                mod._smart_melee_special_hold_start146=now
                mod._smart_melee_special_hold_fixed_start21=mod._sms.action_timing.fixed_time(ws,now)
                mod._smart_melee_special_hold_clock_generation21=mod.smart_time and mod.smart_time:generation()
                mod._smart_melee_special_hold_pre_start146=ws.action_start_t
                mod._smart_melee_special_hold_native_start146=nil
                mod._smart_melee_special_hold_until=now+math.max(0.04,
                    second_stage.minimum_hold+_fixed_step()*0.8)
                mod._smart_melee_special_hold_chain146=second_stage.final_action
                mod._smart_melee_special_hold_observed146=nil
            end
            mod._smart_melee_special_next_t = now + CFG.SMART_MELEE_SOLVER_SPECIAL_REARM
            if mode_switch then mod._smart_melee_mode_switch_next_t = now + CFG.SMART_MELEE_SOLVER_MODE_SWITCH_REARM end
            if edge._sms_special_behavior == "direct" and ws
                and (tostring(ws.template_name or ""):find("powermaul_p1", 1, true)
                    or tostring(ws.template_name or ""):find("powermaul_p2", 1, true)) then
                mod._smart_melee_shock_next_t = now + CFG.SMART_MELEE_SHOCK_SPECIAL_REARM
            end
            mod._sms.note_special_injected(ws, edge, now)
            mod:info("SMARTMELEE SPECIAL inject template=%s behavior=%s action=%s wait=%s buffer=%.3f hold=false",
                tostring(ws and ws.template_name or ""), tostring(edge and edge._sms_special_behavior or "unknown"),
                tostring(edge and edge.action_name or "-"), tostring(edge and edge._sms_runtime_wait or "-"),
                mod._sms.special_input_buffer(ws, edge))
            mod._smart_melee_plan_cache_key = nil
            mod._smart_melee_plan_next_t = 0
            _mark_injection(mode_switch and "smart-melee-mode-switch" or "smart-melee-special")
        end
        return injected
    end
    -- REV2 10.1: count why a planned melee special input was refused, per
    -- mission (frames, not opportunities). Diagnostics only; the reason is
    -- set by the gates above and was previously never reported.
    do
        local special_input_raw146=mod._sms.special_input
        local function counted146(...)
            local reason=mod._smart_melee_special_admission146
            if not (...) and type(reason)=='string' then
                local rows=mod._smart_melee_special_refusals_rev2
                if type(rows)~='table' then rows={n=0};mod._smart_melee_special_refusals_rev2=rows end
                if rows[reason] then rows[reason]=rows[reason]+1
                elseif rows.n<32 then rows[reason]=1;rows.n=rows.n+1 end
            end
            return ...
        end
        function mod._sms.special_input(...)
            mod._smart_melee_special_admission146=nil
            return counted146(special_input_raw146(...))
        end
    end

    function mod._sms.push_input(input_cache, lookup, index, now, ws, edge)
        if now < (mod._smart_melee_push_next_t or 0) then return false end
        -- A timed/conditional native push can be selected by ActionHandler
        -- differently from the planner's preferred branch. Never send the
        -- simultaneous guard+attack pair without that exact admission.
        if ws and ws.action then
            local timing=mod._sms.action_timing
            local t=timing and timing.fixed_time and timing.fixed_time(ws,now)
            local action=edge and edge.action_name
            if not t or not action or not timing or not timing.native_admission146
                or timing.native_admission146(ws,_local_player_ctx_raw(),
                    'push',action,t,'action_one_pressed')~=true then
                mod._smart_melee_native_veto146='native-push-not-admitted'
                return false
            end
        end
        -- A native push requires BOTH guard-hold and attack-press in the same
        -- input frame. Preflight channels before writing, so a missing attack
        -- channel never leaves an accidental automatic guard behind.
        if not lookup.action_two_hold or not lookup.action_one_pressed then return false end
        local ops={{key='action_two_hold',value=true},
            {key='action_one_pressed',value=true}}
        if lookup.action_one_hold then ops[#ops+1]={key='action_one_hold',value=false} end
        local result=core_batch_next6(input_cache,lookup,index,ws,now,ops)
        if result~=nil then
            if result~=true then return false end
        else
            if ws and ws.action then return false end -- never silently downgrade LIVE
            if _cache_set(input_cache,lookup,"action_two_hold",index,true)~=true then return false end
            if _cache_set(input_cache,lookup,"action_one_pressed",index,true)~=true then
                if _cache_set(input_cache,lookup,"action_two_hold",index,false)~=true then
                    mod._smart_melee_push_orphan_guard_next5=next5_orphan_lease(ws,now)
                end
                return false
            end
        end
        -- action_one_hold=false is committed together with guard+press by
        -- Core; only the historical fixture path needs a separate cleanup.
        if result==nil and lookup.action_one_hold then
            _cache_set(input_cache,lookup,'action_one_hold',index,false)
        end
        mod._smart_melee_guard_pulse={at=now,epoch=mod._intent_epoch or 0}
        mod._smart_melee_push_next_t = now + CFG.SMART_MELEE_SOLVER_PUSH_REARM
        _mark_injection("smart-melee-push")
        return true
    end


end
