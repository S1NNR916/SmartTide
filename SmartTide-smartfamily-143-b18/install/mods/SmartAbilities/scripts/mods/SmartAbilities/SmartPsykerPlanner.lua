-- Native-data Psyker planning. Read-only; the existing coordinator owns all inputs.
-- No inferred talent names, guaranteed crits, resource writes or camera hooks.
local M = {}
local function finite(x) return type(x)=='number' and x==x and x>-math.huge and x<math.huge end
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
local function stat(s,k,default)
    local v=s and s[k]
    return finite(v) and v or default
end
local function safe(obj,key,...)
    if not obj or type(obj[key])~='function' then return nil end
    local ok,v=pcall(obj[key],obj,...)
    return ok and v or nil
end
local function scale(action,stats,weapon)
    local value,n=0,0
    for _,key in ipairs(action.time_scale_stat_buffs or {}) do
        local v=stats[key]
        if finite(v) then value=value+v;n=n+1 end
    end
    local handling=action.weapon_handling_template and safe(weapon,'_weapon_tweak_template','weapon_handling',action.weapon_handling_template)
    local base=type(handling)=='table' and handling.time_scale or 1
    if not finite(base) or base<=0 then base=1 end
    return base*(n>0 and math.max(.25,value-(n-1)) or 1)
end
-- Matches WarpCharge.increase_immediate / increase_over_time separately.
function M.cost(ct,stats,immediate)
    if type(ct)~='table' or type(stats)~='table' then return nil end
    local base=ct.warp_charge_percent
    if not finite(base) or base<0 then return nil end
    local mult=stat(stats,'warp_charge_amount',1)
        *stat(stats,immediate and 'warp_charge_immediate_amount' or 'warp_charge_over_time_amount',1)
    if ct.psyker_smite then
        mult=mult*stat(stats,'psyker_smite_cost_multiplier',1)
        if immediate then mult=mult*stat(stats,'warp_charge_amount_smite',1) end
    end
    if mult<0 then return nil end
    if immediate then return base*mult end
    local duration=ct.charge_duration
    if not finite(duration) or duration<=0 then return nil end
    return base*mult/duration,stat(ct,'full_charge_warp_charge_percent',0)*mult,
        stat(ct,'start_warp_charge_percent',0)*mult
end
-- Module-level static iteration keys: avoid allocating short mode arrays in the
-- per-frame planner. Do not mutate these tables at runtime.
local ASSAIL_MODES={'assail_rapid','assail_aimed'}
local SMITE_MODES={'smite_light','smite_heavy'}
local function charge(weapon,action,templates)
    local ct=safe(weapon,'_weapon_tweak_template','charge',action.charge_template)
    return type(ct)=='table' and ct or templates and templates[action.charge_template]
