-- 4.5.45. Policy by active fire configuration, never by weapon model/mark.
-- Read-only estimates. No weapon rates, damage, charge or server state are modified.
local M={MAX_WAIT=0.22,MAX_ENTRIES=16,FOOTPRINT_RAYS=9,FOOTPRINT_BUDGET=36}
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
local function finite(x) return type(x)=='number' and x==x and x>0 and x<math.huge end
local function valid_clock(x) return type(x)=='number' and x==x and x>=0 and x<math.huge end
-- NEXT21: the optional legacy `clock` argument is a control/main timestamp.
-- Native action components must only be sampled against fixed simulation time.
local function fixed_time_next21()
    local core=type(get_mod)=='function' and get_mod('SmartCombatCore') or nil
    if core and core.smart_time then return core.smart_time:now('fixed') end
    local ok,fixed=pcall(require,'scripts/utilities/fixed_frame')
    if not ok or type(fixed)~='table' or type(fixed.get_latest_fixed_time)~='function' then return nil end
    local good,value=pcall(fixed.get_latest_fixed_time)
    return good and valid_clock(value) and value or nil
end
local function remove(s,u)
    s.entries[u]=nil
    for i=#s.order,1,-1 do if s.order[i]==u then table.remove(s.order,i) end end
end
function M.new() return {entries={},order={}} end
function M.wait(state,target,now,hp,alive)
    local p=state.entries[target]
    if not p then return false end
    -- A monotonic pending ledger may not survive a level load/clock rollback.
    -- Never reuse old predicted damage debt after its native time epoch ended.
    if not valid_clock(now) or (p.last_t and now+1e-6<p.last_t)
        or not alive or not valid_clock(p.until_t) or now>=p.until_t then
        remove(state,target);return false
    end
    p.last_t=now
    if finite(hp) then
        p.debt=math.max(0,p.debt-math.max(0,p.hp-hp));p.hp=hp
    end
    return finite(p.hp) and p.debt>=p.hp
