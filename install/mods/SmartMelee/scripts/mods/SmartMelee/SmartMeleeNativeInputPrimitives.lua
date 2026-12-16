-- Responsibility: Canonical attack/button input writes, native L/H attack and guard releases
-- Refactored from SmartMeleeInputAndAttackExecution_01.lua, source lines 5-65; load order preserved.
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    -- One API for Melee's cache pulses. The LIVE branch delegates all writes to
    -- Core; legacy offline fixtures (without ActionHandler) keep their replay.
    function _sms_batch_write_next6(cache,lookup,index,now,ws,ops,attack_request139)
        if attack_request139 and ws and ws.action and not mod._sms.attack_request_scope139(ws,now,attack_request139) then
            return false,'attack-request-scope-mismatch'
        end
        if type(mod.smartmelee_input_batch_next6)=='function' then
            local accepted,reason=mod.smartmelee_input_batch_next6(cache,lookup,index,ws,ops,now,{
                ctx=_local_player_ctx_raw(),epoch=mod._intent_epoch or 0,
                template=ws and ws.template,slot=ws and ws.slot,
                native_admitted=true,attack_request140=attack_request139,
                manual_lmb=mod._physical_lmb_held==true and mod._smart_melee_rmb_mode==true
                    and not (mod._melee_trigger23 and mod._melee_trigger23.active)})
            if attack_request139 and mod._sms.attack_input_result21 then
                mod._sms.attack_input_result21(ws,now,ops,accepted,reason,attack_request139)
            end
            return accepted==true,reason
        end
        if ws and ws.action then return false end -- no downgrade in game
        -- fixture compatibility only: the historical test suite predates Core.
        for i=1,#ops do
            if not lookup[ops[i].key] then return false end
        end
        for i=1,#ops do
            local op=ops[i]
            if _cache_set(cache,lookup,op.key,index,op.value)~=true then return false end
        end
        return true
    end

    function _smart_melee_release_block(input_cache, lookup, index, ws, now)
        -- Core calls this before offense and before processing queued defense.
        -- Cache entries are per frame. Only a previous SmartMelee guard pulse
        -- may request an explicit release, and manual/defense input wins.
        local token=mod._smart_melee_guard_pulse
        mod._smart_melee_guard_pulse=nil
        if not token or token.epoch~=(mod._intent_epoch or 0)
            or _now()<token.at or _now()-token.at>.25
            or mod._physical_rmb_held or mod._auto_block_required or mod._pending_block_unit
            or mod._dodge_request or mod._parry_request or mod._auto_push_request
            or mod._voltaic_request or mod._smart_melee_chain_tx146
            or _cache_get(input_cache,lookup,'action_two_hold',index)==true then return end
        local ops={}
        if lookup.action_two_hold then ops[#ops+1]={key='action_two_hold',value=false} end
        if lookup.action_two_pressed then ops[#ops+1]={key='action_two_pressed',value=false} end
        if lookup.action_two_release then ops[#ops+1]={key='action_two_release',value=true} end
        if lookup.action_two_released then ops[#ops+1]={key='action_two_released',value=true} end
        if #ops>0 then _sms_batch_write_next6(input_cache,lookup,index,now or _now(),ws,ops) end
    end

    -- Physical LMB requests a move; Core emits its complete native input sequence.
    -- Manual guard and other input owners remain outside this offensive lane.
    function _smart_melee_suppress_lmb(input_cache, lookup, index)
        local trigger=mod._melee_trigger23
        if trigger and trigger.active and trigger.active.primary143 then
            -- Competing physical values are settled only by the admitted batch,
            -- not by speculative planner normalization or a rejected route.
            return false
        end
        -- HOTFIX24: canonical offensive channel for physical LMB AND auto trigger.
        -- Never leave a raw release/hold to bypass the selected native chain gate.
        for _,key in ipairs({"action_one_pressed","action_one_hold","action_one_release","action_one_released"}) do
            if lookup[key] then _cache_set(input_cache,lookup,key,index,false) end
        end
    end

    function _smart_melee_press_attack(input_cache, lookup, index, now, heavy, ws, edge,attack_request139)
        -- Native `start_attack` requires action_one_hold. A pressed-only cache
        -- write MUST NOT count as an injected attack or arm a charge transaction.
        -- Write the required channel first, then the optional pressed edge.
        if not lookup.action_one_hold then return false end
        if type(mod.smartmelee_input_batch_next6)=='function' then
            local ops={{key='action_one_hold',value=true}}
            if lookup.action_one_pressed then
                ops[#ops+1]={key='action_one_pressed',value=true}
            end
            local admitted=_sms_batch_write_next6(input_cache,lookup,index,now,ws,ops,attack_request139)
            if admitted~=true then return false end
        else
            if ws.action then return false end -- legacy fixture only
            if _cache_set(input_cache,lookup,'action_one_hold',index,true)~=true then
                return false
            end
            if lookup.action_one_pressed then
                _cache_set(input_cache,lookup,'action_one_pressed',index,true)
            end
        end
        mod._smart_melee_attack_next_t = now + CFG.SMART_MELEE_RMB_ATTACK_REARM
        mod._smart_melee_attack_count = (tonumber(mod._smart_melee_attack_count) or 0) + 1
        mod._sms.note_normal_attack_injected(ws, edge, now)
        _mark_injection(heavy and "smart-melee-heavy-start" or "smart-melee-light-start")
        return true
    end

    function _smart_melee_press_special_attack(input_cache, lookup, index, now, heavy, ws, edge,attack_request139)
        if now < (mod._smart_melee_attack_next_t or 0) then return false end
        local held = lookup.weapon_extra_hold and _sms_batch_write_next6(
            input_cache,lookup,index,now,ws,{{key='weapon_extra_hold',value=true}},attack_request139)
        if held then
            mod._smart_melee_attack_next_t = now + CFG.SMART_MELEE_RMB_ATTACK_REARM
            mod._smart_melee_attack_count = (tonumber(mod._smart_melee_attack_count) or 0) + 1
            mod._sms.note_normal_attack_injected(ws, edge, now)
            _mark_injection(heavy and "smart-melee-special-heavy-start" or "smart-melee-special-light-start")
            if mod._sms.power_charge26 then mod._sms.power_charge26.prime(ws,now) end
        end
        return held == true
    end

    function _smart_melee_release_special_attack(input_cache, lookup, index, heavy, ws, edge, now,plan,attack_request139)
        local raw=mod._sms.action_timing.parser_raw(ws.template,edge.chain_key or
            (heavy and 'heavy_attack_special' or 'light_attack_special'))
        if raw~='weapon_extra_hold' and raw~='weapon_extra_release' then return false end
        if not lookup[raw] then return false end
        local ops={{key=raw,value=(raw=='weapon_extra_release')}}
        if raw~='weapon_extra_hold' and lookup.weapon_extra_hold then
            ops[#ops+1]={key='weapon_extra_hold',value=false}
        end
        if raw~='weapon_extra_release' and lookup.weapon_extra_release then
            ops[#ops+1]={key='weapon_extra_release',value=true}
        end
        if lookup.weapon_extra_released then
            ops[#ops+1]={key='weapon_extra_released',value=true}
        end
        if not _sms_batch_write_next6(input_cache,lookup,index,now,ws,ops,attack_request139) then return false end
        if plan then mod._sms.note_attack_intent(ws,edge,now,plan,attack_request139) end
        mod._sms.swing_input_written146(ws,edge,now,raw)
        mod._sms.note_normal_attack_injected(ws, edge, now)
        _mark_injection(heavy and "smart-melee-special-heavy-release" or "smart-melee-special-light-release")
        return true
    end

    -- A hold is owned by one weapon template and inventory slot, not just
    -- by an action name (different native weapons can reuse that name).
    -- Cancellation does not issue synthetic input after a manual takeover.

end
