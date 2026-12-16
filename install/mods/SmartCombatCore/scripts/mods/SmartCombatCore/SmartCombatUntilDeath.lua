-- Native, read-only Zealot Until Death state. No synthetic buff, cooldown or talent writes.
local M = {}
local PASSIVES = {
    zealot_resist_death = true,
    zealot_resist_death_lower_cooldown = true,
    zealot_resist_death_improved_with_leech = true,
}
local function finite(v)
    return type(v) == "number" and v == v and v > -math.huge and v < math.huge
end
local function method_lookup(object,name) return object[name] end
local function method(object, name, ...)
    if object == nil then return nil end
    local ok_method, fn = pcall(method_lookup,object,name)
    if not ok_method or type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, object, ...)
    if ok then return value end
    return nil
end
local function duration(instance, template, private_name, public_name)
    local value = method(instance, private_name)
    if not finite(value) then value = template[public_name] end
    return finite(value) and value >= 0 and value or nil
end
local function remaining(instance, template, t, active)
    if not finite(t) then return nil end
    local start = method(instance, "active_start_time")
    if not finite(start) then return nil end
    local active_time = duration(instance, template, "_active_duration", "active_duration")
    if active_time == nil then return nil end
    local total = active_time
    if not active then
        local cooldown = duration(instance, template, "_cooldown_duration", "cooldown_duration")
        if cooldown == nil then return nil end
        total = total + cooldown
    end
    return math.max(0, start + total - t)
end

-- State is always read from native ProcBuff methods. Discovery and observation
-- are separate: only membership of a verified native list may be cached.
local function instance_state(instance, template, t)
    local active=method(instance,"is_proc_active")
    if active==true then return "active",remaining(instance,template,t,true) end
    local cooling
    if finite(t) then cooling=method(instance,"is_cooling_down",t) end
    if active==false and cooling==true then return "cooldown",remaining(instance,template,t,false) end
    if active==false and cooling==false then return "ready" end
    return "unknown"
end
-- Exact native accessors are already known; protect the whole observation
-- with one pcall. A missing/throwing accessor falls back to the original
-- per-method failure semantics, never to an inferred active state.
local function native_instance_state(instance,template,t)
    local active=instance:is_proc_active()
    if active==true then
        local start,dt=instance:active_start_time(),instance:_active_duration()
        return "active",finite(t) and finite(start) and finite(dt) and dt>=0 and math.max(0,start+dt-t) or nil
    end
    local cooling
    if finite(t) then cooling=instance:is_cooling_down(t) end
    if active==false and cooling==true then
        local start,dt,cd=instance:active_start_time(),instance:_active_duration(),instance:_cooldown_duration()
        return "cooldown",finite(start) and finite(dt) and dt>=0 and finite(cd) and cd>=0 and math.max(0,start+dt+cd-t) or nil
    end
    if active==false and cooling==false then return "ready" end
    return "unknown"
end
local function inspect_values(buffs,t,entries)
    if type(buffs)~="table" then return "unknown",nil,nil,"buff-list-unavailable" end
    local best,name,left,index,priority="absent",nil,nil,nil,0
    for j=1,#(entries or buffs) do
        local i=entries and entries[j].index or j
        local instance=buffs[i]
        local template=entries and entries[j].template or method(instance,"template")
        local n=type(template)=="table" and template.name or nil
        if PASSIVES[n] then
            local status,remaining_time
            if entries then
                local ok
                ok,status,remaining_time=pcall(native_instance_state,instance,template,t)
                if not ok then status,remaining_time=instance_state(instance,template,t) end
            else status,remaining_time=instance_state(instance,template,t) end
            if status=="active" then return status,n,remaining_time,nil,i end
            local rank=status=="unknown" and 3 or status=="cooldown" and 2 or 1
            if rank>priority then best,name,left,index,priority=status,n,remaining_time,i,rank end
        end
    end
    return best,name,left,best=="unknown" and "proc-state-unavailable" or best=="absent" and "talent-not-present" or nil,index
end
local function result_record(status,name,left,reason)
    return {status=status,template=name,remaining=left,reason=reason}
end
function M.inspect(buffs,fixed_time)
    local status,name,left,reason,index=inspect_values(buffs,fixed_time)
    return result_record(status,name,left,reason),index
end

-- The native BuffExtensionBase owns _buffs. Every newly created instance
-- increments _buff_instance_id; removal shrinks the list. Buff.template is
-- immutable for a native instance (assigned in Buff.init). Re-check selected
-- slots and template identity on every reuse, as well as native accessor,
-- list, extension, unit and clock generations. Adapters or modified accessors
-- without this contract get a fresh full inspection, including same-tick edits.
local function native_membership(ext,buffs)
    local base=CLASS and CLASS.BuffExtensionBase
    local klass=CLASS and CLASS.Buff
    if type(ext)~="table" or type(buffs)~="table" or not base or not klass
        or ext.buffs~=base.buffs or rawget(ext,"_buffs")~=buffs or type(klass.template)~="function" then return nil end
    local serial=rawget(ext,"_buff_instance_id")
    if not finite(serial) or serial<0 or serial%1~=0 then return nil end
    return serial,klass.template