end
function M.shot(state,target,now,before_hp,damage,wait)
    if not target or not valid_clock(now) or not finite(before_hp) or not finite(damage) then return false end
    M.wait(state,target,now,before_hp,true)
    local p=state.entries[target]
    if not p then
        p={hp=before_hp,debt=0,until_t=now+M.MAX_WAIT,last_t=now}
        state.entries[target]=p;state.order[#state.order+1]=target
    end
    p.debt=p.debt+damage;p.until_t=now+math.min(0.65,math.max(M.MAX_WAIT,tonumber(wait) or 0))
    p.last_t=now
    while #state.order>M.MAX_ENTRIES do remove(state,state.order[1]) end
    return p.debt>=p.hp
end
function M.valid_zone(zone)
    -- HOTFIX101: captain_void_shield is a native DAMAGEABLE hit zone.
    -- Invulnerable phases are vetoed by the unit-aware shield gate upstream.
    return zone~=nil and zone~='afro' and zone~='shield'
end
function M.zone_ok(wanted,actual,wanted_weak,actual_weak,desired_damage,actual_damage,hp,no_finesse)
    if not M.valid_zone(actual) then return false end
    if wanted==actual then return true end
    if finite(actual_damage) and finite(desired_damage) then
        -- A large surplus on the FIRST lethal shot is fine. Do not wait for a head
        -- when the actual body/limb already kills, or has the same ammo breakpoint.
        if finite(hp) and (actual_damage>=hp or math.ceil(hp/actual_damage-1e-9)<=math.ceil(hp/desired_damage-1e-9)) then return true end
        return actual_damage>=desired_damage*0.92
    end
    if no_finesse then return true end
    -- Unknown damage is not evidence that a named head is better than the chosen
    -- unarmoured zone. Stay on the chosen region until another valid scan.
    if wanted_weak and actual_weak then return true end
    local centers={torso=true,center_mass=true,upperbody=true,chest=true,stomach=true,hips=true}
    return centers[wanted]==true and centers[actual]==true
end
-- FlamerGas and ChainLightning are native *running* damage streams, even
-- though their charge_template pays warp/peril cost. The preceding charge-up
-- action is a distinct node; never classify the active damage node as a charge.
local function native_stream146(action)
    local kind=type(action)=='table' and action.kind
    return kind=='flamer_gas' or kind=='chain_lightning' or kind=='shoot_flame'
end
function M.continuous(action,rate)
    if type(action)~='table' then return false end
    if native_stream146(action) then
        return action.total_time==math.huge and type(action.stop_input)=='string'
            and #action.stop_input>0
    end
    if action.use_charge or action.charge_template or action.charge_template_name then return false end
    if type(rate)=='table' and (rate.max_shots~=nil or rate.auto_fire_time~=nil) then
        return (rate.max_shots==nil or rate.max_shots==math.huge) and finite(rate.auto_fire_time)
    end
    return action.total_time==math.huge and action.stop_input=='shoot_release'
        and (action.kind=='shoot_hit_scan' or action.kind=='shoot_projectile' or action.kind=='shoot_pellets' or action.kind=='shoot_flame')
end
local function primary(inputs,key)
    local data=type(inputs)=='table' and inputs[key]
    if type(data)~='table' then return false end
    local found=false
    for _,s in ipairs(data.input_sequence or {}) do
        if s.input=='action_one_pressed' or s.input=='action_one_hold' then
            if s.value==false then return false end
            found=true
        elseif s.input and s.value~=false then return false end
    end
    return found
end
local function ranged(a)
    if type(a)~='table' then return false end
    local kind=tostring(a.kind or '')
    return a.fire_configuration~=nil or a.fire_configurations~=nil or kind=='spawn_projectile'
        or kind=='chain_lightning' or kind=='flamer_gas'
        or kind:find('shoot',1,true)~=nil
end
-- Recognize the engine's mode, never the physical RMB. Assail zoom and staff
-- charge are secondary attacks, not a license to toggle a firearm's ADS.
function M.native_state(wt,wa,c)
    c=c or {}
    local name=tostring(wa and wa.current_action_name or '')
    local action=wt and wt.actions and wt.actions[name] or {}
    local kind=tostring(action.kind or '')
    local template=tostring(wt and wt.name or wa and wa.template_name or '')
    local secondary=template:find('forcestaff_',1,true)~=nil or template:find('psyker_',1,true)~=nil
    local alternate=c.alternate_active==true
    local mode=alternate and 'ads' or 'hip'
    local transition=false
    if secondary then
        -- Staff secondary attacks are not firearm ADS. A charged Purgatus
        -- flame is already SHOOTING when ActionFlamerGas is running, even
        -- though it carries charge_template for warp cost accounting.
        if kind=='aim' or kind=='unaim' or kind=='unzoom' then
            mode='staff_transition';transition=true
        elseif kind=='chain_lightning' or kind=='flamer_gas' or kind=='shoot_flame' then
            mode='secondary_attack'
        elseif kind:find('charge',1,true) or action.charge_template then
            mode='charge'
        elseif kind=='target_finder' or alternate then
            mode='secondary_attack'
        else mode='primary_attack' end
    elseif kind=='unaim' or kind=='unzoom' then mode='ads_exit';transition=true
    elseif kind=='aim' and action.total_time~=math.huge then mode='ads_enter';transition=true
    elseif kind:find('special',1,true) or c.special_active then mode='weapon_special'
    elseif c.sprinting==true and not ranged(action) then mode='sprint_transition';transition=true end
    return {name=mode,ads=not secondary and alternate,secondary_attack=secondary,
        transition=transition,action_name=name,action=action,source='native-components-and-action'}
end
function M.resolve(wt,current_name,validate,context)
    local actions=type(wt)=='table' and wt.actions
    if type(actions)~='table' then return nil,nil,'missing-template' end
    local current=actions[current_name]
    if ranged(current) then return current,current_name,'active' end
    local selected,selected_name,count=nil,nil,0
    if current and type(current.allowed_chain_actions)=='table' then
        local candidates={}
        for input,chain in pairs(current.allowed_chain_actions) do
            local entries=type(chain)=='table' and (#chain>0 and chain or {chain}) or {}
            for _,link in ipairs(entries) do
                local name=link.action_name
                if name and ranged(actions[name]) and primary(wt.action_inputs,input) then
                    candidates[#candidates+1]={input=input,name=name,array=#entries>1}
                end
            end
        end
        if #candidates==1 and not candidates[1].array then
            local c=candidates[1]
            -- A unique GRAPH edge can still be illegal at this instant
            -- (ammo, reload, cooldown, alternate-fire transition).
            if type(validate)=='function' then
                local ok,allowed,resolved=pcall(validate,c.input,c.name)
                if not ok or allowed~=true or (resolved and resolved~=c.name) then
                    return nil,nil,'native-chain-temporarily-unavailable'
                end
            end
            return actions[c.name],c.name,'native-chain'
        end
        local valid=0
        for _,c in ipairs(candidates) do
            if type(validate)=='function' then
                local ok,allowed,resolved=pcall(validate,c.input,c.name)
                if ok and allowed==true and (resolved==c.name or (resolved==nil and not c.array)) then
                    valid=valid+1;selected,selected_name=actions[c.name],c.name
                end
            end
        end
        if valid==1 then return selected,selected_name,'native-validated-chain' end
        if #candidates>0 then return nil,nil,'ambiguous-chain' end
    end
    if context and context.alternate_active==true and
        not tostring(wt.name or ''):find('forcestaff_',1,true) and
        not tostring(wt.name or ''):find('psyker_',1,true) then
        -- At an idle/transition boundary ADS may remain active after its aim
        -- action ended. A base hip endpoint must never stand in for that mode.
        local secondary_inputs={}
        local function collect(nodes,depth)
            if type(nodes)~='table' or depth>6 then return end
            for _,node in ipairs(nodes) do
                if primary(wt.action_inputs,node.input) then secondary_inputs[node.input]=true end
                collect(node.transition,depth+1)
            end
        end
        for _,node in ipairs(wt.action_input_hierarchy or {}) do
            local input=wt.action_inputs and wt.action_inputs[node.input]
            for _,step in ipairs(input and input.input_sequence or {}) do
                if (step.input=='action_two_pressed' or step.input=='action_two_hold') and step.value==true then
                    collect(node.transition,1)
                    break
                end
            end
        end
        local valid=0
        for name,a in pairs(actions) do
            if ranged(a) and (a.use_alternate_fire==true or secondary_inputs[a.start_input]) and primary(wt.action_inputs,a.start_input)
                and type(validate)=='function' then
                local ok,allowed,resolved=pcall(validate,a.start_input,name)
                if ok and allowed==true and (not resolved or resolved==name) then
                    selected,selected_name=a,name;valid=valid+1
                end
            end
        end
        if valid==1 then return selected,selected_name,'native-ads-validated' end
        return nil,nil,'native-ads-endpoint-unverified'
    end
    -- Base-state inputs only, not nested ADS/brace/special actions. This avoids
    -- picking the alphabetically first action of an unrelated firing mode.
    local base_inputs={}
    for _,h in ipairs(wt.action_input_hierarchy or {}) do
        if primary(wt.action_inputs,h.input) then base_inputs[h.input]=true end
    end
    count=0
    for name,a in pairs(actions) do
        if ranged(a) and base_inputs[a.start_input] then count=count+1;selected,selected_name=a,name end
    end
    if count==1 then
        if type(validate)=='function' then
            local input=selected and selected.start_input
            local ok,allowed,resolved=pcall(validate,input,selected_name)
            if not ok or allowed~=true or (resolved and resolved~=selected_name) then
                return nil,nil,'native-base-temporarily-unavailable'
            end
        end
        return selected,selected_name,'native-base'
    end
    if count>1 and type(validate)=='function' then
        local valid=0
        for name,a in pairs(actions) do
            if ranged(a) and base_inputs[a.start_input] then
                local ok,allowed,resolved=pcall(validate,a.start_input,name)
                if ok and allowed==true and resolved==name then
                    selected,selected_name=a,name;valid=valid+1
                end
            end
        end
        if valid==1 then return selected,selected_name,'native-validated-base' end
    end
    return nil,nil,'unknown-or-ambiguous'
end
function M.effective_action(action,special)
    if type(action)~='table' then return nil end
    if not special then return action end
    local changed=action.fire_special_configuration~=nil or action.damage_profile_special_active~=nil
        or (action.fire_configuration and action.fire_configuration.shotshell_special~=nil)
    if not changed and type(action.fire_configurations)=='table' then
        for _,fc in ipairs(action.fire_configurations) do
            if fc.shotshell_special then changed=true;break end
        end
    end
    if not changed then return action end
    local copy={};for k,v in pairs(action)do copy[k]=v end
    if type(action.fire_special_configuration)=='table' then
        copy.fire_configuration=action.fire_special_configuration;copy.fire_configurations=nil
    end
    local function cfg(fc)
        if type(fc)~='table' or not fc.shotshell_special then return fc end
        local c={};for k,v in pairs(fc)do c[k]=v end
        c.shotshell=fc.shotshell_special;c.shotshell_special=nil
        return c
    end
    copy.fire_configuration=cfg(copy.fire_configuration)
    if type(copy.fire_configurations)=='table' then
        local configs={};for i,c in ipairs(copy.fire_configurations)do configs[i]=cfg(c)end;copy.fire_configurations=configs
    end
    if action.damage_profile_special_active then copy.damage_profile=action.damage_profile_special_active end
    return copy
end
-- ActionShoot chooses the current barrel/configuration from action_shoot.
-- A mixed array without that observation must not masquerade as its first mode.
function M.active_configuration146(action,index)
    if type(action)~='table' then return nil,'missing_action' end
    if action.fire_configuration then return action.fire_configuration,1 end
    local configs=action.fire_configurations
    if type(configs)~='table' or #configs==0 then return nil,'no_configuration' end
    index=tonumber(index)
    if #configs==1 then index=1 end
    if not index or index~=math.floor(index) or index<1 or index>#configs then
        return nil,'configuration_unobserved'
    end
    return configs[index],index
end
-- The engine alternates attachment configurations within ONE native shot
-- cycle. Changing the barrel is not a new trigger mode when every gameplay
-- field is identical. Keep the observed index for geometry and resources;
-- normalize only lifecycle identity, never different damage/ammo contracts.
local configuration_presentation29={reference_attachment_id=true,anim_event=true,
    anim_event_3p=true,haptic_trigger_template=true}
function M.configuration_identity29(action,mode)
    local index=mode and mode.configuration_index146 or 1
    local configs=type(action)=='table' and action.fire_configurations
    if type(configs)~='table' or #configs<2 or action.multi_fire_mode~='alternating'
        or not mode or mode.configuration_unobserved146 then return index end
    local first=configs[1]
    if type(first)~='table' then return index end
    for i=2,#configs do
        local other=configs[i]
        if type(other)~='table' then return index end
        for key,value in pairs(first)do
            if not configuration_presentation29[key] and other[key]~=value then return index end
        end
        for key,value in pairs(other)do
            if not configuration_presentation29[key] and first[key]~=value then return index end
        end
    end
    return 'native-alternating-equivalent'
end
function M.describe(action,rate)
    action=type(action)=='table' and action or {}
    local fc=action.fire_configuration or (action.fire_configurations and action.fire_configurations[1]) or {}
    local kind=tostring(action.kind or '')
    local shell=type(fc.shotshell)=='table' and fc.shotshell or nil
    local family='unknown'
    -- Projectile actions may carry shotshell metadata for presentation. Their
    -- native _shoot spawns ONE projectile, never a hitscan pellet salvo.
    if kind=='shoot_projectile' or kind=='spawn_projectile' then family='projectile'
    elseif shell then family=(tonumber(shell.num_pellets) or 2)>1 and 'pellets' or 'single-shell'
    elseif fc.flamer_gas_template or kind:find('flame',1,true) then family='stream'
    elseif kind=='chain_lightning' then family='chain-lightning'
    elseif kind=='trigger_explosion' then family='area-explosion'
    elseif action.weapon_chain_lightning_template or action.chain_damage_settings then family='chain'
    elseif fc.projectile or action.projectile_template or kind=='shoot_projectile' or kind=='spawn_projectile' then family='projectile'
    elseif fc.hit_scan_template or kind=='shoot_hit_scan' then family='hitscan' end
    local charged=not native_stream146(action) and (action.use_charge==true
        or (kind~='spawn_projectile' and
        (action.charge_template~=nil or action.charge_template_name~=nil or kind:find('charge',1,true)~=nil)))
    local cadence=M.continuous(action,rate) and 'auto' or 'single'
    if type(rate)=='table' and finite(rate.max_shots) and rate.max_shots>1 then cadence='burst' end
    if charged then cadence='charged' end
    if kind=='spawn_projectile' and not action.use_charge then cadence='single' end
    -- No validated native fire family means UNKNOWN, not an implicit semi-auto
    -- permit. In the client this occurs during wield, reload and ADS edges.
    if family=='unknown' then cadence='unknown' end
    local impact=shell and shell.damage and shell.damage.impact
    local projectile=fc.projectile or action.projectile_template
    local pd=type(projectile)=='table' and projectile.damage
    -- Native ActionShoot uses fire_time for the first shot and auto_fire_time
    -- between shots. Unknown or stat-range tables remain unknown here.
    local interval=type(rate)=='table' and rate.auto_fire_time
    local startup=type(rate)=='table' and rate.fire_time or nil
    if startup==nil then startup=action.fire_time end
    return {family=family,cadence=cadence,charged=charged,shotshell=shell,max_shots=rate and rate.max_shots,
        shot_interval=finite(interval) and interval or nil,
        first_shot_delay=type(startup)=='number' and startup>=0 and startup<math.huge and startup or nil,
        pellet_action=kind=='shoot_pellets',configuration=fc,
        -- Only direct instantaneous shots have a pre-fire lethal estimate. A chain
        -- collateral target, DoT tick, pellet or explosion is never invented.
        prediction=(family=='hitscan' or family=='chain') and not charged,
        impact=impact,explosive=(impact and impact.explosion_template~=nil) or (pd and pd.impact and pd.impact.explosion_template~=nil) or false}
end
-- Retain the active native barrel when the current shell or configuration
-- changes. Geometry follows the special action; timing follows ActionShoot.
function M.special_description66_1(action,timing)
    if timing.configuration_unobserved146 then return timing end
    local index=timing.configuration_index146
    local selected,selected_index=M.active_configuration146(action,index)
    if index and not selected then
        return {family='unknown',cadence='unknown',configuration={},configuration_unobserved146=true}
    end
    local described=action
    if selected and action.fire_configurations then
        described={}
        for key,value in pairs(action) do described[key]=value end
        described.fire_configuration=selected
        described.fire_configurations=nil
    end
    local mode=M.describe(described)
    for _,key in ipairs({"cadence","native_lifecycle","max_shots","shot_interval","first_shot_delay",
        "timing_confidence","next_shot_observed","burst_size","burst_extra","transition_wait",
        "charge_timing_confidence","configuration_source18"}) do
        mode[key]=timing[key]
    end
    mode.configuration_index146=index and selected_index or nil
    return mode
end
-- A burst is pending only in the native action that accepted it. The same
-- shoot component is reused by reload/ADS/special transitions; its counters
-- alone must never reserve the trigger after that action has departed.
function M.burst_pending(mode,component,current_action,accepted_action)
    if not mode or mode.cadence~='burst' or not component then return false end
    -- Unknown current action never proves the native burst still owns input.
    -- Without the action that actually accepted this burst there is no
    -- ownership evidence: component counters alone are insufficient.
    if not accepted_action or not current_action or current_action~=accepted_action then return false end
    local count=tonumber(native_field146(component,'num_shots_fired'))
    local maximum=tonumber(mode.max_shots)
    if not count or count~=count or count<0 or not finite(maximum) then return false end
    -- Source ActionShoot._set_fire_state: 'shot' is a terminal native state.
    -- num_shots_fired advances for each projectile while still shooting;
    -- never hold through a truly completed action or start a speculative burst.
    local state=native_field146(component,'fire_state')
    if state==nil or state=='shot' then return false end
    return count<maximum
end
function M.observed_mode18(mode)
    if not mode then return nil end
    return {family=mode.family,cadence=mode.cadence,pellet_action=mode.pellet_action,
        prediction=mode.prediction,max_shots=mode.max_shots}
end
-- Self-chain can be a single native edge or an array. An array is safe
-- for timing only when EVERY alternative selects the same action and has no
-- condition/state gate. Mixed branches must be resolved by ActionHandler,
-- not assigned the timing of whichever table `pairs` visits first.
function M.self_chain_time146(action, selected_name, positive_only)
    if type(action)~='table' or not selected_name then return nil end
    local earliest
    for _, links in pairs(action.allowed_chain_actions or {}) do
        if type(links)=='table' then
            local entries=links.action_name and {links} or (#links>0 and links or {})
            local safe=#entries>0
            for _,entry in ipairs(entries) do
                local t=type(entry)=='table' and entry.chain_time
                if not entry or entry.action_name~=selected_name or entry.condition_func
                    or entry.running_action_state_requirement or type(t)~='number'
                    or t~=t or t==math.huge or t<0 then
                    safe=false
                    break
                end
                if positive_only and t<=0 then safe=false;break end
            end
            if safe then
                for _,entry in ipairs(entries) do
                    earliest=math.min(earliest or entry.chain_time,entry.chain_time)
                end
            end
        end
    end
    return earliest
end
-- Read-only native cadence. The selected action's live tweak table is required
-- when it differs from the running action (ADS/brace/idle/special).
local function live_fire_configuration18(action,weapon,wa,unit,selected_name,running)
    local data=unit and ScriptUnit.has_extension(unit,'unit_data_system')
    if not data or not weapon or ScriptUnit.has_extension(unit,'weapon_system')~=weapon
        or weapon._unit_data_extension~=data or data:read_component('weapon_action')~=wa then return nil end
    local inventory=data:read_component('inventory')
    local slot=inventory and inventory.wielded_slot
    local equipped=slot and weapon._weapons and weapon._weapons[slot]
    local template=equipped and equipped.weapon_template
    if not template or template.name~=native_field146(wa,'template_name')
        or slot~=native_field146(wa,'slot_name') or not template.actions
        or template.actions[selected_name]~=action or not equipped.actions then return nil end

    local object=equipped.actions[selected_name]
    local is_running=native_field146(wa,'current_action_name')==selected_name
    if is_running and (not object or object~=running) then return nil end
    if not object then
        -- These native hitscan actions use ActionShoot.init, which sets the
        -- shared configuration index before the new action starts.
        if action.kind=='shoot_hit_scan' then return 1,'native-action-init' end
        return nil
    end
    if object._action_settings~=action or object._player_unit~=unit
        or object._base_fire_configurations~=action.fire_configurations
        or object._action_component~=data:write_component('action_shoot') then return nil end
    local index=native_field146(data:read_component('action_shoot'),'current_fire_config')
    if not finite(index) or index~=math.floor(index) then return nil end
    if is_running then return index,'native-running-action' end
    -- ActionShoot.start clamps the same component when it reuses an action.
    return math.max(1,math.min(index,#action.fire_configurations)),'native-action-start-clamp'
end

function M.live_description(action,rate,weapon,wa,unit,clock,selected_name)
    local handler=weapon and weapon._action_handler
    local current=handler and handler._registered_components
    current=current and current.weapon_action and current.weapon_action.running_action
    local active=current and current._action_settings==action
    local handling
    if action and action.weapon_handling_template and weapon
        and type(weapon._weapon_tweak_template)=='function' then
        local ok,t=pcall(weapon._weapon_tweak_template,weapon,'weapon_handling',action.weapon_handling_template)
        if ok and type(t)=='table' then
            handling=t
            if type(t.fire_rate)=='table' then rate=t.fire_rate end
        end
    end
    local described=action
    local config_index,config_source
    if action and action.fire_configurations and not action.fire_configuration then
        local index,source=live_fire_configuration18(action,weapon,wa,unit,selected_name,current)
        local config,selected=M.active_configuration146(action,index)
        if not config then
            return {family='unknown',cadence='single',configuration={},configuration_unobserved146=true}
        end
        described={}
        for k,v in pairs(action) do described[k]=v end
        described.fire_configuration=config;described.fire_configurations=nil
        config_index=selected
        config_source=source
    end
    local mode=M.describe(described,rate)
    mode.configuration_index146=config_index
    mode.configuration_source18=config_source
    local chain_scale=active and tonumber(native_field146(wa,'time_scale')) or nil
    if not active and handling and handler and type(handler._calculate_time_scale)=='function'
        and (mode.cadence=='single' or mode.cadence=='burst') then
        local ok,scale=pcall(function()
            -- The native calculator uses the live handling template. Only
            -- consult it when it is also the selected action's template.
            if weapon:weapon_handling_template()==handling then return handler:_calculate_time_scale(action) end
        end)
        if ok and finite(scale) then chain_scale=scale end
    end
    if not finite(chain_scale) then chain_scale=nil end

    -- Semi-auto cadence is a legal self-chain, not the automatic fire interval.
    -- Never cross ADS/brace or a conditional state by guessing another action.
    if not mode.shot_interval and mode.cadence=='single' and selected_name then
        local earliest=M.self_chain_time146(action,selected_name,true)
        if earliest then
            local scale=chain_scale or 1
            mode.shot_interval=earliest/scale
            mode.timing_confidence=chain_scale and 'native-self-chain-live-scale' or 'native-self-chain-unscaled'
        end
    end
    local interval=type(rate)=='table' and rate.auto_fire_time
    if finite(interval) then
        local scaled
        if active and type(current._scale_auto_fire_time_with_buffs)=='function' then
            local ok,x=pcall(current._scale_auto_fire_time_with_buffs,current,interval)
            if ok and finite(x) then scaled=x end
        elseif unit and ScriptUnit and type(ScriptUnit.has_extension)=='function' then
            local ok,x=pcall(function()
                local b=ScriptUnit.has_extension(unit,'buff_system')
                local stats=b and b:stat_buffs()
                local factor=stats and (1+(tonumber(stats.ranged_attack_speed) or 1)
                    +(tonumber(stats.attack_speed) or 1)-2)
                return factor and factor>0 and interval/factor or nil
            end)
            if ok and finite(x) then scaled=x end
        end
        if scaled then
            local ok,fixed=pcall(require,'scripts/utilities/fixed_frame')
            local good,value=false,nil
            if ok and type(fixed.clamp_to_fixed_time)=='function' then
                good,value=pcall(fixed.clamp_to_fixed_time,scaled)
            end
            if good and finite(value) then
                mode.shot_interval=value;mode.timing_confidence='native-scaled-fixed'
            end
        end
    end
    if mode.cadence=='burst' and selected_name and finite(mode.shot_interval) then
        local earliest=M.self_chain_time146(action,selected_name,true)
        if earliest then
            local scale=chain_scale or 1
            mode.burst_size=mode.max_shots
            -- Self-chain is start-to-start. The same first-shot startup is
            -- present on both sides and must not be paid again per burst.
            mode.burst_extra=math.max(0,earliest/scale-mode.burst_size*mode.shot_interval)
            mode.burst_confidence='native-self-chain-projection'
        end
    end
    -- Remaining time comes from the live native ActionShoot component, never
    -- from an elapsed-time guess for a different firing mode.
    local shoot=active and type(current._fire_rate_settings)=='function' and current._action_component
    local due=shoot and tonumber(shoot.fire_at_time)
    clock=current and fixed_time_next21() or nil
    local native_start=wa and tonumber(native_field146(wa,'start_t'))
    -- A start in the future belongs to an unobserved/resimulated state. Do
    -- not silently clamp it to zero and label its deadlines as observed.
    if not valid_clock(native_start) or (clock and clock<native_start) then clock=nil end
    mode.native_time_domain_next21='fixed'
    mode.native_time_status_next21=clock and 'KNOWN' or 'UNKNOWN'
    if valid_clock(clock) and valid_clock(due) then
        local remaining=math.max(0,due-clock)
        if mode.cadence=='single' and shoot.fire_state=='shot' then
            local start=wa and tonumber(wa.start_t)
            if start and mode.shot_interval then
                remaining=math.max(remaining,start+mode.shot_interval-clock)
                    +(mode.first_shot_delay or 0)
            end
        end
        mode.first_shot_delay=math.max(0,math.min(3,remaining))
        mode.next_shot_observed=true
    end
    if current and not active and selected_name and wa and valid_clock(native_start)
        and valid_clock(clock) then
        local source=current._action_settings
        local earliest=M.self_chain_time146(source,selected_name,false)
        local scale=tonumber(wa.time_scale)
        if earliest and finite(scale) and clock>=wa.start_t then
            local handler=weapon._action_handler
            local inverted=scale<1 and source and handler._action_kinds_with_inverted_timescale
                and handler._action_kinds_with_inverted_timescale[source.kind]
            local departure=inverted and earliest*scale or earliest/scale
            mode.transition_wait=math.max(0,departure-(clock-wa.start_t))
            mode.first_shot_delay=(mode.first_shot_delay or 0)+mode.transition_wait
            mode.transition_confidence='native-chain-time-not-permission'
        end
    end
    return mode
end
-- Native ammunition projection. Charged cost requires an observed fraction;
-- only alternating configurations with a shared pool share this shot model.
function M.resources(action,wt,slot,ammo,buff,context)
    if not action or not slot or not ammo then return nil end
    context=context or {}
    local pool=action.fire_configuration and action.fire_configuration.ammo_pool_index
    if action.fire_configurations then
        if action.multi_fire_mode~='alternating' then return nil end
        pool=action.fire_configurations[1] and action.fire_configurations[1].ammo_pool_index
        for _,config in ipairs(action.fire_configurations) do
            if config.ammo_pool_index~=pool then return nil end
        end
    end
    local usage=tonumber(action.ammunition_usage)
    if action.use_charge then
        local fraction=tonumber(context.charge_level)
        local low,high=tonumber(action.ammunition_usage_min),tonumber(action.ammunition_usage_max)
        -- Some charged weapons may legally start at zero ammo cost. Require
        -- non-negative finite bounds, not strictly positive bounds; never
        -- extrapolate across a malformed or reversed native cost interval.
        if not fraction or fraction~=fraction or fraction<0 or fraction>1
            or type(low)~='number' or low~=low or low<0 or low==math.huge
            or type(high)~='number' or high~=high or high<low or high==math.huge then return nil end
        usage=math.floor(low+(high-low)*fraction+.5)
    end
    if type(usage)~='number' or usage~=usage or usage<0 or usage==math.huge then return nil end
    if buff and type(buff.has_keyword)=='function' then
        if buff:has_keyword('no_ammo_consumption') then
            return {no_ammo_cost=true,ammo_per_shot=0}
        end
        if buff:has_keyword('double_ammo_consumption') then usage=math.floor(usage*2+.5) end
        if buff:has_keyword('reduced_ammo_consumption') then usage=math.floor(usage/3+.5) end
    end
    if usage==0 then return {no_ammo_cost=true,ammo_per_shot=0} end
    if not finite(usage) then return nil end
    local clip=ammo.current_ammo_in_clips(slot,pool)
    local capacity=ammo.max_ammo_in_clips(slot,pool)
    if type(clip)~='number' or clip<0 or not finite(capacity) then return nil end
    local rounding=action.allow_shots_with_less_than_required_ammo and math.ceil or math.floor
    local count=rounding(clip/usage)
    local full=rounding(capacity/usage)
    if full<1 then return nil end
    local reload
    for _,link in pairs(action.allowed_chain_actions or {}) do
        local a=type(link)=='table' and wt.actions and wt.actions[link.action_name]
        if a and a.kind=='reload_state' then reload=a;break end
    end
    local rt=wt.reload_template
    local initial=type(rt)=='table' and type(rt.states)=='table' and rt[rt.states[1]]
    local state=type(rt)=='table' and rt[slot.reload_state] or nil
    state=state or initial
    local seconds=reload and state and tonumber(state.time)
    local result={magazine=count,magazine_capacity=full,ammo_per_shot=usage}
    local reserve=tonumber(slot.current_ammunition_reserve)
    if reserve and reserve>=0 and reserve<math.huge and not slot.free_ammunition_transfer
        and not context.unlimited_reserve then
        result.total_shots=count+math.floor(reserve/capacity)*full+rounding((reserve%capacity)/usage)
    end
    if finite(seconds) then
        result.reload_time=initial and tonumber(initial.time) or seconds
        local scale=tonumber(context.reload_scale) or 1
        if not finite(scale) then scale=1 end
        result.first_reload_time=math.max(0,seconds/scale-(tonumber(context.reload_elapsed) or 0))
        result.reload_confidence='native-full-reload+resumed-state-projection'
    end
    return result
end
-- Native whole-salvo observation. A shotgun shell is one event, not N trigger pulls.
-- hook_safe runs AFTER the original process, BEFORE the engine clears these maps.
-- HOTFIX146 LIVEFIX: fresh existing threat evidence, no discovery or raycasts.
-- A radius alone never proves an incoming attack. Unknown clocks fail closed.
local function number146(x)
    return type(x)=='number' and x==x and x>-math.huge and x<math.huge
end
local function family_clock_next21()
    local core=type(get_mod)=='function' and get_mod('SmartCombatCore') or nil
    return core and core.smart_time or nil
end
local function threat_remaining_next21(rec,now)
    local tti=tonumber(rec.tti)
    if not number146(tti) then return nil end
    local clock=family_clock_next21()
    local age
    if clock then age=clock:record_elapsed(rec,now)
    elseif rec.tti_domain==nil and number146(rec.last_seen_t) and now>=rec.last_seen_t then
        -- Unstamped historical fixtures retain their documented main clock.
        age=now-rec.last_seen_t
    end
    return number146(age) and age>=0 and tti-age or nil
end
function M.imminent146(rec,unit,now,distance)
    if not rec or rec.unit~=unit or not valid_clock(now) or not valid_clock(rec.last_seen_t)
        or now<rec.last_seen_t or now-rec.last_seen_t>.25 then return false end
    local tti=tonumber(rec.tti)
    if rec.committed==true and rec.intersects==true and rec.target_me==true then
        local left=threat_remaining_next21(rec,now)
        if left and left<=.75 then return true end
        if not tti and type(distance)=='number' and distance<=5 then return true end
    end
    local closing=tonumber(rec.closing_speed)
    return rec.family=='melee' and rec.target_me==true and closing and closing>.5
        and type(distance)=='number' and distance<=2.5+closing*.65 or false
end
local function copy_stats146(ext)
    if not ext or type(ext.stat_buffs)~='function' then return nil end
    local stats=ext:stat_buffs()
    if type(stats)~='table' then return nil end
    local result={}
    for key,value in pairs(stats) do
        if type(value)=='number' or type(value)=='boolean' then result[key]=value end
    end
    return result
end
local function same_stats146(ext,prior)
    if not prior or not ext or type(ext.stat_buffs)~='function' then return false end
    local stats=ext:stat_buffs()
    if type(stats)~='table' then return false end
    for key,value in pairs(prior) do if stats[key]~=value then return false end end
    for key,value in pairs(stats) do
        if (type(value)=='number' or type(value)=='boolean') and prior[key]~=value then return false end
    end
    return true
end
-- Source-confirmed phosphor or Soulblaze IntervalBuff only. Soulblaze needs
-- stable observed stacks and damage; expiry/stack removal never authorizes a
-- future tick. We project ONE observed tick, never damage * duration.
function M.native_dot_snapshot146(unit,source,prior,profile)
    local soul=profile=='warpfire' or (prior and prior.dot_profile28=='warpfire')
    local expected=soul and 'warp_fire' or 'phosphor_burn'
    if not ScriptUnit or not ScriptUnit.has_extension then return nil end
    local ext=ScriptUnit.has_extension(unit,'buff_system')
    local buffs=ext and ext._buffs
    -- MinionBuffExtension.update consumes gameplay; player buffs use fixed.
    if not ext or ext.__class_name~='MinionBuffExtension'
        or type(buffs)~='table' or #buffs>32 then return nil end
    local clock=family_clock_next21()
    local native_now=clock and clock:now('gameplay')
    if not valid_clock(native_now) then return nil end
    local generation=clock:generation()
    for i=1,#buffs do
        local buff=buffs[i]
        local template=buff and buff._template
        if template and template.name==expected then
            local context=buff._template_context
            local count=context and context.stack_count
            local valid_stacks=soul and number146(count) and count>=1 and count<=31
                and count==math.floor(count) and template.max_stacks==31
                and template.interval_stack_removal==true and template.refresh_duration_on_stack==true
                or not soul and count==1 and template.max_stacks==1
            if not context or context.owner_unit~=source or context.unit~=unit
                or not valid_stacks or buff._finished==true
                or template.class_name~='interval_buff'
                or template.duration_func or template.inverse_duration_progress
                or not number146(template.interval) or template.interval<=0
                or (context.interval_override~=nil and context.interval_override~=template.interval)
                or not valid_clock(buff._next_interval_t) or not valid_clock(buff._start_time)
                or type(buff.duration)~='function' or type(buff.duration_progress)~='function' then return nil end
            local duration=buff:duration()
            local progress=buff:duration_progress()
            if not number146(duration) or duration<=0 or not number146(progress)
                or progress<0 or progress>1 then return nil end
            -- AttackReportManager buffers reports. Cached progress is NOT a
            -- fresh tick sample. Cap it with Buff._update_duration's exact
            -- local Minion consumer formula using the same gameplay clock.
            local remaining=math.min(duration*progress,buff._start_time+duration-native_now)
            if remaining<=0 then return nil end
            local attacker=ScriptUnit.has_extension(source,'buff_system')
            if prior then
                if prior.buff~=buff or prior.source_item~=context.source_item or prior.stacks~=count
                    or prior.tick_domain~='gameplay' or prior.clock_generation~=generation
                    or prior.native_start_t~=buff._start_time or prior.native_duration~=duration
                    or not same_stats146(attacker,prior.attacker_stats)
                    or not same_stats146(ext,prior.target_stats) then return nil end
                return {buff=buff,source=source,stacks=count,interval=template.interval,remaining=remaining,
                    dot_profile28=soul and 'warpfire' or 'phosphor_burning',
                    tick_domain='gameplay',tick_seen_t=native_now,next_tick_t=buff._next_interval_t,
                    clock_generation=generation,native_start_t=buff._start_time,native_duration=duration}
            end
            local a,b=copy_stats146(attacker),copy_stats146(ext)
            if not a or not b then return nil end
            return {buff=buff,source=source,stacks=count,interval=template.interval,remaining=remaining,
                    dot_profile28=soul and 'warpfire' or 'phosphor_burning',
                tick_domain='gameplay',tick_seen_t=native_now,next_tick_t=buff._next_interval_t,
                clock_generation=generation,native_start_t=buff._start_time,native_duration=duration,
                source_item=context.source_item,attacker_stats=a,target_stats=b}
        end
    end
end
function M.new_dot_guard146(snapshot)
    local self={records={},order={},stats={observed=0,waits=0,urgent=0,unknown=0}}
    function self:reset() self.records={};self.order={} end
    function self:clear(unit)
        self.records[unit]=nil
        for i=#self.order,1,-1 do if self.order[i]==unit then table.remove(self.order,i) end end
    end
    function self:observe(attack_type,name,result,unit,source,damage,now)
        if attack_type~='buff' or (name~='phosphor_burning' and name~='warpfire')
            or result~='damaged' or not unit or not source
            or not number146(damage) or damage<=0 or not number146(now) then return end
        local ok,snap=pcall(snapshot,unit,source,nil,name)
        if not ok or not snap then self:clear(unit);return end
        local old=self.records[unit]
        local spacing
        if old then
            if snap.tick_domain or old.tick_domain then
                local clock=family_clock_next21()
                if clock and snap.tick_domain=='gameplay' and old.tick_domain==snap.tick_domain
                    and old.clock_generation==snap.clock_generation then
                    -- Distinct native schedules, not buffered report receipts,
                    -- prove that the local interval actually advanced.
                    spacing=clock:elapsed('gameplay',old.next_tick_t,snap.next_tick_t,old.clock_generation)
                end
            else spacing=now-old.at end
        end
        local steady=old and old.source==source and old.buff==snap.buff
            and old.source_item==snap.source_item and old.stacks==snap.stacks
            and old.interval==snap.interval and now>old.at
            and number146(spacing) and spacing>0 and math.abs(spacing-snap.interval)<=.12
            and damage>=old.damage*.85 and damage<=old.damage*1.15
        if steady then
            local valid,unchanged=pcall(snapshot,unit,source,old)
            steady=valid and unchanged~=nil
        end
        if not old then
            self.order[#self.order+1]=unit
            if #self.order>16 then self.records[table.remove(self.order,1)]=nil end
        end
        snap.at=now;snap.damage=damage
        snap.lower=steady and math.min(old.damage,damage)*.80 or nil
        self.records[unit]=snap;self.stats.observed=self.stats.observed+1
    end
    function self:decision(unit,now,hp,alive,rec,distance)
        if not alive then self:clear(unit);return false,false,'dead' end
        local urgent=M.imminent146(rec,unit,now,distance)
        if urgent then self.stats.urgent=self.stats.urgent+1;return false,true,'incoming_before_dot' end
        local p=self.records[unit]
        if not p or not p.lower or not number146(hp) or hp<=0 or hp*1.15>p.lower
            or not valid_clock(now)
            or now<p.at or now-p.at>p.interval+.12 then return false,false,'dot_unknown_or_nonlethal' end
        local ok,snap=pcall(snapshot,unit,p.source,p)
        if not ok or not snap or snap.stacks~=p.stacks or snap.interval~=p.interval
            or not number146(snap.remaining) then return false,false,'dot_expired_or_changed' end
        local age,until_tick
        if p.tick_domain then
            local clock=family_clock_next21()
            if not clock or p.tick_domain~='gameplay' or snap.tick_domain~=p.tick_domain
                or snap.clock_generation~=p.clock_generation or snap.next_tick_t~=p.next_tick_t then
                return false,false,'dot_clock_or_schedule_unknown'
            end
            age=clock:elapsed('gameplay',p.tick_seen_t,snap.tick_seen_t,p.clock_generation)
            if not number146(age) or not valid_clock(p.next_tick_t) or not valid_clock(snap.tick_seen_t) then
                return false,false,'dot_clock_or_schedule_unknown'
            end
            until_tick=p.next_tick_t-snap.tick_seen_t
            -- Overdue is not proof of an executed tick; distant/future state is
            -- not the one observed interval authorized by this guard.
            if until_tick<0 or until_tick>p.interval+.12 then return false,false,'dot_clock_or_schedule_unknown' end
        else
            age=now-p.at;until_tick=p.interval-age
        end
        local eta=math.max(.04,until_tick)+.15
        local remaining=number146(p.remaining) and math.min(snap.remaining,p.remaining-age) or nil
        if not remaining or remaining<=eta+.20 then return false,false,'dot_expired_or_changed' end
        if not rec or rec.unit~=unit or not number146(rec.last_seen_t) or now<rec.last_seen_t
            or now-rec.last_seen_t>.25 or rec.action_known~=true then return false,false,'threat_unknown' end
        local safe=rec.target_me==false and rec.committed~=true and rec.hard_disabler~=true
            and rec.ranged~=true
        if rec.committed==true and rec.target_me==true and rec.intersects==true
            and rec.timing_confidence=='exact' and number146(rec.tti) then
            local left=threat_remaining_next21(rec,now)
            safe=left~=nil and eta+.20<left
        end
        if not safe then return false,false,'contact_not_proven_later' end
        self.stats.waits=self.stats.waits+1
        return true,false,p.dot_profile28=='warpfire' and 'observed_soulblaze_tick_before_contact'
            or 'observed_phosphor_tick_before_contact'
    end
    return self
end
function M.install(mod,api)
    local dot=M.new_dot_guard146(M.native_dot_snapshot146)
    mod._dot_guard146=dot
    local broker,fallback_registered,next_bind
    local function shared_report(e)
        if not mod:is_enabled() or e.source~='dot' then return end
        local player=mod._cached_player
        if player and e.attacker==player.player_unit then
            dot:observe(e.attack_type,e.profile,e.result,e.victim,e.attacker,e.damage,api.now())
        end
    end
    function mod._sync_dot_reports(now,force)
        if not force and next_bind and now>=next_bind-.25 and now<next_bind then return end
        next_bind=now+.25
        local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
        local available=core and core.smart_damage44
        if available~=broker then
            if broker then broker:subscribe_processed('SmartAiming',nil) end
            broker=nil
            if available and type(available.subscribe_processed)=='function'
                and available:subscribe_processed('SmartAiming',shared_report) then broker=available end
        end
        if not fallback_registered and (not broker or not broker:owns_processed()) then
            local ok,result=pcall(mod.hook_safe,mod,'AttackReportManager','_process_attack_result',function(_,data)
                if broker and broker:owns_processed() or not mod:is_enabled() or type(data)~='table' then return end
                local player=mod._cached_player
                if not player or data.attacking_unit~=player.player_unit then return end
                local profile=data.damage_profile
                dot:observe(data.attack_type,type(profile)=='table' and profile.name or profile,
                    data.attack_result,data.attacked_unit,data.attacking_unit,data.damage,api.now())
            end)
            fallback_registered=ok and result~=false
        end
    end
    function mod._disconnect_dot_reports()
        if broker then broker:subscribe_processed('SmartAiming',nil);broker=nil end
        next_bind=nil
        dot:reset()
    end
    mod._sync_dot_reports(api.now(),true)

    local function current_observation(action)
        local p=mod._fire_observation
        if not p or action._player_unit~=p.player_unit then return end
        local _,unit,targeting,world=api.context()
        if not world or unit~=p.player_unit or action._physics_world~=world
            or action._smart_targeting_extension~=targeting or p.epoch~=(mod._targeting_context_epoch18 or 0)
            or mod._fire_observation~=p then return end
        local weapon=ScriptUnit.has_extension(unit,'weapon_system')
        local handler=weapon and weapon._action_handler
        local registered=handler and handler._registered_components
        local lane=registered and registered.weapon_action
        if not lane or lane.running_action~=action or lane.component~=action._weapon_action_component
            or lane.component.template_name~=p.template_name or lane.component.current_action_name~=p.action_name then return end
        local data=ScriptUnit.has_extension(unit,'unit_data_system')
        if not data or data~=action._unit_data_extension or data.is_resimulating then return end
        local inventory=action._inventory_component
        if not inventory or inventory.wielded_slot~=p.slot then return end
        return p,lane.component
    end
    mod:hook_safe('ActionShoot','_prepare_shooting',function(self)
        local p,wa=current_observation(self)
        if not p then return end
        local ok,rate=pcall(self._fire_rate_settings,self)
        local special=self._inventory_slot_component and self._inventory_slot_component.special_active
        p.live_mode=M.observed_mode18(M.describe(M.effective_action(self._action_settings,special),ok and rate or nil))
        p.native_context=native_field146(wa,'action_context_id')
        p.native_start=native_field146(wa,'start_t')
        p.native_action_settings=self._action_settings
    end)
    mod:hook_safe('ActionShootPellets','_process_hits',function(self)
        local p,wa=current_observation(self)
        if not p or p.objective or not p.mode or not p.mode.pellet_action
            or p.native_context==nil or p.native_context~=native_field146(wa,'action_context_id')
            or p.native_start~=native_field146(wa,'start_t') then return end
        local damage=self._damage_per_unit and self._damage_per_unit[p.target_unit]
        local hits=self._num_hits_per_unit and self._num_hits_per_unit[p.target_unit]
        p.salvo_complete=true;p.salvo_damage=tonumber(damage);p.salvo_hits=tonumber(hits) or 0
        api.note('salvo_observed')
        if p.salvo_damage and p.salvo_damage>0 then api.note('salvo_damage_observed') end
        if api.now() >= (mod._v45_next_salvo_log or 0) then
            mod._v45_next_salvo_log=api.now()+2
            mod:info('SMARTFIRE 4.5.45 salvo family=%s pellets_on_target=%d client_damage=%s hp_before=%s server_confirmed=false',
                tostring(p.mode.family),p.salvo_hits,tostring(p.salvo_damage),tostring(p.target_hp))
        end
    end)
end
-- Nine deterministic footprint probes approximate target coverage at the native
-- shell cone/distance. They NEVER call the game's random spread generator.
-- Estimate is only for aim selection; lethal suppression uses completed salvo data.
function M.footprint(shell,cast,damage,armor,pitch_override)
    if type(shell)~='table' or not finite(shell.num_pellets) then return nil end
    local yaw,pitch=tonumber(shell.spread_yaw),pitch_override or tonumber(shell.spread_pitch)
    if not yaw or not pitch then return nil end
    local pattern={{0,0},{.5,0},{-.5,0},{0,.5},{0,-.5},{.71,.71},{-.71,.71},{.71,-.71},{-.71,-.71}}
    local hits,zones=0,{}
    for _,p in ipairs(pattern) do
        local z=cast(p[1]*yaw,p[2]*pitch)
        if M.valid_zone(z) then hits=hits+1;zones[z]=(zones[z] or 0)+1 end
    end
    if hits==0 then return 0,0 end
    local coverage=hits/#pattern
    local impact=shell.damage and shell.damage.impact
    if type(impact)~='table' then return nil,coverage end
    local dp=impact.damage_profile
    for _,config in ipairs(impact)do
        if type(config.pellets_threshold)=='number' and coverage>=config.pellets_threshold then dp=config.damage_profile end
    end
    local min_hits=shell.min_num_hits and shell.min_num_hits[armor] or 0
    local unit_scale=math.max(tonumber(min_hits) or 0,shell.num_pellets*coverage)/shell.num_pellets
    local total=0
    for zone,count in pairs(zones)do
        local d=damage(zone,unit_scale*count/hits,dp)
        if type(d)~='number' then return nil,coverage end
        total=total+math.max(0,d)
    end
    return total,coverage
end
return M
