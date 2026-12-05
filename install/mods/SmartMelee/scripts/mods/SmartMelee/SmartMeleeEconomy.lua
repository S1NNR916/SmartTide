-- HOTFIX19. Pure resource/charge projection. Does not mutate native buffs or input.
-- Native HP damage remains DamageCalculation; these rules rank uncertain forecasts.
local M={VERSION='19.1'}
local max,min=math.max,math.min
local function n(v,d) v=tonumber(v);if v and v==v and v~=math.huge and v~=-math.huge then return v end;return d end
local function copy(t) local o={};for k,v in pairs(t or {}) do o[k]=v end;return o end
local function p3(ctx) return tostring(ctx and ctx.template_name or ''):find('powersword_p3',1,true)~=nil end
M.is_p3=p3
function M.configure(templates)
    local b=templates and templates.windup_increases_special_power_default_child
    local passive=templates and templates.melee_power_bonus_scaled_on_special_charges
    local per=b and b.conditional_stat_buffs and n(b.conditional_stat_buffs.melee_power_level_modifier,nil)
    local stored=passive and n(passive.melee_power_level_modifier_per_charge,nil)
    if per and stored and n(b.max_stacks,0)>0 then
        M.native={per_stack=per,per_charge=stored,max_stacks=b.max_stacks,offset=n(b.stack_offset,0)}
        return true
    end
    M.native=nil;return false
end
function M.live_stacks(ext)
    if not M.native or type(ext)~='table' then return nil end
    local buffs=rawget(ext,'_buffs') or rawget(ext,'_buffs_by_index')
    if type(buffs)~='table' then return nil end
    local best=0
    for _,b in pairs(buffs) do
        if type(b)=='table' then
            local t=rawget(b,'_template');local c=rawget(b,'_template_context')
            if t and t.name=='windup_increases_special_power_default_child'
                and (not c or not c.item_slot_name or c.item_slot_name=='slot_primary') then
                local value
                if type(b.stat_buff_stacking_count)=='function' then
                    local ok,v=pcall(b.stat_buff_stacking_count,b);if ok then value=n(v,nil) end
                end
                if not value then value=max(0,n(c and c.stack_count,0)+n(t.stack_offset,0)) end
                best=max(best,min(M.native.max_stacks,value))
            end
        end
    end
    return best
end
-- Finite available budget, NOT a fixed 3/4/5 reserve. Each new spend also needs evidence.
function M.reserve(ctx)
    local q=max(0,n(ctx.special_charges,0));local cost=max(1,n(ctx.special_charge_required,1))
    return 0,math.floor(q/cost)+(ctx.special_lane_committed and 1 or 0)
end
function M.threshold(ctx)
    local q=max(0,n(ctx.special_charges,0));local cap=max(1,n(ctx.special_max_charges,6))
    local important=ctx.monster or ctx.captain_like or ctx.hard_armor or ctx.high or ctx.disabler
    local value=important and .08 or .22
    if q<=2 then value=value+(important and .08 or .22) elseif q<cap*.65 then value=value+.06 end
    return value
end
function M.new_spends(state,ctx)
    local paid=ctx.special_lane_committed and state.path and state.path[1]
        and state.path[1]._sms_special_lane and 1 or 0
    return max(0,n(state.spent,0)-paid)
end
function M.cost(state,ctx)
    local spent=M.new_spends(state,ctx)
    local q=max(0,n(ctx.special_charges,0))
    local tweak=ctx.weapon_template and ctx.weapon_template.weapon_special_tweak_data or {}
    local delay=max(0,n(tweak.cooldown,1)+n(tweak.active_duration,4))
    -- Bounded opportunity-price, not a claim about precise future regeneration/HP damage.
    local passive=(M.native and M.native.per_charge or .05)*spent*max(1,n(ctx.special_charge_required,1))/max(1,1+.05*q)
    local scarcity=spent/max(1,q)
    return min(.40,passive+min(.16,delay*.012*spent)+.08*scarcity)
end
function M.admit(state,ctx,baseline)
    local spent=M.new_spends(state,ctx)
    if spent<=0 then return true,'normal-or-paid' end
    local first=state.path and state.path[1]
    local live_spends=state.special_balance==nil and spent
        or (first and first._sms_special_lane and not ctx.special_lane_committed and 1 or 0)
    if live_spends*max(1,n(ctx.special_charge_required,1))>n(ctx.special_charges,0) then return false,'charges' end
    if not baseline or n(baseline.score,0)<=0 then return false,'no-normal-comparison' end
    local threshold=M.threshold(ctx)
    local gain=n(state.score,0)/baseline.score-1
    -- No future power activation after the focus victim is already dead.
    if state.first_lethal_step and state.first_lethal_step<#(state.path or {}) then
        for i=state.first_lethal_step+1,#state.path do
            if state.path[i]._sms_special_lane then return false,'post-kill-spend' end
        end
    end
    if gain<threshold then return false,'benefit-too-small' end
    return true,'native-comparison',gain
