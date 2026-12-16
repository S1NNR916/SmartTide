-- HOTFIX28: Adaptive P3-only planner, independent unpowered counterfactual, bounded CPU.
-- No forced rotation and no bonus based on action names.
-- Uses native graph, native damage adapter and real-time charge candidates.
-- Estimates are not measured DPS. No game state, buffs, currency or input writes.
local M={VERSION='32.4-next18'}
local min,max,abs=math.min,math.max,math.abs
local function n(v,d) v=tonumber(v);if v and v==v and v~=math.huge and v~=-math.huge then return v end;return d end
local function copy(t) local o={};for k,v in pairs(t or {})do o[k]=v end;return o end
local function chain(e,used,d)
    local t=e and e.chain_time
    if type(t)=='table' then t=t[used or ''] or t.default end
    return max(0,n(t,d or 0))
end
local function key(e)
    return table.concat({e.action_name,tostring(e._sms_special_lane==true),
        tostring(e._sms_future_stacks19 or 0),tostring(e._sms_projected_spend19 or 0),
        -- Hold length is timing, not damage: equal projected stacks/level
        -- may share the same native damage estimate without extra CPU work.
        tostring(e._sms_charge_level or '-'),
        tostring(e._sms_auto_completed == true)},'|')
end
local function firstkey(s)
    local e=s.path[1]
    return e and (e.action_name..':'..tostring(e._sms_future_stacks19 or 0)) or '-'
end
function M.matches(ctx) return tostring(ctx and ctx.template_name or ''):find('^powersword_p3')~=nil end