end
local function discover(buffs,get_template)
    local entries={}
    for i=1,#buffs do
        local instance=buffs[i]
        if type(instance)~="table" or instance.__deleted or instance.template~=get_template then return nil end
        local template=rawget(instance,"_template")
        if type(template)~="table" or type(template.name)~="string" then return nil end
        if PASSIVES[template.name] then entries[#entries+1]={index=i,instance=instance,template=template,name=template.name} end
    end
    return entries
end
local function entries_valid(entries,buffs,get_template)
    for i=1,#entries do
        local e=entries[i];local instance=buffs[e.index]
        if instance~=e.instance or instance.__deleted or instance.template~=get_template
            or rawget(instance,"_template")~=e.template or e.template.name~=e.name then return false end
    end
    return true
end

-- Preserve an existing, worthwhile team rescue even while self is protected.
-- A nearly expired buff is not a reason to defer F.
function M.relic_decision(s, near)
    if type(s) ~= "table" then return "normal" end
    local ud = s.until_death
    if type(ud) ~= "table" or ud.status ~= "active"
        or not finite(ud.remaining) or ud.remaining < 1.25 then return "normal" end
    if s.ally_danger == true then return "team" end
    near = near or {}
    local allies = tonumber(s.allies_near) or 0
    local total = tonumber(near.total) or 0
    local high = tonumber(near.high) or 0
    if allies >= 1 and high >= 1 and total >= 3 then return "team" end
    if allies >= 2 and total >= 5 then return "team" end
    return "defer_self"
end

-- Never relax native blocking or dodging. When passive rescue is cooling down
-- and HP is already low, do not trade a proven block for speculative melee DPS.
function M.prefer_certain_guard(state, health)
    if type(state) ~= "table" or not finite(health) or health < 0 or health > 1 then return false end
    if health > 0.38 then return false end
    if state.status == "cooldown" then return true end
    return state.status == "active" and finite(state.remaining) and state.remaining <= 1.25
end

function M.new(deps)
    deps=deps or {}
    local service={}
    function service:reset()
        self.last_unit,self.last_status,self.cache=nil,nil,nil
        self.ext,self.buffs,self.n,self.serial,self.get_template,self.entries=nil,nil,nil,nil,nil,nil
        self.generation,self.simulation,self.last_t=nil,nil,nil
    end
    function service:read(archetype,unit)
        if archetype~="zealot" then self:reset();return {status="not_zealot"} end
        if unit==nil then self:reset();return {status="unknown",reason="unit-unavailable"} end
        local t=deps.clock and deps.clock() or nil
        if not finite(t) then self:reset();return {status="unknown",reason="native-clock-unavailable"} end
        local ext=deps.buff_extension and deps.buff_extension(unit) or nil
        local buffs=ext and method(ext,"buffs") or nil
        local generation,simulation
        if deps.epoch then generation,simulation=deps.epoch() end
        local serial,get_template=native_membership(ext,buffs)
        local n=type(buffs)=="table" and #buffs or nil
        local same=self.last_unit==unit and self.ext==ext and self.buffs==buffs and self.n==n
            and self.generation==generation and self.simulation==simulation and self.last_t and t>=self.last_t
        local entries
        if serial~=nil then
            if same and self.serial==serial and self.get_template==get_template and self.entries
                and entries_valid(self.entries,buffs,get_template) then entries=self.entries
            else entries=discover(buffs,get_template) end
        end
        local status,name,left,reason=inspect_values(buffs,t,entries)
        local result=self.cache
        -- Reuse only an identical observation, NEVER mutate a published row.
        -- Consumers retaining a previous result see its original scalars.
        if not (same and result and result.status==status and result.template==name and result.remaining==left and result.reason==reason) then
            result=result_record(status,name,left,reason)
        end
        if status~=self.last_status or unit~=self.last_unit or ext~=self.ext then
            if deps.on_change then pcall(deps.on_change,result,unit==self.last_unit and ext==self.ext and self.last_status or nil) end
        end
        self.last_status,self.last_unit,self.last_t,self.cache=status,unit,t,result
        self.ext,self.buffs,self.n,self.serial,self.get_template,self.entries=ext,buffs,n,serial,get_template,entries
        self.generation,self.simulation=generation,simulation
        return result
    end
    return service
end
return M