end
function M.fallback(ctx,normal_hits,special_hits,attack_ratio)
    if ctx.special_lane_committed then return true,'already-paid' end
    local _,budget=M.reserve(ctx);if budget<1 then return false,'charges' end
    local nh,sh=n(normal_hits,nil),n(special_hits,nil)
    -- A relative power hint alone is not proof of HP breakpoints.
    if not nh or not sh or sh<=0 or nh<=sh then return false,'no-verified-breakpoint' end
    if nh>4 and not (ctx.monster or ctx.hard_armor or ctx.captain_like) then return false,'far-breakpoint' end
    return nh/sh-1>=M.threshold(ctx),'verified-breakpoint-fallback'
end
function M.validate(ctx,edge,choice)
    if ctx.special_lane_committed then return true,'already-paid' end
    local _,budget=M.reserve(ctx);if budget<1 then return false,'charges' end
    local e=edge and edge._sms_economy19
    if e and e.target== (ctx.status and ctx.status.unit) and e.charges==ctx.special_charges
        and math.abs(n(e.hp,-1)-n(ctx.target_health,-2))<=max(1,n(ctx.target_health,0)*.08)
        and n(ctx.now,0)-n(e.at,-100)<.25 then return true,e.reason end
    return false,'stale-or-missing-evidence'
end
local function chain_t(chain,used)
    if type(chain)~='table' then return nil end
    local t=chain.chain_time
    if type(t)=='table' then t=t[used] or t.default end
    return n(t,nil)
end
function M.variants(edge,action,ctx)
    if not p3(ctx) then return nil end
    local wt=ctx.weapon_template;local actions=wt and wt.actions
    local w=actions and (actions[edge.start_action or ''] or actions[edge.source_action or ''] or actions[ctx.root_action or ''])
    if not w or w.kind~='windup' then return nil end
    local base=chain_t(edge.entry,edge.chain_key) or n(edge.prep_time,.35)
    local e=copy(edge);e._sms_charge_baseline=base;e._sms_charge_hold=base
    e._sms_charge_level=nil;e._sms_auto_completed=false;e._sms_future_stacks19=0
    local owns=false
    for _,key in ipairs(wt.buffs and wt.buffs.on_equip or {}) do
        if key=='windup_increases_special_power_default_parent' then owns=true end
    end
    if edge.kind~='heavy' or not edge._sms_special_lane or not M.native or not owns then return {e} end
    local start=0
    for _,c in pairs(w.allowed_chain_actions or {}) do start=max(start,chain_t(c,edge.start_chain_key or 'start_attack_special') or 0) end
    if start<=0 or start==math.huge then return {e} end
    local interval=n(w.proc_time_interval,.25)
    if interval<=0 then return {e} end
    local out={};local seen={}
    local in_current_windup=not edge.start_action and edge.source_action==ctx.root_action
    local elapsed=in_current_windup and math.max(0,n(ctx.root_elapsed,0)) or 0
    local observed=in_current_windup and math.max(0,n(ctx.power_live_stacks19,0)) or 0
    -- Small scheduling margin: event/replication order is not an extra fabricated stack.
    for i=1,M.native.max_stacks do
        local hold=max(base,start+(i-1)*interval+.025,elapsed)
        local effective=min(M.native.max_stacks,max(i,observed,
            elapsed>=start and math.floor((elapsed-start)/interval+1+1e-8) or 0))
        local danger=n(ctx.imminent_tti,99)
        if not seen[effective] and (i==1 or hold-elapsed+.2<danger) then
            local v=copy(e);v._sms_charge_hold=hold;v._sms_future_stacks19=effective
            out[#out+1]=v;seen[effective]=true
        end
    end
    return #out>0 and out or {e}
end
function M.project_stats(stats,ctx,opts)
    if not p3(ctx) or not M.native or ctx.power_live_stacks19==nil then return stats end
    local edge=opts and opts.edge or {}
    local future=n(edge._sms_future_stacks19,0)
    local spent=max(0,n(edge._sms_projected_spend19,0))
    local out=copy(stats)
    out.melee_power_level_modifier=n(stats and stats.melee_power_level_modifier,0)
        +(future-ctx.power_live_stacks19)*M.native.per_stack-spent*max(1,n(ctx.special_charge_required,1))*M.native.per_charge
    return out
end
return M
