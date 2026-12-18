-- NEXT6 SmartMelee handshake. All native input writes remain in Core's existing
-- fixed-frame owner; this file installs data/contracts, NEVER a hook.
-- Atomicity scope: a SINGLE Lua input-cache frame, not ActionInputParser/server.
local M={}
local allowed={action_one_pressed=true,action_one_hold=true,action_one_release=true,
    action_one_released=true,action_two_hold=true,action_two_pressed=true,
    action_two_release=true,action_two_released=true,
    weapon_extra_pressed=true,weapon_extra_hold=true,weapon_extra_release=true,
    weapon_extra_released=true}
local primary143={action_one_pressed='lmb',action_one_hold='lmb_hold',
    action_one_release='lmb_release',action_one_released='lmb_release'}
local function finite(n)
    return type(n)=='number' and n==n and n~=math.huge and n~=-math.huge
end
local function input_owner(mod,now)
    if not finite(now) then return 'input-clock-unknown' end
    if mod._physical_rmb_held==true then return 'manual-rmb-owner' end
    local hold=finite(mod._block_hold_until) and now<mod._block_hold_until
    -- Reservations are advice until a live due veto or actual guard takes ownership.
    -- R11 3: an automatic dodge writes only dodge/move channels and native
    -- dodges during any weapon action (Dodge.check has no action gate except a
    -- sticky sweep), so it no longer cancels the owned attack/combo. A slide
    -- request still owns input: weapon input ends native sprint before the slide.
    if hold or mod._auto_block_required==true or mod._slide_request==true
        or mod._parry_request==true or mod._auto_push_request==true
        or mod._voltaic_request==true then return 'defense' end
    if (finite(mod._input_veto_until) and now<mod._input_veto_until)
        or (finite(mod._hard_override_until) and now<mod._hard_override_until) then
        return 'defense-or-manual-veto'
    end
    if mod._med_tx or mod._sa_tx or mod._sa_restore or mod._v44_tx or mod._shivs_tx then
        return 'other-input-owner'
    end
end
local function busy(mod,now)
    local trigger=mod._melee_trigger23
    if trigger and trigger.busy then return trigger:busy(now) end
    return input_owner(mod,now)
end
local function read_state(unit)
    if not unit or not ScriptUnit or type(ScriptUnit.has_extension)~='function' then
        return nil,'unit-data-unavailable'
    end
    local ok,ext=pcall(ScriptUnit.has_extension,unit,'unit_data_system')
    if not ok or not ext or type(ext.read_component)~='function' then
        return nil,'unit-data-unavailable'
    end
    local r,res=pcall(function()
        return type(ext.is_resimulating)=='function' and ext:is_resimulating()
            or ext.is_resimulating==true
    end)
    if not r or res then return nil,'resimulating-or-unknown' end
    local s,state=pcall(ext.read_component,ext,'character_state')
    if not s or not state then return nil,'character-state-unavailable' end
    return state.state_name
end
local function same_owner(mod,x,ws,unit,now)
    return x and ws and unit and x.unit==unit and x.weapon==ws.template
        and x.slot==ws.slot and x.epoch==(mod._intent_epoch or 0)
        and finite(x.at) and finite(now) and now>=x.at and now-x.at<=.42
