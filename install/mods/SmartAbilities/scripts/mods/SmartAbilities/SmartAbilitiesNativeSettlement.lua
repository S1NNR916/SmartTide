-- B18 DEV_19: exact local item-action receipts. No input, camera or resource writer.
-- Native ActionHandler writes the lane/context before start and calls finish
-- before retiring it. Concrete classes carry copied inherited methods.
local M={}
local unpack6=unpack or table.unpack
local function pack6(...) return {n=select("#",...),...} end
local function finite(v) return type(v)=="number" and v==v and math.abs(v)<math.huge end
local function next_context(v)
    local core=get_mod("SmartCombatCore")
    local maximum=core and core._native_action_context_max39 and core._native_action_context_max39()
    return finite(v) and maximum and v%1==0 and v>=0 and v<=maximum
        and type(math.index_wrapper)=="function" and math.index_wrapper(v+1,maximum) or nil
end
local function extension(unit,id)
    return unit and ScriptUnit.has_extension(unit,id)
end
local function generations(mod,tx)
    local clock=mod.smart_time
    return (mod._sa_tx==tx or mod._sa_passive_settlement19==tx) and tx._sa_input_issued==true and clock
        and tx.input_epoch24==(mod._intent_epoch or 0)
        and tx.clock_generation24==clock:generation()
        and tx.simulation_generation24==clock:simulation_generation()
end
local function receipt_tx(mod, action_or_handler)
    local tx=mod._sa_tx
    local passive=mod._sa_passive_settlement19
    if passive and passive._sa_settlement19 and generations(mod,passive) then
        local refs=passive._sa_settlement19.refs
        if action_or_handler==refs.handler or (refs.lane and action_or_handler==refs.lane.running_action)
            or action_or_handler==refs.ability then return passive end
    end
    return tx
end
local function owner(mod,tx,refs,retiring)
    if not generations(mod,tx) then return end
    local player,targeting=mod._sa_current_owner18(tx.unit)
    if not player or not targeting or not generations(mod,tx) then return end
    local data=extension(tx.unit,"unit_data_system")
    local weapon=extension(tx.unit,"weapon_system")
    local ability=extension(tx.unit,"ability_system")
    local handler=weapon and weapon._action_handler
    local lane=handler and handler._registered_components and handler._registered_components.weapon_action
    if not data or data.is_resimulating or not ability or not lane or lane.id~="weapon_action"
        or handler._unit~=tx.unit or handler._unit_data_extension~=data
        or handler._weapon_extension~=weapon or weapon._unit_data_extension~=data then return end
    local read=data:read_component("weapon_action")
    local write=data:write_component("weapon_action")
    if lane.component~=write or weapon._weapon_action_component~=read then return end
    local slot=read.slot_name
    local equipped=weapon._weapons and weapon._weapons[slot]
    local template=equipped and equipped.weapon_template
    if slot~="slot_"..tx.def.slot or not template or template.name~=tx.def.weapon
        or read.template_name~=template.name
        or not retiring and data:read_component("inventory").wielded_slot~=slot
        or ability:equipped_ability_name(tx.def.slot)~=tx.id
        or tx.def.throwable and (ability:get_target_ability_resource_pool(tx.def.slot)~=tx.pool
            or type(tx.pool)~="string" or tx.native_slot24 and tx.native_slot24~=slot) then return end
    if refs then
        -- Reuse the single weak request owner, no new tables on fixed frames.
        if refs.player~=player or refs.targeting~=targeting or refs.data~=data
            or refs.weapon~=weapon or refs.ability~=ability or refs.handler~=handler
            or refs.lane~=lane or refs.read~=read or refs.write~=write
            or refs.equipped~=equipped or refs.template~=template then return end
        return refs
    end
    return setmetatable({player=player,targeting=targeting,data=data,weapon=weapon,ability=ability,
        handler=handler,lane=lane,read=read,write=write,equipped=equipped,template=template}, {__mode="v"})
end
local function route(tx,input,raw)
    local kind=tx.def.kind
    if kind=="item_brain" and raw=="action_one_hold" then
        local root=input=="charge_power_sticky" and "action_charge_target_sticky"
            or input=="charge_power_lock_on" and "action_charge_target_lock_on"
        if root then return root,"action_use_power","damage_target",true end
    elseif kind=="item_chain" then
        if input=="shoot_light_pressed" and raw=="action_one_pressed" then
            return "action_spread","action_spread","chain_lightning"
        elseif input=="shoot_heavy_hold" and raw=="action_one_pressed" then
            return "action_spread_charged","action_spread_charged","chain_lightning"
        end
    elseif kind=="item_missile" and input=="shoot_charge" and raw=="action_one_pressed" then
        return "action_charge_direct","action_shoot_hip","shoot_projectile"
    elseif kind=="item_shield" and input=="place_force_field" and raw=="combat_ability_hold" then
        return "action_place_force_field","action_place_force_field","place_force_field"
    elseif tx.def.throwable then
        if input=="aim_released" and raw=="action_one_hold" then
            return "action_throw_grenade","action_throw_grenade","throw_grenade"
        elseif input=="short_hand_throw" and raw=="action_one_pressed" then
            return "action_underhand_throw_grenade","action_underhand_throw_grenade","throw_grenade"
        end
    end
end
local function readback(r,action,mod,tx,retiring)
    local o=owner(mod,tx,r.refs,retiring)
    if not o or not action or action~=o.lane.running_action or action._is_local_unit~=true
        or action._player_unit~=tx.unit or action._player~=o.player
        or action._unit_data_extension~=o.data or action._weapon_extension~=o.weapon
        or action._weapon~=o.equipped or action._weapon_template~=o.template
        or action._smart_targeting_extension~=o.targeting
        or action._ability_extension~=o.ability
        or (action._weapon_action_component~=o.read and action._weapon_action_component~=o.write) then return end
    local c=o.read
    local name=c.current_action_name
    if not o.equipped.actions or o.equipped.actions[name]~=action
        or not o.template.actions or o.template.actions[name]~=action._action_settings
        or not finite(c.start_t) or c.start_t<r.fixed-.000001 then return end
    return o,c,name
end
local function witness(mod,action,retiring)
    local tx=receipt_tx(mod,action)
    local r=tx and tx._sa_settlement19
    if not r or r.terminal or not action or action._player_unit~=tx.unit then return end
    local o,c,name=readback(r,action,mod,tx,retiring)
    if not o then return end
    if r.chain and name==r.root then
        if c.action_context_id==next_context(r.context) and c.used_input==r.raw
            and (r.previous=="none" or c.previous_action_name==r.previous)
            and action._action_settings.kind=="smite_targeting" then
            r.root_context=c.action_context_id;r.root_start=c.start_t
        end
        return
    end
    if name~=r.expected or action._action_settings.kind~=r.kind then return end
    if r.kind=="throw_grenade" and action._ability_type~=tx.def.slot then return end
    if r.started then
        if c.action_context_id~=r.action_context or c.start_t~=r.started
            or r.refs.action~=action then return end
    elseif r.kind=="shoot_projectile" then
        if not r.blast_context or c.action_context_id~=next_context(r.blast_context)
            or c.previous_action_name~="action_shoot_hip_blast" or c.transition_type~="chain"
            or c.used_input~="NO_RAW_INPUT" or c.start_t<r.blast_start then return end
    elseif r.chain then
        if not r.root_context or c.action_context_id~=next_context(r.root_context)
            or c.previous_action_name~=r.root or c.transition_type~="chain"
            or c.used_input~="NO_RAW_INPUT" or c.start_t<r.root_start then return end
    elseif c.action_context_id~=next_context(r.context) or c.used_input~=r.raw
        or (r.previous~="none" and c.previous_action_name~=r.previous) then return end
    r.started=c.start_t;r.action_context=c.action_context_id;r.refs.action=action
    return r,tx,o
end
local function missile_stage_started(mod,handler,action_name)
    if action_name~="action_charge_direct" and action_name~="action_shoot_hip_blast" then return end
    local tx=receipt_tx(mod,handler)
    local r=tx and tx._sa_settlement19
    if not r or r.kind~="shoot_projectile" or r.terminal or r.started or handler~=r.refs.handler then return end
    local action=r.refs.lane.running_action
    local o,c,name=readback(r,action,mod,tx,false)
    if not o or name~=action_name then return end
    if name==r.root then
        if c.action_context_id==next_context(r.context) and c.used_input==r.raw
            and (r.previous=="none" or c.previous_action_name==r.previous) then
            r.root_context=c.action_context_id;r.root_start=c.start_t
        end
    elseif r.root_context and c.action_context_id==next_context(r.root_context)
        and c.previous_action_name==r.root and c.transition_type=="chain"
        and c.used_input=="NO_RAW_INPUT" and c.start_t>=r.root_start then
        r.blast_context=c.action_context_id;r.blast_start=c.start_t
    end
end
local function guarded(fn,...)
    local ok,a,b,c=pcall(fn,...)
    if ok then return a,b,c end
end
local function current(mod,r,tx)
    return r and tx and tx._sa_settlement19==r and generations(mod,tx)
end
-- Direct resource receipt from the existing ActionBase call chain.
function M.capture_wrapped_cost38(mod,scope,ability,slot,result)
    if not scope or scope.ability~=ability or scope.slot~=slot or scope.native
        or not current(mod,scope.r,scope.tx) or result.n~=3
        or ability:equipped_ability_name(slot)~=scope.tx.id
        or ability:get_target_ability_resource_pool(slot)~=scope.tx.pool then return end
    if finite(result[1]) and finite(result[2]) and finite(result[3]) and result[3]>=0 then scope.native=result end
end
function M.credit_before38(mod,ability,slot)
    local tx=receipt_tx(mod,ability)
    local r=tx and tx._sa_settlement19
    if not current(mod,r,tx) or r.refs.ability~=ability or not tx.def.dynamic_slot
        or (not r.started and not r.cost_inflight and not r.pending_final)
        or ability:equipped_ability_name(tx.def.slot)~=tx.id or tx.pool~="combat_ability"
        or ability:get_target_ability_resource_pool(slot)~=tx.pool then return end
    local player,targeting=mod._sa_current_owner18(tx.unit)
    if player~=r.refs.player or targeting~=r.refs.targeting or extension(tx.unit,"ability_system")~=ability then return end
    return {r=r,tx=tx,slot=slot}
end
function M.credit_after38(mod,stamp,ability,result)
    local r,tx=stamp.r,stamp.tx
    if not current(mod,r,tx) or ability~=r.refs.ability or extension(tx.unit,"ability_system")~=ability
        or ability:equipped_ability_name(tx.def.slot)~=tx.id
        or ability:get_target_ability_resource_pool(stamp.slot)~=tx.pool
        or not finite(result[1]) or not finite(result[2]) or result[1]<0 or result[2]<0
        or result[2]>result[1]+.00001 then return end
    -- A restore can originate from unrelated talent/event or max-capacity
    -- growth. This observed amount is never added to affordability forecasts.
    r.pool_credit_count38=(r.pool_credit_count38 or 0)+1
    r.pool_credit_amount38=(r.pool_credit_amount38 or 0)+result[2]
    r.pool_credit_last_slot38=stamp.slot
end
local function immediate_zero_warp(action,charge_level)
    local template=action._weapon_extension:charge_template()
    local buff=action._buff_extension
    local stats=buff and buff:stat_buffs()
    if not template or not stats then return false end
    local multiplier=stats.warp_charge_amount*stats.warp_charge_immediate_amount
    if template.psyker_smite then
        multiplier=multiplier*stats.psyker_smite_cost_multiplier*stats.warp_charge_amount_smite
    end
    local amount=multiplier*(template.warp_charge_percent or 0)
    if template.use_charge then
        if not finite(charge_level) then return false end
        amount=amount*charge_level
    end
    return finite(amount) and amount==0
end
local function warp_before(mod,action)
    local r,tx,o=witness(mod,action)
    if not r then return end
    local c=o.data:read_component("warp_charge")
    if action._warp_charge_component~=o.data:write_component("warp_charge") then return end
    return r,tx,c.current_percentage
end
-- The native overtime module pays within its fixed_update, before other
-- channel callbacks. Bind its exact owner and both registered components.
local function module_warp_before11(mod,module,dt,t)
    local weapon=module._weapon_extension
    local handler=weapon and weapon._action_handler
    local lane=handler and handler._registered_components and handler._registered_components.weapon_action
    local action=lane and lane.running_action
    if not action or action._overload_module~=module or module._action_settings~=action._action_settings
        or module._player_unit~=action._player_unit or not finite(dt) or dt<=0 or not finite(t) then return end
    local r,tx,o=witness(mod,action)
    if not r or r.kind~="chain_lightning" or o.weapon~=weapon
        or module._warp_charge_component~=o.data:write_component("warp_charge")
        or module._charge_component~=o.data:read_component("action_module_charge") then return end
    local c=o.data:read_component("warp_charge")
    local charge=module._charge_component.charge_level
    local template=weapon:charge_template()
    local stats=action._buff_extension and action._buff_extension:stat_buffs()
    local zero=false
    if template and stats and finite(charge) and charge>=0 then
        local factor=stats.warp_charge_amount*stats.warp_charge_over_time_amount
        if template.psyker_smite then factor=factor*stats.psyker_smite_cost_multiplier end
        local rate=charge<1 and template.warp_charge_percent or template.full_charge_warp_charge_percent
        local duration=charge<1 and template.charge_duration or 1
        local start=module._first_charge and (template.start_warp_charge_percent or 0) or 0
        zero=finite(factor) and finite(rate) and finite(start) and finite(duration) and duration>0
            and factor*rate==0 and factor*start==0
    end
    return {r=r,tx=tx,action=action,before=c.current_percentage,zero=zero}
end
local function warp_after(mod,r,tx,action,t,before,immediate,native_zero)
    if not current(mod,r,tx) then return end
    local a,_,o=witness(mod,action)
    if a~=r then return end
    local c=o.data:read_component("warp_charge")
    local after=c.current_percentage
    if immediate then r.warp_cost_callback=true else r.warp_over_time_callback11=true end
    if finite(before) and finite(after) and c.last_charge_at_t==t then
        if after>before then
            r.warp_paid=true;r.warp_free=false;r.payment="WARP_NATIVE_READBACK"
        elseif after==before and (not r.warp_paid or r.warp_free) then
            if native_zero==true then
                r.warp_paid=true;r.warp_free=true
                r.payment=immediate and "WARP_NATIVE_EXACT_ZERO_COST" or "WARP_NATIVE_OVERTIME_EXACT_ZERO_COST11"
            else
                r.warp_paid=false;r.warp_free=false;r.payment="WARP_ZERO_DELTA_UNQUALIFIED"
            end
        end
    end
end
local function expected_cost(ability,slot,override,multiplier,unscaled)
    local selected=ability._equipped_abilities and ability._equipped_abilities[slot]
    if not selected then return end
    local cost_type=selected.usage_cost_type or "charges"
    local target
    if cost_type=="charges" then local _,n=ability:get_num_ability_charges_to_use(slot,override);target=n
    elseif cost_type=="resource" then target=ability:get_ability_resource_cost_per_use(slot,override) end
    return finite(target) and finite(multiplier or 1) and target*(unscaled and 1 or multiplier or 1) or nil
end
local function ability_before(mod,action,override,multiplier)
    local r,tx,o=witness(mod,action)
    if not r or action._ability_type~=tx.def.slot then return end
    local pool=o.ability:get_target_ability_resource_pool(tx.def.slot)
    if pool~=tx.pool or type(pool)~="string" then return end
    r.cost_expected=expected_cost(o.ability,tx.def.slot,override,multiplier)
    r.cost_free_expected37=expected_cost(o.ability,tx.def.slot,override,multiplier,true)
    r.cost_charges_before=o.ability:remaining_ability_charges(pool)
    r.cost_resource_before=o.ability:remaining_ability_resource(pool)
    local buff=o.ability._buff_extension
    r.cost_free_before=buff and buff:has_keyword("free_ability_use")==true
    return r,tx,o.ability
end
local function ability_after(mod,r,tx,ability,target,actual,native_remaining)
    if not current(mod,r,tx) or r.refs.ability~=ability
        or ability:equipped_ability_name(tx.def.slot)~=tx.id
        or ability:get_target_ability_resource_pool(tx.def.slot)~=tx.pool then return end
    r.cost_callback=true;r.cost_target=finite(target) and target or nil
    r.cost_actual=finite(actual) and actual or nil
    local charges=ability:remaining_ability_charges(tx.pool)
    local resource=ability:remaining_ability_resource(tx.pool)
    local changed=finite(charges) and finite(r.cost_charges_before) and charges<r.cost_charges_before
        or finite(resource) and finite(r.cost_resource_before) and resource<r.cost_resource_before
    local selected=ability._equipped_abilities and ability._equipped_abilities[tx.def.slot]
    if r.quick then
        -- All three direct projectiles use exact conventional charge callbacks.
        -- Native returns requested and actual charge consumption even if a proc
        -- refunds the resource before live readback. A partial debit is not success.
        if not selected or selected.only_uses_charges~=true or selected.usage_cost_type~="charges" then return end
        if finite(target) and finite(actual) and finite(r.cost_expected)
            and target>0 and target==r.cost_expected and actual==target then
            r.ability_paid=true;r.ability_free=false;r.payment="QUICK_NATIVE_EXACT_CHARGE49"
            r.payment_charge_debit=actual
        elseif actual==0 and r.cost_free_before==true and finite(r.cost_free_expected37)
            and finite(target) and target==r.cost_free_expected37 and target>0 then
            r.ability_paid=true;r.ability_free=true;r.payment="QUICK_NATIVE_FREE_KEYWORD49"
            r.payment_charge_debit=0
        elseif not r.ability_paid then
            r.payment="QUICK_NATIVE_DEBIT_UNQUALIFIED49"
        end
        return
    end
    if selected and selected.usage_cost_type=="resource" then
        -- Native 1.14 returns target, actual, post-debit amount. A proc refund
        -- may already be visible in the live balance; do not infer payment
        -- from that net balance or a charge counter belonging to the pool.
        local expected=r.cost_expected
        -- The ActionBase wrapper for committed throw actions intentionally
        -- returns only target/actual; the direct ability callback has three.
        local requires_native_remaining=r.activation19 or tx.id=="dauntless_holy_grenade"
        local result_shape=not requires_native_remaining or finite(native_remaining) and native_remaining>=0
        if finite(target) and finite(actual) and result_shape
            and finite(expected) and math.abs(target-expected)<=.00001
            and target>0 and actual>0 and actual<=target+.00001 then
            local full=math.abs(actual-target)<=.00001
            r.ability_paid=full;r.ability_free=false
            r.payment=full and "ABILITY_NATIVE_RESOURCE_CALLBACK" or "ABILITY_NATIVE_PARTIAL_RESOURCE_DEBIT38"
            r.payment_resource_debit=actual
            r.payment_native_remaining=finite(native_remaining) and native_remaining or nil
            r.payment_live_resource=finite(resource) and resource or nil
            r.payment_charge_debit=nil
            return
        end
        -- Native free-use returns the unscaled requested cost, zero debit
        -- and the pool balance. The keyword may expire during the callback;
        -- its qualified before-state and actual return are the witnesses.
        local free_expected=r.cost_free_expected37
        if finite(target) and actual==0 and result_shape and not r.ability_paid
            and ((r.cost_free_before==true and finite(free_expected) and free_expected>=0
                and math.abs(target-free_expected)<=.00001)
                or (target==0 and expected==0)) then
            r.ability_paid=true;r.ability_free=true
            r.payment=target==0 and "ABILITY_NATIVE_EXACT_ZERO_COST" or "ABILITY_NATIVE_FREE_KEYWORD"
            r.payment_resource_debit=0
            r.payment_native_remaining=finite(native_remaining) and native_remaining or nil
            r.payment_live_resource=finite(resource) and resource or nil
            r.payment_charge_debit=nil
        end
        -- Unknown resource receipts must not fall through to charge logic.
        return
    end
    -- Conventional thrown abilities return the requested and actual native
    -- charge debit. Live balance alone is not a receipt (refunds and other
    -- procs can alter it). Do not reinterpret continuous resource routes.
    if r.kind=="throw_grenade" and not selected then return end
    if r.kind=="throw_grenade" and selected and (selected.usage_cost_type or "charges")=="charges" then
        local expected=r.cost_expected
        if finite(target) and target>0 and finite(actual) and finite(expected)
            and math.abs(target-expected)<=.00001 and math.abs(actual-target)<=.00001 then
            r.ability_paid=true;r.ability_free=false;r.payment="THROW_NATIVE_EXACT_CHARGE50"
            r.payment_charge_debit=actual;r.payment_resource_debit=nil
        elseif actual==0 and r.cost_free_before==true and finite(target) and target>0
            and finite(r.cost_free_expected37) and math.abs(target-r.cost_free_expected37)<=.00001 then
            r.ability_paid=true;r.ability_free=true;r.payment="THROW_NATIVE_FREE_KEYWORD50"
            r.payment_charge_debit=0;r.payment_resource_debit=nil
        elseif not r.ability_paid then r.payment="THROW_NATIVE_DEBIT_UNQUALIFIED50" end
        return
    end
    if finite(target) and target>0 and finite(actual) and actual>=0 and changed then
        r.ability_paid=true;r.ability_free=false;r.payment="ABILITY_NATIVE_CALLBACK_READBACK"
        r.payment_resource_debit=finite(resource) and finite(r.cost_resource_before)
            and math.max(0,r.cost_resource_before-resource) or nil
        r.payment_charge_debit=finite(charges) and finite(r.cost_charges_before)
            and math.max(0,r.cost_charges_before-charges) or nil
    elseif finite(actual) and actual==0 and not r.ability_paid then
        -- Native free_ability_use returns the requested cost and zero actual
        -- consumption. Missing ability, unknown pool or a depleted pool is not free.
        local buff=ability._buff_extension
        local unchanged=finite(charges) and charges==r.cost_charges_before
            and finite(resource) and resource==r.cost_resource_before
        if finite(target) and target>0 and unchanged and r.cost_free_before
            and buff and buff:has_keyword("free_ability_use")==true then
            r.ability_paid=true;r.ability_free=true;r.payment="ABILITY_NATIVE_FREE_KEYWORD"
        elseif unchanged and target==0 and r.cost_expected==0 then
            r.ability_paid=true;r.ability_free=true;r.payment="ABILITY_NATIVE_EXACT_ZERO_COST"
        else
            r.payment="ABILITY_ZERO_DELTA_UNQUALIFIED"
        end
    end
end
local function terminal_before(mod,action)
    local r,tx=witness(mod,action,true)
    if r and r.kind=="place_force_field" and action._placed_unit==true then
        r.placement=true
    end
    local pending
    if r and r.ability_id=="dauntless_holy_grenade" and r.kind=="throw_grenade"
        and finite(action._spawn_at_time) and action._spawn_at_time>=r.started
        and r.throw_dispatch~=true and r.ability_paid~=true and r.payment=="UNKNOWN" then
        local ability=r.refs.ability
        local ok,charges,resource=pcall(function()
            return ability:remaining_ability_charges(tx.pool),ability:remaining_ability_resource(tx.pool)
        end)
        if ok and finite(charges) and finite(resource) then
            pending={action=action,spawn=action._spawn_at_time,charges=charges,resource=resource}
        end
    end
    return r,tx,pending
end
local function terminal_after(mod,r,tx,reason,t,pending)
    if not current(mod,r,tx) or r.terminal or not finite(t) or t<r.started then return end
    r.terminal=true;r.terminal_reason=tostring(reason);r.terminal_fixed=t
    if pending and pending.action==r.refs.action and pending.action._spawn_at_time==pending.spawn
        and type(reason)=="string" and reason~="action_complete" and r.throw_dispatch~=true and r.ability_paid~=true
        and r.payment=="UNKNOWN" and extension(tx.unit,"ability_system")==r.refs.ability
        and r.refs.ability:equipped_ability_name(tx.def.slot)==tx.id
        and r.refs.ability:get_target_ability_resource_pool(tx.def.slot)==tx.pool
        and r.refs.ability:remaining_ability_charges(tx.pool)==pending.charges
        and r.refs.ability:remaining_ability_resource(tx.pool)==pending.resource then
        -- Native ActionThrowGrenade.finish distinguishes the still-pending
        -- spawn from use. This is not a paid cast, effect, or return proof.
        r.precast_cancel38=true
        r.holy_dispatch38="NATIVE_PRE_EMISSION_CANCELLED"
    end
end

-- Native non-item ability actions live on PlayerUnitAbilityExtension's own
-- handler. Relic and Claw instead follow the weapon handler's wield chain.
-- No additional execution owner: these witnesses observe the admitted edge only.
-- The existing cancel writer owns an overhand aim hold before a throw
-- receipt exists. Observe the actual native stop boundary; do not create a
-- throw receipt, resource debit, effect or previous-slot return from it.
function M.holy_aim_stop_before71(mod,handler,lane,reason,t,next_params)
    local tx=mod._sa_tx
    local pending=tx and tx._sa_cancel25
    if not tx or tx.id~="dauntless_holy_grenade" or tx.throw_mode~="overhand"
        or tx._sa_settlement19 or tx.throw_release_fixed25~=nil or tx._sa_holy_precast71
        or not pending or pending.manual_handoff or pending.handler~=handler
        or reason~="hold_input_released" or next_params~=nil or not finite(t)
        or not finite(pending.last_edge) or pending.last_edge<pending.started then return end
    local o=owner(mod,tx)
    local action=lane and lane.running_action
    local c=o and o.read
    local settings=o and o.template.actions.action_aim
    if not o or o.handler~=handler or o.lane~=lane or o.template~=pending.template
        or not c or c.current_action_name~="action_aim" or c.start_t~=pending.native_start16
        or c.action_context_id~=pending.native_context16 or t<c.start_t
        or not settings or settings.kind~="aim_projectile" or settings.stop_input~="block_cancel"
        or not action or o.equipped.actions.action_aim~=action or action._action_settings~=settings then return end
    local charges=o.ability:remaining_ability_charges(tx.pool)
    local resource=o.ability:remaining_ability_resource(tx.pool)
    if not finite(charges) or not finite(resource) then return end
    return {tx=tx,pending=pending,refs=o,start=c.start_t,context=c.action_context_id,
        time=t,charges=charges,resource=resource}
end
function M.holy_aim_stop_after71(mod,proof)
    if not proof then return end
    local tx,o=proof.tx,proof.refs
    if mod._sa_tx~=tx or tx._sa_cancel25~=proof.pending or tx._sa_settlement19
        or tx.throw_release_fixed25~=nil or not owner(mod,tx,o) then return end
    local c=o.read
    if o.lane.running_action~=nil or c.current_action_name~="none" or c.previous_action_name~="action_aim"
        or c.action_context_id~=proof.context or c.start_t~=proof.start or c.end_t~=proof.time
        or o.ability:remaining_ability_charges(tx.pool)~=proof.charges
        or o.ability:remaining_ability_resource(tx.pool)~=proof.resource then return end
    tx._sa_holy_precast71={context=proof.context,start=proof.start,ended=proof.time,
        status="NATIVE_AIM_STOP_UNPAID71"}
end
local function activation_kind(tx)
    local k=tx.def.kind
    if tx.def.faith_action then return tx.def.faith_action end
    if k=="item_relic" then return "zealot_channel" end
    if k=="dauntless_prayer" then return "dauntless_prayer" end
    if k=="claw" then return "cryptic_chordclaw_activation" end
    if k=="drone" or k=="item_quick" or k=="quick_flash" then return "spawn_projectile" end
    if k=="item_stimm" then return "place_deployable" end
    if k=="item_inject" then return "use_syringe" end
    if not tx.def.weapon and k~="item_quick" and k~="quick_flash" then return "ordinary" end
end
local function activation_owner(mod,tx,r,allow_unwield)
    if not generations(mod,tx) then return end
    local player,targeting=mod._sa_current_owner18(tx.unit)
    if not player or not targeting or not generations(mod,tx) then return end
    local data=extension(tx.unit,"unit_data_system")
    local ability=extension(tx.unit,"ability_system")
    local weapon=extension(tx.unit,"weapon_system")
    if not data or data.is_resimulating or not ability or not weapon
        or ability._unit_data_extension~=data or weapon._unit_data_extension~=data
        or ability:equipped_ability_name(tx.def.slot)~=tx.id
        or ability:get_target_ability_resource_pool(tx.def.slot)~=tx.pool then return end
    local kind=activation_kind(tx)
    local ordinary=kind=="ordinary"
    local id=ordinary and tx.def.slot.."_action" or "weapon_action"
    local handler=ordinary and ability._action_handler or weapon._action_handler
    local lane=handler and handler._registered_components and handler._registered_components[id]
    local read=data:read_component(id)
    local write=data:write_component(id)
    if not handler or handler._unit~=tx.unit or handler._unit_data_extension~=data
        or not lane or lane.id~=id or lane.component~=write or not read or not write then return end
    local quick=tx.def.kind=="item_quick" or tx.def.kind=="quick_flash"
    local slot=quick and (r and r.slot or read.slot_name) or (tx.native_slot24 or "slot_"..tx.def.slot)
    if quick and slot~="slot_primary" and slot~="slot_secondary" then return end
    local equipped=ordinary and ability._abilities and ability._abilities[id]
        or not ordinary and weapon._weapons and weapon._weapons[slot]
    local template=equipped and (ordinary and equipped.ability_template or equipped.weapon_template)
    local selected=ability._equipped_abilities and ability._equipped_abilities[tx.def.slot]
    if not template or not selected or selected.name~=tx.id then return end
    if ordinary then
        if equipped.ability~=selected or selected.ability_template~=template.name
            or read.template_name~=template.name then return end
    else
        local expected=kind=="zealot_channel" and "zealot_relic"
            or kind=="cryptic_chordclaw_activation" and "cryptic_transonic_claw" or tx.def.weapon
        if (not quick and template.name~=expected) or weapon._weapon_action_component~=read
            or not allow_unwield and (read.template_name~=template.name or read.slot_name~=slot
                or data:read_component("inventory").wielded_slot~=slot) then return end
    end
    if r then
        local o=r.refs
        if o.player~=player or o.targeting~=targeting or o.data~=data or o.ability~=ability
            or o.weapon~=weapon or o.handler~=handler or o.lane~=lane or o.read~=read or o.write~=write
            or o.equipped~=equipped or o.template~=template or o.selected~=selected then return end
        return o
    end
    return setmetatable({player=player,targeting=targeting,data=data,ability=ability,weapon=weapon,
        handler=handler,lane=lane,read=read,write=write,equipped=equipped,template=template,selected=selected}, {__mode="v"})
end
local function chain_name(entry,name)
    if type(entry)~="table" then return false end
    if entry.action_name==name then return true end
    for i=1,#entry do if type(entry[i])=="table" and entry[i].action_name==name then return true end end
    return false
end
-- Prayer recipients are the native alive-player set at actual action start,
-- not the decision-time threat list. Observations never apply or refresh buffs.
function M.prayer_effect_snapshot35(r,o,settings,unit,baseline)
    local names,rows
    if baseline then
        local buffs=settings and settings.buffs
        local talent=extension(unit,"talent_system")
        local rules=require("scripts/settings/ability/special_rules_settings").special_rules
        local params=require("scripts/settings/talent/talent_settings").dauntless.abilities.prayer
        local spawner=Managers.state and Managers.state.player_unit_spawn
        local players=spawner and spawner:alive_players()
        local pos=o.data:read_component("locomotion").position
        local rot=o.data:read_component("first_person").rotation
        if not buffs or not talent or not players or #players>8 or not pos or not rot
            or not finite(params.radius) or not finite(params.dot) then return end
        local flat=Vector3.flat(Quaternion.forward(rot))
        if Vector3.length_squared(flat)<=0 then return end
        local forward=Vector3.normalize(flat)
        names={}
        local variants={{"dauntless_empowering_prayer","empowering_prayer_buff"},
            {"dauntless_prayer_holy","prayer_holy_buff"},{"dauntless_prayer_healing","prayer_healing_buff"}}
        for i=1,#variants do
            local key,field=variants[i][1],variants[i][2]
            local rule=rules[key]
            if not rule then return end
            if talent:has_special_rule(rule) then
                if type(buffs[field])~="string" then return end
                names[buffs[field]]=true
            end
        end
        rows={}
        local function recipient(u,base)
            if type(base)~="string" then return false end
            local ext=extension(u,"buff_system")
            -- Husk extensions do not expose authoritative remote buff rows.
            -- Keep the recipient in the expectation set even when not observable.
            local observable=ext and type(ext._buffs_by_index)=="table"
                and (u==unit or ext._is_server==true)
            local wanted={[base]=true}
            for name in pairs(names) do wanted[name]=true end
            local before={}
            if observable then
                for index,buff in pairs(ext._buffs_by_index) do
                    if wanted[buff:template_name()] then
                        before[index]={start=buff:start_time(),name=buff:template_name(),own=buff:owner_unit()==unit}
                    end
                end
            end
            rows[#rows+1]={self=u==unit,wanted=wanted,before=before,observable37=observable==true,
                refs=setmetatable({unit=u,extension=ext},{__mode="v"})}
            return true
        end
        if not recipient(unit,buffs.buff_to_add_to_self) then return end
        for i=1,#players do
            local u=players[i].player_unit
            if u and u~=unit then
                local p=POSITION_LOOKUP[u]
                if not p then return end
                local delta=Vector3.flat(p-pos)
                local dot=Vector3.length_squared(delta)==0 and 1 or Vector3.dot(forward,Vector3.normalize(delta))
                if Vector3.distance_squared(p,pos)<=params.radius^2 and dot>=params.dot then
                    if not recipient(u,buffs.buff_to_add_to_allies) then return end
                end
            end
        end
        r.prayer_recipients35=rows
        return
    end
    rows=r.prayer_recipients35
    if not rows or not finite(r.started) then return end
    local expected,observed,observable,foreign=0,0,0,0
    for i=1,#rows do
        local row=rows[i]
        local u,ext=row.refs.unit,row.refs.extension
        row.observed=row.observed or {}
        row.foreign_refresh38=row.foreign_refresh38 or {}
        local readable=row.observable37 and u and ext and extension(u,"buff_system")==ext
            and type(ext._buffs_by_index)=="table" and (u==unit or ext._is_server==true)
        for name in pairs(row.wanted) do
            expected=expected+1
            if readable then observable=observable+1 end
        end
        if readable and ext._is_server==true then
            for name in pairs(row.wanted) do
                local receipt=row.native_apply56 and row.native_apply56[name]
                local buff=receipt and ext._buffs_by_index[receipt.index]
                if receipt and receipt.start==r.started and buff and receipt.refs.buff==buff
                    and buff:template_name()==name and buff:instance_id()==receipt.instance
                    and buff:start_time()==receipt.start and buff:owner_unit()==receipt.refs.owner then
                    if receipt.status=="HOST_CREATED_OWN" or receipt.status=="HOST_REFRESHED_OWN" then
                        row.observed[name]={index=receipt.index,start=receipt.start,duration=receipt.duration,
                            authority56=receipt.status}
                        if row.self and name=="dauntless_prayer" and not r.effect_instance then
                            r.effect_instance={kind="buff",name=name,index=receipt.index,start=receipt.start,
                                duration=receipt.duration,authority56=receipt.status}
                        end
                    elseif receipt.status=="HOST_REFRESHED_FOREIGN" then
                        row.foreign_refresh38[name]=true
                    end
                end
            end
        elseif readable then
            -- Local replicated buff state is visible on the owning client.
            -- Husk state does not expose authoritative remote buff instances.
            -- This is actual local readback, not a server action/outcome receipt.
            for index,buff in pairs(ext._buffs_by_index or {}) do
                local name=buff:template_name()
                if row.wanted[name] then
                    local start,duration=buff:start_time(),buff:duration()
                    local before=row.before[index]
                    local fresh=finite(start) and start>=r.started-.000001 and finite(duration) and duration>0
                        and (not before or before.name~=name or finite(before.start) and start>before.start)
                    if fresh and buff:owner_unit()==unit then
                        row.observed[name]={index=index,start=start,duration=duration,authority56="LOCAL_REPLICATED_READBACK"}
                        if row.self and name=="dauntless_prayer" and not r.effect_instance then
                            r.effect_instance={kind="buff",name=name,index=index,start=start,duration=duration,
                                authority56="LOCAL_REPLICATED_READBACK"}
                        end
                    elseif fresh and before and before.name==name and before.own==false then
                        -- At native stack cap the existing instance is refreshed
                        -- with its original owner. This is not a local effect receipt.
                        row.foreign_refresh38[name]=true
                    end
                end
            end
        end
        for name in pairs(row.observed) do if row.wanted[name] then observed=observed+1 end end
        for name in pairs(row.foreign_refresh38) do if row.wanted[name] and not row.observed[name] then foreign=foreign+1 end end
    end
    r.prayer_foreign_refresh38=foreign
    r.prayer_effect_expected35=expected;r.prayer_effect_observed35=observed
    r.prayer_effect_observable37=observable
    r.prayer_effect_status37=observed==expected and expected>0 and "ALL_EXPECTED_BUFFS_OBSERVED"
        or observable<expected and "REMOTE_EFFECT_EVIDENCE_UNAVAILABLE"
        or foreign>0 and "FOREIGN_OWNER_REFRESH_NOT_LOCAL_RECEIPT38"
        or "EXPECTED_BUFFS_NOT_ALL_OBSERVED"
    -- Buff receipt is not a healing, revival, holy hit or Penance receipt.