end
function M.build(c)
    if not c or type(c.stats)~='table' or not c.templates then return nil end
    local model={source='native-runtime',stats=c.stats,damage=c.damage,
        chain_los=c.chain_los,health=c.health,chain=c.chain,
        peril_state=c.peril_state,assail_cleave=c.assail_cleave,
        current_action_name=c.current_action_name,charge_level=c.charge_level}
    local knives=c.templates.psyker_throwing_knives
    for _,mode in ipairs(ASSAIL_MODES) do
        local aimed=mode=='assail_aimed'
        local actions=knives and knives.actions
        local a=actions and actions[aimed and 'action_rapid_zoomed' or 'action_rapid_right']
        if a then
            local p=a.projectile_template
            if type(a.projectile_template_func)=='function' then
                local ok,v=pcall(a.projectile_template_func,c.unit,a)
                if ok then p=v else p=nil end
            end
            local ct=charge(c.weapon,a,c.charges)
            local cost=M.cost(ct,c.stats,true)
            local targeting=a.smart_targeting_template
            local precision=targeting and targeting.precision_target
            local range=precision and precision.max_range
            local link=a.allowed_chain_actions and a.allowed_chain_actions[aimed and 'zoom_shoot' or 'shoot']
            local cadence=link and link.chain_time or a.total_time
            local other=not aimed and actions.action_rapid_left
            local next_link=other and other.allowed_chain_actions and other.allowed_chain_actions.shoot
            if next_link and finite(next_link.chain_time) then
                cadence=math.max(cadence,next_link.chain_time)
            end
            local zoom=aimed and actions.action_zoom
            local zoom_link=zoom and zoom.allowed_chain_actions.zoom_shoot
            local flight=p and p.locomotion_template
            local guidance=flight and flight.integrator_parameters.true_flight_template
            local speed=flight and flight.spawn_projectile_parameters.initial_speed
            if p and p.damage and p.damage.impact and finite(cost) and finite(cadence) and cadence>0 then
                local action_scale=scale(a,c.stats,c.weapon)
                model[mode]={action=a,profile=p.damage.impact.damage_profile,
                    damage_type=p.damage.impact.damage_type or 'warp',projectile=p,
                    cost=cost,cadence=cadence/action_scale,
                    startup=(a.fire_time or .25)/action_scale,
                    equip=actions.action_wield.total_time or 0,
                    zoom=zoom_link and zoom_link.chain_time/scale(zoom,c.stats,c.weapon) or 0,
                    recovery=a.total_time/action_scale,
                    speed=speed,search_radius=guidance and guidance.broadphase_radius,
                    owner_search_range=guidance and guidance.distance_to_owner_requirement,
                    range=finite(range) and range or (aimed and 40 or 22),
                    min_range=precision and precision.min_range or 1}
            end
        end
    end
    local brain=c.templates.psyker_smite
    local a=brain and brain.actions and brain.actions.action_charge_target_sticky
    local fire=brain and brain.actions and brain.actions.action_use_power
    if a and fire then
        local current=brain.actions[c.current_action_name]
        local active=current and current.kind=='smite_targeting' and current or a
        local ct=charge(c.weapon,active,c.charges)
        local rate=M.cost(ct,c.stats,false)
        local fire_cost=M.cost(charge(c.weapon,fire,c.charges),c.stats,true)
        local speed=stat(c.stats,'smite_attack_speed',1)
        local precharged=c.current_action_name=='action_charge_target' or c.current_action_name=='action_charge_target_lock_on'
        local duration=(active.charge_time or 3)/math.max(.01,speed)*stat(c.stats,'charge_up_time',1)
        local charging=precharged or c.current_action_name=='action_charge_target_sticky'
        local remaining=charging and finite(c.charge_level) and duration*(1-clamp(c.charge_level,0,1)) or duration
        if finite(rate) and finite(fire_cost) and finite(duration) and duration>0 then
            model.brain={action=a,profile=fire.damage_profile,damage_type=fire.damage_type,
                duration=duration,startup=(fire.fire_time or 0)/math.max(.01,speed),
                cost=rate*remaining+fire_cost,rate=rate,fire_cost=fire_cost,remaining=remaining}
        end
    end
    local smite=c.templates.psyker_chain_lightning
    for _,mode in ipairs(SMITE_MODES) do
        local heavy=mode=='smite_heavy'
        local a=smite and smite.actions and smite.actions[heavy and 'action_spread_charged' or 'action_spread']
        local ca=smite and smite.actions and smite.actions.action_charge
        if a and a.chain_settings and a.chain_settings_targeting then
            local ct=charge(c.weapon,a,c.charges)
            local rate,full,start=M.cost(ct,c.stats,false)
            local setup=heavy and ca and charge(c.weapon,ca,c.charges)
            local duration=heavy and setup and setup.charge_duration or 0
            local setup_rate=setup and M.cost(setup,c.stats,false) or 0
            if finite(rate) and finite(duration) and finite(setup_rate) then
                model[mode]={action=a,chain=a.chain_settings,targeting=a.chain_settings_targeting,
                    rate=rate,full_rate=full,start_cost=start,
                    duration=duration*stat(c.stats,'charge_up_time',1),
                    cost=setup_rate*duration*stat(c.stats,'charge_up_time',1),heavy=heavy,
                    charge_duration=ct.charge_duration*stat(c.stats,'charge_up_time',1),
                    charge_on_start=ct.charge_on_action_start==true,
                    setup_rate=setup_rate}
            end
        end
    end
    return model
end
local function legal(e,s)
    return e and e.alive~=false and e.engaged~=false and e.visible==true
        and not e.forbidden and not e.daemonhost_dormant
        and e.boss_shield_state~='shielded' and e.boss_shield_state~='invulnerable'
        and e.boss_shield_state~='unknown' and finite(e.dot)
        and e.dot>=math.max(.965,tonumber(s.smart_g_fov_dot) or -1)
