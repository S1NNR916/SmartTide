-- HOTFIX17: one-setting, reversible, opt-in Hub trials. Mission FPS is noisy
-- observational evidence, NOT a causal benchmark. No IO from observe().
local M={VERSION=1}
local function num(v,d) v=tonumber(v);return v and v==v and math.abs(v)<1e12 and v or d end
local function attempt_key(signature,id,value)
    local h=7;for i=1,#signature do h=(h*31+signature:byte(i))%2147483647 end
    return tostring(h)..':'..#signature..'|'..id..'>'..tostring(value)
end
M.attempt_key=attempt_key
local function copy(t) local out={};for k,v in pairs(t or {}) do out[k]=type(v)=='table' and copy(v) or v end;return out end
local function mean(rows)
    local out={avg=0,low1=0,low01=0,hitch_min=0,n=#rows}
    for _,s in ipairs(rows) do for _,k in ipairs({'avg','low1','low01','hitch_min'}) do out[k]=out[k]+num(s[k],0) end end
    if #rows>0 then for _,k in ipairs({'avg','low1','low01','hitch_min'}) do out[k]=out[k]/#rows end end
    local variance=0;for _,s in ipairs(rows) do variance=variance+(s.avg-out.avg)^2 end
    out.sd=#rows>1 and math.sqrt(variance/(#rows-1)) or 0
    return out
end
local function sample(s)
    if type(s)~='table' or s.qualified~=true or not s.id or not s.signature or not s.group
        or s.group:find('unknown',1,true) or s.mutators_known~=true
        or num(s.avg,0)<=0 or num(s.low1,0)<=0 or num(s.low01,0)<=0 then return nil end
    return {id=tostring(s.id),signature=s.signature,group=s.group,mutators_known=true,
        avg=s.avg,low1=s.low1,low01=s.low01,hitch_min=num(s.hitch_min,0),
        seconds=num(s.seconds,0),count=num(s.count,0),qualified=true}
end
local function healthy(m,o,margin)
    margin=margin or 1
    return m.avg>=o.target*margin and m.low1>=o.target*o.low_ratio*margin
        and m.low01>=o.target*o.low01_ratio*margin and m.hitch_min<=o.max_hitches
end
M.mean=mean
-- Mission-map-independent fallback is permitted only in AUTO mode and only
-- for like-for-like render signature, protected options and mutators. It is
-- observational: acceptance remains stricter than a same-map paired trial.
local function broad_key(group)
    if type(group)~='string' then return nil end
    local rest=group:match('^[^|]+|(.+)$')
    if not rest or rest:find('unknown',1,true) then return nil end
    return rest
end
M.broad_key=broad_key
function M.similar_baseline(a,b)
    if not a or not b or a.signature~=b.signature or
        broad_key(a.group)~=broad_key(b.group) or not broad_key(a.group) then return false end
    local sec=num(a.seconds,0)/math.max(1,num(b.seconds,0))
    -- Across maps, two sufficiently long missions can be compared as
    -- distributions, even if their durations differ (no absolute frames).
    if sec<.45 or sec>2.2 or num(a.seconds,0)<300 or num(b.seconds,0)<300 then return false end
    for _,v in ipairs({{'avg',.11},{'low1',.17},{'low01',.23}}) do
        local left,right=num(a[v[1]],0),num(b[v[1]],0)
        if math.abs(left-right)>math.max(2,math.min(left,right)*v[2]) then return false end
    end
    return math.abs(num(a.hitch_min,0)-num(b.hitch_min,0))<=1
end
function M.new(deps)
    local api={}
    local state={schema=1,serial=0,completed=0,baseline={},history={},attempted={},stats={},seen={}}
    local staged={};local loaded=false;local dirty=false;local error_text=nil;local decision='waiting for Hub';local rollback_requested=false
    local store=deps.store
    local function count(k,n) state.stats[k]=(state.stats[k] or 0)+(n or 1);dirty=true end
    local function emit(kind,...) if deps.event then deps.event('AUTO17_'..kind,...) end end
    local function persist()
        local ok,err=store:save(state)
        if ok then dirty=false;error_text=nil else error_text=tostring(err);decision='IO fault; automatic changes paused' end
        return ok
    end
    local function history(entry)
        state.history[#state.history+1]=copy(entry)
        while #state.history>16 do table.remove(state.history,1) end
    end
    local function ingest(raw)
        local s=sample(raw)
        if state.seen[tostring(raw.id)] then return end
        state.seen[tostring(raw.id)]=true
        local n=0;for _ in pairs(state.seen) do n=n+1 end
        if n>64 then state.seen={};state.seen[tostring(raw.id)]=true end
        state.completed=state.completed+1;dirty=true
        if not s then count('observational_skipped');return end
        count('qualified_missions')
        local p=state.pending
        if p then
            if p.phase~='APPLIED' then return end
            if s.signature~=p.after.signature then p.conflict=true;count('configuration_conflicts');return end
            p.waited=(p.waited or 0)+1
            if s.group==p.group or (p.match_key and broad_key(s.group)==p.match_key) then
                local duration_ok=true
                for _,b in ipairs(p.baseline) do
                    local ratio=s.seconds/math.max(1,b.seconds)
                    local lo,hi=p.match_key and .45 or .75,p.match_key and 2.2 or 1.33
                    if ratio<lo or ratio>hi or (p.match_key and s.seconds<300) then duration_ok=false end
                end
                if duration_ok then
                    p.samples[#p.samples+1]=s;count('matched_trial_missions')
                    if p.match_key and s.group~=p.group then count('crossmap_trial_missions') end
                else count('duration_mismatch') end
            else count('unmatched_trial_missions') end
        else
            state.baseline[#state.baseline+1]=s
            while #state.baseline>8 do table.remove(state.baseline,1) end
        end
    end
    function api:observe(s)
        if type(s)~='table' or not s.id then return false end
        -- Called only once per measurement. No filesystem work in combat.
        if loaded then ingest(s) else staged[#staged+1]=copy(s);if #staged>16 then table.remove(staged,1) end end
        return true
    end
    local function finish(verdict,reason,delta)
        local p=state.pending
        local entry={id=p.id,setting=p.change.id,old=p.change.old,new=p.change.new,
            direction=p.direction,verdict=verdict,reason=reason,baseline=mean(p.baseline),
            trial=mean(p.samples or {}),deltas=delta or {},group=p.group,
            evidence='matched-observational-not-causal',sample_count=#(p.samples or {})}
        history(entry);count(verdict=='ACCEPTED' and 'accepted' or 'rolled_back')
        if verdict=='ROLLED_BACK' then count('rejected') end
        state.attempted[attempt_key(p.before.signature,p.change.id,p.change.new)]=true
        local n=0;for _ in pairs(state.attempted) do n=n+1 end
        if n>48 then state.attempted={} end
        state.baseline=verdict=='ACCEPTED' and copy(p.samples) or {}
        state.last_trial=copy(p);state.last_trial.phase=verdict
        state.pending=nil;state.last_change_mission=state.completed
        decision=verdict..': '..reason;emit(verdict,entry.id,entry.setting,reason,
            delta and delta.avg or 'N/A',delta and delta.low1 or 'N/A',delta and delta.low01 or 'N/A')
        persist()
    end
    local function rollback(reason,delta)
        local p=state.pending;if not p then return false end
        local actual=deps.snapshot()
        -- Never clobber a manual edit (including protected options).
        if actual.signature~=p.before.signature and (not p.after or actual.signature~=p.after.signature) and actual.signature~=p.change.expected_signature then
            p.conflict=true;decision='manual/external edit: rollback not applied';count('rollback_conflicts');persist();return false
        end
        if actual.signature~=p.before.signature then
            local ok,err=deps.apply(p.change.id,p.change.old)
            if not ok then decision='rollback retry: '..tostring(err);error_text=decision;return false end
            actual=deps.snapshot()
            if actual.signature~=p.before.signature then decision='rollback verification failed';error_text=decision;return false end
        end
        finish('ROLLED_BACK',reason,delta);rollback_requested=false;return true
    end
    function api:request_rollback() rollback_requested=true;return 'Rollback queued for a quiet Hub; manual conflicts are never overwritten.' end
    function api:tick(o,quiet,allow_new)
        if quiet~=true then return false end
        if not loaded then
            local raw,err=store:load()
            if not raw then error_text=err;decision='backup unavailable; read only';return false end
            if raw.schema~=nil and raw.schema~=1 then error_text='unknown trial schema';return false end
            if raw.schema==1 then
                -- Own bounded codec already validates types; semantic shape still matters.
                if type(raw.baseline)~='table' or type(raw.stats)~='table' or type(raw.history)~='table'
                    or type(raw.attempted)~='table' or type(raw.seen)~='table' then error_text='invalid trial schema';return false end
                if not num(raw.completed,nil) or not num(raw.serial,nil) then error_text='invalid counters';return false end
                for _,v in pairs(raw.stats) do if not num(v,nil) then error_text='invalid statistics';return false end end
                local p=raw.pending
                if p and (type(p)~='table' or type(p.before)~='table' or type(p.before.signature)~='string'
                    or type(p.change)~='table' or type(p.change.id)~='string' or p.change.old==nil
                    or type(p.samples)~='table' or type(p.baseline)~='table' or #p.baseline~=2
                    or p.phase=='APPLIED' and (type(p.after)~='table' or type(p.after.signature)~='string')) then
                    error_text='invalid pending transaction';return false
                end
                state=raw
            end
            loaded=true
            for _,s in ipairs(staged) do ingest(s) end;staged={}
        end
        if dirty and not persist() then return false end
        local p=state.pending
        if p then
            if p.conflict then
                local current=deps.snapshot()
                if rollback_requested and (current.signature==p.before.signature or p.after and current.signature==p.after.signature) then
                    p.conflict=nil
                    return rollback('explicit safe rollback after conflict')
                end
                decision='configuration conflict: automatic trial suspended';return false
            end
            if p.phase~='APPLIED' then return rollback('recovery of interrupted apply') end
            if rollback_requested or o.mode~='auto' then return rollback(rollback_requested and 'manual rollback' or 'AUTO disabled') end
            local actual=deps.snapshot()
            if actual.signature~=p.after.signature then p.conflict=true;count('configuration_conflicts');persist();decision='manual edit; trial paused';return false end
            if (p.waited or 0)>=8 and #p.samples<2 then return rollback('no comparable pair within 8 qualified missions') end
            if #p.samples<2 then decision='trial awaits two matched missions';return false end
            local b,a=mean(p.baseline),mean(p.samples)
            local delta={avg=a.avg-b.avg,low1=a.low1-b.low1,low01=a.low01-b.low01,hitches=a.hitch_min-b.hitch_min,
                baseline_n=#p.baseline,trial_n=#p.samples,observational=true}
            local tolerance=math.max(2,b.avg*.03,1.5*math.sqrt(b.sd*b.sd/math.max(1,b.n)+a.sd*a.sd/math.max(1,a.n)))
            local keep
            if p.direction=='up' then
                keep=healthy(a,o,1) and delta.avg>=-math.max(3,b.avg*.05)
                    and delta.low1>=-math.max(2,b.low1*.05) and delta.low01>=-math.max(2,b.low01*.05)
                    and delta.hitches<=.5
            else
                keep=delta.avg>=tolerance and delta.low1>=-1 and delta.low01>=-1 and delta.hitches<=.5
                if not keep and healthy(a,o,1) and not healthy(b,o,1) then
                    keep=delta.avg>=1 and delta.low01>=1 and delta.low1>=0 and delta.hitches<=0
                end
            end
            if p.match_key then
                -- Two different maps are weaker evidence: accept only a clear
                -- improvement of actual 1%-low without harming deep tails.
                if p.direction=='down' then
                    keep=keep and delta.avg>=3.0 and delta.low1>=1.0 and delta.low01>=-.75
                else
                    keep=keep and delta.low1>=-0.5 and delta.low01>=-0.5
                end
            end
            if keep and p.match_key then
                -- Cross-map baseline is only a candidate generator. Verification
                -- MUST use one trial on EACH original map, not two easier maps.
                local matched={}
                local pairs_ok=true
                for _,old in ipairs(p.baseline) do
                    local found=nil
                    for i,new in ipairs(p.samples) do
                        if not matched[i] and new.group==old.group then found=i;break end
                    end
                    if not found then pairs_ok=false;break end
                    matched[found]=true
                    local new=p.samples[found]
                    if p.direction=='down' then
                        if new.avg-old.avg<1.0 or new.low1-old.low1<0 or new.low01-old.low01<-.75 then pairs_ok=false end
                    else
                        if new.low1-old.low1<-.5 or new.low01-old.low01<-.5 then pairs_ok=false end
                    end
                end
                if not pairs_ok then
                    keep=false;count('crossmap_pair_rejected')
                end
            end
            if keep then finish('ACCEPTED',p.direction=='up' and 'quality increase retained floors' or 'measured improvement above noise threshold',delta);return true end
            return rollback('trial did not satisfy FPS/frametime acceptance',delta)
        end
        if rollback_requested then rollback_requested=false;decision='no pending trial';return false end
        if o.mode~='auto' then decision='monitor/advice only';return false end
        if allow_new==false then decision='waiting for journal/model readiness';return false end
        if state.last_change_mission and state.completed<=state.last_change_mission then decision='one change per mission boundary';return false end
        local snapshot=deps.snapshot();local groups={};local selected
        for _,s in ipairs(state.baseline) do
            if s.signature==snapshot.signature then
                groups[s.group]=groups[s.group] or {};local list=groups[s.group];list[#list+1]=s
                if #list>=2 then selected=list end
            end
        end
        local rows,match_key
        if selected then rows={selected[#selected-1],selected[#selected]}
        else
            -- Relax only the map, never modifiers, render signature, quality,
            -- protected options or texture. Require comparable FPS and length.
            for i=#state.baseline,2,-1 do
                local right=state.baseline[i]
                if right.signature==snapshot.signature then
                    for j=i-1,1,-1 do
                        local left=state.baseline[j]
                        if left.signature==snapshot.signature and M.similar_baseline(left,right) then
                            rows={left,right};match_key=broad_key(left.group);break
                        end
                    end
                end
                if rows then break end
            end
            if not rows then decision='need two like-for-like mission samples (including safe cross-map)';return false end
        end
        local d=rows[1].seconds/math.max(1,rows[2].seconds)
        if d<(match_key and .45 or .75) or d>(match_key and 2.2 or 1.33) then decision='baseline mission durations not comparable';return false end
        local b=mean(rows);local direction
        if healthy(b,o,1.10) then direction='up' elseif not healthy(b,o,1) then direction='down'
        else decision='inside FPS hysteresis band';return false end
        if (o.strategy=='raise_only' and direction=='down') or (o.strategy=='top_down' and direction=='up') then decision='direction disabled by selected strategy';return false end
        local change=deps.candidate(direction,rows,state.attempted)
        if not change then decision='no safe untested allowlisted single-setting step';return false end
        if match_key then count('crossmap_baselines') end
        local id=(state.serial or 0)+1;state.serial=id
        local txn={id=id,phase='PREPARED',direction=direction,change=copy(change),before=copy(snapshot),
            baseline=copy(rows),group=rows[1].group,match_key=match_key,samples={},waited=0}
        state.pending=txn;dirty=true
        -- This verified FILE checkpoint precedes ALL renderer changes.
        if not persist() then state.pending=nil;return false end
        local ok,err=deps.apply(change.id,change.new)
        txn.after=deps.snapshot()
        if not ok or txn.after.protected~=txn.before.protected or txn.after.signature~=change.expected_signature then
            -- Expected post snapshot retained so a partial application can be restored.
            txn.phase='APPLY_FAILED';dirty=true;persist();return rollback('native apply failed: '..tostring(err))
        end
        txn.phase='APPLIED';count('tested');count(direction=='up' and 'tested_up' or 'tested_down')
        if not persist() then rollback('cannot persist applied transaction');return false end
        state.last_change_mission=state.completed;dirty=true
        decision='trial '..id..' '..change.id..' '..direction..(match_key and ' cross-map observational' or ' same-map')..': awaiting matched missions'
        emit('TEST',id,change.id,change.old,change.new,rows[1].id,rows[2].id)
        persist();return true
    end
    function api:status()
        return {schema=1,loaded=loaded,decision=decision,error=error_text,
            backup_generation=store.generation,backup_file=store.path,stats=copy(state.stats),
            pending=state.pending and copy(state.pending),last_trial=state.last_trial and copy(state.last_trial),
            history=copy(state.history),baseline_count=#state.baseline,completed_missions=state.completed,
            evidence='matched mission comparisons are observational; not proof of causation'}
    end
    return api
end
return M
