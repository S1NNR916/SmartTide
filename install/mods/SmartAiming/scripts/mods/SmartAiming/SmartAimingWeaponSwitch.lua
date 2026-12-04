-- HOTFIX85: physical/native weapon selection always beats every synthetic trigger.
-- Physical selection comes from the parsed wield cache. Ongoing transitions
-- come from the local native action. Neither path writes wield or physical LMB.
local M = {}
local INPUTS = {
    'quick_wield', 'wield_scroll_down', 'wield_scroll_up',
    'wield_1', 'wield_2', 'wield_3', 'wield_3_gamepad',
    'wield_4', 'wield_5',
}
local DIRECT_SLOTS = {wield_1='slot_primary', wield_2='slot_secondary',
    wield_3='slot_pocketable', wield_3_gamepad='slot_pocketable',
    wield_4='slot_pocketable_small', wield_5='slot_device'}
local function native_pressed(cache, lookup, index, name)
    local i = lookup and lookup[name]
    local values = i and cache and cache[i]
    return values ~= nil and values[index] == true
end
local function native_transition(action)
    if not action or not action.slot_name or action.slot_name=='none'
        or type(action.action_context_id)~='number' then return false end
    local name=action.current_action_name
    return name=='action_wield' or name=='action_unwield' or name=='action_unwield_to_previous'
end
function M.new()
    local s = {
        unit=nil, pending=false, from_slot=nil, until_t=0, deadline=0,
        last_t=nil, last_name=nil, physical_name=nil, switches=0, confirmed=0,
        expired=0, same_slot=0,
    }
    function s:reset()
        self.unit=nil;self.pending=false;self.from_slot=nil
        self.until_t=0;self.deadline=0;self.last_t=nil;self.last_name=nil
        self.physical_name=nil
        self.handoff_slot=nil;self.native_wield=false
    end
    function s:active(t, unit, action)
        if unit and native_transition(action) then return true end
        if type(t)~='number' or unit~=self.unit then return false end
        return ((self.physical_name~=nil or self.native_wield) and self.last_t~=nil and t>=self.last_t
            and t-self.last_t<0.10) or (self.pending and t<self.deadline) or t<self.until_t
    end
    function s:observe(cache, lookup, index, unit, slot, t, weapon_action)
        if not unit or type(t)~='number' or t~=t or t==math.huge or t==-math.huge
            or type(index)~='number' then return false,nil end
        if unit~=self.unit or (self.last_t and t<self.last_t-1) then
            self:reset();self.unit=unit
        end
        self.last_t=t
        local name
        for i=1,#INPUTS do
            local candidate=INPUTS[i]
            if native_pressed(cache,lookup,index,candidate) then name=candidate;break end
        end
        -- The fixed input cache may report one physical held key on many
        -- successive ticks. Treat it as ONE manual request so a confirmed
        -- quick-wield is not accidentally re-armed for another 1.1 seconds.
        local fresh_edge=name and name~=self.physical_name
        self.physical_name=name
        if fresh_edge then
            local same=slot and DIRECT_SLOTS[name]==slot
            self.switches=self.switches+1
            self.last_name=name
            self.from_slot=slot
            self.handoff_slot=nil;self.native_wield=false
            self.pending=not same
            if same then self.same_slot=self.same_slot+1 end
            self.until_t=math.max(self.until_t,t+0.16)
            self.deadline=t+(same and 0.16 or 1.10)
        end
        if self.pending and slot and self.from_slot and slot~=self.from_slot then
            self.pending=false
            self.handoff_slot=slot
            self.confirmed=self.confirmed+1
            -- Slot changed: give the native wield action its own short handoff.
            self.until_t=math.max(self.until_t,t+0.14)
        elseif self.pending and t>=self.deadline then
            self.pending=false
            self.expired=self.expired+1
        end
        local wielding=native_transition(weapon_action)
        local native_started=wielding and not self.native_wield
            and not self.pending and not self.handoff_slot and not name and t>=self.until_t
        if self.handoff_slot then
            if not wielding and (self.native_wield or slot~=self.handoff_slot or t>=self.until_t) then
                self.handoff_slot=nil
            end
        end
        self.native_wield=wielding
        return self:active(t,unit),name,fresh_edge,native_started
    end
    return s
end
return M