end
local function threat(e)
    return 1+(e.special and 4 or 0)+(e.elite and 2 or 0)
        +(e.sniper and 3 or 0)+(e.crusher and 2 or 0)+(e.monster and 2 or 0)
end
local function damage(model,mode,e)
    if type(model.damage)~='function' then return nil end
    local ok,d=pcall(model.damage,mode,e)
    if not ok then model.last_damage_error=tostring(d):sub(1,180) end
    return ok and finite(d) and d>0 and d or nil
end
function M.assail_capacity(s,mode,pool)
    if not mode or not pool or not finite(pool.charges) or not finite(s.peril)
        or s.peril<0 or s.peril>=1 or s.psyker.peril_state=='exploding' then return 0 end
    -- Native WarpCharge may enter the final pre-overload state at the cap.
    -- Budget the live effective cost and leave room below the cap even with
    -- temporary overload protection. A fresh dispatch re-reads both values.
    if mode.cost==0 then return math.floor(pool.charges) end
    return math.max(0,math.min(math.floor(pool.charges),math.floor((1-1e-6-s.peril)/mode.cost)))
end
local ASSAIL_SECONDARY_PROBES=8
local ASSAIL_NEIGHBOUR_LIMIT=4
local function assail_neighbours(s,model,first,stop)
    local snapshot=s.assail_neighbours
    if not snapshot or snapshot.enemies~=s.enemies or snapshot.model~=model then
        snapshot={enemies=s.enemies,model=model,shortlists={},size=0}
        s.assail_neighbours=snapshot
    end
    local shortlist=snapshot.shortlists[first.unit]
    if shortlist then return shortlist end
    shortlist={}
    local radius=0
    for _,strategy in ipairs(ASSAIL_MODES) do
        local mode=model[strategy]
        if mode and finite(mode.search_radius) then radius=math.max(radius,mode.search_radius) end
    end
    local radius_sq=radius*radius
    for _,other in ipairs(s.enemies or {}) do
        if stop() then return shortlist end -- do not cache an incomplete neighbour snapshot
        if other.unit and other.unit~=first.unit and legal(other,s) and not other.controlled
            and finite(other.x) and finite(other.y) and finite(other.z) then
            local dx,dy,dz=other.x-first.x,other.y-first.y,other.z-first.z
            local squared=dx*dx+dy*dy+dz*dz
            if squared<=radius_sq then
                local position=#shortlist+1
                while position>1 and squared<shortlist[position-1].distance_squared do position=position-1 end
                if position<=ASSAIL_NEIGHBOUR_LIMIT then
                    if #shortlist==ASSAIL_NEIGHBOUR_LIMIT then shortlist[ASSAIL_NEIGHBOUR_LIMIT]=nil end
                    table.insert(shortlist,position,{enemy=other,distance_squared=squared})
                end
            end
        end
    end
    if snapshot.size<2*ASSAIL_SECONDARY_PROBES then
        snapshot.shortlists[first.unit]=shortlist
        snapshot.size=snapshot.size+1
    end
    return shortlist
end
local function assail_secondary(s,model,mode,first,budget,stop)
    if stop() or not model.assail_cleave or not finite(mode.search_radius) or mode.search_radius<=0
        or not model.chain_los or not model.assail_cleave(mode,first) then return nil,nil,0 end
    local radius_sq=mode.search_radius*mode.search_radius
    local probes=0
    for _,candidate in ipairs(assail_neighbours(s,model,first,stop)) do
        if stop() or probes>=budget or candidate.distance_squared>radius_sq then break end
        local other=candidate.enemy
        local in_owner_range=not finite(mode.owner_search_range)
            or finite(other.distance) and other.distance<=mode.owner_search_range
        if in_owner_range and finite(other.health) and other.health>0 then
            probes=probes+1
            if model.chain_los(first,other) then
                local follow=damage(model,mode,other)
                if follow then return other,math.min(1,follow/other.health),probes end
            end
        end
    end
    return nil,nil,probes
