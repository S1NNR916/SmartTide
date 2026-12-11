-- 4.5.47. Automatic input ledger, not an ability cooldown override.
-- Each injection waits for native action/charge evidence; elapsed time alone
-- is never permission to retransmit an unconfirmed press into the same fight.
local M={ACK_TIMEOUT=1.5,MIN_GAP=1.25,ROUTINE_SETTLE=3.0}
local DISCHARGE_RADIUS = { 6, 9, 12 }

-- Native ActionCrypticDischarge uses the paid charges for resource accounting
-- and the keyword-adjusted count for the explosion and talent effects.
function M.effect_forecast(unit, emitter, spend)
    local buff = ScriptUnit.has_extension(unit, "buff_system")
    local count = buff and buff:has_keyword("cryptic_discharge_ability_always_full_charges_bonus") and 3 or spend
    return emitter and DISCHARGE_RADIUS[3] or DISCHARGE_RADIUS[count] or DISCHARGE_RADIUS[1]
end

local ABILITY_SLOT = "combat_ability"
local ACTION_LANE = "combat_ability_action"
local INPUT = "combat_ability_pressed"

local function finite(value)
    return type(value)=="number" and value==value and value>-math.huge and value<math.huge
end

local function live_action(unit)
    if not unit then return end
    local ae=ScriptUnit.has_extension(unit,"ability_system")
    if not ae or ae.__deleted or ae._unit~=unit or ae._is_local_unit~=true then return end
    local wm=Managers.world
    local session=Managers.state and Managers.state.game_session
    if not session or not wm or not wm:is_world_enabled("level_world")
        or ae._world~=wm:world("level_world") then return end
    local handler=ae._action_handler
    local lane=handler and handler._registered_components and handler._registered_components[ACTION_LANE]
    local data=ae._abilities and ae._abilities[ACTION_LANE]
    local ability=data and data.ability
    if not lane or not lane.component or not ability
        or (ability.name~="cryptic_discharge" and ability.name~="cryptic_discharge_base")
        or lane.component.template_name~=ability.ability_template then return end
    return ae,handler,lane,ability,ae:get_target_ability_resource_pool(ABILITY_SLOT),data.ability_template,session
end

function M.capture(unit,clock,epoch)
    local fixed=clock and clock:now("fixed")
    if not finite(fixed) then return end
    local ae,handler,lane,ability,pool,template,session=live_action(unit)
    if not ae or type(pool)~="string" or lane.running_action or lane.component.current_action_name~="none"
        or not finite(lane.component.action_context_id) or not template
        or not template.actions or not template.actions.action_activate then return end
    local admitted=ae:action_input_is_currently_valid(ACTION_LANE,"ability_pressed",INPUT,fixed)
    local charges=ae:remaining_ability_charges(ABILITY_SLOT)
    local balance=ae:remaining_ability_resource(pool)
    local step=session.fixed_time_step
    local input=template.action_inputs and template.action_inputs.ability_pressed
    if admitted~=true or not finite(charges) or not finite(balance)
        or not finite(step) or step<=0 or not input or not finite(input.buffer_time) then return end
    return {unit=unit,extension=ae,handler=handler,component=lane.component,ability=ability,
        id_name=ability.name,template=ability.ability_template,pool=pool,
        settings=template.actions.action_activate,session=session,fixed=fixed,latest_start=fixed+input.buffer_time+2*step,
        context=lane.component.action_context_id,before=charges,balance=balance,
        epoch=epoch,generation=clock:generation(),simulation=clock:simulation_generation()}
end

local function matching_owner(ticket,unit,clock,epoch)
    if ticket.unit~=unit or not clock or ticket.epoch~=epoch
        or ticket.generation~=clock:generation() or ticket.simulation~=clock:simulation_generation() then return end
    local ae,handler,lane,ability,pool,_,session=live_action(unit)
    if ae~=ticket.extension or handler~=ticket.handler or not lane or lane.component~=ticket.component
        or ability~=ticket.ability or pool~=ticket.pool or session~=ticket.session then return end
    return lane
end

