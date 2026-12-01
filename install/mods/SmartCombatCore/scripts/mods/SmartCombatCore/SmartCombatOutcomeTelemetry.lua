-- Single-owner, local-only evidence correlation for melee and ranged outcomes.
-- An unpaired shot is UNKNOWN, not a proved miss. Sweep 0 contacts is a
-- confirmed no-contact window only for the LOCAL player's completed sweep.
local M={}
local function finite(v,def)
    v=tonumber(v)
    return v and v==v and v~=math.huge and v~=-math.huge and v or def
end
function M.new(probability, opts)
    opts=opts or {}
    local time=opts.now or function()
        local t=rawget(_G,'Managers')
        t=t and t.time
        if t and type(t.time)=='function' then
            local ok,v=pcall(t.time,t,'main')
            if ok then return finite(v,0) end
        end
        return 0
    end
    local shots, sweeps = {}, {}
    local stats={shot_confirmed=0,shot_unresolved=0,melee_hit=0,
        sweep_no_contact=0,sweep_aborted=0,sweep_ambiguous=0,unmatched_reports=0}
    local function unresolved(p,reason)
        stats.shot_unresolved=stats.shot_unresolved+1
        if probability and type(probability.observe)=='function' then
            -- Probability persists this as UNKNOWN; it never updates hit/miss.
            probability.observe(p.ctx,nil,reason)
        end
    end
    local function prune(now)
        for i=#shots,1,-1 do
            if now<shots[i].created then
                -- Monotonic game-clock discontinuity (mission change/respawn).
                -- Old contexts have no valid time relationship with new reports;
                -- discard without calling the adaptive observer at all.
                table.remove(shots,i)
                stats.clock_reset_shots146=(stats.clock_reset_shots146 or 0)+1
            elseif now>shots[i].expires then
                unresolved(shots[i],'shot-window-expired')
                table.remove(shots,i)
            end
        end
        for i=#sweeps,1,-1 do
            if now<sweeps[i].created then
                table.remove(sweeps,i)
                stats.clock_reset_swings146=(stats.clock_reset_swings146 or 0)+1
            elseif now>sweeps[i].expires then table.remove(sweeps,i) end
        end
    end
    local api={}
    function api.shot(target, ctx)
        if not target then return end
        local now=time();prune(now)
        if #shots>=32 then
            unresolved(shots[1],'shot-queue-saturation')
            table.remove(shots,1)
        end
        shots[#shots+1]={target=target,ctx=ctx,created=now,expires=now+0.95}
    end
    function api.swing(owner, target, ctx, action)
        if not owner then return end
        local now=time();prune(now)
        if #sweeps>=12 then table.remove(sweeps,1) end
        sweeps[#sweeps+1]={owner=owner,target=target,ctx=ctx,action=action,
            created=now,expires=now+1.20,confirmed_hit=false}
    end
    function api.report(victim, attacker, weakspot, damage, result, attack_type, local_unit)
        if not local_unit or attacker~=local_unit then return end
        local now=time();prune(now)
        if result~='damaged' and result~='died' then return end
        if (finite(damage,0) or 0)<=0 then return end
        local kind=tostring(attack_type or ''):lower()
        if kind:find('melee',1,true) then
            local candidate,n= nil,0
            for i=#sweeps,1,-1 do
                local p=sweeps[i]
                -- Only the intended target can receive target-specific hit
                -- credit. Unknown target + positive melee damage is not proof
                -- that the unknown proposed victim was hit by this sweep.
                if p.owner==local_unit and p.target==victim then
                    candidate=p;n=n+1
                    if n>1 then break end
                end
            end
            if n==1 then
                if not candidate.confirmed_hit then
                    candidate.confirmed_hit=true
                    probability.observe(candidate.ctx,true,'native_attack_report')
                    stats.melee_hit=stats.melee_hit+1
                end
                return
            end
        elseif kind:find('ranged',1,true) or kind:find('projectile',1,true)
            or kind:find('bullet',1,true) or kind:find('pellet',1,true) then
            local candidate,n=nil,0
            for i=1,#shots do
                local p=shots[i]
                if p.target==victim then
                    candidate=i;n=n+1
                    if n>1 then break end
                end
            end
            if n==1 then
                probability.observe(shots[candidate].ctx,true,'native_attack_report')
                stats.shot_confirmed=stats.shot_confirmed+1
                table.remove(shots,candidate)
                return
            end
        end
        stats.unmatched_reports=stats.unmatched_reports+1
    end
    function api.sweep_end(owner, action, hits, aborted)
        if not owner then return end
        local now=time();prune(now)
        -- Native action-name alone is not a swing id. Two overlapping sweeps
        -- with the same name cannot be correlated to this exit event. Discard
        -- both unresolved instead of training an invented hit/miss cohort.
        local count=0
        for i=#sweeps,1,-1 do
            local p=sweeps[i]
            if p.owner==owner and p.action==action then count=count+1 end
        end
        if count>1 then
            for i=#sweeps,1,-1 do
                local p=sweeps[i]
                if p.owner==owner and p.action==action then table.remove(sweeps,i) end
            end
            stats.sweep_ambiguous=stats.sweep_ambiguous+1
            return
        end
        for i=#sweeps,1,-1 do
            local p=sweeps[i]
            if p.owner==owner and p.action==action then
                if aborted==true then
                    stats.sweep_aborted=stats.sweep_aborted+1
                elseif (finite(hits,0) or 0)>0 then
                    local c={}
                    for k,v in pairs(p.ctx or {}) do c[k]=v end
                    c.scope='melee_sweep_any_contact'
                    probability.observe(c,true,'local_sweep_contact')
                elseif finite(hits,nil)==0 and not p.confirmed_hit then
                    -- Any-contact scope, distinct from selected-target accuracy.
                    local c={}
                    for k,v in pairs(p.ctx or {}) do c[k]=v end
                    c.scope='melee_sweep_any_contact'
                    probability.observe(c,false,'local_sweep_no_contact')
                    stats.sweep_no_contact=stats.sweep_no_contact+1
                end
                table.remove(sweeps,i)
                return
            end
        end
    end
    function api.summary()
        prune(time())
        local copy={}
        for k,v in pairs(stats) do copy[k]=v end
        copy.pending_shots=#shots;copy.pending_swings=#sweeps
        return copy
    end
    function api.reset()
        for i=1,#shots do unresolved(shots[i],'owner-reset') end
        shots={};sweeps={}
    end
    return api
end
return M