end
local function assail_plan(s,strategy,preferred,last_shard,following,max_available,stop)
    local model=s and s.psyker
    local mode=model and model[strategy]
    local pool=s and s.abilities and s.abilities.psyker_throwing_knives
    local available=M.assail_capacity(s,mode,pool)
    if max_available~=nil then
        if not finite(max_available) or max_available<0 or max_available~=math.floor(max_available) then return nil end
        available=math.min(available,max_available)
    end
    if available<1 or type(s.tti)~='number' then return nil end
    local equipped=s.weapon_slot=='slot_grenade_ability'
    local startup=mode.startup+(equipped and 0 or mode.equip or 0)
        +(following and 0 or mode.zoom or 0)
    local window=math.min(5,s.tti-.18)
    if startup>window then return nil end
    local possible=math.min(available,1+math.floor((window-startup)/mode.cadence))
    local best,score,detail
    local secondary_checks,secondary_budget=0,ASSAIL_SECONDARY_PROBES
    for _,e in ipairs(s.enemies or {}) do
        if not preferred and stop() then break end
        if legal(e,s) and not e.controlled and finite(e.distance)
            and e.distance>=math.max(2.8,mode.min_range or 1) and e.distance<=mode.range
            and (preferred==nil or preferred==e.unit) then
            local d=damage(model,mode,e)
            local hp=e.health
            if d and finite(hp) and hp>0 then
                local needed=math.ceil(hp/d-1e-9)
                local first_value=math.min(1,d/hp)
                local priority=e.special or e.sniper or (e.elite and e.ranged)
                local secondary,secondary_value
                if not stop() and first_value>=.35 and secondary_checks<ASSAIL_SECONDARY_PROBES and secondary_budget>0
                    and e.unit and finite(e.x) and finite(e.y) and finite(e.z) then
                    secondary_checks=secondary_checks+1
                    local probes
                    secondary,secondary_value,probes=assail_secondary(s,model,mode,e,secondary_budget,stop)
                    secondary_budget=secondary_budget-probes
                end
                local group_value=secondary_value and .5*secondary_value or 0
                local can_spend_last=not last_shard or (priority and needed==1
                    or group_value>=.35 and first_value+group_value>=1.15)
                local completion=math.min(1,possible/needed)
                local flight=finite(mode.speed) and mode.speed>0 and e.distance/mode.speed or 0
                local seconds=startup+math.max(0,needed-1)*mode.cadence+flight
                local exchange=startup+flight+(mode.recovery or mode.cadence)-mode.startup
                if not equipped then exchange=exchange+(s.weapon_return_time or 0) end
                local pressured=finite(pool.max_charges) and pool.charges>=pool.max_charges
                    and finite(pool.regen_per_second) and pool.regen_per_second>0
                local v=(threat(e)*first_value*completion+group_value*(secondary and threat(secondary) or 1))
                    /(math.max(mode.cadence,exchange)+mode.cost*3)
                if needed<=possible then v=v+threat(e)/(1+seconds) end
                local useful=priority and first_value>=.35 or group_value>0
                    or first_value>=.8 and (pressured or e.elite)
                local alternative=s.assail_ranged_alternative
                if group_value==0 and alternative and alternative.unit==e.unit
                    and finite(alternative.damage) and alternative.damage>0
                    and finite(alternative.interval) and alternative.interval>0 then
                    local rounds=math.ceil(hp/alternative.damage-1e-9)
                    if rounds<=alternative.rounds and rounds*alternative.interval<=seconds then useful=false end
                end
                local melee=s.assail_melee_alternative
                if group_value==0 and melee and melee.unit==e.unit and melee.health==hp
                    and melee.time<=seconds then useful=false end
                if useful and can_spend_last and (not score or v>score) then
                    best,score=e,v
                    detail={damage=d,shards=needed,available=possible,cost=mode.cost,
                        time_to_kill=seconds,additional_value=group_value,source='native-noncrit-estimate'}
                end
            end
        end
    end
    return best,score,detail
end
function M.assail(s,strategy,preferred,last_shard,following,max_available)
    local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
    local api=core and core.smart_api
    local stop,finish
    if api and api.begin_family_optional then stop,finish=api:begin_family_optional('SmartAbilities.Assail',.003) end
    stop=stop or function() return true end
    local ok,best,score,detail=pcall(assail_plan,s,strategy,preferred,last_shard,following,max_available,stop)
    local valid=finish and finish()
    if not ok then error(best,0) end
    if valid==false then return nil end
    return best,score,detail
