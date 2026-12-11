-- Read-only policy over the existing Core scanner. All timestamps supplied by
-- consumers use main freshness; native durations retain their own clock domain.
local M = {}
local hard = {hound=true, mutant=true, trapper=true}
local recovery = {stopping=true, falling=true, landing=true, in_air_stagger=true,
    charged_past=true, grabbed_target=true, throwing=true, done=true,
    shot_finished=true, dragging=true}
local function finite(v)
    return type(v)=='number' and v==v and v>-math.huge and v<math.huge
end
local function disabling(r) return hard[r.family] or r.hard_disabler==true end

function M.phase(r, native_t)
    local sp = r.scratchpad
    if hard[r.family] and r.action_known and type(sp)=='table' then
        if sp.perception_component and sp.perception_component.target_unit and r.local_player14609
            and sp.perception_component.target_unit~=r.local_player14609 then return 'OBSERVED' end
        local state = r.family=='trapper' and sp.internal_state or sp.state
        if recovery[state] then return 'RECOVERING' end
        local opens
        if r.family=='mutant' and r.action=='charge' then
            if sp.charge_aborted then return 'RECOVERING' end
            if state=='navigating' then return 'PREPARING' end
            if state=='charging' then opens=sp.start_colliding_with_players_timing end
        elseif r.family=='hound' and r.action=='leap' and state=='starting' then
            opens=sp.start_duration
        elseif r.family=='trapper' and r.action=='shoot_net' and state=='aiming' then
            opens=sp.shoot_t
        end
        if finite(opens) and finite(native_t) and opens>native_t and opens-native_t<=3 then
            return 'ATTACK_WINDUP', opens-native_t
        end
    end
    if r.runtime_committed and r.intersects and finite(r.tti) and r.tti>0 then
        return r.tti<=0.30 and 'IMPACT_IMMINENT' or 'INTERSECTING'
    end
    if r.runtime_committed then return 'COMMITTED' end
    if r.preemptive then return 'PREPARING' end
    return 'OBSERVED'
end

function M.preparation(r, now)
    if not r or not finite(now) or not finite(r.last_seen_t) or now<r.last_seen_t
        or now-r.last_seen_t>0.25 or r.alive==false or not r.target_me
        or r.phase14609~='ATTACK_WINDUP' or not finite(r.opens_in14609) then return nil end
    local age=now-r.last_seen_t
    if r.opens_domain14609~=nil then
        age=M.time_next21 and M.time_next21:record_elapsed(r,now,'opens_domain14609','opens_seen_t14609') or nil
        if age==nil then return nil end
    end
    local left=r.opens_in14609-age
    if left>0 and left<=1.30 then return left end
end

-- Optional resource maintenance may yield before it writes synthetic inputs.
-- Keep emergency heat / Peril handling independent of threat prediction.
function M.defer_maintenance(core,now,emergency)
    if not core or core._active~=true or not finite(now) or emergency then return false end
    if core._auto_block_required and finite(core._block_hold_until)
        and now<core._block_hold_until then return true end
    if core._parry_request and finite(core._parry_request_t)
        and now>=core._parry_request_t and now-core._parry_request_t<=0.35 then return true end
    local rec=core._summary and core._summary.windup
    if M.preparation(rec,now)~=nil then return true end
    -- The critical path already scanned these records. In a committed
    -- sub-550ms impact window, postpone OPTIONAL Quell/vent/consumables,
    -- but never suspend emergency Peril handling (the caller opts out).
    local scan=finite(core._last_scan_t) and core._last_scan_t or nil
    if scan and now>=scan and now-scan<=0.25 then
        local choice=M.select(core._threat_ranked,now,16)
        if choice.record and choice.tti and choice.tti<=0.55 then return true end
    end
    return false
end

function M.age_phase(r,now)
    if not r or not finite(now) or not finite(r.last_seen_t) or now<r.last_seen_t
        or now-r.last_seen_t>0.25 or r.alive==false then return 'EXPIRED' end
    return r.phase14609 or 'OBSERVED'
end

