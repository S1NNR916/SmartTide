-- HOTFIX56. Pure, testable adapter for a weapon's actual native shooting keys.
-- The action graph, not the string "shoot_pressed", is the authority.
local M = {}
-- Native blackboard proxies throw on unknown fields; inspect their declared
-- schema before optional observation. No guessed defaults authorize an attack.
local function field_index146(component,key) return component[key] end
local function native_field146(component,key)
    if type(component)~='table' then return nil end
    local config=rawget(component,'__config')
    if config and (type(config)~='table' or not config[key]) then return nil end
    -- A declared field can still belong to an invalidated native component.
    -- Keep the guarded read below for both schema-backed and plain proxies.
    local mt=getmetatable(component)
    if not mt or (type(mt)=='table' and not mt.__index) then return rawget(component,key) end
    local ok,value=pcall(field_index146,component,key)
    if ok then return value end
    return nil
end

local function valid_resource(v)
    return type(v)=='number' and v==v and v~=math.huge and v~=-math.huge and v>=0
end

M.read_field146=native_field146
-- Read-only preflight shared by the existing specialized controllers. It
-- grants no action permission; only the selected native root may settle it.
function M.primary_conflict143(shared,cache_value,handler,cache,service,index,allow_idle,allow_release15)
    if type(shared._physical_hold)~='function' or type(index)~='number' then return end
    local rp,kp=shared._physical_hold(service,'action_one_pressed')
    local rh,kh=shared._physical_hold(service,'action_one_hold')
    local rr,kr=shared._physical_hold(service,'action_one_release')
    local _,p=cache_value(handler,cache,index,'action_one_pressed')
    local _,h=cache_value(handler,cache,index,'action_one_hold')
    local _,r=cache_value(handler,cache,index,'action_one_release')
    if kp~=true or kh~=true or kr~=true or type(rp)~='boolean'
        or type(rh)~='boolean' or type(rr)~='boolean' or (not allow_idle and not (rp or rh or (allow_release15 and rr))) or (rr and not allow_release15)
        or type(p)~='table' or type(h)~='table' or type(r)~='table'
        or p==h or p==r or h==r or getmetatable(p) or getmetatable(h) or getmetatable(r)
        or p[index]~=rp or h[index]~=rh or r[index]~=rr then return end
    return {p=p,h=h,r=r,i=index,rp=rp,rh=rh,rr=rr,handler=handler,
        cache=cache,read=cache_value,physical=shared._physical_hold,service=service}
end
-- All three slots must still be the original plain cache entries. No partial
-- mutation is possible through metamethods; never replay an old physical edge.
local function primary_slots_same143(q,handler)
    if not q or q.handler~=handler then return false end
    local i=q.i
    local _,p=q.read(handler,q.cache,i,'action_one_pressed')
    local _,h=q.read(handler,q.cache,i,'action_one_hold')
    local _,r=q.read(handler,q.cache,i,'action_one_release')
    local rp,kp=q.physical(q.service,'action_one_pressed')
    local rh,kh=q.physical(q.service,'action_one_hold')
    local rr,kr=q.physical(q.service,'action_one_release')
    return p==q.p and h==q.h and r==q.r and kp==true and kh==true and kr==true
        and rp==q.rp and rh==q.rh and rr==q.rr
        and not getmetatable(q.p) and not getmetatable(q.h) and not getmetatable(q.r)
        and q.p[i]==q.rp and q.h[i]==q.rh and q.r[i]==q.rr
end
-- Settle only a fresh competing sample, after the owning controller has
-- proved the actual running transaction. This is not a new native start.
function M.settle_primary_continuation143(q,handler)
    if not primary_slots_same143(q,handler) then return false end
    q.p[q.i],q.h[q.i],q.r[q.i]=false,false,false
    return true
end
function M.admit_primary_root143(q,wa,ext,handler,fixed,expected,target)
    local context=native_field146(wa,'action_context_id')
    local previous=native_field146(wa,'start_t')
    if not q or not ext or not ext._action_handler or not handler or q.handler~=handler or not expected or not target
        or not valid_resource(fixed) or context==nil or native_field146(wa,'current_action_name')~='none'
        or (previous~=-math.huge and not valid_resource(previous)) then return end
    if not primary_slots_same143(q,handler) then return end
    local i=q.i
    local player=handler._player and handler._player.player_unit
    local slot=native_field146(ext._inventory_component,'wielded_slot')
    local weapon=native_field146(wa,'template_name')
    if not player or not weapon or slot~='slot_secondary' then return end
    local receipt={component=wa,extension=ext,native_handler=ext._action_handler,
        handler=handler,player=player,slot=slot,weapon=weapon,target=target,before_context=context,
        before_start=previous,fixed=fixed,action=expected,raw='action_one_pressed'}
    q.p[i],q.h[i],q.r[i]=true,false,false
    return receipt
end
function M.primary_receipt_same143(r,wa,ext,handler)
    return r and wa==r.component and ext==r.extension and ext._action_handler==r.native_handler
        and handler==r.handler and handler._player and handler._player.player_unit==r.player
        and native_field146(ext._inventory_component,'wielded_slot')==r.slot
        and native_field146(wa,'template_name')==r.weapon
end
function M.primary_root_ack143(r,wa,ext,handler,fixed)
    if not M.primary_receipt_same143(r,wa,ext,handler) then return false end
    local start=native_field146(wa,'start_t')
    local context=native_field146(wa,'action_context_id')
    return valid_resource(start) and valid_resource(fixed) and start>=r.fixed and start<=fixed
        and (r.before_start==-math.huge or start>r.before_start) and context~=nil
        and context~=r.before_context and native_field146(wa,'current_action_name')==r.action
        and native_field146(wa,'used_input')==r.raw
end
-- Resource readings and clocks come from mutable native components; never
-- allow NaN, Inf or negative clips to authorize a synthetic charged shot.