end
-- Replan only BETWEEN acknowledged shards. Resource/damage values are the
-- same live native model as initial selection; no promised future kills.
function M.assail_followup_capacity(s,strategy,reserve)
    local model=s and s.psyker
    local mode=model and model[strategy]
    local pool=s and s.abilities and s.abilities.psyker_throwing_knives
    if not mode or not pool or not finite(pool.charges) or not finite(s.peril) then return 0 end
    return math.max(0,math.min(M.assail_capacity(s,mode,pool),math.floor(pool.charges)-(reserve and 1 or 0)))
end
function M.assail_followup(s,strategy,reserve)
    local available=M.assail_followup_capacity(s,strategy,reserve)
    if available<1 then return nil end
    local e,v,detail=M.assail(s,strategy,nil,false,true,available)
    if not e then return nil end
    return e,{available=detail.available,needed=detail.shards,
        time_to_kill=detail.time_to_kill,damage=detail.damage,score=v}
end
-- WarpCharge.increase_over_time switches to full_rate at charge_level=1.
-- It does not repay setup or start Peril on each continuation frame.
function M.channel_cost(mode,level,seconds,starting)
    if not mode or not finite(seconds) or seconds<0 then return nil end
    local duration=mode.charge_duration
    if not finite(duration) or duration<=0 then return nil end
    if not finite(level) then
        return (starting and mode.start_cost or 0)+math.max(mode.rate,mode.full_rate)*seconds
    end
    level=clamp(level,0,1)
    local until_full=mode.charge_on_start and (1-level)*duration or
        (level>=1 and 0 or seconds)
    local charging=math.min(seconds,until_full)
    return (starting and mode.start_cost or 0)+mode.rate*charging+
        mode.full_rate*math.max(0,seconds-charging)
end
-- A continuing channel is evaluated in its OWN mode, at its current chain
-- age. New-cast setup/TTI tests must not cancel a useful, already-paid cast.
function M.smite_continuation(s,strategy,elapsed,lookahead)
    local model=s and s.psyker
    local mode=model and model[strategy]
    local age=finite(elapsed) and math.max(0,elapsed) or 0
    local horizon=finite(lookahead) and clamp(lookahead,0,1) or .30
    -- Light Smite grows its first jump only after the native seed interval.
    -- Check the cost/LOS of reaching that interval rather than canceling on
    -- frame one because the predicted chain currently contains one root.
    if mode then
        for _,step in ipairs(mode.chain.max_jumps_at_time or {}) do
            if step.num_jumps>0 then
                horizon=math.max(horizon,math.max(0,step.t-age))
                break
            end
        end
    end
    if not mode or not finite(s.peril) or type(s.tti)~='number'
        or s.tti~=s.tti or s.tti<=horizon then return nil end
    local cost=M.channel_cost(mode,model.charge_level,horizon,false)
    if not cost or s.peril+cost>.90 then return nil end
    local best,score,count
    for _,e in ipairs(s.enemies or {}) do
        if legal(e,s) and e.distance<=mode.targeting.radius then
            local value,n=M.control(s,e,mode,age+horizon)
            if (n>=2 or s.ally_danger or e.special or e.crusher)
                and (not score or value>score) then best,score,count=e,value,n end
        end
    end
    if not best then return nil end
    -- Never reuse LOS results from another traversal, even in this frame.
    local value,n=M.control(s,best,mode,age+horizon)
    if n<2 and not s.ally_danger and not best.special and not best.crusher then return nil end
    return best,value,strategy,n,cost
end
function M.brain_eligible(s,e)
    local m=s and s.psyker
    local b=m and m.brain
    local locked=m and e and m.native_lock_unit==e.unit and e.alive~=false
        and not e.forbidden and not e.daemonhost_dormant
        and e.boss_shield_state~='shielded' and e.boss_shield_state~='invulnerable'
        and e.boss_shield_state~='unknown'
    return b~=nil and (locked or legal(e,s) and e.distance>=3 and e.distance<=48)
        and finite(s.peril) and s.peril+b.cost<=.90
        and s.tti>(b.remaining or b.duration)+b.startup+.18
        and finite(e.health) and e.health>0 and damage(m,b,e)~=nil
