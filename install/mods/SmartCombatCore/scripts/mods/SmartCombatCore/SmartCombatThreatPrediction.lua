-- HOTFIX146_12: bounded projection of the EXISTING native Core scanner.
-- No new native query, player input owner, camera movement or invented ACK.
local M = {}
local time_next21
function M.set_time_contract_next21(clock) time_next21=clock end
local function valid(n)
    n=tonumber(n)
    return n and n==n and n~=math.huge and n~=-math.huge and n or nil
end
local function remaining(rec,now,max_age)
    if type(rec)~='table' or rec.alive==false or rec.recovering==true or rec.phase14609=='RECOVERING'
        or (rec.family=='melee' and rec.native_target_role14613=='ALLY_CONFIRMED')
        or rec.committed~=true or rec.intersects~=true then return nil,'NOT_COMMITTED' end
    local seen=valid(rec.last_seen_t)
    now=valid(now)
    if not seen or not now or now<seen or now-seen>(max_age or 0.25) then
        return nil,'STALE_OBSERVATION'
    end
    local tti=valid(rec.tti)
    if not tti or tti<=0 or tti>10 then return nil,'NO_NATIVE_TTI' end
    local age=now-seen
    if rec.tti_domain~=nil then
        age=time_next21 and time_next21:record_elapsed(rec,now) or nil
        if age==nil then return nil,'CLOCK_UNKNOWN' end
    end
    local left=tti-age
    if left<=0 then return nil,'DEADLINE_EXPIRED' end
    return left,nil
end
M.remaining146=remaining
-- HOTFIX146_14: Missing native BLOCK ACK is not permission to issue a late
-- dodge based on the stored original TTI. Require fresh attack evidence and
-- time remaining AFTER observation age, with the same Core clock.
function M.block_fallback14614(rec,now,max_tti)
    if not rec or rec.target_me~=true or rec.hard_disabler==true
        or rec.native_target_role14613=='ALLY_CONFIRMED'
        or rec.family~='melee' then return nil,'NO_BLOCKABLE_LOCAL_MELEE' end
    local left,why=remaining(rec,now,0.10)
    if not left then return nil,why end
    if left> (valid(max_tti) or 0.35) then return nil,'NOT_IMMINENT' end
    return left,'FRESH_MELEE_FALLBACK_WINDOW'
end

-- Full bounded traversal of records ALREADY SCANNED by Core. The 16-record
-- budget still bounds expensive policy evaluation below; the cheap projection
-- may not silently call the area safe while an urgent record is at position 17+.
-- Hard cap matches the existing 180-enemy scanner envelope with headroom for
-- projectile records. Any overflow is explicitly UNCERTAIN, never CLEAR.
local MAX_NATIVE_RECORDS=192