end
local function activation_select(mod,handler,id,objects,name,settings,raw,t,transition,automatic)
    local tx=receipt_tx(mod,handler)
    local r=tx and tx._sa_settlement19
    if not r or not r.activation19 or r.terminal or r.rejected or handler~=r.refs.handler then return end
    local o=activation_owner(mod,tx,r)
    if not o or id~=o.lane.id or objects~=o.equipped.actions
        or o.template.actions[name]~=settings or not finite(t) or t<r.fixed then return end
    local c=o.read
    if not r.last_name then
        if c.action_context_id~=r.context then return end
        if r.kind=="ordinary" then
            if transition~="start" or raw~=r.raw or not settings.start_input then return end
        elseif r.quick then
            local expected=tx.def.kind=="quick_flash" and "grenade_ability_quick_flash_grenade"
                or "grenade_ability_zealot_throwing_knives"
            if name~=expected or settings.kind~="spawn_projectile" or settings.start_input~="wield"
                or settings.consume_ability_usage_cost~=true
                or type(settings.ability_type_func)~="function" or type(settings.override_origin_slot_func)~="function"
                or raw~=r.raw or (transition~="start" and transition~="chain")
                or not settings.projectile_template
                or settings.projectile_template.name~=(tx.def.kind=="quick_flash" and "quick_flash_grenade" or "zealot_throwing_knives")
                or o.selected.inventory_item_reference~=tx.def.native_item
                or o.selected.only_uses_charges~=true or o.selected.usage_cost_type~="charges" then return end
        elseif transition~="on_slot_wielded" or name~="action_wield" or settings.kind~="wield"
            or raw~=false and raw~=nil then return end
    else
        if c.action_context_id~=r.last_context then return end
        local previous=o.template.actions[r.last_name]
        local chains=previous and previous.allowed_chain_actions
        local allowed=false
        if tx.def.faith_action and r.wield_finished and r.last_name=="action_wield"
            and transition=="start" and c.current_action_name=="none" and c.previous_action_name==r.last_name
            and not raw and type(automatic)=="string" then
            local end_input=previous.conditional_state_to_action_input and previous.conditional_state_to_action_input.action_end
            allowed=end_input and automatic==end_input.input_name and chains and chain_name(chains[automatic],name)
        elseif r.kind=="use_syringe" and r.last_name=="action_wield" and r.wield_finished
            and transition=="start" and c.current_action_name=="none"
            and c.previous_action_name==r.last_name and name=="action_use_self" then
            local cfg=o.template.action_inputs.use_self
            local first=cfg and cfg.input_sequence and cfg.input_sequence[1]
            allowed=first and first.input=="action_one_pressed" and first.value==false
                and settings.kind=="use_syringe" and settings.self_use==true
                and (raw=="action_one_pressed" or not raw)
        elseif r.kind=="dauntless_prayer" and r.last_name=="action_wield" and r.wield_finished
            and transition=="start" and c.current_action_name=="none"
            and c.previous_action_name==r.last_name and name=="action_pray" and not raw then
            local chain=previous and previous.allowed_chain_actions and previous.allowed_chain_actions.channel
            local input=previous and previous.conditional_state_to_action_input and previous.conditional_state_to_action_input.action_end
            allowed=chain_name(chain,name) and input and input.input_name=="channel"
                and settings.kind=="dauntless_prayer" and automatic=="channel"
        elseif c.current_action_name==r.last_name and transition=="chain" and o.lane.running_action then
            if type(automatic)=="string" and not raw then
                allowed=chains and chain_name(chains[automatic],name)
            elseif tx.id=="dauntless_syringe" and r.syringe_press143==tx.target and tx.target
                and raw=="action_one_pressed" and name=="action_select_lunge_or_use" then
                allowed=chains and chain_name(chains.select_lunge_or_use,name)
            elseif r.release_owned and raw==tx.def.slot.."_hold" and chains and not tx.passive19 then
                for input,entry in pairs(chains) do
                    local config=o.template.action_inputs and o.template.action_inputs[input]
                    local seq=config and config.input_sequence
                    local first=seq and seq[1]
                    if chain_name(entry,name) and first and first.input_alias=="wielded_input_hold"
                        and first.value==false then allowed=true;break end
                end
            end
            -- Native stop_action can directly chain with no automatic input
            -- name. Only a declared finish-reason successor is eligible; it
            -- remains a cancellation/return, never inferred attack success.
            if not allowed and not raw and chains and previous.finish_reason_to_action_input then
                for _,entry in pairs(previous.finish_reason_to_action_input) do
                    if entry.input_name and chain_name(chains[entry.input_name],name)
                        and name=="action_unwield_to_previous" then allowed=true;break end
                end
            end
        end
        if not allowed then return end
    end
    local tweak=o.selected.ability_template_tweak_data or {}
    local consume=tweak.consume_ability_usage_cost
    if consume==nil then consume=settings.consume_ability_usage_cost end
    local final=not r.started and (r.kind=="ordinary" and consume==true
        or r.kind~="ordinary" and settings.kind==r.kind)
    if r.kind=="spawn_projectile" and not r.quick and final then
        final=name=="action_release_drone" or name=="action_instant_release_drone"
    end
    if r.kind=="dauntless_whip" and final then
        final=name=="action_whip_left" and r.last_name=="action_aim_left"
            and automatic=="ability_pressed" and consume==true
    end
    if r.kind=="place_predicted_unit" and final then
        final=name=="action_place" and settings.unit_template_name==tx.id and r.release_owned and consume==true
    end
    if r.kind=="place_deployable" and final then final=name=="action_release" end
    if r.kind=="use_syringe" and final then
        if tx.id=="dauntless_syringe" then
            final=name=="action_use_syringe" and r.syringe_press143==tx.target and tx.target~=nil
                and settings.use_lunge_target==true and settings.self_use_if_no_target==false and consume==true
        else
            final=name=="action_use_self" and settings.self_use==true
        end
    end
    r.pending_name=name;r.pending_context=next_context(c.action_context_id)
    r.pending_start=t;r.pending_final=final==true
    if final and r.kind=="dauntless_prayer" then M.prayer_effect_snapshot35(r,o,settings,tx.unit,true) end
    return r,tx
end
local function activation_action(mod,r,tx,action,pending)
    local o=activation_owner(mod,tx,r)
    if not o then return end
    local c=o.read
    local name=pending and r.pending_name or r.last_name
    local context=pending and r.pending_context or r.last_context
    local started=pending and r.pending_start or r.last_start
    if not name or c.current_action_name~=name or c.action_context_id~=context or c.start_t~=started
        or not action or action~=o.lane.running_action or o.equipped.actions[name]~=action
        or action._action_settings~=o.template.actions[name]
        or action._player_unit~=tx.unit or action._player~=o.player or action._is_local_unit~=true
        or action._unit_data_extension~=o.data or action._ability_extension~=o.ability
        or action._smart_targeting_extension~=o.targeting then return end
    if r.quick and action._ability_type~=tx.def.slot then return end
    -- ActionZealotChannel inherits ActionAbilityBase, not ActionWeaponBase.
    if r.kind=="ordinary" and (action._ability~=o.selected or action._weapon_extension~=o.weapon) then return end
    -- ActionTargetAlly inherits ActionBase and has no weapon or weapon template fields.
    if tx.id=="dauntless_syringe" and (name=="action_aim_close" or name=="action_aim_lunge") then
        if action._action_settings.kind~="target_ally" or action._ability_type~=tx.def.slot
            or (action._weapon_action_component~=o.read and action._weapon_action_component~=o.write)
            or action._action_module_target_finder_component~=o.data:write_component("action_module_target_finder") then return end
    elseif r.kind=="dauntless_prayer" and name=="action_pray"
        or r.kind=="dauntless_whip" and name=="action_whip_left" then
        if action._weapon_extension~=o.weapon or action._weapon_action_component~=o.read
            or action._ability_type~=tx.def.slot then return end
    elseif r.kind~="ordinary" and r.kind~="zealot_channel" and (action._weapon~=o.equipped
        or action._weapon_template~=o.template or action._weapon_extension~=o.weapon
        or (action._weapon_action_component~=o.read and action._weapon_action_component~=o.write)) then return end
    return o,action
end
-- OFFLINE56: the native Prayer action calls add_internally_controlled_buff
-- synchronously for each recipient. All four templates use a one-stack cap;
-- native max-cap refresh returns false from the admission predicate even
-- though it has refreshed the existing instance and run its callback.
-- Observe that exact call and preserve the original owner on foreign refresh.
function M.install_prayer_application56(mod,templates,state)
    local names={dauntless_prayer=true,dauntless_empowering_prayer=true,
        dauntless_prayer_holy=true,dauntless_ability_prayer_healing=true}
    local function snapshot(ext,name,template)
        if type(ext._stacking_buffs)~="table" or type(ext._buffs_by_index)~="table" then return nil end
        local buff=ext._stacking_buffs[name]
        if not buff then return {empty=true} end
        if buff:template()~=template or buff:template_name()~=name or buff:stack_count()~=1
            or buff:max_stacks_cap()~=1 or not finite(buff:start_time()) then return nil end
        local index
        for key,instance in pairs(ext._buffs_by_index) do
            if instance==buff then
                if index~=nil or not finite(key) then return nil end
                index=key
            end
        end
        local duration=buff:duration()
        if not index or not finite(duration) or duration<=0 or not finite(buff:instance_id()) then return nil end
        return {buff=buff,index=index,instance=buff:instance_id(),start=buff:start_time(),
            owner=buff:owner_unit(),duration=duration}
    end
    local function live(scope)
        return scope and current(mod,scope.r,scope.tx) and scope.r.pending_final==true
            and scope.r.pending_name=="action_pray" and scope.r.pending_start==scope.t
            and scope.row.refs.unit==scope.ext._unit and scope.row.refs.extension==scope.ext
            and extension(scope.ext._unit,"buff_system")==scope.ext
            and extension(scope.ext._unit,"unit_data_system")==scope.data and not scope.data.is_resimulating
            and scope.ext._is_server==true and scope.action._is_server==true
            and activation_action(mod,scope.r,scope.tx,scope.action,true)~=nil
    end
    local function before(ext,name,t,key,owner,...)
        if not names[name] or key~="owner_unit" or select("#",...)~=0
            or not ext or ext._is_server~=true or not finite(t) then return nil end
        local tx=receipt_tx(mod,owner and extension(owner,"ability_system"))
        local r=tx and tx._sa_settlement19
        if not current(mod,r,tx) or owner~=tx.unit or r.kind~="dauntless_prayer"
            or r.pending_final~=true or r.pending_name~="action_pray" or r.pending_start~=t then return nil end
        local template=templates[name]
        if not template or template.predicted~=false or template.max_stacks~=1
            or template.max_stacks_cap~=1 or template.refresh_duration_on_stack~=true then return nil end
        local action=r.refs.lane.running_action
        local data=extension(ext._unit,"unit_data_system")
        if not action or not data then return nil end
        for _,row in ipairs(r.prayer_recipients35 or {}) do
            if row.refs.unit==ext._unit and row.refs.extension==ext and row.wanted[name]
                and not (row.native_apply56 and row.native_apply56[name]) then
                local scope={r=r,tx=tx,row=row,ext=ext,data=data,action=action,name=name,template=template,t=t}
                if not live(scope) then return nil end
                scope.before=snapshot(ext,name,template)
                if scope.before then return scope end
                return nil
            end
        end
    end
    local function cap_after(scope,ext,template,t,result)
        if not scope or scope.cap56~=nil or scope.ext~=ext or scope.template~=template or scope.t~=t
            or scope.before.empty or result~=false or not live(scope) then return end
        local after=snapshot(ext,scope.name,template)
        if after and not after.empty and after.buff==scope.before.buff and after.index==scope.before.index
            and after.instance==scope.before.instance and after.owner==scope.before.owner and after.start==t then
            scope.cap56=true
        end
    end
    local function applied(scope)
        if not live(scope) then return end
        local after=snapshot(scope.ext,scope.name,scope.template)
        if not after or after.empty or after.start~=scope.t then return end
        local status
        if scope.before.empty and after.owner==scope.tx.unit then
            status="HOST_CREATED_OWN"
        elseif scope.cap56 and after.buff==scope.before.buff and after.index==scope.before.index
            and after.instance==scope.before.instance and after.owner==scope.before.owner then
            status=after.owner==scope.tx.unit and "HOST_REFRESHED_OWN" or "HOST_REFRESHED_FOREIGN"
        end
        if not status then return end
        local row=scope.row
        row.native_apply56=row.native_apply56 or {}
        row.native_apply56[scope.name]={status=status,index=after.index,instance=after.instance,
            start=after.start,duration=after.duration,refs=setmetatable({buff=after.buff,owner=after.owner},{__mode="v"})}
        local counts=scope.r.prayer_apply_counts56 or {}
        counts[status]=(counts[status] or 0)+1
        scope.r.prayer_apply_counts56=counts
    end
    mod:hook("PlayerUnitBuffExtension","_check_max_stacks_cap",function(func,ext,template,t,...)
        local scope=state.prayer_apply56
        if not scope or scope.ext~=ext or scope.template~=template or scope.t~=t then
            return func(ext,template,t,...)
        end
        local result=pack6(func(ext,template,t,...))
        guarded(cap_after,scope,ext,template,t,result[1])
        return unpack6(result,1,result.n)
    end)
    mod:hook("PlayerUnitBuffExtension","add_internally_controlled_buff",function(func,ext,name,t,...)
        local previous=state.prayer_apply56
        local scope=not previous and names[name] and guarded(before,ext,name,t,...)
        if not previous and not scope then return func(ext,name,t,...) end
        -- Nested buff operations cannot supply the outer application witness.
        state.prayer_apply56=scope or nil
        local result=pack6(pcall(func,ext,name,t,...))
        state.prayer_apply56=previous
        if not result[1] then error(result[2],0) end
        if scope then guarded(applied,scope) end
        return unpack6(result,2,result.n)
    end)
end
function M.prayer_variant_scope38(mod,context,variant)
    if not context or context.is_server~=true then return end
    local tx=receipt_tx(mod,context.owner_unit and extension(context.owner_unit,"ability_system"))
    local r=tx and tx._sa_settlement19
    if not current(mod,r,tx) or r.kind~="dauntless_prayer" or r.terminal or not r.pending_final
        or r.pending_name~="action_pray" or context.owner_unit~=tx.unit
        or not activation_action(mod,r,tx,r.refs.lane.running_action,true) then return end
    local unit=context.unit
    for i=1,#(r.prayer_recipients35 or {}) do
        local row=r.prayer_recipients35[i]
        if row.refs.unit==unit and row.wanted[variant] then
            local data=extension(unit,"unit_data_system")
            local health=extension(unit,"health_system")
            if not data or data.is_resimulating then return end
            local assist=data:read_component("assisted_state_input")
            local character=data:read_component("character_state")
            local interactee=data:read_component("interactee")
            return {r=r,tx=tx,row=row,unit=unit,data=data,health=health,
                assist_before=assist and assist.force_assist,
                assist_idle53=assist and assist.in_progress==false and assist.success==false
                    and interactee and interactee.interacted_with==false,
                downed_enter53=character and character.state_name=="knocked_down" and character.entered_t or nil}
        end
    end
end
function M.prayer_healing_finish38(mod,matched)
    if not matched or not current(mod,matched.r,matched.tx) or extension(matched.unit,"unit_data_system")~=matched.data then return end
    local assist=matched.data:read_component("assisted_state_input")
    if matched.assist_before==false and assist and assist.force_assist==true then
        matched.row.revive_requested38=true;matched.r.prayer_revive_request38=true
    end
end
function M.prayer_heal_after38(mod,matched,health,actual)
    if not matched or not current(mod,matched.r,matched.tx) or extension(matched.unit,"health_system")~=health
        or not finite(actual) or actual<0 then return end
    local row,r=matched.row,matched.r
    row.heal_count38=(row.heal_count38 or 0)+1;row.heal_actual38=(row.heal_actual38 or 0)+actual
    r.prayer_heal_count38=(r.prayer_heal_count38 or 0)+1
    r.prayer_heal_actual38=(r.prayer_heal_actual38 or 0)+actual
end
function M.prayer_empowering_after38(mod,matched,unit,template,index,count)
    if not matched or matched.dispatched55 or not current(mod,matched.r,matched.tx) or unit~=matched.unit
        or extension(unit,"unit_data_system")~=matched.data or not template
        or template~=require("scripts/settings/damage/explosion_templates").dauntless_generic_explosion
        or not finite(index) or not finite(count) or count<0 then return end
    local row,r=matched.row,matched.r
    row.empowering_explosion38=true
    r.prayer_empowering_dispatch38=(r.prayer_empowering_dispatch38 or 0)+1
    -- Native queue index/contact count is dispatch evidence, not damage or kills.
    row.empowering_queue_index38=index;row.empowering_candidate_count38=count
    matched.dispatched55=true
    return true
end
local function empowering_context55(mod,context,template,member)
    local matched=M.prayer_variant_scope38(mod,context,"dauntless_empowering_prayer")
    local buff=context and context.buff
    if not matched or not buff or context.template~=template or context.buff_extension~=extension(matched.unit,"buff_system")
        or buff:template_context()~=context or buff:owner_unit()~=matched.tx.unit
        or not finite(buff:instance_id()) or not finite(buff:start_time()) then return end
    matched.member55=member;matched.buff_index55=buff:instance_id();matched.buff_start55=buff:start_time()
    return matched
end
function M.install_prayer_empowering38(mod,templates,state)
    local template=templates.dauntless_empowering_prayer
    if not template or type(template.start_func)~="function" or type(template.refresh_func)~="function" then return end
    for _,member in ipairs({"start_func","refresh_func"}) do
        local which=member
        mod:hook(template,which,function(func,data,context,...)
            local previous=state.prayer_empowering38
            state.prayer_empowering38=guarded(empowering_context55,mod,context,template,which)
            local result=pack6(pcall(func,data,context,...))
            state.prayer_empowering38=previous
            if not result[1] then error(result[2],0) end
            return unpack6(result,2,result.n)
        end)
    end
end
-- OFFLINE51: read-only passive interval witness, never a Prayer/Holy/Syringe
-- receipt. Local/husk eligibility is not proof of actual server healing.
local function passive_current51(mod,s)
    if not s or mod._active~=true or not ALIVE or not ALIVE[s.unit]
        or extension(s.unit,'unit_data_system')~=s.data or s.data.is_resimulating
        or extension(s.unit,'health_system')~=s.health or extension(s.unit,'ability_system')~=s.ability
        or mod.smart_time~=s.clock or s.clock:generation()~=s.epoch
        or s.clock:simulation_generation()~=s.simulation then return false end
    return mod._sa_current_owner18(s.unit)==s.player
end
local function passive_scope51(mod,data,context,settings,heal_type)
    local unit=context and context.unit
    if not unit or not ALIVE or not ALIVE[unit] or not data or not settings or not heal_type
        or type(context.is_server)~='boolean' or not mod.smart_time then return end
    local player=mod._sa_current_owner18(unit)
    local ud=extension(unit,'unit_data_system')
    local health=extension(unit,'health_system')
    local ability=extension(unit,'ability_system')
    if not player or not ud or ud.is_resimulating or not health or not ability
        or data.health_extension~=health or data.ability_extension~=ability
        or type(health.can_heal_some_amount)~='function' or type(health.max_wounds)~='function'
        or not finite(settings.corruption_heal_per_wound) or settings.corruption_heal_per_wound<=0
        or not finite(data.ability_resource_cost_per_heal) or data.ability_resource_cost_per_heal<0 then return end
    local wounds=health:max_wounds()
    if not finite(wounds) or wounds<=0 then return end
    local amount=settings.corruption_heal_per_wound*wounds
    if not finite(amount) then return end
    local eligible=health:can_heal_some_amount(amount,heal_type,true)
    local affordable,cost=ability:has_enough_ability_resource('combat_ability',data.ability_resource_cost_per_heal)
    local clock=mod.smart_time
    if type(eligible)~='boolean' or type(affordable)~='boolean' or not finite(cost) or cost<0 then return end
    return {unit=unit,player=player,data=ud,health=health,ability=ability,clock=clock,
        epoch=clock:generation(),simulation=clock:simulation_generation(),server=context.is_server,
        eligible=eligible,affordable=affordable,raw_cost=data.ability_resource_cost_per_heal,target_cost=cost,amount=amount}
end
local function passive_record51(mod,s)
    if not passive_current51(mod,s) then return end
    local stats=mod._sa_stats
    if type(stats)~='table' then return end
    local function add(key,n) stats['passive51_'..key]=(stats['passive51_'..key] or 0)+(n or 1) end
    add('intervals')
    if s.eligible then add('eligible') end
    if s.affordable then add('funded') end
    if s.payment~=nil then add('payments');add('debit',s.payment) end
    if s.server and s.heal~=nil then add('host_heal_callbacks');add('host_heal',s.heal) end
    if s.payment~=nil and (not s.server or s.heal==nil) then add('unobserved_heal') end
end
function M.install_prayer_healing38(mod,templates,state)
    local template=templates.dauntless_ability_prayer_healing
    local passive=templates.dauntless_passive_corruption_heal_on_interval
    local damage_settings=require("scripts/settings/damage/damage_settings")
    local heal_type=damage_settings.heal_types.buff
    local corruption_type=damage_settings.heal_types.buff_corruption_healing
    local scope,passive_scope
    if template and type(template.start_func)=="function" and type(template.refresh_func)=="function" then
        for _,member in ipairs({"start_func","refresh_func"}) do
            mod:hook(template,member,function(func,data,context,...)
                local previous=scope
                scope=guarded(M.prayer_variant_scope38,mod,context,"dauntless_ability_prayer_healing")
                local matched=scope
                local result=pack6(pcall(func,data,context,...))
                scope=previous
                if not result[1] then error(result[2],0) end
                guarded(M.prayer_healing_finish38,mod,matched)
                if matched then guarded(state.revive_begin53,matched) end
                return unpack6(result,2,result.n)
            end)
        end
    end
    if passive and type(passive.interval_func)=='function' then
        local settings=require('scripts/settings/talent/talent_settings').dauntless.dauntless_passive_corruption_heal_on_interval
        mod:hook(passive,'interval_func',function(func,data,context,...)
            local previous=passive_scope
            local matched=guarded(passive_scope51,mod,data,context,settings,corruption_type)
            passive_scope=matched
            -- Always retire the transient scope, even if the native callback
            -- fails. Rethrow the original error; never suppress native failure.
            local result=pack6(pcall(func,data,context,...))
            passive_scope=previous
            if not result[1] then error(result[2],0) end
            if matched then guarded(passive_record51,mod,matched) end
            return unpack6(result,2,result.n)
        end)
        mod:hook('PlayerUnitAbilityExtension','consume_ability_resource',function(func,ability,pool,amount,...)
            local matched=passive_scope
            if not matched or matched.in_payment or matched.payment_seen or ability~=matched.ability
                or pool~='combat_ability' or amount~=matched.raw_cost or (...)==true
                or not matched.eligible or not matched.affordable
                or not guarded(passive_current51,mod,matched) then return func(ability,pool,amount,...) end
            matched.in_payment=true
            local result=pack6(func(ability,pool,amount,...))
            matched.in_payment=false;matched.payment_seen=true
            if guarded(passive_current51,mod,matched) and result.n==3 and finite(result[1])
                and finite(result[2]) and finite(result[3]) and result[2]>=0 and result[3]>=0
                and math.abs(result[1]-matched.target_cost)<.000001 and result[2]<=result[1]+.000001 then
                matched.payment=result[2]
            end
            return unpack6(result,1,result.n)
        end)
    end
    mod:hook("PlayerUnitHealthExtension","add_heal",function(func,health,amount,kind,...)
        local matched=scope
        local passive_matched=passive_scope
        local prayer=matched and health==matched.health and kind==heal_type and current(mod,matched.r,matched.tx)
        local observe_passive=passive_matched and not passive_matched.in_payment and not passive_matched.in_heal
            and passive_matched.payment_seen and not passive_matched.heal_seen and passive_matched.server
            and health==passive_matched.health and amount==passive_matched.amount and kind==corruption_type
            and (...)==true and guarded(passive_current51,mod,passive_matched)
        if not prayer and not observe_passive then return func(health,amount,kind,...) end
        if observe_passive then passive_matched.in_heal=true end
        -- Forward the trailing wound clamp verbatim; preserve all return values.
        local result=pack6(func(health,amount,kind,...))
        if prayer then guarded(M.prayer_heal_after38,mod,matched,health,result[1]) end
        if observe_passive then
            passive_matched.in_heal=false;passive_matched.heal_seen=true
            if guarded(passive_current51,mod,passive_matched) and finite(result[1]) and result[1]>=0 then
                passive_matched.heal=result[1]
            end
        end
        return unpack6(result,1,result.n)
    end)
end
-- OFFLINE44: observe a later native Holy Prayer proc only on an exact
-- recipient buff previously witnessed during our own cast. Do not keep the
-- activation transaction alive or infer a damage/kill/Penance result.
-- Capture only immediately after the matching native start call. Later
-- manual attacks can change the input epoch without replacing an already
-- committed buff; session, owner, simulation and exact instance/start
-- remain the lifetime authority. A later refresh cannot renew this witness.
function M.prayer_count44(mod,key)
    local stats=mod._sa_stats
    if type(stats)=="table" then
        local k="prayer44_"..key
        stats[k]=(stats[k] or 0)+1
    end
end
local function prayer_buff_live53(mod,map,name,buff,rec)
    local refs=rec and rec.refs
    local clock=mod.smart_time
    if not refs or not refs.owner or not refs.player or not refs.recipient or not refs.ext
        or not refs.data or not refs.session or not refs.extensions or not clock
        or map[buff]~=rec
        or rec.clock~=clock:generation() or rec.simulation~=clock:simulation_generation()
        or not Managers.state or Managers.state.game_session~=refs.session
        or Managers.state.extension~=refs.extensions then return false end
    local player=mod._sa_current_owner18(refs.owner)
    if player~=refs.player or map[buff]~=rec
        or extension(refs.recipient,"buff_system")~=refs.ext
        or extension(refs.recipient,"unit_data_system")~=refs.data
        or refs.data.is_resimulating or refs.ext._is_server~=true
        or type(refs.ext._buffs_by_index)~="table" or refs.ext._buffs_by_index[rec.index]~=buff
        or buff:template_name()~=name or buff:owner_unit()~=refs.owner
        or buff:start_time()~=rec.start then return false end
    return true
end
function M.prayer_holy_live44(mod,state,buff,rec)
    return prayer_buff_live53(mod,state.prayer_holy44,"dauntless_prayer_holy",buff,rec)
end
-- Exact native protection instance; same cast/recipient ownership as Holy.
-- Aggregate a native event, not hypothetical prevented damage or Penance progress.
local function remember_protection53(mod,state,r,tx)
    if not current(mod,r,tx) or r.kind~="dauntless_prayer" or not r.local_activation
        or not finite(r.started) or not r.prayer_recipients35 or tx._sa144_txid==nil then return end
    local world=Managers.state
    local player=mod._sa_current_owner18(tx.unit)
    if not player or not world or not world.game_session or not world.extension then return end
    local map=state.prayer_protection53
    for _,row in ipairs(r.prayer_recipients35) do
        local observed=row.observed and row.observed.dauntless_prayer
        local recipient,ext=row.refs.unit,row.refs.extension
        local data=recipient and extension(recipient,"unit_data_system")
        local buff=observed and observed.start==r.started and recipient and ext and ext._is_server==true and data
            and not data.is_resimulating and extension(recipient,"buff_system")==ext
            and type(ext._buffs_by_index)=="table" and ext._buffs_by_index[observed.index]
        if not row.self and buff and buff:template_name()=="dauntless_prayer"
            and buff:owner_unit()==tx.unit and buff:start_time()==observed.start then
            local old=map[buff]
            if not old or old.serial~=tx._sa144_txid or old.start~=observed.start then
                local count=0
                for key,record in pairs(map) do
                    if record.refs.recipient==recipient or not prayer_buff_live53(mod,map,"dauntless_prayer",key,record) then
                        map[key]=nil
                    else count=count+1 end
                end
                if count<8 and state.prayer_protection53==map then
                    map[buff]={serial=tx._sa144_txid,index=observed.index,start=observed.start,
                        clock=tx.clock_generation24,simulation=tx.simulation_generation24,
                        refs=setmetatable({owner=tx.unit,player=player,recipient=recipient,ext=ext,data=data,
                            session=world.game_session,extensions=world.extension},{__mode="v"})}
                    M.prayer_count44(mod,"protection_owned53")
                end
            end
        end
    end
end
local function protection_scope53(mod,state,params,data,context,t)
    local buff=context and context.buff
    local rec=buff and state.prayer_protection53[buff]
    if not rec then return end
    if not prayer_buff_live53(mod,state.prayer_protection53,"dauntless_prayer",buff,rec)
        or not finite(t) or t<rec.start or context~=buff:template_context()
        or data~=buff:template_data() or context.is_server~=true
        or context.unit~=rec.refs.recipient or context.owner_unit~=rec.refs.owner
        or context.owner_player~=rec.refs.player or context.player==context.owner_player
        or context.buff_extension~=rec.refs.ext then
        state.prayer_protection53[buff]=nil;return
    end
    if not params or params.attacked_unit~=rec.refs.recipient then return end
    return {buff=buff,rec=rec,event_count=0}
end
function M.remember_prayer_holy44(mod,state,r,tx)
    if not current(mod,r,tx) or r.kind~="dauntless_prayer" or not r.local_activation
        or not finite(r.started) or not r.prayer_recipients35 then return end
    local world=Managers.state
    local clock=mod.smart_time
    local player=mod._sa_current_owner18(tx.unit)
    if not player or not world or not world.game_session or not world.extension or not clock
        or not current(mod,r,tx) or tx._sa144_txid==nil then return end
    local map=state.prayer_holy44
    for i=1,#r.prayer_recipients35 do
        local row=r.prayer_recipients35[i]
        local observed=row.observed and row.observed.dauntless_prayer_holy
        local recipient,ext=row.refs.unit,row.refs.extension
        local data=recipient and extension(recipient,"unit_data_system")
        local buff=observed and observed.start==r.started and recipient and ext and ext._is_server==true and data
            and not data.is_resimulating and extension(recipient,"buff_system")==ext
            and type(ext._buffs_by_index)=="table" and ext._buffs_by_index[observed.index]
        if buff and buff:template_name()=="dauntless_prayer_holy" and buff:owner_unit()==tx.unit
            and buff:start_time()==observed.start then
            local old=map[buff]
            if not old or old.serial~=tx._sa144_txid or old.start~=observed.start then
                local count=0
                for key,record in pairs(map) do
                    if not record.refs.recipient or record.refs.recipient==recipient then map[key]=nil
                    else count=count+1 end
                end
                if count<8 and state.prayer_holy44==map then
                    map[buff]={serial=tx._sa144_txid,index=observed.index,start=observed.start,
                        epoch=tx.input_epoch24,clock=tx.clock_generation24,simulation=tx.simulation_generation24,
                        refs=setmetatable({owner=tx.unit,player=player,recipient=recipient,ext=ext,data=data,
                            session=world.game_session,extensions=world.extension},{__mode="v"})}
                    M.prayer_count44(mod,"owned_recipient_buff")
                end
            end
        end
    end
end
function M.holy_dot_snapshot44(ext)
    if not ext or ext._is_server~=true or type(ext._stacking_buffs)~="table" then return nil end
    local buff=ext._stacking_buffs.holy
    if not buff then return {empty=true} end
    local count,start=buff:stack_count(),buff:start_time()
    if buff:template_name()~="holy" or not finite(count) or count<1 or count%1~=0
        or not finite(start) then return nil end
    return {buff=buff,count=count,start=start,owner=buff:owner_unit()}
end
function M.prayer_holy_before44(mod,state,params,data,context,t)
    if not context or context.is_server~=true or not context.buff or not finite(t) then return end
    local buff=context.buff
    local rec=state.prayer_holy44[buff]
    if not rec then return end
    if not M.prayer_holy_live44(mod,state,buff,rec) or context~=buff:template_context()
        or data~=buff:template_data() or context.owner_unit~=rec.refs.owner
        or context.unit~=rec.refs.recipient or context.buff_extension~=rec.refs.ext then
        if state.prayer_holy44[buff]==rec then state.prayer_holy44[buff]=nil end
        M.prayer_count44(mod,"retired_or_foreign");return
    end
    local target=params and params.attacked_unit
    if not target or not HEALTH_ALIVE[target] then return end
    local target_ext=extension(target,"buff_system")
    local before=M.holy_dot_snapshot44(target_ext)
    if not before then M.prayer_count44(mod,"target_unknown");return end
    return {rec=rec,buff=buff,target=target,ext=target_ext,before=before,t=t}
end
function M.prayer_holy_after44(mod,state,scope)
    if not scope then return end
    M.prayer_count44(mod,"native_proc_return")
    if not M.prayer_holy_live44(mod,state,scope.buff,scope.rec)
        or extension(scope.target,"buff_system")~=scope.ext then
        M.prayer_count44(mod,"target_unknown");return
    end
    local before,after=scope.before,M.holy_dot_snapshot44(scope.ext)
    if not after or after.empty then M.prayer_count44(mod,"target_unknown");return end
    -- Native proc_func applies 'holy' with owner_unit=recipient, not caster.
    -- Native stack cap can refresh an existing foreign-owned instance. Never
    -- interpret that instance as a local owner's damage or successful kill.
    if after.owner~=scope.rec.refs.recipient then
        M.prayer_count44(mod,"foreign_dot_owner");return
    end
    if before.empty and after.start==scope.t then
        M.prayer_count44(mod,"recipient_dot_created")
    elseif before.buff==after.buff and before.owner==after.owner then
        if after.count>before.count then M.prayer_count44(mod,"recipient_stack_increased")
        elseif after.count==before.count and after.start>before.start and after.start==scope.t then
            M.prayer_count44(mod,"recipient_dot_refreshed")
        else M.prayer_count44(mod,"no_observed_change") end
    else M.prayer_count44(mod,"target_unknown") end
end
function M.install_prayer_holy44(mod,templates,state)
    local template=templates.dauntless_prayer_holy
    if not template or template.class_name~="server_only_proc_buff" or type(template.proc_func)~="function" then return end
    mod:hook(template,"proc_func",function(func,params,data,context,t,...)
        local scope=guarded(M.prayer_holy_before44,mod,state,params,data,context,t)
        local result=pack6(func(params,data,context,t,...))
        if scope then guarded(M.prayer_holy_after44,mod,state,scope) end
        return unpack6(result,1,result.n)
    end)
end
local function selected_buff_names(r,o,action)
    local selected=o.selected
    local tweak=selected.ability_template_tweak_data or {}
    local name=tweak.buff_to_add
    if tweak.charge_based_buffs_to_add then name=tweak.charge_based_buffs_to_add[action and action._ability_cost_at_start] end
    if r.kind=="cryptic_chordclaw_activation" then return "cryptic_chordclaw" end
    if r.kind=="dauntless_prayer" then return "dauntless_prayer" end
    return name