function M.new(note)
    local self={serial=0,pending=nil,running=nil,last=nil,note=note or function() end}

    local function retire(owner,field,reason)
        local p=owner[field]
        if not p then return end
        owner[field]=nil
        p.terminal=p.terminal or "UNKNOWN"
        p.payment=p.payment or "UNKNOWN"
        owner.note("UNRESOLVED",p,reason)
        if p.token then p.token.units=nil end
    end

    function self:reset()
        retire(self,"pending","owner-reset")
        retire(self,"running","owner-reset")
        self.last=nil;self.serial=0
    end

    function self:takeover(now,reason)
        if not self.pending then return end
        retire(self,"pending",reason or "physical-F")
        self.last.t=now
    end

    function self:ack(now,unit,clock,epoch,action,settings,t,params)
        local p=self.pending
        if not p then
            if not self.running then
                self.last={t=now,token={kind="manual"}}
            end
            return
        end
        local lane=matching_owner(p,unit,clock,epoch)
        local core=get_mod("SmartCombatCore")
        local maximum=core and core._native_action_context_max39 and core._native_action_context_max39()
        if not lane or not maximum or not finite(p.context) or p.context%1~=0 or p.context<0 or p.context>maximum
            or lane.running_action~=action or action._ability_extension~=p.extension
            or action._ability~=p.ability or settings~=p.settings or lane.component.current_action_name~="action_activate"
            or not params or params.used_input~=INPUT or lane.component.used_input~=INPUT
            or lane.component.action_context_id~=math.index_wrapper(p.context+1,maximum)
            or not finite(t) or t<p.fixed-.000001 or t>p.latest_start+.000001
            or lane.component.start_t~=t then
            retire(self,"pending","nonmatching-native-start")
            return
        end
        p.start_t=t
        p.native_context=lane.component.action_context_id
        p.native_cost=finite(action._ability_cost_at_start) and action._ability_cost_at_start or nil
        local balance=p.extension:remaining_ability_resource(p.pool)
        local cost_per_charge=p.extension:get_ability_resource_cost_per_charge(ABILITY_SLOT)
        local charge_before=action._remaining_ability_charges_before_use_at_start
        p.observed_debit=finite(balance) and math.max(0,p.balance-balance) or nil
        local buff=action._buff_extension
        local stats=buff and buff:stat_buffs()
        local precision=NetworkConstants.ability_resource_precision
        p.payment="UNKNOWN"
        if stats and finite(p.native_cost) and p.native_cost>0 and finite(cost_per_charge) and cost_per_charge>0
            and charge_before==p.before and p.observed_debit and p.observed_debit>0
            and finite(precision) and precision>0 and not buff:has_keyword("free_ability_use") then
            -- Native charge consumption uses ignore_stat_buffs=true; the
            -- current per-charge accessor already includes cost modifiers.
            local expected=math.min(p.balance,math.max(0,p.native_cost*cost_per_charge))
            if expected and expected>0 and math.abs(p.observed_debit-expected)<=1/precision then
                p.payment="MATCHING_POOL_DEBIT"
            end
        end
        if p.token then p.token.units=nil end
        p.legacy_service=nil
        self.pending=nil
        self.running=p
        self.note("ACK",p,"native-start")
        return p
    end

    function self:finish(unit,clock,epoch,action,settings,t,reason)
        local p=self.running
        if not p then return end
        local lane=matching_owner(p,unit,clock,epoch)
        if not lane or lane.running_action~=action or action._ability_extension~=p.extension
            or action._ability~=p.ability or settings~=p.settings or lane.component.action_context_id~=p.native_context
            or lane.component.start_t~=p.start_t or not finite(t) or t<p.start_t then
            retire(self,"running","nonmatching-native-finish")
            return
        end
        self.running=nil
        p.terminal=reason or "UNKNOWN"
        self.note("TERMINAL",p,p.terminal)
    end

    function self:observe(now,unit,clock,epoch,cause_current)
        local p=self.pending
        if p then
            local lane=matching_owner(p,unit,clock,epoch)
            if not lane or lane.component.action_context_id~=p.context then
                retire(self,"pending","owner-or-action-replaced")
            elseif now-p.t>=M.ACK_TIMEOUT then
                if not p.warned then
                    p.warned=true
                    self.note("UNCONFIRMED",p,"await-new-state; no-timer-only-retry")
                end
                if cause_current==false then retire(self,"pending","cause-ended") end
            end
        end
        local running=self.running
        if running then
            local lane=matching_owner(running,unit,clock,epoch)
            if not lane or lane.component.action_context_id~=running.native_context
                or lane.component.start_t~=running.start_t or not lane.running_action then
                retire(self,"running","terminal-unobserved-before-owner-change")
            end
        end
    end

    function self:allow(now,token)
        if self.pending then return false,self.pending.warned and "unconfirmed-await-state-change" or "await-native-ack" end
        if self.running then return false,"await-native-terminal" end
        local last=self.last
        if last then
            if now-last.t<M.MIN_GAP then return false,"input-settle" end
            local old=last.token or {}
            if token and token.kind=="defense" and old.kind=="defense"
                and token.unit~=nil and token.unit==old.unit and token.episode==old.episode then
                return false,"same-disabler-attack-episode"
            end
            if (not token or token.kind~="defense") and now-last.t<M.ROUTINE_SETTLE then
                return false,"aoe-effect-settle"
            end
        end
        return true
    end

    function self:emitted(now,stamp,token)
        assert(stamp and not self.pending and not self.running,"invalid automatic Discharge ticket")
        self.serial=self.serial+1
        stamp.id,stamp.t,stamp.token=self.serial,now,token
        self.pending=stamp
        self.last={t=now,token=token}
        self.note("INJECT",stamp,"local-input")
        return stamp
    end

    return self
end
return M
