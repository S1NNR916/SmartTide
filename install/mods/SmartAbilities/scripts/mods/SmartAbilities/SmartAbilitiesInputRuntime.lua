-- NEXT26: final native admission, input commit and post-commit observation.
-- Extracted without changing the NEXT25 body: LuaJIT/Lua 5.1 allow at most
-- 60 upvalues per closure. This module has no hook, clock or input owner.
local M = {}
function M.bind(d)
    local bridge_observe146=d.bridge_observe146
    local effect73_open=d.effect73_open
    local grenade_cancel25=d.grenade_cancel25
    local h=d.h
    local Input144=d.Input144
    local finish=d.finish
    local P=d.P
    local native_now_next21=d.native_now_next21
    local bridge_emit146=d.bridge_emit146
    local native_admission24=d.native_admission24
    local ext=d.ext
    local comp=d.comp
    local native_component_field=d.native_component_field
    local finite=d.finite
    local call=d.call
    local capture_native24=d.capture_native24
    local mod=d.mod
    local ability_reach143=d.ability_reach143
    local bump=d.bump
    local ability_61=d.ability_61
    local option=d.option
    local claw_trace=d.claw_trace
    return function(tx,out,s,ctx,ws,cache,lookup,index,now,attack,block,a,input_phase25,grenade_phase25,own,next_name,bridge_detail24)
        -- This is the observation frame. Do not defer these timestamps to
        -- finish() where a later cancel/recovery would misdate the evidence.
        bridge_observe146(tx,now)
        -- Open the evidence window as soon as the native action is seen;
        -- a quick projectile hit may precede transaction finalization.
        effect73_open(tx,now)
        if mod.smart_api and mod.smart_api:reload_protection19(ctx.unit,cache,lookup,index) then
            -- The initial policy snapshot is not commit authority. Native
            -- receipts already observed above remain separate from this veto.
            if tx._sa_input_issued~=true and not tx.equip_requested then
                finish(tx,{why="reload-protected19",restore=false,completed=false},now)
            elseif out.completed==true then
                finish(tx,out,now) -- observed native completion, no cache write
            end
            return false
        end
        if out.done then
            local cancelled25=grenade_cancel25(tx,out,s,ctx,ws,cache,lookup,index,now,attack,block)
            if cancelled25~=nil then return cancelled25 end
            local released={}
            for key,value in pairs(out.inputs or {}) do
                if value==false and h.cache_get(cache,lookup,key,index)~=true then released[key]=false end
            end
            Input144.commit(released,cache,lookup,index,h.cache_get,h.cache_set)
            finish(tx, out, now); return false
        end
        -- HOTFIX144: first stage the complete native input pulse. Never send
        -- G equip if its required next LMB/RMB cannot be represented in the
        -- same fixed-frame schema; never strand one half of a multi-key pulse.
        local staged={}
        for key,value in pairs(out.inputs or {}) do
            local real_held = (key == "action_one_hold" and attack)
                or (key == "action_two_hold" and block)
            local real_edge = (key == "action_one_pressed" or key == "action_two_pressed")
                and h.cache_get(cache,lookup,key,index)==true
            local preserve = (value==false and real_held) or
                (value==true and real_edge)
            if not preserve then staged[key]=value end
        end
        -- Geometry and policy can take time while the native handler changes.
        -- Only a fresh positive native result at this commit may issue F/G or
        -- the verified pocketable wield. Advisory parallel compatibility is
        -- not permission to turn UNKNOWN into an accepted activation.
        local activation24=P.activation_input24(tx.def,a)
        -- The resolved descriptor is a new table on each sample. Compare its
        -- stable native identity, and reject any unmatched dynamic equip edge.
        if tx.def.dynamic_slot and (staged.combat_ability_pressed==true or staged.grenade_ability_pressed==true) then
            if not activation24 or activation24~=tx.native_input_key24
                or staged[activation24]~=true
                or (staged.combat_ability_pressed==true and staged.grenade_ability_pressed==true) then
                finish(tx,{why="dynamic-slot-commit-mismatch33",restore=false,completed=false},now)
                return false
            end
        end
        local commit_fixed24=native_now_next21()
        local committed_pool, committed_charges, committed_resource
        if activation24 and staged[activation24]==true then
            if tx.def.throwable and bridge_detail24 then bridge_emit146("G_REQUESTED",tx,now) end
            if bridge_detail24 then bridge_emit146("INPUT_REQUESTED",tx,now) end
            local ae46=ext(ctx.unit,"ability_system")
            local we12=ext(ctx.unit,"weapon_system")
            -- Do not retroactively apply initiation affinity to an already
            -- admitted native item or stance successor/return.
            if tx._sa_input_issued~=true and not tx.manual_wielded then
                local allowed12,why12=false,"native-slot-plan-unverified12"
                if tx._slot_affinity12 then
                    allowed12,why12=mod._sa_automation_slot12(ctx,tx.id,tx.def.slot,ae46,we12,ws,tx._slot_affinity12)
                end
                if not allowed12 then
                    tx._sa_admission24="DENIED";tx._sa_admission_reason24=why12
                    if bridge_detail24 then bridge_emit146("INPUT_REJECTED",tx,now) end
                    -- This is a request rejected before emission, never a
                    -- Penance baseline, actual native attempt or success.
                    finish(tx,{why=why12,restore=false,completed=false},now)
                    return false
                end
            end
            local admitted24,why24=native_admission24(ctx,tx.def,a,ae46,we12,commit_fixed24)
            if admitted24==true then
                local slot48=tx.def.slot
                local id48=call(ae46,"equipped_ability_name",slot48)
                local pool48=call(ae46,"get_target_ability_resource_pool",slot48)
                if id48~=tx.id or type(pool48)~="string" or not a or a.pool~=pool48 then
                    admitted24=false;why24="native-ability-context-changed48"
                elseif slot48~="pocketable_ability" and call(ae46,"can_use_ability",slot48)~=true then
                    admitted24=false;why24="native-ability-not-ready48"
                else
                    committed_pool=pool48
                    committed_charges=call(ae46,"remaining_ability_charges",pool48)
                    committed_resource=call(ae46,"remaining_ability_resource",pool48)
                    local uses_charges=call(ae46,"uses_ability_charges",slot48)
                    local needs_charge=uses_charges==true and (tx.def.throwable or tx.def.kind=='item_assail'
                        or finite(a.max_charges) and a.max_charges>0)
                    if tx.def.dynamic_slot and (pool48~="combat_ability" or pool48~=tx.pool or uses_charges~=false
                        or not finite(committed_resource) or committed_resource<0 or a.active~=false
                        or call(ae46,"ability_enabled",slot48)~=true
                        or (call(ae46,"is_ability_active","combat_ability")~=false
                            and not mod._sa_holy_concurrent52(ae46,tx.id,slot48))
                        or call(ae46,"is_ability_active",slot48)~=false) then
                        admitted24=false;why24="dynamic-resource-context-changed33"
                    elseif tx.def.kind=="dauntless_prayer" and
                        call(ext(ctx.unit,"buff_system"),"has_buff_using_buff_template","dauntless_prayer")~=false then
                        admitted24=false;why24="native-prayer-active-or-unknown33"
                    elseif slot48~="pocketable_ability" and type(uses_charges)~="boolean" then
                        admitted24=false;why24="native-resource-kind-unknown31"
                    elseif uses_charges==false and slot48~="pocketable_ability" then
                        local cost=call(ae46,"get_ability_resource_cost_per_use",slot48)
                        local free=call(ext(ctx.unit,"buff_system"),"has_keyword","free_ability_use")
                        -- consume_ability_usage_cost uses the slot cost accessor
                        -- then consumes from the resolved pool with ignore_stat_buffs=true.
                        -- has_enough_ability_resource applies a different set of pool
                        -- modifiers, so it is not the equivalent usage-cost predicate.
                        if free~=true and (not finite(cost) or cost<0 or not finite(committed_resource)
                            or committed_resource<cost) then
                            admitted24=false;why24="native-resource-affordability31"
                        end
                    elseif needs_charge and (not finite(committed_charges) or committed_charges<1) then
                        admitted24=false;why24="native-charge-readback46"
                    end
                end
            end
            tx._sa_admission24=admitted24==true and "ACCEPTED" or admitted24==false and "DENIED" or "UNKNOWN"
            tx._sa_admission_reason24=why24
            if admitted24~=true then
                if bridge_detail24 then bridge_emit146("INPUT_REJECTED",tx,now) end
                finish(tx,{why="native-commit-not-admitted24",restore=false},now)
                return false
            end
        end
        -- NEXT25: equipping G and issuing its weapon input are separate
        -- admissions. Recheck the exact native aim/release at the last write,
        -- after geometry, rather than relying on an earlier positive result.
        local grenade_input25,grenade_raw25,grenade_release25
        if grenade_phase25=="wield" then
            local overhand25=tx.throw_mode=="overhand"
            grenade_raw25=overhand25 and "action_one_pressed" or "action_two_hold"
            if staged[grenade_raw25]==true then
                grenade_input25=overhand25 and "aim_hold" or "short_hand_aim_hold"
            end
        elseif grenade_phase25=="aim" then
            local overhand25=tx.throw_mode=="overhand"
            grenade_raw25=overhand25 and "action_one_hold" or "action_one_pressed"
            if (overhand25 and staged[grenade_raw25]==false)
                or (not overhand25 and staged[grenade_raw25]==true) then
                grenade_input25=overhand25 and "aim_released" or "short_hand_throw"
                grenade_release25=true
            end
        end
        if grenade_input25 then
            local component25=comp(ctx.unit,"weapon_action")
            local current_template25=native_component_field(component25,"template_name")
            local weapon25=ext(ctx.unit,"weapon_system")
            local ae25=ext(ctx.unit,"ability_system")
            local expected_slot25="slot_"..tx.def.slot
            local inventory25=comp(ctx.unit,"inventory")
            local exact=native_component_field(component25,"slot_name")==expected_slot25
                and native_component_field(inventory25,"wielded_slot")==expected_slot25
                and call(ae25,"equipped_ability_name",tx.def.slot)==tx.id
                and call(ae25,"get_target_ability_resource_pool",tx.def.slot)==tx.pool
                and type(tx.pool)=="string" and (not tx.native_slot24 or tx.native_slot24==expected_slot25)
            if grenade_release25 then
                local aim=tx._sa_grenade_aim18
                exact=exact and aim~=nil and aim.aim_context~=nil and aim.component==component25
                    and weapon25 and weapon25._action_handler==aim.handler
                    and native_component_field(component25,"action_context_id")==aim.aim_context
                    and native_component_field(component25,"start_t")==aim.aim_start
            end
            if tx.def.dynamic_slot then
                local ae=ext(ctx.unit,"ability_system")
                local pool=call(ae,"get_target_ability_resource_pool",tx.def.slot)
                local cost=call(ae,"get_ability_resource_cost_per_use",tx.def.slot)
                local balance=pool=="combat_ability" and call(ae,"remaining_ability_resource",pool) or nil
                local free=call(ext(ctx.unit,"buff_system"),"has_keyword","free_ability_use")
                exact=exact and native_component_field(component25,"slot_name")=="slot_"..tx.def.slot
                    and call(ae,"equipped_ability_name",tx.def.slot)==tx.id
                    and pool==tx.pool and pool=="combat_ability" and call(ae,"uses_ability_charges",tx.def.slot)==false
                    and call(ae,"ability_enabled",tx.def.slot)==true
                    and (call(ae,"is_ability_active","combat_ability")==false
                        or mod._sa_holy_concurrent52(ae,tx.id,tx.def.slot))
                    and call(ae,"is_ability_active",tx.def.slot)==false
                    and finite(balance) and balance>=0 and (free==true or finite(cost) and cost>=0 and balance>=cost)
            end
            local admitted25=exact and finite(commit_fixed24) and current_template25==tx.def.weapon
                and call(weapon25,"action_input_is_currently_valid","weapon_action",
                    grenade_input25,grenade_raw25,commit_fixed24)
            if admitted25~=true then
                tx._sa_admission24=admitted25==false and "DENIED" or "UNKNOWN"
                tx._sa_admission_reason24="native-grenade-stage-not-admitted25"
                if bridge_detail24 then bridge_emit146("INPUT_REJECTED",tx,now) end
                local rejected25={why="native-grenade-stage-not-admitted25",restore=own,completed=false}
                local cancelled25=grenade_cancel25(tx,rejected25,s,ctx,ws,cache,lookup,index,now,attack,block)
                if cancelled25~=nil then return cancelled25 end
                finish(tx,rejected25,now)
                return false
            end
        end
        -- Item G starts/releases are weapon actions, not another G equip.
        -- The early observation may have become stale during geometry. Check
        -- only a new native edge here; an ongoing channel HOLD is not a new
        -- root action and must retain its existing continuation contract.
        local item_input25,item_raw25
        local shield_release18=input_phase25=="item-wield" and tx.def.kind=="item_shield"
            and staged.combat_ability_hold==false
        if input_phase25=="item-wield" then
            if tx.def.kind=="dauntless_syringe" and staged.action_one_pressed==true then
                item_input25,item_raw25="select_lunge_or_use","action_one_pressed"
            elseif shield_release18 then
                item_input25,item_raw25="place_force_field","combat_ability_hold"
            elseif tx.def.kind=="item_missile" and staged.action_one_pressed==true then
                item_input25,item_raw25="shoot_charge","action_one_pressed"
            elseif tx.def.kind=="item_brain" and staged.action_one_hold==true then
                item_input25,item_raw25=next_name,"action_one_hold"
            elseif tx.def.kind=="item_chain" then
                if tx.strategy=="smite_light" and staged.action_one_pressed==true then
                    item_input25,item_raw25="shoot_light_pressed","action_one_pressed"
                elseif tx.strategy~="smite_light" and staged.action_two_hold==true then
                    item_input25,item_raw25="charge_heavy","action_two_hold"
                end
            end
        elseif input_phase25=="item-charge" then
            if tx.def.kind=="item_missile" and staged.action_one_hold==false then
                item_input25,item_raw25="shoot_charge_released","action_one_hold"
            elseif tx.def.kind=="item_chain" and staged.action_one_pressed==true then
                item_input25,item_raw25="shoot_heavy_hold","action_one_pressed"
            end
        end
        if item_input25 then
            local component25=comp(ctx.unit,"weapon_action")
            local current_template25=native_component_field(component25,"template_name")
            local weapon25=ext(ctx.unit,"weapon_system")
            local exact=true
            if tx.def.kind=="dauntless_syringe" then
                local r=mod._sa_settlement19.read(tx)
                local ae=ext(ctx.unit,"ability_system")
                local pool=call(ae,"get_target_ability_resource_pool",tx.def.slot)
                local cost=call(ae,"get_ability_resource_cost_per_use",tx.def.slot)
                local balance=pool=="combat_ability" and call(ae,"remaining_ability_resource",pool)
                local free=call(ext(ctx.unit,"buff_system"),"has_keyword","free_ability_use")
                local hp=call(ext(tx.target,"health_system"),"current_health_percent")
                local down=native_component_field(comp(tx.target,"character_state"),"state_name")=="knocked_down"
                exact=own and not attack and not block and tx.target and tx.target~=ctx.unit
                    and HEALTH_ALIVE and HEALTH_ALIVE[tx.target] and (down or finite(hp) and hp<.65)
                    and r and r.native_running and not r.syringe_press143
                    and (r.last_name=="action_aim_close" or r.last_name=="action_aim_lunge")
                    and native_component_field(component25,"current_action_name")==r.last_name
                    and native_component_field(component25,"action_context_id")==r.last_context
                    and native_component_field(component25,"slot_name")=="slot_"..tx.def.slot
                    and native_component_field(comp(ctx.unit,"action_module_target_finder"),"target_unit_1")==tx.target
                    and call(ae,"equipped_ability_name",tx.def.slot)==tx.id
                    and call(ae,"can_use_ability",tx.def.slot)==true and pool==tx.pool
                    and finite(balance) and balance>=0 and (free==true or finite(cost) and cost>=0 and balance>=cost)
            elseif shield_release18 then
                local aim=tx._sa_shield_aim18
                local placement=comp(ctx.unit,"action_place")
                exact=aim~=nil and weapon25 and weapon25._action_handler==aim.handler
                    and component25==aim.component and ws.template==aim.template and not s.physical_f25
                    and native_component_field(component25,"slot_name")=="slot_combat_ability"
                    and native_component_field(component25,"current_action_name")=="action_aim_force_field"
                    and native_component_field(component25,"start_t")==aim.start
                    and native_component_field(component25,"action_context_id")==aim.context
                    and native_component_field(placement,"aiming_place")==true
                    and native_component_field(placement,"can_place")==true
            elseif tx.def.kind=="item_missile" and item_input25=="shoot_charge_released" then
                local charge=tx._sa_missile_charge18
                exact=charge~=nil and charge.blast_context~=nil and charge.blast_start~=nil
                    and native_component_field(component25,"current_action_name")=="action_shoot_hip_blast"
                    and native_component_field(component25,"start_t")==charge.blast_start
                    and native_component_field(component25,"action_context_id")==charge.blast_context
            end
            -- The backblast schedules its own successor. This edge only drops
            -- the automation's hold. The native handler validates the shot.
            local missile_release25=tx.def.kind=="item_missile" and item_input25=="shoot_charge_released"
            local admitted25=exact and finite(commit_fixed24) and current_template25==tx.def.weapon
                and (missile_release25 or call(weapon25,"action_input_is_currently_valid","weapon_action",
                    item_input25,item_raw25,commit_fixed24))
            if admitted25~=true then
                tx._sa_admission24=admitted25==false and "DENIED" or "UNKNOWN"
                tx._sa_admission_reason24="native-item-stage-not-admitted25"
                if bridge_detail24 then bridge_emit146("INPUT_REJECTED",tx,now) end
                local rejected={why="native-item-stage-not-admitted25",restore=own and tx.def.kind=="dauntless_syringe",completed=false}
                if shield_release18 then
                    local cancelled=grenade_cancel25(tx,rejected,s,ctx,ws,cache,lookup,index,now,attack,block)
                    if cancelled~=nil then return cancelled end
                end
                finish(tx,rejected,now)
                return false
            end
        end
        local native_stamp24
        if not tx._sa_native_stamp24 then
            for key,value in pairs(staged) do
                if value==true and (key==activation24 or key=="action_one_pressed" or key=="action_two_pressed") then
                    native_stamp24=capture_native24(tx,ctx,a,ws,commit_fixed24,s)
                    break
                end
            end
        end
        local commit_clock24=mod.smart_time
        if (tx.input_epoch24~=nil and tx.input_epoch24~=(mod._intent_epoch or 0))
            or (tx.clock_generation24~=nil and commit_clock24
                and tx.clock_generation24~=commit_clock24:generation())
            or (tx.simulation_generation24~=nil and commit_clock24
                and tx.simulation_generation24~=commit_clock24:simulation_generation()) then
            local changed={why="commit-context-changed24",restore=false,completed=false}
            local retained=grenade_cancel25(tx,changed,s,ctx,ws,cache,lookup,index,now,attack,block)
            if retained~=nil then return retained end
            finish(tx,changed,now)
            return false
        end
        -- Read the objective at the actual admitted edge, not at plan creation.
        -- No baseline from a rejected input or unrelated owner is retained.
        local penance_before19,charge_baselines19
        if native_stamp24 and not tx._sa_penance_admitted_at19 then
            local objective=tx.penance_progress_id or tx.penance_id
            local advisor=(objective or tx.def.class=="cryptic" and tx.def.slot=="combat_ability")
                and get_mod("PenanceAdvisor")
            local api=advisor and advisor.smart_auto_penance
            if objective and api and type(api.capture_attempt)=="function" then
                local ok,before=pcall(api.capture_attempt,objective,tx.unit,tx.def.slot,tx.id,tx._sa144_txid)
                if ok then penance_before19=before end
            end
            if api and type(api.capture_charge_attempts19)=="function" and tx.def.class=="cryptic" then
                local ok,before=pcall(api.capture_charge_attempts19,tx.unit,tx.def.slot,tx.id,tx._sa144_txid)
                if ok then charge_baselines19=before end
            end
        end
        if mod.smart_api and mod.smart_api:reload_protection19(ctx.unit,cache,lookup,index) then
            if tx._sa_input_issued~=true and not tx.equip_requested then
                finish(tx,{why="reload-protected19",restore=false,completed=false},now)
            elseif out.completed==true then
                finish(tx,out,now) -- observed native completion, no cache write
            end
            return false
        end
        local committed,commit_reason=Input144.commit(staged,cache,lookup,index,
            h.cache_get,h.cache_set)
        if not committed then
            tx._sa_admission24="DENIED";tx._sa_admission_reason24=commit_reason
            if bridge_detail24 then bridge_emit146("INPUT_REJECTED",tx,now) end
            local refused25={why="input-transaction-"..tostring(commit_reason),
                restore=false,completed=false}
            local cancelled25=grenade_cancel25(tx,refused25,s,ctx,ws,cache,lookup,index,now,attack,block)
            if cancelled25~=nil then return cancelled25 end
            finish(tx,refused25,now)
            return false
        end
        -- Passive receipt request is stamped only on the already admitted edge.
        -- No new input writer or synthetic resource consumption.
        if item_input25=="select_lunge_or_use" then
            tx._sa_settlement19.syringe_press143=tx.target
        elseif mod._sa_settlement19 and (item_input25 or grenade_release25) then
            local input19,raw19=item_input25,item_raw25
            if grenade_release25 then input19,raw19=grenade_input25,grenade_raw25 end
            mod._sa_settlement19.capture(tx,input19,raw19,commit_fixed24)
        end
        if native_stamp24 then
            tx._sa_native_stamp24=native_stamp24
            tx._sa_penance_admitted_at19=now
            tx.penance_progress_before=penance_before19
            tx.charge_baselines19=charge_baselines19
        end
        if committed_pool then
            -- The plan may wait for camera alignment while native resources
            -- change. Compare against the pool read at the committed edge.
            tx.pool=committed_pool
            tx.charges_before=committed_charges
            tx.resource_before=committed_resource
        end
        if shield_release18 then
            local aim=tx._sa_shield_aim18
            tx._sa_shield_release18={fixed=commit_fixed24,context=aim.context,
                handler=aim.handler,component=aim.component,template=aim.template}
        end
        if tx.def.kind=="item_missile" then
            if item_input25=="shoot_charge" then
                local weapon=ext(ctx.unit,'weapon_system')
                tx._sa_missile_charge18={fixed=commit_fixed24,context=ws.action_context_id146,
                    handler=weapon and weapon._action_handler,component=comp(ctx.unit,'weapon_action'),
                    template=ws.template}
            elseif item_input25=="shoot_charge_released" then
                local request=tx._sa_missile_charge18
                request.release_fixed=commit_fixed24
                request.release_pool=a and a.pool
                request.release_charges=a and a.charges
            end
        end
        if tx.def.throwable then
            if staged[activation24]==true and bridge_detail24 then
                bridge_emit146("G_EQUIP_ACCEPTED",tx,now)
            end
            if grenade_phase25=="wield" and grenade_input25 and finite(ws.action_context_id146) then
                local weapon=ext(ctx.unit,'weapon_system')
                tx._sa_grenade_aim18={fixed=commit_fixed24,context=ws.action_context_id146,raw=grenade_raw25,
                    component=comp(ctx.unit,'weapon_action'),handler=weapon and weapon._action_handler}
            end
            if grenade_release25 then
                tx.throw_release_fixed25=commit_fixed24
                if bridge_detail24 then bridge_emit146("G_THROW_INPUT_ACCEPTED",tx,now) end
            end
        end
        for key, value in pairs(out.inputs or {}) do
            local preserve_physical = staged[key]==nil
            if not preserve_physical and
                (key=="action_one_pressed" or key=="action_two_pressed"
                or key=="action_one_hold" or key=="action_two_hold"
                or key=="combat_ability_pressed" or key=="combat_ability_hold"
                or key=="grenade_ability_pressed" or key=="grenade_ability_hold") then
                -- Key/value changes are logged once per native transaction,
                -- not on every hold frame. Distinguishes equip-only G from
                -- the required follow-up LMB/PPM/hold/release sequence.
                tx._sa144_logged_keys=tx._sa144_logged_keys or {}
                tx._sa144_logged_count=tx._sa144_logged_count or 0
                local label=key..":"..tostring(value)
                if not tx._sa144_logged_keys[label] and tx._sa144_logged_count<16 then
                    tx._sa144_logged_keys[label]=true
                    tx._sa144_logged_count=tx._sa144_logged_count+1
                    if tx._sa144_txid then
                        mod:info("SMARTTX144 tx=%d event=key id=%s key=%s value=%s phase=%s t=%.3f",
                            tx._sa144_txid,tostring(tx.id),key,tostring(value),
                            tostring(tx.phase),now)
                    end
                end
            end
            if not preserve_physical and value == true
                and (key == "combat_ability_pressed" or key == "grenade_ability_pressed"
                    or key == "action_one_pressed" or key == "action_two_pressed" or key == activation24) then
                tx._sa_input_issued = true
                if not tx._sa143_input_recorded then
                    bridge_emit146('NATIVE_INPUT_COMMITTED',tx,now)
                    tx._sa143_input_recorded=true
                    local r=ability_reach143(tx.id)
                    if r then r.input_committed=r.input_committed+1 end
                    if tx._sa144_txid then
                        mod:info("SMARTTX144 tx=%d event=input id=%s key=%s t=%.3f",
                            tx._sa144_txid,tostring(tx.id),tostring(key),now)
                    end
                end
            end
            if key == "action_one_pressed" then bump("throw_edges") end
            if key == "grenade_ability_pressed" and tx.def.slot == "grenade_ability"
                and tx.def.class == "psyker" and tx.manual_wielded ~= true then
                tx.equip_requested = true
                bump("psyker_auto_g_equip25")
            end
            if key == "combat_ability_pressed" or key == "grenade_ability_pressed" then
                bump("ability_edges")
                if value == true then
                    ability_61(tx.id, key == "combat_ability_pressed" and "f_input_edge" or "g_input_edge")
                end
            end
            if key=="combat_ability_pressed" and tx.id=="cryptic_chordclaw" then
                tx._claw_edge_issued=true
                mod._sa_claw_auto_issued_t=now
                if mod._sa_claw_focus and mod._sa_claw_focus.tx==tx then
                    local v=mod._sa_claw_focus
                    v.stage="strike"
                    v.issued_at=now
                    v.source="auto"
                    v.last_out_yaw,v.last_out_pitch=v.yaw,v.pitch
                    -- No timer-based success or lease completion: Claw142.observe
                    -- follows the real weapon action until native unwield/abort.
                end
                if option("smart_claw_telemetry",true) then
                    local rec=mod._threat_cache and mod._threat_cache[tx.target]
                    claw_trace:start(now,"auto",tx.target,
                        mod._sa_claw_focus and mod._sa_claw_focus.boss or false,
                        tx._claw_zone)
                    claw_trace:describe(rec and rec.name or "native-target-unconfirmed")
                end
            end
        end
        if mod._sa_settlement19 then
            if committed_pool and activation24 and staged[activation24]==true then
                mod._sa_settlement19.capture_activation(tx,activation24,commit_fixed24,staged[tx.def.slot.."_hold"])
            elseif staged[tx.def.slot.."_hold"]==false then
                mod._sa_settlement19.note_release(tx)
            end
        end
        -- ONE frame only: let the native Chordclaw F edge take priority over
        -- delegated SmartMelee LMB. Never release manual RMB, disable melee,
        -- or keep LMB suppressed throughout the heavy-attack animation.
        if tx.id == "cryptic_chordclaw" and s.smart_melee_lmb
            and out.inputs.combat_ability_pressed == true then
            local yielded = false
            for _, key in ipairs({ "action_one_pressed", "action_one_hold" }) do
                if lookup[key] then
                    yielded = h.cache_set(cache, lookup, key, index, false) or yielded
                end
            end
            if yielded then bump("claw_lmb_yield") end
        end
        return out.owns == true
    end
end
return M