end
local function buff_snapshot(r,o,action,baseline)
    if r.kind=="dauntless_prayer" and not baseline then return end
    local buff=o.ability._buff_extension
    if not buff or buff~=extension(o.player.player_unit,"buff_system") then return end
    local name=selected_buff_names(r,o,action)
    local veteran=o.selected.ability_group
    local charge_names=baseline and (o.selected.ability_template_tweak_data or {}).charge_based_buffs_to_add
    local function matches(n)
        if charge_names then
            for _,candidate in pairs(charge_names) do if n==candidate then return true end end
        end
        return n==name or veteran=="volley_fire_stance" and
            (n=="veteran_combat_ability_stance_master" or n=="veteran_combat_ability_stance_master_increased_duration")
            or veteran=="veteran_stealth" and n=="veteran_invisibility"
    end
    local found,count=nil,0
    for index,instance in pairs(buff._buffs_by_index or {}) do
        local n=instance:template_name()
        if matches(n) and (r.kind~="dauntless_prayer" or instance:owner_unit()==o.player.player_unit) then
            count=count+1
            if count>16 then return end
            local start=instance:start_time()
            if baseline then
                r.buff_before[index]=start
            elseif finite(start) and start>=r.started-.000001 and (r.buff_before[index]==nil
                or r.kind=="dauntless_prayer" and finite(r.buff_before[index]) and start>r.buff_before[index]) then
                if found then return end
                found={kind="buff",name=n,index=index,start=start,duration=instance:duration()}
            end
        end
    end
    if baseline then r.buff_baseline_known=true
    elseif r.buff_baseline_known and found and not r.effect_instance then r.effect_instance=found end
end
local function activation_started(mod,r,tx)
    if not current(mod,r,tx) or r.terminal then return end
    local o=activation_action(mod,r,tx,r.refs.lane.running_action,true)
    if not o then r.rejected=true;return end
    r.last_name=r.pending_name;r.last_context=r.pending_context;r.last_start=r.pending_start
    r.last_final=r.pending_final
    r.pending_name=nil;r.pending_context=nil;r.pending_start=nil;r.pending_final=nil
    if r.kind=="cryptic_chordclaw_activation" and r.activation_chain_terminal then
        local action=o.lane.running_action
        local name=r.last_name
        if action._action_settings.kind=="sweep" and (name=="action_heavy_sticky_attack_1"
            or name=="action_horizontal_attack_1" or name=="action_stab_1"
            or name=="action_stab_2" or name=="action_stab_3") then
            r.powered_count=(r.powered_count or 0)+1
            r.powered_name=name;r.powered_context=r.last_context;r.powered_start=r.last_start
            r.powered_started=true
        end
        if name=="action_unwield_to_previous" or name=="action_lunge_aim_cancel" then
            r.return_started=name=="action_unwield_to_previous"
            if name=="action_lunge_aim_cancel" then r.cancel_started=true end
            -- The return/cancel action is not itself a terminal receipt.
        end
    end
    if r.last_final then
        r.started=r.last_start;r.action_context=r.last_context
        local action=o.lane.running_action
        r.refs.action=action
        r.local_activation=true
        local end_t=o.read.end_t
        if o.read.is_infinite_duration~=true and finite(end_t) and end_t>=r.started then r.native_end_fixed=end_t end
        if r.ability_id=="cryptic_force_field" and action._is_server==true and action._shield_unit
            and finite(action._shield_game_object_id) then
            r.effect_instance={kind="personal_force_field",index=action._shield_game_object_id,
                token=tostring(action._shield_unit),start=r.started}
        end
        if r.kind=="ordinary" or r.kind=="cryptic_chordclaw_activation" or r.kind=="dauntless_prayer" then
            buff_snapshot(r,o,action,false)
            if r.kind=="dauntless_prayer" then M.prayer_effect_snapshot35(r,o,nil,tx.unit,false) end
        end
    end
end
local function activation_cost_before(mod,ability,slot,override,multiplier)
    local tx=receipt_tx(mod,ability)
    local r=tx and tx._sa_settlement19
    if not r or not r.activation19 or r.terminal or r.cost_inflight or ability~=r.refs.ability
        or slot~=tx.def.slot then return end
    local action=r.refs.lane.running_action
    local pending=r.pending_final==true and r.pending_name==r.refs.read.current_action_name
    if not pending and not (r.last_final and (r.finishing or r.cost_scope==true)) then return end
    local o=activation_action(mod,r,tx,action,pending)
    if not o or action._ability_type~=slot then return end
    r.cost_inflight=true
    r.cost_expected=expected_cost(ability,slot,override,multiplier)
    r.cost_free_expected37=expected_cost(ability,slot,override,multiplier,true)
    r.cost_charges_before=ability:remaining_ability_charges(tx.pool)
    r.cost_resource_before=ability:remaining_ability_resource(tx.pool)
    r.cost_free_before=ability._buff_extension and ability._buff_extension:has_keyword("free_ability_use")==true
    return r,tx
end
local function activation_cost_after(mod,r,tx,ability,target,actual,native_remaining)
    if not r then return end
    r.cost_inflight=nil
    if not current(mod,r,tx) then return end
    ability_after(mod,r,tx,ability,target,actual,native_remaining)
    local selected=ability._equipped_abilities and ability._equipped_abilities[tx.def.slot]
    if selected and not r.quick and selected.usage_cost_type~="resource" and not r.ability_paid
        and r.cost_expected==0 and target==0 and actual==0
        and finite(r.cost_charges_before) and finite(r.cost_resource_before)
        and ability:remaining_ability_charges(tx.pool)==r.cost_charges_before
        and ability:remaining_ability_resource(tx.pool)==r.cost_resource_before then
        r.ability_paid=true;r.ability_free=true;r.payment="ABILITY_NATIVE_EXACT_ZERO_COST"
    end
end
-- ActionActivateForceShield can debit the COMBAT capacitance pool instead
-- of its grenade pool. The selected native cost and actual callback are
-- the witnesses; the wrapper's constant return 1,1 is not a debit receipt.
local function capacitance_before(mod,ability,slot,amount)
    local tx=receipt_tx(mod,ability)
    local r=tx and tx._sa_settlement19
    if not r or not r.activation19 or r.terminal or r.rejected or r.cost_inflight
        or r.ability_id~="cryptic_force_field" or r.pending_final~=true or slot~="combat_ability"
        or ability~=r.refs.ability or not finite(amount) or amount<=0 then return end
    local action=r.refs.lane.running_action
    local o=activation_action(mod,r,tx,action,true)
    if not o or action._action_settings.kind~="activate_force_shield"
        or action._capacitance_cost_when_empty~=amount
        or ability:remaining_ability_charges(tx.def.slot)>0 then return end
    local pool=ability:get_target_ability_resource_pool(slot)
    local balance=pool and ability:remaining_ability_resource(pool)
    if not finite(balance) or balance<=0 then return end
    return r,tx,{pool=pool,balance=balance,cost=amount}
end
local function capacitance_after(mod,r,tx,scope,ability,target,actual)
    if not current(mod,r,tx) or not scope or ability~=r.refs.ability
        or ability:get_target_ability_resource_pool("combat_ability")~=scope.pool then return end
    local balance=ability:remaining_ability_resource(scope.pool)
    if finite(target) and target==scope.cost and finite(actual) and actual>=0
        and finite(balance) and balance<scope.balance then
        r.ability_paid=true;r.ability_free=false;r.payment="FORCE_FIELD_NATIVE_CAPACITANCE_DEBIT"
        r.payment_pool=scope.pool;r.payment_resource_debit=scope.balance-balance
    end
end
local function activation_finish_before(mod,handler,lane,reason,t,next_params)
    local tx=receipt_tx(mod,handler)
    local r=tx and tx._sa_settlement19
    if not r or not r.activation19 or r.terminal or handler~=r.refs.handler or lane~=r.refs.lane then return end
    if not activation_action(mod,r,tx,lane.running_action,false) then return end
    if not r.last_final then
        if (tx.def.faith_action or r.kind=="use_syringe" or r.kind=="dauntless_prayer") and r.last_name=="action_wield" and reason=="action_complete" then
            r.finishing_wield=true;return r,tx
        end
        if r.kind=="cryptic_chordclaw_activation" and r.activation_chain_terminal then
            r.finishing_chain=true
            if r.powered_context==r.last_context then
                local action=lane.running_action
                -- Native ActionSweep owns these counters. Contacts are local
                -- observations, not proof of damage or server-side kills.
                r.finishing_powered=true
                r.finishing_hits=finite(action._num_hit_enemies) and action._num_hit_enemies or nil
                r.finishing_kills=finite(action._num_killed_enemies) and action._num_killed_enemies or nil
                r.finishing_host=action._is_server==true
            end
            return r,tx
        end
        if reason~="new_interrupting_action" or not r.pending_name then
            if r.kind=="dauntless_prayer" and r.last_name=="action_wield" and not r.started then
                r.finishing_precast38=true;return r,tx
            end
            r.rejected=true
        end
        return
    end
    r.finishing=true
    local action=lane.running_action
    if r.kind=="dauntless_whip" and action._is_server==true then
        r.whip_shout143=action._shout_performed==true
        r.whip_hits143=action._num_hits
    end
    if r.kind=="zealot_channel" then
        r.channel_ticks=finite(action._num_ticks) and action._num_ticks or 0
        r.host_channel=action._is_server==true and r.host_tick==true
    end
    return r,tx
end
local function activation_finish_after(mod,r,tx,reason,t)
    if not r then return end
    local finishing_wield,finishing_chain=r.finishing_wield,r.finishing_chain
    local finishing_powered=r.finishing_powered
    local finishing_precast=r.finishing_precast38
    r.finishing_precast38=nil
    local hits,kills,host=r.finishing_hits,r.finishing_kills,r.finishing_host
    r.finishing=nil;r.finishing_wield=nil;r.finishing_chain=nil;r.finishing_powered=nil
    r.finishing_hits=nil;r.finishing_kills=nil;r.finishing_host=nil
    if not current(mod,r,tx) or not finite(t) then return end
    if finishing_wield then
        r.wield_finished=reason=="action_complete"
        return
    end
    if finishing_precast and finite(r.last_start) and t>=r.last_start then
        r.precast_cancel38=true;r.terminal=true;r.terminal_fixed=t
        r.terminal_reason=tostring(reason);r.native_running=false
        return
    end
    if not r.started or t<r.started then return end
    if finishing_chain then
        if finishing_powered then
            r.powered_terminal_reason=tostring(reason)
            r.powered_terminal_fixed=t
            r.powered_terminal_count=(r.powered_terminal_count or 0)+1
            if finite(hits) then r.powered_native_contacts=(r.powered_native_contacts or 0)+hits end
            if host and finite(kills) then r.powered_host_kills=(r.powered_host_kills or 0)+kills end
        end
        if reason=="new_interrupting_action" and r.pending_name then return end
        r.terminal=true;r.terminal_reason=tostring(reason);r.terminal_fixed=t
        r.native_running=false;return
    end
    if (r.kind=="ordinary" or r.kind=="dauntless_prayer") and not r.effect_instance then
        buff_snapshot(r,r.refs,r.refs.action,false)
    end
    if r.kind=="dauntless_prayer" then M.prayer_effect_snapshot35(r,r.refs,nil,tx.unit,false) end
    -- Keep the exact primer receipt while the native powered chain proceeds.
    local successor=r.pending_name
    r.activation_chain_terminal=r.kind=="cryptic_chordclaw_activation"
        and reason=="new_interrupting_action" and (successor=="action_lunge_start_from_instant"
            or successor=="action_lunge_attack_start_from_instant" or successor=="action_lunge_start_from_charge"
            or successor=="action_lunge_attack_start_from_charge")
    if r.activation_chain_terminal then
        r.primer_terminal_fixed=t;r.primer_terminal_reason=reason
        return
    end
    r.terminal=true;r.terminal_reason=tostring(reason);r.terminal_fixed=t
    r.native_running=false
    if r.quick then
        local inv=r.refs.data:read_component("inventory")
        if inv and inv.wielded_slot==r.slot and r.refs.weapon._weapons[r.slot]==r.refs.equipped then
            r.quick_terminal49="NATIVE_CURRENT_WEAPON_RETAINED"
        elseif reason=="unwield" or reason=="new_interrupting_action" then
            r.quick_terminal49="NATIVE_HANDOFF_NO_RESTORE"
        end
    end
end

function M.awaiting_return38(r,tx)
    if not r or not tx or not r.terminal or r.rejected or r.return_terminal13
        or (r.ability_id~="dauntless_prayer" and r.kind~="throw_grenade") then return false end
    local previous=r.prayer_previous_slot35 or r.throw_previous_slot48
    local weapon=r.refs.prayer_previous_weapon35 or r.refs.throw_previous_weapon48
    local data,we=r.refs.data,r.refs.weapon
    if not previous or not weapon or not data or not we or not we._weapons
        or we._weapons[previous]~=weapon then return false end
    local inv=data:read_component("inventory")
    -- A different equipped item or manual third-slot takeover is not our return.
    return inv and inv.wielded_slot==(tx.native_slot24 or "slot_"..tx.def.slot)
end
function M.lifecycle_settled38(r)
    if not r or r.rejected or not r.started or not r.terminal
        or r.return_terminal13~="NATIVE_PREVIOUS_SLOT_WIELDED" then return false end
    if r.ability_id=="dauntless_prayer" then return r.local_activation==true end
    if r.kind=="throw_grenade" then return r.throw_dispatch==true end
    return false
end
-- A native paid return releases a retry gap; it is not proof of any
-- damage, heal, revive or extinguish result.
function M.paid_return44(r)
    if not r or r.rejected or r.precast_cancel38 or r.ability_paid~=true or r.lifecycle_settled38~=true then return false end
    if r.ability_id=="dauntless_prayer" then
        return r.local_activation==true and (r.terminal_reason=="action_complete"
            or r.terminal_reason=="new_interrupting_action" and r.return_started==true)
    elseif r.ability_id=="dauntless_holy_grenade" then
        return r.throw_dispatch==true and (r.terminal_reason=="action_complete"
            or r.terminal_reason=="new_interrupting_action" and r.return_started==true)
    end
    return false
end
local function completed(r)
    if not r or r.rejected then return false end
    if r.activation19 then
        if not r.ability_paid or not r.local_activation then return false end
        if r.kind=="ordinary" then
            -- Local input settlement is not the lifetime of a selected
            -- buff or field. Exact fresh instance + payment is sufficient
            -- to release the input owner; keep terminal and effect separate.
            if r.effect_instance then return true end
            if r.ability_id=="cryptic_force_field" then return false end
            return r.terminal==true and r.terminal_reason=="action_complete"
        end
        if r.kind=="cryptic_chordclaw_activation" then
            -- Existing input owner is released after the paid primer. Full
            -- powered terminal/contact are separate passive facts.
            return r.activation_chain_terminal==true and r.effect_instance~=nil
        end
        if not r.terminal then return false end
        if r.kind=="spawn_projectile" then
            local emitted=r.projectile_local_dispatch==true or r.projectile_host_dispatch==true
            if not r.quick then
                return emitted and (r.terminal_reason=="action_complete"
                    or r.terminal_reason=="new_interrupting_action" and r.return_started==true)
            end
            return emitted and r.quick_terminal49~=nil
                and (r.terminal_reason=="action_complete" or r.terminal_reason=="new_interrupting_action"
                or r.terminal_reason=="unwield")
        elseif r.kind=="use_syringe" then
            return r.syringe_used==true and (r.terminal_reason=="action_complete" or r.terminal_reason=="unwield"
                or r.terminal_reason=="new_interrupting_action")
        elseif r.kind=="dauntless_whip" then
            -- A paid local swing does not imply server damage, stun or a refund.
            return (r.terminal_reason=="action_complete" or r.terminal_reason=="new_interrupting_action"
                and r.return_started==true) and r.whip_shout143~=false
        elseif r.kind=="place_predicted_unit" then
            return r.local_placement143==true and (r.terminal_reason=="action_complete"
                or r.terminal_reason=="unwield" or r.terminal_reason=="new_interrupting_action" and r.return_started)
        elseif r.kind=="place_deployable" then
            return r.deployment_host==true and (r.terminal_reason=="action_complete"
                or r.terminal_reason=="new_interrupting_action" and r.return_started==true)
        end
        if r.kind=="zealot_channel" then
            return r.terminal_reason=="action_complete" and (r.channel_ticks or 0)>0
        elseif r.kind=="dauntless_prayer" then
            return r.effect_instance~=nil and r.return_terminal13=="NATIVE_PREVIOUS_SLOT_WIELDED"
                and (r.terminal_reason=="action_complete"
                    or r.terminal_reason=="new_interrupting_action" and r.return_started==true)
        end
        return false
    end
    if not r.terminal then return false end
    local native_item_end=r.terminal_reason=="action_complete"
        or r.terminal_reason=="new_interrupting_action" and r.return_started==true
    if r.kind=="damage_target" then
        return r.brain_dispatch==true and r.warp_paid==true and r.terminal_reason=="action_complete"
    elseif r.kind=="chain_lightning" then
        return r.channel_update==true and r.warp_paid==true
            and (r.terminal_reason=="hold_input_released" or r.terminal_reason=="action_complete")
    elseif r.kind=="place_force_field" then
        return r.placement==true and r.ability_paid==true and native_item_end
    elseif r.kind=="throw_grenade" then
        return r.throw_dispatch==true and r.ability_paid==true and native_item_end
            and r.return_terminal13=="NATIVE_PREVIOUS_SLOT_WIELDED"
    elseif r.kind=="shoot_projectile" then
        return r.missile_dispatch==true and r.missile_paid==true and native_item_end
    end
    return false
