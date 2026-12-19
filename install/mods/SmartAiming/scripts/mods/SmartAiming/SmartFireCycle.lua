-- 4.5.45. Policy by active fire configuration, never by weapon model/mark.
-- Read-only estimates. No weapon rates, damage, charge or server state are modified.
local M={MAX_WAIT=0.22,MAX_ENTRIES=16,FOOTPRINT_RAYS=9,FOOTPRINT_BUDGET=36}
local unpack6=unpack or table.unpack
local function pack6(...) return {n=select("#",...),...} end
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
    if action.kind=='flamer_gas_burst' or action.kind=='shoot_beam' then return false end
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
        or kind=='chain_lightning' or kind=='flamer_gas' or kind=='flamer_gas_burst'
        or (kind=='trigger_explosion' and a.use_charge==true) or kind:find('shoot',1,true)~=nil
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
    local charge_role
    if secondary then
        -- Staff secondary attacks are not firearm ADS. A charged Purgatus
        -- flame is already SHOOTING when ActionShootFlamerGas is running, even
        -- though it carries charge_template for warp cost accounting.
        if kind=='aim' or kind=='unaim' or kind=='unzoom' then
            mode='staff_transition';transition=true
        elseif kind=='chain_lightning' or kind=='flamer_gas' or kind=='shoot_flame' then
            mode='secondary_attack';charge_role='NATIVE_CHANNEL'
        elseif template:find('forcestaff_',1,true) and (kind=='spawn_projectile' or kind=='flamer_gas_burst' or kind=='trigger_explosion') then
            if action.use_charge==true then
                mode='secondary_attack';charge_role='CHARGED_RELEASE'
            elseif kind=='trigger_explosion' then
                mode='secondary_attack'
            else
                mode='primary_attack'
                if action.charge_template then charge_role='PERIL_PAYMENT_ONLY' end
            end
        elseif kind:find('charge',1,true) or action.charge_template then
            mode='charge';charge_role='CHARGE_BUILDING'
        elseif kind=='target_finder' or alternate then
            mode='secondary_attack'
        else mode='primary_attack' end
    elseif kind=='unaim' or kind=='unzoom' then mode='ads_exit';transition=true
    elseif kind=='aim' and action.total_time~=math.huge then mode='ads_enter';transition=true
    elseif kind:find('special',1,true) or c.special_active then mode='weapon_special'
    elseif c.sprinting==true and not ranged(action) then mode='sprint_transition';transition=true end
    return {name=mode,ads=not secondary and alternate,secondary_attack=secondary,
        transition=transition,action_name=name,action=action,native_charge_role=charge_role,source='native-components-and-action'}
end
-- Melta uses a positive edge followed by an automatic, uninterruptible beam.
-- The primary and braced paths never wait for the player to release LMB.
local function beam_config(action)
    local fc=action and action.fire_configuration
    local beam=fc and fc.beam_template
    local damage=type(beam)=='table' and beam.damage
    return action and action.kind=='shoot_beam' and action.only_consume_ammo_on_first_shot==true
        and action.uninterruptible==true and damage and damage.impact and finite(damage.impact.radius)
        and damage.impact.radius>0 and finite(beam.range) and beam.range>0 and beam
end
local function melta_mode(wt,current,validate,context)
    local a=wt.actions
    local long=current=='action_charge_long' or current=='action_shoot_long_beam'
        or current=='none' and context and context.alternate_active==true
    local name=long and 'action_shoot_long_beam' or 'action_shoot_short_beam'
    local charge=long and 'action_charge_long' or 'action_charge_short'
    local key=long and 'shoot_brace_pressed' or 'shoot_pressed'
    local root,shot=a[charge],a[name]
    local trigger=root and root.conditional_state_to_action_input
    local chain=root and root.allowed_chain_actions
    local edge=chain and chain.charged_enough
    local winddown=shot and shot.allowed_chain_actions and shot.allowed_chain_actions.shoot_brace_winddown
    if not beam_config(shot) or not root or root.kind~='charge' or root.start_input~=key
        or not root.uninterruptible or not primary(wt.action_inputs,key)
        or not trigger or not trigger.action_end or trigger.action_end.input_name~='charged_enough'
        or not edge or edge.action_name~=name or not winddown
        or winddown.action_name~='action_shoot_braced_winddown' or not a[winddown.action_name] then
        return nil,nil,'beam-graph-unverified'
    end
    if current==name then return shot,name,'active' end
    if current==charge then return shot,name,'native-beam-charging' end
    if current=='none' and type(validate)=='function' then
        local ok,legal,resolved=pcall(validate,key,charge)
        if ok and legal==true and resolved==charge then return shot,name,'native-beam-ready' end
    end
    return nil,nil,'beam-unavailable'
end
function M.resolve(wt,current_name,validate,context)
    local actions=type(wt)=='table' and wt.actions
    if type(actions)~='table' then return nil,nil,'missing-template' end
    if wt.name=='meltagun_p1_m1' then return melta_mode(wt,current_name,validate,context) end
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
-- DEV26: the native on-equip proc, not a display name or an unselected
-- alternate dart, determines the chemical contract. These are exact pinned
-- template witnesses; live definitions must still agree. No backend mapping.
local needle_contract29={
    needlepistol_p1_m1={proc='needlepistol_p1_toxins',normal=6,alternate=2,weak=2,crit=2,
        toxin='neurotoxin_interval_buff3',profile='toxin_variant_3',death='toxin_death_explosion',primer='primer_explosion'},
    needlepistol_p1_m2={proc='m2_toxins',normal=6,alternate=2,weak=1,crit=1,
        toxin='neurotoxin_interval_buff3',profile='toxin_variant_3',death='toxin_death_explosion_gas',primer='primer_gas'},
    needlepistol_p1_m3={proc='m3_toxins',normal=6,alternate=3,weak=3,crit=3,
        toxin='neurotoxin_interval_buff2',profile='toxin_variant_2'},
}
function M.chemical_template29(name)
    return needle_contract29[name]~=nil
end
local function chemical_effect_list29(list,toxin,death)
    return type(list)=='table' and #list==(death and 2 or 1)
        and list[1]==toxin and list[2]==death
end
local function native_definition29(module,name)
    local ok,registry=pcall(require,module)
    if ok and type(registry)=='table' and type(registry[name])=='table' then return registry[name] end
