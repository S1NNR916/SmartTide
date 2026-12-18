-- SmartMelee: verifies LIVE running-action-state requirements at execution.
-- A required but unknown native state postpones synthetic release. Native
-- action time is converted using the current observed melee time scale.
-- Does not hook input or mutate the game's action components.
local M = {VERSION = '1.0.0'}
local HitZone25=require('scripts/utilities/attack/hit_zone')
local function finite(v)
    v = tonumber(v)
    if v and v == v and v ~= math.huge and v ~= -math.huge then return v end
    return nil
end
function M.hold_threshold138(elapsed,target_hold,time_scale,fixed_step,domain)
    elapsed,target_hold,time_scale,fixed_step=finite(elapsed),finite(target_hold),finite(time_scale),finite(fixed_step)
    if not elapsed or elapsed<0 or not target_hold or target_hold<0 or not fixed_step or fixed_step<=0 then
        return nil,'hold-time-unknown'
    end
    if domain=='fixed' then return elapsed+fixed_step*.25>=target_hold end
    if domain~='action' or not time_scale or time_scale<=0 then return nil,'hold-clock-unknown' end
    return elapsed+fixed_step*time_scale*.25>=target_hold
end
local function read_component_clock138(component)
    return finite(component.start_t),finite(component.time_scale)
end
-- Some weapon templates (notably alternate-chain weapons) expose a list of
-- equivalent chain_time entries. Read only consistently numeric variants.
local function chain_window146(value,used_input)
    local direct=finite(value)
    if direct then return direct end
    if type(value)~='table' then return nil end
    -- ActionHandler resolves time tables by the actual raw input BEFORE it
    -- validates a branch. Do not average hold/release windows together.
    if used_input then
        local specific=finite(value[used_input]) or finite(value.default)
        return specific
    end
    return nil
end
function M.chain_time(entry,used_input)
    local value = type(entry) == 'table' and entry.chain_time or nil
    local direct = chain_window146(value,used_input)
    if direct then return direct end
    if used_input then return nil end
    if type(value) ~= 'table' then return nil end
    local earliest, latest, count
    for _, candidate in pairs(value) do
        local n = finite(candidate)
        if type(candidate) == 'table' then n = finite(candidate.chain_time) end
        if n and n >= 0 then
            earliest = math.min(earliest or n, n)
            latest = math.max(latest or n, n)
            count = (count or 0) + 1
        else
            return nil
        end
    end
    if not count or latest - earliest > 0.05 then return nil end
    return earliest
end
-- Preserve the native ActionHandler time semantics for the ACTUAL raw input.
-- The early chain_until window is an alternative to chain_time, not a deadline.
-- Return the remaining REAL seconds only when timing makes the input illegal.
local inverted_kinds146 = {
    overload_charge=true, overload_charge_position_finder=true,
    overload_charge_target_finder=true, overload_charge_weapon_special=true,
    overload_target_finder=true,
}
local function native_scale146(ws)
    local scale=type(ws)=='table' and finite(ws.time_scale) or nil
    return scale and scale>0 and scale or 1
end
local function native_window_value146(ws,seconds)
    if not seconds then return nil end
    local scale=native_scale146(ws)
    local kind=type(ws)=='table' and ws.template and ws.template.actions
        and ws.action_name and ws.template.actions[ws.action_name]
    kind=type(kind)=='table' and kind.kind or nil
    if scale<1 and inverted_kinds146[kind] then return seconds*scale end
    return seconds/scale
end
function M.native_chain_window146(ws,entry,used_input,elapsed)
    if type(entry)~='table' then return nil,nil,'missing-chain-entry' end
    local t=finite(elapsed)
    if not t or t<0 then return nil,nil,'native-elapsed-unobservable' end
    local from=M.chain_time(entry,used_input)
    local until_t=chain_window146(entry.chain_until,used_input)
    if from==nil and type(entry.chain_time)=='table' and not used_input then
        -- Never derive a time from an unrelated hold/release entry.
        return nil,nil,'native-raw-input-unobservable'
    end
    local due=native_window_value146(ws,from)
    local early=native_window_value146(ws,until_t)
    if (not due or t>=due) or (early and t<=early) then
        return true,0,'native-chain-window-open'
    end
    return false,math.max(0,due-t),'native-chain-window-wait'
end
-- R11 13: seconds after the running action's start at which the native
-- chain window of this entry opens (0 when the entry has no chain time).
function M.chain_due_r11(ws,entry,used_input)
    if type(entry)~='table' then return nil end
    local from=M.chain_time(entry,used_input)
    if from==nil and type(entry.chain_time)=='table' and not used_input then return nil end
    return native_window_value146(ws,from) or 0
end
-- Native ActionInputParser checks the raw HOLD sequence clock, not the
-- (possibly scaled) weapon animation clock. In particular a heavy attack
-- cannot be released at an early ActionHandler chain window if its input
-- sequence has not completed the mandatory first duration element.
-- NEXT21: _this_frames_inputs reads toggle_ads from the player's native
-- input extension. It is the only setting selector present in the supplied
-- source templates. A config default or an unknown getter is not observation.
function M.observed_input_settings21(template,key,player_ctx)
    local def=template and template.action_inputs and template.action_inputs[key]
    local seq=def and def.input_sequence
    if type(seq)~='table' then return nil,'native-sequence-unavailable' end
    local observed,ext
    for i=1,#seq do
        local branch=type(seq[i])=='table' and seq[i].input_setting
        if branch~=nil then
            if type(branch)~='table' or branch.setting~='toggle_ads'
                or type(branch.setting_value)~='boolean' then
                return nil,'native-setting-source-unverified'
            end
            if not ext then
                local ctx=player_ctx or (M.input_context21 and M.input_context21())
                if not ctx or not ctx.unit or not ScriptUnit
                    or type(ScriptUnit.has_extension)~='function' then
                    return nil,'native-setting-input-extension-unavailable'
                end
                local ok,value=pcall(ScriptUnit.has_extension,ctx.unit,'input_system')
                if not ok or not value or type(value.get)~='function' then
                    return nil,'native-setting-input-extension-unavailable'
                end
                ext=value
            end
            observed=observed or {}
            if observed[branch.setting]==nil then
                local ok,value=pcall(ext.get,ext,branch.setting)
                if not ok or type(value)~='boolean' then return nil,'native-setting-unobserved' end
                observed[branch.setting]=value
            end
        end
    end
    return observed,observed and 'native-setting-observed' or 'unconditional-source-sequence'