-- Counts use the same strict main-clock gate for every family. A melee
-- attack on an ally belongs to interception, not to local defensive timing.
function M.local_attack_window14617(records,now)
    if type(records)~='table' or not valid(now) then return nil,0 end
    local earliest,count=nil,0
    for i=1,math.min(#records,MAX_NATIVE_RECORDS) do
        local left=remaining(records[i],now)
        if left then
            count=count+1
            if not earliest or left<earliest then earliest=left end
        end
    end
    return earliest,count
end

function M.block_fallback_choice14615(records,original,now,max_tti)
    local best_left=M.block_fallback14614(original,now,max_tti)
    local best=best_left and original or nil
    if type(records)=='table' then
        for i=1,math.min(#records,MAX_NATIVE_RECORDS) do
            local candidate=records[i]
            local left=M.block_fallback14614(candidate,now,max_tti)
            if left and (not best_left or left<best_left) then
                best,best_left=candidate,left
            end
        end
    end
    return best
end
function M.project(records,now,max_records)
    local result={count=0,imminent=0,soon=0,hard=0,reliable=0,
        heuristic=0,nearest=nil,next_after=nil,windows={},clear=true,uncertain=false,
        scanned=0,limit=MAX_NATIVE_RECORDS}
    if type(records)~='table' or not valid(now) then
        result.uncertain=true;result.clear=false;return result
    end
    -- The caller's old 16/20 cap is a cost hint, NOT a safety ceiling.
    local n=math.min(#records,MAX_NATIVE_RECORDS)
    result.scanned=n
    if #records>n then result.uncertain=true end
    for i=1,n do
        local rec=records[i]
        if type(rec)=='table' and rec.alive~=false and rec.recovering~=true
            and rec.committed==true and rec.intersects==true
            and rec.phase14609~='RECOVERING'
            and not (rec.family=='melee' and rec.native_target_role14613=='ALLY_CONFIRMED') then
            local hard=rec.hard_disabler==true or rec.family=='hound' or
                rec.family=='trapper' or rec.family=='mutant'
            if hard or rec.family=='melee' then
                local tti,why=remaining(rec,now,0.25)
                if why=='STALE_OBSERVATION' or why=='NO_NATIVE_TTI'
                    or why=='DEADLINE_EXPIRED' or why=='CLOCK_UNKNOWN' then
                    result.uncertain=true
                elseif tti then
                    result.count=result.count+1
                    if hard then result.hard=result.hard+1 end
                    local src=tostring(rec.timing_source or '')
                    local reliable=(src:find('scratchpad',1,true) or
                        src:find('native',1,true) or src:find('fixed',1,true))~=nil
                    if reliable then result.reliable=result.reliable+1
                    else result.heuristic=result.heuristic+1 end
                    if not result.nearest or tti<result.nearest then
                        result.next_after=result.nearest;result.nearest=tti
                    elseif not result.next_after or tti<result.next_after then
                        result.next_after=tti
                    end
                    if tti<=0.48 then result.imminent=result.imminent+1
                    elseif tti<=1.15 then result.soon=result.soon+1 end
                    -- Insertion into eight nearest verified deadlines. O(8)
                    -- bounded table shifts; no full sort or native scan.
                    local windows=result.windows
                    local where=#windows+1
                    for j=1,#windows do
                        if tti<windows[j].tti then where=j;break end
                    end
                    if where<=8 then
                        for j=math.min(#windows+1,8),where+1,-1 do windows[j]=windows[j-1] end
                        windows[where]={tti=tti,hard=hard,reliable=reliable,
                            family=tostring(rec.family or 'unknown')}
                    end
                end
            end
        end
    end
    result.clear=result.count==0 and not result.uncertain
    return result
end

function M.response146(rec,now,context)
    context=type(context)=='table' and context or nil
    if type(rec)~='table' or not rec.unit or rec.alive==false then
        return 'UNKNOWN','NO_NATIVE_THREAT_RECORD'
    end
    local seen=valid(rec.last_seen_t);now=valid(now)
    if not seen or not now or now<seen or now-seen>0.25 then
        return 'UNKNOWN','STALE_NATIVE_THREAT'
    end
    if rec.committed~=true or rec.intersects~=true then
        return 'NO_CONFIRMED_INCOMING','ATTACK_NOT_INTERSECTING'
    end
    local tti,why=remaining(rec,now,0.25)
    if not tti then
        return 'UNKNOWN',why=='DEADLINE_EXPIRED' and 'ATTACK_DEADLINE_EXPIRED'
            or 'COMMITTED_TTI_UNKNOWN'
    end
    if context and context.manual_takeover==true then
        return 'MANUAL_YIELD','PHYSICAL_OWNER'
    end
    local first=context and valid(context.first_effect_s)
    local guard=context and valid(context.defense_start_s)
    local fire=context and context.fire_admitted==true
        and first and first>=0 and context.effect_can_interrupt==true
    local defense=context and context.defense_admitted==true and guard and guard>=0
    if defense and guard<tti and (not fire or first>=tti) then
        return 'DEFEND_CANDIDATE','DEFENSE_EARLIER_THAN_IMPACT'
    end
    if fire and first<tti and (not defense or first<=guard) then
        return 'INTERCEPT_CANDIDATE','LEGAL_INTERRUPT_EARLIER_THAN_IMPACT'
    end
    if fire and first<tti then
        return 'INTERCEPT_CANDIDATE','LEGAL_INTERRUPT_WITHIN_WINDOW'
    end
    if defense and guard<tti then
        return 'DEFEND_CANDIDATE','DEFENSE_WITHIN_WINDOW'
    end
    if fire or defense then return 'NO_TIMELY_ACTION','VERIFIED_RESPONSE_LATE' end
    return 'UNKNOWN','NO_VERIFIED_RESPONSE_CLOCK'
end

-- Shared read-only bridge; only the actual Core scanner provides attack data.
function M.global_rank146(record,now,policy)
    if type(record)~='table' or not record.unit or record.alive==false then return nil end
    local seen=valid(record.last_seen_t)
    now=valid(now)
    if not seen or not now or now<seen or now-seen>0.25 then return nil end
    if type(policy)~='table' or type(policy.evaluate)~='function' then return nil end
    local left=remaining(record,now,0.25)
    -- Valid but unknown TTI is not a predicted impact; policy may still
    -- rank its ENEMY TYPE, but not as a certified imminent hit.
    local score,reason,tier,zone=policy.evaluate({
        name=record.name,tags=record.tags,distance=record.distance,
        family=record.family,action=record.action,
        committed=record.committed==true,target_me=record.target_me==true,
        intersects=record.intersects==true,tti=left,
        timing_confidence=left and record.timing_confidence or nil,
        safe_burster=record.family=='burster' and record.safe_burster or false})
    if not valid(score) or not valid(tier) then return nil end
    return {unit=record.unit,score=score,reason=reason,tier=tier,zone=zone,
        native_tti=left,
        tti_evidence=left and (record.timing_confidence or 'UNVERIFIED_TIME')
            or 'NO_FRESH_CONFIRMED_TTI',
        observed_at=seen,fresh=true,evidence='NATIVE_THREAT_CACHE_ONLY'}
end
function M.best_global146(records,now,policy,cap)
    if type(records)~='table' then return nil end
    local result=nil
    local function consider(rec)
        local r=M.global_rank146(rec,now,policy)
        if r and (not result or r.tier>result.tier
            or (r.tier==result.tier and (r.score>result.score
                or (r.score==result.score and r.tier>=4 and r.native_tti
                    and (not result.native_tti or r.native_tti<result.native_tti))))) then
            -- Native-imminent targets commonly saturate the priority score
            -- to 100. Within one trusted tier, EARLIER actual impact wins.
            result=r
        end
    end
    local n=math.min(#records,math.min(16,math.max(1,valid(cap) or 16)))
    for i=1,n do consider(records[i]) end
    -- The cached deadline index is created by the SAME scanner and contains
    -- all confirmed urgent events beyond the first 16. Only a bounded prefix
    -- of its two earliest-time buckets needs an expensive policy evaluation.
    local groups=records.deadlines14609
    if type(groups)=='table' then
        for g=1,2 do
            local bucket=groups[g]
            if type(bucket)=='table' then
                for j=1,math.min(#bucket,4) do
                    local rec=bucket[j]
                    local already_ranked=false
                    for i=1,n do
                        if records[i]==rec then already_ranked=true;break end
                    end
                    if not already_ranked then consider(rec) end
                end
            end
        end
    elseif #records>n then
        -- Compatibility with pre-indexed test harnesses: only a cheap scan
        -- finds the earliest eligible late disabler, then one policy call.
        local pick,pick_tti
        for i=n+1,math.min(#records,MAX_NATIVE_RECORDS) do
            local rec=records[i]
            local hard=rec and (rec.hard_disabler==true or rec.family=='hound'
                or rec.family=='mutant' or rec.family=='trapper')
            local left=hard and remaining(rec,now,0.25)
            if left and left<=1.15 and (not pick_tti or left<pick_tti) then
                pick,pick_tti=rec,left
            end
        end
        if pick then consider(pick) end
    end
    return result
end
return M