end
local function chemical_descriptor29(action,special,native)
    local wt=native.template
    local contract=wt and needle_contract29[wt.name]
    if not contract or type(special)~='boolean' or type(action)~='table'
        or action.kind~='shoot_hit_scan' or not wt.actions or wt.actions[native.action_name]~=action
        or (native.action_name~='action_shoot_hip' and native.action_name~='action_shoot_zoomed')
        or wt.special_action_name~='action_cycle_chem' or not native.equipped
        or native.equipped.weapon_template~=wt or not native.equipped.item
        or not native.weapon_action or native_field146(native.weapon_action,'template_name')~=wt.name
        or native_field146(native.weapon_action,'current_action_name')~=native.current_action
        or native_field146(native.weapon_action,'action_context_id')~=native.context
        or native_field146(native.weapon_action,'start_t')~=native.start
        or native_field146(native.slot,'special_active')~=special then return nil end
    local toggle=wt.actions.action_cycle_chem
    if not toggle or toggle.kind~='toggle_special' or toggle.start_input~='special_action_push'
        or toggle.activate_special~=true or toggle.total_time~=.8 or toggle.activation_time~=0 then return nil end
    local ordinary,alternate=action.fire_configuration,action.fire_special_configuration
    local ordinary_scan=ordinary and ordinary.hit_scan_template
    local alternate_scan=alternate and alternate.hit_scan_template
    local ordinary_impact=ordinary_scan and ordinary_scan.damage and ordinary_scan.damage.impact
    local alternate_impact=alternate_scan and alternate_scan.damage and alternate_scan.damage.impact
    local ordinary_profile=ordinary_impact and ordinary_impact.damage_profile
    local alternate_profile=alternate_impact and alternate_impact.damage_profile
    local selected=special and alternate or ordinary
    if type(ordinary_profile)~='table' or type(alternate_profile)~='table'
        or ordinary_profile.name~='default_needlepistol_dart' or alternate_profile.name~=ordinary_profile.name
        or not alternate_impact.hitmass_consumed_explosion or not alternate_scan.penetration
        or not alternate_scan.penetration.stop_explosion_template
        or ordinary_impact.hitmass_consumed_explosion~=nil or native.configuration~=selected then return nil end
    local on_equip=wt.buffs and wt.buffs.on_equip
    if type(on_equip)~='table' then return nil end
    local matches=0
    for i=1,#on_equip do if on_equip[i]==contract.proc then matches=matches+1 end end
    if matches~=1 then return nil end
    local ext=ScriptUnit and ScriptUnit.has_extension and ScriptUnit.has_extension(native.unit,'buff_system')
    local buffs=ext and ext._buffs
    if not ext or ext.__deleted or type(buffs)~='table' or #buffs>256 then return nil end
    local live
    for i=1,#buffs do
        local b=buffs[i]
        local t=b and b._template
        local c=b and b._template_context
        if t and t.name==contract.proc and c and c.item_slot_name=='slot_secondary' then
            if live or b._finished==true or c.unit~=native.unit or c.owner_unit~=native.unit
                or c.source_item~=native.equipped.item or c.template~=t
                or t.class_name~='proc_buff' or t.predicted~=false
                or t.number_of_dots~=contract.normal or t.number_of_dots_special~=contract.alternate
                or t.extra_dots_weakspots~=contract.weak or t.extra_dots_crit~=contract.crit
                or not chemical_effect_list29(t.special_disabled_hit_debuffs,contract.toxin,nil)
                or not chemical_effect_list29(t.special_enabled_hit_debuffs,contract.toxin,contract.death) then return nil end
            local td=b._template_data
            if not td or td.inventory_slot_component~=native.slot
                or td.special_disabled_hit_debuffs~=t.special_disabled_hit_debuffs
                or td.special_enabled_hit_debuffs~=t.special_enabled_hit_debuffs then return nil end
            live=t
        end
    end
    if not live or native_definition29('scripts/settings/buff/buff_templates',contract.proc)~=live then return nil end
    local toxin=native_definition29('scripts/settings/buff/buff_templates',contract.toxin)
    local profile=native_definition29('scripts/settings/damage/damage_profile_templates',contract.profile)
    if not toxin or toxin.name~=contract.toxin or not profile or profile.name~=contract.profile
        or toxin.class_name~='interval_buff' or toxin.max_stacks~=30 or toxin.max_stacks_cap~=30
        or toxin.interval~=.35 or toxin.duration~=(contract.toxin=='neurotoxin_interval_buff2' and .35 or 2.6)
        or toxin.predicted~=false or type(toxin.interval_func)~='function' then return nil end
    if contract.death then
        local death=native_definition29('scripts/settings/buff/buff_templates',contract.death)
        local primer=native_definition29('scripts/settings/damage/explosion_templates',contract.primer)
        if not death or not primer or death.explosion_template~=primer or death.duration~=12
            or death.class_name~='proc_buff' or death.max_stacks~=1 or death.predicted~=false then return nil end
    end
    -- These are conditional proc definitions, never observed applications.
    return {kind='persistent_chemical',state='NATIVE_DEFINITION_OBSERVED',template_name=wt.name,
        proc_name=live.name,selected_special=special,selected_configuration=selected,
        selected_scan=selected.hit_scan_template,normal_configuration=ordinary,special_configuration=alternate,
        normal_stacks=live.number_of_dots,special_stacks=live.number_of_dots_special,
        weakspot_extra=live.extra_dots_weakspots,critical_extra=live.extra_dots_crit,
        selected_base_stacks=special and live.number_of_dots_special or live.number_of_dots,
        toxin_buff=contract.toxin,toxin_profile=contract.profile,native_toxin_profile=profile,
        toxin_cap=toxin.max_stacks_cap,toxin_interval=toxin.interval,toxin_duration=toxin.duration,
        conditional_death_buff=special and contract.death or nil,conditional_primer=special and contract.primer or nil,
        alternate_death_buff=contract.death,alternate_primer=contract.primer,
        conditional_scan_effect=special and alternate_impact.hitmass_consumed_explosion or nil,
        transition=toggle,transition_name='action_cycle_chem',backend_assignment='NOT_INFERRED',
        effect_state='UNKNOWN_UNTIL_NATIVE_OBSERVATION'}