end
function M.resolve_input_sequence21(template,key,player_ctx)
    local def=template and template.action_inputs and template.action_inputs[key]
    local seq=def and def.input_sequence
    if type(seq)~='table' then return nil,nil,'native-sequence-unavailable' end
    local observed,reason=M.observed_input_settings21(template,key,player_ctx)
    if reason=='unconditional-source-sequence' then return seq,nil,reason end
    if not observed or not M.coverage16 or not M.coverage16.select_observed_setting then
        return nil,nil,reason
    end
    local selected={}
    for i=1,#seq do
        local step,why=M.coverage16.select_observed_setting(seq[i],observed)
        if not step then return nil,nil,why end
        selected[i]=step
    end
    return selected,observed,reason
end
function M.native_input_duration146(template,action_input,raw_input,player_ctx)
    local inputs=type(template)=='table' and template.action_inputs or nil
    local def=type(inputs)=='table' and inputs[action_input] or nil
    local seq=M.resolve_input_sequence21(template,action_input,player_ctx)
    if type(seq)~='table' then return nil,'input-sequence-unavailable' end
    local first=seq[1]
    if type(first)~='table' then return nil,'input-sequence-unavailable' end
    local held=first.input or first.hold_input
    if raw_input and held~=raw_input then return nil,'different-native-input' end
    if first.value~=true then return nil,'not-hold-sequence' end
    local duration=finite(first.duration)
    if duration and duration>0 then return duration,'native-sequence-duration' end
    return 0,'native-sequence-no-duration'
end
function M.native_hold_ready146(template,action_input,raw_input,start_t,now,fixed_dt)
    local duration,source=M.native_input_duration146(template,action_input,raw_input)
    if duration==nil then return nil,source end
    if duration<=0 then return true,'native-immediate-input' end
    local start=finite(start_t)
    local t=finite(now)
    if not start or not t or t<start then return false,'native-hold-clock-unobservable' end
    -- Allow a half fixed tick for the parser to observe the required raw input.
    local step=finite(fixed_dt)
    local safety=step and step>0 and math.min(0.05,step*0.5) or (1/60)
    if t-start+1e-8<duration+safety then
        return false,'native-hold-duration-pending'
    end
    return true,'native-hold-duration-complete'
end
function M.requirement(entry, state)
    local req = type(entry) == 'table' and entry.running_action_state_requirement
    if type(req) ~= 'table' or not next(req) then return true, 'no-requirement' end
    if type(state) ~= 'string' or state == '' then return nil, 'state-unobservable' end
    -- Native ActionHandler._validate_single_chain_action indexes a KEYED
    -- state map; a positional array is not an allowed native requirement.
    -- Never invent a legal follow-up that the native handler would reject.
    if req[state] then return true, 'native-state-valid' end
    return false, 'native-state-not-allowed'
end
function M.runtime_state(ws, running_action, fixed_t)
    if type(ws) ~= 'table' then return nil end
    -- HOTFIX6 / Darktide 1.13.3: weapon_action is a strict unit-data proxy.
    -- Its schema has current_action_name/start_t/end_t, but it has NO
    -- running_action_state or current_action_state fields. Reading an unknown
    -- field invokes PlayerUnitDataExtension.__index and raises an exception,
    -- even when the field is used merely as a nil-coalescing fallback.
    -- ws is our own ordinary snapshot, so only inspect an optional raw value.
    -- The native state is obtained from ActionHandler's running action below.
    local direct = rawget(ws, 'running_action_state')
    if type(direct) == 'string' then return direct end
    if type(running_action) ~= 'table' and type(running_action) ~= 'userdata' then return nil end
    local fn = running_action.running_action_state
    if type(fn) ~= 'function' then return nil end
    local t = finite(fixed_t)
    local start = finite(ws.action_start_t)
    if not t or not start or t - start < -0.04 or t - start > 4.0 then return nil end
    local ok, state = pcall(fn, running_action, t, math.max(0, t - start))
    if ok and type(state) == 'string' then return state end
    return nil