end
function M.brain(s,preferred)
    local model=s and s.psyker
    local mode=model and model.brain
    if not mode or not finite(s.peril) or s.peril+mode.cost>.90
        or s.tti<=(mode.remaining or mode.duration)+mode.startup+.18 then return nil end
    local best,score
    if model.native_lock_unit then
        for _,e in ipairs(s.enemies or {}) do
            if e.unit==model.native_lock_unit and M.brain_eligible(s,e) then
                local d=damage(model,mode,e)
                if d then return e,threat(e)*math.min(1,d/e.health)/((mode.remaining or mode.duration)+mode.startup+.15) end
                return nil
            end
        end
        -- The engine's sticky target cannot be superseded by another visible
        -- enemy before native invalidation. Unknown/dead locks fail closed.
        return nil
    end
    for _,e in ipairs(s.enemies or {}) do
        if legal(e,s) and e.distance>=3 and e.distance<=48 then
            local d=damage(model,mode,e)
            if d and finite(e.health) and e.health>0 then
                local hits=math.ceil(e.health/d-1e-9)
                local v=threat(e)*math.min(1,d/e.health)/((mode.remaining or mode.duration)+mode.startup+.15)
                if hits==1 then v=v+threat(e)/(mode.duration+1) end
                -- Keep a valid preparatory target unless a native lock supersedes it.
                if preferred==e.unit then v=v*1.15 end
                if not score or v>score then best,score=e,v end
            end
        end
    end
    return best,score