function M.variants(edge,ctx,candidates,economy,state)
    local wt=ctx.weapon_template;local actions=wt and wt.actions or {}
    local name=edge.start_action or edge.source_action
    local wind=actions[name]
    if not wind or wind.kind~='windup' then return {} end
    local scale=max(.1,n(ctx.time_scale27,1))
    local current=(not state or #state.path==0) and not edge.start_action and name==ctx.root_action
    if edge._sms_special_lane then
        if not economy or not economy.native or ctx.power_live_stacks19==nil then return {} end
        local c=copy(ctx)
        if not current then c.power_live_stacks19=0;c.charge_input_lead26=0 end
        local ws={template=wt,template_name=ctx.template_name,action_name=name,time_scale=scale}
        local available=candidates(ws,wind,c,economy,current and n(ctx.root_real_elapsed27,0) or 0,n(ctx.fixed_step27,1/60))
        local out={}
        for _,candidate in ipairs(available or {})do
            if candidate.edge.action_name==edge.action_name and candidate.edge.kind==edge.kind then
                local e=copy(edge)
                for k,v in pairs(candidate.edge)do
                    if k:sub(1,5)=='_sms_' then e[k]=v end
                end
                e._sms_combo27=true;e._sms_charge_baseline=e._sms_charge_hold
                out[#out+1]=e
            end
        end
        return out
    end
    local e=copy(edge)
    local used=edge.start_chain_key or ctx.root_used_input27 or 'start_attack'
    e._sms_charge_hold=chain(edge.entry,used,n(edge.prep_time,0))
    e._sms_charge_baseline=e._sms_charge_hold
    e._sms_wait27=e._sms_charge_hold/scale;e._sms_combo27=true
    e._sms_future_stacks19=0;e._sms_auto_completed=false
    return {e}
end

-- Absolute impact time from now, retaining the start time of the previous sweep.
-- Normal animation/chain times are scaled; native powered procs are NOT scaled.
function M.timing(state,edge,action,ctx)
    local scale=max(.1,n(ctx.time_scale27,1))
    local hold=max(0,n(edge._sms_wait27,n(edge._sms_charge_hold,0)))
    local action_start,windup_start
    if edge.start_action then
        local gate=chain(edge.start_entry,state.used_input,n(edge.prep_time,0))/scale
        windup_start=max(state.elapsed,state.start_at+gate)
        action_start=windup_start+hold
    else
        action_start=max(state.elapsed,state.start_at+hold)
    end
    local impact=action_start+max(.01,n(action.damage_window_start,.15)/scale)
    return impact,action_start,windup_start
end
local function eligible(edge,ctx,state)
    if edge.kind~='light' and edge.kind~='heavy' then return false end
    if edge._sms_special_lane then
        if ctx.suppress_special or ctx.force_normal_attack then return false end
        if #state.path==0 or state.special_balance==nil then
            if ctx.special_lane_spend_ok==false or state.spent>=n(ctx.special_lane_budget,0) then return false end
            if ctx.special_ready==false and not (ctx.special_lane_committed and #state.path==0) then return false end
        end
    end
    return true
end
local function total_damage(s,health)
    local sum=0
    for i,d in pairs(s.damage)do sum=sum+min(health[i] or math.huge,d) end
    return sum
end
-- A quick, native armor-effective Light wins a near tie only when it
-- completes the same projected eliminations at a comparable time. Heavy
-- still wins when its cleave, armor penetration, or group TTK is better.
function M.fast_finish_tie_next18(a,b)
    if type(a)~='table' or type(b)~='table' then return nil end
    local ae=a.path and a.path[1]
    local be=b.path and b.path[1]
    if not ae or not be or ae.kind==be.kind then return nil end
    local light,heavy=ae.kind=='light' and a or (be.kind=='light' and b or nil),
        ae.kind=='heavy' and a or (be.kind=='heavy' and b or nil)
    if not light or not heavy then return nil end
    local pred=light.first_prediction
    if not pred or pred.exact~=true or n(pred.expected,0)<=0 or
        not pred.features or n(pred.features.armor,-1)<.20 or
        n(pred.native_body22,0)<=0 then return nil end
    local ls=light.tactical_next10
    local hs=heavy.tactical_next10
    if not ls or not hs or n(ls.known_live_targets,-1)~=n(hs.known_live_targets,-2)
        or n(ls.estimated_kills,-1)~=n(hs.estimated_kills,-2) then return nil end
    local lt,ht=n(light.first_lethal_t,nil),n(heavy.first_lethal_t,nil)
    if not lt or not ht or lt<=0 or ht<=0 or lt>ht*1.07 then return nil end
    local lc,hc=n(ls.estimated_clear_time,nil),n(hs.estimated_clear_time,nil)
    if lc and hc and lc>hc*1.05 then return nil end
    local lhs,rhs=n(light.score,nil),n(heavy.score,nil)
    if not lhs or not rhs or lhs<rhs*.95 then return nil end
    local li=n(light.path[1]._sms_impact27,nil)
    local hi=n(heavy.path[1]._sms_impact27,nil)
    if not li or not hi or li>hi-.06 then return nil end
    return light
end
local function better(a,b)
    if not b then return true end
    local quick=M.fast_finish_tie_next18(a,b)
    if quick then return a==quick end
    -- NEXT17: for TWO equally complete, native-forecast group routes the
    -- last estimated elimination is the clearance objective. The former
    -- comparator could prefer a .11s first kill even when the same two
    -- enemies survived until .92s instead of .42s. Apply only with matched
    -- positive known target coverage, and only for a material time gap.
    -- This remains a prediction; server kills are never inferred here.
    local ta=a.tactical_next10
    local tb=b.tactical_next10
    local na=ta and n(ta.known_live_targets,0) or 0
    local nb=tb and n(tb.known_live_targets,0) or 0
    if na>=2 and na==nb and n(ta.estimated_kills,-1)==na
        and n(tb.estimated_kills,-1)==nb then
        local ca=n(ta.estimated_clear_time,nil)
        local cb=n(tb.estimated_clear_time,nil)
        if ca and cb and ca>0 and cb>0
            and abs(ca-cb)>max(.06,min(ca,cb)*.12) then
            return ca<cb
        end
    end
    -- A group route can eliminate several enemies faster even when another
    -- path reaches the primary alone slightly earlier. Source-native damage
    -- and actual per-enemy first-lethal times are mandatory for this override.
    if (a.tactical_next10 and a.tactical_next10.estimated_kills or 0)>=2 or
       (b.tactical_next10 and b.tactical_next10.estimated_kills or 0)>=2 then
        if abs(a.score-b.score)>max(1,abs(b.score))*.02 then return a.score>b.score end
    end
    if a.first_lethal_t and not b.first_lethal_t then return true end
    if b.first_lethal_t and not a.first_lethal_t then return false end
    if a.first_lethal_t and b.first_lethal_t and abs(a.first_lethal_t-b.first_lethal_t)>.035 then
        return a.first_lethal_t<b.first_lethal_t
    end
    if abs(a.score-b.score)>max(1,abs(b.score))*.015 then return a.score>b.score end
    if a.spent~=b.spent then return a.spent<b.spent end
    if a.elapsed~=b.elapsed then return a.elapsed<b.elapsed end
    return firstkey(a)<firstkey(b)
end
M.compare_routes_next17=better -- pure, testable comparator; no gameplay side effects
-- NEXT17: This is a PREDICTION-ONLY handoff after the primary is projected
-- dead. The already observed target scan/raycast must independently attest a
-- second enemy near the current camera forward vector. This never rotates,
-- issues input, or treats the forecast as a server-confirmed kill.
function M.group_focus_next17(ctx,state,health)
    if not state or not state.first_lethal_t then return ctx,nil,1 end
    local targets=ctx and ctx.targets
    if type(targets)~='table' or #targets<2 or #targets>3 then return nil end
    local eligible_targets={}
    for i=2,#targets do
        local target=targets[i]
        local hp=n(health and health[i],nil)
        if target and target.unit and target.visible==true and target.alive~=false
            and hp and hp>0 and hp<math.huge
            and n(state.damage and state.damage[i],0)<hp
            and n(target.distance,math.huge)<=2.9
            and n(target.bearing,-1)>=.985 then
            eligible_targets[#eligible_targets+1]={i=i,target=target,d=n(target.distance,math.huge)}
        end
    end
    if #eligible_targets==0 then return nil end
    table.sort(eligible_targets,function(a,b)
        if a.d~=b.d then return a.d<b.d end
        return a.i<b.i
    end)
    local view=copy(ctx)
    local selected=eligible_targets[1]
    local reordered,order={},{}
    for j,entry in ipairs(eligible_targets)do
        -- Copy: the previous native sweep may already have chipped this
        -- enemy. Never evaluate a follow-up against stale full HP, and
        -- never mutate the sensor's original snapshot.
        reordered[j]=copy(entry.target)
        reordered[j].hp=max(0,n(health[entry.i],0)-n(state.damage[entry.i],0))
        order[j]=entry.i
    end
    view.targets=reordered
    view.status=copy(ctx.status)
    view.status.unit=selected.target.unit
    view.status.name=selected.target.breed_name
    view.status.distance=selected.d
    view.status.reticle_checked=false
    view.status.reticle_hit_zone=nil
    view.status.hit_zone='torso'
    view.status.armor_type=selected.target.armor_type
    view.target_health=n(health[selected.i],nil)-n(state.damage[selected.i],0)
    view.target_distance=selected.d
    view.head_weakspot=selected.target.head_weakspot==true
    view.hit_zone='torso'
    view.reticle_checked=false
    view.reticle_hit_zone=nil
    view.focus_weakspot_zone=nil
    -- Never borrow the previous target's head witness, armor or identity.
    view.armor_type=selected.target.armor_type
    return view,order,selected.i
end
local function scene_cleared_next17(state,ctx,health)
    local targets=ctx and ctx.targets
    if type(targets)~='table' or #targets<2 or #targets>3 then return false end
    local seen_units={}
    for i,target in ipairs(targets)do
        if target.alive~=false then
            local unit=target.unit
            local duplicate=unit~=nil and seen_units[unit]==true
            if unit~=nil and not duplicate then seen_units[unit]=true end
            if not duplicate then
                local hp=n(health[i],nil)
                if not hp or hp<=0 or hp==math.huge
                    or n(state.damage[i],0)<hp then return false end
            end
        end
    end
    return true
end
function M.choose(actions,root,ctx,api)
    if not M.matches(ctx) or type(actions)~='table' or not actions[root] then return nil end
    local stats={evaluated=0,expanded=0,native=0,fallback=0,scenes=#(ctx.targets or {}),budget27=false}
    -- Hard targets warrant searching the full route to a late powered overhead.
    -- Cheap targets get a smaller deterministic search, preventing the frequent
    -- 256-expansion CPU ceiling seen in HOTFIX27. Never remove four-step L/L/L/H.
    local hard=(ctx.monster or ctx.captain_like or ctx.hard_armor or ctx.high) == true
    local depth_limit=hard and 5 or 4
    local horizon=min(6,max(2.8,n(api.combo_horizon27,hard and 4.5 or 3.55)))
    local width=hard and 12 or 9
    local limit=hard and 176 or 112
    local level_limit=hard and 48 or 36
    local projection_limit=hard and 50 or 36
    stats.depth_limit=depth_limit;stats.expansion_limit=limit;stats.projection_limit=projection_limit
    stats.attempted45=0;stats.attempt_limit45=hard and 512 or 384
    local function stopped45()
        if api.stop45 and api.stop45() then stats.budget_stop45=true;return true end
        if stats.attempted45>=stats.attempt_limit45 then stats.budget27=true;return true end
        return false
    end
    local health={}
    for i,t in ipairs(ctx.targets or {})do health[i]=n(t.hp,math.huge) end
    health[1]=health[1] or n(ctx.target_health,math.huge)
    if health[1]<=0 then return nil,stats end
    api._sms_feature_snapshot35=api.immutable_features35==true and {} or nil
    api._sms_shape_cache_next15={}
    local memo={}
    local edge_cache, variant_cache={},{}
    local resource=api.project_cooldown146 and ctx.powered_resource146
    local root_state={node=root,start_at=-max(0,n(ctx.root_real_elapsed27,0)),elapsed=0,
        powered=ctx.runtime_special_active==true,special_balance=resource and resource.balance,
        special_recovery=resource and resource.recovery,
        used_input=ctx.root_used_input27,path={},damage={},spent=0,control=0,score=0}
    local beam={root_state};local completed={};local partial={}
    local function project(edge,scene,order,focus,scene_key,powered)
        -- Never reuse primary-target forecasts for a different enemy. A
        -- secondary target has its own native armor, hit zone and geometry.
        local k=key(edge)..'|focus:'..tostring(focus or 1)
            ..'|order:'..(order and table.concat(order,',') or '1')
            ..'|scene:'..tostring(scene_key or (n(scene and scene.target_health,nil) or '?'))
            ..'|powered:'..tostring(powered)
        local p=memo[k]
        if p~=nil then return p~=false and p or nil end
        if stopped45() or stats.evaluated>=projection_limit then stats.budget27=true;return nil end
        stats.evaluated=stats.evaluated+1
        p=api.project(actions[edge.action_name],edge.action_name,powered,scene or ctx,edge)
        if p and p.exact and order then
            -- Native target_damage is indexed relative to scene.targets;
            -- replay it into the original group's stable target indexes.
            local c=copy(p)
            c.target_damage={}
            c.target_variance_next18={}
            for j,d in pairs(p.target_damage or {p.expected})do
                if type(j)=='number' and order[j] then
                    c.target_damage[order[j]]=d
                    c.target_variance_next18[order[j]]=
                        n(p.target_variance_next18 and p.target_variance_next18[j],0)
                end
            end
            p=c
        end
        memo[k]=p or false
        if p and p.exact then stats.native=stats.native+1 else stats.fallback=stats.fallback+1 end
        return p and p.exact and p or nil
    end
    local function finish_score(s,edge,p)
        local action=actions[edge.action_name]
        local recovery=n(api.recovery and api.recovery(action,edge,ctx),.12)/max(.1,n(ctx.time_scale27,1))
        local duration=max(.10,s.elapsed+max(0,recovery))
        local primary=min(health[1],s.damage[1] or 0)
        local total=total_damage(s,health)
        s.expected_dps=total/duration;s.utility_score=min(1.5,s.control*.15)/duration
        -- Score full routes on actual elapsed time incl. recovery, not one
        -- magically repeatable move. Lethal routes use their first contact time.
        local focus=(ctx.monster or ctx.captain_like or ctx.hard_armor or ctx.high) and .85 or .55
        local useful=primary*focus+total*(1-focus)
        s.score=useful/(s.first_lethal_t or duration)+s.utility_score
        s.projected_duration=duration
        if type(api.tactical_score_next10)=='function' then
            local result,detail=api.tactical_score_next10(s,ctx,health,s.score)
            if n(result,nil) then s.score=result;s.tactical_next10=detail end
        end
        if api.risk_adjustment then s.score=n(api.risk_adjustment(s,ctx,s.score),s.score) end
        if api.resource_cost19 then s.score=s.score*(1-min(.5,max(0,n(api.resource_cost19(s,ctx),0)))) end
        s.projected_ttk=s.first_lethal_t or (primary>0 and health[1]/(primary/duration) or nil)
        s.duration27=duration
    end
    for depth=1,depth_limit do
        if stopped45() then break end
        local pool={}
        local pool_best={} -- one nondominated candidate per time/damage/resource cell
        local level_expanded=0
        for _,state in ipairs(beam)do
            if stopped45() then break end
            local advanced=false;local horizon_leaf=false;local missing=false
            local scene,order,focus,scene_key
            if type(api.scene_next18)=='function' then
                scene,order,focus,scene_key=api.scene_next18(ctx,state,health)
            else
                scene,order,focus=M.group_focus_next17(ctx,state,health)
            end
            if state.first_lethal_t then completed[#completed+1]=state end
            if scene then
                local edges=edge_cache[state.node]
                if not edges then edges=api.edges(actions,state.node) or {};edge_cache[state.node]=edges end
                for _,source in ipairs(edges)do
                    if stopped45() or stats.expanded>=limit or level_expanded>=level_limit then stats.budget27=true;missing=true;break end
                    if eligible(source,ctx,state) and actions[source.action_name]
                        and (#state.path>0 or not api.root_condition or api.root_condition(source,actions[source.action_name],ctx)~=false) then
                        local vkey=table.concat({tostring(source.source_action),tostring(source.action_name),tostring(source.start_action),tostring(source.start_chain_key),tostring(state.used_input),tostring(#state.path==0)},'|')
                        local variants=variant_cache[vkey]
                        if not variants then
                            variants=api.variants(source,actions[source.action_name],ctx,state) or {}
                            variant_cache[vkey]=variants
                        end
                        for _,variant in ipairs(variants)do
                            if stopped45() or stats.expanded>=limit or level_expanded>=level_limit then stats.budget27=true;missing=true;break end
                            stats.attempted45=stats.attempted45+1
                            local e=copy(variant)
                            local spent=state.spent+(e._sms_special_lane and 1 or 0)
                            local paid=ctx.special_lane_committed and ((#state.path==0 and e._sms_special_lane)
                                or (state.path[1] and state.path[1]._sms_special_lane)) and 1 or 0
                            e._sms_projected_spend19=max(0,spent-paid)
                            local action=actions[e.action_name]
                            local impact,start_at,windup_start=M.timing(state,e,action,ctx)
                            -- Bound safety by the full predicted time, including actual charge wait.
                            local safe=impact+.08<n(ctx.imminent_tti,math.huge)
                            if impact<=horizon+.001 and safe then
                                local balance,recovery,powered
                                if resource then
                                    local windup=actions[e.start_action]
                                    local activation_at=windup and windup.activate_special_during_windup
                                        and windup_start or start_at
                                    local root_settings=#state.path==0 and ctx.cooldown_root_settings146 or nil
                                    balance,recovery,powered=api.project_cooldown146(resource,state,action,
                                        windup,activation_at,root_settings,ctx.special_reserve18)
                                else
                                    powered=e._sms_special_lane==true
                                end
                                local p=(not resource or balance~=nil) and project(e,scene,order,focus,scene_key,powered)
                                e._sms_impact27=impact
                                if p and (not api.safe or api.safe(e,action,p.features,scene,state.elapsed)) then
                                    stats.expanded=stats.expanded+1;level_expanded=level_expanded+1;advanced=true
                                    local s={node=e.action_name,start_at=start_at,elapsed=impact,
                                        special_balance=balance,special_recovery=recovery,
                                        powered=powered and not action.activate_special_during_sweep,
                                        used_input=e.chain_key,spent=spent,path={},damage=copy(state.damage),
                                        damage_variance_next18=copy(state.damage_variance_next18 or {}),
                                        kill_times_next10=copy(state.kill_times_next10 or {}),
                                        control=state.control+n(p.control,0),prediction=p,
                                        first_lethal_t=state.first_lethal_t,
                                        first_lethal_step=state.first_lethal_step,
                                        first_prediction=state.first_prediction or p}
                                    for i,v in ipairs(state.path)do s.path[i]=v end
                                    s.path[#s.path+1]=e
                                    for i,d in pairs(p.target_damage or {p.expected})do
                                        if type(i)=='number' then
                                            s.damage[i]=min(health[i] or math.huge,n(s.damage[i],0)+max(0,n(d,0)))
                                            local v=n(p.target_variance_next18 and p.target_variance_next18[i],0)
                                            s.damage_variance_next18[i]=n(s.damage_variance_next18[i],0)+max(0,v)
                                            if not s.kill_times_next10[i] and (health[i] or math.huge)>0
                                                and (health[i] or math.huge)<math.huge
                                                and s.damage[i]>=health[i] then
                                                s.kill_times_next10[i]=impact
                                            end
                                        end
                                    end
                                    s.primary_damage=s.damage[1] or 0
                                    if not s.first_lethal_t and s.primary_damage>=health[1] then
                                        s.first_lethal_t=impact;s.first_lethal_step=#s.path
                                    end
                                    finish_score(s,e,p)
                                    partial[#partial+1]=s
                                    local group_cleared=scene_cleared_next17(s,ctx,health)
                                    if s.first_lethal_t or depth==depth_limit then completed[#completed+1]=s end
                                    if not group_cleared and depth<depth_limit then
                                        -- A primary kill can be continued only with
                                        -- another close, LOS-checked, still-living
                                        -- enemy ahead; never chase a rear target.
                                        local next_scene
                                        if type(api.scene_next18)=='function' then
                                            next_scene=api.scene_next18(ctx,s,health)
                                        else
                                            next_scene=M.group_focus_next17(ctx,s,health)
                                        end
                                        if next_scene then
                                            local hp_ratio=(s.primary_damage or 0)/max(1,health[1])
                                            local secondary=s.damage[2] or 0
                                            local b=s.node..'|'..s.spent..'|'..tostring(s.path[1]._sms_special_lane==true)
                                                ..'|'..math.floor(s.elapsed*5+.5)
                                                ..'|'..math.floor(min(1,hp_ratio)*8+.5)
                                                ..'|sec:'..math.floor(secondary/25+.5)
                                            if resource then
                                                b=b..'|'..s.special_balance..'|'..math.floor((s.special_recovery or -1)*20)
                                                    ..'|'..tostring(s.powered)
                                            end
                                            local prior=pool_best[b]
                                            if not prior or better(s,prior) then pool_best[b]=s end
                                        end
                                    end
                                else missing=true end
                            else horizon_leaf=true end
                        end
                    end
                end
                -- A time-limited route may be a terminal, but a short prefix
                -- cut off by a damage/budget failure must not masquerade as a cycle.
                if not advanced and horizon_leaf and not missing and #state.path>=3 then completed[#completed+1]=state end
            end
        end
        for _,s in pairs(pool_best) do pool[#pool+1]=s end
        if #pool==0 or stats.expanded>=limit then
            break
        end
        table.sort(pool,function(a,b)
            if a.score~=b.score then return a.score>b.score end
            return firstkey(a)..a.node<firstkey(b)..b.node
        end)
        beam={};local buckets={};local selected={}
        -- Keep unpaid routes to each combo position before high-immediate-damage
        -- paid routes. These are the alternatives which preserve charge for a
        -- stronger downstream move; they also certify the normal baseline.
        local normal_nodes={}
        for _,s in ipairs(pool)do
            local paid=ctx.special_lane_committed and s.path[1]._sms_special_lane and 1 or 0
            if s.spent<=paid and not normal_nodes[s.node] and #beam<8 then
                normal_nodes[s.node]=true;beam[#beam+1]=s;selected[s]=true
                buckets[s.node..'|'..s.spent..'|'..tostring(s.path[1]._sms_special_lane==true)]=true
            end
        end
        -- Preserve different legal combo positions and resource budgets. A weak
        -- setup light must not be pruned merely because a paid heavy hits harder now.
        for _,s in ipairs(pool)do
            local bucket=s.node..'|'..s.spent..'|'..tostring(s.path[1]._sms_special_lane==true)
            if not selected[s] and not buckets[bucket] and #beam<width then
                buckets[bucket]=true;beam[#beam+1]=s;selected[s]=true
            end
        end
        for _,s in ipairs(pool)do if #beam>=width then break end;if not selected[s] then beam[#beam+1]=s end end
    end
    -- A lethal attack is always considered. Under a genuinely short safe window
    -- compare only reachable partials; never extrapolate unlimited paid repeats.
    if #completed==0 then
        local deepest=0
        for _,s in ipairs(partial)do deepest=max(deepest,#s.path) end
        for _,s in ipairs(partial)do if #s.path==deepest then completed[#completed+1]=s end end
        stats.short_window27=true
    end
    local baseline
    for _,s in ipairs(completed)do
        local paid=ctx.special_lane_committed and s.path[1] and s.path[1]._sms_special_lane and 1 or 0
        if s.spent<=paid and better(s,baseline) then baseline=s end
    end
    -- This is a valid independent alternative only before spending power.
    -- After a charge is already committed its sunk cost MUST NOT be described
    -- as a new normal-vs-powered DPS advantage.
    local counterfactual=not ctx.special_lane_committed and baseline or nil
    local best
    for _,s in ipairs(completed)do
        local allowed,reason,gain=true,'normal-or-paid',0
        if api.resource_admit19 then allowed,reason,gain=api.resource_admit19(s,ctx,baseline) end
        s.allowed27=allowed
        if allowed then
            s.reason27=reason;s.gain27=gain
            if better(s,best) then best=s end
        end
    end
    if not best or not best.path[1] then return nil,stats end
    -- Small continuation hysteresis only within comparable forecasts, never
    -- binding a fixed rotation after HP/target/pressure changes.
    if ctx.preferred_action19 and not best.first_lethal_t then
        local continuation_floor=hard and .945 or .975
        local continuation
        for _,s in ipairs(completed)do
            if s.allowed27 and s.path[1].action_name==ctx.preferred_action19 and
                s.score>=best.score*continuation_floor and s.spent<=best.spent
                and s.duration27<=best.duration27+.40 and better(s,continuation) then continuation=s end
        end
        if continuation then best=continuation;best.continued19=true end
    end
    local first=best.path[1]
    first._sms_economy19={reason=best.reason27,gain=best.gain27,charges=ctx.special_charges,
        target=ctx.status and ctx.status.unit,hp=ctx.target_health,at=ctx.now}
    local powered_step,heavy_step,heavy_name
    for i,e in ipairs(best.path)do
        if e._sms_special_lane then
            powered_step=powered_step or i
            if e.kind=='heavy' and not heavy_step then heavy_step=i;heavy_name=e.action_name end
        end
    end
    return {first=first,sequence=best.path,score=best.score,continued19=best.continued19,
        target_ttk=best.first_lethal_t or best.projected_ttk,target_ttk_lethal=best.first_lethal_t~=nil,
        target_ttk_kill_step=best.first_lethal_step,powered_step=powered_step,powered_heavy_step=heavy_step,
        powered_heavy_action=heavy_name,objective='bounded-combo-resource-ttk',combo27=true,
        expected_dps=best.expected_dps,utility_score=best.utility_score,expected_damage=total_damage(best,health),
        estimated_duration=best.duration27,native_steps=#best.path,path_steps=#best.path,
        aim_action_name=first.action_name,first_prediction=best.first_prediction,stats=stats,engine=M.VERSION,
        spends27=best.spent,new_spends28=api.resource_cost19 and ctx.special_lane_committed
            and max(0,best.spent-1) or best.spent,
        baseline_dps27=counterfactual and counterfactual.expected_dps,
        baseline_status28=ctx.special_lane_committed and 'already-committed'
            or (counterfactual and 'independent-normal-route' or 'unavailable'),
        gain28=best.spent>0 and counterfactual and counterfactual.score>0
            and (best.score/counterfactual.score-1) or nil,
        horizon27=horizon,reason27=best.reason27},stats
end
return M