end
-- Core's _sd_weapon_action_elapsed is in native action seconds (already
-- multiplied by time_scale). Helpers below consume real elapsed seconds.
-- Project only a source-backed, state-independent chain from the currently
-- observed sweep. The future handler check is a forecast; normal admission
-- is still revalidated when the actual block is requested.
function M.finish_chain_wait137(ws,entry,ctx,key,expected,finish,observed,fixed_step)
    local scale=finite(ws and ws.time_scale)
    local delay=finite(finish)
    local step=finite(fixed_step)
    local fixed=M.fixed_time(ws,observed)
    local real=M.native_elapsed21(ws,observed)
    if not scale or scale<=0 or not delay or delay<0 or not fixed or not real
        or not step or step<=0 or not ws.action or entry.running_action_state_requirement~=nil then return nil end
    delay=(math.floor(delay/step)+1)*step
    local raw=M.parser_raw(ws.template,key,ctx)
    if type(raw)~='string' then return nil end
    local legal,remaining=M.native_chain_window146(ws,entry,raw,real+delay)
    if legal==nil or (legal==false and not finite(remaining)) then return nil end
    local wait=delay+(legal and 0 or math.ceil(remaining/step)*step)
    if M.native_chain_window146(ws,entry,raw,real+wait)~=true then return nil end
    -- ActionHandler ends finite actions at component.end_t. Do not rely on
    -- a chain which will only become legal after the current action ends.
    local ending=finite(ws.action.end_t)
    if ws.action.is_infinite_duration~=true and (not ending or fixed+wait>=ending) then return nil end
    local valid=M.native_admission146(ws,ctx,key,expected,fixed+wait,raw,true)
    if valid~=true then return nil end
    return wait
end
function M.real_elapsed(ws, native_elapsed)
    local elapsed=finite(native_elapsed)
    local scale=type(ws)=='table' and finite(ws.time_scale) or nil
    if not elapsed then return nil end
    scale=scale and scale>0 and scale or 1
    return elapsed/scale
end
function M.check_release(ws, entry, state, elapsed, base_ready,used_input)
    if not base_ready then return false, 'chain-time' end
    local legal,_,why=M.native_chain_window146(ws,entry,used_input,elapsed)
    if legal~=true then return false,why end
    local ok, reason = M.requirement(entry, state)
    if ok == true then return true, reason end
    if ok == nil then return false, reason end
    -- Elapsed time cannot make a confirmed illegal branch legal. The
    -- executor retains its existing manual/defense/watchdog cancellation.
    return false, reason
end
-- An early native link is not evidence that every sweep already contacted.
-- Optional offense waits out the current damage window; defense/manual paths
-- keep their existing authority. This does not grant any native transition.
function M.departure_ready(action, entry, elapsed, time_scale, used_input, fixed_step, sweep_state)
    if type(action)~='table' or action.kind~='sweep' then return true end
    local finish=finite(action.damage_window_end)
    if not finish then return true end
    -- ActionHandler:update_actions runs before weapon_system:fixed_update.
    -- A legal chain at the end of the inclusive window can still preempt
    -- ActionSweep:_update_sweep's final overlap. Native phase is the stronger
    -- witness; the chain time alone never proves that overlap ran.
    if sweep_state=='after_damage_window' then return true end
    if sweep_state=='during_damage_window' or sweep_state=='before_damage_window' then return false end
    local scale,current,step=finite(time_scale),finite(elapsed),finite(fixed_step)
    local offset=finite(action.action_time_offset or 0)
    if not scale or scale<=0 or not current or not offset then return false end
    -- When native phase is unavailable, wait until the previous fixed sample
    -- was strictly beyond the inclusive source window. No invented ACK.
    if not step or step<=0 then return current>(finish-offset)/scale+1e-8 end
    return current-step>(finish-offset)/scale+1e-8
end

-- NEXT3: prove the exact raw L/H parser transaction before injection.
-- ActionHandler admission alone validates the requested action key but does not
-- make an invented hold/release value a legal InputParser sequence. These are
-- deliberately *simple* native protocols; unrecognised aliases, modes, and
-- conditional sequences remain the owner's responsibility (fail closed).
function M.native_attack_protocol146(template,key,player_ctx)
    -- NEXT16: prefer one source-faithful parser classifier. Never fall back
    -- to permissive heuristics when this contract rejects a dynamic branch.
    if M.coverage16 then
        local observed=M.observed_input_settings21(template,key,player_ctx)
        local protocol,why=M.coverage16.attack(template,key,nil,observed)
        if not protocol then return false,nil,why end
        return true,protocol.raw,why
    end
    local inputs=type(template)=='table' and template.action_inputs
    local def=type(inputs)=='table' and inputs[key]
    local seq=type(def)=='table' and def.input_sequence
    if type(seq)~='table' then return false,nil,'native-attack-parser-absent' end
    local first,second=seq[1],seq[2]
    local extra=(key=='start_attack_special' or key=='light_attack_special' or key=='heavy_attack_special')
    local raw=extra and 'weapon_extra_hold' or 'action_one_hold'
    local start=(key=='start_attack' or key=='start_attack_special')
    local light=(key=='light_attack' or key=='light_attack_special')
    local heavy=(key=='heavy_attack' or key=='heavy_attack_special')
    if not start and not light and not heavy then
        return false,nil,'native-attack-unsupported-key'
    end
    local function simple(step, value)
        return type(step)=='table' and step.input==raw and step.value==value
            and step.inputs==nil and step.input_alias==nil
            and step.input_setting==nil and step.hold_input==nil
            and step.hold_input_alias==nil and step.condition_func==nil
    end
    if start and simple(first,true) and second==nil then return true,raw,'native-start-parser' end
    if light and simple(first,false) and second==nil then return true,raw,'native-light-parser' end
    if heavy and simple(first,true) and simple(second,false) and seq[3]==nil then
        local duration=finite(first.duration)
        if duration and duration>=0 and duration<=2 then
            return true,raw,'native-heavy-hold-release-parser'
        end
    end
    return false,nil,'native-attack-parser-unsupported'
end

