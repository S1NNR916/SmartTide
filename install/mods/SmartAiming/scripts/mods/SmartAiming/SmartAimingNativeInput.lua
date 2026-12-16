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
-- HOTFIX4: Plasma is overload_charge -> positive LMB, not charge_ammo release.
-- Structural identity is useful before the native chain admits its successor.
function M.plasma_brace_route04(wt)
    if not wt or (wt.name~='plasmagun_p1_m1' and wt.name~='plasmagun_p1_m2') then return end
    local a=wt.actions
    local root=a and a.action_charge
    local shot=a and a.action_shoot_charged
    local link=root and root.allowed_chain_actions and root.allowed_chain_actions.shoot_braced
    if not root or root.kind~='overload_charge' or root.start_input~='brace'
        or root.stop_input~='brace_release' or not root.charge_template
        or not shot or shot.kind~='shoot_hit_scan' or shot.use_charge~=true or not shot.charge_template
        or not link or link.action_name~='action_shoot_charged'
        or M.primary_raw(wt,'shoot_braced')~='action_one_pressed' then return end
    return shot,root
end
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
function M.native_special_routes25(wt,current_action)
    local actions=wt and wt.actions
    if type(actions)~='table' or type(wt.action_inputs)~='table' then
        return {},'native-template-unavailable',{}
    end
    local extra={weapon_extra_pressed=true,weapon_extra_hold=true,weapon_extra_release=true}
    local routes,other={},{}
    -- DEV27: nil retains the historical static root inventory API. The
    -- production caller supplies the exact current action (or the original
    -- source of an already owned HOLD). A chained endpoint need not declare
    -- start_input, and a global root is not permission in a running context.
    local current=type(current_action)=='string' and actions[current_action] or nil
    if current_action~=nil and current_action~='none' and type(current)~='table' then
        return {},'native-current-action-unavailable',{}
    end
    local function extra_step(key,value)
        local raw=raw_step(wt,key,extra,value)
        local input=wt.action_inputs[key]
        local step=raw and input and input.input_sequence and input.input_sequence[1]
        if not step or step.hold_input_alias or (step.hold_input and step.hold_input~=raw)
            or (value==false and step.hold_input) then return nil end
        return raw,step
    end
    -- All of these windups share a two-element release parser. Their legal
    -- contact, animation gate and end-of-windup behavior differ per action.
    local bash=wt.name=='autogun_p3_m1' or wt.name=='autogun_p3_m2' or wt.name=='autogun_p3_m3'
        or wt.name=='shotgun_p2_m1' or wt.name=='shotgun_p2_m3'
    local staff=wt.name=='forcestaff_p1_m1' or wt.name=='forcestaff_p2_m1'
        or wt.name=='forcestaff_p3_m1' or wt.name=='forcestaff_p4_m1'
    local shield=wt.name=='shotpistol_shield_p1_m1'
    local function heavy_endpoint(start,entry,contact)
        local on_end=start.conditional_state_to_action_input
        local forced=on_end and on_end.action_end and on_end.action_end.input_name=='special_action_heavy'
        local profile=contact and contact.damage_profile and contact.damage_profile.name
        if not contact or contact.kind~='sweep' or start.kind~='windup' then return false end
        if staff and start.total_time==1.1 and forced then
            return start==actions.action_stab_start and start.start_input=='special_action_hold'
                    and entry.action_name=='action_stab_heavy' and entry.chain_time==.4 and profile=='force_staff_bash_stab_heavy'
                or start==actions.action_swipe_start and start.start_input==nil
                    and entry.action_name=='action_swipe_heavy' and entry.chain_time==.6 and profile=='heavy_force_staff_bash'
        end
        if start.start_input~='special_action_hold' then return false end
        if wt.name=='lasgun_p2_m3' then
            return start==actions.action_slash_start and start.total_time==.75 and forced
                and entry.action_name=='action_slash' and entry.chain_time==.25 and profile=='bayonette_weapon_special_slash'
        end
        if forced then return false end
        if wt.name=='lasgun_p2_m1' or wt.name=='lasgun_p2_m2' then
            return start==actions.action_stab_start and start.total_time==math.huge
                and entry.action_name=='action_stab_heavy' and entry.chain_time==.65 and profile=='bayonette_weapon_special_stab_heavy'
        end
        if start~=actions.action_bash_start or entry.action_name~='action_bash_heavy' then return false end
        return bash and start.total_time==math.huge and entry.chain_time==.35 and profile=='autogun_weapon_special_bash_heavy'
            or shield and start.total_time==2 and entry.chain_time==.525 and profile=='shotpistol_weapon_special_heavy'
    end
    local function heavy_release30(key,start,entry,contact)
        if key~='special_action_heavy' or not heavy_endpoint(start,entry,contact) then return nil end
        local def=wt.action_inputs[key]
        local seq=def and def.input_sequence
        if type(seq)~='table' or #seq~=2 then return nil end
        local a,b=seq[1],seq[2]
        if type(a)~='table' or type(b)~='table' or a.input~='weapon_extra_hold' or a.value~=true or a.duration~=.25
            or b.input~='weapon_extra_hold' or b.value~=false
            or b.auto_complete~=shield or b.time_window~=1.5 then return nil end
        -- Only this exact native two-step contract is recognized. Extra parser
        -- keys (mixed inputs, aliases, auto-completion, another duration/window)
        -- would require a distinct contract, not the generic raw-step fallback.
        for field in pairs(a) do
            if field~='input' and field~='value' and field~='duration' then return nil end
        end
        for field in pairs(b) do
            if field~='input' and field~='value' and field~='auto_complete' and field~='time_window' then return nil end
        end
        return 'weapon_extra_hold',b,a.duration
    end
    local function contact_time(action)
        local value=action.kind=='push' and action.damage_time or action.damage_window_start
        return valid_resource(value) and value or nil
    end
    local function add(name,action,key,raw,contact_name,contact,follow_key,follow_raw,follow_step,entry,parser_hold)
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
            native_parser_duration_s=parser_hold,
            forced_end143=parser_hold~=nil and action.conditional_state_to_action_input
                and action.conditional_state_to_action_input.action_end
                and action.conditional_state_to_action_input.action_end.input_name==follow_key or false,
            parser_auto143=parser_hold~=nil and follow_step.auto_complete==true or false,
            native_minimum_hold_s=valid_resource(hold) and hold or nil,
            first_contact_s=contact_time(contact)}
        -- Lua's and/or expression cannot retain a false value.
        if follow_raw then routes[#routes].follow_raw_value=false end
    end
    local function annotate(first,source,link,entry,index)
        for i=first,#routes do
            local r=routes[i]
            r.source_action56=source
            r.source_settings56=source and actions[source] or nil
            r.source_link56=link
            r.source_entry56=entry
            r.source_branch56=index
            r.discovery_order56=i
        end
    end
    local function describe(name,action,key,raw,source,link,entry,index)
        if type(action)~='table' or not raw then return end
        local first=#routes+1
        if action.kind=='push' or action.kind=='sweep' then
            add(name,action,key,raw,name,action)
        elseif action.kind=='windup' and raw=='weapon_extra_hold' then
            for follow_key,follow_link in pairs(action.allowed_chain_actions or {}) do
                local follow_raw,step=extra_step(follow_key,false)
                for _,follow_entry in ipairs(links(follow_link)) do
                    local contact=type(follow_entry)=='table' and actions[follow_entry.action_name]
                    local raw_release,release_step,parser_hold=follow_raw,step,nil
                    if follow_key=='special_action_heavy' and type(follow_entry)=='table' then
                        raw_release,release_step,parser_hold=heavy_release30(follow_key,action,follow_entry,contact)
                    end
                    if raw_release=='weapon_extra_hold' and type(contact)=='table'
                        and (contact.kind=='sweep' or contact.kind=='push') then
                        add(name,action,key,raw,follow_entry.action_name,contact,
                            follow_key,raw_release,release_step,follow_entry,parser_hold)
                    end
                end
            end
        else
            other[#other+1]={action=name,kind=action.kind,input_key=key,
                raw_input=raw,reason='not-defensive-contact-route'}
        end
        annotate(first,source,link,entry,index)
    end
    if current then
        -- Enumerate actual ordered chain endpoints. These are descriptions,
        -- not pre-approved transitions. The native ActionHandler decides
        -- which branch is valid at the current fixed time (including reload
        -- state callbacks). No callback is invoked in descriptor discovery.
        local keys={}
        for key in pairs(current.allowed_chain_actions or {}) do
            if type(key)=='string' then keys[#keys+1]=key end
        end
        table.sort(keys)
        for _,key in ipairs(keys) do
            local link=current.allowed_chain_actions[key]
            local raw=extra_step(key,true)
            if raw then
                local entries=links(link)
                local counts,seen={},{}
                for _,entry in ipairs(entries) do
                    local name=type(entry)=='table' and entry.action_name
                    if type(name)=='string' then counts[name]=(counts[name] or 0)+1 end
                end
                for index,entry in ipairs(entries) do
                    local name=type(entry)=='table' and entry.action_name
                    if type(name)=='string' and not seen[name] then
                        seen[name]=true
                        -- An endpoint repeated in one native input array cannot
                        -- establish an exact selected branch from its name.
                        -- Keep that ambiguous route out of automatic offers.
                        if counts[name]==1 then
                            describe(name,actions[name],key,raw,current_action,link,entry,index)
                        end
                    end
                end
            end
        end
    else
        for name,action in pairs(actions) do
            local key=type(action)=='table' and action.start_input
            local raw=key and extra_step(key,true)
            if raw then describe(name,action,key,raw,current_action) end
        end
    end
    -- Exact Gauntlet graph: its windup starts with PRESS, not HOLD. Its
    -- execute parser is two steps (true duration 0, false auto-complete).
    -- Keep it distinct from defensive push, P3 and the Arc light release.
    if wt.name=='ogryn_gauntlet_p1_m1' then
        local root,contact=actions.action_start_special,actions.action_execute_special
        local press=wt.action_inputs.special_action_start
        local execute=wt.action_inputs.special_action_execute
        local seq=execute and execute.input_sequence
        local first,last=seq and seq[1],seq and seq[2]
        local chain=root and root.allowed_chain_actions and root.allowed_chain_actions.special_action_execute
        local on_end=root and root.conditional_state_to_action_input and root.conditional_state_to_action_input.action_end
        local source_link=current and current.allowed_chain_actions and current.allowed_chain_actions.special_action_start
        local source_entry,source_index,source_count=nil,nil,0
        for i,e in ipairs(links(source_link)) do
            if type(e)=='table' and e.action_name=='action_start_special' then
                source_count=source_count+1;source_entry=e;source_index=i
            end
        end
        if (not current or source_count>0) and root and root.kind=='windup' and root.start_input=='special_action_start' and root.total_time==3
            and press and raw_step(wt,'special_action_start',extra,true)=='weapon_extra_pressed'
            and type(seq)=='table' and #seq==2 and first.input=='weapon_extra_hold' and first.value==true
            and first.duration==0 and last.input=='weapon_extra_hold' and last.value==false
            and last.auto_complete==true and last.time_window==2.8
            and chain and chain.action_name=='action_execute_special' and chain.chain_time==.5
            and on_end and on_end.input_name=='special_action_execute'
            and contact and contact.kind=='melee_explosive' and contact.allow_even_if_out_of_ammo==true
            and contact.damage_profile and contact.damage_profile.name=='special_grenadier_gauntlet_smiter'
            and contact.explosion_template and contact.explosion_template.name=='special_gauntlet_grenade'
            and contact.ammunition_usage==1 and contact.explosion_delay==.3 then
            add('action_start_special',root,'special_action_start','weapon_extra_pressed',
                'action_execute_special',contact,'special_action_execute','weapon_extra_hold',last,chain,0)
            annotate(#routes,current_action,source_link,source_count==1 and source_entry or nil,
                source_count==1 and source_index or nil)
            local r=routes[#routes]
            r.offense_only49=true;r.hold_raw49='weapon_extra_hold';r.forced_end49=true
        end
    end
    table.sort(routes,function(a,b)
        if a.input_key~=b.input_key then return a.input_key<b.input_key end
        if current then return a.discovery_order56<b.discovery_order56 end
        return a.start_action..'/'..a.contact_action<b.start_action..'/'..b.contact_action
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
        -- 1.14.1 crossbow hip/zoom share last_shoot_action_t. Native
        -- ActionHandler evaluates both action_condition_func callbacks.
        -- Do not authorize a repeat from a stale graph or an unresolved stop.
        local crossbow=wt.name=='crossbow_p1_m1' and
            (expected=='action_shoot_hip' or expected=='action_shoot_zoomed'
                or key=='shoot_pressed' or key=='zoom_shoot')
        if crossbow then
            expected=expected or (key=='shoot_pressed' and 'action_shoot_hip' or 'action_shoot_zoomed')
            local selected=wt.actions[expected]
            local data=ScriptUnit.has_extension(unit,'unit_data_system')
            local slot=native_field146(weapon._inventory_component,'wielded_slot')
            local equipped=slot and weapon._weapons and weapon._weapons[slot]
            if ScriptUnit.has_extension(unit,'weapon_system')~=weapon
                or not selected or (expected~='action_shoot_hip' and expected~='action_shoot_zoomed')
                or type(selected.action_condition_func)~='function' or type(selected.action_finish_func)~='function'
                or not valid_resource(weapon.last_shoot_action_t) or weapon.last_shoot_action_t>clock
                or not data or data.is_resimulating or weapon._unit_data_extension~=data
                or data:read_component('weapon_action')~=wa or not equipped or equipped.weapon_template~=wt
                or native_field146(wa,'slot_name')~=slot or native_field146(wa,'template_name')~=wt.name then return false end
        end
        local ai=ScriptUnit.has_extension(unit,'action_input_system')
        local parser=ai and ai._action_input_parsers and ai._action_input_parsers.weapon_action
        if ai and not parser then return false end
        if not M.parser_allows(parser,wa.template_name,key) then return false end
        local ok,allowed=pcall(weapon.action_input_is_currently_valid,weapon,'weapon_action',key,raw,clock)
        if not ok or allowed~=true then return false end
        local h=weapon._action_handler
        local data=h and h._registered_components and h._registered_components.weapon_action
        if not data or type(weapon.condition_func_params)~='function' then return not crossbow end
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
                return not crossbow and current.stop_input==key,nil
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
            if not crossbow then return h:_validate_chain_action(link,clock,elapsed,scale,wt.actions,params,raw,state) end
            local yes,resolved,settings,reset=h:_validate_chain_action(link,clock,elapsed,scale,wt.actions,params,raw,state)
            return yes==true and resolved==expected,resolved,settings,reset
        end
        if type(h._valid_action_from_action_input)~='function' then return false end
        local name=h:_valid_action_from_action_input(wt.actions,key,clock,0,params,raw)
        return name~=nil and (not crossbow or name==expected),name
    end
end
-- Native shell resource classification only; this does not request special
-- loading or grant primary fire. Preserve the actual cost and charge pools.
function M.native_shell_mode95(wt,current_name,slot,validate)
    if not wt or not wt.actions or not wt.weapon_special_tweak_data or not slot then return nil end
    local current=wt.actions[current_name]
    local loader,name
    for n,a in pairs(wt.actions) do
        if type(a)=='table' and a.kind=='ranged_load_special' then
            if loader then return nil end
            loader,name=a,n
        end
    end
    if not loader or not loader.reload_settings or loader.reload_settings.refill_amount~=1 then return nil end
    if current==loader then return 'LOADING' end
    local special=native_field146(slot,'special_active')
    if special==true then return 'LOADED' end
    if special~=false then return nil end
    local tweak=wt.weapon_special_tweak_data
    local max=tweak and tweak.max_num_charges
    local cost=loader.reload_settings.cost
    if max~=nil and not valid_resource(max) then return nil end
    if max and max>0 then
        local charges=native_field146(slot,'num_special_charges')
        if not valid_resource(charges) or charges>max then return nil end
        if charges<=0 then return 'UNAVAILABLE' end
    elseif cost~=nil then
        if not valid_resource(cost) or not valid_resource(slot.current_ammunition_reserve) then return nil end
        if slot.current_ammunition_reserve<cost then return 'UNAVAILABLE' end
    else
        -- No proven independent resource contract: leave manual native input.
        return nil
    end
    local key=loader.start_input
    local raw=raw_step(wt,key,{weapon_extra_pressed=true},true)
    if not raw or not validate then return 'RESOURCE_ONLY' end
    if current then
        local link=current.allowed_chain_actions and current.allowed_chain_actions[key]
        if link and endpoint(link,name,validate,key,raw) then return 'AVAILABLE' end
    elseif current_name=='none' and admitted(validate,key,raw,name) then return 'AVAILABLE' end
    return 'RESOURCE_ONLY'
end
-- Exact native held hitscan lane, not weapon name, RPM or display profile.
-- No stream/charge/burst conversion. A running non-hold fire mode stays native.
function M.native_continuous_primary95(wt,current_name,validate)
    local actions=wt and wt.actions
    if not actions then return false end
    local function continuous(name)
        local a=actions[name]
        return a and a.kind=='shoot_hit_scan' and not a.use_charge and not a.charge_template
            and not a.burst and not a.burst_settings and a.total_time==math.huge
            and raw_step(wt,a.stop_input,primary_false,false)=='action_one_hold'
            and M.primary_raw(wt,a.start_input)=='action_one_hold'
    end
    local current=actions[current_name]
    if current and is_shoot_action(current) then return continuous(current_name)==true end
    if current and current.kind~='aim' or not current and current_name~='none' then return false end
    if not validate then return false end
    for n,a in pairs(actions) do
        if continuous(n) then
            local key=a.start_input
            local link=current and current.allowed_chain_actions and current.allowed_chain_actions[key]
            if current and link and endpoint(link,n,validate,key,'action_one_hold')
                or not current and admitted(validate,key,'action_one_hold',n) then return true end
        end
    end
    return false
end
function M.fire_route(wt,current_name,selected_name,validate)
    local actions=wt and wt.actions
    local selected=actions and actions[selected_name]
    if not is_shoot_action(selected) or selected.use_charge then return nil end
    local current=actions[current_name]
    if wt.name=='dual_stubpistols_p1_m1' and current
        and (current_name=='action_special_twirl_right' or current_name=='action_special_twirl_left') then
        local right=current_name=='action_special_twirl_right'
        local expected=right and 'action_special_shoot_right' or 'action_special_shoot_left'
        local chain=current.allowed_chain_actions and current.allowed_chain_actions.shoot_pressed
        local raw=raw_step(wt,'shoot_pressed',primary_true,true)
        if current.kind~='windup' or current.total_time~=1.16 or selected_name~=expected
            or not chain or chain.action_name~=expected or chain.chain_time~=.75
            or raw~='action_one_pressed' or not endpoint(chain,expected,validate,'shoot_pressed',raw) then return nil end
        return {key='shoot_pressed',raw=raw,action=expected,kind='twirl_continuation',setup=current_name,
            hand=right and 'right' or 'left',chain_time=chain.chain_time}
    end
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
    local handler=ext and ext._action_handler
    local lanes=handler and handler._registered_components
    local lane=lanes and lanes.weapon_action
    local running=lane and lane.running_action
    local root=p and p.charge_request
    local refs=root and root.refs
    return p and p.charge_context143~=nil and wa==p.charge_component143
        and ext==p.ext and ext._action_handler==p.native_handler25
        and refs and not root.retired and refs.component==wa and refs.extension==ext
        and refs.unit_data==ext._unit_data_extension and refs.native_handler==handler
        and refs.equipment and ext._weapons and ext._weapons[root.slot]==refs.equipment
        and native_field146(ext._inventory_component,'wielded_slot')==root.slot
        and refs.native_player and refs.native_player.player_unit==p.unit
        and refs.clock and root.clock_generation==refs.clock:generation()
        and root.simulation_generation==refs.clock:simulation_generation()
        and running and running._weapon==refs.equipment and running._action_settings==p.route.charge
        and running._player_unit==p.unit and running._physics_world==ext._physics_world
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
    local function observe_charge(p,wa,ext,unit,alternate,fixed)
        if not p or not wa or p.released or p.unit~=unit or p.alternate~=alternate
            or not same_charge143(p,wa,ext) or not valid_resource(fixed) or fixed<p.charge_start143 then return false end
        if not p.charge_acknowledged then p.charge_acknowledged=true;note('charge_native_ack143') end
        return true
    end
    local function settle_charge_shot(p,wa,ext,handoff)
        local request=p and p.native_request
        local generation=request and request.generation
        if not generation then return end
        if not mod._fire_cycle.request_owner(mod,request,wa,ext,p.handler) then
            return 'charge_emission_owner_retired'
        end
        if not p.fire_admitted then
            p.fire_admitted=true
            note(p.native_forced and 'charge_native_forced_admission' or 'charge_native_release_admission')
        end
        local emissions=generation.emissions
        for i=1,#emissions do
            local receipt=emissions[i]
            emissions[i]=nil
            note(receipt.origin=='native_handoff' and 'charge_handoff_emission' or 'charge_fire_observed')
            if receipt.ammo_debit~=nil then
                note('charge_native_payment')
                s.stats.charge_native_debit=(s.stats.charge_native_debit or 0)+receipt.ammo_debit
            end
        end
        if generation.terminal then
            return generation.ordinal>0 and 'charge_native_terminal' or 'charge_terminal_no_emission'
        end
        if generation.retired or native_field146(wa,'action_context_id')~=generation.context
            or native_field146(wa,'current_action_name')~=request.action
            or native_field146(wa,'start_t')~=generation.started then
            return 'charge_emission_terminal_unknown'
        end
        if handoff then request.handoff='charge_manual_handoff' end
        return false
    end
    local function retain_drain(self,p)
        p.abort=nil
        self.drain=p;saved.drain=p
        if type(mod.hook_enable)=='function' then mod:hook_enable('HumanInputHandler','_parse_input') end
    end
    function s:cancel(abort)
        if abort and self.pending and not self.pending.released and self.pending.charge_context143~=nil then
            local p=self.pending
            retain_drain(self,p)
        end
        self.pending=nil;self.reload=nil;self.retry_at=0
        mod._shot_auto_authorization13=nil
    end
    -- Retain the exact charge descriptor until a later native frame observes
    -- the interruption. Never queue a reload outside the fixed input owner.
    function s:shutdown(exit_game)
        local p=self.pending or self.drain
        self:cancel()
        local unit
        if p and not p.released and not exit_game then
            local player,current=shared._direct_local_context()
            if player and current==p.unit and p.handler and p.handler._player==player then
                local wa=shared._read_component(current,'weapon_action')
                local ads=shared._read_component(current,'alternate_fire')
                local ext=ScriptUnit.has_extension(current,'weapon_system')
                if observe_charge(p,wa,ext,current,ads and ads.is_active==true or false,Fixed.get_latest_fixed_time()) then
                    unit=current
                end
            end
        end
        if p and unit == p.unit then
            retain_drain(self,p)
        else self.drain=nil;saved.drain=nil end
    end
    function s:drain_tick(handler,cache,service,index,physical_wield)
        local p=self.drain
        if not p then return false end
        if not handler or not handler._player or not shared._player_is_local_human(handler._player) then return false end
        local function finish(reason)
            self.drain=nil;saved.drain=nil
            note(reason)
            if not mod:is_enabled() and type(mod.hook_disable)=='function' then
                mod:hook_disable('HumanInputHandler','_parse_input')
            end
            return true
        end
        local owner, unit, _, world = shared._direct_local_context()
        if owner and handler._player ~= owner then return false end
        if not owner or unit ~= p.unit or handler~=p.handler then return finish('teardown_owner_changed') end
        local data=ScriptUnit.has_extension(unit,'unit_data_system')
        if data and type(shared._safe_extension_resimulating)=='function' then
            local ok,resim=pcall(shared._safe_extension_resimulating,data)
            if not ok or resim then return false end
        end
        local inv=shared._read_component(p.unit,'inventory')
        local wa=shared._read_component(p.unit,'weapon_action')
        local ext=ScriptUnit.has_extension(p.unit,'weapon_system')
        if not inv or inv.wielded_slot~='slot_secondary' or not wa or wa.template_name~=p.weapon
            or not ext or ext~=p.ext or ext._physics_world~=world then return finish('teardown_weapon_changed') end
        local wt=ext:weapon_template()
        local action=wt and wt.actions and wt.actions[wa.current_action_name]
        local fixed=Fixed.get_latest_fixed_time()
        if not valid_resource(fixed) or fixed<p.charge_start143
            or p.cancel_fixed and fixed<p.cancel_fixed then return finish('teardown_clock_changed') end
        local primary=shared._input_bool(service,'action_one_pressed') or shared._input_bool(service,'action_one_hold')
            or shared._input_bool(service,'action_one_release') or cache_value(handler,cache,index,'action_one_pressed')
            or cache_value(handler,cache,index,'action_one_hold') or cache_value(handler,cache,index,'action_one_release')
        local settled=settle_charge_shot(p,wa,ext,primary or physical_wield)
        if settled~=nil then
            if settled then return finish(settled) end
            return true
        end
        if not action or action.kind~='charge_ammo' or not same_charge143(p,wa,ext) then
            return finish('teardown_native_owner_ended')
        end
        if primary then
            return finish('teardown_manual_takeover')
        end
        local manual=physical_wield==true or cache_value(handler,cache,index,'dodge')
            or cache_value(handler,cache,index,'jump') or cache_value(handler,cache,index,'sprint')
        for _,key in ipairs(shared.FIRE_MANUAL_ACTIONS or {}) do
            manual=manual or cache_value(handler,cache,index,key) or shared._input_bool(service,key)
        end
        local _,hv=cache_value(handler,cache,index,'action_one_hold')
        if not hv then return finish('teardown_cancel_unavailable') end
        if manual then p.physical_cancel=true end
        if not p.physical_cancel and not p.cancel_fixed and shared._fire_input_allowed(service) then
            local valid=M.live_validator(wt,wa,ext,p.unit,fixed)
            local route=M.reload_route(wt,wa.current_action_name,valid)
            local _,reload=cache_value(handler,cache,index,route and route.raw)
            if not route or not reload then return finish('teardown_cancel_unavailable') end
            reload[index]=true
            p.cancel_fixed=fixed
            note('teardown_cancel_emitted')
        end
        -- Keep only the already owned HOLD until the active charge changes.
        -- A physical command and the one native reload are never replayed.
        hv[index]=true
        return true
    end
    function s:manual_handoff(handler,cache,service,index,physical_wield)
        local p=self.pending
        if p then
            local player,unit=shared._direct_local_context()
            if player and unit==p.unit and handler==p.handler and handler._player==player then
                local wa=shared._read_component(unit,'weapon_action')
                local alternate=shared._read_component(unit,'alternate_fire')
                local ext=ScriptUnit.has_extension(unit,'weapon_system')
                observe_charge(p,wa,ext,unit,alternate and alternate.is_active==true or false,Fixed.get_latest_fixed_time())
                self:cancel(not p.released)
            else
                self:cancel()
            end
        end
        return self:drain_tick(handler,cache,service,index,physical_wield)
    end
    function s:observe_reload19(unit)
        local wa=shared._read_component(unit,'weapon_action')
        local ext=ScriptUnit.has_extension(unit,'weapon_system')
        local wt=ext and ext.weapon_template and ext:weapon_template()
        local current=wt and wa and wt.actions and wt.actions[wa.current_action_name]
        local r=self.reload
        if r and (not wa or r.unit~=unit or r.weapon~=wa.template_name or r.ext~=ext) then
            self.reload=nil;r=nil
        end
        if current and (current.kind=='reload_state' or current.kind=='reload_shotgun') then
            if r and not r.observed then note('reload_observed');r.observed=true end
            local pending=self.pending
            if pending then
                local terminal=settle_charge_shot(pending,wa,ext,true)
                note(terminal or 'charge_retired_on_native_reload20')
                self.pending=nil
            end
            if self.drain then
                self.drain=nil;saved.drain=nil;note('charge_drain_retired_on_native_reload20')
            end
            mod._shot_auto_authorization13=nil
        end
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
            self:drain_tick(handler,cache,service,index)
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
            if not observe_charge(pending,wa,ext,unit,alternate,fixed25) then
                self:cancel();note('charge_identity_changed143');return true
            end
        end
        local primary=press or hold or release or shared._input_bool(service,'action_one_pressed')
            or shared._input_bool(service,'action_one_hold') or shared._input_bool(service,'action_one_release')
        local hard=false
        for _,key in ipairs(shared.FIRE_MANUAL_ACTIONS or {}) do
            hard=hard or cache_value(handler,cache,index,key) or shared._input_bool(service,key)
        end
        local settled=settle_charge_shot(pending,wa,ext,hard or primary)
        if settled~=nil then
            if settled then self:cancel();note(settled) end
            return true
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
            self:drain_tick(handler,cache,service,index)
            note('invalid_native_ammunition')
            return owned
        end
        local state=shared._read_component(unit,'character_state')
        local walking=state and (state.state_name=='walking' or state.state_name=='sprinting'
            or state.state_name=='dodging' or state.state_name=='sliding')
        active=active and walking and shared._health_alive(unit) and not (mod._wield_guard85 and mod._wield_guard85:active(t,unit))
        -- Never start an ordinary synthetic reload over the legitimate native
        -- shell mode. In particular P4's charged special is not ordinary ammo.
        local empty95=ok and type(clip)=='number' and clip<=0
        local shell95=(empty95 or current and current.kind=='ranged_load_special')
            and M.native_shell_mode95(wt,wa.current_action_name,slot,valid)
        if not pending and (shell95=='LOADING'
            or empty95 and (shell95=='LOADED' or shell95=='AVAILABLE')) then
            self.reload=nil
            return true
        end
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
            self:cancel(same_charge143(pending,wa,ext))
            if self.drain then self:drain_tick(handler,cache,service,index) end
            note(reason)
        end
        if pending and (pending.unit~=unit or pending.weapon~=wa.template_name or pending.ext~=ext
            or pending.alternate~=alternate) then cancel_charge('charge_mode_changed');return true end
        if pending and current and current.kind~='charge_ammo'
            and wa.current_action_name~=pending.source then
            self:cancel();note('charge_interrupted_without_emission_receipt');return true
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
                local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
                local api=core and core.smart_api
                if api then api:reload_protection19(unit,nil,nil,nil,true,"aiming-native-reload20") end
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
            local core=get_mod("SmartCombatCore")
            local clock=core and core.smart_time
            local policy=mod._trigger49_policy
            local session=Managers.state and Managers.state.game_session
            local start_input=wt.action_inputs and wt.action_inputs[route.start_key]
            local context=native_field146(wa,"action_context_id")
            local next_context=valid_resource(context)
                and math.index_wrapper(context+1,NetworkConstants.action_context_id.max)
            if not clock or not policy then return true end
            local registered, native_handler, registered_slot = mod._fire_cycle.native_weapon_owner(
                mod,unit,wa,ext,handler)
            if not registered or registered~=wa or registered_slot~=(inv and inv.wielded_slot) then return true end
            local request=policy.stamp_request({action_name=route.charge_name},{
                handler=handler,player=unit,weapon_extension=ext,weapon_handler=native_handler,
                action_component146=registered,session=session,clock=clock,clock_generation=clock:generation(),
                simulation_generation=clock:simulation_generation(),targeting_epoch=mod._targeting_context_epoch18 or 0,
                slot=inv and inv.wielded_slot,weapon=wt.name,template_name=wa.template_name,
                action_name=wa.current_action_name,action_context146=context,next_action_context=next_context,
                action_start_t=native_field146(wa,"start_t"),native_now=clock:now("fixed"),
                native_fixed_step=session and session.fixed_time_step,native_start_raw=route.start_raw,
                native_start_key=route.start_key,native_start_buffer=start_input and start_input.buffer_time,
                raw_press=press,raw_hold=hold,raw_release=release,
            })
            if not request then return true end
            if competing then
                if not settle_primary143(route.start_raw=='action_one_pressed',route.start_raw=='action_one_hold',false) then return true end
            elseif not emit(route.start_raw) then return true end
            request.emitted=true
            self.pending={unit=unit,handler=handler,weapon=wa.template_name,ext=ext,alternate=alternate,target=target.unit,
                native_handler25=ext._action_handler,
                route=route,source=wa.current_action_name,charge_request=request,
                deadline=t+math.min(3,math.max(0.3,charge_total or 3))}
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
        local states=pending.route.charge.running_action_state_to_action_input
        local full=states and states.fully_charged
        local native_full=pending.route.charge.keep_charge and full and full.input_name==pending.route.release_key
        if not native_full and level>=maximum
            and admitted(valid,pending.route.release_key,pending.route.release_raw,pending.route.shot_name) then
            -- The declared native release route is a false raw value, not
            -- a generic action_one_release=true. In particular these lasguns
            -- chain on action_one_hold=false, even with a competing hold.
            if not settle_primary143(false,false,false) then return true end
            mod._shot_auto_authorization13={player=unit,weapon=wa.template_name,
                target=target.unit,zone=target.hit_zone,t=t,origin='auto_charge_native',
                action=pending.route.shot_name}
            pending.released=true;pending.release_fixed25=fixed25
            note('charge_release');return true
        end
        if not pending.released and settle_primary143(false,true,false) then note('charge_hold') end
        return true
    end
    return s
end
return M