local function eligible(r, now)
    if type(r)~='table' or not r.unit or r.alive==false or r.recovering
        or r.phase14609=='RECOVERING' or r.committed~=true or r.intersects~=true
        or r.native_target_role14613=='ALLY_CONFIRMED' and r.family=='melee'
        or not finite(r.last_seen_t) or not finite(r.tti) or r.tti<=0 or r.tti>2.5 then return end
    local age=now-r.last_seen_t
    if age<0 or age>0.25 then return nil end
    local duration_age=age
    if r.tti_domain~=nil then
        duration_age=M.time_next21 and M.time_next21:record_elapsed(r,now) or nil
        if duration_age==nil then return nil end
    end
    local left=r.tti-duration_age
    if left>0 then return left end
end

function M.preferred(core,unit,now)
    local pick=core and core._survival_decision14608
    local rec=pick and pick.record
    return core and core._active==true and rec and rec.unit==unit and finite(now)
        and (not HEALTH_ALIVE or HEALTH_ALIVE[unit])
        and core._threat_cache and core._threat_cache[unit]==rec
        and pick.observed14609==rec.last_seen_t and eligible(rec,now) or nil
end

-- For large scans order references once, separately for each severity bonus.
-- Within either class score is monotone in remaining time. Stable ties use
-- player distance then the original side enumeration. No new unit queries.
local function earlier(a,b)
    -- index() records one source-correct remaining duration per candidate.
    -- Sorting must not repeat protected native clock reads for each pair.
    local ad,bd=a._survival_sort_tti_next21,b._survival_sort_tti_next21
    if ad~=bd then return ad<bd end
    local da=finite(a.distance) and a.distance or math.huge
    local db=finite(b.distance) and b.distance or math.huge
    if da~=db then return da<db end
    return (a.scan_order14609 or 0)<(b.scan_order14609 or 0)