-- Read-only native admission. ActionHandler owns conditions, state, sprint,
-- buffers and branch priority. This helper never starts/finishes an action.
-- ActionHandler consumes the raw input returned by the last parser element.
-- A light release is normally action_one_hold=false (raw key action_one_hold).
function M.parser_raw(template,key,player_ctx)
    if M.coverage16 then
        local observed=M.observed_input_settings21(template,key,player_ctx)
        local protocol=M.coverage16.inspect(template,key,nil,observed)
        if not protocol or not protocol.steps or #protocol.steps<1 then return nil end
        local last=protocol.steps[#protocol.steps]
        return last and last.kind~="nested" and last.raw or nil
    end
    local def=template and template.action_inputs and template.action_inputs[key]
    local seq=def and def.input_sequence
    local last=seq and seq[#seq]
    if type(last)~='table' or last.input_setting then return nil end
    return type(last.input)=='string' and last.input or nil
end
function M.fixed_time(ws,observed)
    -- NEXT21: native ActionHandler/InputParser use the simulation clock.
    -- Never replace a missing fixed clock with main/gameplay or CPU time.
    if M.clock21 and type(M.clock21.now)=='function' then
        local t=M.clock21:now('fixed')
        if t~=nil then return finite(t) end
        if ws and ws.action~=nil then return nil end
    end
    local extension=Managers and Managers.state and Managers.state.extension
    if extension and type(extension.latest_fixed_t)=='function' then
        local ok,t=pcall(extension.latest_fixed_t,extension)
        if ok then return finite(t) end
        return nil
    end
    -- Isolated snapshots may explicitly supply their simulation clock.
    if ws and ws.action==nil then return finite(observed) end
end
-- Real simulation seconds. The observed argument is retained only for the
-- isolated, explicitly clocked fixtures which have no native component.
function M.native_elapsed21(ws,observed)
    if type(ws)~='table' then return nil end
    local t=M.fixed_time(ws,observed)
    if M.clock21 and type(M.clock21.native_elapsed)=='function' and ws.action~=nil then
        return M.clock21:native_elapsed(ws,t)
    end
    if ws.action_time_domain~=nil and ws.action_time_domain~='fixed' then return nil end
    local start=finite(ws.action_start_t)
    if not t or not start or t<start then return nil end
    return t-start
end
function M.fixed_since21(ws,start,observed,generation)
    local t=M.fixed_time(ws,observed)
    if M.clock21 and type(M.clock21.elapsed)=='function' and ws and ws.action~=nil then
        return M.clock21:elapsed('fixed',start,t,generation)
    end
    start=finite(start)
    return t and start and t>=start and t-start or nil
end
local function native_context146(player_ctx,ws)
    local unit=player_ctx and player_ctx.unit
    if not unit or not ScriptUnit or type(ScriptUnit.has_extension)~='function' then return nil end
    local ok,ext=pcall(ScriptUnit.has_extension,unit,'weapon_system')
    if not ok or type(ext)~='table' then return nil end
    local handler=rawget(ext,'_action_handler')
    local params
    if type(ext.condition_func_params)=='function' then
        local valid,value=pcall(ext.condition_func_params,ext,ws and ws.slot)
        if valid then params=value end
    end
    return ext,handler,params
end
-- A decision-local scalar witness for the selected ordered branch contract.
function M.projected_branch_sample27(ws,pc,fixed)
    if type(ws)~="table" or type(pc)~="table" then return end
    local ext,handler,params=native_context146(pc,ws)
    if not ext or not handler or not params or not finite(fixed) or ws.action_now_t~=fixed then return end
    local ok,last,sliding=pcall(function()
        local ude=ScriptUnit.has_extension(pc.unit,'unit_data_system')
        local equipped=ext._weapons and ext._weapons[ws.slot]
        if not ude or ude~=ext._unit_data_extension or not equipped or equipped.weapon_template~=ws.template
            or ws.action~=ude:read_component('weapon_action') or ws.slot_component~=ude:read_component(ws.slot)
            or params.weapon_extension~=ext then return end
        local movement_component=params.movement_state_component
        local movement
        if movement_component and movement_component==ude:read_component('movement_state') then movement=movement_component.method end
        local last=finite(ext.last_sweep_action_t)
        local sliding
        if type(movement)=='string' then sliding=movement=='sliding' end
        return last and last-fixed,sliding
    end)
    if ok then return last,sliding end
end
local function sweep_sample143(ws,unit,ext,lane,target25)
    local running=lane and lane.running_action
    if type(running)~='table' or not lane.component
        or rawget(running,'_player_unit')~=unit or rawget(running,'_weapon_extension')~=ext
        or rawget(running,'_weapon_template')~=ws.template then return end
    local good,state,sticky,num_hit_enemies,captured_powered,aborted,details=pcall(function()
        local ude=ScriptUnit.has_extension(unit,'unit_data_system')
        -- Native read and write proxies share the data but are different objects.
        local component=lane.component
        if not ude or ude~=ext._unit_data_extension or ws.action~=ude:read_component('weapon_action')
            or component~=ude:write_component('weapon_action')
            or rawget(running,'_weapon_action_component')~=component
            or component.slot_name~=ws.slot or component.current_action_name~=ws.action_name
            or component.start_t~=ws.action_start_t or component.action_context_id~=ws.action_context_id146
            or not ws.template.actions or rawget(running,'_action_settings')~=ws.template.actions[ws.action_name] then return end
        local sweep=rawget(running,'_action_sweep_component')
        if not sweep or sweep~=ude:write_component('action_sweep') then return end
        local bits=finite(sweep.sweep_aborted_bit_array)
        local aborted
        if bits~=nil then aborted=bits~=0 end
        local detail
        if target25 then
            detail={charge=finite(rawget(running,'_charge_level')),ending=finite(component.end_t),
                target_index=finite(rawget(running,'_target_index'))}
            local mask=finite(rawget(running,'_all_sweeps_aborted_mask'))
            if bits and mask then detail.all_aborted=bits==mask end
            local hit_units=rawget(running,'_hit_units')
            if type(hit_units)=='table' and #hit_units>0 then
                detail.target_not_hit=true
                for i=1,#hit_units do
                    if type(hit_units[i])~='table' or hit_units[i][target25] then detail.target_not_hit=false;break end
                end
            end
            if sweep.is_sticky and sweep.sweep_aborted_unit==target25 and ALIVE[target25] then
                local actor=Unit.actor(target25,sweep.sweep_aborted_actor_index)
                if actor then
                    detail.sticky_match=true;detail.sticky_zone=HitZone25.get_name(target25,actor)
                    detail.sticky_start=finite(sweep.sweep_aborted_t)
                end
            end
        end
        return sweep.sweep_state,sweep.is_sticky,rawget(running,'_num_hit_enemies'),component.special_active_at_start,
            aborted,detail
    end)
    if not good or state==nil then return end
    local ok,allowed=pcall(running.allow_chain_actions,running)
    if not ok or type(allowed)~='boolean' then allowed=nil end
    if type(captured_powered)~='boolean' then captured_powered=nil end
    return state,sticky,allowed,finite(num_hit_enemies),captured_powered,aborted,details
end

-- This callback-local sample never retains native components or actions.
function M.sweep_state143(ws,player_ctx,target25)
    if not ws or not ws.action or not ws.template or not player_ctx or not player_ctx.unit then return end
    local ok,ext=pcall(ScriptUnit.has_extension,player_ctx.unit,'weapon_system')
    if not ok or type(ext)~='table' then return end
    local handler=rawget(ext,'_action_handler')
    local registered=type(handler)=='table' and rawget(handler,'_registered_components')
    return sweep_sample143(ws,player_ctx.unit,ext,registered and registered.weapon_action,target25)
end

-- Current activation/toggle root: verify the same registered native action,
-- write/read proxies, template, start and context before transporting scalars.
function M.setup_sample25(ws,pc)
    if not ws or not pc or not ws.action or not ws.template then return nil end
    local action=ws.template.actions and ws.template.actions[ws.action_name]
    if not action or action.kind~='activate_special' and action.kind~='toggle_special' then return nil end
    local ok,sample=pcall(function()
        local ext,handler=native_context146(pc,ws)
        local lane=handler and handler._registered_components and handler._registered_components.weapon_action
        local running=lane and lane.running_action
        local component=lane and lane.component
        local ude=ScriptUnit.has_extension(pc.unit,'unit_data_system')
        -- Unlike ActionSweep.init, both setup classes keep the read
        -- proxy from ActionWeaponBase. Only ActionHandler owns the writer.
        if not (running and component and ude and not ude.is_resimulating and ude==ext._unit_data_extension
            and rawget(running,'_unit_data_extension')==ude and ext._weapon_action_component==ws.action
            and rawget(running,'_player_unit')==pc.unit and rawget(running,'_weapon_extension')==ext
            and rawget(running,'_weapon_template')==ws.template and rawget(running,'_action_settings')==action
            and ws.action==ude:read_component('weapon_action') and component==ude:write_component('weapon_action')
            and rawget(running,'_weapon_action_component')==ws.action and component.slot_name==ws.slot
            and component.current_action_name==ws.action_name and component.start_t==ws.action_start_t
            and component.action_context_id==ws.action_context_id146) then return nil end
        local powered=component.special_active_at_start
        local ending=finite(component.end_t)
        if type(powered)~='boolean' or not ending then return nil end
        return {powered=powered,ending=ending}
    end)
    return ok and sample or nil
end

function M.offensive_departure143(ws,ctx,action,entry,elapsed,used_input,fixed_step)
    if type(action)~='table' or action.kind~='sweep' then return true end
    local state,_,allow_chain=M.sweep_state143(ws,ctx)
    return (not ws.action or allow_chain==true)
        and M.departure_ready(action,entry,elapsed,ws.time_scale,used_input,fixed_step,state)
end

-- Mirrors the scalar part of WarpCharge.increase_immediate for the native
-- weapon action's resolved charge template. The game still owns the debit.
function M.immediate_peril146(ws,ctx,action,charge_level)
    if not action or not ws or not ws.template then return nil,'peril-action-unknown' end
    local template_name=action.charge_template
    if not template_name or template_name=='none' then return true,'no-warp-charge' end
    local unit=ctx and ctx.unit
    if not unit then return nil,'peril-owner-unknown' end
    local ok,safe,reason=pcall(function()
        local weapon=ScriptUnit.has_extension(unit,'weapon_system')
        local ude=ScriptUnit.has_extension(unit,'unit_data_system')
        local slot=weapon and weapon._weapons and weapon._weapons[ws.slot]
        if not ude or not slot or slot.weapon_template~=ws.template or weapon._unit_data_extension~=ude
            or ws.action~=ude:read_component('weapon_action') then return nil,'peril-owner-unknown' end
        local charge=weapon:_weapon_tweak_template('charge',template_name)
        local percent=charge and finite(charge.warp_charge_percent or 0)
        if not percent or percent<0 then return nil,'peril-charge-unknown' end
        if percent==0 then return true,'no-immediate-warp-charge' end
        local warp=ude:read_component('warp_charge')
        local current=warp and finite(warp.current_percentage)
        local buffs=ScriptUnit.has_extension(unit,'buff_system')
        local stats=buffs and buffs:stat_buffs()
        local amount=stats and finite(stats.warp_charge_amount)
        local immediate=stats and finite(stats.warp_charge_immediate_amount)
        local level=1
        if charge.use_charge then level=finite(charge_level) end
        if not current or current<0 or type(warp.state)~='string' or not amount or not immediate or not level
            or amount<0 or immediate<0 or level<0 then return nil,'peril-state-unknown' end
        if warp.state=='exploding' then return false,'native-peril-exploding' end
        local total_cost=percent*amount*immediate*level
        if charge.psyker_smite then
            local smite=finite(stats.psyker_smite_cost_multiplier)
            local smite_amount=finite(stats.warp_charge_amount_smite)
            if not smite or not smite_amount then return nil,'peril-charge-unknown' end
            total_cost=total_cost*smite*smite_amount
        end
        if not finite(total_cost) then return nil,'peril-charge-unknown' end
        if action.delay_explosion_to_finish or buffs:has_keyword('psychic_fortress') then
            return true,'immediate-peril-prevented'
        end
        if current>=1 and current+total_cost>1 then return false,'native-full-peril-overflow' end
        return true,'native-immediate-peril-safe'
    end)
    if not ok then return nil,'peril-read-unavailable' end
    return safe,reason
end

function M.optional_fling_peril146(ws,ctx,action)
    if not action or action.kind~='target_finder' then return true end
    local automatic=action.conditional_state_to_action_input
    local on_end=automatic and automatic.action_end
    if not on_end or on_end.input_name~='fling_target' then return true end
    local link=action.allowed_chain_actions and action.allowed_chain_actions.fling_target
    local actions=ws.template and ws.template.actions
    local fling=link and actions and actions[link.action_name]
    if not fling or fling.kind~='damage_target' or fling.charge_template~='forcesword_p1_m1_fling' then
        return nil,'peril-fling-route-unknown'
    end
    return M.immediate_peril146(ws,ctx,fling,1)
end
-- Resolve exactly the root windup that the live ActionHandler would accept.
-- This is an observation-only snapshot: no simulated input, action start or cache.
-- The branch is deliberately unavailable when current native state is missing.
function M.native_root_windup146(ws,player_ctx,key,fixed_t)
    local actions=ws and ws.template and ws.template.actions
    if type(actions)~='table' then return nil,'native-actions-unavailable' end
    local ext,handler,params=native_context146(player_ctx,ws)
    if not ext or type(ext.action_input_is_currently_valid)~='function'
        or type(handler)~='table' or type(handler._valid_action_from_action_input)~='function'
        or not params then return nil,'native-root-unavailable' end
    local t=finite(fixed_t)
    if not t then return nil,'native-clock-unavailable' end
    local used=M.parser_raw(ws.template,key)
    if not used then return nil,'native-raw-unavailable' end
    local registered=rawget(handler,'_registered_components')
    local lane=registered and registered.weapon_action
    if lane and lane.running_action then return nil,'native-action-already-running' end
    local ok_input,valid_input=pcall(ext.action_input_is_currently_valid,ext,'weapon_action',key,used,t)
    if not ok_input or valid_input~=true then return nil,'native-root-input-rejected' end
    local ok_name,name=pcall(handler._valid_action_from_action_input,handler,
        actions,key,t,0,params,used)
    if not ok_name or type(name)~='string' or type(actions[name])~='table' then
        return nil,'native-root-not-resolved' end
    local kind=actions[name].kind
    if kind~='windup' and kind~='block_windup' then return nil,'native-root-not-windup' end
    return name,'native-handler-selected'
end
-- MELEE02: idle direct special root. ActionHandler._check_start_actions
-- resolves special_action by start_input when no action runs, so a blade
-- whose action_wield omits special_action still starts its base special
-- sweep. Observation only: no running action, the live validator accepts
-- the actual parser raw input and the handler resolves a damaging sweep.
function M.native_root_direct_special_m02(ws,player_ctx,fixed_t)
    local actions=ws and ws.template and ws.template.actions
    if type(actions)~='table' then return nil,'native-actions-unavailable' end
    local ext,handler,params=native_context146(player_ctx,ws)
    if not ext or type(ext.action_input_is_currently_valid)~='function'
        or type(handler)~='table' or type(handler._valid_action_from_action_input)~='function'
        or not params then return nil,'native-root-unavailable' end
    local t=finite(fixed_t)
    if not t then return nil,'native-clock-unavailable' end
    local used=M.parser_raw(ws.template,'special_action')
    if not used then return nil,'native-raw-unavailable' end
    local registered=rawget(handler,'_registered_components')
    local lane=registered and registered.weapon_action
    if not lane then return nil,'native-lane-unobservable' end
    if lane.running_action then return nil,'native-action-already-running' end
    local ok_input,valid_input=pcall(ext.action_input_is_currently_valid,ext,'weapon_action','special_action',used,t)
    if not ok_input or valid_input~=true then return nil,'native-root-input-rejected' end
    local ok_name,name=pcall(handler._valid_action_from_action_input,handler,
        actions,'special_action',t,0,params,used)
    local action=ok_name and type(name)=='string' and actions[name]
    if type(action)~='table' or action.kind~='sweep'
        or not (action.damage_profile or action.damage_profiles or action.sweeps) then
        return nil,'native-root-not-direct-sweep' end
    return name,'native-handler-selected'
end
local function with_idle_direct_m02(edges,actions,root,ws,player_ctx,fixed_t)
    if root~='action_wield' or not ws or (ws.action_name~='none' and ws.action_name~='action_wield'
        and ws.action_name~=nil) then return edges end
    local name=M.native_root_direct_special_m02(ws,player_ctx,fixed_t)
    if not name then return edges end
    for i=1,#edges do
        local edge=edges[i]
        if edge.kind=='special' and edge.action_name==name then return edges end
    end
    local out={}
    for i=1,#edges do out[i]=edges[i] end
    -- Not an invented action_wield link: the identity is the native
    -- handler's own idle resolution for the actual special input.
    out[#out+1]={kind='special',chain_key='special_action',action_name=name,source_action=root,
        prep_time=0,entry={action_name=name},_sms_native_idle_root146=true,_sms_idle_direct_m02=true}
    return out
end
-- Keep all source-backed candidates for the actual root action and exclude
-- incompatible windup paths before the tactical scorer runs. Other lanes
-- remain subject to their own root-condition and native admission gates.
function M.native_root_edges146(actions,root,ws,player_ctx,fixed_t,edges_fn)
    if type(actions)~='table' or type(edges_fn)~='function' then return {} end
    local edges=edges_fn(actions,root)
    if type(edges)~='table' or not ws or
        (ws.action_name~='none' and ws.action_name~='action_wield' and ws.action_name~=nil)
        or root~='action_wield' or not ws.template or ws.template.actions~=actions then return edges end
    local selected=M.native_root_windup146(ws,player_ctx,'start_attack',fixed_t)
    if not selected then return with_idle_direct_m02(edges,actions,root,ws,player_ctx,fixed_t) end
    local filtered={}
    local selected_seen=false
    for i=1,#edges do
        local edge=edges[i]
        if not edge.start_action or edge.start_chain_key~='start_attack'
            or edge.start_action==selected then
            filtered[#filtered+1]=edge
            if edge.start_action==selected and edge.start_chain_key=='start_attack'
                and (edge.kind=='light' or edge.kind=='heavy') then selected_seen=true end
        end
    end
    -- At IDLE, the native ActionHandler may resolve its own action_input_hierarchy
    -- to a windup absent from action_wield's links. The observed native base
    -- action is still legal; construct only its REAL light/heavy continuations
    -- from that windup's original action graph. Never do this for a running
    -- action, and leave every subsequent chain/time/condition check unchanged.
    -- The native handler may report a legal idle root while the local
    -- snapshot has not yet populated action_name (nil). The previous branch
    -- discarded exactly that verified native root, yielding NO_LEGAL_ROOT.
    -- Never expand without a real native handler-selected windup.
    -- A weapon can expose action_wield in its snapshot although the native
    -- ActionHandler has already become idle and accepted start_attack. Reuse
    -- the VERIFIED handler-selected windup, not a guessed action_wield edge.
    if not selected_seen and (ws.action_name=='none' or ws.action_name==nil
        or ws.action_name=='action_wield') then
        local direct=edges_fn(actions,selected)
        if type(direct)~='table' then return filtered end
        for i=1,#direct do
            local candidate=direct[i]
            if (candidate.kind=='light' or candidate.kind=='heavy')
                and not candidate.start_action and not candidate._sms_special_lane
                and candidate.source_action==selected
                and type(actions[candidate.action_name])=='table' then
                local observed={}
                for k,v in pairs(candidate) do observed[k]=v end
                observed.source_action=root
                observed.start_action=selected
                observed.start_chain_key='start_attack'
                -- This entry is not an invented action_wield link; its identity
                -- is an observation of ActionHandler's actual accepted root.
                observed.start_entry={action_name=selected}
                observed._sms_native_idle_root146=true
                filtered[#filtered+1]=observed
            end
        end
    end
    return with_idle_direct_m02(filtered,actions,root,ws,player_ctx,fixed_t)
end
function M.native_admission146(ws,player_ctx,key,expected,fixed_t,parser_raw,forecast)
    local ext,handler,params=native_context146(player_ctx,ws)
    if not ext or type(ext.action_input_is_currently_valid)~='function' then
        return nil,'native-validator-unavailable'
    end
    local t=finite(fixed_t)
    if not t then return false,'native-clock-unavailable' end
    local registered=type(handler)=='table' and rawget(handler,'_registered_components')
    local lane=registered and registered.weapon_action
    local running=lane and lane.running_action
    local actions=ws.template and ws.template.actions
    local current=actions and actions[ws.action_name]
    local destination=actions and actions[expected]
    if not forecast and ws.melee and destination and destination.kind=='target_finder' then
        local safe,reason=M.optional_fling_peril146(ws,player_ctx,destination)
        if safe~=true then return safe,reason end
    end
    if not forecast and ws.action and ws.melee and current and current.kind=='sweep'
        and expected and key~='wield' and key~='block' and key~='dodge'
        and (not destination or destination.kind~='block') then
        local _,sticky,allow_chain=sweep_sample143(ws,player_ctx.unit,ext,lane)
        if allow_chain==false then return false,sticky and 'native-sweep-sticky' or 'native-sweep-chain-locked' end
        if allow_chain~=true then return nil,'native-sweep-chain-unobservable' end
    end
    local used=parser_raw or M.parser_raw(ws.template,key,player_ctx)
    local ok,allowed=pcall(ext.action_input_is_currently_valid,ext,'weapon_action',key,used,t)
    if not ok or type(allowed)~='boolean' then return false,'native-validation-error' end
    if not allowed then return false,'native-input-rejected' end
    -- An input can select the FIRST valid alternative, not the planner's arbitrary
    -- preferred member. Verify selected identity when native internals are available.
    if expected and not running then
        if not lane or not params or type(handler._valid_action_from_action_input)~='function' then
            return nil,'native-base-unobservable'
        end
        local ok_base,base_name=pcall(handler._valid_action_from_action_input,handler,
            ws.template.actions,key,t,0,params,used)
        if not ok_base or base_name~=expected then return false,'native-base-branch-mismatch' end
    end
    if expected and running then
        -- ActionHandler validates the SPECIFIC branch. A valid raw input can
        -- instead stop the current action or select a different chain edge.
        -- Neither is permission to score the planner's requested expected action.
        if not params or type(handler._validate_chain_action)~='function'
            or not lane or lane.component==nil
            or type(running.action_settings)~='function'
            or type(running.running_action_state)~='function' then
            return nil,'native-chain-unobservable'
        end
        local ok_settings,settings=pcall(running.action_settings,running)
        if not ok_settings or type(settings)~='table' then
            return nil,'native-chain-settings-unavailable'
        end
        local chain=settings.allowed_chain_actions and settings.allowed_chain_actions[key]
        if type(chain)~='table' then return false,'native-chain-missing' end
        local component=lane.component
        -- Unit-data components can be strict proxies, not ordinary tables.
        -- Read only schema-defined native fields, guarding proxy exceptions.
        local clock_ok,start,scale=pcall(read_component_clock138,component)
        if not clock_ok or not start or not scale or scale<=0 or t<start then
            return nil,'native-chain-clock-unavailable'
        end
        local elapsed=t-start
        local ok_state,state=pcall(running.running_action_state,running,t,elapsed)
        if not ok_state then return nil,'native-running-state-unavailable' end
        local valid,accepted,name=pcall(handler._validate_chain_action,handler,chain,t,elapsed,
            scale,ws.template.actions,params,used,state)
        if not valid then return nil,'native-chain-validation-error' end
        if not accepted or name~=expected then return false,'native-branch-mismatch' end
    end
    return true,'native-input-and-branch-valid'
end
-- Source 1.13.4: ActionHandler:_validate_action performs sprint availability
-- and post-sprint sprint_ready_up_time checks; walking alone is insufficient.
-- This is a separate observation for our own synthetic attack gate, never an
-- input permit. The final ActionHandler native_admission146 remains mandatory.
function M.sprint_action_readiness146(ws,player_ctx,action,now)
    if not player_ctx or not player_ctx.unit or type(action)~='table'
        or not ScriptUnit or type(ScriptUnit.has_extension)~='function' then
        return nil,'native-sprint-context-unavailable'
    end
    local ok,ude=pcall(ScriptUnit.has_extension,player_ctx.unit,'unit_data_system')
    if not ok or not ude or type(ude.read_component)~='function' then
        return nil,'native-unit-state-unavailable'
    end
    local valid,char,sprint=pcall(function()
        return ude:read_component('character_state'),ude:read_component('sprint_character_state')
    end)
    if not valid or not char or not sprint then return nil,'native-sprint-components-unavailable' end
    local state=char.state_name
    if state=='sprinting' or sprint.is_sprinting==true or sprint.is_sprint_jumping==true then
        -- Darktide 1.13.4 ActionAvailability.available_in_sprint:
        -- override_allow_during_sprint and the live allow-hipfire buff have
        -- PRIORITY over an explicit allowed_during_sprint=false. Checking the
        -- false flag first incorrectly vetoes otherwise legitimate actions.
        if action.override_allow_during_sprint==true then
            return true,'native-sprint-override-permits-action'
        end
        local keywords=action.buff_keywords
        if type(keywords)=='table' then
            for i=1,#keywords do
                if keywords[i]=='allow_hipfire_during_sprint' then
                    local ok_buff,buff=pcall(ScriptUnit.has_extension,player_ctx.unit,'buff_system')
                    if not ok_buff or not buff or type(buff.has_keyword)~='function' then
                        return nil,'native-sprint-buff-context-unavailable'
                    end
                    local ok_has,has=pcall(buff.has_keyword,buff,'allow_hipfire_during_sprint')
                    if not ok_has then return nil,'native-sprint-buff-unobservable' end
                    if has==true then return true,'native-sprint-buff-permits-action' end
                    if has~=false then return nil,'native-sprint-buff-unobservable' end
                end
            end
        end
        if action.allowed_during_sprint~=nil then
            return action.allowed_during_sprint==true,
                action.allowed_during_sprint==true and 'native-sprint-template-permits-action'
                or 'native-sprint-action-forbidden'
        end
        local allowed={block=true,reload_state=true,reload_shotgun=true,
            unwield_to_previous=true,unwield_to_specific=true,unwield=true,
            inspect=true,inspect_3p=true}
        if allowed[action.kind] then return true,'native-sprint-kind-permits-action' end
        return false,'native-sprint-action-not-admitted'
    end
    -- R11 3: _validate_action applies sprint_ready_up_time in every non-sprint
    -- state; dodging/sliding/jumping/falling also update weapon actions natively.
    if state~='walking' and state~='dodging' and state~='sliding'
        and state~='jumping' and state~='falling' then return false,'native-state-not-walking' end
    local ready_up=action.sprint_ready_up_time
    if ready_up==nil and ws and ws.template then ready_up=ws.template.sprint_ready_up_time end
    if ready_up==nil then ready_up=0 end
    if not finite(ready_up) or ready_up<0 then return nil,'native-sprint-ready-time-invalid' end
    local last=finite(sprint.last_sprint_time)
    if ready_up==0 then return true,'native-walking-ready' end
    if not last then return nil,'native-last-sprint-time-unavailable' end
    local fixed=M.fixed_time(ws,now)
    if not fixed then return nil,'native-fixed-clock-unavailable' end
    if fixed+0.000001<last+ready_up then return false,'native-sprint-ready-up-pending' end
    return true,'native-sprint-ready-up-confirmed'
end
function M.native_condition146(ws,player_ctx,action,fixed_t)
    if type(action)~='table' or type(action.action_condition_func)~='function' then return true end
    local ext,handler,params=native_context146(player_ctx,ws)
    if not params then return nil,'condition-state-unavailable' end
    local ok,value=pcall(action.action_condition_func,action,params,nil,fixed_t or 0,0)
    return ok and value==true,ok and 'native-condition' or 'native-condition-error'
end
return M