end
function M.install(mod,clock)
    assert(type(mod)=='table' and type(clock)=='function','NEXT6 core contract dependencies')
    function mod._smartmelee_input_owner141(now)
        return input_owner(mod,now)
    end
    -- Only a live, already-authorized melee decision can ask Core to stop
    -- sprinting. No write to native locomotion or physical shift state.
    function mod.physical_sprint17(unit,now)
        return unit~=nil and mod._sprint_unit17==unit and finite(now) and finite(mod._sprint_t17)
            and now>=mod._sprint_t17 and now-mod._sprint_t17<=.18
    end
    function mod.smartmelee_request_sprint_exit_next6(ctx,ws,now,physical,target)
        -- R11 5: a held sprint key is the approach itself, not a veto. The
        -- caller (melee trigger sprint preflight) already verified a target
        -- inside the selected attack's native sweep reach.
        if mod._active~=true or not finite(now) or not ctx or not ctx.unit
            or not ws or not ws.melee or ws.slot~='slot_primary'
            or not ws.template or not target or not target.unit
            or type(physical)~='table' or physical.hard==true
            or physical.rmb or physical.rmb_pressed or physical.lmb
            or physical.lmb_hold or physical.special or physical.special_hold
            or mod._sg_ui_guard_active and mod._sg_ui_guard_active()
            or busy(mod,now) then return false,'owner-veto' end
        local state,why=read_state(ctx.unit)
        if state~='sprinting' then return false,why or 'not-native-sprinting' end
        if mod._sms_sprint_cooldown_next6 and now<mod._sms_sprint_cooldown_next6 then
            return false,'sprint-backoff'
        end
        local old=mod._sms_sprint_exit_next6
        if old and same_owner(mod,old,ws,ctx.unit,now)
            and old.target==target.unit and old.phase=='pending' then
            return true,'already-pending'
        end
        if old then mod._sms_sprint_exit_next6=nil end
        mod._sms_hold_to_sprint_next6=nil -- require current native control setting
        mod._sms_sprint_exit_next6={unit=ctx.unit,weapon=ws.template,
            slot=ws.slot,epoch=mod._intent_epoch or 0,target=target.unit,
            at=now,deadline=now+.36,phase='pending',writes=0}
        return true,'requested'
    end
    function mod.smartmelee_sprint_observe_next6(ctx,ws,now,state)
        local x=mod._sms_sprint_exit_next6
        if not x then return false,'no-request' end
        if not finite(now) or not same_owner(mod,x,ws,ctx and ctx.unit,now)
            or now>x.deadline or busy(mod,now) then
            mod._sms_sprint_exit_next6=nil
            mod._sms_sprint_cooldown_next6=finite(now) and now+.15 or nil
            return false,'stale-or-preempted'
        end
        if state=='walking' and x.writes>0 then
            mod._sms_sprint_exit_next6=nil
            return true,'native-walking-confirmed'
        end
        if state~='sprinting' then
            mod._sms_sprint_exit_next6=nil
            return false,'native-transition-without-owned-ack'
        end
        return false,'awaiting-native-walking'
    end
    -- Called ONLY by the EXISTING InputService._get hook. Sprint.sprint_input
    -- (Darktide 1.13.4) checks hold_to_sprint before sprinting/sprint.
    function mod.smartmelee_sprint_input_next6(action,raw,now)
        if action=='hold_to_sprint' then
            mod._sms_hold_to_sprint_next6=raw
            return nil
        end
        if action~='sprint' and action~='sprinting' then return nil end
        local ability=mod._sa_tx
        if ability and ability.def and ability.def.throwable==true then
            mod._sms_sprint_exit_next6=nil
            return nil -- keep raw input; no competing synthetic sprint edge
        end
        local x=mod._sms_sprint_exit_next6
        if not x or x.phase~='pending' or not finite(now)
            or now<x.at or now>x.deadline or x.epoch~=(mod._intent_epoch or 0)
            or mod._active~=true or busy(mod,now) then return nil end
        local ctx=mod._smart_melee_sprint_ctx_next6
        if not ctx or ctx.unit~=x.unit or ctx.template~=x.weapon
            or ctx.slot~=x.slot or ctx.epoch~=x.epoch
            or not finite(ctx.at) or now<ctx.at or now-ctx.at>.18 then
            return nil
        end
        local state=read_state(x.unit)
        if state~='sprinting' then return nil end
        -- A physically asserted key is a manual veto, except the held
        -- hold-to-sprint channel during this bounded, verified exit (R11 5):
        -- that hold is the approach. A toggle press stays a veto.
        local held_r11=raw==true and action=='sprinting' and mod._sms_hold_to_sprint_next6==true
        if raw==true and not held_r11 then
            mod._sms_sprint_exit_next6=nil
            mod._sms_sprint_cooldown_next6=now+.15
            return nil
        end
        if mod._sms_hold_to_sprint_next6==true and action=='sprinting' then
            x.writes=x.writes+1
            return false,'native-hold-release-request'
        end
        if mod._sms_hold_to_sprint_next6==false and action=='sprint' then
            -- A toggle is a one-shot press, not a held synthetic sprint key:
            -- repeated native queries must never flip it back on.
            if x.writes>0 then return nil end
            x.writes=x.writes+1
            return true,'native-toggle-off-request'
        end
        return nil
    end
    -- Preflight ALL channels, write them in one uninterrupted Lua call, then
    -- return a cache-only ACK. An ActionHandler START is observed elsewhere.
    function mod.smartmelee_input_batch_next6(cache,lookup,index,ws,ops,now,opts)
        opts=opts or {}
        local wait16=opts.offensive_wait16==true
        if mod._active~=true or not finite(now) or type(cache)~='table'
            or type(lookup)~='table' or index==nil or type(ops)~='table'
            or #ops<1 or #ops>6 or not ws or ws.melee~=true
            or ws.slot~='slot_primary' or not ws.template
            or (not wait16 and opts.native_admitted~=true) or busy(mod,now) then
            return false,'preflight-owner-or-native-veto'
        end
        if opts.epoch~=(mod._intent_epoch or 0)
            or opts.template~=ws.template or opts.slot~=ws.slot then
            return false,'weapon-or-epoch-changed'
        end
        local ctx=opts.ctx
        if ctx and ctx.unit then
            local state=read_state(ctx.unit)
            -- R11 3: native weapon actions also run while dodging, sliding,
            -- jumping and falling (no state gate in ActionHandler._validate_action).
            if state~='walking' and state~='dodging' and state~='sliding'
                and state~='jumping' and state~='falling' then return false,'not-native-walking' end
        elseif ws.action then
            return false,'local-native-state-unavailable'
        end
        if mod._physical_rmb_held==true then return false,'manual-rmb-owner' end
        local trigger=mod._melee_trigger23
        local a=trigger and (wait16 and trigger.offensive_scope16 or trigger.active)
        local scope=trigger and trigger.frame_scope140
        if wait16 then
            if not trigger or not a or a~=trigger.offensive_scope16 or not trigger:enabled() then
                return false,'offensive-wait-scope-unavailable16'
            end
            for _,op in ipairs(ops) do
                if not primary143[op.key] or op.value~=false then return false,'offensive-wait-not-neutral16' end
            end
        end
        if scope and scope.cache==cache and scope.index==index
            and scope.rollback_unconfirmed143==trigger.frame139 then
            return false,'rollback-unconfirmed'
        end
        local physical=a and a.primary143
        local competing=physical and physical.known137==true and ctx and ctx.unit==a.owner
            and scope and scope.cache==cache and scope.index==index
            and a.frame143==trigger.frame139 and (wait16 or a.commit_frame143==trigger.frame139)
            and a.at==now and a.template==ws.template and a.slot143==ws.slot
            and a.epoch143==(mod._intent_epoch or 0) and a.action143==ws.action_name
            and a.start143==ws.action_start_t and a.context143==ws.action_context_id146
            and a.clock143==ws.clock_generation and a.simulation143==ws.action_simulation_generation
            and (wait16 or trigger:permission(now,ctx.unit,a.status.unit))
        if wait16 and not competing then return false,'offensive-wait-scope-changed16' end
        if physical and not competing then return false,'unadmitted-primary143' end
        if mod._physical_lmb_held==true and opts.manual_lmb~=true and not competing then
            return false,'manual-lmb-owner'
        end
        local producer=opts.attack_request140
        if producer and (not mod._sms or not mod._sms.attack_request_scope139
            or not mod._sms.attack_request_scope139(ws,now,producer)) then
            return false,'attack-request-scope-mismatch'
        end
        local prior=mod._sms_input_claim_next6
        local frame139=mod._melee_trigger23 and mod._melee_trigger23.frame139
        local has_prior=prior and prior.frame139==frame139 and prior.cache==cache and prior.index==index
            and prior.template==ws.template and prior.slot==ws.slot
            and prior.epoch==(mod._intent_epoch or 0)
        local seen,prepared={},{}
        if competing then
            -- Commit ALL competing native primary channels as one cache batch.
            -- Do not normalize before native admission or lose the raw sample.
            local requested,expanded={},{}
            for i=1,#ops do
                local op=ops[i]
                if not op or requested[op.key]~=nil or type(op.value)~='boolean' then
                    return false,'invalid-primary-batch143'
                end
                requested[op.key]=op.value;expanded[#expanded+1]=op
            end
            for _,key in ipairs({'action_one_pressed','action_one_hold','action_one_release','action_one_released'}) do
                if not lookup[key] then
                    if key~='action_one_released' then return false,'missing-primary-channel143' end
                elseif requested[key]==nil then
                    expanded[#expanded+1]={key=key,value=key=='action_one_released'
                        and requested.action_one_release==true or false}
                end
            end
            ops=expanded
        end
        local primary_values=has_prior and prior.primary_admission143==a and prior.primary_values143 or nil
        local slots={}
        for i=1,#ops do
            local item=ops[i]
            local key=item and item.key
            local v=item and item.value
            if not allowed[key] or type(v)~='boolean' or seen[key] then
                return false,'invalid-or-duplicate-key'
            end
            seen[key]=true
            local idx=lookup[key]
            local slot=idx and cache[idx]
            if type(slot)~='table' then return false,'missing-channel-'..key end
            local ok,old=pcall(function()return slot[index]end)
            if not ok then return false,'channel-read-failed' end
            if competing then
                if slots[slot] or getmetatable(slot) or type(old)~='boolean' then
                    return false,'unknown-or-aliased-primary-cache143'
                end
                slots[slot]=true
            end
            local own=has_prior and prior.owned[key]==true
            -- A native route that already owned BOTH held parser inputs may
            -- release them together; no arbitrary client may assert this token.
            local route=opts.release_route
            local route_owned=route and route==mod._smart_melee_chain_tx146
                and route.epoch==(mod._intent_epoch or 0)
                and route.template_ref==ws.template and route.slot==ws.slot
                and v==false and (route.held_raw==key or route.held_guard_raw==key)
            if route_owned and mod._physical_lmb_held==true and not competing then route_owned=false end
            if route_owned and mod._physical_rmb_held==true then route_owned=false end
            if route_owned then own=true end
            local manual_same=not competing and opts.manual_lmb==true and mod._smart_melee_rmb_mode==true
                and (key=='action_one_hold' or key=='action_one_pressed') and v==true
            -- Existing TRUE without this transaction's lease is physical or
            -- other-owner input. Never turn it off, nor call it our own hold.
            local raw_primary=competing and primary143[key]
            local same_primary=false
            if raw_primary then
                local expected=physical[raw_primary]
                if key=='action_one_release' then expected=physical.primary_release143
                elseif key=='action_one_released' then expected=physical.primary_alias143 end
                if primary_values and primary_values[key]~=nil then expected=primary_values[key] end
                same_primary=type(expected)=='boolean' and old==expected
                if not same_primary then return false,'primary-cache-changed143' end
            end
            if old==true and not own and not manual_same and not same_primary then
                return false,'foreign-input-'..key
            end
            prepared[i]={slot=slot,key=key,value=v,old=old}
        end
        local clock=mod.smart_time
        local clock_generation=clock and clock:generation()
        local simulation_generation=clock and clock:simulation_generation()
        local native=ws.action
        local native_context=native and native.action_context_id
        local native_start=native and native.start_t
        local native_slot=ws.slot
        local native_template=ws.template
        local function same_scope()
            return opts.epoch==(mod._intent_epoch or 0) and ws.action==native
                and ws.slot==native_slot and ws.template==native_template
                and (not trigger or (trigger.frame_scope140==scope and trigger.frame139==frame139))
                and (not clock or (clock:generation()==clock_generation
                    and clock:simulation_generation()==simulation_generation))
                and (not native or (native.action_context_id==native_context and native.start_t==native_start))
        end
        local function invalidate_scope()
            if mod._sms_input_claim_next6==prior then mod._sms_input_claim_next6=nil end
            if scope and scope.cache==cache and scope.index==index then
                scope.rollback_unconfirmed143=frame139
            end
        end
        for i=1,#prepared do
            local p=prepared[i]
            if not same_scope() then
                invalidate_scope()
                return false,'rollback-scope-changed'
            end
            local ok=pcall(function()p.slot[index]=p.value end)
            if not ok then
                -- A failed assignment may have changed the failing channel
                -- before raising. Restore and verify every attempted slot,
                -- not only assignments whose pcall returned successfully.
                local all_restored=true
                for j=i,1,-1 do
                    if not same_scope() then
                        invalidate_scope()
                        return false,'rollback-scope-changed'
                    end
                    local item=prepared[j]
                    local readable,value=pcall(function()return item.slot[index]end)
                    if not readable or value~=item.old then
                        if not same_scope() then
                            invalidate_scope()
                            return false,'rollback-scope-changed'
                        end
                        pcall(function()item.slot[index]=item.old end)
                    end
                    if not same_scope() then
                        invalidate_scope()
                        return false,'rollback-scope-changed'
                    end
                    local verified,restored=pcall(function()return item.slot[index]end)
                    if not verified or restored~=item.old then all_restored=false end
                end
                if not all_restored then
                    -- No partial batch can retain an earlier cache lease or
                    -- authorize a second offensive write on this fixed frame.
                    invalidate_scope()
                end
                if all_restored and scope and scope.cache==cache and scope.index==index then
                    scope.write_rolled_back16=frame139
                end
                return false,all_restored and 'write-rolled-back' or 'rollback-unconfirmed'
            end
        end
        if not same_scope() then
            invalidate_scope()
            return false,'rollback-scope-changed'
        end
        local claim=has_prior and prior.owned or {}
        local producers=has_prior and prior.producers140 or {}
        for i=1,#prepared do
            local p=prepared[i]
            if p.value then
                claim[p.key]=true;producers[p.key]=producer
            else
                claim[p.key]=nil;producers[p.key]=nil
            end
        end
        mod._sms_input_claim_next6={cache=cache,index=index,template=ws.template,
            slot=ws.slot,epoch=mod._intent_epoch or 0,owned=claim,producers140=producers,frame139=frame139}
        if competing then
            local receipt=mod._sms_input_claim_next6
            if wait16 then receipt.offensive_wait16=a
            else receipt.primary_admission143=a end
            receipt.primary_values143={}
            for i=1,#prepared do
                local p=prepared[i]
                if primary143[p.key] then receipt.primary_values143[p.key]=p.value end
            end
        end
        return true,'CACHE_FRAME_COMMITTED_NOT_ACTION_START'
    end
    function mod.smartmelee_cancel_contracts_next6()
        mod._sms_sprint_exit_next6=nil
        mod._smart_melee_sprint_ctx_next6=nil
        mod._sms_input_claim_next6=nil
        mod._sms_hold_to_sprint_next6=nil
    end
end
return M