end
function M.effective_action(action,special,native)
    if type(action)~='table' then return nil end
    local descriptor=native and chemical_descriptor29(action,special,native) or nil
    if not special then return action,descriptor end
    local gas_mode=action.kind=='flamer_gas' or action.kind=='flamer_gas_burst'
    local changed=action.fire_special_configuration~=nil or action.damage_profile_special_active~=nil
        or (action.fire_configuration and (action.fire_configuration.shotshell_special~=nil
            or gas_mode and type(action.fire_configuration.flamer_gas_template_special)=='table'))
    if not changed and type(action.fire_configurations)=='table' then
        for _,fc in ipairs(action.fire_configurations) do
            if fc.shotshell_special then changed=true;break end
        end
    end
    if not changed then return action,descriptor end
    local copy={};for k,v in pairs(action)do copy[k]=v end
    if type(action.fire_special_configuration)=='table' then
        copy.fire_configuration=action.fire_special_configuration;copy.fire_configurations=nil
    end
    local function cfg(fc)
        if type(fc)~='table' then return fc end
        local alternate_gas=gas_mode and type(fc.flamer_gas_template_special)=='table'
        if not fc.shotshell_special and not alternate_gas then return fc end
        local c={};for k,v in pairs(fc)do c[k]=v end
        if fc.shotshell_special then c.shotshell=fc.shotshell_special;c.shotshell_special=nil end
        -- 1.14 ActionShootFlamerGas and Burst select the separate gas
        -- template at native action start. This is a forecast view only.
        if alternate_gas then c.flamer_gas_template=fc.flamer_gas_template_special end
        return c
    end
    copy.fire_configuration=cfg(copy.fire_configuration)
    if type(copy.fire_configurations)=='table' then
        local configs={};for i,c in ipairs(copy.fire_configurations)do configs[i]=cfg(c)end;copy.fire_configurations=configs
    end
    if action.damage_profile_special_active then copy.damage_profile=action.damage_profile_special_active end
    return copy,descriptor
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
    if beam_config(action) then family='beam'
    elseif kind=='shoot_projectile' or kind=='spawn_projectile' then family='projectile'
    elseif shell then family=(tonumber(shell.num_pellets) or 2)>1 and 'pellets' or 'single-shell'
    elseif kind=='flamer_gas_burst' or fc.flamer_gas_template or kind:find('flame',1,true) then family='stream'
    elseif kind=='chain_lightning' then family='chain-lightning'
    elseif kind=='trigger_explosion' then family='area-explosion'
    elseif action.weapon_chain_lightning_template or action.chain_damage_settings then family='chain'
    elseif fc.projectile or action.projectile_template or kind=='shoot_projectile' or kind=='spawn_projectile' then family='projectile'
    elseif fc.hit_scan_template or kind=='shoot_hit_scan' then family='hitscan' end
    local charged=kind~='flamer_gas_burst' and not native_stream146(action) and (action.use_charge==true
        or (kind~='spawn_projectile' and
        (action.charge_template~=nil or action.charge_template_name~=nil or kind:find('charge',1,true)~=nil)))
    local cadence=M.continuous(action,rate) and 'auto' or 'single'
    if type(rate)=='table' and finite(rate.max_shots) and rate.max_shots>1 then cadence='burst' end
    if charged then cadence='charged' end
    if family=='beam' then cadence='pulse';charged=false end
    if kind=='spawn_projectile' and not action.use_charge or kind=='flamer_gas_burst' then cadence='single' end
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
    -- DEV42: conditional native hitscan effects (Bolt hitmass kill/stop and
    -- penetration stop). Exact config references only, separate from family,
    -- cadence and prediction; never `explosive` (N02 exclusion preserved).
    local scan42=type(fc.hit_scan_template)=='table' and fc.hit_scan_template.damage
    local hme42=type(scan42)=='table' and type(scan42.impact)=='table' and scan42.impact.hitmass_consumed_explosion
    if type(hme42)~='table' then hme42=nil end
    local stop42=hme42 and type(scan42.penetration)=='table' and scan42.penetration.stop_explosion_template or nil
    return {family=family,cadence=cadence,charged=charged,shotshell=shell,max_shots=rate and rate.max_shots,
        conditional_hitmass42=hme42,conditional_stop42=stop42,
        conditional_arming42=hme42 and scan42.explosion_arming_distance or nil,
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
        or object._action_shoot_component~=data:write_component('action_shoot') then return nil end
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
    local first_startup51=mode.first_shot_delay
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
    local shoot=active and type(current._fire_rate_settings)=='function' and current._action_shoot_component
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
        if mode.family=='beam' and source and source.kind=='charge' then
            earliest=nil
            local next_action=source.allowed_chain_actions and source.allowed_chain_actions.charged_enough
            local ends=native_field146(wa,'end_t')
            if next_action and next_action.action_name==selected_name and valid_clock(ends) and ends>native_start then
                mode.transition_wait=math.max(0,ends-clock)
                mode.first_shot_delay=(mode.first_shot_delay or 0)+mode.transition_wait
                mode.transition_confidence='native-charge-end'
            end
        end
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
    -- Native 1.14.1 crossbow has an unscaled .775 start-to-start floor
    -- in BOTH shooting conditions, with last_shoot_action_t written by
    -- the native finish callback. This is a timing estimate, not admission.
    if wa and native_field146(wa,'template_name')=='crossbow_p1_m1'
        and (selected_name=='action_shoot_hip' or selected_name=='action_shoot_zoomed')
        and type(action)=='table' and type(action.action_condition_func)=='function' and type(action.action_finish_func)=='function' then
        mode.native_minimum_shot_interval51=.775
        if finite(mode.shot_interval) then
            mode.shot_interval=math.max(mode.shot_interval,.775)
            mode.timing_confidence='native-crossbow-unscaled-floor51'
        end
        local ok,last,now=pcall(function()
            local data=unit and ScriptUnit.has_extension(unit,'unit_data_system')
            local inv=data and data:read_component('inventory')
            local slot=inv and inv.wielded_slot
            local equipped=slot and weapon and weapon._weapons and weapon._weapons[slot]
            local wt=equipped and equipped.weapon_template
            local fixed=fixed_time_next21()
            if not data or data.is_resimulating or ScriptUnit.has_extension(unit,'weapon_system')~=weapon
                or weapon._unit_data_extension~=data or data:read_component('weapon_action')~=wa
                or native_field146(wa,'slot_name')~=slot or not wt or wt.name~='crossbow_p1_m1'
                or not wt.actions or wt.actions[selected_name]~=action
                or not valid_clock(fixed) or not valid_clock(weapon.last_shoot_action_t)
                or weapon.last_shoot_action_t>fixed then return end
            local stamp=weapon.last_shoot_action_t
            local name=native_field146(wa,'current_action_name')
            if current and (name=='action_shoot_hip' or name=='action_shoot_zoomed') then
                local start=native_field146(wa,'start_t')
                if current~=equipped.actions[name] or current._action_settings~=wt.actions[name]
                    or not valid_clock(start) or start>fixed then return end
                -- In a live shot the finish callback will record this start;
                -- not an observed completion or resource receipt yet.
                stamp=math.max(stamp,start)
            end
            return stamp,fixed
        end)
        if ok and valid_clock(last) and valid_clock(now) then
            local wait=math.max(0,last+.775-now)
            mode.native_admission_wait51=wait
            mode.native_admission_status51='PROJECTED_FIXED_FLOOR_NOT_PERMISSION'
            -- Do not delay the first shot of an action already in flight.
            if not active or shoot and shoot.fire_state=='shot' then
                local lower=wait+(first_startup51 or 0)
                mode.first_shot_delay=math.max(mode.first_shot_delay or 0,lower)
            end
        else
            mode.native_admission_status51='UNKNOWN'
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
    local selected_index
    if action.fire_configurations then
        local configs=action.fire_configurations
        if type(configs)~='table' or #configs==0 or type(configs[1])~='table' then return nil end
        if action.multi_fire_mode~='alternating' and action.multi_fire_mode~='single' then return nil end
        selected_index=context.configuration_index146
        if context.special_active or not finite(selected_index) or selected_index%1~=0
            or selected_index<1 or selected_index>#configs or context.configuration~=configs[selected_index]
            or context.native_action~=action or not wt.actions or wt.actions[context.native_action_name]~=action
            or (context.configuration_source18~='native-running-action'
                and (action.multi_fire_mode~='alternating' or (context.configuration_source18~='native-action-start-clamp'
                    and context.configuration_source18~='native-action-init'))) then return nil end
        pool=configs[selected_index].ammo_pool_index
        for _,config in ipairs(configs) do
            if type(config)~='table' or config.ammo_pool_index~=pool then return nil end
        end
    end
    local nominal=tonumber(action.ammunition_usage)
    local usage,low,high=nominal,nominal,nominal
    local partial=action.allow_shots_with_less_than_required_ammo==true
    if action.use_charge then
        local fraction=tonumber(context.charge_level)
        low,high=tonumber(action.ammunition_usage_min),tonumber(action.ammunition_usage_max)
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
            return {no_ammo_cost=true,ammo_per_shot=0,nominal_admission_ammo=nominal,
                native_ammo_min=low,native_ammo_max=high,allows_partial_clip=partial,
                configuration_index146=selected_index,configuration_pool_index146=pool}
        end
        if buff:has_keyword('double_ammo_consumption') then usage=math.floor(usage*2+.5) end
        if buff:has_keyword('reduced_ammo_consumption') then usage=math.floor(usage/3+.5) end
    end
    if usage==0 then return {no_ammo_cost=true,ammo_per_shot=0,nominal_admission_ammo=nominal,
        native_ammo_min=low,native_ammo_max=high,allows_partial_clip=partial,
                configuration_index146=selected_index,configuration_pool_index146=pool} end
    if not finite(usage) then return nil end
    local clip=ammo.current_ammo_in_clips(slot,pool)
    local capacity=ammo.max_ammo_in_clips(slot,pool)
    if type(clip)~='number' or clip<0 or not finite(capacity) then return nil end
    local rounding=partial and math.ceil or math.floor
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
    local result={magazine=count,magazine_capacity=full,ammo_per_shot=usage,nominal_admission_ammo=nominal,
        native_ammo_min=low,native_ammo_max=high,allows_partial_clip=partial,
        configuration_index146=selected_index,configuration_pool_index146=pool}
    local reserve=tonumber(slot.current_ammunition_reserve)
    if pool==nil and reserve and reserve>=0 and reserve<math.huge and not slot.free_ammunition_transfer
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
-- Exact native neurotoxin families. A damage report contains a profile,
-- not a buff instance ID. Variant 3 is also used by other native effects.
local toxin_contract29={
    toxin_variant_1={name='neurotoxin_interval_buff',interval=.5,duration=4},
    toxin_variant_2={name='neurotoxin_interval_buff2',interval=.35,duration=.35},
    toxin_variant_3={name='neurotoxin_interval_buff3',interval=.35,duration=2.6},
}
local other_toxin3_29={exploding_toxin_interval_buff=true,expedition_nurgle_flies_dot=true,
    spillway_wizard_warp_lightning_dot=true}
local function toxin_snapshot_fields29(template,context,count,contract,duration,profile,profile_ref)
    if not contract or type(profile_ref)~='table' or profile_ref.name~=profile
        or native_definition29('scripts/settings/damage/damage_profile_templates',profile)~=profile_ref
        or native_definition29('scripts/settings/buff/buff_templates',contract.name)~=template
        or not context or context.template~=template or template.name~=contract.name
        or template.class_name~='interval_buff' or template.predicted~=false
        or template.max_stacks~=30 or template.max_stacks_cap~=30
        or template.duration~=contract.duration or template.interval~=contract.interval
        or template.interval_stack_removal~=true or template.refresh_duration_on_stack~=true
        or not number146(count) or count~=math.floor(count) or count<1 or count>30
        or not number146(duration) or duration<=0 then return nil end
    return {native_buff_name=template.name,native_profile_name=profile,native_profile_ref=profile_ref,
        native_cap=template.max_stacks_cap,native_stack_power=count/template.max_stacks*500,
        native_duration_definition=template.duration,receipt_attribution='UNKNOWN_NO_BUFF_INSTANCE_IN_REPORT',
        toxin_observation29=true}
end
-- Source-confirmed interval observations only. Existing Phosphor/Soulblaze
-- one-tick guard remains unchanged. Toxin profile reports cannot by themselves
-- establish the exact producing buff instance or attribution of added stacks.
function M.native_dot_snapshot146(unit,source,prior,profile,profile_ref)
    profile=profile or (prior and prior.dot_profile28)
    profile_ref=profile_ref or (prior and prior.native_profile_ref)
    local toxin=toxin_contract29[profile]
    local soul=profile=='warpfire'
    local expected=toxin and toxin.name or (soul and 'warp_fire' or 'phosphor_burn')
    if toxin and (not unit or not source or not HEALTH_ALIVE or HEALTH_ALIVE[unit]~=true
        or HEALTH_ALIVE[source]~=true) then return nil end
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
    if toxin then
        local found=0
        for i=1,#buffs do
            local b=buffs[i]
            local t=b and b._template
            if t and t.name==expected then found=found+1 end
            if profile=='toxin_variant_3' and t and other_toxin3_29[t.name]
                and b._finished~=true then return nil end
        end
        if found~=1 then return nil end
    end
    for i=1,#buffs do
        local buff=buffs[i]
        local template=buff and buff._template
        if template and template.name==expected then
            local context=buff._template_context
            local count=context and context.stack_count
            local valid_stacks=toxin and number146(count) and count>=1 and count<=30
                and count==math.floor(count) and template.max_stacks==30
                or not toxin and soul and number146(count) and count>=1 and count<=31
                and count==math.floor(count) and template.max_stacks==31
                and template.interval_stack_removal==true and template.refresh_duration_on_stack==true
                or not toxin and not soul and count==1 and template.max_stacks==1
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
            local toxin_fields=toxin and toxin_snapshot_fields29(template,context,count,toxin,duration,profile,profile_ref) or nil
            if toxin and not toxin_fields then return nil end
            -- AttackReportManager buffers reports. Cached progress is NOT a
            -- fresh tick sample. Cap it with Buff._update_duration's exact
            -- local Minion consumer formula using the same gameplay clock.
            local remaining=math.min(duration*progress,buff._start_time+duration-native_now)
            if remaining<=0 then return nil end
            local attacker=ScriptUnit.has_extension(source,'buff_system')
            if prior then
                if toxin and (prior.native_buff_name~=expected or prior.native_profile_ref~=profile_ref) then return nil end
                if prior.buff~=buff or prior.source_item~=context.source_item or prior.stacks~=count
                    or prior.tick_domain~='gameplay' or prior.clock_generation~=generation
                    or prior.native_start_t~=buff._start_time or prior.native_duration~=duration
                    or not same_stats146(attacker,prior.attacker_stats)
                    or not same_stats146(ext,prior.target_stats) then return nil end
                local result={buff=buff,source=source,stacks=count,interval=template.interval,remaining=remaining,
                    dot_profile28=toxin and profile or (soul and 'warpfire' or 'phosphor_burning'),
                    tick_domain='gameplay',tick_seen_t=native_now,next_tick_t=buff._next_interval_t,
                    clock_generation=generation,native_start_t=buff._start_time,native_duration=duration}
                if toxin_fields then for k,v in pairs(toxin_fields) do result[k]=v end end
                return result
            end
            local a,b=copy_stats146(attacker),copy_stats146(ext)
            if not a or not b then return nil end
            local result={buff=buff,source=source,stacks=count,interval=template.interval,remaining=remaining,
                    dot_profile28=toxin and profile or (soul and 'warpfire' or 'phosphor_burning'),
                tick_domain='gameplay',tick_seen_t=native_now,next_tick_t=buff._next_interval_t,
                clock_generation=generation,native_start_t=buff._start_time,native_duration=duration,
                source_item=context.source_item,attacker_stats=a,target_stats=b}
            if toxin_fields then for k,v in pairs(toxin_fields) do result[k]=v end end
            return result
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
    function self:observe(attack_type,name,result,unit,source,damage,now,profile_ref)
        local toxin=toxin_contract29[name]~=nil
        if attack_type~='buff' or (name~='phosphor_burning' and name~='warpfire' and not toxin)
            or result~='damaged' or not unit or not source
            or not number146(damage) or damage<=0 or not number146(now) then return end
        local ok,snap=pcall(snapshot,unit,source,nil,name,profile_ref)
        if not ok or not snap then
            -- Do not erase an independently observed phosphor/Soulblaze tick
            -- because an unrelated toxin report lacks exact instance evidence.
            if not toxin or (self.records[unit] and self.records[unit].toxin_observation29) then self:clear(unit) end
            return
        end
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
        local steady=not toxin and old and old.source==source and old.buff==snap.buff
            and old.source_item==snap.source_item and old.stacks==snap.stacks
            and old.interval==snap.interval and now>old.at
            and number146(spacing) and spacing>0 and math.abs(spacing-snap.interval)<=.12
            and damage>=old.damage*.85 and damage<=old.damage*1.15
        if steady then
            local valid,unchanged=pcall(snapshot,unit,source,old)
            steady=valid and unchanged~=nil
        end
        if toxin and old and not old.toxin_observation29 then return end
        if not old then
            -- Preserve capacity for the established lethal-wait consumers.
            if toxin and #self.order>=16 then return end
            if not toxin and #self.order>=16 then
                for i=1,#self.order do
                    local entry=self.records[self.order[i]]
                    if entry and entry.toxin_observation29 then self:clear(self.order[i]);break end
                end
            end
            self.order[#self.order+1]=unit
            if #self.order>16 then self.records[table.remove(self.order,1)]=nil end
        end
        snap.at=now;snap.damage=damage
        -- For toxins this is a native report and concurrent buff observation,
        -- not proof of the producing instance, stack application or future tick.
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
local receipt_kinds = {
    shoot_hit_scan = "hitscan",
    shoot_projectile = "projectile",
    shoot_pellets = "pellets",
    flamer_gas = "flame_pulse",
    flamer_gas_burst = "flame_pulse",
}
local MAX_PENDING_EMISSIONS = 16

-- HOTFIX2: the native read and write proxies are distinct cached access
-- objects. Verify both against their registered data extension, never against
-- each other. The lane, equipped weapon and action object establish ownership.
local function receipt_note(mod, reason)
    local counters = mod._stats and mod._stats.fire
    if counters then
        local key = "receipt_owner_" .. reason
        counters[key] = (counters[key] or 0) + 1
    end
end

function M.native_weapon_owner(mod, unit, component, extension, input_handler, player, targeting, physics)
    if not unit or not component or not extension or extension.__deleted then
        receipt_note(mod, "missing"); return
    end
    if not player then
        local core = get_mod("SmartCombatCore")
        local registered_unit
        if core and core._registered_targeting_context18 then
            player, registered_unit, targeting, physics = core._registered_targeting_context18(
                input_handler and input_handler._player or mod._cached_player)
        end
        if registered_unit ~= unit then receipt_note(mod, "context"); return end
    end
    if not player or not targeting or not physics or player.player_unit ~= unit
        or input_handler and input_handler._player ~= player
        or targeting._unit ~= unit or targeting._player ~= player
        or extension._unit ~= unit or extension._player ~= player
        or extension._world ~= targeting._world or extension._physics_world ~= physics
        or targeting._weapon_extension ~= extension then
        receipt_note(mod, "context"); return
    end
    local data = ScriptUnit.has_extension(unit, "unit_data_system")
    local handler = extension._action_handler
    local lane = handler and handler._registered_components and handler._registered_components.weapon_action
    if not data or data.__deleted or data.is_resimulating
        or ScriptUnit.has_extension(unit, "weapon_system") ~= extension
        or extension._unit_data_extension ~= data or not handler or handler.__deleted
        or handler._unit ~= unit or handler._unit_data_extension ~= data
        or handler._weapon_extension ~= extension or not lane or lane.id ~= "weapon_action" then
        receipt_note(mod, "registration"); return
    end
    local read = data:read_component("weapon_action")
    local write = data:write_component("weapon_action")
    if not read or not write or extension._weapon_action_component ~= read
        or lane.component ~= write or (component ~= read and component ~= write) then
        receipt_note(mod, "registration"); return
    end
    local inventory = data:read_component("inventory")
    local slot = native_field146(inventory, "wielded_slot")
    local equipped = slot and extension._weapons and extension._weapons[slot]
    local template = equipped and equipped.weapon_template
    if not inventory or extension._inventory_component ~= inventory
        or (slot ~= "slot_primary" and slot ~= "slot_secondary")
        or not template or equipped.__deleted or native_field146(read, "slot_name") ~= slot
        or native_field146(read, "template_name") ~= template.name then
        receipt_note(mod, "equipment"); return
    end
    return read, handler, slot, equipped, data, lane, player
end

-- All transaction snapshots retain the canonical read proxy. A native action
-- can hold either of the two registered access objects for that same lane.
local function native_action_owner(action, read, lane, extension, data, equipped, player, targeting, physics, name)
    local template = equipped.weapon_template
    return lane.running_action == action and action._player_unit == extension._unit
        and action._player == player and action._weapon_extension == extension
        and action._unit_data_extension == data and action._weapon == equipped
        and action._weapon_template == template and action._inventory_component == extension._inventory_component
        and action._smart_targeting_extension == targeting and action._world == extension._world
        and action._physics_world == physics
        and (action._weapon_action_component == read or action._weapon_action_component == lane.component)
        and equipped.actions and equipped.actions[name] == action
        and template.actions and template.actions[name] == action._action_settings
end

function M.request_owner(mod, request, component, extension, input_handler, player, targeting, physics)
    if not request or request.retired or not request.refs then return end
    local refs = request.refs
    local clock, session = refs.clock, refs.session
    if not clock or not session or not Managers.state or Managers.state.game_session ~= session
        or request.clock_generation ~= clock:generation()
        or request.simulation_generation ~= clock:simulation_generation()
        or request.targeting_epoch ~= (mod._targeting_context_epoch18 or 0) then
        receipt_note(mod, "generation"); return
    end
    if not input_handler or input_handler ~= refs.handler or input_handler._player ~= refs.native_player
        or extension ~= refs.extension or not refs.player or not refs.native_player then
        receipt_note(mod, "missing"); return
    end
    local read, handler, slot, equipped, data, lane, owner = M.native_weapon_owner(
        mod, refs.player, component, extension, input_handler, player, targeting, physics)
    if not read then return end
    if read ~= refs.component or handler ~= refs.native_handler or data ~= refs.unit_data
        or owner ~= refs.native_player then receipt_note(mod, "registration"); return end
    if equipped ~= refs.equipment or slot ~= request.slot
        or equipped.weapon_template.name ~= request.weapon then
        receipt_note(mod, "equipment"); return
    end
    return read, handler, slot, equipped, data, lane, owner
end

function M.specialized_request(mod, component, extension, handler, key, action, raw, chain)
    if not extension or extension.__deleted or not handler or not handler._player then return end
    local core = get_mod("SmartCombatCore")
    local clock = core and core.smart_time
    local session = Managers.state and Managers.state.game_session
    local policy = mod._trigger49_policy
    local player = handler._player.player_unit
    local read, native_handler, slot, equipped = M.native_weapon_owner(mod, player, component, extension, handler)
    if not read then return end
    component = read
    local weapon = equipped.weapon_template
    local input = weapon.action_inputs and weapon.action_inputs[key]
    local context = native_field146(component, "action_context_id")
    if not clock or not policy or not input or not weapon.actions or not weapon.actions[action]
        or not valid_clock(context) then return end
    local prior_action = native_field146(component, "current_action_name")
    local request = policy.stamp_request({action_name = action}, {
        handler = handler, player = player, weapon_extension = extension, weapon_handler = native_handler,
        action_component146 = component, session = session, clock = clock,
        clock_generation = clock:generation(), simulation_generation = clock:simulation_generation(),
        targeting_epoch = mod._targeting_context_epoch18 or 0, weapon = weapon.name,
        template_name = native_field146(component, "template_name"),
        slot = slot,
        action_name = prior_action, action_start_t = native_field146(component, "start_t"),
        action_context146 = context, next_action_context = math.index_wrapper(context + 1, NetworkConstants.action_context_id.max),
        native_now = clock:now("fixed"), native_fixed_step = session and session.fixed_time_step,
        native_start_key = key, native_start_buffer = input.buffer_time, native_start_raw = raw, specialized = true,
    })
    if request then
        request.prior_action = prior_action
        request.chain = chain
        receipt_note(mod, "preflight")
    end
    return request
end

function M.specialized_owner(mod, request, component, extension, handler)
    return M.request_owner(mod, request, component, extension, handler) ~= nil
end

function M.watch_specialized(mod, request, predecessor)
    if not request then return false end
    local current = mod._specialized_weapon_request
    if current and current ~= request and not current.retired then
        if current ~= predecessor or current.predecessor or not current.recovery_ready then return false end
        request.predecessor = current
    end
    mod._specialized_weapon_request = request
    return true
end

function M.retire_specialized(mod, request)
    if not request then return end
    request.retired = true
    local current = mod._specialized_weapon_request
    if current == request then
        local previous = request.predecessor
        mod._specialized_weapon_request = previous and not previous.retired and previous or nil
        request.predecessor = nil
    elseif current and current.predecessor == request then
        current.predecessor = nil
    end
end

local function native_ammo_cost(action, charge)
    local settings, buff = action._action_settings, action._buff_extension
    local cost = settings.ammunition_usage
    if settings.use_charge then
        local low, high = settings.ammunition_usage_min, settings.ammunition_usage_max
        cost = valid_clock(low) and valid_clock(high) and valid_clock(charge)
            and math.round(math.lerp(low, high, charge)) or nil
    end
    if action._leadbelcher_shot or buff:has_keyword("no_ammo_consumption")
        or native_field146(action._critical_strike_component, "is_active") == true
        and buff:has_keyword("no_ammo_consumption_on_crits") then
        return 0, "native_free"
    end
    if not valid_clock(cost) then return nil, "no_ammo_cost_defined" end
    if buff:has_keyword("double_ammo_consumption") then cost = math.round(cost * 2) end
    if buff:has_keyword("reduced_ammo_consumption") then cost = math.round(cost / 3) end
    return cost, "native_ammo_path"
end

local function install_action_shoot_receipts(mod, api)
    -- This frame exists only during the call to ActionShoot.fixed_update. The
    -- consumer keeps scalars and a weak owner token across input frames.
    local active_frame
    local ammo_proc = require("scripts/settings/buff/buff_settings").proc_events.on_ammo_consumed

    local function charge_pending()
        local lifecycle = mod._ranged_lifecycle146
        return lifecycle and (lifecycle.pending or lifecycle.drain)
    end

    local function pending_request()
        local specialized = mod._specialized_weapon_request
        if specialized then return specialized, specialized.shot_request or specialized end
        local pending = mod._trigger49 and mod._trigger49.pending
        if pending and pending.native_request then return pending, pending.native_request end
        pending = charge_pending()
        if pending and pending.native_request then return pending, pending.native_request end
        pending = mod._fire_observation
        if pending then return pending, pending.native_request end
    end

    local function request_current(action, request)
        if not request or not (request.emitted or request.native_chain) or request.retired
            or not mod:is_enabled() or action._is_grenade_ability_weapon then return end
        local refs, unit = request.refs, action._player_unit
        -- Ignore callbacks from other players before consulting the local resolver.
        if unit ~= refs.player or action._weapon_extension ~= refs.extension then return end
        local player, current_unit, targeting, physics = api.context()
        if current_unit ~= unit or not player or not physics or not targeting then
            receipt_note(mod, "context"); return
        end
        local component, _, _, equipped, data, lane = M.request_owner(mod, request,
            refs.component, refs.extension, refs.handler, player, targeting, physics)
        if not component then return end
        if not native_action_owner(action, component, lane, refs.extension, data, equipped,
            player, targeting, physics, request.action)
            or native_field146(component, "current_action_name") ~= request.action
            or native_field146(component, "used_input") ~= request.native_input then
            receipt_note(mod, "action"); return
        end
        if native_field146(component, "action_context_id") ~= request.action_context then
            receipt_note(mod, "generation"); return
        end
        return component
    end

    local function bound_start(action, request, t, same_fixed)
        if not request or request.targeting_epoch ~= (mod._targeting_context_epoch18 or 0) then return end
        local component = request_current(action, request)
        if not component or not valid_clock(t) or t < request.fixed - .00001 or t > request.input_deadline
            or native_field146(component, "start_t") ~= t
            or (request.prior_start ~= -math.huge and t <= request.prior_start
                and not (same_fixed and t == request.prior_start)) then return end
        if request.chain and (native_field146(component, "previous_action_name") ~= request.prior_action
            or native_field146(component, "transition_type") ~= "chain") then return end
        receipt_note(mod, "acknowledged")
        return component
    end

    local function bind_charge_start(action, settings, t)
        local pending = charge_pending()
        local request = pending and pending.charge_request
        if not request or pending.charge_context143 or not pending.route or settings ~= pending.route.charge then return end
        local component = bound_start(action, request, t, pending.source ~= request.action)
        if component then
            pending.charge_context143 = request.action_context
            pending.charge_start143 = t
            pending.charge_component143 = component
        end
    end

    local function charge_successor(pending, action, settings, t)
        local root = pending and pending.charge_request
        local component = root and root.refs.component
        if not component or not pending.charge_context143 or pending.native_request
            or settings ~= pending.route.shot or not valid_clock(t) or t < pending.charge_start143
            or native_field146(component, "previous_action_name") ~= pending.route.charge_name
            or native_field146(component, "transition_type") ~= "chain" then return end
        local raw = native_field146(component, "used_input")
        local forced = raw == "NO_RAW_INPUT"
        local route = pending.route
        if forced then
            local charge = route.charge
            local running = charge.running_action_state_to_action_input
            local conditional = charge.conditional_state_to_action_input
            local finish = charge.finish_reason_to_action_input
            if not (running and running.fully_charged and running.fully_charged.input_name == route.release_key
                or conditional and conditional.action_end and conditional.action_end.input_name == route.release_key
                or finish and finish.stunned and finish.stunned.input_name == route.release_key) then return end
        elseif not pending.released or raw ~= route.release_raw or not valid_clock(pending.release_fixed25) then
            return
        end
        local release_time = forced and pending.charge_start143 or pending.release_fixed25
        local input = action._weapon_template.action_inputs[route.release_key]
        local buffer = input and input.buffer_time
        if not forced and not valid_clock(buffer) then return end
        local request = {refs = root.refs, slot = root.slot, weapon = root.weapon,
            clock_generation = root.clock_generation, simulation_generation = root.simulation_generation,
            targeting_epoch = root.targeting_epoch, prior_start = pending.charge_start143,
            action_context = math.index_wrapper(pending.charge_context143 + 1, NetworkConstants.action_context_id.max),
            native_input = raw, input_action = route.release_key, action = route.shot_name, fixed = release_time,
            input_deadline = forced and t or release_time + buffer + 2 * root.fixed_step,
            emitted = not forced, native_chain = forced,
            handoff = pending.physical_cancel and "charge_manual_handoff" or nil,
            draining = forced and "charge_native_release" or nil}
        local bound_component = bound_start(action, request, t, true)
        if bound_component then
            pending.native_request = request
            pending.native_forced = forced
            return pending, request, bound_component
        end
    end

    local function open_generation(action, request, t, kind, bound_component, same_fixed)
        if not request or request.generation then return end
        if not bound_component and not bound_start(action, request, t, same_fixed) then return end
        local generation = {kind = kind, started = t, context = request.action_context,
            targeting_epoch = mod._targeting_context_epoch18 or 0, ordinal = 0, emissions = {}}
        local minimum_hold = action._action_settings.minimum_hold_time
        if valid_clock(minimum_hold) then generation.minimum_hold_until = t + minimum_hold end
        request.generation = generation
        return generation
    end

    local function bind_plasma_charge(action, _, t)
        local request = mod._specialized_weapon_request
        if not request or not request.plasma_shot_name or request.plasma_root then return end
        local component = bound_start(action, request, t, request.prior_action ~= request.action)
        if component then request.plasma_root = {context = request.action_context, start = t} end
    end

    -- The root finish callback runs before ActionHandler clears the native
    -- action component. Only the exact registered root may record a terminal.
    local function finish_plasma_brace04(action,reason,data,t)
        local request=mod._specialized_weapon_request
        local root=request and request.plasma_root
        if not root or request.action~='action_charge' or root.terminal04 then return end
        local component=request_current(action,request)
        if not component or native_field146(component,'start_t')~=root.start then return end
        root.terminal04={reason=reason,time=t,new_kind=data and data.new_action_kind}
    end

    local forced_plasma_stop
    mod:hook("ActionHandler", "stop_action", function(func, handler, id, reason, data, t, ...)
        local request = mod._specialized_weapon_request
        local root = request and request.plasma_root
        if reason ~= "stunned" or id ~= "weapon_action" or not root or request.refs.native_handler ~= handler
            or native_field146(request.refs.component, "action_context_id") ~= root.context then
            return func(handler, id, reason, data, t, ...)
        end
        local prior = forced_plasma_stop
        forced_plasma_stop = {request = request, time = t}
        local ran, result = pcall(func, handler, id, reason, data, t, ...)
        forced_plasma_stop = prior
        if not ran then error(result, 0) end
        return result
    end)

    local function plasma_successor(action, settings, t)
        local parent = mod._specialized_weapon_request
        local root = parent and parent.plasma_root
        local component = parent and parent.refs.component
        if not root or not component or parent.shot_request and parent.shot_request.generation
            or action._weapon_template.actions[parent.plasma_shot_name] ~= settings
            or native_field146(component, "used_input") ~= "NO_RAW_INPUT"
            or native_field146(component, "previous_action_name") ~= parent.action then return end
        local stunned = forced_plasma_stop and forced_plasma_stop.request == parent and forced_plasma_stop.time == t
        if not stunned and parent.action ~= "action_charge_direct" then return end
        local request = {refs = parent.refs, slot = parent.slot, weapon = parent.weapon, chain = true,
            clock_generation = parent.clock_generation, simulation_generation = parent.simulation_generation,
            targeting_epoch = parent.targeting_epoch, prior_start = root.start, prior_action = parent.action,
            action_context = math.index_wrapper(root.context + 1, NetworkConstants.action_context_id.max),
            native_input = "NO_RAW_INPUT", input_action = parent.plasma_shot_key, action = parent.plasma_shot_name,
            fixed = root.start, input_deadline = t, native_chain = true,
            handoff = stunned and 'native_stun_release' or parent.handoff,
            route = stunned and "native_stun_release" or "native_direct_chain"}
        local bound_component = bound_start(action, request, t, true)
        if not bound_component then return end
        parent.shot_request = request
        return parent, request, bound_component
    end

    local function start(action, settings, t)
        local kind = settings and receipt_kinds[settings.kind]
        if not kind or native_field146(action._action_shoot_component, "num_shots_fired") ~= 0 then return end
        local pending, request, bound_component
        if settings.use_charge then
            pending, request, bound_component = plasma_successor(action, settings, t)
            if not request then pending, request, bound_component = charge_successor(charge_pending(), action, settings, t) end
        end
        if not request then pending, request = pending_request() end
        if not request then return end
        local same_fixed = request.chain or pending.ads_root143 and request.action ~= pending.before_action146
        open_generation(action, request, t, kind, bound_component, same_fixed)
    end

    local function match_generation(action, request, include_terminal)
        local generation = request and request.generation
        if not generation or generation.terminal and not include_terminal or generation.retired
            or generation.targeting_epoch ~= (mod._targeting_context_epoch18 or 0) then return end
        local component = request_current(action, request)
        if component and native_field146(component, "start_t") == generation.started then
            return generation, request
        end
    end

    local function current(action, include_terminal)
        local _, request = pending_request()
        local generation, matched = match_generation(action, request, include_terminal)
        if generation then return generation, matched end
        if request and request.predecessor then
            return match_generation(action, request.predecessor, include_terminal)
        end
    end

    local function record_finish(action, reason, _, t)
        local g = current(action, true)
        if g and not g.action_terminal then
            g.action_terminal = {kind = "action_finish", reason = reason, time = t, ordinal = g.ordinal}
            g.terminal = g.terminal or g.action_terminal
            receipt_note(mod, "terminal")
        end
    end

    local function cast_start(kind, func, action, settings, t, ...)
        local request = mod._specialized_weapon_request
        local g = request and open_generation(action, request, t, kind, nil, request.chain)
        if not g then return func(action, settings, t, ...) end
        g.charge_before = native_field146(action._action_module_charge_component or action._charge_component, "charge_level")
        local function complete(...)
            if kind == "warp_blast" then g.local_cast_at = t end
            if kind == "warp_channel" then g.channel_started_at = t end
            g.charge_after_start = native_field146(action._action_module_charge_component or action._charge_component,
                "charge_level")
            return ...
        end
        return complete(func(action, settings, t, ...))
    end

    mod:hook("ActionSpawnProjectile", "start", function(func, action, settings, t, ...)
        return cast_start("warp_projectile", func, action, settings, t, ...)
    end)
    mod:hook("ActionExplosion", "start", function(func, action, settings, t, ...)
        return cast_start("warp_blast", func, action, settings, t, ...)
    end)
    mod:hook("ActionChainLightning", "start", function(func, action, settings, t, ...)
        return cast_start("warp_channel", func, action, settings, t, ...)
    end)
    mod:hook_safe("ActionSpawnProjectile", "_pay_for_projectile", function(action, t)
        local g = current(action)
        if g and g.kind == "warp_projectile" and not g.projectile_payment_at then
            g.projectile_payment_at = t
        end
    end)
    mod:hook_safe("ActionSpawnProjectile", "_fire_projectile", function(action, t)
        local g = current(action)
        if g and g.kind == "warp_projectile" and action._is_server then
            g.projectile_dispatch_at = g.projectile_dispatch_at or t
        end
    end)
    mod:hook("ActionSpawnProjectile", "fixed_update", function(func, action, dt, t, time_in_action, ...)
        local g = current(action)
        if not g or g.kind ~= "warp_projectile" or g.projectile_local_release_at then
            return func(action, dt, t, time_in_action, ...)
        end
        local status = action._shooting_status_component
        local before = native_field146(status, "num_shots")
        local function complete(...)
            local after = native_field146(status, "num_shots")
            if g.projectile_payment_at == t and valid_clock(before) and after == before + 1 then
                g.projectile_local_release_at = t
            end
            return ...
        end
        return complete(func(action, dt, t, time_in_action, ...))
    end)
    mod:hook_safe("ActionExplosion", "_explode", function(action)
        local g = current(action)
        if g and g.kind == "warp_blast" and action._is_server then g.server_effect_at = g.started end
    end)
    mod:hook_safe("ActionChainLightning", "fixed_update", function(action, _, t)
        local g = current(action)
        if g and g.kind == "warp_channel" then g.channel_last_fixed = t end
    end)
    local function observe_warp_payment(func, action, t, charge, ...)
        local g = current(action)
        if not g or (g.kind ~= "warp_projectile" and g.kind ~= "warp_blast" and g.kind ~= "warp_channel")
            or g.warp_payment_at or not action._weapon_extension:charge_template() then
            return func(action, t, charge, ...)
        end
        local before = native_field146(action._warp_charge_component, "current_percentage")
        local function complete(...)
            local after = native_field146(action._warp_charge_component, "current_percentage")
            g.warp_payment_at = t
            g.warp_before, g.warp_after = before, after
            g.paid_charge_level = charge
            return ...
        end
        return complete(func(action, t, charge, ...))
    end
    -- These concrete actions copied ActionWeaponBase's payment method before
    -- DMF installed the previous base-only hook. Observe the actual call sites.
    for _,class in ipairs({"ActionSpawnProjectile", "ActionExplosion", "ActionChainLightning"}) do
        mod:hook(class, "_pay_warp_charge_cost_immediate", observe_warp_payment)
    end
    mod:hook_safe("ActionSpawnProjectile", "finish", record_finish)
    mod:hook_safe("ActionExplosion", "finish", record_finish)
    mod:hook_safe("ActionChainLightning", "finish", record_finish)

    mod:hook_safe("ActionVentOverheat", "start", function(action, settings, t)
        local request = mod._specialized_weapon_request
        if not request or not request.vent_goal or settings.kind ~= "vent_overheat" then return end
        local g = open_generation(action, request, t, "plasma_vent", nil, request.chain)
        if g then
            local slot = action._inventory_slot_component
            g.vent_start_heat = native_field146(slot, "overheat_current_percentage")
            g.vent_last_heat = g.vent_start_heat
            g.vent_remove_at = native_field146(slot, "overheat_remove_at_t")
        end
    end)
    mod:hook_safe("ActionVentOverheat", "fixed_update", function(action)
        local g, request = current(action)
        if not g or g.kind ~= "plasma_vent" then return end
        local slot = action._inventory_slot_component
        local heat = native_field146(slot, "overheat_current_percentage")
        local remove_at = native_field146(slot, "overheat_remove_at_t")
        if not valid_clock(heat) or not valid_clock(remove_at) then return end
        if valid_clock(g.vent_remove_at) and valid_clock(g.vent_last_heat)
            and remove_at > g.vent_remove_at and heat < g.vent_last_heat then
            g.vent_ticks = (g.vent_ticks or 0) + 1
            g.vent_removed_heat = (g.vent_removed_heat or 0) + g.vent_last_heat - heat
            if heat <= request.vent_goal then g.vent_goal_reached = true end
        end
        g.vent_last_heat, g.vent_remove_at = heat, remove_at
    end)
    mod:hook_safe("ActionVentOverheat", "finish", record_finish)

    local function before_fixed(action, t, frame)
        local generation, request = current(action)
        if not generation or not valid_clock(t) or not valid_clock(frame)
            or t < generation.started or generation.last_frame and frame <= generation.last_frame then return end
        local component = action._action_shoot_component
        local state = native_field146(component, "fire_state")
        if state == "shot" then
            generation.terminal = {kind = "fire_state", time = t, ordinal = generation.ordinal}
            return
        end
        if state == "waiting_to_shoot" then
            local due = native_field146(component, "fire_at_time")
            if not valid_clock(due) or t < due then return end
        elseif state ~= "prepare_shooting" and state ~= "prepare_simultaneous_shot"
            and state ~= "start_shooting" and state ~= "shooting" then return end
        local index = native_field146(component, "current_fire_config")
        local configs = action:_fire_configurations()
        local config = index and configs and configs[index]
        generation.last_frame = frame
        receipt_note(mod, "observer_frame")
        return {action = action, generation = generation, request = request,
            frame = frame, time = t, config = config, index = index,
            special_configuration = configs ~= nil and configs == action._fire_special_configurations,
            special = native_field146(action._inventory_slot_component, "special_active"),
            alternate = native_field146(action._alternate_fire_component, "is_active")}
    end

    local function finish_fixed(sample)
        local action, g, request = sample.action, sample.generation, sample.request
        local component = action._action_shoot_component
        -- Native sets the flag after the concrete _shoot call. The other
        -- native path that sets it is resimulation, excluded at frame entry.
        local dispatched = action._has_shot_this_frame == true
            and native_field146(component, "fire_last_t") == sample.time
        if dispatched and sample.config and (g.kind ~= "pellets" or sample.pellets_processed) then
            local config = sample.config
            g.ordinal = g.ordinal + 1
            receipt_note(mod, "emission")
            local origin = request.handoff and "native_handoff"
                or request.draining and "owned_native_drain" or "owned"
            local debit = sample.debit
            if origin ~= "native_handoff" then
                g.owned_count = (g.owned_count or 0) + 1
                if debit ~= nil then
                    g.owned_debit = (g.owned_debit or 0) + debit
                    g.owned_payments = (g.owned_payments or 0) + 1
                end
                if sample.native_stat then g.owned_stats = (g.owned_stats or 0) + 1 end
            end
            local receipt = {
                kind = g.kind, ordinal = g.ordinal, origin = origin, action = request.action,
                template = request.weapon, slot = request.slot, start = g.started, context = g.context,
                raw_input = request.native_input, frame = sample.frame, time = sample.time,
                configuration_index = sample.index, hand = config.reference_attachment_id,
                ammo_pool = config.ammo_pool_index, alternate = sample.alternate, special = sample.special,
                special_configuration = sample.special_configuration,
                clip_before = sample.clip_before, clip_after = sample.clip_after,
                reserve_before = sample.reserve_before, reserve_after = sample.reserve_after,
                ammo_cost = sample.ammo_cost, ammo_path = sample.ammo_path, ammo_debit = debit,
                native_reported_ammo = sample.reported_ammo, native_saved_ammo = sample.saved_ammo,
                warp_before = sample.warp_before, warp_after = sample.warp_after,
                heat_before = sample.heat_before, heat_after = sample.heat_after, charge_level = sample.charge_level,
                shot_concluded = sample.concluded, native_stat = sample.native_stat,
                pellets = sample.pellets, target_pellets = sample.target_pellets,
                local_pellet_damage = sample.local_pellet_damage,
            }
            local physical = request.physical_admission
            if physical and physical.fixed == sample.time then receipt.physical_admission = physical end
            if #g.emissions < MAX_PENDING_EMISSIONS then
                g.emissions[#g.emissions + 1] = receipt
            else
                g.delivery_gap = true
            end
            local core = type(get_mod) == "function" and get_mod("SmartCombatCore")
            local reports = core and core._weapon_missions21
            if reports and reports.observe_native_emission then
                pcall(reports.observe_native_emission, reports, action, receipt)
            end
        elseif dispatched and not sample.config then
            g.delivery_gap = true
        end
        if native_field146(component, "fire_state") == "shot" then
            g.terminal = {kind = "fire_state", time = sample.time, ordinal = g.ordinal}
        end
    end

    mod:hook_safe("ActionChargeAmmo", "start", bind_charge_start)
    mod:hook_safe("ActionOverloadCharge", "start", bind_plasma_charge)
    mod:hook_safe("ActionOverloadCharge", "finish", finish_plasma_brace04)
    mod:hook_safe("ActionShoot", "start", start)
    -- Projectile inherits a COPY of start; the other concrete classes call
    -- the live ActionShoot table explicitly in their start overrides.
    mod:hook_safe("ActionShootProjectile", "start", start)
    local function observe_fixed(func, action, dt, t, time_in_action, frame, ...)
        -- If a derived callback delegates into the same observed base frame,
        -- do not open a second receipt or swallow any native call.
        if active_frame and active_frame.action==action and active_frame.frame==frame then
            receipt_note(mod, "duplicate_frame")
            return func(action, dt, t, time_in_action, frame, ...)
        end
        local _, request = pending_request()
        if not request then
            return func(action, dt, t, time_in_action, frame, ...)
        end
        local ok, sample = pcall(before_fixed, action, t, frame)
        if not ok and request.generation then request.generation.retired = true end
        if not ok or not sample then return func(action, dt, t, time_in_action, frame, ...) end
        local previous = active_frame
        active_frame = sample
        local result = pack6(pcall(func, action, dt, t, time_in_action, frame, ...))
        active_frame = previous
        if not result[1] then error(result[2], 0) end
        local observed = pcall(finish_fixed, sample)
        if not observed then sample.generation.delivery_gap = true end
        return unpack6(result,2,result.n)
    end
    -- Native class.lua copies methods into derived class tables at construction.
    -- Hitscan, pellets and projectile dispatch that copied fixed_update. The
    -- two flame overrides explicitly call ActionShoot's live fixed_update, so
    -- the base hook already observes them. All routes share this single frame.
    for _,class in ipairs({"ActionShoot", "ActionShootHitScan", "ActionShootPellets", "ActionShootProjectile"}) do
        mod:hook(class, "fixed_update", observe_fixed)
    end

    local function before_spend(sample, action, cfg, charge)
        sample.charge_level = charge
        sample.ammo_cost, sample.ammo_path = native_ammo_cost(action, charge)
        sample.clip_before = action:_current_ammo(cfg)
        sample.reserve_before = action:_current_ammunition_reserve()
        sample.heat_before = native_field146(action._inventory_slot_component, "overheat_current_percentage")
        if action._weapon_extension:charge_template() then
            sample.warp_before = native_field146(action._warp_charge_component, "current_percentage")
        end
    end
    local function after_spend(sample, action, cfg, ...)
        sample.observing_spend = false
        local ok, clip = pcall(action._current_ammo, action, cfg)
        local reserve_ok, reserve = pcall(action._current_ammunition_reserve, action)
        sample.clip_after = ok and clip or nil
        sample.reserve_after = reserve_ok and reserve or nil
        if (sample.reported_ammo ~= nil or sample.ammo_cost ~= nil) and valid_clock(sample.clip_before)
            and valid_clock(sample.clip_after) and sample.clip_after <= sample.clip_before then
            sample.debit = sample.clip_before - sample.clip_after
        end
        return ...
    end
    local function observe_spend(func, action, dt, t, charge, cfg, ...)
        local sample = active_frame
        if not sample or sample.action ~= action or sample.time ~= t or sample.config ~= cfg
            or sample.observing_spend or not cfg or not pcall(before_spend, sample, action, cfg, charge) then
            return func(action, dt, t, charge, cfg, ...)
        end
        sample.observing_spend = true
        local result=pack6(pcall(func,action,dt,t,charge,cfg,...))
        sample.observing_spend=false
        if not result[1] then error(result[2],0) end
        if not pcall(after_spend,sample,action,cfg) then sample.generation.delivery_gap=true end
        return unpack6(result,2,result.n)
    end
    local shoot_classes={"ActionShoot", "ActionShootHitScan", "ActionShootPellets", "ActionShootProjectile",
        "ActionShootFlamerGas", "ActionShootFlamerGasBurst"}
    for _,class in ipairs(shoot_classes) do
        mod:hook(class, "_spend_ammunition", observe_spend)
    end
    mod:hook_safe("BuffExtensionBase", "add_proc_event", function(extension, event, params)
        local sample = active_frame
        if not sample or not sample.observing_spend or extension ~= sample.action._buff_extension
            or event ~= ammo_proc or not params or params.t ~= sample.time then return end
        if valid_clock(params.ammo_usage) then sample.reported_ammo = params.ammo_usage end
        if sample.ammo_path=="native_free" and params.ammo_usage==0 and valid_clock(params.saved_ammo) then
            sample.saved_ammo = params.saved_ammo
        end
    end)
    local function observe_conclusion(action, cfg)
        local sample = active_frame
        if not sample or sample.action ~= action or sample.config ~= cfg then return end
        sample.concluded = true
        sample.native_stat = action._shot_result and action._shot_result.data_valid == true or false
        if sample.heat_before ~= nil then
            sample.heat_after = native_field146(action._inventory_slot_component, "overheat_current_percentage")
        end
        if sample.warp_before ~= nil then
            sample.warp_after = native_field146(action._warp_charge_component, "current_percentage")
        end
    end
    for _,class in ipairs(shoot_classes) do
        mod:hook_safe(class, "_handle_shot_concluded_stats", observe_conclusion)
    end
    -- Hitscan and both flame finish overrides call the base; pellets and
    -- projectile retain the copied implementation. Pellet correction calls
    -- super; the other concrete classes retain the copied correction method.
    for _,class in ipairs({"ActionShoot", "ActionShootPellets", "ActionShootProjectile"}) do
        mod:hook_safe(class, "finish", record_finish)
    end
    local function observe_correction(action)
        local g = current(action,true)
        if g then g.retired = true end
    end
    for _,class in ipairs({"ActionShoot", "ActionShootHitScan", "ActionShootProjectile", "ActionShootFlamerGas", "ActionShootFlamerGasBurst"}) do
        mod:hook_safe(class, "server_correction_occurred", observe_correction)
    end

    return function(action, _, t, cfg)
        local sample = active_frame
        if not sample or sample.action ~= action or sample.time ~= t or sample.config ~= cfg
            or sample.generation.kind ~= "pellets" or sample.pellets_processed then return end
        sample.pellets_processed = true
        local shell = sample.special and cfg.shotshell_special or cfg.shotshell
        sample.pellets = shell and shell.num_pellets
        local pending = pending_request()
        local target = pending and (pending.target or pending.target_unit)
        sample.target_pellets = target and action._num_hits_per_unit and action._num_hits_per_unit[target] or nil
        sample.local_pellet_damage = target and action._damage_per_unit and action._damage_per_unit[target] or nil
    end
end

function M.install(mod,api)
    local dot=M.new_dot_guard146(M.native_dot_snapshot146)
    mod._dot_guard146=dot
    local broker,fallback_registered,next_bind
    local function shared_report(e)
        if not mod:is_enabled() or e.source~='dot' then return end
        local player=mod._cached_player
        if player and e.attacker==player.player_unit then
            dot:observe(e.attack_type,e.profile,e.result,e.victim,e.attacker,e.damage,api.now(),e.profile_ref)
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
                    data.attack_result,data.attacked_unit,data.attacking_unit,data.damage,api.now(),profile)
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

    local observe_pellets = install_action_shoot_receipts(mod, api)
    local function current_observation(action)
        local p=mod._fire_observation
        if not p or not action or action._player_unit~=p.player_unit then return end
        local player,unit,targeting,physics=api.context()
        if not player or not targeting or not physics or unit~=p.player_unit
            or p.epoch~=(mod._targeting_context_epoch18 or 0) or mod._fire_observation~=p then return end
        local weapon=ScriptUnit.has_extension(unit,'weapon_system')
        local read,_,slot,equipped,data,lane=M.native_weapon_owner(mod,unit,
            action._weapon_action_component,weapon,nil,player,targeting,physics)
        if not read or slot~=p.slot or native_field146(read,'template_name')~=p.template_name
            or native_field146(read,'current_action_name')~=p.action_name
            or not native_action_owner(action,read,lane,weapon,data,equipped,player,targeting,physics,p.action_name) then return end
        if p.native_request and not M.request_owner(mod,p.native_request,read,weapon,
            p.native_request.refs.handler,player,targeting,physics) then return end
        return p,read
    end
    local function observe_preparation(self)
        local p,wa=current_observation(self)
        if not p then return end
        local ok,rate=pcall(self._fire_rate_settings,self)
        local special=self._inventory_slot_component and self._inventory_slot_component.special_active
        p.live_mode=M.observed_mode18(M.describe(M.effective_action(self._action_settings,special),ok and rate or nil))
        p.native_context=native_field146(wa,'action_context_id')
        p.native_start=native_field146(wa,'start_t')
        p.native_action_settings=self._action_settings
    end
    for _,class in ipairs({'ActionShoot','ActionShootHitScan','ActionShootProjectile','ActionShootFlamerGas','ActionShootFlamerGasBurst'}) do
        mod:hook_safe(class,'_prepare_shooting',observe_preparation)
    end
    mod:hook_safe('ActionShootPellets','_process_hits',function(self,power,t,cfg)
        local compat=get_mod('DT13Compat')
        if not compat or type(compat.pellet_completion6)~='function' then return end
        local ok,validated=pcall(compat.pellet_completion6,self,power,t,cfg)
        if not ok or not validated then return end
        observe_pellets(self,power,t,validated)
        local p,wa=current_observation(self)
        if not p or p.objective or not p.mode or not p.mode.pellet_action
            or p.native_context==nil or p.native_context~=native_field146(wa,'action_context_id')
            or p.native_start~=native_field146(wa,'start_t') then return end
        if type(self._damage_per_unit)~='table' or type(self._num_hits_per_unit)~='table'
            or not p.target_unit then return end
        local damage=self._damage_per_unit[p.target_unit]
        local hits=self._num_hits_per_unit[p.target_unit]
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