end
-- Host child lineage survives the parent's input terminal, but does not
-- retain the input transaction, target, camera or native action object.
-- Bounds are observer retention limits, NOT native lifetime or success.
local function child_observer12(mod)
    local state={projectiles=setmetatable({},{__mode="k"}),liquids=setmetatable({},{__mode="k"}),
        deployables=setmetatable({},{__mode="k"}),returns=setmetatable({},{__mode="k"}),
        mine_buffs=setmetatable({},{__mode="k"}),proc_origins=setmetatable({},{__mode="k"}),
        windows={},fire_buffs=setmetatable({},{__mode="k"}),discharge_rows=setmetatable({},{__mode="k"}),
        discharge_serial=0,scope=nil,liquid_scope=nil,prayer_holy44=setmetatable({},{__mode="k"}),
        holy_rows52=setmetatable({},{__mode="k"}),prayer_protection53=setmetatable({},{__mode="k"}),
        prayer_revive53=setmetatable({},{__mode="k"}),holy_cleanse53=setmetatable({},{__mode="k"}),
        empowering_rows55=setmetatable({},{__mode="k"})}
    local function now12()
        return mod.smart_time and mod.smart_time:now("gameplay")
    end
    local function live12(rec)
        local clock=mod.smart_time
        local refs=rec and rec.refs
        local t=now12()
        if not refs or not refs.owner or not refs.player or not refs.session or not refs.spawner
            or not finite(t) or t<rec.created or t>rec.expires or not clock
            or clock:generation()~=rec.clock or clock:simulation_generation()~=rec.simulation
            or not Managers.state or Managers.state.game_session~=refs.session
            or Managers.state.unit_spawner~=refs.spawner then return false end
        local player=mod._sa_current_owner18(refs.owner)
        return player==refs.player
    end
    local function put12(map,key,rec,limit)
        local count=0
        for k,v in pairs(map) do
            if not live12(v) then map[k]=nil else count=count+1 end
        end
        if map[key] or count>=(limit or 16) then return false end
        map[key]=rec;return true
    end
    -- Force-assist request is not a revive. Track the exact native timer and
    -- the subsequent walking exit of the same knocked-down generation.
    function state.revive_begin53(m)
        if not m or not m.assist_idle53 or m.assist_before~=false or not finite(m.downed_enter53)
            or not current(mod,m.r,m.tx) or not m.row.revive_requested38 then return end
        local data=m.data
        local c=data:read_component("character_state")
        local a=data:read_component("assisted_state_input")
        local now=now12();local world=Managers.state
        local duration=require("scripts/settings/character_state/character_state_assist_settings").force_assist_duration
        if not c or c.state_name~="knocked_down" or c.entered_t~=m.downed_enter53
            or not a or a.force_assist~=true or not finite(now) or not finite(duration) or duration<=0
            or not world or not world.game_session or not world.unit_spawner
            or not m.r.refs.player or extension(m.unit,"unit_data_system")~=data then return end
        local rec={serial=m.tx._sa144_txid,created=now,expires=now+duration+3,entered=m.downed_enter53,
            clock=m.tx.clock_generation24,simulation=m.tx.simulation_generation24,
            refs=setmetatable({owner=m.tx.unit,player=m.r.refs.player,session=world.game_session,
                spawner=world.unit_spawner,recipient=m.unit,data=data,assist_component=a},{__mode="v"})}
        if put12(state.prayer_revive53,m.unit,rec,8) then M.prayer_count44(mod,"revive_request_owned53") end
    end
    local function revive_live53(rec,unit)
        local o=rec and rec.refs
        return o and state.prayer_revive53[unit]==rec and live12(rec)
            and unit==o.recipient and extension(unit,"unit_data_system")==o.data and not o.data.is_resimulating
            and o.data:read_component("assisted_state_input")==o.assist_component
    end
    function state.revive_timer_before53(assist)
        local unit=assist and assist._unit
        local rec=unit and state.prayer_revive53[unit]
        if not rec then return end
        if not revive_live53(rec,unit) then state.prayer_revive53[unit]=nil;return end
        local o=rec.refs;local c=o.data:read_component("character_state")
        local i=o.data:read_component("interactee")
        if assist._is_server~=true or not c or c.state_name~="knocked_down" or c.entered_t~=rec.entered
            or assist._interactee_component~=i
            or not assist._assisted_state_input_component
            or assist._assisted_state_input_component.force_assist~=true
            or assist._assisted_state_input_component.success~=false
            or o.assist_component.force_assist~=true or not i or i.interacted_with~=false
            or o.assist_component.success~=false or rec.completed_timer
            or assist._last_interactor_unit~=nil
            or o.assist and o.assist~=assist
            or not finite(assist._force_assist_timer)
            or assist._force_assist_timer~=(rec.last_timer or 0) then state.prayer_revive53[unit]=nil;return end
        o.assist=assist
        rec.timer_before=assist._force_assist_timer
        return rec
    end
    function state.revive_timer_after53(assist,rec,done)
        if not revive_live53(rec,assist._unit) or rec.refs.assist~=assist then return end
        local timer=assist._force_assist_timer
        if done==true and timer==0 and rec.refs.assist_component.force_assist==false then
            rec.completed_timer=true;M.prayer_count44(mod,"revive_native_timer53")
        elseif done==false and finite(timer) and timer>=rec.timer_before
            and rec.refs.assist_component.force_assist==true then
            rec.last_timer=timer
        else
            state.prayer_revive53[assist._unit]=nil
        end
    end
    function state.revive_exit_before53(ks,unit,next_state)
        local rec=unit and state.prayer_revive53[unit]
        if not rec then return end
        if not revive_live53(rec,unit) or ks._is_server~=true or ks._unit_data_extension~=rec.refs.data
            or ks._entered_state_t~=rec.entered or ks._assist~=rec.refs.assist
            or not rec.completed_timer or next_state~="walking" then state.prayer_revive53[unit]=nil;return end
        return rec
    end
    function state.revive_exit_after53(unit,rec)
        if not revive_live53(rec,unit) then return end
        state.prayer_revive53[unit]=nil
        M.prayer_count44(mod,"revive_native_walking_exit53")
    end
    function state.reset()
        state.prayer_holy44=setmetatable({},{__mode="k"})
        state.prayer_protection53=setmetatable({},{__mode="k"});state.protection_scope53=nil
        state.prayer_revive53=setmetatable({},{__mode="k"})
        state.holy_cleanse53=setmetatable({},{__mode="k"});state.cleanse_scope53=nil
        state.projectiles=setmetatable({},{__mode="k"})
        state.liquids=setmetatable({},{__mode="k"})
        state.deployables=setmetatable({},{__mode="k"})
        state.returns=setmetatable({},{__mode="k"})
        state.mine_buffs=setmetatable({},{__mode="k"})
        state.proc_origins=setmetatable({},{__mode="k"})
        state.windows={};state.stance=nil
        state.veteran=nil;state.veteran_shot=nil;state.veteran_attack=nil;state.veteran_damage=nil
        state.claw_attack=nil;state.flash_streak=nil;state.flash_scope=nil;state.flash_until=nil
        state.barrage_pair=nil;state.barrage_scope=nil;state.barrage=nil;state.barrage_update=nil
        state.discharge_rows=setmetatable({},{__mode="k"})
        state.holy_rows52=setmetatable({},{__mode="k"});state.holy_until52=nil
        state.empowering_rows55=setmetatable({},{__mode="k"});state.empowering_until55=nil
        state.prayer_empowering38=nil;state.explosion_attack55=nil
        state.discharge_start=nil;state.discharge_until=nil;state.discharge_proc=nil;state.discharge_cost=nil
        state.missile_until=nil;state.missile_attack=nil
        state.fire_buffs=setmetatable({},{__mode="k"});state.fire_tick=nil
        state.window_throw=nil;state.window_grant=nil;state.window_stop=nil;state.frag_damage=nil
        state.arc_malfunction_effect=nil
        state.scope=nil;state.liquid_scope=nil;state.stat_scope=nil
        state.mine_apply=nil;state.mine_stop=nil
        state.cluster_streak=nil;state.cluster_scope=nil;state.cluster_spawn_scope=nil
        state.arc_until=nil;state.arc_queue=nil;state.arc_effect=nil;state.arc_malfunction=nil
    end
    local function child_record(r,tx,spawner,unit,index,kind,lifetime,effect)
        local session=Managers.state and Managers.state.game_session
        local t=now12()
        if not session or not spawner or Managers.state.unit_spawner~=spawner or not unit
            or not finite(index) or spawner:game_object_id(unit)~=index or spawner:unit(index)~=unit
            or not finite(t) or not finite(tx._sa144_txid) or not finite(lifetime) or lifetime<=0 then return end
        local baseline=tx.penance_progress_before
        if baseline and (baseline.serial~=tx._sa144_txid or baseline.route~=tx.id) then baseline=nil end
        return {parent=r,serial=tx._sa144_txid,route=tx.id,index=index,token=tostring(unit),kind=kind,
            created=t,expires=t+lifetime+5,clock=tx.clock_generation24,simulation=tx.simulation_generation24,
            baseline=baseline,admitted=tx._sa_penance_admitted_at19 or tx.penance_admitted_at,
            refs=setmetatable({owner=tx.unit,player=r.refs.player,session=session,
                spawner=spawner,unit=unit,effect=effect},{__mode="v"})}
    end
    local function child_live(unit)
        local rec=state.deployables[unit]
        if not rec then return end
        local refs=rec.refs
        if not live12(rec) or refs.unit~=unit or refs.spawner:game_object_id(unit)~=rec.index
            or refs.spawner:unit(rec.index)~=unit then
            state.deployables[unit]=nil
            return
        end
        return rec
    end
    local function child_instance(rec)
        return {kind=rec.kind,index=rec.index,token=rec.token,start=rec.created}
    end
    function state.stimm_spawn(scope,spawner,unit,index,settings,placed_on,owner)
        local r,tx=scope.r,scope.tx
        if not current(mod,r,tx) or settings~=scope.settings or placed_on~=scope.placed_on
            or owner~=tx.unit or not unit then return end
        local proximity=extension(unit,"proximity_system")
        if not proximity or proximity._unit~=unit then return end
        local proximity_settings=settings.proximity_init_data
        local rec=child_record(r,tx,spawner,unit,index,"stimm_deployable",proximity_settings.life_time,proximity)
        if rec and put12(state.deployables,unit,rec) then
            r.deployment_host=true
            r.effect_instance=child_instance(rec)
        end
    end
    function state.smoke_spawn(scope,spawner,unit,index,owner,parameters)
        local parent=scope.record
        local settings=scope.settings and scope.settings.spawn_unit
        local holy=parent.route=="dauntless_holy_grenade" and parent.refs.template
            and parent.refs.template.name=="holy_grenade" and scope.projectile==parent.refs.projectile
            and parent.refs.template.damage and parent.refs.template.damage.fuse==scope.settings
        if not settings or settings.unit_template~="smoke_fog" or settings.unit_template_parameters~=parameters
            or (not holy and parent.route~="veteran_smoke_grenade" and parent.kind~="box_cluster_projectile") or not live12(parent)
            or owner~=parent.refs.owner or spawner~=parent.refs.spawner or not unit then return end
        local fog=extension(unit,"smoke_fog_system")
        local t=now12()
        if not fog or fog._unit~=unit or fog._game_object_id~=index or fog._is_server~=true
            or fog.owner_unit~=owner or not finite(fog._max_duration) or fog._max_duration<=0
            or spawner:game_object_id(unit)~=index or spawner:unit(index)~=unit or not finite(t) then return end
        if holy and (not parameters or parameters.smoke_fog_template_name~="holy_grenade_smoke_fog"
            or fog._smoke_fog_template_name~=parameters.smoke_fog_template_name
            or parameters.in_fog_buff_template_name~="dauntless_in_holy_vapor"
            or parameters.leaving_fog_buff_template_name~="dauntless_left_holy_vapor"
            or fog._in_fog_buff_template_name~=parameters.in_fog_buff_template_name
            or fog._leaving_fog_buff_template_name~=parameters.leaving_fog_buff_template_name
            or (fog._sticky_buff_template~=nil and fog._sticky_buff_template~=parameters.sticky_buff_template)
            or type(fog.block_line_of_sight)~="boolean") then return end
        local rec={parent=parent.parent,serial=parent.serial,route=parent.route,index=index,token=tostring(unit),
            kind=holy and "holy_fog" or "smoke_fog",created=t,expires=t+fog._max_duration+5,clock=parent.clock,simulation=parent.simulation,
            root_index=parent.index,root_token=parent.token,root_start=parent.created,
            baseline=parent.baseline,admitted=parent.admitted,
            refs=setmetatable({owner=owner,player=parent.refs.player,session=parent.refs.session,
                spawner=spawner,unit=unit,effect=fog},{__mode="v"})}
        if put12(state.deployables,unit,rec) and holy then
            rec.holy_counts50={enter=0,exit=0,sticky_add=0,leave_add=0,unknown=0}
            rec.holy_los50=fog.block_line_of_sight
            rec.holy_sticky50=fog._sticky_buff_template and fog._sticky_buff_template.name or nil
            M.prayer_count44(mod,"holy_fog_spawn50")
            mod:info("SMARTFG50 holy_fog tx=%s index=%s los=%s sticky=%s outcome=UNKNOWN",
                tostring(rec.serial),tostring(rec.index),tostring(rec.holy_los50),tostring(rec.holy_sticky50))
        end
    end
    -- The exact host child is not a veteran smoke-grenade stat scope.
    -- Observe owned buff instances and native exit, not damage or healing.
    function state.holy_fog_scope50(fog)
        local rec=fog and fog._unit and child_live(fog._unit)
        if rec and rec.kind=="holy_fog" and rec.refs.effect==fog
            and fog._game_object_id==rec.index and fog.owner_unit==rec.refs.owner
            and fog._is_server==true then return rec end
    end
    local function holy_buff_match50(buff,name,owner,target,t)
        if not buff or buff:template_name()~=name or (t and buff:start_time()~=t) then return false end
        local c=buff:template_context()
        return c and c.is_server and c.unit==target and c.owner_unit==owner
    end
    function state.holy_fog_before50(fog,target,t,enter)
        local rec=state.holy_fog_scope50(fog)
        local ext=target and extension(target,"buff_system")
        if not rec or not ext or not finite(t) or type(ext._buffs_by_index)~="table" then return end
        local indices=fog.buff_affected_units[target]
        local idx=indices and indices.local_index
        local old=idx and ext._buffs_by_index[idx]
        local old_owned=holy_buff_match50(old,fog._in_fog_buff_template_name,fog._unit,target)
        local name,owner
        if enter then
            if fog._sticky_buff_template and not fog.sticky_buff_affected_units[target] then
                name=fog._sticky_buff_template.name;owner=fog._unit
            end
        else name=fog._leaving_fog_buff_template_name;owner=target end
        local before={}
        if name then
            for _,buff in pairs(ext._buffs_by_index) do
                if holy_buff_match50(buff,name,owner,target) then before[buff:instance_id()]=buff:start_time() end
            end
        end
        return {rec=rec,ext=ext,idx=idx,old=old_owned and old or nil,name=name,owner=owner,before=before}
    end
    function state.holy_fog_after50(fog,target,t,enter,stamp)
        local rec=stamp.rec
        if state.holy_fog_scope50(fog)~=rec or extension(target,"buff_system")~=stamp.ext then return end
        local ext=stamp.ext
        local counts=rec.holy_counts50
        local indices=fog.buff_affected_units[target]
        local idx=indices and indices.local_index
        if enter then
            local buff=idx and ext._buffs_by_index[idx]
            if holy_buff_match50(buff,fog._in_fog_buff_template_name,fog._unit,target,t)
                and buff~=stamp.old then counts.enter=counts.enter+1
            else counts.unknown=counts.unknown+1 end
        elseif stamp.old and not indices and ext._buffs_by_index[stamp.idx]~=stamp.old then
            counts.exit=counts.exit+1
        else counts.unknown=counts.unknown+1 end
        if stamp.name then
            for index,buff in pairs(ext._buffs_by_index) do
                if holy_buff_match50(buff,stamp.name,stamp.owner,target,t) then
                    local prior=stamp.before[buff:instance_id()]
                    if prior==nil then
                        local key=enter and "sticky_add" or "leave_add"
                        counts[key]=counts[key]+1
                    elseif prior<t then
                        local key=enter and "sticky_refresh53" or "leave_refresh53"
                        counts[key]=(counts[key] or 0)+1
                    end
                    if enter and stamp.name=="dauntless_holy_grenade_corruption_cleanse"
                        and (prior==nil or prior<t) then
                        state.cleanse_bind53(rec,fog,target,ext,index,buff,t)
                    end
                end
            end
        end
    end
    function state.cleanse_bind53(parent,fog,target,ext,index,buff,t)
        local now=now12();local data=extension(target,"unit_data_system")
        local health=extension(target,"health_system")
        local duration=buff:duration()
        if state.holy_fog_scope50(fog)~=parent or not finite(now) or not finite(duration) or duration<=0
            or not data or data.is_resimulating or not health or ext._is_server~=true
            or not holy_buff_match50(buff,"dauntless_holy_grenade_corruption_cleanse",fog._unit,target,t) then return end
        local o=parent.refs
        local old=state.holy_cleanse53[buff]
        if old and old.start==t then return end
        if old then state.holy_cleanse53[buff]=nil end
        local rec={serial=parent.serial,created=now,expires=now+duration+1,start=t,index=index,
            instance=buff:instance_id(),clock=parent.clock,simulation=parent.simulation,
            refs=setmetatable({owner=o.owner,player=o.player,session=o.session,spawner=o.spawner,
                fog=fog._unit,recipient=target,ext=ext,data=data,health=health},{__mode="v"})}
        if put12(state.holy_cleanse53,buff,rec,16) then M.prayer_count44(mod,"holy_cleanse_owned53") end
    end
    local function cleanse_live53(buff,rec)
        local o=rec and rec.refs
        return o and o.fog and o.recipient and o.ext and o.data and o.health and live12(rec)
            and state.holy_cleanse53[buff]==rec and extension(o.recipient,"buff_system")==o.ext
            and extension(o.recipient,"unit_data_system")==o.data and not o.data.is_resimulating
            and extension(o.recipient,"health_system")==o.health and o.ext._is_server==true
            and type(o.ext._buffs_by_index)=="table" and o.ext._buffs_by_index[rec.index]==buff
            and buff:instance_id()==rec.instance and holy_buff_match50(buff,
                "dauntless_holy_grenade_corruption_cleanse",o.fog,o.recipient,rec.start)
    end
    function state.cleanse_before53(data,context,dt)
        local buff=context and context.buff
        local rec=buff and state.holy_cleanse53[buff]
        if not rec then return end
        if not cleanse_live53(buff,rec) or context~=buff:template_context() or data~=buff:template_data()
            or context.is_server~=true or context.buff_extension~=rec.refs.ext
            or data.health_extension~=rec.refs.health or not HEALTH_ALIVE[rec.refs.recipient] then
            state.holy_cleanse53[buff]=nil;return
        end
        local duration=context.template.duration;local total=data.total_corruption_healed
        if not finite(dt) or dt<=0 or not finite(duration) or duration<=0 or not finite(total) or total<0 then return end
        return {buff=buff,rec=rec,amount=total/duration*dt}
    end
    function state.cleanse_reduce_before53(health,amount)
        local scope=state.cleanse_scope53
        if not scope or scope.seen or scope.in_call or health~=scope.rec.refs.health
            or amount~=scope.amount or not cleanse_live53(scope.buff,scope.rec) then return end
        local before=health:permanent_damage_taken()
        if not finite(before) or before<0 then return end
        scope.in_call=true;scope.before=before;return scope
    end
    function state.cleanse_reduce_after53(health,scope)
        scope.in_call=false;scope.seen=true
        if state.cleanse_scope53~=scope or not cleanse_live53(scope.buff,scope.rec) then return end
        local after=health:permanent_damage_taken()
        if not finite(after) or after<0 then return end
        local delta=scope.before-after
        M.prayer_count44(mod,"holy_cleanse_native_ticks53")
        if delta>0 and delta<=scope.amount+.001 then
            M.prayer_count44(mod,"holy_cleanse_positive53")
            local stats=mod._sa_stats
            if stats then stats.prayer44_holy_cleanse_actual53=(stats.prayer44_holy_cleanse_actual53 or 0)+delta end
        elseif delta==0 then M.prayer_count44(mod,"holy_cleanse_no_change53")
        else M.prayer_count44(mod,"holy_cleanse_unknown53") end
    end
    function state.holy_fog_terminal50(rec,reason)
        if not rec or rec.holy_terminal50 then return end
        rec.holy_terminal50=true
        local c=rec.holy_counts50
        M.prayer_count44(mod,"holy_fog_terminal50")
        mod:info("SMARTFG50 holy_fog tx=%s terminal=%s enter=%d exit=%d sticky_add=%d leave_add=%d unknown=%d outcome=UNKNOWN",
            tostring(rec.serial),reason,c.enter,c.exit,c.sticky_add,c.leave_add,c.unknown)
    end
    function state.drone_spawn(r,tx,action,unit)
        if not current(mod,r,tx) or not unit then return end
        local projectile=extension(unit,"projectile_damage_system")
        local template=projectile and projectile._projectile_template
        local deployable=template and template.deployable
        if not projectile or projectile._is_server~=true or projectile._projectile_unit~=unit or not template
            or projectile._owner_unit~=tx.unit or template.name~="area_buff_drone"
            or not deployable or action:_projectile_template()~=template then return end
        local proximity=extension(unit,"proximity_system")
        local relations=proximity and proximity._relation_data
        local allied=relations and relations.allied and relations.allied.logic[1]
        local enemy=relations and relations.enemy and relations.enemy.logic[1]
        local fuse=template.damage.fuse.fuse_time
        if not allied or not enemy or not finite(fuse)
            or not finite(allied._life_time) or not finite(enemy._life_time) then return end
        local spawner=Managers.state and Managers.state.unit_spawner
        local rec=child_record(r,tx,spawner,unit,spawner and spawner:game_object_id(unit),
            "drone_projectile",fuse+math.max(allied._life_time,enemy._life_time),projectile)
        if rec then
            rec.refs.proximity=proximity
            rec.refs.allied=allied
            rec.refs.enemy=enemy
            put12(state.deployables,unit,rec)
        end
    end
    function state.drone_dispatch(r,unit,locomotion,t)
        local rec=child_live(unit)
        if not rec or rec.kind~="drone_projectile" or rec.parent~=r
            or extension(unit,"locomotion_system")~=locomotion then return end
        rec.dispatched=true
        r.projectile_host_dispatch=true
        r.projectile_fixed=t
        r.effect_instance=r.effect_instance or child_instance(rec)
    end
    local function proximity_child(rec)
        if not rec then return end
        local refs=rec.refs
        local unit,proximity,projectile=refs.unit,refs.proximity,refs.effect
        if not proximity or not projectile or proximity._unit~=unit or projectile._projectile_unit~=unit
            or projectile._is_server~=true or projectile._owner_unit~=refs.owner
            or extension(unit,"projectile_damage_system")~=projectile
            or extension(unit,"proximity_system")~=proximity then return end
        return proximity
    end
    function state.proximity_started(manager,unit,job)
        local rec=child_live(unit)
        if not rec or rec.kind~="drone_projectile" and rec.kind~="shock_mine"
            or rec.kind=="drone_projectile" and not rec.dispatched
            or manager~=Managers.state.unit_job or manager._units[unit]~=job or proximity_child(rec)~=job then return end
        local logic=rec.refs.enemy
        if not logic or job._job_logic~=logic or not logic._started or not finite(logic._start_time) then return end
        rec.placed=true
        rec.parent.proximity_job_started14=child_instance(rec)
        mod:info("SMARTFG19 deployable tx=%s kind=%s host_job_started=true",tostring(rec.serial),rec.kind)
    end
    local function running_proximity(logic,kind)
        local rec=child_live(logic._unit)
        if not rec or rec.kind~=kind or not rec.placed or logic._owner_unit_or_nil~=rec.refs.owner
            or not logic._started or not finite(logic._start_time)
            or logic:is_job_completed() or logic:is_job_canceled() then return end
        local proximity=proximity_child(rec)
        local manager=Managers.state.unit_job
        if not proximity or not manager or manager._units[logic._unit]~=proximity
            or proximity._job_logic~=rec.refs.enemy then return end
        if logic==rec.refs.allied then return rec,"allied" end
        if logic==rec.refs.enemy then return rec,"enemy" end
    end
    local function drone_buff_instance(data,index,name,owner,target,t)
        local buff=index and data.buff_extension._buffs_by_index[index]
        if not buff or buff:template_name()~=name or buff:start_time()~=t then return end
        local context=buff:template_context()
        if context.is_server and context.unit==target and context.owner_unit==owner then
            return {index=index,name=name,start=t,id=buff:instance_id()}
        end
    end
    function state.drone_recipient(logic,t,target)
        local rec,relation=running_proximity(logic,"drone_projectile")
        if not rec or not rec.parent.ability_paid then return end
        local data=logic._units_in_proximity[target]
        if not data or not data.buff_extension or data.buff_extension~=extension(target,"buff_system") then return end
        local owner=rec.refs.owner
        local main=drone_buff_instance(data,data.local_index,logic._buff_to_add,owner,target,t)
        local special=drone_buff_instance(data,data.special_rule_index,logic._special_rule_buff,owner,target,t)
        if not main and not special then return end
        rec.recipients=rec.recipients or setmetatable({},{__mode="k"})
        local count=0
        for unit in pairs(rec.recipients) do
            if not ALIVE[unit] then rec.recipients[unit]=nil else count=count+1 end
        end
        if count>=16 and not rec.recipients[target] then return end
        rec.recipients[target]={main=main,special=special,relation=relation}
        local effects=rec.parent.drone_effects14 or {}
        rec.parent.drone_effects14=effects
        if not effects[relation] then
            effects[relation]={instance=child_instance(rec),main=main,special=special,target=tostring(target)}
            mod:info("SMARTFG19 drone tx=%s relation=%s buff=%s",
                tostring(rec.serial),relation,tostring((main or special).name))
        end
    end
    function state.drone_recipient_exit(logic,target,deleted)
        local rec=child_live(logic._unit)
        local recipients=rec and rec.recipients
        local receipt=rec and rec.kind=="drone_projectile" and recipients and recipients[target]
        if not receipt or logic~=rec.refs[receipt.relation] or logic._units_in_proximity[target] then return end
        local buff=not deleted and extension(target,"buff_system")
        if buff then
            for _,instance in pairs({receipt.main,receipt.special}) do
                local actual=buff._buffs_by_index[instance.index]
                if actual and actual:instance_id()==instance.id and actual:start_time()==instance.start then return end
            end
        end
        recipients[target]=nil
        rec.parent.drone_effect_exit14=deleted and "RECIPIENT_DELETED" or "NATIVE_BUFF_REMOVED"
    end
    local mine_objective="adamant_time_enemies_electrocuted_by_shockmine"
    local mine_event="hook_adamant_time_enemy_electrocuted_by_shockmine"
    local cluster_objective="adamant_cluster_of_enemies_killed_with_grenade"
    local cluster_event="hook_adamant_killed_cluster_of_enemies_with_grenade"
    local cluster_projectile={weapon="adamant_grenade",objective=cluster_objective}
    local corruptor_objective="ogryn_2_killed_corruptor_with_grenade_impact"
    local arc_events={
        cryptic_arc_jumps="hook_arc_grenade_chain_lightning_jump_triggered",
        cryptic_enemies_electrocuted="hook_buff",
        cryptic_weapon_malfunction_on_elite_ranged="hook_cryptic_weapon_malfunction_applied_elite_ranged",
    }
    local fire_window={weapon="fire_grenade",objective="zealot_kills_with_fire_grenade",
        component="zealot_kills_with_fire_grenade",event="hook_zealot_engulfed_enemies",
        grant="zealot_flame_grenade_thrown",tracker="zealot_enemies_engulfed_by_flames",counter="engulfed_enemies"}
    local frag_window={weapon="ogryn_grenade_frag",objective="ogryn_grenade_frag_group_of_enemies",
        component="ogryn_grenade_frag_group_of_enemies_killed",event="hook_ogryn_frag_grenade",
        grant="ogryn_frag_grenade_thrown",tracker="ogryn_kills_during_frag_grenade",counter="amount_killed"}
    local window_specs={zealot_fire_grenade=fire_window,ogryn_grenade_frag=frag_window}
    local missile_stat="broker_enemies_killed_by_missile_launcher"
    local missile_objectives={broker_enemies_killed_by_missile_launcher_1=true,broker_enemies_killed_by_missile_launcher_2=true}
    local kill_projectiles={
        veteran_krak_grenade={weapon="krak_grenade",objective="veteran_krak_grenade_kills"},
        ogryn_grenade_friend_rock={weapon="ogryn_grenade_friend_rock",objective="ogryn_grenade_rock_elites_or_specialists"},
        adamant_grenade=cluster_projectile,
        adamant_grenade_improved=cluster_projectile,
        ogryn_grenade_box={weapon="ogryn_grenade_box",objective=corruptor_objective},
        ogryn_grenade_box_cluster={weapon="ogryn_grenade_box_cluster",objective=corruptor_objective},
    }
    function state.mine_spawn(r,tx,spawner,unit,index,projectile)
        local proximity=extension(unit,"proximity_system")
        local enemy=proximity and proximity._relation_data.enemy
        local logic=enemy and enemy.logic[1]
        local fuse=projectile._projectile_template.damage.fuse
        if not logic or logic._buff_to_add~="shock_mine_interval"
            or not finite(logic._life_time) or not fuse or not finite(fuse.fuse_time) then return end
        local rec=child_record(r,tx,spawner,unit,index,"shock_mine",fuse.fuse_time+logic._life_time,projectile)
        if rec then
            rec.refs.proximity=proximity
            rec.refs.enemy=logic
            if put12(state.deployables,unit,rec) then r.effect_instance=child_instance(rec) end
        end
    end
    function state.mine_scope(logic)
        local rec=running_proximity(logic,"shock_mine")
        local before=rec and rec.baseline
        if rec and rec.parent.throw_dispatch and rec.parent.ability_paid and before
            and before.objective==mine_objective and before.component==mine_objective
            and before.slot=="grenade_ability" then return rec end
    end
    function state.mine_buff_added(buff,template,previous,t,owner)
        if not buff then return end
        -- Native refresh/stack can extend or replace the effect provenance.
        -- Retire that instance even if the second application was manual.
        if previous==buff then
            state.mine_buffs[buff]=nil
            return
        end
        local rec=state.mine_apply
        if not rec or rec.refs.owner~=owner or buff:template()~=template or buff:start_time()~=t then return end
        local context=buff:template_context()
        local created=now12()
        local duration=buff:duration()
        if not context.is_server or not context.unit or context.owner_unit~=owner
            or not finite(created) or not finite(duration) or duration<=0 then return end
        put12(state.mine_buffs,buff,{mine=rec,created=created,expires=created+duration+5,
            refs=rec.refs,clock=rec.clock,simulation=rec.simulation,start=t},64)
    end
    function state.mine_buff_stopping(buff)
        local entry=state.mine_buffs[buff]
        if not entry or not live12(entry) or buff:start_time()~=entry.start then return end
        local ctx=buff:template_context()
        if ctx.is_server and ctx.owner_unit==entry.refs.owner
            and buff:template_data().player_applying_buff==entry.refs.player then return entry end
    end
    function state.mine_buff_stopped(buff)
        state.mine_buffs[buff]=nil
    end
    local function child_stat_before(rec,event,amount)
        local advisor=get_mod("PenanceAdvisor")
        local api=advisor and advisor.smart_auto_penance
        if not api or type(api.note_effect_event13)~="function" then return end
        local value,target,increasing=api.charge_event_component19(rec.baseline,rec.refs.owner)
        if finite(value) and target==rec.baseline.component_target and increasing==true then
            return {rec=rec,event=event,api=api,value=value,target=target,amount=amount}
        end
    end
    function state.child_stat_after(stamp)
        local rec=stamp.rec
        if not live12(rec) then return end
        if stamp.entry and (state.mine_stop~=stamp.entry or not live12(stamp.entry)) then return end
        if stamp.window and (state.window_stop~=stamp.window or not live12(stamp.window.rec)) then return end
        if stamp.stance and state.stance~=rec then return end
        if stamp.veteran and state.veteran~=rec then return end
        if stamp.claw and state.claw_attack~=stamp.claw then return end
        if stamp.flash and state.flash_scope~=stamp.flash then return end
        if stamp.barrage and (state.barrage~=rec or state.barrage_update~=rec) then return end
        if not stamp.entry and not stamp.queued_effect and not stamp.window and not stamp.stance and not stamp.barrage
            and not stamp.veteran and not stamp.claw and not stamp.flash then
            local projectile=rec.refs.projectile
            if not projectile or state.projectiles[projectile]~=rec then return end
        end
        local before=rec.baseline
        local after,target,increasing=stamp.api.charge_event_component19(before,rec.refs.owner)
        if finite(after) and after==stamp.value+stamp.amount and target==stamp.target and increasing==true then
            stamp.api.note_effect_event13(before,{objective=before.objective,admitted=true,native_action=true,
                execution_reported=true,settlement="LOCAL_EFFECT_OBSERVED14",serial=rec.serial,route=rec.route,
                slot=before.slot,owner_token=tostring(rec.refs.owner),started=rec.admitted,
                effect_instance=(stamp.stance or stamp.barrage or stamp.veteran or stamp.claw) and rec.instance or child_instance(rec),
                projectile_origin14=rec.origin,native_effect_id14=stamp.effect_id,
                native_tracker15=stamp.barrage and rec.tracker or stamp.window and stamp.window.instance
                    or stamp.flash and stamp.flash.instance,
                component=before.component,before=stamp.value,after=after,
                amount=stamp.amount,target=target,event=stamp.event})
        end
    end
    function state.mine_event_before(player,amount)
        local entry=state.mine_stop
        if not entry or not live12(entry) or player~=entry.refs.player
            or not finite(amount) or amount<=0 then return end
        local stamp=child_stat_before(entry.mine,mine_event,amount)
        if stamp then stamp.entry=entry end
        return stamp
    end
    function state.mine_active(serial,instance,owner)
        local function matches(rec)
            return rec and rec.kind=="shock_mine" and rec.serial==serial and rec.refs.owner==owner
                and rec.index==instance.index and rec.token==instance.token and rec.created==instance.start
        end
        local spawner=Managers.state and Managers.state.unit_spawner
        local unit=spawner and spawner:unit(instance.index)
        local rec=unit and child_live(unit)
        if matches(rec) then
            local job=proximity_child(rec)
            if job and (not rec.placed or not job:is_job_completed() and not job:is_job_canceled()) then return true end
        end
        for buff,entry in pairs(state.mine_buffs) do
            if matches(entry.mine) and live12(entry) and buff:start_time()==entry.start then return true end
        end
        return false
    end
    function state.field_spawn(r,tx,unit,kind)
        if not current(mod,r,tx) or not unit then return end
        local health=extension(unit,"health_system")
        local field=extension(unit,"force_field_system")
        if not health or not field or field.owner_unit~=tx.unit or field._unit~=unit
            or health._owner_unit~=tx.unit then return end
        local spawner=Managers.state and Managers.state.unit_spawner
        local rec=child_record(r,tx,spawner,unit,spawner and spawner:game_object_id(unit),
            kind,field:remaining_duration(),health)
        if rec and put12(state.deployables,unit,rec) then
            r.effect_instance=child_instance(rec)
        end
    end
    function state.child_removing(spawner,unit)
        local rec=child_live(unit)
        if rec and rec.refs.spawner==spawner then return rec end
    end
    function state.child_removed(unit,rec)
        if not rec or state.deployables[unit]~=rec then return end
        state.deployables[unit]=nil
        if rec.kind=="holy_fog" then state.holy_fog_terminal50(rec,"network-removed") end
        -- Unregistering the game object is a network terminal. The native
        -- spawner can also convert a unit to local without destroying it.
        rec.parent.child_network_terminal13=rec.kind
        mod:info("SMARTFG19 child13 tx=%s kind=%s dispatch=%s terminal=network-removed",
            tostring(rec.serial),rec.kind,tostring(rec.dispatched==true))
    end
    function state.shield_scope(health)
        local unit=health._unit
        local rec=unit and child_live(unit)
        if not rec or rec.kind~="force_field" or rec.refs.effect~=health or health._owner_unit~=rec.refs.owner
            or health._game_object_id~=rec.index or health._ability_name~=rec.route
            or (rec.route~="psyker_force_field" and rec.route~="psyker_force_field_dome") then return end
        return rec
    end
    function state.personal_shield_scope(health)
        local unit=health._unit
        local rec=unit and child_live(unit)
        if rec and rec.kind=="personal_force_field" and rec.route=="cryptic_force_field"
            and rec.refs.effect==health and rec.refs.owner==health._owner_unit and rec.refs.player==health._owner_player
            and health._game_object_id==rec.index and health._is_server==true and not health._is_expired then
            return rec
        end
    end
    function state.smoke_scope(fog)
        local unit=fog._unit
        local rec=unit and child_live(unit)
        if rec and rec.kind=="smoke_fog" and rec.refs.effect==fog and fog._game_object_id==rec.index
            and fog._is_server==true and fog.owner_unit==rec.refs.owner then return rec end
    end
    function state.effect_event(event,player,amount,profile,attack_type)
        local rec=state.stat_scope
        local before=rec and rec.baseline
        if not before or player~=rec.refs.player or not rec.parent.ability_paid then return end
        local personal=rec.kind=="personal_force_field"
        if not personal and (rec.stat_noted or not finite(amount) or amount<=0) then return end
        local effect=rec.refs.effect
        if not effect then return end
        if rec.kind=="force_field" then
            if event~="hook_psyker_shield_damage_taken" or before.objective~="psyker_damage_blocked_with_shield"
                or before.component~="psyker_shield_total_damage_taken" or before.slot~="combat_ability"
                or not rec.parent.placement or effect._damage_taken_total~=amount then return end
        elseif personal then
            if event~="hook_crytic_force_field_hit" or before.objective~="cryptic_force_field_ranged_attacks_protection"
                or before.component~="cryptic_force_field_ranged_attacks_blocked" or before.slot~="grenade_ability"
                or not rec.parent.local_activation or attack_type~="ranged"
                    and not (profile and profile.count_as_ranged_attack) then return end
            amount=1
        elseif rec.kind=="smoke_fog" then
            if event~="hook_veteran_units_engulfed_smoke" or before.objective~="veteran_smoke_grenade_engulfed"
                or before.component~=before.objective or before.slot~="grenade_ability"
                or not rec.parent.throw_dispatch or effect._number_of_line_of_sight_affected_minions~=amount then return end
        else return end
        local advisor=get_mod("PenanceAdvisor")
        local penance=advisor and advisor.smart_auto_penance
        if not penance or type(penance.note_effect_event13)~="function" then return end
        local value,target,increasing=penance.charge_event_component19(before,rec.refs.owner)
        if not finite(value) or target~=before.component_target or increasing~=true then return end
        return {rec=rec,api=penance,value=value,amount=amount,event=event}
    end
    function state.effect_readback(stamp)
        local rec=stamp.rec
        local effect=rec.refs.effect
        if not effect then return end
        local fresh
        if rec.kind=="force_field" then fresh=state.shield_scope(effect)
        elseif rec.kind=="personal_force_field" then fresh=state.personal_shield_scope(effect)
        else fresh=state.smoke_scope(effect) end
        if fresh~=rec then return end
        local before=rec.baseline
        local after,target,increasing=stamp.api.charge_event_component19(before,rec.refs.owner)
        if not finite(after) or after<=stamp.value or after~=stamp.value+stamp.amount
            or target~=before.component_target or increasing~=true then return end
        rec.stat_noted=stamp.api.note_effect_event13(before,{objective=before.objective,admitted=true,native_action=true,
            execution_reported=true,settlement="LOCAL_EFFECT_OBSERVED13",serial=rec.serial,route=rec.route,
            slot=before.slot,owner_token=tostring(rec.refs.owner),started=rec.admitted,
            effect_instance=child_instance(rec),component=before.component,before=stamp.value,after=after,
            amount=stamp.amount,target=target,event=stamp.event})==true
    end
    function state.effect_active(serial,instance,owner)
        local spawner=Managers.state and Managers.state.unit_spawner
        local unit=spawner and spawner:unit(instance.index)
        local rec=unit and child_live(unit)
        if not rec or (rec.kind~="force_field" and rec.kind~="personal_force_field")
            or instance.kind~=rec.kind or rec.serial~=serial
            or rec.refs.owner~=owner or rec.created~=instance.start or rec.token~=instance.token then return false end
        local field=extension(unit,"force_field_system")
        return field and field._unit==unit and field.owner_unit==owner
            and field.is_expired==false and field:remaining_duration()>0
    end
    function state.select_return(handler,id,objects,name,settings,raw,t,transition,automatic)
        if id~="weapon_action" or name~="action_unwield_to_previous" or not settings or settings.kind~="unwield_to_previous"
            or raw or (transition~="chain" and transition~="start") or not finite(t) then return end
        local tx=receipt_tx(mod,handler)
        local r=tx and tx._sa_settlement19
        if not r or r.rejected or handler~=r.refs.handler then return end
        local prayer=r.kind=="dauntless_prayer"
        local holy=r.ability_id=="dauntless_holy_grenade"
        if (prayer or holy) and r.return_started then return end
        local lane=r.refs.lane
        local action=lane and lane.running_action
        local o,declared,after_finish,precast
        if transition=="start" then
            -- Native Prayer can finish (or finish wielding without a paid
            -- cast) before the template's no-running/no-charge return is
            -- selected. It is a start transition, not a chain or a user swap.
            if not prayer or action or automatic~="wield_previous" then return end
            o=activation_owner(mod,tx,r)
            if not o then return end
            local c=o.read
            local finished_cast=r.started and r.terminal and r.terminal_reason=="action_complete"
                and r.last_name=="action_pray" and r.terminal_fixed==c.end_t
            precast=not r.started and r.last_name=="action_wield" and r.wield_finished==true
                and (not r.terminal or r.precast_cancel38==true)
            if not (finished_cast or precast) or c.current_action_name~="none"
                or c.previous_action_name~=r.last_name or c.action_context_id~=r.last_context
                or c.start_t~=r.last_start or not finite(c.end_t) or t<c.end_t
                or settings.start_input~=automatic then return end
            for _,entry in ipairs(o.template.conditional_state_to_action_input or {}) do
                if entry.input_name==automatic and (entry.conditional_state=="no_combat_ability_charges_left"
                    or entry.conditional_state=="no_running_action") then declared=true;break end
            end
            after_finish=true
        else
            if not r.started or r.terminal then return end
            if r.activation19 then o=activation_action(mod,r,tx,action,false)
            else local found,_,owner_refs=witness(mod,action);if found==r then o=owner_refs end end
            if not o then return end
            local previous=action._action_settings
            local chains=previous.allowed_chain_actions
            declared=type(automatic)=="string" and chains and chain_name(chains[automatic],name)
            if not declared and r.activation19 and chains and previous.finish_reason_to_action_input then
                for _,entry in pairs(previous.finish_reason_to_action_input) do
                    if chain_name(chains[entry.input_name],name) then declared=true;break end
                end
            end
        end
        if not declared or objects~=o.equipped.actions or o.template.actions[name]~=settings then return end
        local inventory=o.data:read_component("inventory")
        local slot=inventory.previously_wielded_weapon_slot
        local holy_from_slot
        if holy then
            holy_from_slot=tx.native_slot24 or "slot_"..tx.def.slot
            if (holy_from_slot~="slot_combat_ability" and holy_from_slot~="slot_grenade_ability")
                or inventory.wielded_slot~=holy_from_slot then return end
        end
        local weapon=o.weapon._weapons[slot]
        local context=next_context(o.read.action_context_id)
        if not weapon or not context or (slot~="slot_primary" and slot~="slot_secondary") then return end
        if r.kind=="throw_grenade" and (slot~=r.throw_previous_slot48
            or weapon~=r.refs.throw_previous_weapon48) then return end
        if prayer and (slot~=r.prayer_previous_slot35 or weapon~=r.refs.prayer_previous_weapon35) then return end
        local session=Managers.state and Managers.state.game_session
        local now=now12()
        if not session or not finite(now) then return end
        return {parent=r,serial=tx._sa144_txid,created=now,expires=now+5,slot=slot,context=context,start=t,
            clock=tx.clock_generation24,simulation=tx.simulation_generation24,
            after_finish55=after_finish==true,precast55=precast==true,holy_from_slot=holy_from_slot,
            refs=setmetatable({owner=tx.unit,player=o.player,session=session,spawner=Managers.state.unit_spawner,
                data=o.data,read=o.read,write=o.write,handler=handler,lane=lane,weapon=o.weapon,
                previous_weapon=weapon,objects=objects,settings=settings},{__mode="v"})}
    end
    local function valid_return(rec,action)
        local o=rec.refs
        return live12(rec) and o.handler and o.handler._registered_components.weapon_action==o.lane
            and o.lane and o.lane.running_action==action and o.lane.component==o.write
            and o.read and o.read.current_action_name=="action_unwield_to_previous"
            and o.read.action_context_id==rec.context and o.read.start_t==rec.start
            and o.objects and o.objects.action_unwield_to_previous==action
            and action._action_settings==o.settings and action._is_local_unit==true
            and action._unit_data_extension==o.data and action._player_unit==o.owner
            and action._action_unwield_component==o.data:write_component("action_unwield")
            and o.data:read_component("action_unwield").slot_to_wield==rec.slot
    end
    function state.start_return(rec)
        local lane=rec.refs.lane
        local action=lane and lane.running_action
        local r=rec.parent
        if not action or not valid_return(rec,action) then return end
        local chained=not rec.after_finish55 and r.terminal_reason=="new_interrupting_action"
            and r.terminal_fixed==rec.start
        local finished=rec.after_finish55 and r.terminal and r.terminal_reason=="action_complete"
            and finite(r.terminal_fixed) and r.terminal_fixed<=rec.start
        if not (chained or finished or rec.precast55) then return end
        local retained=put12(state.returns,action,rec)
        if (r.kind=="dauntless_prayer" or rec.holy_from_slot) and not retained then return end
        r.return_started=true
        if rec.precast55 then
            -- A native return without a cast is terminal but never paid or
            -- completed. This includes either equipped ability slot.
            r.precast_cancel38=true;r.terminal=true;r.terminal_fixed=rec.start
            r.terminal_reason="native_return_without_cast";r.native_running=false
        end
    end
    function state.before_return(action,time_in_action)
        local rec=state.returns[action]
        if not rec then return end
        if not valid_return(rec,action) then state.returns[action]=nil;return end
        if rec.holy_from_slot then
            local inv=rec.refs.data:read_component("inventory")
            if not inv or inv.wielded_slot~=rec.holy_from_slot then state.returns[action]=nil;return end
            local total=action._action_settings.total_time
            local component=action._weapon_action_component
            if component~=rec.refs.read and component~=rec.refs.write then return end
            local scale=component.time_scale
            if not finite(total) or not finite(scale) or scale<=0
                or not finite(time_in_action) or time_in_action<total/scale then return end
        end
        return rec
    end
    function state.after_return(action,rec,t)
        local o=rec.refs
        if state.returns[action]~=rec or not live12(rec) or not o.data or not o.weapon
            or not o.previous_weapon or extension(o.owner,"unit_data_system")~=o.data
            or extension(o.owner,"weapon_system")~=o.weapon or o.weapon._weapons[rec.slot]~=o.previous_weapon
            or o.data:read_component("inventory").wielded_slot~=rec.slot then return end
        state.returns[action]=nil
        rec.parent.return_terminal13="NATIVE_PREVIOUS_SLOT_WIELDED"
        mod:info("SMARTFG19 return13 tx=%s slot=%s fixed=%s",tostring(rec.serial),rec.slot,tostring(t))
    end
    local flash_objectives17={broker_enemies_hit_by_flash_grenade_1=true,broker_enemies_hit_by_flash_grenade_2=true}
    local flash_routes17={broker_flash_grenade=true,broker_flash_grenade_improved=true}
    function state.projectile(scope,spawner,unit,id)
        local tx,r=scope.tx,scope.r
        local projectile=extension(unit,"projectile_damage_system")
        local t=now12()
        local session=Managers.state and Managers.state.game_session
        if not projectile or projectile._is_server~=true or projectile._projectile_unit~=unit
            or projectile._owner_unit~=tx.unit or projectile._projectile_template~=scope.projectile
            or not session or not finite(t) or not finite(tx._sa144_txid) then return end
        local before=tx.penance_progress_before
        if before and (before.serial~=tx._sa144_txid or before.route~=tx.id) then before=nil end
        local rec={serial=tx._sa144_txid,route=tx.id,created=t,expires=t+45,
            clock=tx.clock_generation24,simulation=tx.simulation_generation24,
            parent=r,admitted=tx._sa_penance_admitted_at19,baseline=before,
            index=id,token=tostring(unit),
            refs=setmetatable({owner=tx.unit,player=r.refs.player,session=session,spawner=spawner,
                projectile=projectile,unit=unit,template=scope.projectile},{__mode="v"})}
        if put12(state.projectiles,projectile,rec) then
            if rec.route=="dauntless_holy_grenade" and scope.projectile.name=="holy_grenade"
                and (tx.def.slot=="combat_ability" or tx.def.slot=="grenade_ability")
                and projectile._origin_item_slot=="slot_"..tx.def.slot then
                rec.holy_slot52=projectile._origin_item_slot
                rec.refs.holy_item52=projectile._weapon_item_or_nil
            end
            r.child_tracking12=true
            if rec.route=="adamant_shock_mine" and scope.projectile.name=="shock_mine" then
                state.mine_spawn(r,tx,spawner,unit,id,projectile)
            end
            local window=window_specs[rec.route]
            if window and scope.projectile.name==window.weapon and before and before.objective==window.objective
                and before.component==window.component and before.slot=="grenade_ability" then
                rec.window=window
                r.window_root15=r.window_root15 or rec
            end
            local missile=rec.route=="broker_missile_launcher" and scope.projectile.name=="broker_missile"
                and before and missile_objectives[before.objective] and before.component==missile_stat
                and before.slot=="grenade_ability"
            if missile then
                rec.missile=true
                state.missile_until=math.max(state.missile_until or 0,rec.expires)
            end
            local spec=kill_projectiles[rec.route]
            local arc=rec.route=="arc_grenade" and scope.projectile.name=="arc_grenade"
                and before and arc_events[before.objective]
            local flash=flash_routes17[rec.route] and scope.projectile.name=="quick_flash_grenade"
                and before and flash_objectives17[before.objective] and before.component=="broker_enemies_staggered_by_flash_grenade"
                and before.slot=="grenade_ability"
            if arc or rec.window or missile or flash or spec and scope.projectile.name==spec.weapon and before and before.objective==spec.objective then
                rec.kind="objective_projectile"
                r.effect_instance=r.effect_instance or child_instance(rec)
                rec.origin=r.effect_instance
                if flash then
                    rec.flash=true
                    state.flash_until=math.max(state.flash_until or 0,rec.expires)
                end
                if arc then
                    rec.arc_event=arc
                    state.arc_until=math.max(state.arc_until or 0,rec.expires)
                end
            end
            if not r.effect_instance then
                if rec.route=="broker_tox_grenade" then
                    r.effect_instance={kind="grenade_projectile",index=id,token=rec.token,start=t,name=rec.route}
                elseif rec.route=="veteran_smoke_grenade" then
                    r.effect_instance={kind="smoke_projectile",index=id,token=rec.token,start=t}
                end
            end
        end
    end
    function state.projectile_scope(projectile,phase)
        local rec=state.projectiles[projectile]
        if not rec then return end
        local refs=rec.refs
        if not live12(rec) or refs.projectile~=projectile or projectile._is_server~=true
            or refs.unit~=projectile._projectile_unit or projectile._owner_unit~=refs.owner
            or projectile._projectile_template~=refs.template or refs.spawner:game_object_id(refs.unit)~=rec.index
            or refs.spawner:unit(rec.index)~=refs.unit then
            state.projectiles[projectile]=nil;return
        end
        local damage=refs.template and refs.template.damage
        local selected=damage and damage[phase]
        return {record=rec,projectile=projectile,settings=selected}
    end
    function state.flash_spawn(r,tx,action,unit)
        if not current(mod,r,tx) or not (flash_routes17[tx.id] or tx.id=="zealot_throwing_knives") or not unit then return end
        local selected=action:_projectile_template()
        local spawner=Managers.state and Managers.state.unit_spawner
        local id=spawner and spawner:game_object_id(unit)
        local expected=flash_routes17[tx.id] and "quick_flash_grenade" or "zealot_throwing_knives"
        local locomotion=extension(unit,"locomotion_system")
        if not selected or selected.name~=expected or not finite(id) or spawner:unit(id)~=unit or not locomotion then return end
        r.quick_children49=r.quick_children49 or {}
        r.quick_children49[id]=setmetatable({unit=unit,spawner=spawner,locomotion=locomotion,template=selected},{__mode="v"})
        if flash_routes17[tx.id] then state.projectile({r=r,tx=tx,projectile=selected},spawner,unit,id) end
    end
    function state.flash_dispatch(r,unit,locomotion)
        local projectile=extension(unit,"projectile_damage_system")
        local rec=projectile and state.projectiles[projectile]
        if rec and rec.flash and rec.parent==r and rec.refs.unit==unit
            and extension(unit,"locomotion_system")==locomotion and state.projectile_scope(projectile,"fuse") then
            rec.dispatched=true
        end
    end
    function state.flash_origin(buff,params)
        local profile=params.damage_profile
        local stagger=require("scripts/settings/damage/attack_settings").stagger_results.stagger
        if not profile or params.stagger_result~=stagger or not params.attacked_unit
            or not params.attack_instigator_unit then return end
        local projectile=extension(params.attack_instigator_unit,"projectile_damage_system")
        local rec=projectile and state.projectiles[projectile]
        if not rec or not rec.flash or not rec.dispatched or not rec.parent.projectile_host_dispatch
            or not rec.parent.ability_paid or params.attacking_unit~=rec.refs.owner
            or extension(rec.refs.owner,"buff_system")~=buff or rec.refs.unit~=params.attack_instigator_unit
            or not state.projectile_scope(projectile,"fuse") then return end
        local damage=rec.refs.template.damage
        local explosion=damage.fuse.explosion_template
        if profile~=damage.impact.damage_profile and profile~=explosion.damage_profile
            and profile~=explosion.close_damage_profile then return end
        return {rec=rec,flash=true}
    end
    function state.flash_before(params,data,context,t)
        local previous=state.flash_streak
        state.flash_streak=nil
        local origin=state.proc_origins[params]
        if origin and origin.flash then state.proc_origins[params]=nil else return end
        local rec=origin.rec
        local tracker=context.buff
        local owner=rec.refs.owner
        local buff=owner and extension(owner,"buff_system")
        if not live12(rec) or not context.is_server or not tracker or not buff or not buff._is_server
            or context.unit~=owner or context.player~=rec.refs.player or context.owner_unit~=owner
            or tracker:template_name()~="broker_flash_grenade_cluster_stagger_tracking_buff"
            or not finite(t) or not finite(data.last_grenade_kill_t)
            or not finite(data.num_enemies_killed_in_cluster) then return end
        local registered=false
        for _,active in pairs(buff._buffs_by_index) do if active==tracker then registered=true;break end end
        if not registered or tracker:finished() then return end
        local index,start=tracker:instance_id(),tracker:start_time()
        if not finite(index) or not finite(start) then return end
        -- Match the native reset rule and native count; do not keep an
        -- independent time window or infer an earlier unknown origin.
        local fresh=t-data.last_grenade_kill_t>0.25 or data.num_enemies_killed_in_cluster==0
        local same=previous and previous.refs.data==data and previous.refs.tracker==tracker
            and previous.instance.index==index and previous.instance.start==start and previous.rec==rec
            and previous.t==data.last_grenade_kill_t and previous.count==data.num_enemies_killed_in_cluster
        if not fresh and (not same or data.recorded_cluster) then return end
        return {rec=rec,refs=setmetatable({data=data,tracker=tracker,buff=buff},{__mode="v"}),t=t,
            count=fresh and 1 or previous.count+1,
            instance={name="broker_flash_grenade_cluster_stagger_tracking_buff",index=index,start=start,token=tostring(tracker)}}
    end
    function state.flash_event(player)
        local scope=state.flash_scope
        local rec=scope and scope.rec
        local data=scope and scope.refs.data
        local tracker=scope and scope.refs.tracker
        if not rec or not data or not tracker or not live12(rec) or player~=rec.refs.player or scope.event_seen
            or tracker:start_time()~=scope.instance.start or tracker:instance_id()~=scope.instance.index
            or scope.count~=3 or data.recorded_cluster~=false or data.num_enemies_killed_in_cluster~=scope.count
            or data.last_grenade_kill_t~=scope.t then return end
        scope.event_seen=true
        local stamp=child_stat_before(rec,"hook_broker_cluster_staggered_by_flash_grenade",1)
        if stamp then stamp.flash=scope end
        return stamp
    end
    function state.flash_after(scope,data)
        if scope.refs.data==data and live12(scope.rec) and data.last_grenade_kill_t==scope.t
            and data.num_enemies_killed_in_cluster==scope.count and data.recorded_cluster==false then
            state.flash_streak=scope
        end
    end
    function state.install_flash(hooks,buff_templates)
        local tracker=buff_templates.broker_flash_grenade_cluster_stagger_tracking_buff
        hooks:hook(tracker,"proc_func",function(func,params,data,context,t,...)
            local previous=state.flash_scope
            state.flash_scope=guarded(state.flash_before,params,data,context,t)
            local scope=state.flash_scope
            local result=func(params,data,context,t,...)
            state.flash_scope=previous
            if scope then guarded(state.flash_after,scope,data) end
            return result
        end)
    end
    local function arc_projectile(unit,owner)
        local projectile=extension(unit,"projectile_damage_system")
        local rec=projectile and state.projectiles[projectile]
        if rec and rec.arc_event and rec.refs.unit==unit and rec.refs.owner==owner
            and rec.parent.throw_dispatch and rec.parent.ability_paid and rec.baseline.slot=="grenade_ability"
            and state.projectile_scope(projectile,"fuse") then return rec,projectile end
    end
    function state.holy_queue52(scope,unit,template,index,count)
        local rec=scope and scope.record
        if not rec or rec.route~="dauntless_holy_grenade" or not rec.holy_slot52
            or rec.holy_explosion52 or not live12(rec) or not rec.parent.throw_dispatch
            or not rec.parent.ability_paid or not finite(index) or not finite(count) or count<0 then return end
        local refs=rec.refs
        local fuse=refs.template and refs.template.damage and refs.template.damage.fuse
        if not fuse or refs.template.name~="holy_grenade" or scope.settings~=fuse
            or scope.projectile~=refs.projectile or refs.unit~=unit or fuse.explosion_template~=template
            or template.name~="dauntless_holy_grenade" or not state.projectile_scope(scope.projectile,"fuse") then return end
        local system=Managers.state.extension:system("weapon_system")
        local queue=system and system._queued_explosions
        local row=queue and queue[index]
        if not row or row.explosion_template~=template or row.attacking_unit~=unit
            or row.attacking_unit_owner_unit~=refs.owner or row.num_hit_units~=count
            or row.slot_name_or_nil~=rec.holy_slot52 or row.item_or_nil~=refs.holy_item52
            or row[0]~=1 then return end
        if not put12(state.holy_rows52,row,rec,8) then return end
        rec.holy_explosion52={index=index,template=template,queued=count,attacks=0,positive=0,
            close=0,outer=0,condemning_active=0,condemning_unknown=0,clear_events=0,clear_reported=0,
            native_return_amount=0,unknown=0,slot=rec.holy_slot52}
        state.new_explosion_result55(rec.holy_explosion52)
        state.holy_until52=math.max(state.holy_until52 or 0,rec.expires)
        M.prayer_count44(mod,"holy_explosion_queued52")
    end
    function state.holy_row52(cursor,row,template)
        if not cursor or cursor.index>=cursor.limit or cursor.queue[cursor.index]~=row then return end
        local rec=row and state.holy_rows52[row]
        local e=rec and rec.holy_explosion52
        if not e or e.terminal or not live12(rec) or e.index~=cursor.index
            or e.template~=row.explosion_template or template and e.template~=template
            or row.attacking_unit~=rec.refs.unit or row.attacking_unit_owner_unit~=rec.refs.owner
            or row.slot_name_or_nil~=e.slot or row.item_or_nil~=rec.refs.holy_item52
            or row.num_hit_units~=e.queued then return end
        return rec,e
    end
    -- Exact native queued explosion call, not a generic damage-report match.
    -- WeaponSystem can yield between candidates. Do not retain native vectors
    -- or the parent transaction; bind the current row and exact actor instead.
    function state.explosion_witness55(row,target,profile,...)
        if not row or not target or not ALIVE[target] or not profile then return end
        local args={}
        for i=1,select("#",...),2 do
            local k,v=select(i,...)
            if k=="attacking_unit" or k=="attack_type" or k=="item" or k=="slot_name"
                or k=="close_explosion_hit" or k=="hit_actor" or k=="hit_world_position"
                or k=="attacking_unit_owner_unit" or k=="damage_type" or k=="charge_level"
                or k=="hit_zone_name" or k=="apply_owner_buffs" then args[k]=v end
        end
        local template=row.explosion_template
        local pos=args.hit_world_position
        local close=args.close_explosion_hit
        if not template or type(close)~="boolean" or not pos or not args.hit_actor
            or args.attacking_unit~=row.attacking_unit or args.attack_type~=row.attack_type
            or args.item~=row.item_or_nil or args.slot_name~=row.slot_name_or_nil
            or args.attacking_unit_owner_unit~=row.optional_attacking_unit_owner_unit
            or args.charge_level~=row.charge_level or args.apply_owner_buffs~=row.optional_apply_owner_buffs
            or pos.x~=row.source_position_x or pos.y~=row.source_position_y or pos.z~=row.source_position_z
            or (close and (profile~=template.close_damage_profile or args.damage_type~=template.close_damage_type))
            or (not close and (profile~=template.damage_profile or args.damage_type~=template.damage_type)) then return end
        local first=row[0]
        if not finite(first) or first<1 or first%1~=0 or not finite(row.num_hit_units) or first>row.num_hit_units then return end
        local candidate
        for i=first,math.min(row.num_hit_units,first+29) do
            local j=(i-1)*2
            if row[j+1]==target and row[j+2]==args.hit_actor then candidate=i;break end
        end
        if not candidate then return end
        local health=extension(target,"health_system")
        local hp=health and type(health.current_health)=="function" and health:current_health()
        return {target=target,health=health,hp=finite(hp) and hp>=0 and hp or nil,
            candidate=candidate,close=close,zone=args.hit_zone_name}
    end
    function state.explosion_result55(e,w,result)
        if not w or e.seen55[w.candidate] then return end
        e.seen55[w.candidate]=true
        if result.n==5 and finite(result[1]) and result[1]>=0 and result[2]~=nil then
            e.native_amount55=e.native_amount55+result[1]
            e.native_returns55=e.native_returns55+1
        else e.unknown55=e.unknown55+1 end
        -- For the Empowering generic explosion the native attack armor
        -- coefficients are zero; stagger is the useful result, not a kill.
        if result[4]=="stagger" then e.stagger55=e.stagger55+1
        elseif result[4]=="no_stagger" then e.no_stagger55=e.no_stagger55+1
        else e.stagger_unknown55=e.stagger_unknown55+1 end
        local health=extension(w.target,"health_system")
        local hp=health and health==w.health and type(health.current_health)=="function" and health:current_health()
        if not w.nested and finite(w.hp) and finite(hp) and hp>=0 and hp<=w.hp then
            e.hp_readbacks55=e.hp_readbacks55+1;e.hp_loss55=e.hp_loss55+w.hp-hp
        else e.hp_unknown55=e.hp_unknown55+1 end
    end
    function state.new_explosion_result55(e)
        e.seen55={};e.native_amount55=0;e.native_returns55=0;e.unknown55=0
        e.stagger55=0;e.no_stagger55=0;e.stagger_unknown55=0
        e.hp_readbacks55=0;e.hp_loss55=0;e.hp_unknown55=0
        return e
    end
    function state.empowering_queue55(m,unit,template,index,count)
        if not m or m.queued55 or not m.member55 or not finite(m.buff_index55) or not finite(m.buff_start55)
            or not current(mod,m.r,m.tx) or unit~=m.unit or extension(unit,"unit_data_system")~=m.data
            or template~=require("scripts/settings/damage/explosion_templates").dauntless_generic_explosion
            or not finite(index) or index%1~=0 or index<1 or not finite(count) or count<0 or count%1~=0 then return end
        local world=Managers.state
        local system=world and world.extension and world.extension:system("weapon_system")
        local row=system and system._queued_explosions and system._queued_explosions[index]
        local now=now12()
        -- The native generic explosion originates from the buff RECIPIENT,
        -- not necessarily the casting player. Never match caster by proximity.
        if not row or row[0]~=1 or row.explosion_template~=template or row.attacking_unit~=unit
            or row.attacking_unit_owner_unit~=unit or row.num_hit_units~=count
            or row.attack_type~="explosion" or row.item_or_nil~=nil or row.slot_name_or_nil~=nil
            or row.optional_attacking_unit_owner_unit~=nil or not finite(now)
            or not world.game_session or not world.unit_spawner then return end
        local rec={serial=m.tx._sa144_txid,created=now,expires=now+15,
            clock=m.tx.clock_generation24,simulation=m.tx.simulation_generation24,
            index=index,template=template,queued=count,slot=m.tx.def.slot,member=m.member55,
            buff_index=m.buff_index55,buff_start=m.buff_start55,
            refs=setmetatable({owner=m.tx.unit,player=m.r.refs.player,recipient=unit,data=m.data,
                session=world.game_session,spawner=world.unit_spawner},{__mode="v"})}
        state.new_explosion_result55(rec)
        if not put12(state.empowering_rows55,row,rec,16) then return end
        m.queued55=true
        state.empowering_until55=math.max(state.empowering_until55 or 0,rec.expires)
        M.prayer_count44(mod,"empowering_owned_queue55")
    end
    function state.empowering_row55(cursor,row)
        if not cursor or cursor.index>=cursor.limit or cursor.queue[cursor.index]~=row then return end
        local rec=row and state.empowering_rows55[row]
        if not rec or not live12(rec) or rec.index~=cursor.index or rec.template~=row.explosion_template
            or row.attacking_unit~=rec.refs.recipient or row.attacking_unit_owner_unit~=rec.refs.recipient
            or not rec.refs.data or extension(rec.refs.recipient,"unit_data_system")~=rec.refs.data
            or row.num_hit_units~=rec.queued or row.attack_type~="explosion"
            or row.slot_name_or_nil~=nil or row.item_or_nil~=nil then return end
        return rec
    end
    function state.empowering_before55(target,profile,...)
        local cursor=state.arc_queue
        local row=cursor and cursor.queue[cursor.index]
        local rec=state.empowering_row55(cursor,row)
        if not rec or profile~=rec.template.damage_profile then return end
        local w=state.explosion_witness55(row,target,profile,...)
        if not w or rec.seen55[w.candidate] then return end
        return {rec=rec,row=row,cursor=cursor,w=w}
    end
    function state.empowering_after55(stamp,result)
        local rec=state.empowering_row55(stamp.cursor,stamp.row)
        if rec~=stamp.rec then return end
        state.explosion_result55(rec,stamp.w,result)
    end
    function state.empowering_complete55(cursor,row)
        local rec=state.empowering_row55(cursor,row)
        if not rec then return end
        state.empowering_rows55[row]=nil
        M.prayer_count44(mod,"empowering_completed_queue55")
        local stats=mod._sa_stats
        if stats then
            stats.prayer44_empowering_staggers55=(stats.prayer44_empowering_staggers55 or 0)+rec.stagger55
            stats.prayer44_empowering_hp_loss55=(stats.prayer44_empowering_hp_loss55 or 0)+rec.hp_loss55
        end
        mod:info("SMARTFG55 empowering tx=%s slot=%s variant=%s buff=%s start=%s recipient=%s candidates=%d native_returns=%d stagger=%d no_stagger=%d stagger_unknown=%d hp_readbacks=%d hp_loss=%.3f hp_unknown=%d native_amount=%.3f unknown=%d",
            tostring(rec.serial),tostring(rec.slot),rec.member,tostring(rec.buff_index),tostring(rec.buff_start),
            tostring(rec.refs.recipient),rec.queued,rec.native_returns55,rec.stagger55,rec.no_stagger55,
            rec.stagger_unknown55,rec.hp_readbacks55,rec.hp_loss55,rec.hp_unknown55,rec.native_amount55,rec.unknown55)
    end
    function state.holy_attack_before52(target,profile,...)
        local cursor=state.arc_queue
        local row=cursor and cursor.queue[cursor.index]
        local rec,e=state.holy_row52(cursor,row)
        if not rec or not target or not ALIVE[target] or not profile
            or (profile~=e.template.damage_profile and profile~=e.template.close_damage_profile) then return end
        local w=state.explosion_witness55(row,target,profile,...)
        if not w or e.seen55[w.candidate] then return end
        -- Match the actual armor and actual attacker extension used by native
        -- Attack._execute, not the caster's live stat or the talent alone.
        -- 1.14.1 uses armor_stat_buffs_damage / armor_stat_buffs_impact.
        -- The outer profile does not declare either Condemning map.
        local data=extension(target,"unit_data_system")
        local breed=data and data:breed()
        local armor=require("scripts/utilities/attack/armor").armor_type(target,breed,w.zone,row.attack_type)
        local dm=profile.armor_stat_buffs_damage
        local im=profile.armor_stat_buffs_impact
        local dk=armor and dm and dm[armor]
        local ik=armor and im and im[armor]
        local damage_mapped=dk=="holy_grenade_condemning_damage"
        local impact_mapped=ik=="holy_grenade_condemning_impact"
        local applicable=damage_mapped or impact_mapped
        local buff=extension(row.attacking_unit,"buff_system")
        local stats=buff and buff:stat_buffs()
        local damage=damage_mapped and stats and stats[dk] or nil
        local impact=impact_mapped and stats and stats[ik] or nil
        local known=armor~=nil and (not applicable or (not buff or type(stats)=="table")
            and (not damage_mapped or damage==nil or finite(damage))
            and (not impact_mapped or impact==nil or finite(impact)))
        return {rec=rec,row=row,cursor=cursor,close=w.close,w=w,variant_known=known,
            variant_applicable=applicable,variant_active=applicable and
                (finite(damage) and damage>1 or finite(impact) and impact>1)}
    end
    function state.holy_attack_after52(stamp,result)
        local rec,e=state.holy_row52(stamp.cursor,stamp.row)
        if rec~=stamp.rec or e.seen55[stamp.w.candidate] then return end
        state.explosion_result55(e,stamp.w,result)
        e.attacks=e.attacks+1
        if stamp.close then e.close=e.close+1 else e.outer=e.outer+1 end
        if not stamp.variant_known then e.condemning_unknown=e.condemning_unknown+1
        elseif not stamp.variant_applicable then e.condemning_not_applicable55=(e.condemning_not_applicable55 or 0)+1
        elseif stamp.variant_active then e.condemning_active=e.condemning_active+1
        else e.condemning_inactive55=(e.condemning_inactive55 or 0)+1 end
        if result.n==5 and finite(result[1]) and result[1]>=0 and result[2]~=nil then
            e.native_return_amount=e.native_return_amount+result[1]
            if result[1]>0 then e.positive=e.positive+1 end
        else e.unknown=e.unknown+1 end
    end
    function state.holy_clear_before52(player,template,count)
        local cursor=state.arc_queue
        local row=cursor and cursor.queue[cursor.index]
        local rec,e=state.holy_row52(cursor,row,template)
        if rec and player==rec.refs.player and finite(count) and count>0 then
            return {rec=rec,row=row,cursor=cursor,count=count}
        end
    end
    function state.holy_clear_after52(stamp)
        local rec,e=state.holy_row52(stamp.cursor,stamp.row)
        if rec==stamp.rec then
            e.clear_events=e.clear_events+1;e.clear_reported=e.clear_reported+stamp.count
        end
    end
    function state.holy_complete52(cursor,row)
        local rec,e=state.holy_row52(cursor,row)
        if not rec then return end
        e.terminal=true
        state.holy_rows52[row]=nil
        M.prayer_count44(mod,"holy_explosion_completed52")
        mod:info("SMARTFG52 holy_explosion tx=%s slot=%s queue=%s candidates=%d native_attacks=%d close=%d outer=%d positive_returns=%d native_return_amount=%.3f condemning_active=%d condemning_unknown=%d liquid_events=%d native_clear_reported_sum=%d unknown=%d",
            tostring(rec.serial),tostring(e.slot),tostring(e.index),e.queued,e.attacks,e.close,e.outer,
            e.positive,e.native_return_amount,e.condemning_active,e.condemning_unknown,e.clear_events,e.clear_reported,e.unknown)
        mod:info("SMARTFG55 holy_recipient tx=%s slot=%s hp_readbacks=%d hp_loss=%.3f hp_unknown=%d stagger=%d no_stagger=%d stagger_unknown=%d variant_active_attacks=%d variant_inactive=%d variant_not_applicable=%d counterfactual=UNOBSERVED",
            tostring(rec.serial),tostring(e.slot),e.hp_readbacks55,e.hp_loss55,e.hp_unknown55,
            e.stagger55,e.no_stagger55,e.stagger_unknown55,e.condemning_active,e.condemning_inactive55 or 0,
            e.condemning_not_applicable55 or 0)
    end
    function state.begin_arc_queue(system)
        local queue=system._queued_explosions
        local index=queue and queue[0]
        local limit=system._queued_explosion_request_index
        local deadline=math.max(state.arc_until or 0,state.discharge_until or 0,state.missile_until or 0,state.holy_until52 or 0,state.empowering_until55 or 0)
        local t=deadline>0 and now12()
        if finite(t) and t<=deadline and finite(index) and finite(limit) and index<limit then
            return {queue=queue,index=index,limit=limit}
        end
    end
    function state.arc_queue_complete(queue,data)
        if queue.queue[queue.index]~=data then
            state.arc_queue=nil
        else
            guarded(state.holy_complete52,queue,data)
            guarded(state.empowering_complete55,queue,data)
            state.discharge_rows[data]=nil
            state.holy_rows52[data]=nil;state.empowering_rows55[data]=nil
            queue.index=queue.index+1
        end
    end
    function state.arc_effect_before(fx,template,owner,target)
        local cursor=state.arc_queue
        if not cursor or cursor.index>=cursor.limit or not fx._is_server or not target
            or template.name~="arc_grenade_chain_lightning_source" then return end
        local data=cursor.queue[cursor.index]
        if not data or data.attacking_unit_owner_unit~=owner then return end
        local rec,projectile=arc_projectile(data.attacking_unit,owner)
        if rec and data.explosion_template==projectile._projectile_template.damage.fuse.explosion_template then
            return rec
        end
    end
    function state.arc_event_before(event,player,_,name)
        local scope=state.arc_effect
        local rec=scope and scope.rec or state.arc_malfunction
        if not rec or rec.arc_event~=event or player~=rec.refs.player or not live12(rec)
            or event=="hook_buff" and name~="arc_grenade_electrocution" and name~="arc_grenade_spread_target" then return end
        local stamp=child_stat_before(rec,event,1)
        if stamp and state.arc_malfunction_effect then
            stamp.queued_effect=true
            stamp.effect_id=state.arc_malfunction_effect
        end
        return stamp
    end
    function state.arc_event_after(stamp)
        local scope=state.arc_effect
        if not scope then
            state.child_stat_after(stamp)
            return
        end
        local rec=stamp.rec
        local after,target,increasing=stamp.api.charge_event_component19(rec.baseline,rec.refs.owner)
        if scope.invalid or not finite(after) or after~=stamp.value+1 or target~=stamp.target
            or increasing~=true or scope.result and scope.result.value+scope.result.amount~=stamp.value then
            scope.invalid=true
            return
        end
        if scope.result then scope.result.amount=scope.result.amount+1 else scope.result=stamp end
    end
    function state.arc_effect_after(fx,scope,id,template,owner,target)
        if scope.invalid or not finite(id) then return end
        local handler=fx._player_effect_templates_handler
        if type(handler)~="table" or handler._effect_template_handler_id~="player"
            or type(handler._template_effects)~="table" or not finite(handler._max_num_template_effects)
            or handler._max_num_template_effects<=0 then return end
        local effect=handler._template_effects[id%handler._max_num_template_effects+1]
        if effect and effect.is_running and effect.global_effect_id==id and effect.template==template
            and effect.optional_player_owner_unit==owner and effect.optional_unit==target then
            scope.effect_id=id
            if scope.result then
                scope.result.effect_id=id
                state.child_stat_after(scope.result)
            end
        end
    end
    local buff_settings=require("scripts/settings/buff/buff_settings")
    local proc_events=type(buff_settings)=="table" and buff_settings.proc_events
    local proc_capable6=type(proc_events)=="table" and proc_events.on_hit~=nil
        and proc_events.on_grenade_thrown~=nil and proc_events.on_damage_dealt~=nil and proc_events.on_minion_death~=nil
    if not proc_capable6 then mod:warning("SMARTFG19 HOTFIX6 queued proc observer UNSUPPORTED_NATIVE_EVENT_ENUM") end
    local discharge_objective="cryptic_weapon_malfunction_on_elite_ranged"
    local discharge_event=arc_events[discharge_objective]
    function state.discharge_emitted(now,ticket)
        if (ticket.id_name~="cryptic_discharge" and ticket.id_name~="cryptic_discharge_base")
            or not ticket.extension._is_server then return end
        local advisor=get_mod("PenanceAdvisor")
        local api=advisor and advisor.smart_auto_penance
        if not api or type(api.capture_attempt)~="function" then return end
        state.discharge_serial=state.discharge_serial-1
        local baseline=ticket.id_name=="cryptic_discharge"
            and api.capture_attempt(discharge_objective,ticket.unit,"combat_ability",ticket.id_name,state.discharge_serial)
        local charges=type(api.capture_charge_attempts19)=="function"
            and api.capture_charge_attempts19(ticket.unit,"combat_ability",ticket.id_name,state.discharge_serial)
        if baseline or charges then
            local admitted=math.max(now,baseline and baseline.captured_at or now)
            if charges then
                for _,charge in pairs(charges) do admitted=math.max(admitted,charge.captured_at) end
            end
            ticket.penance_discharge15={baseline=baseline,charges=charges,created=admitted}
        end
    end
    function state.discharge_selected(action,settings,t,params)
        local core=mod._v47_f_gate
        local pet=get_mod("SmartPetCommander")
        local fallback=pet and pet._v47_fallback_gate
        local p=core and core.pending
        if not p then p=fallback and fallback.pending
        elseif fallback and fallback.pending then return end
        local mark=p and p.penance_discharge15
        local clock=mod.smart_time
        if not mark or not clock or not params or not action._is_server or not action._is_local_unit
            or p.unit~=action._player_unit or p.ability~=action._ability or p.extension~=action._ability_extension
            or settings~=p.settings or params.used_input~="combat_ability_pressed" or not finite(t)
            or t<p.fixed or t>p.latest_start or clock:generation()~=p.generation
            or clock:simulation_generation()~=p.simulation or not Managers.state
            or Managers.state.game_session~=p.session then return end
        local lane=p.handler._registered_components.combat_ability_action
        local component=p.component
        if not lane or lane.running_action~=action or lane.component~=component or component.start_t~=t
            or component.action_context_id~=next_context(p.context)
            or component.used_input~=params.used_input or component.current_action_name~="action_activate" then return end
        return p
    end
    function state.discharge_pay_before(ability,slot,override,multiplier)
        local ticket=state.discharge_start
        local mark=ticket and ticket.penance_discharge15
        if not mark or mark.payment or ability~=ticket.extension or slot~="combat_ability"
            or ability:ability_name(slot)~=ticket.id_name
            or ability:get_target_ability_resource_pool(slot)~=ticket.pool then return end
        local buff=ability._buff_extension
        return {ticket=ticket,before=ability:remaining_ability_resource(ticket.pool),
            expected=expected_cost(ability,slot,override,multiplier),
            free=buff and buff:has_keyword("free_ability_use")==true}
    end
    function state.discharge_charge_before(player,slot,count)
        local scope=state.discharge_cost
        local ticket=scope and scope.ticket
        if not ticket or scope.charge or player~=ticket.extension._player
            or slot~="combat_ability" or not finite(count) then return end
        local objective=count==1 and "cryptic_use_one_ability_charge"
            or count>=2 and "cryptic_use_three_ability_charges"
        local charges=ticket.penance_discharge15.charges
        local baseline=objective and charges and charges[objective]
        if not baseline then return end
        local advisor=get_mod("PenanceAdvisor")
        local api=advisor and advisor.smart_auto_penance
        if not api or type(api.charge_event_component19)~="function" then return end
        local before,target,increasing=api.charge_event_component19(baseline,ticket.unit)
        if finite(before) and target==baseline.component_target and increasing==true then
            return {scope=scope,api=api,baseline=baseline,before=before,target=target,count=count}
        end
    end
    function state.discharge_charge_after(stamp)
        if not stamp or state.discharge_cost~=stamp.scope then return end
        local ticket=stamp.scope.ticket
        local value,target,increasing=stamp.api.charge_event_component19(stamp.baseline,ticket.unit)
        if value==stamp.before+1 and target==stamp.target and increasing==true then
            local scope=stamp.scope
            stamp.scope=nil
            scope.charge=stamp
        end
    end
    function state.discharge_pay_after(scope,ability,target,actual)
        local ticket=scope and scope.ticket
        if not ticket or state.discharge_start~=ticket or not finite(scope.before)
            or not finite(target) or not finite(actual)
            or ability:get_target_ability_resource_pool("combat_ability")~=ticket.pool then return end
        local mark=ticket.penance_discharge15
        local after=ability:remaining_ability_resource(ticket.pool)
        if not finite(after) then return end
        if target>0 and actual>0 and after<scope.before then
            mark.payment="DISCHARGE_NATIVE_CALLBACK_DEBIT"
        elseif after==scope.before and actual==0 then
            if target>0 and scope.free then mark.payment="DISCHARGE_NATIVE_FREE_KEYWORD"
            elseif target==0 and scope.expected==0 then mark.payment="DISCHARGE_NATIVE_EXACT_ZERO_COST" end
        end
        if mark.payment then mark.debit=scope.before-after end
        local stamp=scope.charge
        if not stamp or not mark.payment or target~=stamp.count then return end
        local baseline=stamp.baseline
        local event={serial=baseline.serial,component=baseline.component,
            event="hook_ability_charges_consumed_from_ability_use",native_target_cost=stamp.count,
            before=stamp.before,after=stamp.before+1,target=stamp.target,increasing=true}
        stamp.api.note_attempt(baseline.objective,baseline,{
            objective=baseline.objective,admitted=true,native_action=true,execution_reported=true,
            serial=baseline.serial,route=ticket.id_name,slot="combat_ability",started=mark.created,
            owner_token=tostring(ticket.unit),settlement="DISCHARGE_NATIVE_CHARGE_EVENT15",
            charge_event19=event,actual_debit19=mark.debit,payment19=mark.payment,
        })
    end
    function state.discharge_explosion(ticket,owner,template,index)
        local stamp=ticket.penance_discharge15
        if not stamp.baseline or not stamp.payment or not finite(index) or owner~=ticket.unit then return end
        local system=Managers.state.extension:system("weapon_system")
        local data=system._queued_explosions[index]
        local t=now12()
        if not data or data.explosion_template~=template or data.attacking_unit~=owner
            or data.attacking_unit_owner_unit~=owner or not finite(t) then return end
        local baseline=stamp.baseline
        local rec={kind="discharge_explosion",route=ticket.id_name,serial=baseline.serial,
            created=t,expires=t+5,clock=ticket.generation,simulation=ticket.simulation,index=index,
            token=tostring(data),baseline=baseline,admitted=stamp.created,
            refs=setmetatable({owner=owner,player=ticket.extension._player,session=ticket.session,
                spawner=Managers.state.unit_spawner,ticket=ticket},{__mode="v"})}
        if put12(state.discharge_rows,data,rec,4) then state.discharge_until=rec.expires end
    end
    local function discharge_proc_origin(buff,params)
        local cursor=state.arc_queue
        local data=cursor and cursor.index<cursor.limit and cursor.queue[cursor.index]
        local rec=data and state.discharge_rows[data]
        local ticket=rec and rec.refs.ticket
        if ticket and ticket.penance_discharge15.payment and ticket.start_t
            and params.attacking_unit==rec.refs.owner and params.attack_instigator_unit==rec.refs.owner
            and extension(rec.refs.owner,"buff_system")==buff and live12(rec) then
            return rec
        end
    end
    function state.discharge_before(params,context)
        local rec=state.proc_origins[params]
        state.proc_origins[params]=nil
        if rec and rec.kind=="discharge_explosion" and context.is_server and context.unit==rec.refs.owner
            and context.player==rec.refs.player and HEALTH_ALIVE[params.attacked_unit]
            and live12(rec) then return rec end
    end
    function state.discharge_stat(event,player)
        local rec=state.discharge_proc
        if rec and event==discharge_event and player==rec.refs.player then
            local stamp=child_stat_before(rec,event,1)
            if stamp then stamp.queued_effect=true end
            return stamp
        end
    end
    local function window_projectile(unit,spec,owner)
        if not unit or not ALIVE[unit] then return end
        local projectile=extension(unit,"projectile_damage_system")
        local rec=projectile and state.projectiles[projectile]
        if rec and rec.window==spec and rec.refs.unit==unit and rec.refs.owner==owner
            and rec.parent.throw_dispatch and rec.parent.ability_paid
            and state.projectile_scope(projectile,"fuse") then return rec end
    end
    function state.frag_window_active() return state.windows[frag_window]~=nil end
    function state.frag_damage_origin(unit,instigator,owner,result,profile,damage_type)
        if damage_type~="grenade_frag" or result~="died" or not profile
            or profile.name~="ogryn_grenade" and profile.name~="close_ogryn_grenade" then return end
        local rec=window_projectile(instigator,frag_window,owner)
        if rec then return {rec=rec,target=unit} end
    end
    local function queue_window_origin(buff,event,params)
        local rec
        if event==proc_events.on_grenade_thrown then
            rec=state.window_throw
            if rec and params.unit~=rec.refs.player then return end
        elseif event==proc_events.on_damage_dealt then
            local tick=state.fire_tick
            if params.damage_profile_name=="fire_grenade_impact" then
                rec=window_projectile(params.attack_instigator_unit,fire_window,params.attacking_unit)
            elseif tick and tick.target==params.attacked_unit and tick.profile==params.damage_profile_name
                and tick.rec.refs.owner==params.attacking_unit and params.attack_instigator_unit==params.attacking_unit then
                rec=tick.rec
            end
        elseif event==proc_events.on_minion_death and params.damage_type=="grenade_frag" then
            local death=state.frag_damage
            if death and death.target==params.dying_unit and death.rec.refs.owner==params.attacking_unit then
                rec=death.rec
            end
        end
        if rec and extension(rec.refs.owner,"buff_system")==buff then
            state.proc_origins[params]=rec
        end
    end
    function state.flash_pending()
        local deadline=state.flash_until
        if not deadline then return false end
        local now=now12()
        if not finite(now) or now>deadline then
            state.flash_until=nil;state.flash_streak=nil;return false
        end
        return true
    end
    function state.wants_queued_proc6(buff,event,params)
        -- The enum belongs to child_observer12, not M.install. The native
        -- parameter table is the exact recycled identity; nil is not a key.
        if not proc_capable6 or not buff or buff._is_server~=true or event==nil or type(params)~="table" then return false end
        return state.arc_effect or state.window_throw or state.frag_damage
            or state.arc_queue and state.discharge_until or next(state.windows)
            or state.proc_origins[params] or event==proc_events.on_hit and state.flash_pending()
    end
    function state.queued_proc(buff,event,params)
        if not proc_capable6 or type(params)~="table" then return end
        -- Native recycles param tables. Replace the association at enqueue,
        -- before any later proc can consume the table.
        state.proc_origins[params]=nil
        local scope=event==proc_events.on_hit and state.arc_effect
        local rec=scope and scope.rec
        if rec and rec.arc_event==arc_events.cryptic_weapon_malfunction_on_elite_ranged
            and params.damage_profile and params.damage_profile.name=="arc_grenade_chain_jump_damage"
            and params.attacking_unit==rec.refs.owner and params.attack_instigator_unit==rec.refs.owner
            and extension(rec.refs.owner,"buff_system")==buff then
            state.proc_origins[params]=scope
        elseif event==proc_events.on_hit and state.flash_pending()
            and params.damage_profile and (params.damage_profile.name=="broker_flash_grenade_impact"
                or params.damage_profile.name=="broker_flash_grenade_close" or params.damage_profile.name=="broker_flash_grenade") then
            state.proc_origins[params]=state.flash_origin(buff,params)
        elseif event==proc_events.on_hit and params.damage_profile
            and params.damage_profile.name=="cryptic_discharge_weapon_malfunction_explosion" then
            state.proc_origins[params]=discharge_proc_origin(buff,params)
        elseif state.window_throw or state.frag_damage or event==proc_events.on_damage_dealt and state.windows[fire_window] then
            queue_window_origin(buff,event,params)
        end
    end
    function state.window_granted(spec,params,context)
        if not context.is_server or not context.unit or not context.is_local_unit then return end
        local active=state.windows[spec]
        if active and active.rec.refs.owner==context.unit then state.windows[spec]=nil end
        local rec=state.proc_origins[params]
        state.proc_origins[params]=nil
        if rec and rec.window==spec and live12(rec) and rec.refs.owner==context.unit
            and rec.refs.player==context.player and rec.parent.throw_dispatch and rec.parent.ability_paid then
            return rec
        end
    end
    function state.window_started(spec,data,context)
        local rec=state.window_grant
        local buff=context.buff
        if not rec or rec.window~=spec or not live12(rec) or not context.is_server
            or context.unit~=rec.refs.owner or context.owner_unit~=rec.refs.owner
            or context.player~=rec.refs.player or not buff or buff:template_name()~=spec.tracker
            or data[spec.counter]~=0 then return end
        local index,start=buff:instance_id(),buff:start_time()
        if finite(index) and finite(start) then
            state.windows[spec]={rec=rec,count=0,instance={name=spec.tracker,index=index,start=start,token=tostring(buff)}}
        end
    end
    function state.window_for(spec,context)
        local entry=state.windows[spec]
        if not entry or not context.is_server or not live12(entry.rec) or context.player~=entry.rec.refs.player
            or context.unit~=entry.rec.refs.owner then return end
        local buff=context.buff
        if buff and tostring(buff)==entry.instance.token and buff:instance_id()==entry.instance.index
            and buff:start_time()==entry.instance.start then return entry end
    end
    function state.window_observe(entry,spec,params,data,before)
        local rec=state.proc_origins[params]
        state.proc_origins[params]=nil
        local after=data[spec.counter]
        if before~=entry.count or after~=before and
            (after~=before+1 or not rec or rec.window~=spec or rec.origin~=entry.rec.origin) then
            entry.mixed=true
        end
        entry.count=after
    end
    function state.window_event(event,player,amount)
        local entry=state.window_stop
        if not entry or player~=entry.rec.refs.player or entry.mixed then return end
        local spec=entry.rec.window
        if event~=spec.event or spec==fire_window and (not finite(amount) or amount~=entry.count or amount<=0)
            or spec==frag_window and (not finite(entry.count) or entry.count<25) then return end
        local stamp=child_stat_before(entry.rec,event,spec==fire_window and amount or 1)
        if stamp then stamp.window=entry end
        return stamp
    end
    local fire_profiles={
        flame_grenade_liquid_area="flame_grenade_liquid_area_fire_burning",
        fire_burninating="liquid_area_fire_burning",
    }
    function state.fire_buff_added(buff,template,previous,t,owner)
        if not buff then return end
        if previous==buff then
            -- The same native instance may now contain a second pool's stack.
            state.fire_buffs[buff]=nil
            return
        end
        local area=state.liquid_scope and state.liquid_live(state.liquid_scope)
        local rec=area and area.fire_origin
        if not rec or not live12(rec) or owner~=rec.refs.owner or buff:start_time()~=t
            or buff:template()~=template then return end
        local ctx=buff:template_context()
        if not ctx.is_server or ctx.owner_unit~=owner or ctx.source_item~=area.refs.item then return end
        put12(state.fire_buffs,buff,{rec=rec,created=area.created,expires=area.expires,
            clock=area.clock,simulation=area.simulation,refs=rec.refs,start=t,index=buff:instance_id()},64)
    end
    function state.fire_buff_spec(name) return fire_profiles[name] end
    function state.fire_tick_before(context,profile)
        local buff=context.buff
        local entry=state.fire_buffs[buff]
        if entry and state.windows[fire_window] and live12(entry) and context.is_server
            and context.owner_unit==entry.refs.owner and buff:instance_id()==entry.index
            and buff:start_time()==entry.start then return {rec=entry.rec,target=context.unit,profile=profile} end
    end
    function state.install_windows(hooks,buff_templates)
        for name,profile in pairs(fire_profiles) do
            local damage_profile=profile
            hooks:hook(buff_templates[name],"interval_func",function(func,data,context,template,...)
                local previous=state.fire_tick
                state.fire_tick=state.fire_buffs[context.buff] and guarded(state.fire_tick_before,context,damage_profile) or nil
                local result=func(data,context,template,...)
                state.fire_tick=previous
                return result
            end)
        end
        for _,spec in pairs(window_specs) do
            local window=spec
            local grant,tracker=buff_templates[window.grant],buff_templates[window.tracker]
            hooks:hook(grant,"proc_func",function(func,params,data,context,...)
                local previous=state.window_grant
                state.window_grant=guarded(state.window_granted,window,params,context)
                local result=func(params,data,context,...)
                state.window_grant=previous
                return result
            end)
            hooks:hook_safe(tracker,"start_func",function(data,context)
                if state.window_grant then guarded(state.window_started,window,data,context) end
            end)
            hooks:hook(tracker,"proc_func",function(func,params,data,context,...)
                local entry=guarded(state.window_for,window,context)
                local before=entry and data[window.counter]
                local result=func(params,data,context,...)
                if entry then guarded(state.window_observe,entry,window,params,data,before) end
                return result
            end)
            hooks:hook(tracker,"stop_func",function(func,data,context,...)
                local previous=state.window_stop
                local entry=guarded(state.window_for,window,context)
                state.window_stop=entry and data[window.counter]==entry.count and entry or nil
                local result=func(data,context,...)
                state.window_stop=previous
                if entry and state.windows[window]==entry then state.windows[window]=nil end
                return result
            end)
        end
    end
    function state.install_discharge(hooks,buff_templates)
        assert(type(mod._v47_f_api)=="table" and type(mod._v47_f_api.new)=="function"
            and type(mod._v47_f_gate)=="table" and type(mod._v47_f_gate.emitted)=="function",
            "SmartCombatCore discharge provider required before native settlement")
        local function attach(gate)
            hooks:hook_safe(gate,"emitted",function(_,now,ticket)
                guarded(state.discharge_emitted,now,ticket)
            end)
        end
        attach(mod._v47_f_gate)
        hooks:hook(mod._v47_f_api,"new",function(func,...)
            local gate=func(...)
            attach(gate)
            return gate
        end)
        -- Core owns the only native start hook. Scope the existing child
        -- receipts around its original invocation and restore on native error.
        mod._discharge_native_start42=function(func,action,settings,t,scale,params,...)
            local previous=state.discharge_start
            state.discharge_start=guarded(state.discharge_selected,action,settings,t,params)
            local result=pack6(pcall(func,action,settings,t,scale,params,...))
            state.discharge_start=previous
            if not result[1] then error(result[2],0) end
            return unpack6(result,2,result.n)
        end
        local explosion=require("scripts/utilities/attack/explosion")
        hooks:hook(explosion,"create_explosion",function(func,world,physics,pos,rot,unit,template,...)
            local ticket=state.discharge_start
            local prayer=state.prayer_empowering38
            local holy=state.scope and state.scope.record and state.scope.record.route=="dauntless_holy_grenade"
                and state.scope or nil
            local result=pack6(func(world,physics,pos,rot,unit,template,...))
            if holy then guarded(state.holy_queue52,holy,unit,template,result[1],result[2]) end
            if ticket and type(template)=="table" and template.name=="cryptic_discharge_weapon_malfunction" then
                guarded(state.discharge_explosion,ticket,unit,template,result[1])
            end
            if prayer and guarded(M.prayer_empowering_after38,mod,prayer,unit,template,result[1],result[2]) then
                guarded(state.empowering_queue55,prayer,unit,template,result[1],result[2])
            end
            return unpack6(result,1,result.n)
        end)
        hooks:hook("WeaponSystem","prepare_queued_explosion",function(func,system,...)
            local index,row=func(system,...)
            if row~=nil then
                state.discharge_rows[row]=nil;state.holy_rows52[row]=nil;state.empowering_rows55[row]=nil
            end
            return index,row
        end)
        local native_template=buff_templates.cryptic_discharge_weapon_malfunction
        local native_proc=native_template and native_template.specific_proc_func
        if not proc_capable6 or type(native_proc)~="table" or type(native_proc[proc_events.on_hit])~="function" then
            mod:warning("SMARTFG19 HOTFIX6 discharge proc observer UNSUPPORTED_NATIVE_EVENT")
            return
        end
        hooks:hook(native_proc,proc_events.on_hit,function(func,params,data,context,...)
            local previous=state.discharge_proc
            state.discharge_proc=guarded(state.discharge_before,params,context)
            local result=func(params,data,context,...)
            state.discharge_proc=previous
            return result
        end)
    end
    function state.arc_malfunction_before(params,context)
        local profile=params.damage_profile
        if not context.is_server or not profile or not HEALTH_ALIVE[params.attacked_unit] then return end
        if profile.name=="arc_grenade_chain_jump_damage" then
            local scope=state.proc_origins[params]
            state.proc_origins[params]=nil
            local rec=scope and scope.rec
            if rec and finite(scope.effect_id) and live12(rec) and context.unit==rec.refs.owner
                and context.player==rec.refs.player and params.attacking_unit==rec.refs.owner
                and params.attack_instigator_unit==rec.refs.owner then return rec,scope.effect_id end
        elseif profile.name=="arc_grenade" then
            local rec=arc_projectile(params.attack_instigator_unit,context.unit)
            if rec and context.player==rec.refs.player
                and rec.arc_event==arc_events.cryptic_weapon_malfunction_on_elite_ranged then return rec end
        end
    end
    local function kill_child(unit,player)
        local projectile=extension(unit,"projectile_damage_system")
        local rec=projectile and state.projectiles[projectile]
        local spec=rec and rec.kind=="objective_projectile" and kill_projectiles[rec.route]
        if not spec or rec.refs.unit~=unit or player~=rec.refs.player
            or not rec.parent.throw_dispatch or not rec.parent.ability_paid
            or not state.projectile_scope(projectile,"impact")
            or rec.baseline.component~=spec.objective or rec.baseline.slot~="grenade_ability" then return end
        return rec,spec
    end
    -- OFFLINE-16: Barrage is a team-death aggregate, not a local kill receipt.
    -- Bind the one fresh native tracker created within this exact parent start.
    -- Ownership of the parent is established only by the existing paid stance
    -- admission and original objective baseline, never by buff presence alone.
    function state.barrage_pair_begin(context)
        if not context.is_server or not context.is_local_unit or not context.unit
            or not context.player or not context.buff or context.owner_unit~=context.unit
            or context.buff:template_name()~="ogryn_ranged_stance" then return end
        state.barrage_pair=nil
        state.barrage=nil
        return {refs=setmetatable({owner=context.unit,player=context.player,parent=context.buff},{__mode="v"})}
    end
    function state.barrage_pair_child(data,context)
        local pair=state.barrage_scope
        local refs=pair and pair.refs
        local tracker=context.buff
        if not refs or not context.is_server or context.unit~=refs.owner
            or context.owner_unit~=refs.owner or context.player~=refs.player
            or not tracker or tracker:template_name()~="ogryn_kills_during_barrage"
            or data.amount_killed~=0 or data.triggered~=false or data.target_amount~=25 then return end
        if refs.tracker then pair.ambiguous=true;return end
        local index,start=tracker:instance_id(),tracker:start_time()
        if not finite(index) or not finite(start) then return end
        refs.tracker=tracker;refs.data=data
        pair.instance={name="ogryn_kills_during_barrage",index=index,start=start,token=tostring(tracker)}
    end
    function state.barrage_started(r,tx)
        local baseline=tx.penance_progress_before
        local instance=r.effect_instance
        if tx.id~="ogryn_ranged_stance" or not r.ability_paid or not instance
            or instance.kind~="buff" or instance.name~="ogryn_ranged_stance"
            or not baseline or baseline.serial~=tx._sa144_txid or baseline.route~=tx.id
            or baseline.objective~="ogryn_kills_during_barrage_threshold"
            or baseline.component~="kills_achieved_group_barrage_threshold" or baseline.slot~="combat_ability" then return end
        local pair=state.barrage_pair
        local refs=pair and pair.refs
        local buff=extension(tx.unit,"buff_system")
        local active=buff and buff._buffs_by_index[instance.index]
        if not refs or pair.ambiguous or not pair.instance or refs.owner~=tx.unit
            or refs.player~=r.refs.player or not buff or not buff._is_server
            or not active or active~=refs.parent or active:start_time()~=instance.start
            or not refs.tracker or not refs.data or refs.data.amount_killed~=0 or refs.data.triggered~=false then return end
        local tracker=refs.tracker
        if tracker:template_name()~=pair.instance.name or tracker:start_time()~=pair.instance.start
            or tracker:instance_id()~=pair.instance.index then return end
        local registered=false
        for _,native in pairs(buff._buffs_by_index) do
            if native==tracker then registered=true;break end
        end
        local now=now12()
        local duration=tracker:duration()
        local session=Managers.state and Managers.state.game_session
        if not registered or not finite(now) or not finite(duration) or duration<=0 or not session then return end
        refs.buff=buff;refs.session=session;refs.spawner=Managers.state.unit_spawner
        state.barrage={serial=tx._sa144_txid,route=tx.id,baseline=baseline,created=now,
            expires=now+duration,clock=tx.clock_generation24,simulation=tx.simulation_generation24,
            admitted=tx._sa_penance_admitted_at19 or tx.penance_admitted_at,instance=instance,
            tracker=pair.instance,refs=refs,count=0}
        state.barrage_pair=nil
    end
    function state.barrage_for(data,context)
        local rec=state.barrage
        if not rec then return end
        if not live12(rec) then state.barrage=nil;return end
        local refs=rec.refs
        local tracker=context.buff
        if not context.is_server or context.unit~=refs.owner or context.player~=refs.player
            or context.owner_unit~=refs.owner or data~=refs.data or tracker~=refs.tracker
            or not tracker or tracker:start_time()~=rec.tracker.start
            or tracker:instance_id()~=rec.tracker.index then return end
        return rec
    end
    function state.barrage_count(rec,params,data,before)
        local refs=rec.refs
        local parent=refs.parent
        local buff=extension(refs.owner,"buff_system")
        -- The native callback receives all enemy deaths, including team kills.
        -- Do not count team deaths or delayed/unqualified ownership as our
        -- automation effect. Mixed windows remain native-only UNKNOWN.
        if not finite(before) or before~=rec.count or data.amount_killed~=before+1
            or not parent or not buff or buff~=refs.buff or buff._buffs_by_index[rec.instance.index]~=parent
            or parent:start_time()~=rec.instance.start or type(params)~="table"
            or params.attacking_unit~=refs.owner or not params.dying_unit
            or not finite(params.dying_unit_id_or_level_index) then rec.mixed=true end
        rec.count=data.amount_killed
    end
    function state.barrage_event(event,player)
        local rec=state.barrage_update
        local data=rec and rec.refs.data
        if not rec or rec~=state.barrage or not live12(rec) or rec.mixed or rec.event_seen
            or player~=rec.refs.player or event~="hook_ogryn_barrage_end" or not data
            or data.triggered~=false or data.target_amount~=25
            or rec.count~=data.amount_killed or not finite(rec.count) or rec.count<25 then return end
        rec.event_seen=true
        local stamp=child_stat_before(rec,event,1)
        if stamp then stamp.barrage=true end
        return stamp
    end
    function state.install_barrage(hooks,buff_templates)
        local parent=buff_templates.ogryn_ranged_stance
        local tracker=buff_templates.ogryn_kills_during_barrage
        hooks:hook(parent,"start_func",function(func,data,context,...)
            local previous=state.barrage_scope
            local pair=guarded(state.barrage_pair_begin,context)
            state.barrage_scope=pair
            local result=func(data,context,...)
            state.barrage_scope=previous
            if pair and pair.instance and not pair.ambiguous then state.barrage_pair=pair end
            return result
        end)
        hooks:hook_safe(tracker,"start_func",function(data,context)
            if state.barrage_scope then guarded(state.barrage_pair_child,data,context) end
        end)
        hooks:hook(tracker,"proc_func",function(func,params,data,context,...)
            local rec=guarded(state.barrage_for,data,context)
            local before=rec and data.amount_killed
            local result=func(params,data,context,...)
            if rec and not data.triggered then guarded(state.barrage_count,rec,params,data,before) end
            return result
        end)
        hooks:hook(tracker,"update_func",function(func,data,context,...)
            local rec=guarded(state.barrage_for,data,context)
            local previous=state.barrage_update
            state.barrage_update=rec
            local result=func(data,context,...)
            state.barrage_update=previous
            if rec and data.triggered then state.barrage=nil end
            return result
        end)
    end
    local shroudfield_objective="zealot_elite_or_special_kills_with_shroudfield"
    local adamant_objective="adamant_enemies_killed_during_stance"
    local stance_objective={
        zealot_invisibility=shroudfield_objective,zealot_invisibility_improved=shroudfield_objective,
        adamant_stance=adamant_objective,
    }
    local volley_components17={
        veteran_2_weakspot_hits_during_volley_fire_alternate_fire="max_weakspot_hit_during_volley_fire_alternate_fire",
        veteran_2_elite_weakspot_kills_during_volley_fire_alternate_fire="max_elite_weakspot_kill_during_volley_fire_alternate_fire",
    }
    function state.veteran_started(r,tx)
        local baseline,instance=tx.penance_progress_before,r.effect_instance
        if r.veteran_bound17 or not r.ability_paid or not instance or instance.kind~="buff"
            or not baseline or baseline.serial~=tx._sa144_txid or baseline.route~=tx.id
            or baseline.slot~="combat_ability" or volley_components17[baseline.objective]~=baseline.component
            or not finite(instance.duration) or instance.duration<=0 then return end
        local owner=tx.unit
        local talent=extension(owner,"talent_system")
        local rules=require("scripts/settings/ability/special_rules_settings").special_rules
        local selected=talent and (talent:has_special_rule(rules.veteran_combat_ability_ogryn_outlines)
            and "veteran_combat_ability_stance_master_increased_duration" or "veteran_combat_ability_stance_master")
        if selected~=instance.name then return end
        local buff=extension(owner,"buff_system")
        local active=buff and buff._buffs_by_index[instance.index]
        local now=now12()
        local session=Managers.state and Managers.state.game_session
        if not active or not buff._is_server or active:template_name()~=selected
            or active:start_time()~=instance.start or active:finished() or not finite(now) or not session then return end
        r.veteran_bound17=true
        state.veteran={serial=tx._sa144_txid,route=tx.id,baseline=baseline,created=now,
            expires=now+instance.duration,clock=tx.clock_generation24,simulation=tx.simulation_generation24,
            admitted=tx._sa_penance_admitted_at19 or tx.penance_admitted_at,instance=instance,
            refs=setmetatable({owner=owner,player=r.refs.player,buff=buff,instance=active,session=session,
                spawner=Managers.state.unit_spawner},{__mode="v"})}
    end
    function state.veteran_live()
        local rec=state.veteran
        if not rec then return end
        local refs,instance=rec.refs,rec.instance
        local buff=refs.owner and extension(refs.owner,"buff_system")
        local ability=refs.owner and extension(refs.owner,"ability_system")
        local active=refs.instance
        if not live12(rec) or not buff or buff~=refs.buff or not active or not ability
            or ability:ability_name("combat_ability")~=rec.route
            or buff._buffs_by_index[instance.index]~=active or active:start_time()~=instance.start
            or active:template_name()~=instance.name or active:finished() then
            state.veteran=nil;return
        end
        return rec
    end
    function state.veteran_retire(context)
        local rec=state.veteran
        if rec and context.buff==rec.refs.instance then state.veteran=nil end
    end
    function state.veteran_stat(rec,name)
        local stats=Managers.stats
        local key=rec.refs.player:local_player_id()
        if stats and stats:is_tracking_user(key) then return stats:read_user_stat(key,name) end
    end
    function state.veteran_action(action)
        local rec=state.veteran_live()
        if not rec or state.veteran_stat(rec,"volley_fire_active")~=1
            or state.veteran_stat(rec,"alternate_fire_active")~=1 then return end
        local refs=rec.refs
        local weapon=extension(refs.owner,"weapon_system")
        local data=extension(refs.owner,"unit_data_system")
        local handler=weapon and weapon._action_handler
        local lane=handler and handler._registered_components and handler._registered_components.weapon_action
        local read=data and data:read_component("weapon_action")
        local write=data and data:write_component("weapon_action")
        local inventory=data and data:read_component("inventory")
        local slot=inventory and inventory.wielded_slot
        local equipped=weapon and weapon._weapons and weapon._weapons[slot]
        local template=equipped and equipped.weapon_template
        if not read or not write or data.is_resimulating or not lane or lane.component~=write
            or handler._unit~=refs.owner or handler._unit_data_extension~=data or weapon._weapon_action_component~=read
            or slot~="slot_secondary" or read.slot_name~=slot or not template or read.template_name~=template.name
            or lane.running_action~=action or action._player_unit~=refs.owner or action._player~=refs.player
            or action._is_server~=true or action._weapon~=equipped or action._weapon_template~=template
            or action._weapon_extension~=weapon or action._unit_data_extension~=data
            or action._weapon_action_component~=read and action._weapon_action_component~=write
            or equipped.actions[read.current_action_name]~=action
            or template.actions[read.current_action_name]~=action._action_settings then return end
        return {rec=rec,weapon=template.name,action=action,context=read.action_context_id,start=read.start_t}
    end
    function state.veteran_shot_event(player,hit_minion,hit_weakspot)
        local scope=state.veteran_shot
        local rec=scope and scope.rec
        if not rec or player~=rec.refs.player or state.veteran_live()~=rec
            or rec.baseline.component~="max_weakspot_hit_during_volley_fire_alternate_fire"
            or hit_minion~=true or hit_weakspot~=true then return end
        local shot=scope.action._shot_result
        if not shot or not shot.data_valid or shot.hit_minion~=hit_minion or shot.hit_weakspot~=hit_weakspot then return end
        local current=state.veteran_action(scope.action)
        if not current or current.rec~=rec or current.context~=scope.context or current.start~=scope.start then return end
        local stamp=child_stat_before(rec,"hook_ranged_attack_concluded",1)
        if stamp then stamp.veteran=true end
        return stamp
    end
    function state.veteran_damage_before(target,profile,...)
        local scope=state.veteran_attack
        local rec=scope and scope.rec
        if not rec or not profile or not ALIVE[target] or state.veteran_live()~=rec then return end
        local attacker,item,attack_type
        for i=1,select("#",...),2 do
            local key,value=select(i,...),select(i+1,...)
            if key=="attacking_unit" then attacker=value
            elseif key=="item" then item=value
            elseif key=="attack_type" then attack_type=value end
        end
        if attacker~=rec.refs.owner or item~=scope.action._weapon.item or attack_type~="ranged" then return end
        local id=rec.refs.spawner:game_object_id(target)
        if finite(id) and rec.refs.spawner:unit(id)==target then
            return {scope=scope,target=id,profile=profile.name}
        end
    end
    function state.veteran_kill(player,payload)
        local damage=state.veteran_damage
        local scope=damage and damage.scope
        local rec=scope and scope.rec
        if not rec or player~=rec.refs.player or state.veteran_live()~=rec or type(payload)~="table"
            or rec.baseline.component~="max_elite_weakspot_kill_during_volley_fire_alternate_fire"
            or payload.attacking_unit~=rec.refs.owner or payload.weapon_template_name~=scope.weapon
            or payload.target_unit_id~=damage.target or payload.damage_profile_name~=damage.profile
            or payload.attack_type~="ranged" or not payload.attacker_owner_buff_keywords
            or payload.attacker_owner_buff_keywords.veteran_combat_ability_stance~=true then return end
        local current=state.veteran_action(scope.action)
        if not current or current.rec~=rec or current.context~=scope.context or current.start~=scope.start then return end
        local stat=require("scripts/managers/stats/stat_definitions")["elite_weakspot_kill_during_volley_fire_alternate_fire"]
        local breeds=require("scripts/settings/breed/breeds")
        local weakspot=require("scripts/utilities/attack/weakspot")
        local breed=breeds[payload.target_breed_name]
        if not stat.data.breed_lookup[payload.target_breed_name] or not breed
            or not weakspot.hit_weakspot(breed,payload.hit_zone_name,payload.attacking_unit) then return end
        local stamp=child_stat_before(rec,"hook_kill",1)
        if stamp then stamp.veteran=true end
        return stamp
    end
    function state.install_veteran(hooks,buff_templates)
        for _,name in ipairs({"veteran_combat_ability_stance_master","veteran_combat_ability_stance_master_increased_duration"}) do
            local template=buff_templates[name]
            hooks:hook_safe(template,"refresh_func",function(_,context) guarded(state.veteran_retire,context) end)
            hooks:hook_safe(template,"proc_end_func",function(_,context) guarded(state.veteran_retire,context) end)
        end
        -- Concrete inherited copies are hooked; nested calls cannot create a second receipt.
        for _,name in ipairs({"ActionShootHitScan","ActionShootPellets","ActionShootProjectile"}) do
            hooks:hook(name,"_handle_shot_concluded_stats",function(func,action,...)
                local previous=state.veteran_shot
                state.veteran_shot=state.veteran and guarded(state.veteran_action,action) or nil
                local result=pack6(pcall(func,action,...))
                state.veteran_shot=previous
                if not result[1] then error(result[2],0) end
                return unpack6(result,2,result.n)
            end)
        end
        -- A delayed projectile kill is deliberately not inferred from a live stance.
        -- R6: `_shoot` is shared with Core's IO shot observer under the same
        -- DMF identity; register through the Core multiplexer.
        for _,name in ipairs({"ActionShootHitScan","ActionShootPellets"}) do
            local function register6(cls,method,fn)
                if type(hooks._smart_hook_mux146)=="function" then
                    return hooks._smart_hook_mux146("hook",cls,method,"veteran_stance",fn)
                end
                return hooks:hook(cls,method,fn)
            end
            register6(name,"_shoot",function(func,action,...)
                local previous=state.veteran_attack
                state.veteran_attack=state.veteran and guarded(state.veteran_action,action) or nil
                local result=pack6(pcall(func,action,...))
                state.veteran_attack=previous
                if not result[1] then error(result[2],0) end
                return unpack6(result,2,result.n)
            end)
        end
    end
    function state.stance_started(r,tx)
        if tx.id=="veteran_combat_ability_stance" or tx.id=="veteran_combat_ability_stance_improved" then
            state.veteran_started(r,tx);return
        end
        if tx.id=="ogryn_ranged_stance" then state.barrage_started(r,tx);return end
        local objective=stance_objective[tx.id]
        local baseline=tx.penance_progress_before
        local instance=r.effect_instance
        if not objective or not r.ability_paid or not instance or instance.kind~="buff"
            or not finite(instance.duration) or instance.duration<=0 or not baseline
            or baseline.serial~=tx._sa144_txid or baseline.route~=tx.id or baseline.objective~=objective
            or baseline.component~=objective or baseline.slot~="combat_ability" then return end
        local buff=extension(tx.unit,"buff_system")
        local active=buff and buff._buffs_by_index[instance.index]
        local now=now12()
        local session=Managers.state and Managers.state.game_session
        if not active or not buff._is_server or active:template_name()~=instance.name
            or active:start_time()~=instance.start or not finite(now) or not session then return end
        local spawner=Managers.state.unit_spawner
        state.stance={serial=tx._sa144_txid,route=tx.id,baseline=baseline,created=now,
            expires=now+instance.duration,clock=tx.clock_generation24,simulation=tx.simulation_generation24,
            admitted=tx._sa_penance_admitted_at19 or tx.penance_admitted_at,instance=instance,
            refs=setmetatable({owner=tx.unit,player=r.refs.player,buff=buff,instance=active,session=session,
                spawner=spawner},{__mode="v"})}
    end
    function state.claw_begin(action,target,profile,other_profile)
        local tx=receipt_tx(mod,action)
        local r=tx and tx._sa_settlement19
        local baseline=tx and tx.penance_progress_before
        local instance=r and r.effect_instance
        if not current(mod,r,tx) or r.kind~="cryptic_chordclaw_activation" or not r.ability_paid
            or not r.activation_chain_terminal or not r.powered_started
            or r.powered_context~=r.last_context or r.powered_start~=r.last_start
            or not baseline or baseline.serial~=tx._sa144_txid or baseline.route~=tx.id
            or baseline.objective~="cryptic_chordclaw_kills_combo" or baseline.slot~="combat_ability"
            or baseline.component~="cryptic_chordclaw_kills_within_time"
            or not instance or instance.kind~="buff" or instance.name~="cryptic_chordclaw"
            or not finite(instance.duration) or instance.duration<=0 or not action._is_server
            or not target or not ALIVE[target] or not profile then return end
        local owner=activation_action(mod,r,tx,action,false)
        if not owner or owner.template.name~="cryptic_transonic_claw" then return end
        local buff=extension(tx.unit,"buff_system")
        local active=buff and buff._buffs_by_index[instance.index]
        if not active or not buff._is_server or active:finished() or active:template_name()~=instance.name
            or active:start_time()~=instance.start then return end
        local spawner=Managers.state and Managers.state.unit_spawner
        local session=Managers.state and Managers.state.game_session
        local t=now12()
        local id=spawner and spawner:game_object_id(target)
        if not finite(id) or spawner:unit(id)~=target or not session or not finite(t) then return end
        local rec={serial=tx._sa144_txid,route=tx.id,baseline=baseline,created=t,
            expires=t+instance.duration,clock=tx.clock_generation24,simulation=tx.simulation_generation24,
            admitted=tx._sa_penance_admitted_at19 or tx.penance_admitted_at,instance=instance,
            refs=setmetatable({owner=tx.unit,player=owner.player,buff=buff,instance=active,
                session=session,spawner=spawner},{__mode="v"})}
        return {rec=rec,r=r,tx=tx,action=action,target=id,profile=profile.name,
            other=other_profile and other_profile.name,context=r.powered_context,start=r.powered_start}
    end
    function state.claw_kill(player,payload)
        local scope=state.claw_attack
        local rec=scope and scope.rec
        if not rec or scope.kill_seen or not live12(rec) or player~=rec.refs.player or type(payload)~="table"
            or payload.attacking_unit~=rec.refs.owner or payload.weapon_template_name~="cryptic_transonic_claw"
            or payload.attack_type~="melee" or payload.target_unit_id~=scope.target
            or payload.damage_profile_name~=scope.profile and payload.damage_profile_name~=scope.other then return end
        local breed=require("scripts/settings/breed/breeds")[payload.target_breed_name]
        if breed and breed.tags and breed.tags.elite then scope.kill_seen=true end
    end
    function state.claw_event(player)
        local scope=state.claw_attack
        local rec=scope and scope.rec
        -- Pinned stat definitions contain the event and its delayed decrement,
        -- but no producer. Observe it only if the host actually emits it in
        -- this exact kill scope. Never synthesize the event or the window.
        if not rec or not scope.kill_seen or scope.event_seen or player~=rec.refs.player or not live12(rec)
            or scope.r.powered_context~=scope.context or scope.r.powered_start~=scope.start
            or not activation_action(mod,scope.r,scope.tx,scope.action,false) then return end
        local refs,instance=rec.refs,rec.instance
        local active=refs.instance
        if not active or active:finished() or refs.buff._buffs_by_index[instance.index]~=active
            or active:start_time()~=instance.start then return end
        scope.event_seen=true
        local stamp=child_stat_before(rec,"hook_elite_chordclaw_kills",1)
        if stamp then stamp.claw=scope end
        return stamp
    end
    function state.install_claw(hooks)
        -- One Core registration in SmartMeleeSwingTelemetry; registering a
        -- second handler for the same object/method replaces the first in DMF.
        -- The delegate is available even when melee telemetry is disabled.
        hooks._sa_claw_contact43=function(func,action,profile,target,...)
            local previous=state.claw_attack
            state.claw_attack=action._weapon_template and action._weapon_template.name=="cryptic_transonic_claw"
                and guarded(state.claw_begin,action,target,profile) or nil
            local result=pack6(pcall(func,action,profile,target,...))
            state.claw_attack=previous
            if not result[1] then error(result[2],0) end
            return unpack6(result,2,result.n)
        end
        hooks:hook("ActionSweep","_update_hit_stickyness",function(func,action,dt,t,component,settings,...)
            local previous=state.claw_attack
            local damage=settings and settings.damage
            state.claw_attack=damage and action._weapon_template and action._weapon_template.name=="cryptic_transonic_claw"
                and guarded(state.claw_begin,action,component.sweep_aborted_unit,damage.damage_profile,damage.last_damage_profile) or nil
            local result=pack6(pcall(func,action,dt,t,component,settings,...))
            state.claw_attack=previous
            if not result[1] then error(result[2],0) end
            return unpack6(result,2,result.n)
        end)
    end
    local function stance_kill(player,payload)
        local rec=state.stance
        if not rec or player~=rec.refs.player or type(payload)~="table" then return end
        if not live12(rec) then state.stance=nil;return end
        local ref,instance=rec.refs,rec.instance
        local buff=ALIVE[ref.owner] and extension(ref.owner,"buff_system")
        local active=ref.instance
        if not buff or buff~=ref.buff or not active
            or buff._buffs_by_index[instance.index]~=active or active:start_time()~=instance.start then
            state.stance=nil
            return
        end
        if payload.attacking_unit~=ref.owner then return end
        if rec.baseline.objective==shroudfield_objective then
            local stats=require("scripts/managers/stats/stat_definitions")
            local breeds=stats[shroudfield_objective].data.breed_lookup
            if payload.is_backstab~=true or not breeds[payload.target_breed_name] then return end
        elseif not payload.attacker_owner_buff_keywords
            or payload.attacker_owner_buff_keywords.adamant_hunt_stance~=true then return end
        local stamp=child_stat_before(rec,"hook_kill",1)
        if stamp then stamp.stance=true end
        return stamp
    end
    function state.missile_damage_before(target,profile,...)
        local scope=state.scope
        local cursor=state.arc_queue
        local data=cursor and cursor.index<cursor.limit and cursor.queue[cursor.index]
        local rec=scope and scope.record
        if data and (profile==data.explosion_template.damage_profile or profile==data.explosion_template.close_damage_profile) then
            local origin=data.attacking_unit
            local projectile=origin and ALIVE[origin] and extension(origin,"projectile_damage_system")
            local blast=projectile and state.projectiles[projectile]
            if blast and blast.missile and blast.refs.unit==origin and blast.refs.owner==data.attacking_unit_owner_unit
                and data.explosion_template==blast.refs.template.damage.fuse.explosion_template
                and state.projectile_scope(projectile,"fuse") then rec=blast end
        end
        if not rec or not rec.missile or not rec.parent.missile_dispatch or not rec.parent.missile_paid
            or not live12(rec) or not ALIVE[target] then return end
        if profile.name=="broker_missile_launcher_impact"
            and (not scope or scope.record~=rec or scope.settings~=rec.refs.template.damage.impact) then return end
        for i=1,select("#",...),2 do
            if select(i,...)=="attacking_unit" then
                if select(i+1,...)~=rec.refs.unit then return end
                local id=rec.refs.spawner:game_object_id(target)
                if finite(id) then return {rec=rec,target=id,profile=profile.name} end
                return
            end
        end
    end
    local function missile_kill(player,payload)
        local scope=state.missile_attack
        local rec=scope and scope.rec
        if not rec or player~=rec.refs.player or payload.attacking_unit~=rec.refs.owner
            or payload.weapon_template_name~="missile_launcher" or payload.damage_profile_name~=scope.profile
            or payload.target_unit_id~=scope.target then return end
        local breeds=require("scripts/settings/breed/breeds")
        local breed=breeds[payload.target_breed_name]
        local tags=breed and breed.tags
        if tags and (tags.elite or tags.special or tags.monster) then return child_stat_before(rec,"hook_kill",1) end
    end
    function state.kill_event_before(player,payload)
        local missile=type(payload)=="table" and missile_kill(player,payload)
        if missile then return missile end
        local veteran=state.veteran_attack and state.veteran_kill(player,payload)
        if veteran then return veteran end
        local stance=stance_kill(player,payload)
        if stance then return stance end
        local weapon=type(payload)=="table" and payload.weapon_template_name
        if weapon~="krak_grenade" and weapon~="ogryn_grenade_friend_rock"
            and weapon~="ogryn_grenade_box" and weapon~="ogryn_grenade_box_cluster" then return end
        local rec,spec=kill_child(payload.attacking_unit,player)
        if not rec or spec==cluster_projectile or payload.weapon_template_name~=spec.weapon then return end
        if spec.objective==corruptor_objective then
            local impact=state.scope
            if impact and impact.record==rec and impact.settings==rec.refs.template.damage.impact
                and payload.target_breed_name=="corruptor_body" then return child_stat_before(rec,"hook_kill",1) end
            return
        end
        local stat=require("scripts/managers/stats/stat_definitions")[spec.objective]
        local breeds=stat and stat.data.breed_lookup
        if breeds and breeds[payload.target_breed_name] then return child_stat_before(rec,"hook_kill",1) end
    end
    function state.cluster_before(params,data,context,t)
        if not context.is_server or not context.player or context.player~=mod._sa_current_owner18(context.unit) then return end
        local profile=params.damage_profile and params.damage_profile.name
        if profile~="close_adamant_grenade" and profile~="adamant_grenade" then return end
        local previous=state.cluster_streak
        state.cluster_streak=nil
        local rec,spec=kill_child(params.attack_instigator_unit,context.player)
        if not rec or spec~=cluster_projectile or params.attacking_unit~=rec.refs.owner
            or not finite(t) or not finite(data.last_grenade_kill_t) then return end
        local starts=t-data.last_grenade_kill_t>0.25 or data.num_enemies_killed_in_cluster==0
        local same=previous and previous.data[1]==data and previous.rec.origin==rec.origin
            and previous.t==data.last_grenade_kill_t and previous.count==data.num_enemies_killed_in_cluster
        if starts or same then
            return {rec=rec,data=setmetatable({data},{__mode="v"}),t=t,
                count=starts and 1 or previous.count+1}
        end
    end
    function state.cluster_after(streak,data)
        if data.last_grenade_kill_t==streak.t and data.num_enemies_killed_in_cluster==streak.count
            and not data.recorded_cluster then state.cluster_streak=streak end
    end
    function state.cluster_event_before(player)
        local streak=state.cluster_scope
        local data=streak and streak.data[1]
        local rec=streak and streak.rec
        if not data or not live12(rec) or player~=rec.refs.player or data.recorded_cluster
            or data.last_grenade_kill_t~=streak.t or data.num_enemies_killed_in_cluster~=streak.count
            or streak.count~=3 then return end
        return child_stat_before(rec,cluster_event,1)
    end
    local function matches_projectile(rec,instance)
        return rec.index==instance.index and rec.created==instance.start and rec.token==instance.token
    end
    function state.objective_projectile_active(serial,instance,owner)
        for _,entry in pairs(state.windows) do
            local rec=entry.rec
            if rec.serial==serial and rec.refs.owner==owner and matches_projectile(rec,instance)
                and live12(rec) then return true end
        end
        for projectile,rec in pairs(state.projectiles) do
            local origin=rec.origin
            if origin and rec.serial==serial and rec.refs.owner==owner
                and origin.index==instance.index and origin.start==instance.start and origin.token==instance.token
                and state.projectile_scope(projectile,"impact") then return true end
        end
        return false
    end
    function state.projectile_related(serial,instance,owner,origin)
        local spawner=Managers.state and Managers.state.unit_spawner
        local unit=spawner and spawner:unit(instance.index)
        local projectile=extension(unit,"projectile_damage_system")
        local rec=projectile and state.projectiles[projectile]
        local root=rec and rec.origin
        return root and rec.serial==serial and rec.refs.owner==owner and matches_projectile(rec,instance)
            and root.index==origin.index and root.start==origin.start and root.token==origin.token
            and state.projectile_scope(projectile,"impact")~=nil
    end
    function state.box_cluster_scope(projectile,settings)
        local scope=state.scope
        local rec=scope and scope.record
        local impact=rec and rec.refs.template.damage.impact
        if rec and scope.projectile==projectile and scope.settings==impact and settings
            and (rec.route=="ogryn_grenade_box" or rec.route=="ogryn_grenade_box_cluster")
            and rec.kind~="box_cluster_projectile" and rec.parent.throw_dispatch and rec.parent.ability_paid
            and (settings==impact.cluster or settings==impact.conditional_cluster) then
            return {parent=rec,settings=settings,projectile=projectile}
        end
    end
    function state.box_cluster_spawn(scope,spawner,template,unit,id,selected,owner,item,fuse)
        local root,settings=scope.parent,scope.settings
        if not live12(root) or spawner~=root.refs.spawner or not unit or owner~=root.refs.owner
            or not selected or (selected.unit_template_name or "item_projectile")~=template
            or item~=scope.projectile._weapon_item_or_nil or not finite(fuse) or fuse<0
            or not finite(id) or spawner:game_object_id(unit)~=id or spawner:unit(id)~=unit then return end
        local allowed=selected==settings.projectile_template
        for _,entry in ipairs(settings.randomized_settings and settings.randomized_settings.list or {}) do
            if selected==entry.projectile_template then allowed=true;break end
        end
        if not allowed then return end
        local projectile=extension(unit,"projectile_damage_system")
        local t=now12()
        if not projectile or projectile._is_server~=true or projectile._projectile_unit~=unit
            or projectile._owner_unit~=owner or projectile._projectile_template~=selected
            or projectile._fuse_override_time_or_nil~=fuse or not finite(t) then return end
        local rec={serial=root.serial,route=root.route,kind="box_cluster_projectile",created=t,expires=t+45,
            clock=root.clock,simulation=root.simulation,parent=root.parent,admitted=root.admitted,
            index=id,token=tostring(unit),root_index=root.index,root_token=root.token,root_start=root.created,
            refs=setmetatable({owner=owner,player=root.refs.player,session=root.refs.session,spawner=spawner,
                projectile=projectile,unit=unit,template=selected},{__mode="v"})}
        if put12(state.projectiles,projectile,rec) and not root.parent.box_cluster_child14 then
            root.parent.box_cluster_child14=child_instance(rec)
            mod:info("SMARTFG19 box-cluster tx=%s child=%s",tostring(root.serial),selected.name)
        end
    end
    function state.liquid_spawn(scope,spawner,unit,id,template,owner,item)
        local rec=scope and scope.record
        if not rec or not live12(rec) or not scope.settings or template~=scope.settings.liquid_area_template
            or owner~=rec.refs.owner or item~=scope.projectile._weapon_item_or_nil
            or spawner~=rec.refs.spawner or not finite(id) or spawner:game_object_id(unit)~=id then return end
        local liquid=extension(unit,"liquid_area_system")
        local t=now12()
        if not liquid or liquid._unit~=unit or liquid._game_object_id~=id or liquid._source_unit~=owner
            or liquid._optional_source_item~=item or liquid._area_template_name~=template.name
            or liquid._in_liquid_buff_template_name~=template.in_liquid_buff_template_name
            or not finite(t) or not finite(template.life_time) or template.life_time<=0 then return end
        local child={serial=rec.serial,route=rec.route,index=id,token=tostring(unit),
            parent=rec.parent,projectile_index=rec.index,projectile_token=rec.token,projectile_start=rec.created,created=t,
            expires=t+template.life_time+5,clock=rec.clock,simulation=rec.simulation,
            baseline=rec.baseline,admitted=rec.admitted,area=template.name,buff=template.in_liquid_buff_template_name,
            fire_origin=rec.window==fire_window and rec or nil,
            refs=setmetatable({owner=owner,player=rec.refs.player,session=rec.refs.session,
                spawner=spawner,liquid=liquid,unit=unit,item=item},{__mode="v"})}
        if not put12(state.liquids,liquid,child) then return end
        rec.parent.liquid_child12={index=id,token=child.token,start=t,kind="liquid",name=child.area}
        local root=rec.parent.effect_instance
        if rec.route=="broker_tox_grenade" and root and root.kind=="grenade_projectile"
            and root.index==rec.index and root.token==rec.token and root.start==rec.created then
            rec.parent.effect_instance=rec.parent.liquid_child12
        end
        mod:info("SMARTFG19 child-liquid12 tx=%s area=%s spawned=true",tostring(rec.serial),tostring(child.area))
    end
    function state.liquid_live(liquid)
        local rec=state.liquids[liquid]
        if not rec then return end
        local refs=rec.refs
        if not live12(rec) or refs.liquid~=liquid or refs.unit~=liquid._unit
            or refs.owner~=liquid._source_unit or refs.item~=liquid._optional_source_item
            or rec.index~=liquid._game_object_id or refs.spawner:game_object_id(refs.unit)~=rec.index
            or liquid._area_template_name~=rec.area or liquid._in_liquid_buff_template_name~=rec.buff then
            state.liquids[liquid]=nil;return
        end
        return rec
    end
    function state.event_before(event,player,payload)
        local scope=state.liquid_scope
        local rec=scope and state.liquid_live(scope)
        local before=rec and rec.baseline
        if event~="hook_liquid_area_entering_buff_added_on_enemy" or not before
            or (before.objective~="broker_enemies_affected_by_chem_bomb_1"
                and before.objective~="broker_enemies_affected_by_chem_bomb_2")
            or rec.route~="broker_tox_grenade" or rec.area~="broker_tox_grenade"
            or rec.buff~="broker_tox_grenade_in_liquid_buff" or player~=rec.refs.player
            or not rec.parent.throw_dispatch or not rec.parent.ability_paid
            or type(payload)~="table" or payload.source_unit~=rec.refs.owner
            or payload.source_item~=rec.refs.item or payload.area_template_name~=rec.area
            or payload.buff_template_name~=rec.buff or not payload.affected_unit then return end
        local advisor=get_mod("PenanceAdvisor")
        local penance=advisor and advisor.smart_auto_penance
        if not penance or type(penance.charge_event_component19)~="function" then return end
        local value,target,increasing=penance.charge_event_component19(before,rec.refs.owner)
        if not finite(value) or target~=before.component_target or increasing~=true then return end
        return {rec=rec,api=penance,liquid=scope,value=value,target=target,component=before.component}
    end
    function state.event_after(stamp)
        if not stamp or state.liquid_live(stamp.liquid)~=stamp.rec then return end
        local rec=stamp.rec
        local after,target,increasing=stamp.api.charge_event_component19(rec.baseline,rec.refs.owner)
        if finite(after) and after==stamp.value+1 and target==stamp.target and increasing==true
            and type(stamp.api.note_liquid_event12)=="function" then
            local accepted=stamp.api.note_liquid_event12(rec.baseline,{objective=rec.baseline.objective,
                serial=rec.serial,route=rec.route,slot="grenade_ability",owner_token=tostring(rec.refs.owner),
                started=rec.admitted,admitted=true,native_action=true,execution_reported=true,
                settlement=completed(rec.parent) and "LOCAL_NATIVE_ROUTE_SETTLED19" or "LOCAL_EFFECT_OBSERVED12",
                component=stamp.component,before=stamp.value,after=after,target=target,increasing=true,
                event="hook_liquid_area_entering_buff_added_on_enemy",area=rec.area,buff=rec.buff,
                effect_instance={kind="liquid",index=rec.index,token=rec.token,start=rec.created,name=rec.area}})
            if accepted then rec.events=(rec.events or 0)+1 end
        end
    end
    function state.active(serial,instance,owner)
        if instance.kind=="grenade_projectile" then
            for projectile,rec in pairs(state.projectiles) do
                if rec.serial==serial and rec.refs.owner==owner and rec.index==instance.index
                    and rec.token==instance.token and rec.created==instance.start and rec.route==instance.name
                    and state.projectile_scope(projectile,"fuse") then return true end
            end
        end
        for liquid,rec in pairs(state.liquids) do
            local same=instance.kind=="liquid" and rec.index==instance.index and rec.token==instance.token
                and rec.created==instance.start and rec.area==instance.name
            local descendant=instance.kind=="grenade_projectile" and rec.projectile_index==instance.index
                and rec.projectile_token==instance.token and rec.projectile_start==instance.start
                and rec.route==instance.name
            if rec.serial==serial and rec.refs.owner==owner and (same or descendant)
                and state.liquid_live(liquid)==rec then return true end
        end
        return false
    end
    function state.smoke_active(serial,instance,owner)
        if instance.kind=="smoke_projectile" then
            for projectile,rec in pairs(state.projectiles) do
                if rec.serial==serial and rec.route=="veteran_smoke_grenade" and rec.refs.owner==owner
                    and state.projectile_scope(projectile,"fuse") then return true end
            end
        end
        for unit,rec in pairs(state.deployables) do
            if rec.serial==serial and rec.kind=="smoke_fog" and rec.refs.owner==owner and child_live(unit)==rec then
                local fog=rec.refs.effect
                if fog and fog.is_expired==false then return true end
            end
        end
        return false
    end
    function state.smoke_related(serial,instance,owner,origin)
        local spawner=Managers.state and Managers.state.unit_spawner
        local unit=spawner and spawner:unit(instance.index)
        local rec=unit and child_live(unit)
        return rec and rec.kind=="smoke_fog" and rec.serial==serial and rec.refs.owner==owner
            and rec.created==instance.start and rec.token==instance.token and rec.parent.effect_instance
            and rec.parent.effect_instance.kind==origin.kind and rec.parent.effect_instance.index==origin.index
            and rec.parent.effect_instance.start==origin.start and rec.parent.effect_instance.token==origin.token
    end
    function state.projectile_destroy(projectile)
        local rec=state.projectiles[projectile]
        if rec then
            if state.projectile_scope(projectile,"fuse") then
                rec.parent.projectile_terminal12="NATIVE_DESTROY"
                mod:info("SMARTFG19 child-projectile12 tx=%s terminal=destroy",tostring(rec.serial))
            end
            state.projectiles[projectile]=nil
        end
    end
    function state.liquid_destroy(liquid)
        local rec=state.liquid_live(liquid)
        if rec then
            rec.parent.liquid_terminal12="NATIVE_DESTROY"
            mod:info("SMARTFG19 child-liquid12 tx=%s terminal=destroy attributed_events=%d",
                tostring(rec.serial),rec.events or 0)
        end
        state.liquids[liquid]=nil
    end
    return state