end
-- Conservative, source-radius graph. All nodes need current player LOS; each
-- additional edge needs its own LOS callback. It estimates potential control,
-- never claims the native chain chose or staggered these units.
function M.control(s,anchor,mode,seconds)
    local model=s.psyker
    if not model or not anchor or not mode then return 0,0 end
    local stats=model.stats
    local radius=mode.chain.radius+stat(stats,mode.chain.max_radius_stat_buff,0)
    local jump=mode.chain.jump_time or .15*stat(stats,mode.chain.jump_time_multiplier_stat_buff,1)
    local jumps=(mode.chain.max_jumps or 0)+stat(stats,mode.chain.max_jumps_stat_buff,0)
    for _,r in ipairs(mode.chain.max_jumps_at_time or {}) do if seconds>=r.t then jumps=r.num_jumps+stat(stats,mode.chain.max_jumps_stat_buff,0) end end
    local max_z=5
    if model.chain and type(model.chain.targeting_parameters)=='function' then
        local _,_,_,z,j,r,t=model.chain.targeting_parameters(seconds,mode.chain,stats)
        radius,jump,jumps,max_z=r,t,j,z
    end
    local limit=math.min(24,1+math.max(0,math.floor(seconds/math.max(.01,jump))),1+math.max(0,jumps)*3)
    -- Reuse queue/depth/visited storage, never a physics result. Native LOS
    -- can change even when time, unit IDs and table identities stay constant.
    -- Every geometrically eligible edge is checked in this traversal.
    local scratch=model._control_scratch
    if not scratch then
        scratch={nodes={},depths={},seen={},generation=0}
        model._control_scratch=scratch
    end
    local nodes,depths,used=scratch.nodes,scratch.depths,scratch.seen
    local generation=scratch.generation+1
    scratch.generation=generation
    local size=1
    nodes[1]=anchor;depths[1]=0;used[anchor.unit]=generation
    local value,tests=0,0
    local enemies=s.enemies or {}
    local los=model.chain_los
    local index=1
    while index<=size and size<limit do
        local from=nodes[index]
        local depth=depths[index]
        index=index+1
        local children=0
        local capacity=model.chain and model.chain.max_targets(seconds,mode.chain,depth+1,false) or 3
        if depth>=jumps then capacity=0 end
        for i=1,math.min(24,#enemies) do
            local e=enemies[i]
            if size>=limit or tests>=48 or children>=capacity then break end
            if used[e.unit]~=generation and e.visible and e.alive~=false and e.engaged~=false
                and not e.forbidden and not e.daemonhost_dormant
                and finite(e.x) and finite(e.y) and finite(e.z) then
                local dx,dy,dz=e.x-from.x,e.y-from.y,e.z-from.z
                if dx*dx+dy*dy+dz*dz<=radius*radius and math.abs(dz)<=max_z then
                    tests=tests+1
                    local ok,seen=false,false
                    if type(los)=='function' then ok,seen=pcall(los,from,e) end
                    local clear=ok and seen==true
                    if clear==true then
                        used[e.unit]=generation
                        size=size+1;nodes[size]=e;depths[size]=depth+1;children=children+1
                    end
                end
            end
        end
    end
    for i=1,size do
        local e=nodes[i]
        value=value+threat(e)*(e.controlled and .45 or 1)+(s.ally_danger and 1 or 0)
    end
    -- A smaller later traversal must not retain old enemy records in the queue.
    for i=size+1,#nodes do nodes[i]=nil;depths[i]=nil end
    return value,size
end
function M.smite(s,preferred,elapsed,only_mode,prepared)
    local model=s and s.psyker
    if not model or not finite(s.peril) then return nil end
    local best,score,chosen,count
    for _,key in ipairs(SMITE_MODES) do
        local mode=model[key]
        if mode and (only_mode==nil or key==only_mode) then
            local horizon=elapsed or 2
            local cost=mode.cost+mode.start_cost+mode.rate*math.min(horizon,.1)+mode.full_rate*math.max(0,horizon-.1)
            local duration=mode.duration
            if prepared then
                local fraction=finite(model.charge_level) and clamp(model.charge_level,0,1) or 0
                duration=duration*(1-fraction)
                cost=mode.setup_rate*duration+M.channel_cost(mode,0,horizon,true)
            end
            if s.peril+cost<=.90 and s.tti>duration+.3 then
                for _,e in ipairs(s.enemies or {}) do
                    if legal(e,s) and e.distance<=mode.targeting.radius
                        and (not preferred or e.unit==preferred) then
                        local v,n=M.control(s,e,mode,horizon)
                        v=v/(1+duration+cost*3)
                        if n>=2 or s.ally_danger or e.special or e.crusher then
                            if not score or v>score then best,score,chosen,count=e,v,key,n end
                        end
                    end
                end
            end
        end
    end
    if best then
        -- Recheck the selected graph after all competing roots/modes. The
        -- result is potential control only, never a claim of native stagger.
        local mode=model[chosen]
        local horizon=elapsed or 2
        local value,n=M.control(s,best,mode,horizon)
        if not legal(best,s) or (n<2 and not s.ally_danger and not best.special and not best.crusher) then return nil end
        local cost=mode.cost+mode.start_cost+mode.rate*math.min(horizon,.1)+mode.full_rate*math.max(0,horizon-.1)
        local duration=mode.duration
        if prepared then
            local fraction=finite(model.charge_level) and clamp(model.charge_level,0,1) or 0
            duration=duration*(1-fraction)
            cost=mode.setup_rate*duration+M.channel_cost(mode,0,horizon,true)
        end
        score=value/(1+duration+cost*3)
        count=n
    end
    return best,score,chosen,count
end
local dependencies
function M.native_snapshot(unit,templates,weapon,ext,component,chain_los,current_action_name)
    if dependencies==nil then
        local ok,d=pcall(function() return {
            charge=require('scripts/settings/equipment/weapon_handling_templates/weapon_charge_templates'),
            calculation=require('scripts/utilities/attack/damage_calculation'),
            profile=require('scripts/utilities/attack/damage_profile'),
            armor=require('scripts/utilities/attack/armor'),
            power=require('scripts/settings/damage/power_level_settings'),
            weak=require('scripts/utilities/attack/weakspot'),
            hit_mass=require('scripts/utilities/attack/hit_mass'),
        } end)
        dependencies=ok and d or false
    end
    local d=dependencies
    if d and d.chain==nil then
        local ok,value=pcall(require,'scripts/utilities/action/chain_lightning')
        d.chain=ok and value or false
    end
    local buff=ext(unit,'buff_system')
    local stats=safe(buff,'stat_buffs')
    if not d or type(stats)~='table' then return nil end
    -- Cache only per-snapshot extension lookups. Native damage also reads
    -- mutable stats, keywords, weapon lerps and blackboards. There is no native
    -- revision covering all of them: a cached result cannot be validated by
    -- comparing table identities, health or armor alone.
    local targets={}
    local attacker=safe(ext(unit,'unit_data_system'),'breed')
    local function context(target)
        local cached=targets[target]
        if cached then return cached end
        local breed=safe(ext(target,'unit_data_system'),'breed')
        if not breed then return nil end
        local tb=ext(target,'buff_system')
        cached={breed=breed,buff=tb,
            health=ext(target,'health_system'),toughness=ext(target,'toughness_system')}
        targets[target]=cached
        return cached
    end
    local function estimate(mode,e)
        if not attacker or type(mode.profile)~='table' then return nil end
        local target=e.unit
        local tc=context(target)
        if not tc then return nil end
        -- Assail homing does not guarantee a weakspot. Brain's native damage
        -- action explicitly chooses head / the first native weakspot instead.
        local zone='torso'
        if mode.damage_type=='smite' then
            local zones=tc.breed.hit_zone_weakspot_types
            zone=zones and (zones.head and 'head' or next(zones)) or 'center_mass'
        end
        -- Native Armor.armor_type checks live toughness and buff keywords.
        -- Caching it by zone alone produced stale damage after a shield break
        -- or a same-snapshot super_armor_override transition. Re-read native
        -- armor for every exact evaluation, but keep static breed/extensions.
        local armor=d.armor.armor_type(target,tc.breed,zone,'ranged')
        local live_stats=safe(buff,'stat_buffs')
        if type(live_stats)~='table' then return nil end
        local target_stats=safe(tc.buff,'stat_buffs')
        -- This native accessor is two table reads and follows profile/target
        -- replacement in place. Do not memoize it by the mutable mode table.
        local settings=d.profile.target_settings(mode.profile,1)
        -- The native lerp_values function can update a weapon-extension
        -- table in place. Read it per evaluation for the current profile and
        -- weapon, so another calculation cannot leave a stale target pointer.
        local lerp=d.profile.lerp_values(mode.profile,unit,1)
        local drop=d.profile.dropoff_scalar(e.distance or 0,mode.profile,lerp)
        local weak=d.weak.hit_weakspot(tc.breed,zone,nil)
        local result=d.calculation.calculate(mode.profile,mode.damage_type,
            settings,lerp,zone,d.power.default_power_level,nil,
            tc.breed,nil,attacker,false,weak,false,false,false,drop,
            'ranged',live_stats,target_stats,buff,tc.buff,false,tc.health,
            tc.toughness,armor,0,0,false,e.distance or 0,target,false,
            0,0,unit,nil,nil,1)
        return finite(result) and result>0 and result or nil
    end
    local function assail_cleave(mode,e)
        local profile=mode.profile
        local target=e.unit
        if not (HEALTH_ALIVE and HEALTH_ALIVE[target] and profile and profile.hit_mass_override) then return false end
        local target_context=context(target)
        if not target_context then return false end
        local lerp=d.profile.lerp_values(profile,unit,1)
        local attack,impact=d.profile.max_hit_mass(profile,d.power.default_power_level,1,lerp,false,unit,'ranged')
        if not finite(attack) or not finite(impact) then return false end
        attack,impact=d.hit_mass.consume_hit_mass(unit,target,attack,impact,false,false,'ranged',profile.hit_mass_override)
        return not d.hit_mass.hit_mass_limit_reached(attack,impact)
            and not d.armor.aborts_attack(target,target_context.breed,'torso')
    end
    local level
    local ok,value=pcall(function() return component(unit,'action_module_charge').charge_level end)
    if ok and finite(value) then level=value end
    local peril_state=safe(ext(unit,'unit_data_system'),'read_component','warp_charge')
    local model=M.build({unit=unit,templates=templates,weapon=weapon,stats=stats,buff=buff,
        charges=d.charge,damage=estimate,chain_los=chain_los,
        current_action_name=current_action_name,charge_level=level,chain=d.chain,
        peril_state=peril_state and peril_state.state,assail_cleave=assail_cleave})
    local brain=templates.psyker_smite
    local active=brain and brain.actions and brain.actions[current_action_name]
    if model and active and active.sticky_targeting and active.target_locked then
        local ok,locked=pcall(function()return component(unit,'action_module_target_finder').target_unit_1 end)
        local health=ok and locked and safe(ext(locked,'health_system'),'current_health')
        if finite(health) and health>0 then model.native_lock_unit=locked end
    end
    return model
end
return M