end
function M.index(records,now)
    records.deadlines14609=nil
    if #records<=16 then return end
    local groups={{},{}}
    for i=1,#records do
        local r=records[i]
        local left=eligible(r,now)
        if left then
            r._survival_sort_tti_next21=left
            local g=groups[disabling(r) and 1 or 2]
            g[#g+1]=r
        end
    end
    for i=1,2 do table.sort(groups[i],earlier) end
    records.deadlines14609=groups
end

-- HOTFIX146_14: 360 degree incoming melee/disabler detector over the
-- scanner's already verified records. Does not predict native attack reach,
-- perform camera turns, or inject attacks. Sensor<4m != weapon can hit 4m.
local function melee_direction(r,max_distance)
    if not r or not (r.family=='melee' or disabling(r))
        or not finite(r.distance) or r.distance<0 or r.distance>max_distance then return end
    local dot=r.view_dot14614
    if not finite(dot) or dot< -1 or dot>1 then return end
    return dot<-.15 and 'REAR' or dot<.65 and 'SIDE' or 'FRONT'
end

function M.melee36014614(records,now,max_distance)
    local result={status='NO_FRESH_MELEE360',record=nil,tti=nil,
        distance=nil,azimuth='UNKNOWN',defense_first=false,
        detection_cap_m=math.min(4,tonumber(max_distance) or 4),
        native_attack_start='UNKNOWN'}
    if type(records)~='table' or not finite(now) then return result end
    local best,best_left
    for i=1,math.min(#records,192) do
        local r=records[i]
        local direction=melee_direction(r,result.detection_cap_m)
        local left=direction and eligible(r,now)
        if left then
            if not best or left<best_left then
                best,best_left=r,left
                result.azimuth=direction
            end
            if direction~='FRONT' and (not result.flank_tti or left<result.flank_tti) then
                result.flank_record=r
                result.flank_observed_at=r.last_seen_t
                result.flank_tti=left
            end
        end
    end
    if best then
        result.status='FRESH_COMMITTED_THREAT'
        result.record=best
        result.tti=best_left
        result.observed_at=best.last_seen_t
        result.distance=best.distance
        result.defense_first=best_left<=0.55
    elseif #records>192 then
        result.status='UNKNOWN_CAP_OVERFLOW'
    end
    return result
end

local function current_flank(r,observed_at,limit,now)
    local direction=melee_direction(r,limit)
    if not direction or direction=='FRONT' or not r.unit or observed_at~=r.last_seen_t
        or (HEALTH_ALIVE and not HEALTH_ALIVE[r.unit]) then return false end
    local remaining=eligible(r,now)
    return remaining~=nil and remaining<=.55
end

function M.current_melee36014615(snapshot,now,records)
    if not snapshot or not finite(now) then return false end
    local cap=snapshot.detection_cap_m or 4
    local flank=snapshot.flank_record
    if not flank and snapshot.azimuth~='FRONT' then
        return current_flank(snapshot.record,snapshot.observed_at,cap,now)
    end
    if current_flank(flank,snapshot.flank_observed_at,cap,now) then return true end
    -- The first flank may expire between scanner ticks. The existing rank
    -- still contains independently timed observations of the other attackers.
    if flank and records then
        for i=1,math.min(#records,192) do
            local r=records[i]
            if r and r~=flank and current_flank(r,r.last_seen_t,cap,now) then return true end
        end
    end
    return false
end

function M.rear_counter_from_guard14616(witness,rec,now)
    if not witness or not rec or not finite(now) or not finite(witness.native_started_observed_at146)
        or witness.native_started_observed_at146~=now or witness.native_started~=true
        or witness.provenance_verified146~=true or witness.unit~=rec.unit or not rec.local_player14609
        or witness.weapon_slot~='slot_primary' or not witness.weapon_template
        or rec.family~='melee' or rec.safety_veto_proven~=true
        or not melee_direction(rec,4) or rec.view_dot14614>=.65
        or not eligible(rec,now) then return nil end
    local impact_domain=rec.tti_domain or 'main'
    local impact_seen=rec.tti_seen_t
    if impact_seen==nil and impact_domain=='main' then impact_seen=rec.last_seen_t end
    if not finite(impact_seen) then return nil end
    return {unit=rec.unit,player=rec.local_player14609,weapon=witness.weapon_template,
        epoch=witness.owner_epoch,request_id=witness.request_id146,at=now,
        impact_at=impact_seen+rec.tti,impact_domain=impact_domain,
        clock_generation=rec.clock_generation,expires_at=now+.85}
end

function M.imminent_attack14616(records,now)
    if type(records)~='table' or not finite(now) then return nil end
    local groups=records.deadlines14609
    if groups then
        for i=1,#groups do
            local group=groups[i]
            for j=1,#group do
                local remaining=eligible(group[j],now)
                if remaining then
                    if remaining<=.55 then return true end
                    break
                end
            end
        end
    else
        for i=1,#records do
            local remaining=eligible(records[i],now)
            if remaining and remaining<=.55 then return true end
        end
    end
    return false
end

function M.select(records, now, cap)
    if not finite(now) or type(records)~='table' then
        return {action='UNKNOWN',reason='NO_FRESH_NATIVE_SCANNER'}
    end
    local best,score,remaining
    local function consider(r)
        local left=eligible(r,now)
        if not left then return false end
        local value=1000/(0.20+left)+(disabling(r) and 180 or 0)+(left<=0.30 and 110 or 0)
        if not best or value>score or (value==score and earlier(r,best)) then
            best,score,remaining=r,value,left
        end
        return true
    end
    local groups=records.deadlines14609
    if groups then
        for i=1,2 do
            local g=groups[i]
            -- An in-place cancellation may clear tti. Recheck eligibility
            -- before using any cached reference. No new scan is triggered.
            for j=1,#g do if consider(g[j]) then break end end
        end
    else
        for i=1,#records do consider(records[i]) end
    end
    if not best then return {action='CONTINUE_ATTACK',reason='NO_VERIFIED_INCOMING'} end
    return {action=disabling(best) and 'DEFEND_OR_INTERRUPT' or 'NATIVE_DEFENSE_CHECK',
        reason=remaining<=0.10 and 'DEADLINE_TOO_TIGHT_FOR_ASSUMED_NATIVE_START' or 'FRESH_ATTACK_WITH_VERIFIED_TTI',
        record=best,observed14609=best.last_seen_t,tti=remaining,family=best.family,score=score,evidence='FRESH_NATIVE_THREAT_RECORD_ONLY'}
end
return M