local function is_primary_press(input)
    if type(input) ~= 'table' or type(input.input_sequence) ~= 'table' then return false end
    local pressed = false
    for _, step in ipairs(input.input_sequence) do
        if (step.input == 'action_one_pressed' or step.input == 'action_one_hold')
            and step.value == true then
            pressed = true
        elseif step.input and step.value ~= false then
            return false
        end
    end
    return pressed
end

local function is_shoot_action(action)
    if type(action) ~= 'table' then return false end
    local kind = tostring(action.kind or '')
    -- Some native projectile/stream endpoints have no fire_configuration:
    -- Force Staff surge is chain_lightning, Purgatus is flamer_gas.
    -- They are still gated by an exact primary input and ActionHandler.
    return action.fire_configuration ~= nil or action.fire_configurations ~= nil
        or kind == 'chain_lightning' or kind == 'flamer_gas'
        or kind == 'spawn_projectile' or kind:find('shoot',1,true) ~= nil
end

function M.fire_inputs(wt, current_name, native_resolver)
    if type(wt) ~= 'table' or type(wt.actions) ~= 'table'
        or type(wt.action_inputs) ~= 'table' then return {} end
    local actions = wt.actions
    local current = actions[current_name]
    local chain = current and current.allowed_chain_actions
    local keys, found = {}, {}
    local function put(key)
        if type(key) == 'string' and not found[key]
            and is_primary_press(wt.action_inputs[key]) then
            keys[#keys+1] = key
            found[key] = true
        end
    end
    -- Prefer the actual current native chain. It works in ADS, reload
    -- interrupts, and special stances without misclassifying their inputs.
    if type(chain) == 'table' then
        for key, link in pairs(chain) do
            -- The native parser takes the FIRST valid member of an array. A key
            -- whose array also contains a non-fire endpoint is not a safe
            -- generic semi-auto press without an exact native branch resolver.
            local entries=type(link)=='table' and (#link>0 and link or {link}) or {}
            local shoots=#entries>0
            for _,entry in ipairs(entries) do
                if type(entry)~='table' or not is_shoot_action(actions[entry.action_name]) then
                    shoots=false;break
                end
            end
            if shoots then
                put(key)
            elseif native_resolver and type(link)=='table' then
                -- Mixed native array: do not guess the first endpoint. Only
                -- admit it if the LIVE ActionHandler reports the action that
                -- this very input would start, and that action actually fires.
                local raw=M.primary_raw(wt,key)
                if raw then
                    local ok,accepted,resolved=pcall(native_resolver,key,raw,nil)
                    if ok and accepted==true and type(resolved)=='string'
                        and is_shoot_action(actions[resolved]) then put(key) end
                end
            end
        end
        -- A running native action defines the current mode. Never backfill
        -- unrelated global hip-fire keys while in reload/brace/ADS/guard.
    elseif not current then
        -- No running action: only a uniquely defined start input may be used.
        local start_keys={}
        for _,action in pairs(actions) do
            if is_shoot_action(action) and is_primary_press(wt.action_inputs[action.start_input]) then
                start_keys[action.start_input]=(start_keys[action.start_input] or 0)+1
            end
        end
        for key,count in pairs(start_keys) do if count==1 then put(key) end end
    end
    table.sort(keys)
    return keys
end


-- HOTFIX146 RANGED: resolve exact endpoint inputs. The live native validator
-- owns chain time, conditions and mode legality; no guessed action names.
-- One-frame primary/reload endpoints only. Timed or mixed-owner sequences
-- remain with their existing controllers; never synthesize secondary/ADS.
local function raw_step(wt,key,group,value)
    local input=wt and wt.action_inputs and wt.action_inputs[key]
    local sequence=input and input.input_sequence
    if type(sequence)~='table' or #sequence~=1 then return nil end
    local step=sequence[1]
    if step.input_setting or step.duration or step.auto_complete then return nil end
    local function raw(config)
        if config.value~=value or config.input_alias then return nil end
        if type(config.input)=='string' then return group[config.input] and config.input or nil end
        if type(config.input)=='table' then
            local found
            for _,name in ipairs(config.input) do
                if group[name] then
                    if found and found~=name then return nil end
                    found=name
                end
            end
            return found
        end
    end
    if not step.inputs then return raw(step) end
    local found
    for _,config in ipairs(step.inputs) do
        local name=raw(config)
        if step.input_mode=='all' and not name then return nil end
        if name then
            if found and found~=name then return nil end
            found=name
        end
    end
    return found
end
local primary_true={action_one_pressed=true,action_one_hold=true}
local primary_false={action_one_hold=true,action_one_release=true}
local reload_true={weapon_reload_pressed=true,weapon_reload_hold=true}
function M.primary_raw(wt,key) return raw_step(wt,key,primary_true,true) end
function M.primary_auto_stop(wt,name)
    local action=wt and wt.actions and wt.actions[name]
    return action and action.kind=='shoot_hit_scan'
        and (action.minimum_hold_time==nil or action.minimum_hold_time==0)
        and not action.conditional_states_to_hold
        and raw_step(wt,action.stop_input,primary_false,false)=='action_one_hold'
end
local function links(link)
    if type(link)~='table' then return {} end
    return #link>0 and link or {link}
end
-- NEXT25: source-only description for the existing Defense/Core owner.
-- No admission, geometry claim, input write, target scan or camera change.
-- Raw false is preserved: a light bash/stab requires releasing our native
-- weapon-extra HOLD, not pretending weapon_extra_pressed is the attack.
function M.native_special_routes25(wt)
    local actions=wt and wt.actions
    if type(actions)~='table' or type(wt.action_inputs)~='table' then
        return {},'native-template-unavailable',{}
    end
    local extra={weapon_extra_pressed=true,weapon_extra_hold=true,weapon_extra_release=true}
    local routes,other={},{}
    local function extra_step(key,value)
        local raw=raw_step(wt,key,extra,value)
        local input=wt.action_inputs[key]
        local step=raw and input and input.input_sequence and input.input_sequence[1]
        if not step or step.hold_input_alias or (step.hold_input and step.hold_input~=raw)
            or (value==false and step.hold_input) then return nil end
        return raw,step
    end
    local function contact_time(action)
        local value=action.kind=='push' and action.damage_time or action.damage_window_start
        return valid_resource(value) and value or nil
    end
    local function add(name,action,key,raw,contact_name,contact,follow_key,follow_raw,follow_step,entry)
        local delay=entry and entry.chain_time
        local hold=action.minimum_hold_time
        -- Missing native values remain nil. The consumer reads the actual
        -- native defaults/time scale, never a made-up deadline from here.
        routes[#routes+1]={input_key=key,raw_input=raw,raw_value=true,
            start_action=name,start_settings=action,contact_action=contact_name,
            contact_settings=contact,kind=action.kind,effect_kind=contact.kind,
            follow_input_key=follow_key,follow_raw_input=follow_raw,
            follow_entry=entry,
            follow_time_window=follow_step and follow_step.time_window,
            follow_window_mode=follow_step and (follow_step.time_window~=nil and 'bounded' or 'unbounded') or nil,
            native_chain_time_s=valid_resource(delay) and delay or nil,
            native_minimum_hold_s=valid_resource(hold) and hold or nil,
            first_contact_s=contact_time(contact)}
        -- Lua's and/or expression cannot retain a false value.
        if follow_raw then routes[#routes].follow_raw_value=false end
    end
    for name,action in pairs(actions) do
        local key=type(action)=='table' and action.start_input
        local raw=key and extra_step(key,true)
        if raw then
            if action.kind=='push' or action.kind=='sweep' then
                add(name,action,key,raw,name,action)
            elseif action.kind=='windup' and raw=='weapon_extra_hold' then
                for follow_key,link in pairs(action.allowed_chain_actions or {}) do
                    local follow_raw,step=extra_step(follow_key,false)
                    if follow_raw=='weapon_extra_hold' then
                        for _,entry in ipairs(links(link)) do
                            local contact=actions[entry.action_name]
                            if type(contact)=='table' and (contact.kind=='sweep' or contact.kind=='push') then
                                add(name,action,key,raw,entry.action_name,contact,
                                    follow_key,follow_raw,step,entry)
                            end
                        end
                    end
                end
            else
                -- Toggle, vent, special reload and other effects are not a
                -- defensive contact simply because their input is Extra.
                other[#other+1]={action=name,kind=action.kind,input_key=key,
                    raw_input=raw,reason='not-defensive-contact-route'}
            end
        end
    end
    table.sort(routes,function(a,b)
        return a.start_action..'/'..a.contact_action..'/'..a.input_key
            <b.start_action..'/'..b.contact_action..'/'..b.input_key
    end)
    return routes,'native-special-contact-routes',other
end
local function admitted(validate,key,raw,expected)
    if not validate then return true end
    local ok,yes,resolved=pcall(validate,key,raw,expected)
    return ok and yes==true and (not resolved or not expected or resolved==expected),resolved
end
-- Native booleans mean "some branch", not "the requested branch". Arrays
-- with distinct endpoints need the source-native resolver's actual action.
local function endpoint(link,expected,validate,key,raw)
    local found,other=false,false
    for _,entry in ipairs(links(link)) do
        found=found or entry.action_name==expected
        other=other or entry.action_name~=expected
    end
    if not found or not raw then return false end
    local yes,resolved=admitted(validate,key,raw,expected)
    return yes and (not other or resolved==expected)
end

-- Read the parser's CURRENT hierarchy, not the full template tree. All field
-- names below are present in the supplied ActionInputParser source. No parser
-- state, queues or action components are written by this adapter.
function M.parser_allows(parser,template,key)
    if not parser then return true end -- old/simple mocks have no parser sensor
    local base=parser._ACTION_INPUT_HIERARCHY and parser._ACTION_INPUT_HIERARCHY[template]
    local position=parser._hierarchy_position and parser._hierarchy_position[parser._ring_buffer_index]
    if type(base)~='table' or type(position)~='table'
        or type(parser._MAX_HIERARCHY_DEPTH)~='number' then return false end
    local hierarchy=base
    for i=1,parser._MAX_HIERARCHY_DEPTH do
        local name=position[i]
        if name==parser._NO_ACTION_INPUT then break end
        local child
        for _,entry in ipairs(hierarchy) do if entry.input==name then child=entry.transition;break end end
        if type(child)~='table' then return false end
        hierarchy=child
    end
    if type(parser.peek_next_input)=='function' then
        local queued=parser:peek_next_input()
        if queued and queued~=key then return false end
    end
    for _,entry in ipairs(hierarchy) do if entry.input==key then return true end end
    return false
end
function M.live_validator(wt,wa,weapon,unit,clock)
    return function(key,raw,expected)
        -- The native ActionHandler compares input windows against a FIXED
        -- action clock. Nonfinite/rewound snapshots must not authorize firing
        -- even when a stale mock/extension reports the input as valid.
        if type(clock)~='number' or clock~=clock
            or clock==math.huge or clock==-math.huge then return false end
        if type(wt)~='table' or type(wt.actions)~='table'
            or type(wa)~='table' or not unit then return false end
        if not weapon or type(weapon.action_input_is_currently_valid)~='function' then return false end
        local ai=ScriptUnit.has_extension(unit,'action_input_system')
        local parser=ai and ai._action_input_parsers and ai._action_input_parsers.weapon_action
        if ai and not parser then return false end
        if not M.parser_allows(parser,wa.template_name,key) then return false end
        if weapon:action_input_is_currently_valid('weapon_action',key,raw,clock)~=true then return false end
        local h=weapon._action_handler
        local data=h and h._registered_components and h._registered_components.weapon_action
        if not data or type(weapon.condition_func_params)~='function' then return true end
        local inv=weapon._inventory_component
        local params=weapon:condition_func_params(inv and inv.wielded_slot or 'slot_secondary')
        local running=data.running_action
        if running then
            local current=running:action_settings()
            if type(current)~='table' then return false end
            local link=current.allowed_chain_actions and current.allowed_chain_actions[key]
            if not link then
                -- The native ActionHandler accepts an active action's stop_input
                -- without a matching allowed_chain_actions link. This is the
                -- release path for continuous Purgatus/Surge and other streams.
                -- Both live parser and ActionHandler legality gates ran above.
                return current.stop_input==key,nil
            end
            -- An actual chain for this same key has precedence over stop_input
            -- (matching the native handler); never bypass chain conditions.
            if type(h._validate_chain_action)~='function' then return false end
            local c=data.component
            local start=native_field146(c,'start_t')
            local scale=native_field146(c,'time_scale')
            if not valid_resource(start) or not valid_resource(scale) or scale<=0 or clock<start then return false end
            local elapsed=clock-start
            local state=running:running_action_state(clock,elapsed)
            return h:_validate_chain_action(link,clock,elapsed,scale,wt.actions,params,raw,state)
        end
        if type(h._valid_action_from_action_input)~='function' then return false end
        local name=h:_valid_action_from_action_input(wt.actions,key,clock,0,params,raw)
        return name~=nil,name
    end
end
function M.fire_route(wt,current_name,selected_name,validate)
    local actions=wt and wt.actions
    local selected=actions and actions[selected_name]
    if not is_shoot_action(selected) or selected.use_charge then return nil end
    local current=actions[current_name]
    local result,count=nil,0
    local function try(key,link)
        local raw=raw_step(wt,key,primary_true,true)
        if raw and (not link or endpoint(link,selected_name,validate,key,raw))
            and (link or admitted(validate,key,raw,selected_name)) then
            count=count+1;result={key=key,raw=raw,action=selected_name}
        end
    end
    if current then
        for key,link in pairs(current.allowed_chain_actions or {}) do try(key,link) end
    else try(selected.start_input) end
    return count==1 and result or nil
end
function M.reload_route(wt,current_name,validate)
    local actions=wt and wt.actions or {}
    local current=actions[current_name]
    local result,count=nil,0
    local seen={}
    local function try(key,name,link)
        local action=actions[name]
        if not action or (action.kind~='reload_state' and action.kind~='reload_shotgun') then return end
        local raw=raw_step(wt,key,reload_true,true)
        if raw and (not link or endpoint(link,name,validate,key,raw))
            and (link or admitted(validate,key,raw,name)) and not seen[key] then
            seen[key]=true;count=count+1;result={key=key,raw=raw,action=name}
        end
    end
    if current then
        for key,link in pairs(current.allowed_chain_actions or {}) do
            for _,entry in ipairs(links(link)) do try(key,entry.action_name,link) end
        end
    else
        for name,a in pairs(actions) do try(a.start_input,name) end
    end
    return count==1 and result or nil
end
-- Only the source-confirmed charge_ammo -> primary-release -> shoot graph.
-- Staff, overload/plasma and secondary/ADS activation keep existing owners.
local charge_graph_cache=setmetatable({},{__mode='k'})
function M.charge_route(wt,current_name,alternate,validate)
    local actions=wt and wt.actions
    if type(actions)~='table' then return nil end
    local has_charge=charge_graph_cache[actions]
    if has_charge==nil then
        has_charge=false
        for _,a in pairs(actions) do if a.kind=='charge_ammo' then has_charge=true;break end end
        charge_graph_cache[actions]=has_charge
    end
    if not has_charge then return nil end
    local current=actions[current_name]
    local candidates={}
    local function add(name,key)
        local a=actions[name]
        if a and a.kind=='charge_ammo' and raw_step(wt,key,primary_true,true) then
            candidates[name]=key
        end
    end
    if current and current.kind=='charge_ammo' then
        add(current_name,current.start_input)
    elseif current then
        for key,link in pairs(current.allowed_chain_actions or {}) do
            for _,entry in ipairs(links(link)) do
                if endpoint(link,entry.action_name,validate,key,raw_step(wt,key,primary_true,true)) then
                    add(entry.action_name,key)
                end
            end
        end
    else
        local function visit(nodes,in_secondary)
            for _,node in ipairs(type(nodes)=='table' and nodes or {}) do
                local secondary=in_secondary
                local inp=wt.action_inputs and wt.action_inputs[node.input]
                for _,step in ipairs(inp and inp.input_sequence or {}) do
                    if step.input=='action_two_hold' and step.value==true then secondary=true end
                end
                if secondary==alternate then
                    for name,a in pairs(actions) do
                        if a.start_input==node.input then add(name,node.input) end
                    end
                end
                if type(node.transition)=='table' then visit(node.transition,secondary) end
            end
        end
        visit(wt and wt.action_input_hierarchy,false)
    end
    local result,count=nil,0
    for name,key in pairs(candidates) do
        local charge=actions[name]
        for release,link in pairs(charge.allowed_chain_actions or {}) do
            local entries=links(link)
            local entry=#entries==1 and entries[1]
            local shot=entry and actions[entry.action_name]
            local raw=raw_step(wt,release,primary_false,false)
            if raw and shot and shot.use_charge==true and is_shoot_action(shot)
                and (name==current_name or admitted(validate,key,raw_step(wt,key,primary_true,true))) then
                count=count+1
                result={start_key=key,start_raw=raw_step(wt,key,primary_true,true),
                    charge_name=name,charge=charge,release_key=release,release_raw=raw,
                    shot_name=entry.action_name,shot=shot}
            end
        end
    end
    return count==1 and result or nil
end

-- Adapter called from the existing fixed-step input hook, after the existing
-- staff/plasma controllers and before generic fire. It never writes ADS keys.
local function same_charge143(p,wa,ext)
    return p and p.charge_context143~=nil and wa==p.charge_component143
        and ext==p.ext and ext._action_handler==p.native_handler25
        and wa.template_name==p.weapon and wa.current_action_name==p.route.charge_name
        and native_field146(wa,'start_t')==p.charge_start143
        and native_field146(wa,'action_context_id')==p.charge_context143
        and native_field146(wa,'used_input')==p.route.start_raw
end
function M.new_lifecycle(shared,cache_value)
    local mod=shared.mod
    local Fixed=require('scripts/utilities/fixed_frame')
    local Ammo=require('scripts/utilities/ammo')
    local saved=type(mod.persistent_table)=='function' and mod:persistent_table('ranged146_teardown') or {}
    local s={pending=nil,reload=nil,retry_at=0,stats={},drain=saved.drain,
        last_main25=nil,last_fixed25=nil}
    local function note(key) s.stats[key]=(s.stats[key] or 0)+1 end
    function s:cancel(abort)
        if abort and self.pending then
            local p=self.pending
            if p.abort then p.queued_cancel_raw=p.abort() end
            p.abort=nil;self.drain=p;saved.drain=p
            if type(mod.hook_enable)=='function' then mod:hook_enable('HumanInputHandler','_parse_input') end
        end
        self.pending=nil;self.reload=nil;self.retry_at=0
        mod._shot_auto_authorization13=nil
    end
    -- Use the SAME fixed-step input owner for one cleanup frame. DMF has no
    -- ephemeral hold input: reload alone loses to release-first hierarchies.
    -- Carry a teardown descriptor across DMF reload, never a held input.
    function s:shutdown(exit_game)
        local p=self.pending or self.drain
        self:cancel()
        local unit
        if p and not p.released and not exit_game then
            local _, current = shared._direct_local_context()
            unit = current
        end
        if p and unit == p.unit then
            p.abort=nil
            self.drain=p;saved.drain=p
            if type(mod.hook_enable)=='function' then mod:hook_enable('HumanInputHandler','_parse_input') end
        else self.drain=nil;saved.drain=nil end
    end
    function s:drain_tick(handler,cache,service,index)
        local p=self.drain
        if not p then return false end
        if not handler or not handler._player or not shared._player_is_local_human(handler._player) then return false end
        local owner, unit = shared._direct_local_context()
        if owner and handler._player ~= owner then return false end
        if not owner or unit ~= p.unit then
            self.drain=nil;saved.drain=nil
            note('teardown_owner_changed')
            if not mod:is_enabled() and type(mod.hook_disable)=='function' then
                mod:hook_disable('HumanInputHandler','_parse_input')
            end
            return true
        end
        -- Defensive secondary gate: a native wield always invalidates an older
        -- teardown, even when some future caller invokes drain_tick directly.
        -- No physical or synthetic weapon selection cache entry is rewritten.
        local manual_wield={
            'wield_1','wield_2','wield_3','wield_3_gamepad','wield_4','wield_5',
            'quick_wield','wield_scroll_up','wield_scroll_down',
        }
        for i=1,#manual_wield do
            local name=manual_wield[i]
            if cache_value(handler,cache,index,name) or shared._input_bool(service,name) then
                self:drop_drain_for_manual_wield()
                return false
            end
        end
        local data=ScriptUnit.has_extension(unit,'unit_data_system')
        if data and type(shared._safe_extension_resimulating)=='function' then
            local ok,resim=pcall(shared._safe_extension_resimulating,data)
            if not ok or resim then return false end
        end
        self.drain=nil;saved.drain=nil
        local function finish(reason)
            note(reason)
            if not mod:is_enabled() and type(mod.hook_disable)=='function' then
                mod:hook_disable('HumanInputHandler','_parse_input')
            end
            return true
        end
        local inv=shared._read_component(p.unit,'inventory')
        local wa=shared._read_component(p.unit,'weapon_action')
        local ext=ScriptUnit.has_extension(p.unit,'weapon_system')
        if not inv or inv.wielded_slot~='slot_secondary' or not wa or wa.template_name~=p.weapon
            or ext~=p.ext then return finish('teardown_weapon_changed') end
        local wt=ext:weapon_template()
        local action=wt and wt.actions and wt.actions[wa.current_action_name]
        if not action or action.kind~='charge_ammo' or not same_charge143(p,wa,ext) then return finish('teardown_already_finished') end
        local manual=cache_value(handler,cache,index,'action_one_pressed')
            or cache_value(handler,cache,index,'action_one_hold')
            or shared._input_bool(service,'action_one_pressed') or shared._input_bool(service,'action_one_hold')
        for _,key in ipairs(shared.FIRE_MANUAL_ACTIONS or {}) do
            manual=manual or (key~=p.queued_cancel_raw and cache_value(handler,cache,index,key))
                or shared._input_bool(service,key)
        end
        if manual then return finish('teardown_manual_takeover') end
        local valid=M.live_validator(wt,wa,ext,p.unit,Fixed.get_latest_fixed_time())
        local route=M.reload_route(wt,wa.current_action_name,valid)
        local _,hv=cache_value(handler,cache,index,'action_one_hold')
        local _,reload=cache_value(handler,cache,index,route and route.raw)
        if not route or not hv or not reload then return finish('teardown_cancel_unavailable') end
        -- Hold only in this cancellation frame so native release cannot win;
        -- reload replaces the charge. Subsequent frames are purely native.
        hv[index]=true;reload[index]=true
        return finish('teardown_cancel_emitted')
    end
    function s:drop_drain_for_manual_wield()
        -- A manual wield invalidates an older deferred charge teardown. Never
        -- replay that old reload/hold after the player selects another slot.
        self.drain=nil
        saved.drain=nil
        note('teardown_manual_wield_priority146')
    end
    function s:manual_handoff(handler,cache,service,index)
        local p=self.pending
        if not p or not handler or handler._player~=mod._cached_player
            or handler._player.player_unit~=p.unit then return false end
        if shared._input_bool(service,'action_one_pressed') or shared._input_bool(service,'action_one_hold')
            or cache_value(handler,cache,index,'action_one_pressed')
            or cache_value(handler,cache,index,'action_one_hold') then return false end
        local wa=shared._read_component(p.unit,'weapon_action')
        local ext=ScriptUnit.has_extension(p.unit,'weapon_system')
        if not wa or wa.template_name~=p.weapon or ext~=p.ext then return false end
        local wt=ext:weapon_template()
        local action=wt and wt.actions and wt.actions[wa.current_action_name]
        if not action or action.kind~='charge_ammo' or not same_charge143(p,wa,ext) then return false end
        local valid=M.live_validator(wt,wa,ext,p.unit,Fixed.get_latest_fixed_time())
        local _,hv=cache_value(handler,cache,index,'action_one_hold')
        if not hv then return false end
        for _,raw in ipairs(shared.FIRE_MANUAL_ACTIONS or {}) do
            if cache_value(handler,cache,index,raw) or shared._input_bool(service,raw) then
                for key in pairs(action.allowed_chain_actions or {}) do
                    if raw_step(wt,key,{[raw]=true},true)==raw and admitted(valid,key,raw) then
                        hv[index]=true -- one final hold lets the player's native input win over release
                        self:cancel();note('charge_manual_handoff');return true
                    end
                end
            end
        end
        return false
    end
    function s:tick(handler,cache,service,index)
        if self:drain_tick(handler,cache,service,index) then return true end
        if not handler or not handler._player or handler._player~=mod._cached_player
            or not shared._player_is_local_human(handler._player) then return false end
        local unit=handler._player.player_unit
        local data=ScriptUnit.has_extension(unit,'unit_data_system')
        if data and type(shared._safe_extension_resimulating)=='function' then
            local ok,resim=pcall(shared._safe_extension_resimulating,data)
            if not ok or resim then return false end
        end
        local wa=shared._read_component(unit,'weapon_action')
        local inv=shared._read_component(unit,'inventory')
        if not wa or (inv and inv.wielded_slot~='slot_secondary') then self:cancel();return false end
        local ext=ScriptUnit.has_extension(unit,'weapon_system')
        local wt=ext and ext.weapon_template and ext:weapon_template()
        local current=wt and wt.actions and wt.actions[wa.current_action_name]
        local alternate=shared._read_component(unit,'alternate_fire')
        alternate=alternate and alternate.is_active==true or false
        local owned=self.pending~=nil or self.reload~=nil
        local t=shared._now()
        if type(t)~='number' or t~=t or t==math.huge or t==-math.huge then
            self:cancel(true)
            note('invalid_native_clock')
            return owned
        end
        local fixed25=Fixed.get_latest_fixed_time()
        if not valid_resource(fixed25) then
            self:cancel();note('invalid_fixed_clock25');return owned
        end
        local rewound25=(self.last_main25 and t<self.last_main25)
            or (self.last_fixed25 and fixed25<self.last_fixed25)
        self.last_main25=t;self.last_fixed25=fixed25
        if rewound25 then self:cancel();note('charge_clock_changed25');return owned end
        if self.pending and ((self.pending.handler and self.pending.handler~=handler)
            or (self.pending.native_handler25 and self.pending.native_handler25~=(ext and ext._action_handler))) then
            self:cancel();note('charge_handler_changed25');return true
        end
        local valid=M.live_validator(wt,wa,ext,unit,fixed25)
        local route=M.charge_route(wt,wa.current_action_name,alternate,valid)
        local press,pv=cache_value(handler,cache,index,'action_one_pressed')
        local hold,hv=cache_value(handler,cache,index,'action_one_hold')
        local release,rv=cache_value(handler,cache,index,'action_one_release')
        local function emit(raw)
            local _,values=cache_value(handler,cache,index,raw)
            if not values then return false end
            values[index]=true;return true
        end
        local pending=self.pending
        if pending and not pending.released and current and current.kind=='charge_ammo' then
            local start=native_field146(wa,'start_t')
            local context=native_field146(wa,'action_context_id')
            if pending.charge_context143==nil and pending.unit==unit and pending.ext==ext
                and pending.weapon==wa.template_name and pending.alternate==alternate
                and wa.current_action_name==pending.route.charge_name
                and valid_resource(start) and start>=pending.request_fixed143 and start<=fixed25
                and context~=nil and context~=pending.before_context143
                and native_field146(wa,'used_input')==pending.route.start_raw then
                pending.charge_context143=context;pending.charge_start143=start
                pending.charge_component143=wa
                note('charge_native_ack143')
            end
            if not same_charge143(pending,wa,ext) then
                self:cancel();note('charge_identity_changed143');return true
            end
        end
        local primary=press or hold or release or shared._input_bool(service,'action_one_pressed')
            or shared._input_bool(service,'action_one_hold') or shared._input_bool(service,'action_one_release')
        local hard=false
        for _,key in ipairs(shared.FIRE_MANUAL_ACTIONS or {}) do
            hard=hard or cache_value(handler,cache,index,key) or shared._input_bool(service,key)
        end
        local exact=false
        if primary and not hard and type(shared._physical_hold)=='function' then
            local rp,kp=shared._physical_hold(service,'action_one_pressed')
            local rh,kh=shared._physical_hold(service,'action_one_hold')
            local rr,kr=shared._physical_hold(service,'action_one_release')
            exact=kp and kh and kr and (rp or rh or rr) and rp==press and rh==hold and rr==release
                and type(pv)=='table' and type(hv)=='table' and type(rv)=='table'
                and pv~=hv and pv~=rv and hv~=rv and not getmetatable(pv)
                and not getmetatable(hv) and not getmetatable(rv)
                and pv[index]==rp and hv[index]==rh and rv[index]==rr
        end
        local competing=exact and (same_charge143(pending,wa,ext)
            or (not pending and not self.reload and wa.current_action_name=='none' and route~=nil
                and (press or hold) and not release))
        -- Manual ADS changes are observed as a native mode change below, never
        -- countered with an action_two_* input from this controller.
        if hard or (primary and not competing) then
            if self:manual_handoff(handler,cache,service,index) then return true end
            self:cancel();note('manual');return owned or route~=nil
        end
        -- Do not take over a native charge that started outside this owner.
        if not pending and current and current.kind=='charge_ammo' then return true end
        local function settle_primary143(p,h,r)
            if competing then
                if pv[index]~=press or hv[index]~=hold or rv[index]~=release then return false end
                pv[index],hv[index],rv[index]=p,h,r
                note('charge_primary_admitted143')
                return true
            end
            if p then pv[index]=true end
            hv[index]=h;rv[index]=r
            return true
        end
        local input_allowed=shared._fire_input_allowed(service) and pv and hv and rv
        local allowed=mod:is_enabled() and input_allowed
            and shared._safe_setting('auto_fire',true)==true
            and not shared._smartdefense_busy(t) and not shared._companion_owns_view()
            and t>=(mod._release_until or 0) and pv and hv and rv
        local active=allowed and shared._trigger_activation_ok19()
        local slot=shared._read_component(unit,'slot_secondary')
        local ok,clip=pcall(Ammo.current_ammo_in_clips,slot)
        local reserve=slot and tonumber(slot.current_ammunition_reserve)
        if (ok and clip~=nil and not valid_resource(clip))
            or (reserve~=nil and not valid_resource(reserve)) then
            self:cancel(true)
            note('invalid_native_ammunition')
            return owned
        end
        local state=shared._read_component(unit,'character_state')
        local walking=state and (state.state_name=='walking' or state.state_name=='sprinting'
            or state.state_name=='dodging' or state.state_name=='sliding')
        active=active and walking and shared._health_alive(unit) and not (mod._wield_guard85 and mod._wield_guard85:active(t,unit))
        if self.reload then
            if self.reload.unit~=unit or self.reload.weapon~=wa.template_name or self.reload.ext~=ext or not active then
                self.reload=nil;return owned
            end
            if current and (current.kind=='reload_state' or current.kind=='reload_shotgun') then
                self.reload.observed=true;note('reload_observed');return true
            end
            if self.reload.observed or t>=self.reload.deadline or (ok and type(clip)=='number' and clip>0) then
                self.reload=nil;note('reload_recover');return true
            end
            return true -- exactly one reload press; wait for native acknowledgement
        end
        local function cancel_charge(reason)
            -- Releasing this weapon is a shot. A confirmed nonfiring reload
            -- chain takes precedence; never synthesize a release to abort it.
            local same_weapon=pending and pending.unit==unit and pending.weapon==wa.template_name and pending.ext==ext
            local cancel=same_weapon and same_charge143(pending,wa,ext) and pv and hv and rv
                and M.reload_route(wt,wa.current_action_name,valid)
            if pending and current and current.kind=='charge_ammo' and cancel and emit(cancel.raw) then
                -- Suppress release-before-reload for ONE exact owned cleanup frame.
                if competing then settle_primary143(false,true,false) else hv[index]=true end
                self.reload={unit=unit,weapon=wa.template_name,ext=ext,deadline=t+1,observed=false}
                note('charge_cancel_reload')
            end
            if not cancel then note('charge_cancel_unavailable') end
            self.pending=nil;mod._shot_auto_authorization13=nil;note(reason)
        end
        if pending and (pending.unit~=unit or pending.weapon~=wa.template_name or pending.ext~=ext
            or pending.alternate~=alternate) then cancel_charge('charge_mode_changed');return true end
        if pending and pending.released then
            local observed=wa.current_action_name=='none'
                and native_field146(wa,'previous_action_name') or wa.current_action_name
            local start=native_field146(wa,'start_t')
            if observed==pending.route.shot_name and valid_resource(start)
                and valid_resource(pending.release_fixed25)
                and start>=pending.release_fixed25 and start<=fixed25+0.00001
                and (not valid_resource(pending.release_pre_start25) or start>pending.release_pre_start25) then
                self.pending=nil;note('charge_fire_observed');return true
            end
        end
        if pending and current and current.kind~='charge_ammo'
            and wa.current_action_name~=pending.source then
            self.pending=nil;note('charge_interrupted');return true
        end
        -- After the native release has been emitted, it belongs to the weapon
        -- action. A later retarget, reload scan or automatic safety cancellation
        -- must NOT inject a competing reload or second release. Observe the
        -- actual shoot action; on timeout classify UNKNOWN without a false hit.
        if pending and pending.released then
            if t>=pending.deadline+0.40 then
                self.pending=nil
                mod._shot_auto_authorization13=nil
                note('charge_release_unconfirmed')
            end
            return true
        end
        if pending and (not active or t>=pending.deadline) then cancel_charge('charge_inactive');return true end
        local objective=mod._fire_ticket and mod._fire_ticket.objective
            or mod._fire_observation and mod._fire_observation.objective
            or mod._target and mod._target.objective
        if not pending and objective then return false end
        -- Reload is started only for an empty clip with a real reserve and a
        -- valid native reload lane. Never reload a staff or hijack a special.
        if not pending and active and ok and type(clip)=='number' and clip<=0
            and reserve and reserve>0 and t>=self.retry_at and shared._weapon_is_ranged(unit)
            and (not current or current.kind~='overload_charge') then
            local reload=M.reload_route(wt,wa.current_action_name,valid)
            if reload and emit(reload.raw) then
                self.reload={unit=unit,weapon=wa.template_name,ext=ext,deadline=t+1,observed=false}
                self.retry_at=t+1;note('reload_start');return true
            end
        end
        if not route and not pending then
            -- A conditional primary array with no exact legal endpoint must
            -- not fall through to the old generic ticket injector.
            for key,link in pairs(current and current.allowed_chain_actions or {}) do
                if type(link)=='table' and #link>0 and M.primary_raw(wt,key) then
                    local recognized,resolved=false,false
                    for _,entry in ipairs(link) do
                        if is_shoot_action(wt.actions[entry.action_name]) then
                            recognized=true
                            resolved=resolved or M.fire_route(wt,wa.current_action_name,entry.action_name,valid)~=nil
                        end
                    end
                    if recognized and not resolved then note('array_input_veto');return true end
                end
            end
            return wt and wt.actions and charge_graph_cache[wt.actions]==true or false
        end
        if not active or not ok or type(clip)~='number' or clip<=0 then
            if pending then cancel_charge('charge_resource_veto') end
            return true
        end
        local target=mod._target
        local geometry=false
        if target and target.unit and not target.objective and not target.smart_melee
            and shared._target_alive(target.unit,false) and shared._fire_alignment then
            local pos,fwd=shared._hook_camera(nil,handler._player,unit)
            if pos and fwd then
                local profile=shared._weapon_aim_profile(unit)
                local yes,aligned=pcall(shared._fire_alignment,target,pos,fwd,profile)
                geometry=yes and aligned==true
                if geometry and shared._direct_enemy19 then
                    local good,hostile=pcall(shared._direct_enemy19,unit,profile,pos,fwd,'charge')
                    geometry=good and hostile==target.unit
                else geometry=false end
                if geometry and mod._spread57 and shared._safe_setting('smart_spread_gate56',true) then
                    local good,admit=pcall(mod._spread57.allows,mod._spread57,{fresh=true,
                        player=unit,target=target.unit,profile=profile,
                        position=pos,direction=fwd,distance=target.distance,zone=target.hit_zone,
                        now=t,requested=target,force_head=target.force_headshot==true,
                        imminent=shared._dot_fire_decision146 and select(2,shared._dot_fire_decision146(target.unit,target.distance)) or false})
                    geometry=good and admit==true
                end
            end
        end
        if not geometry or (pending and pending.target~=target.unit) then
            if pending then cancel_charge('charge_target_lost') end
            return true
        end
        if not pending then
            -- We need an immediately legal nonfiring cancellation in the
            -- charge graph. For full clips with no reload lane fail closed.
            local cancel=M.reload_route(wt,route.charge_name,nil)
            -- Cancellation timing/state predicates must be immediately available.
            -- A boolean valid at start is insufficient for a later delayed lane.
            local cancel_link=cancel and route.charge.allowed_chain_actions[cancel.key]
            local immediate=type(cancel_link)=='table' and #cancel_link==0
                and (cancel_link.chain_time==nil or cancel_link.chain_time==0)
                and cancel_link.chain_until==nil and cancel_link.running_action_state_requirement==nil
            local cancel_action=cancel and wt.actions[cancel.action]
            local capacity_ok,capacity=pcall(Ammo.max_ammo_in_clips,slot)
            if not cancel or not immediate or not cancel_action or cancel_action.action_condition_func
                or not capacity_ok or not valid_resource(capacity) or clip>=capacity
                or not reserve or reserve<=0 then note('charge_no_safe_cancel');return true end
            local charge_total=tonumber(route.charge.total_time)
            if charge_total~=nil and not valid_resource(charge_total) then
                note('invalid_native_charge_duration')
                return true
            end
            local start_ok,resolved=admitted(valid,route.start_key,route.start_raw,route.charge_name)
            if not start_ok or resolved~=route.charge_name then return true end
            if competing then
                if not settle_primary143(route.start_raw=='action_one_pressed',route.start_raw=='action_one_hold',false) then return true end
            elseif not emit(route.start_raw) then return true end
            self.pending={unit=unit,handler=handler,weapon=wa.template_name,ext=ext,alternate=alternate,target=target.unit,
                native_handler25=ext._action_handler,
                route=route,source=wa.current_action_name,
                request_fixed143=fixed25,before_context143=native_field146(wa,'action_context_id'),
                deadline=t+math.min(3,math.max(0.3,charge_total or 3))}
            local expected_weapon=wa.template_name
            self.pending.abort=function()
                local current_service=shared._input_service()
                if not shared._fire_input_allowed(current_service) then return end
                if shared._input_bool(current_service,'action_one_pressed') or shared._input_bool(current_service,'action_one_hold') then return end
                for _,key in ipairs(shared.FIRE_MANUAL_ACTIONS or {}) do
                    if shared._input_bool(current_service,key) then return end
                end
                local observed=shared._read_component(unit,'weapon_action')
                local inventory=shared._read_component(unit,'inventory')
                if not observed or observed.template_name~=expected_weapon or not inventory
                    or inventory.wielded_slot~='slot_secondary'
                    or ScriptUnit.has_extension(unit,'weapon_system')~=ext
                    or not same_charge143(self.pending,observed,ext)
                    or not wt.actions[observed.current_action_name]
                    or wt.actions[observed.current_action_name].kind~='charge_ammo' then return end
                local fresh_valid=M.live_validator(wt,observed,ext,unit,Fixed.get_latest_fixed_time())
                local rr=M.reload_route(wt,observed.current_action_name,fresh_valid)
                if not rr then return end
                for i,key in ipairs(handler._ephemeral_actions or {}) do
                    if key==rr.raw and handler._ephemeral_action_cache then
                        handler._ephemeral_action_cache[i]=true;return rr.raw
                    end
                end
            end
            note('charge_start');return true
        end
        if not current or not same_charge143(pending,wa,ext) then return true end
        local charge=shared._read_component(unit,'action_module_charge')
        local level=charge and tonumber(charge.charge_level)
        local maximum=charge and tonumber(charge.max_charge)
        if not level or level~=level or level<0 or level>1 or not maximum or maximum~=maximum or maximum<=0 or maximum>1 then
            cancel_charge('charge_unknown_level');return true
        end
        -- Actual capped charge, including low-ammo native caps; never assume 1.
        if pending.released then return true end
        if level>=maximum and admitted(valid,pending.route.release_key,pending.route.release_raw,pending.route.shot_name) then
            -- The declared native release route is a false raw value, not
            -- a generic action_one_release=true. In particular these lasguns
            -- chain on action_one_hold=false, even with a competing hold.
            if not settle_primary143(false,false,false) then return true end
            mod._shot_auto_authorization13={player=unit,weapon=wa.template_name,
                target=target.unit,zone=target.hit_zone,t=t,origin='auto_charge_native',
                action=pending.route.shot_name}
            pending.released=true;pending.release_fixed25=fixed25
            pending.release_pre_start25=native_field146(wa,'start_t')
            note('charge_release');return true
        end
        if not pending.released and settle_primary143(false,true,false) then note('charge_hold') end
        return true
    end
    return s
end
return M