end
function M.install(mod)
    local api={}
    local children12=child_observer12(mod)
    function api.retire_children12() children12.reset() end
    function api.prayer_summary44(reason)
        local s=mod._sa_stats or {}
        local rows={}
        for _,k in ipairs({"owned_recipient_buff","native_proc_return","recipient_dot_created",
            "recipient_stack_increased","recipient_dot_refreshed","foreign_dot_owner",
            "target_unknown","retired_or_foreign","no_observed_change",
            "protection_owned53","protected_hit_native_event53","revive_request_owned53",
            "revive_native_timer53","revive_native_walking_exit53","holy_cleanse_owned53",
            "holy_cleanse_native_ticks53","holy_cleanse_positive53","holy_cleanse_actual53",
            "holy_cleanse_no_change53","holy_cleanse_unknown53","empowering_owned_queue55",
            "empowering_completed_queue55","empowering_staggers55","empowering_hp_loss55"}) do
            rows[#rows+1]=k..":"..tostring(s["prayer44_"..k] or 0)
        end
        mod:info("SMARTFG44 PRAYER_HOLY reason=%s %s unqualified_damage=UNOBSERVED",tostring(reason),table.concat(rows,","))
    end
    function api.liquid_active12(serial,instance,owner)
        return guarded(children12.active,serial,instance,owner)==true
    end
    function api.effect_active13(serial,instance,owner)
        if instance.kind=="smoke_fog" or instance.kind=="smoke_projectile" then
            return guarded(children12.smoke_active,serial,instance,owner)==true
        elseif instance.kind=="shock_mine" then
            return guarded(children12.mine_active,serial,instance,owner)==true
        elseif instance.kind=="objective_projectile" then
            return guarded(children12.objective_projectile_active,serial,instance,owner)==true
        end
        return guarded(children12.effect_active,serial,instance,owner)==true
    end
    function api.smoke_related13(serial,instance,owner,origin)
        return guarded(children12.smoke_related,serial,instance,owner,origin)==true
    end
    function api.projectile_related14(serial,instance,owner,origin)
        return guarded(children12.projectile_related,serial,instance,owner,origin)==true
    end
    local function capture(tx,input,raw,fixed)
        local root,expected,kind,chain=route(tx,input,raw)
        if not root or not finite(fixed) or tx._sa_settlement19 then return end
        local o=owner(mod,tx)
        if not o or not o.template.actions[root] or not o.template.actions[expected]
            or o.template.actions[expected].kind~=kind or not next_context(o.read.action_context_id) then return end
        local r={root=root,expected=expected,kind=kind,chain=chain,
            raw=raw,fixed=fixed,context=o.read.action_context_id,previous=o.read.current_action_name,
            refs=o,payment="UNKNOWN",ability_id=tx.id}
        if kind=="throw_grenade" then
            local inv=o.data:read_component("inventory")
            local previous=inv and inv.previously_wielded_weapon_slot
            local previous_weapon=previous and o.weapon._weapons[previous]
            if (previous~="slot_primary" and previous~="slot_secondary") or not previous_weapon
                or (tx.previous and tx.previous~=previous) then return end
            r.throw_previous_slot48=previous
            r.refs.throw_previous_weapon48=previous_weapon
            if tx.id=="dauntless_holy_grenade" then
                r.holy_previous_slot35=previous
                r.refs.holy_previous_weapon35=previous_weapon
            end
        end
        tx._sa_settlement19=r
    end
    function api.capture(tx,input,raw,fixed) guarded(capture,tx,input,raw,fixed) end
    local function capture_activation(tx,raw,fixed,hold)
        local kind=activation_kind(tx)
        if not kind or not finite(fixed) or tx._sa_settlement19 or tx._sa_admission24~="ACCEPTED" then return end
        local o=activation_owner(mod,tx,nil,true)
        if not o or not next_context(o.read.action_context_id) then return end
        local r={activation19=true,kind=kind,raw=raw,fixed=fixed,context=o.read.action_context_id,
            refs=o,payment="UNKNOWN",release_owned=hold~=true,buff_before={}}
        r.ability_id=tx.id
        r.quick=tx.def.kind=="item_quick" or tx.def.kind=="quick_flash"
        r.slot=r.quick and o.read.slot_name or nil
        if r.quick and (raw~=tx.native_input_key24 or raw~=tx.def.slot.."_pressed"
            or o.data:read_component("inventory").wielded_slot~=r.slot
            or o.read.template_name~=o.template.name) then return end
        if kind=="dauntless_prayer" then
            local inv=o.data:read_component("inventory")
            local previous=inv and inv.wielded_slot
            local previous_weapon=previous and o.weapon._weapons[previous]
            if (previous~="slot_primary" and previous~="slot_secondary") or not previous_weapon then return end
            r.prayer_previous_slot35=previous
            r.refs.prayer_previous_weapon35=previous_weapon
        end
        tx._sa_settlement19=r
        buff_snapshot(r,o,nil,true)
    end
    function api.capture_activation(tx,raw,fixed,hold) guarded(capture_activation,tx,raw,fixed,hold) end
    function api.note_release(tx)
        local r=tx and tx._sa_settlement19
        if r and r.activation19 and generations(mod,tx) then r.release_owned=true end
    end
    local function read(tx)
        local r=tx and tx._sa_settlement19
        if not r or not generations(mod,tx) then return end
        if r.activation19 then
            if r.rejected or not activation_owner(mod,tx,r,r.terminal or not r.last_name) then return end
            if r.kind=="dauntless_prayer" and r.started then
                if not r.effect_instance then buff_snapshot(r,r.refs,r.refs.action,false) end
                if r.prayer_effect_status37~="ALL_EXPECTED_BUFFS_OBSERVED" then
                    M.prayer_effect_snapshot35(r,r.refs,nil,tx.unit,false)
                end
            end
            -- Prayer return is attributed only by the selected native return
            -- action and its fixed-update readback. A later manual swap to
            -- the same previous weapon is not a native return receipt.
            r.native_running=not r.terminal and r.last_name~=nil
                and activation_action(mod,r,tx,r.refs.lane.running_action,false)~=nil
            r.lifecycle_settled38=M.lifecycle_settled38(r)
            r.completed=completed(r)
            return r
        elseif not r.terminal then
            if not owner(mod,tx,r.refs) then return end
        else
            -- Native unwield after emission is legal. The terminal witness
            -- was captured with the exact still-registered old action.
            local player,targeting=mod._sa_current_owner18(tx.unit)
            local ability=extension(tx.unit,"ability_system")
            if not generations(mod,tx) or player~=r.refs.player or targeting~=r.refs.targeting
                or extension(tx.unit,"unit_data_system")~=r.refs.data
                or ability~=r.refs.ability or extension(tx.unit,"weapon_system")~=r.refs.weapon
                or not ability or ability:equipped_ability_name(tx.def.slot)~=tx.id
                or ability:get_target_ability_resource_pool(tx.def.slot)~=tx.pool then return end
        end
        -- Holy requires the exact native fixed-update transition from its
        -- selected slot. Seeing the old weapon again may be a manual swap.
        if r.terminal and r.kind=="throw_grenade" and r.ability_id~="dauntless_holy_grenade"
            and r.return_started==true and r.throw_previous_slot48 then
            local inv=r.refs.data:read_component("inventory")
            local prev=r.refs.throw_previous_weapon48
            if prev and inv.wielded_slot==r.throw_previous_slot48
                and r.refs.weapon._weapons[r.throw_previous_slot48]==prev then
                r.return_terminal13="NATIVE_PREVIOUS_SLOT_WIELDED"
            end
        end
        r.lifecycle_settled38=M.lifecycle_settled38(r)
        r.completed=completed(r)
        return r
    end
    function api.read(tx) return guarded(read,tx) end
    function api.paid_return44(tx)
        local r=tx and api.read(tx)
        return M.paid_return44(r)
    end
    function api.retire() mod._sa_passive_settlement19=nil end
    function api.retain(tx,now)
        local r=tx and api.read(tx)
        if not r or r.rejected or not (r.started or r.precast_cancel38 and r.return_started) or not finite(now)
            or r.terminal and not M.awaiting_return38(r,tx) then return false end
        local old=mod._sa_passive_settlement19
        if old and generations(mod,old) then return false end
        -- Only scalar transaction fields, immutable definition and weak
        -- receipt references survive the input transaction. No target, plan,
        -- camera or held-input state is retained.
        local weak=setmetatable({unit=tx.unit},{__mode="v"})
        local p=setmetatable({id=tx.id,def=tx.def,pool=tx.pool,signature=tx.signature,
            native_slot24=tx.native_slot24,input_epoch24=tx.input_epoch24,clock_generation24=tx.clock_generation24,
            simulation_generation24=tx.simulation_generation24,_sa_input_issued=true,
            _sa144_txid=tx._sa144_txid,_sa_settlement19=r,passive19=true,
            -- Existing transaction/ClawState watchdogs bound observation.
            passive_deadline=math.max(now,tx.deadline or now),
            penance_progress_before=tx.penance_progress_before,
            penance_progress_id=tx.penance_progress_id or tx.penance_confirmable and tx.penance_id,
            penance_admitted_at=tx._sa_penance_admitted_at19,
            penance_noted19=tx._sa_penance_noted19,charge_baselines19=tx.charge_baselines19},
            {__index=function(_,k) if k=="unit" then return weak.unit end end})
        if r.kind=="cryptic_chordclaw_activation" then p.passive_deadline=math.max(now,(tx.started or now)+12) end
        -- Existing terminal observation owner can survive the one-frame native
        -- return handoff. This bounds observation only, not cooldown/input.
        if M.awaiting_return38(r,tx) then p.passive_deadline=math.max(p.passive_deadline,now+1) end
        mod._sa_passive_settlement19=p
        return true
    end
    function api.poll(now,unit)
        local tx=mod._sa_passive_settlement19
        if not tx then return false end
        local r=unit==tx.unit and api.read(tx)
        if not r or r.rejected or not finite(now) or now>tx.passive_deadline then
            api.retire();return false
        end
        if r.terminal then
            if M.awaiting_return38(r,tx) then return true end
            if completed(r) and tx.penance_progress_id and tx.penance_progress_before
                and tx.penance_admitted_at and not tx.penance_noted19 then
                local advisor=get_mod("PenanceAdvisor")
                local penance=advisor and advisor.smart_auto_penance
                if penance and type(penance.note_attempt)=="function" then
                    guarded(penance.note_attempt,tx.penance_progress_id,tx.penance_progress_before,{
                        objective=tx.penance_progress_id,admitted=true,native_action=true,
                        execution_reported=true,settlement="LOCAL_NATIVE_ROUTE_SETTLED19",
                        serial=tx._sa144_txid,started=tx.penance_admitted_at,route=tx.id,
                        effect_instance=r.effect_instance,owner_token=tostring(tx.unit),slot=tx.def.slot})
                end
            end
            local paid_return=M.paid_return44(r) and tx.id or nil
            api.summary(tx)
            api.retire();return false,paid_return
        end
        local live=r.native_running==true
        if not r.activation19 then
            local action=r.refs.action
            local o,c=guarded(readback,r,action,mod,tx,false)
            live=o~=nil and c.action_context_id==r.action_context and c.start_t==r.started
        end
        if not live then
            -- The original native lane has retired or changed generation.
            -- Do not keep suppressing new requests and do not invent a finish.
            api.summary(tx);api.retire();return false
        end
        -- Suppress only new automatic F/G admission while this exact native
        -- transaction is unresolved. Other native input stays untouched.
        return true
    end
    function api.summary(tx)
        local r=tx and tx._sa_settlement19
        if not r then return end
        local charge=r.charge_event19
        if charge and not r.charge_noted19 and r.started and r.ability_paid and tx.charge_baselines19 then
            local before=tx.charge_baselines19[charge.objective]
            local advisor=get_mod("PenanceAdvisor")
            local penance=advisor and advisor.smart_auto_penance
            local admitted=tx._sa_penance_admitted_at19 or tx.penance_admitted_at
            if before and admitted and penance and type(penance.note_attempt)=="function" then
                r.charge_noted19=guarded(penance.note_attempt,charge.objective,before,{
                    objective=charge.objective,admitted=true,native_action=true,execution_reported=true,
                    settlement="NATIVE_CHARGE_EVENT19",serial=tx._sa144_txid,started=admitted,
                    route=tx.id,owner_token=tostring(tx.unit),slot=tx.def.slot,
                    charge_event19=charge,actual_debit19=r.payment_charge_debit,payment19=r.payment})==true
            end
        end
        mod:info("SMARTFG19 tx=%s route=%s started=%s payment=%s brain_dispatch=%s channel_update=%s host_chain_dispatch=%s throw_dispatch=%s placement=%s terminal=%s completed=%s",
            tostring(tx._sa144_txid),r.kind,tostring(r.started~=nil),r.payment,
            tostring(r.brain_dispatch==true),tostring(r.channel_update==true),
            tostring(r.host_chain_dispatch==true),tostring(r.throw_dispatch==true),
            tostring(r.placement==true),tostring(r.terminal_reason or "UNKNOWN"),tostring(completed(r)))
        if r.activation19 then
            mod:info("SMARTFG19 activation=%s native_local=%s effect_instance=%s host_channel=%s channel_ticks=%s terminal=%s",
                r.kind,tostring(r.local_activation==true),tostring(r.effect_instance and r.effect_instance.name or "UNKNOWN"),
                tostring(r.host_channel==true),tostring(r.channel_ticks or "UNKNOWN"),tostring(r.terminal_reason or "UNKNOWN"))
        end
        if r.kind=="cryptic_chordclaw_activation" then
            mod:info("SMARTFG19 claw primer=%s powered_actions=%d powered_terminals=%d native_contacts=%s host_kills=%s powered_last=%s terminal=%s",
                tostring(r.activation_chain_terminal==true),r.powered_count or 0,r.powered_terminal_count or 0,
                tostring(r.powered_native_contacts or "UNKNOWN"),tostring(r.powered_host_kills or "UNKNOWN"),
                tostring(r.powered_terminal_reason or "UNKNOWN"),tostring(r.terminal_reason or "UNKNOWN"))
        elseif r.kind=="spawn_projectile" or r.kind=="place_deployable" or r.kind=="use_syringe" then
            mod:info("SMARTFG19 special route=%s local_dispatch=%s host_dispatch=%s host_deploy=%s self_use=%s terminal=%s",
                tostring(tx.id),tostring(r.projectile_local_dispatch==true),tostring(r.projectile_host_dispatch==true),
                tostring(r.deployment_host==true),tostring(r.syringe_used==true),tostring(r.terminal_reason or "UNKNOWN"))
        end
        if r.ability_id=="dauntless_prayer" or r.ability_id=="dauntless_holy_grenade" then
            mod:info("SMARTFG38 lifecycle=%s return=%s native_debit=%s explicit_credits=%s credit_count=%s foreign_refresh=%s healing_callbacks=%s healing_actual=%s revive_request=%s",
                tostring(r.lifecycle_settled38==true),tostring(r.return_terminal13 or "UNKNOWN"),
                tostring(r.payment_resource_debit or "UNKNOWN"),tostring(r.pool_credit_amount38 or "UNOBSERVED"),
                tostring(r.pool_credit_count38 or "UNOBSERVED"),tostring(r.prayer_foreign_refresh38 or "UNOBSERVED"),
                tostring(r.prayer_heal_count38 or "UNOBSERVED"),tostring(r.prayer_heal_actual38 or "UNOBSERVED"),
                tostring(r.prayer_revive_request38==true))
            mod:info("SMARTFG38 empowering_dispatch=%s holy_dispatch=%s precast_cancel=%s",
                tostring(r.prayer_empowering_dispatch38 or "UNOBSERVED"),tostring(r.holy_dispatch38 or "UNOBSERVED"),
                tostring(r.precast_cancel38==true))
        end
        if r.kind=="dauntless_prayer" then
            local counts=r.prayer_apply_counts56 or {}
            mod:info("SMARTFG56 prayer_apply_host_created=%d host_refreshed=%d foreign_refreshed=%d local_effect_authority=%s recipient_status=%s",
                counts.HOST_CREATED_OWN or 0,counts.HOST_REFRESHED_OWN or 0,counts.HOST_REFRESHED_FOREIGN or 0,
                tostring(r.effect_instance and r.effect_instance.authority56 or "UNKNOWN"),
                tostring(r.prayer_effect_status37 or "UNKNOWN"))
        end
        if r.kind=="throw_grenade" then
            mod:info("SMARTFG19 throw_host_children=%s child_effect=UNKNOWN",
                r.throw_children11 and tostring(#r.throw_children11) or "UNKNOWN")
        end
        if r.kind=="shoot_projectile" then
            mod:info("SMARTFG19 missile_dispatch=%s host_child=%s exact_debit=%s",
                tostring(r.missile_dispatch==true),tostring(r.missile_host_child15~=nil),tostring(r.missile_debit or "UNKNOWN"))
        end
    end
    mod._sa_settlement19=api
    -- The native handler is the existing selected-action boundary. This
    -- preserves class-copy semantics and direct finish-paid ability calls.
    -- R8 audit: SmartSupport observes the same function under this DMF
    -- identity; register through the Core multiplexer (one DMF hook).
    local start_action_r8=mod._smart_hook_mux146 and function(fn)
        return mod._smart_hook_mux146("hook","ActionHandler","start_action","abilities_activation",fn)
    end or function(fn) return mod:hook("ActionHandler","start_action",fn) end
    start_action_r8(function(func,handler,id,objects,name,params,settings,raw,t,transition,conditions,automatic,...)
        local returning=guarded(children12.select_return,handler,id,objects,name,settings,raw,t,transition,automatic)
        local r,tx=guarded(activation_select,mod,handler,id,objects,name,settings,raw,t,transition,automatic)
        func(handler,id,objects,name,params,settings,raw,t,transition,conditions,automatic,...)
        if r then
            guarded(activation_started,mod,r,tx)
            if r.kind=="dauntless_prayer" and r.last_final then
                guarded(M.remember_prayer_holy44,mod,children12,r,tx)
                guarded(remember_protection53,mod,children12,r,tx)
            end
            if r.last_final and r.kind=="ordinary" then guarded(children12.stance_started,r,tx) end
            if r.last_final and r.ability_id=="cryptic_force_field" and r.effect_instance then
                local action=r.refs.action
                if action and action._shield_game_object_id==r.effect_instance.index then
                    guarded(children12.field_spawn,r,tx,action._shield_unit,"personal_force_field")
                end
            end
        end
        if returning then guarded(children12.start_return,returning) end
        if id=="weapon_action" then guarded(missile_stage_started,mod,handler,name) end
    end)
    mod:hook("ActionHandler","_finish_action",function(func,handler,lane,reason,data,t,next_params,...)
        local r,tx=guarded(activation_finish_before,mod,handler,lane,reason,t,next_params)
        local holy=guarded(M.holy_aim_stop_before71,mod,handler,lane,reason,t,next_params)
        func(handler,lane,reason,data,t,next_params,...)
        guarded(M.holy_aim_stop_after71,mod,holy)
        if r then
            guarded(activation_finish_after,mod,r,tx,reason,t)
            if r.kind=="ordinary" and r.terminal_reason=="action_complete" then
                guarded(children12.stance_started,r,tx)
            end
        end
    end)
    mod:hook("PlayerUnitAbilityExtension","consume_ability_usage_cost",function(func,ability,slot,override,multiplier,...)
        local r,tx=guarded(activation_cost_before,mod,ability,slot,override,multiplier)
        local previous=children12.discharge_cost
        local cost=children12.discharge_start and guarded(children12.discharge_pay_before,ability,slot,override,multiplier)
        children12.discharge_cost=cost or nil
        local result=pack6(func(ability,slot,override,multiplier,...))
        children12.discharge_cost=previous
        if cost then guarded(children12.discharge_pay_after,cost,ability,result[1],result[2]) end
        guarded(activation_cost_after,mod,r,tx,ability,result[1],result[2],result[3])
        guarded(M.capture_wrapped_cost38,mod,children12.resource_cost38,ability,slot,result)
        return unpack6(result,1,result.n)
    end)
    -- Explicit native restoration is an independent credit, not a presumed
    -- cast refund. Preserve all returns (resource/charge variants differ).
    mod:hook("PlayerUnitAbilityExtension","restore_ability_resource",function(func,ability,slot,...)
        local stamp=guarded(M.credit_before38,mod,ability,slot)
        local result=pack6(func(ability,slot,...))
        if stamp then guarded(M.credit_after38,mod,stamp,ability,result) end
        return unpack6(result,1,result.n)
    end)
    mod:hook("StatsManager","record_private",function(func,manager,event,player,...)
        if event=="hook_dauntless_prayer_protect_allies" then
            local protection=children12.protection_scope53
            local exact=protection and protection.rec.refs.player==player
                and guarded(prayer_buff_live53,mod,children12.prayer_protection53,"dauntless_prayer",protection.buff,protection.rec)
            local advisor=get_mod("PenanceAdvisor")
            local api=advisor and advisor.smart_auto_penance
            local refresh=api and type(api.prayer_protection_observed35)=="function"
                and guarded(api.prayer_protection_observed35,player)
            local result=pack6(func(manager,event,player,...))
            if exact and children12.protection_scope53==protection then protection.event_count=protection.event_count+1 end
            if refresh and type(api.request_refresh)=="function" then guarded(api.request_refresh) end
            return unpack6(result,1,result.n)
        end
        if event=="hook_liquid_cleared" then
            local holy=guarded(children12.holy_clear_before52,player,...)
            local advisor=get_mod("PenanceAdvisor")
            local api=advisor and advisor.smart_auto_penance
            local refresh=api and type(api.holy_fire_observed32)=="function"
                and guarded(api.holy_fire_observed32,player,...)
            local result=pack6(func(manager,event,player,...))
            if holy then guarded(children12.holy_clear_after52,holy) end
            if refresh and type(api.request_refresh)=="function" then guarded(api.request_refresh) end
            return unpack6(result,1,result.n)
        end
        if children12.discharge_cost and event=="hook_ability_charges_consumed_from_ability_use" then
            local stamp=guarded(children12.discharge_charge_before,player,...)
            local result=func(manager,event,player,...)
            if stamp then guarded(children12.discharge_charge_after,stamp) end
            return result
        end
        if children12.discharge_proc and event=="hook_cryptic_weapon_malfunction_applied_elite_ranged" then
            local stamp=guarded(children12.discharge_stat,event,player)
            local result=func(manager,event,player,...)
            if stamp then guarded(children12.child_stat_after,stamp) end
            return result
        end
        if children12.veteran_shot and event=="hook_ranged_attack_concluded" then
            local stamp=guarded(children12.veteran_shot_event,player,...)
            local result=func(manager,event,player,...)
            if stamp then guarded(children12.child_stat_after,stamp) end
            return result
        end
        if children12.barrage_update and event=="hook_ogryn_barrage_end" then
            local stamp=guarded(children12.barrage_event,event,player)
            local result=func(manager,event,player,...)
            if stamp then guarded(children12.child_stat_after,stamp) end
            return result
        end
        if children12.window_stop and (event=="hook_zealot_engulfed_enemies" or event=="hook_ogryn_frag_grenade") then
            local stamp=guarded(children12.window_event,event,player,(...))
            local result=func(manager,event,player,...)
            if stamp then guarded(children12.child_stat_after,stamp) end
            return result
        end
        if (children12.arc_effect or children12.arc_malfunction)
            and (event=="hook_arc_grenade_chain_lightning_jump_triggered" or event=="hook_buff"
                or event=="hook_cryptic_weapon_malfunction_applied_elite_ranged") then
            local stamp=guarded(children12.arc_event_before,event,player,...)
            local result=func(manager,event,player,...)
            if stamp then guarded(children12.arc_event_after,stamp) end
            return result
        end
        if children12.flash_scope and event=="hook_broker_cluster_staggered_by_flash_grenade" then
            local stamp=guarded(children12.flash_event,player)
            local result=func(manager,event,player,...)
            if stamp then guarded(children12.child_stat_after,stamp) end
            return result
        end
        if children12.claw_attack and event=="hook_elite_chordclaw_kills" then
            local stamp=guarded(children12.claw_event,player)
            local result=func(manager,event,player,...)
            if stamp then guarded(children12.child_stat_after,stamp) end
            return result
        end
        if event=="hook_kill" or event=="hook_adamant_time_enemy_electrocuted_by_shockmine" and children12.mine_stop
            or event=="hook_adamant_killed_cluster_of_enemies_with_grenade" and children12.cluster_scope then
            if event=="hook_kill" and children12.claw_attack then guarded(children12.claw_kill,player,(...)) end
            local observer=event=="hook_kill" and children12.kill_event_before
                or event=="hook_adamant_killed_cluster_of_enemies_with_grenade" and children12.cluster_event_before
                or children12.mine_event_before
            local stamp=guarded(observer,player,(...))
            local result=func(manager,event,player,...)
            if stamp then guarded(children12.child_stat_after,stamp) end
            return result
        end
        if children12.stat_scope and (event=="hook_psyker_shield_damage_taken"
            or event=="hook_veteran_units_engulfed_smoke" or event=="hook_crytic_force_field_hit") then
            local stamp=guarded(children12.effect_event,event,player,...)
            local result=func(manager,event,player,...)
            if stamp then guarded(children12.effect_readback,stamp) end
            return result
        end
        if event=="hook_liquid_area_entering_buff_added_on_enemy" and children12.liquid_scope then
            local stamp=guarded(children12.event_before,event,player,(...))
            local result=func(manager,event,player,...)
            if stamp then guarded(children12.event_after,stamp) end
            return result
        end
        local tx=mod._sa_tx or mod._sa_passive_settlement19
        local r=tx and tx._sa_settlement19
        if event~="hook_ability_charges_consumed_from_ability_use" or not r or not r.cost_inflight
            or r.charge_event19 or not tx.charge_baselines19 or not generations(mod,tx)
            or player~=r.refs.player or not r.refs.ability or r.refs.ability._is_server~=true then
            return func(manager,event,player,...)
        end
        local slot,count=...
        local id=slot=="combat_ability" and finite(count) and (count==1 and "cryptic_use_one_ability_charge"
            or count>=2 and "cryptic_use_three_ability_charges")
        local before=id and tx.charge_baselines19[id]
        local advisor=before and get_mod("PenanceAdvisor")
        local penance=advisor and advisor.smart_auto_penance
        local value,target,increasing
        if penance and type(penance.charge_event_component19)=="function" then
            value,target,increasing=guarded(penance.charge_event_component19,before,tx.unit)
        end
        local result=func(manager,event,player,...)
        if finite(value) and current(mod,r,tx) then
            local after,after_target,after_increasing=guarded(penance.charge_event_component19,before,tx.unit)
            if finite(after) and after==value+1 and target==after_target and increasing==after_increasing then
                r.charge_event19={objective=id,component=before.component,serial=before.serial,
                    event=event,before=value,after=after,target=target,increasing=increasing,native_target_cost=count}
            end
        end
        return result
    end)
    mod:hook("StatsManager","record_team",function(func,manager,event,...)
        local queue=event=="hook_team_explosion" and children12.arc_queue
        local data=queue and select(2,...)
        local result=func(manager,event,...)
        if queue and children12.arc_queue==queue then children12.arc_queue_complete(queue,data) end
        return result
    end)
    mod:hook("PlayerUnitAbilityExtension","consume_ability_charge_percentage",function(func,ability,slot,amount,...)
        local r,tx,scope=guarded(capacitance_before,mod,ability,slot,amount)
        local target,actual,remaining=func(ability,slot,amount,...)
        guarded(capacitance_after,mod,r,tx,scope,ability,target,actual)
        return target,actual,remaining
    end)
    local function special_action(action,kind)
        local tx=receipt_tx(mod,action)
        local r=tx and tx._sa_settlement19
        if not r or not r.activation19 or r.kind~=kind or r.terminal or not r.last_final
            or not activation_action(mod,r,tx,action,false) then return end
        return r,tx
    end
    mod:hook("ActionSpawnProjectile","fixed_update",function(func,action,dt,t,...)
        local r,tx=guarded(special_action,action,"spawn_projectile")
        local status=action._shooting_status_component
        local count=r and status and status.num_shots
        local result=func(action,dt,t,...)
        if current(mod,r,tx) and finite(count) and status.num_shots==count+1
            and status.shooting_end_time==t and guarded(special_action,action,"spawn_projectile")==r then
            r.projectile_local_dispatch=true;r.projectile_fixed=t
        end
        return result
    end)
    mod:hook("ActionSpawnProjectile","_spawn_projectile_unit",function(func,action,...)
        local tx=receipt_tx(mod,action)
        local r=tx and tx._sa_settlement19
        local drone=r and r.activation19 and r.kind=="spawn_projectile" and not r.quick
            and r.pending_final and action._is_server==true
            and guarded(activation_action,mod,r,tx,action,true)
        local flash=r and r.activation19 and r.kind=="spawn_projectile" and r.quick
            and r.pending_final and action._is_server==true
            and guarded(activation_action,mod,r,tx,action,true)
        local unit=func(action,...)
        if drone then guarded(children12.drone_spawn,r,tx,action,unit)
        elseif flash then guarded(children12.flash_spawn,r,tx,action,unit) end
        return unit
    end)
    mod:hook_safe("ActionSpawnProjectile","_fire_projectile",function(action,t,unit,_,locomotion)
        local r,tx=guarded(special_action,action,"spawn_projectile")
        if current(mod,r,tx) and action._is_server==true then
            if r.quick then
                -- Qualify the exact spawned unit, not merely a call to a shared action class.
                local spawner=Managers.state and Managers.state.unit_spawner
                local id=spawner and spawner:game_object_id(unit)
                local child=id and r.quick_children49 and r.quick_children49[id]
                if child and child.unit==unit and child.spawner==spawner and spawner:unit(id)==unit
                    and child.locomotion==locomotion and child.template==action:_projectile_template() then
                    r.projectile_host_dispatch=true
                    if tx.def.kind=="quick_flash" then guarded(children12.flash_dispatch,r,unit,locomotion) end
                end
            else guarded(children12.drone_dispatch,r,unit,locomotion,t) end
        end
    end)
    mod:hook("ActionSpawnProjectile","_pay_for_projectile",function(func,action,...)
        local r,tx=guarded(special_action,action,"spawn_projectile")
        if r then r.cost_scope=true end
        local result=func(action,...)
        if r then r.cost_scope=nil end
        return result
    end)
    local placement_scope13
    mod:hook("ActionPlaceDeployable","_place_unit",function(func,action,settings,pos,rot,placed_on,...)
        local r,tx=guarded(special_action,action,"place_deployable")
        local previous=placement_scope13
        placement_scope13=nil
        if r then
            r.cost_scope=true
            local spec=settings.deployable_settings
            if action._is_server==true and settings==action._action_settings and spec
                and spec.unit_template=="broker_stimm_field_crate_deployable" and not spec.spawn_params then
                placement_scope13={r=r,tx=tx,settings=spec,placed_on=placed_on}
            end
        end
        local result=func(action,settings,pos,rot,placed_on,...)
        placement_scope13=previous
        if r then r.cost_scope=nil end
        return result
    end)
    mod:hook("ActionUnwieldToPrevious","fixed_update",function(func,action,dt,t,time_in_action,...)
        local rec=guarded(children12.before_return,action,time_in_action)
        local result=func(action,dt,t,time_in_action,...)
        if rec then guarded(children12.after_return,action,rec,t) end
        return result
    end)
    mod:hook("ActionPlacePredictedUnit","fixed_update",function(func,action,dt,t,elapsed,frame,...)
        local r,tx=guarded(special_action,action,"place_predicted_unit")
        if not r then return func(action,dt,t,elapsed,frame,...) end
        local placed=action._unit_placed_frame
        r.cost_scope=true
        local result=func(action,dt,t,elapsed,frame,...)
        r.cost_scope=nil
        if current(mod,r,tx) and not placed and finite(frame) and action._unit_placed_frame==frame then
            r.local_placement143=true
            r.placement_fixed143=t
        end
        return result
    end)
    mod:hook("ActionUseSyringe","fixed_update",function(func,action,dt,t,time_in_action,...)
        local r,tx=guarded(special_action,action,"use_syringe")
        if not r then return func(action,dt,t,time_in_action,...) end
        local before=action._did_use
        local ally=tx.id=="dauntless_syringe" and guarded(action._target_unit,action)
        local inventory=r.refs.data:read_component("inventory")
        local previous_slot=inventory.previously_wielded_weapon_slot
        local settings=action._action_settings
        local remove_at=settings.remove_item_from_inventory_time or settings.total_time
        r.cost_scope=true
        local result=func(action,dt,t,time_in_action,...)
        r.cost_scope=nil
        if current(mod,r,tx) and before==false and action._did_use==true and ally and ally==tx.target then
            r.syringe_used=true
        elseif current(mod,r,tx) and action._did_use==true and settings.self_use==true then
            if before==false then r.syringe_used=true end
            if r.syringe_used and finite(remove_at) and finite(time_in_action) and time_in_action>=remove_at
                and (previous_slot=="slot_primary" or previous_slot=="slot_secondary")
                and inventory.wielded_slot==previous_slot then
                r.return_terminal13="NATIVE_PREVIOUS_SLOT_WIELDED"
                mod:info("SMARTFG19 return13 tx=%s slot=%s fixed=%s",tostring(tx._sa144_txid),previous_slot,tostring(t))
            end
        end
        return result
    end)
    mod:hook_safe("ActionZealotChannel","_on_channel_tick",function(action)
        local tx=receipt_tx(mod,action)
        local r=tx and tx._sa_settlement19
        if r and r.kind=="zealot_channel" and r.started and not r.terminal and action._is_server==true
            and guarded(activation_action,mod,r,tx,action,false) then r.host_tick=true end
    end)
    mod:hook_safe("ActionSmiteTargeting","start",function(action) guarded(witness,mod,action) end)
    mod:hook("ActionDamageTarget","_deal_damage",function(func,action,...)
        local r,tx=guarded(witness,mod,action)
        local result=func(action,...)
        if current(mod,r,tx) and result==true then r.brain_dispatch=true end
        return result
    end)
    mod:hook_safe("ActionDamageTarget","start",function(action) guarded(witness,mod,action) end)
    mod:hook_safe("ActionChainLightning","start",function(action) guarded(witness,mod,action) end)
    for _,class_name in ipairs({"ActionDamageTarget","ActionChainLightning"}) do
        mod:hook(class_name,"_pay_warp_charge_cost_immediate",function(func,action,t,charge_level,ignore_clients,...)
            local r,tx,before=guarded(warp_before,mod,action)
            local zero=r and (not ignore_clients or action._is_server==true)
                and guarded(immediate_zero_warp,action,charge_level)
            local result=func(action,t,charge_level,ignore_clients,...)
            guarded(warp_after,mod,r,tx,action,t,before,true,zero)
            return result
        end)
    end
    mod:hook("ActionChainLightning","fixed_update",function(func,action,dt,t,...)
        local r,tx=guarded(witness,mod,action)
        local result=func(action,dt,t,...)
        if current(mod,r,tx) then r.channel_update=true end
        return result
    end)
    mod:hook("WarpChargeActionModule","fixed_update",function(func,module,dt,t,...)
        local scope=guarded(module_warp_before11,mod,module,dt,t)
        local result=func(module,dt,t,...)
        if scope then
            guarded(warp_after,mod,scope.r,scope.tx,scope.action,t,scope.before,false,scope.zero)
        end
        return result
    end)
    mod:hook_safe("ActionChainLightning","_deal_damage",function(action)
        local r,tx=guarded(witness,mod,action,true)
        if current(mod,r,tx) and action._is_server and action._temp_targets and #action._temp_targets>0 then
            r.host_chain_dispatch=true -- Native dispatch, not server damage amount.
        end
    end)
    for _,class_name in ipairs({"ActionThrowGrenade","ActionPlaceForceField"}) do
        mod:hook(class_name,"_consume_ability_usage_cost",function(func,action,...)
            local r,tx,ability=guarded(ability_before,mod,action,...)
            local previous=children12.window_throw
            local previous_cost=children12.resource_cost38
            local scope=r and tx and ability and tx.id=="dauntless_holy_grenade" and {r=r,tx=tx,ability=ability,slot=tx.def.slot} or nil
            children12.window_throw=r and r.throw_dispatch and r.window_root15 or nil
            children12.resource_cost38=scope
            local result=pack6(func(action,...))
            children12.resource_cost38=previous_cost
            children12.window_throw=previous
            local native=scope and scope.native
            local remaining=native and native[1]==result[1] and native[2]==result[2] and native[3] or nil
            guarded(ability_after,mod,r,tx,ability,result[1],result[2],remaining)
            return unpack6(result,1,result.n)
        end)
        mod:hook_safe(class_name,"start",function(action) guarded(witness,mod,action) end)
    end
    -- Host-only child identity, scoped to the existing native throw callback.
    -- No allocation history, projectile construction, or effect assumption.
    local throw_scope11
    local function throw_child_scope11(action)
        local r,tx=witness(mod,action)
        if not current(mod,r,tx) or r.kind~="throw_grenade" or action._spawn_at_time~=nil
            or action._is_server~=true then return end
        local util=require("scripts/extension_systems/weapon/actions/utilities/action_utility")
        local projectile=util.projectile_template(action._ability_type,action._action_settings,
            action._weapon_template,action._ability_extension)
        if not projectile then return end
        return {r=r,tx=tx,action=action,projectile=projectile,
            template=projectile.unit_template_name or "item_projectile"}
    end
    local function record_throw_child11(scope,spawner,template,projectile,owner_unit,unit,id)
        if not scope or not current(mod,scope.r,scope.tx) or template~=scope.template
            or projectile~=scope.projectile or owner_unit~=scope.tx.unit or not unit
            or not finite(id) or spawner:game_object_id(unit)~=id or spawner:unit(id)~=unit then return end
        local r,tx=witness(mod,scope.action)
        if r~=scope.r or tx~=scope.tx then return end
        if r.kind=="shoot_projectile" then
            if r.missile_host_child15 then return end
            r.missile_host_child15={index=id,token=tostring(unit),start=r.started,kind="missile_projectile"}
            children12.projectile(scope,spawner,unit,id)
            return
        end
        local children=r.throw_children11 or {}
        for i=1,#children do if children[i].index==id then return end end
        if #children>=2 then return end -- native primary and optional split throw
        children[#children+1]={index=id,token=tostring(unit),start=r.started,kind="grenade_projectile"}
        r.throw_children11=children;r.throw_host_child11=true;scope.child_recorded50=true
        children12.projectile(scope,spawner,unit,id)
    end
    mod:hook("UnitSpawnerManager","spawn_network_unit",function(func,spawner,name,template,pos,rot,material,...)
        local scope=throw_scope11
        local child_scope=children12.scope
        local projectile=scope and select(2,...)
        local owner_unit=scope and select(7,...)
        local unit,id=func(spawner,name,template,pos,rot,material,...)
        if scope then guarded(record_throw_child11,scope,spawner,template,projectile,owner_unit,unit,id) end
        local cluster=children12.cluster_spawn_scope
        if cluster then
            guarded(children12.box_cluster_spawn,cluster,spawner,template,unit,id,select(2,...),
                select(7,...),select(13,...),select(14,...))
        end
        if placement_scope13 and template==placement_scope13.settings.unit_template then
            guarded(children12.stimm_spawn,placement_scope13,spawner,unit,id,select(2,...))
        end
        if child_scope and template=="smoke_fog" and unit then
            guarded(children12.smoke_spawn,child_scope,spawner,unit,id,select(3,...))
        end
        if child_scope and template=="liquid_area" and unit then
            guarded(children12.liquid_spawn,child_scope,spawner,unit,id,select(1,...),select(3,...),select(6,...))
        end
        return unit,id
    end)
    mod:hook("UnitSpawnerManager","_remove_network_unit",function(func,spawner,unit,...)
        local rec=guarded(children12.child_removing,spawner,unit)
        local result=func(spawner,unit,...)
        if rec then guarded(children12.child_removed,unit,rec) end
        return result
    end)
    mod:hook_safe("UnitJobManager","register_job",function(manager,unit,job,start_job)
        if start_job then guarded(children12.proximity_started,manager,unit,job) end
    end)
    mod:hook_safe("ProximityAreaBuffDrone","_add_buff_to_unit",function(logic,t,target)
        guarded(children12.drone_recipient,logic,t,target)
    end)
    mod:hook_safe("ProximityAreaBuffDrone","_remove_buff_from_unit",function(logic,target)
        guarded(children12.drone_recipient_exit,logic,target,false)
    end)
    mod:hook_safe("ProximityAreaBuffDrone","unit_in_proximity_deleted",function(logic,target)
        guarded(children12.drone_recipient_exit,logic,target,true)
    end)
    mod:hook("ProximityShockMine","_apply_buffs",function(func,logic,...)
        local previous=children12.mine_apply
        children12.mine_apply=guarded(children12.mine_scope,logic)
        local result=func(logic,...)
        children12.mine_apply=previous
        return result
    end)
    mod:hook("MinionBuffExtension","_add_buff",function(func,buff_extension,template,t,correction,...)
        local mine=template.name=="shock_mine_interval"
        local fire=children12.fire_buff_spec(template.name)
        if not buff_extension._is_server or not (mine or fire) then
            return func(buff_extension,template,t,correction,...)
        end
        local previous=buff_extension._stacking_buffs[template.name]
        local index=func(buff_extension,template,t,correction,...)
        local key,owner=...
        local buff=index and buff_extension._buffs_by_index[index]
        guarded(mine and children12.mine_buff_added or children12.fire_buff_added,
            buff,template,previous,t,key=="owner_unit" and owner or nil)
        return index
    end)
    mod:hook("IntervalBuff","destroy",function(func,buff,...)
        if buff:template_name()~="shock_mine_interval" then
            if children12.fire_buffs[buff] then children12.fire_buffs[buff]=nil end
            return func(buff,...)
        end
        local previous=children12.mine_stop
        children12.mine_stop=guarded(children12.mine_buff_stopping,buff)
        local result=func(buff,...)
        children12.mine_stop=previous
        guarded(children12.mine_buff_stopped,buff)
        return result
    end)
    local cluster_tracker=require("scripts/settings/buff/buff_templates").adamant_grenade_cluster_kills_tracking_buff
    mod:hook(cluster_tracker,"proc_func",function(func,params,data,context,t,...)
        local previous=children12.cluster_scope
        local streak=guarded(children12.cluster_before,params,data,context,t)
        children12.cluster_scope=streak
        local result=func(params,data,context,t,...)
        children12.cluster_scope=previous
        if streak then guarded(children12.cluster_after,streak,data) end
        return result
    end)
    mod:hook("WeaponSystem","_update_queued_explosions",function(func,system,...)
        local previous=children12.arc_queue
        -- Native emits one team completion with the queue row after every
        -- processed explosion. A mismatch retires the scope for this call.
        children12.arc_queue=guarded(children12.begin_arc_queue,system)
        if not children12.arc_queue and not previous then return func(system,...) end
        local result=pack6(pcall(func,system,...))
        children12.arc_queue=previous
        if not result[1] then error(result[2],0) end
        return unpack6(result,2,result.n)
    end)
    mod:hook("FxSystem","start_player_template_effect",function(func,fx,template,owner,target,...)
        if not children12.arc_queue or template.name~="arc_grenade_chain_lightning_source" then
            return func(fx,template,owner,target,...)
        end
        local previous=children12.arc_effect
        local rec=guarded(children12.arc_effect_before,fx,template,owner,target)
        local scope=rec and {rec=rec}
        children12.arc_effect=scope
        local result=pack6(pcall(func,fx,template,owner,target,...))
        children12.arc_effect=previous
        if not result[1] then error(result[2],0) end
        if scope then guarded(children12.arc_effect_after,fx,scope,result[2],template,owner,target) end
        return unpack6(result,2,result.n)
    end)
    mod:hook_safe("PlayerUnitBuffExtension","add_proc_event",function(buff,event,params)
        if children12.wants_queued_proc6(buff,event,params) then
            guarded(children12.queued_proc,buff,event,params)
        end
    end)
    local buff_templates=require("scripts/settings/buff/buff_templates")
    M.install_prayer_application56(mod,buff_templates,children12)
    M.install_prayer_healing38(mod,buff_templates,children12)
    M.install_prayer_empowering38(mod,buff_templates,children12)
    local Assist53=require("scripts/extension_systems/character_state_machine/character_states/utilities/assist")
    mod:hook(Assist53,"_update_force_assist",function(func,assist,...)
        local rec=guarded(children12.revive_timer_before53,assist)
        local result=pack6(func(assist,...))
        if rec then guarded(children12.revive_timer_after53,assist,rec,result[1]) end
        return unpack6(result,1,result.n)
    end)
    mod:hook("PlayerCharacterStateKnockedDown","on_exit",function(func,ks,unit,t,next_state,...)
        local rec=guarded(children12.revive_exit_before53,ks,unit,next_state)
        local result=pack6(func(ks,unit,t,next_state,...))
        if rec then guarded(children12.revive_exit_after53,unit,rec) end
        return unpack6(result,1,result.n)
    end)
    M.install_prayer_holy44(mod,buff_templates,children12)
    local cleanse_template=buff_templates.dauntless_holy_grenade_corruption_cleanse
    if cleanse_template and type(cleanse_template.update_func)=="function" then
        mod:hook(cleanse_template,"update_func",function(func,data,context,dt,t,...)
            local previous=children12.cleanse_scope53
            children12.cleanse_scope53=guarded(children12.cleanse_before53,data,context,dt)
            local result=pack6(pcall(func,data,context,dt,t,...))
            children12.cleanse_scope53=previous
            if not result[1] then error(result[2],0) end
            return unpack6(result,2,result.n)
        end)
        mod:hook("PlayerUnitHealthExtension","reduce_permanent_damage",function(func,health,amount,...)
            local scope=guarded(children12.cleanse_reduce_before53,health,amount)
            local result=pack6(func(health,amount,...))
            if scope then guarded(children12.cleanse_reduce_after53,health,scope) end
            return unpack6(result,1,result.n)
        end)
    end
    local protection_template=buff_templates.dauntless_prayer
    if protection_template and protection_template.class_name=="server_only_proc_buff"
        and type(protection_template.proc_func)=="function" then
        mod:hook(protection_template,"proc_func",function(func,params,data,context,t,...)
            local previous=children12.protection_scope53
            local scope=guarded(protection_scope53,mod,children12,params,data,context,t)
            children12.protection_scope53=scope
            local result=pack6(pcall(func,params,data,context,t,...))
            children12.protection_scope53=previous
            if not result[1] then error(result[2],0) end
            if scope and scope.event_count==1 and guarded(prayer_buff_live53,mod,children12.prayer_protection53,
                "dauntless_prayer",scope.buff,scope.rec) then
                M.prayer_count44(mod,"protected_hit_native_event53")
            end
            return unpack6(result,2,result.n)
        end)
    end
    children12.install_windows(mod,buff_templates)
    children12.install_barrage(mod,buff_templates)
    children12.install_veteran(mod,buff_templates)
    children12.install_claw(mod)
    children12.install_flash(mod,buff_templates)
    children12.install_discharge(mod,buff_templates)
    local attack=require("scripts/utilities/attack/attack")
    local missile_profiles={broker_missile_launcher_impact=true,broker_missile_launcher_explosion=true,
        broker_missile_launcher_explosion_close=true}
    mod:hook(attack,"execute",function(func,target,profile,...)
        local previous=children12.missile_attack
        local selected=children12.missile_until and profile and missile_profiles[profile.name]
        local veteran_previous=children12.veteran_damage
        local veteran=children12.veteran_attack
        local explosion_previous=children12.explosion_attack55
        if explosion_previous and explosion_previous.w.target==target then explosion_previous.w.nested=true end
        local holy=not explosion_previous and children12.holy_until52 and profile
            and (profile.name=="holy_grenade_explosion" or profile.name=="holy_grenade_explosion_close")
            and guarded(children12.holy_attack_before52,target,profile,...)
        local empowering=not explosion_previous and children12.empowering_until55 and profile
            and profile.name=="dauntless_generic_explosion" and guarded(children12.empowering_before55,target,profile,...)
        if not selected and not previous and not veteran and not veteran_previous and not holy and not empowering then
            return func(target,profile,...)
        end
        children12.missile_attack=selected and guarded(children12.missile_damage_before,target,profile,...) or nil
        children12.veteran_damage=veteran and guarded(children12.veteran_damage_before,target,profile,...) or nil
        children12.explosion_attack55=explosion_previous or holy or empowering
        local result=pack6(pcall(func,target,profile,...))
        children12.missile_attack=previous
        children12.veteran_damage=veteran_previous
        children12.explosion_attack55=explosion_previous
        if not result[1] then error(result[2],0) end
        if holy or empowering then
            local returns=pack6(unpack6(result,2,result.n))
            if holy then guarded(children12.holy_attack_after52,holy,returns) end
            if empowering then guarded(children12.empowering_after55,empowering,returns) end
        end
        return unpack6(result,2,result.n)
    end)
    local damage=require("scripts/utilities/attack/damage")
    mod:hook(damage,"deal_damage",function(func,unit,breed,instigator,owner,result,attack_type,profile,
        amount,permanent,toughness,hit_actor,direction,zone,herding,critical,damage_type,...)
        if not children12.frag_damage and (damage_type~="grenade_frag" or not children12.frag_window_active()) then
            return func(unit,breed,instigator,owner,result,attack_type,profile,amount,permanent,toughness,
                hit_actor,direction,zone,herding,critical,damage_type,...)
        end
        local previous=children12.frag_damage
        children12.frag_damage=guarded(children12.frag_damage_origin,unit,instigator,owner,result,profile,damage_type)
        local dealt=func(unit,breed,instigator,owner,result,attack_type,profile,amount,permanent,toughness,
            hit_actor,direction,zone,herding,critical,damage_type,...)
        children12.frag_damage=previous
        return dealt
    end)
    local malfunction=buff_templates.cryptic_arc_grenades_weapon_malfunction
    mod:hook(malfunction,"proc_func",function(func,params,data,context,...)
        local previous,previous_effect=children12.arc_malfunction,children12.arc_malfunction_effect
        children12.arc_malfunction,children12.arc_malfunction_effect=
            guarded(children12.arc_malfunction_before,params,context)
        local result=func(params,data,context,...)
        children12.arc_malfunction,children12.arc_malfunction_effect=previous,previous_effect
        return result
    end)
    mod:hook("PsykerForceFieldUnitHealthExtension","send_stat_data",function(func,health,...)
        local previous=children12.stat_scope
        children12.stat_scope=guarded(children12.shield_scope,health)
        local result=func(health,...)
        children12.stat_scope=previous
        return result
    end)
    mod:hook("CrypticPersonalForceFieldUnitHealthExtension","send_stat_data",function(func,health,...)
        local previous=children12.stat_scope
        children12.stat_scope=guarded(children12.personal_shield_scope,health)
        local result=func(health,...)
        children12.stat_scope=previous
        return result
    end)
    for _,method in ipairs({"on_unit_enter","on_unit_exit"}) do
        local enter=method=="on_unit_enter"
        mod:hook("SmokeFogExtension",method,function(func,fog,target,t,...)
            local stamp=guarded(children12.holy_fog_before50,fog,target,t,enter)
            local result=pack6(func(fog,target,t,...))
            if stamp then guarded(children12.holy_fog_after50,fog,target,t,enter,stamp) end
            return unpack6(result,1,result.n)
        end)
    end
    mod:hook("SmokeFogExtension","destroy",function(func,fog,...)
        local previous=children12.stat_scope
        local holy=guarded(children12.holy_fog_scope50,fog)
        children12.stat_scope=guarded(children12.smoke_scope,fog)
        local result=pack6(func(fog,...))
        children12.stat_scope=previous
        if holy then guarded(children12.holy_fog_terminal50,holy,"destroy") end
        return unpack6(result,1,result.n)
    end)
    -- Native fuse and impact invoke LiquidArea.try_create synchronously.
    -- Scope the existing spawn observer to the actual registered projectile;
    -- no owner-only proximity/time match to another player's or manual throw.
    mod:hook("ProjectileDamageExtension","fixed_update",function(func,projectile,...)
        local previous=children12.scope
        children12.scope=guarded(children12.projectile_scope,projectile,"fuse")
        local result=func(projectile,...)
        children12.scope=previous
        return result
    end)
    mod:hook("ProjectileDamageExtension","on_impact",function(func,projectile,...)
        local previous=children12.scope
        children12.scope=guarded(children12.projectile_scope,projectile,"impact")
        local result=func(projectile,...)
        children12.scope=previous
        return result
    end)
    mod:hook("ProjectileDamageExtension","_spawn_cluster",function(func,projectile,settings,...)
        local previous=children12.cluster_spawn_scope
        children12.cluster_spawn_scope=guarded(children12.box_cluster_scope,projectile,settings)
        local result=func(projectile,settings,...)
        children12.cluster_spawn_scope=previous
        return result
    end)
    mod:hook("ProjectileDamageExtension","destroy",function(func,projectile,...)
        guarded(children12.projectile_destroy,projectile)
        return func(projectile,...)
    end)
    mod:hook("LiquidAreaExtension","_update_collision_detection",function(func,liquid,...)
        local previous=children12.liquid_scope
        children12.liquid_scope=guarded(children12.liquid_live,liquid) and liquid or nil
        local result=func(liquid,...)
        children12.liquid_scope=previous
        return result
    end)
    mod:hook("LiquidAreaExtension","destroy",function(func,liquid,...)
        guarded(children12.liquid_destroy,liquid)
        return func(liquid,...)
    end)
    mod:hook("ActionThrowGrenade","_spawn_projectile",function(func,action,...)
        local previous=throw_scope11
        local before_r,before_tx=guarded(witness,mod,action)
        throw_scope11=guarded(throw_child_scope11,action)
        local scope=throw_scope11
        local ready=action._spawn_at_time==nil
        local result=pack6(func(action,...))
        throw_scope11=previous
        local r,tx=guarded(witness,mod,action)
        if r==before_r and tx==before_tx and current(mod,r,tx) and ready and action._spawn_at_time==nil then
            local local_dispatch=action._is_server==false
            local host_dispatch=action._is_server==true and scope and scope.r==r and scope.child_recorded50==true
            if local_dispatch or host_dispatch then r.throw_dispatch=true end
            if r.ability_id=="dauntless_holy_grenade" then
                r.holy_dispatch38=host_dispatch and "HOST_PROJECTILE_WITNESSED"
                    or local_dispatch and "CLIENT_LOCAL_DISPATCH_ONLY" or "HOST_DISPATCH_UNVERIFIED"
            end
        end
        return unpack6(result,1,result.n)
    end)
    mod:hook_safe("ActionPlaceForceField","_place_unit",function(action)
        local r,tx=guarded(witness,mod,action)
        if current(mod,r,tx) and action._placed_unit==true then
            r.placement=true
            local spawner=Managers.state and Managers.state.unit_spawner
            local unit=action._force_field_unit
            local id=unit and spawner and spawner:game_object_id(unit)
            if finite(id) then guarded(children12.field_spawn,r,tx,unit,"force_field") end
        end
    end)
    -- Native missile uses grenade-ability charges as its magazine, not the
    -- ordinary consume_ability_usage_cost callback. Observe the actual
    -- concrete ActionShoot._set_current_ammo override and exact readback.
    -- R6: shared with Core's IO shot observer under the same DMF identity.
    local function register6(cls,method,fn)
        if type(mod._smart_hook_mux146)=="function" then
            return mod._smart_hook_mux146("hook",cls,method,"missile_settlement",fn)
        end
        return mod:hook(cls,method,fn)
    end
    register6("ActionShootProjectile","_shoot",function(func,action,...)
        local r,tx=guarded(witness,mod,action)
        local compat=get_mod("DT13Compat")
        local shot=current(mod,r,tx) and compat and type(compat.shot_arguments6)=="function"
            and guarded(compat.shot_arguments6,"ActionShootProjectile",action,...) or nil
        local t=shot and shot.t
        local projectile=shot and shot.config.projectile
        local exact=current(mod,r,tx) and r.kind=="shoot_projectile" and finite(t)
            and finite(r.started) and t>=r.started and action._is_grenade_ability_weapon==true
            and action._action_shoot_component and action._action_shoot_component.num_shots_fired==1
            and projectile and projectile.name=="broker_missile"
        local previous=throw_scope11
        throw_scope11=exact and action._is_server==true
            and {r=r,tx=tx,action=action,projectile=projectile,template=projectile.unit_template_name or "item_projectile"} or nil
        local result=pack6(pcall(func,action,...))
        throw_scope11=previous
        if not result[1] then error(result[2],0) end
        if exact and current(mod,r,tx) then r.missile_dispatch=true;r.missile_fire=t end
        return unpack6(result,2,result.n)
    end)
    local function missile_before(action,t)
        local r,tx,o=witness(mod,action)
        if not r or r.kind~="shoot_projectile" or not r.missile_dispatch
            or r.missile_fire~=t or action._is_grenade_ability_weapon~=true
            or tx.def.slot~="grenade_ability" or tx.pool~="grenade_ability"
            or o.ability:get_target_ability_resource_pool(tx.def.slot)~=tx.pool then return end
        return r,tx,o.ability:remaining_ability_charges(tx.pool)
    end
    local function missile_after(r,tx,action,t,before,requested)
        if not current(mod,r,tx) then return end
        local rr,_,o=witness(mod,action)
        if rr~=r or not finite(before) or not finite(requested) then return end
        r.missile_ammo_callback15=requested
        local after=o.ability:remaining_ability_charges(tx.pool)
        if finite(after) and before>after and after==requested then
            r.missile_paid=true;r.missile_debit=before-after;r.payment="MISSILE_NATIVE_AMMO_CALLBACK_READBACK"
        else
            r.payment="MISSILE_DEBIT_UNQUALIFIED"
        end
    end
    -- The concrete native ammo-spend branch can explicitly waive payment.
    mod:hook("ActionShootProjectile","_spend_ammunition",function(func,action,dt,t,charge,...)
        local r,tx,before=guarded(missile_before,action,t)
        local buff=r and action._buff_extension
        local critical=r and action._critical_strike_component
        local free=buff and (action._leadbelcher_shot or buff:has_keyword("no_ammo_consumption")
            or critical and critical.is_active and buff:has_keyword("no_ammo_consumption_on_crits"))
        local settings=r and action._action_settings
        local amount=settings and not settings.use_charge and settings.ammunition_usage
        if finite(amount) and buff then
            if buff:has_keyword("double_ammo_consumption") then amount=math.round(amount*2) end
            if buff:has_keyword("reduced_ammo_consumption") then amount=math.round(amount/3) end
        end
        if r then r.missile_ammo_callback15=nil end
        local result=func(action,dt,t,charge,...)
        local zero=r and amount==0 and r.missile_ammo_callback15==before
        if (free or zero) and finite(before) and current(mod,r,tx) and not r.missile_paid then
            local rr,_,o=guarded(witness,mod,action)
            if rr==r and o.ability:remaining_ability_charges(tx.pool)==before then
                r.missile_paid=true;r.missile_free=true
                r.payment=free and "MISSILE_NATIVE_NO_AMMO_CONSUMPTION" or "MISSILE_NATIVE_EXACT_ZERO_AMMO"
            end
        end
        return result
    end)
    mod:hook("ActionShootProjectile","_set_current_ammo",function(func,action,ammo,t,...)
        local r,tx,before=guarded(missile_before,action,t)
        local result=func(action,ammo,t,...)
        guarded(missile_after,r,tx,action,t,before,ammo)
        return result
    end)
    for _,class_name in ipairs({"ActionDamageTarget","ActionChainLightning","ActionThrowGrenade","ActionPlaceForceField","ActionShootProjectile"}) do
        mod:hook(class_name,"finish",function(func,action,reason,data,t,...)
            local r,tx,pending=guarded(terminal_before,mod,action)
            local result=func(action,reason,data,t,...)
            guarded(terminal_after,mod,r,tx,reason,t,pending)
            return result
        end)
    end
end
return M
