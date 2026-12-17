-- HOTFIX146 GLOBAL THREAT: native-evidence-first policy, no new input owners.
-- Zone labels are diagnostic ONLY. Distance contributes continuously to rank.
-- A committed action is supplied only by a fresh SmartCombatCore threat record.
local M={}
local huge=math.huge
local function finite(v)
    return type(v)=='number' and v==v and v<huge and v>-huge
end
local function bounded(v,default,lo,hi)
    v=tonumber(v)
    if not finite(v) then v=default end
    return math.max(lo,math.min(hi,v))
end
local function has(n,part) return n:find(part,1,true)~=nil end
function M.zone(d)
    if not finite(d) or d<0 then return 0,'UNKNOWN' end
    if d<=6 then return 1,'ZONE_1' end
    if d<=12 then return 2,'ZONE_2' end
    if d<=18 then return 3,'ZONE_3' end
    if d<=25 then return 4,'ZONE_4' end
    if d<=40 then return 5,'ZONE_5' end
    return 6,'ZONE_6'
end
-- No score discontinuities at 6/12/18/25/40. The separate hard tier is
-- based on observed *attack*, not merely entering another distance zone.
function M.evaluate(c)
    if type(c)~='table' then return 0,'unknown',0,0 end
    local d=bounded(c.distance,200,0,200)
    local zone=M.zone(d)
    if not finite(tonumber(c.distance)) or tonumber(c.distance)<0 then return 0,'invalid-distance',0,zone end
    local name=tostring(c.name or ''):lower()
    local tags=type(c.tags)=='table' and c.tags or nil
    local family=tostring(c.family or ''):lower()
    local action=tostring(c.action or ''):lower()
    local hound=(tags and tags.hound==true) or family=='hound' or has(name,'hound')
    local trapper=(tags and (tags.trapper==true or tags.netgunner==true))
        or family=='trapper' or has(name,'netgunner') or has(name,'trapper')
    local sniper=(tags and tags.sniper==true) or family=='sniper' or has(name,'sniper')
    local mutant=(tags and tags.mutant==true) or family=='mutant' or has(name,'mutant')
    local burster=family=='burster' or has(name,'poxwalker_bomber') or has(name,'poxburster')
    if burster and c.safe_burster~=true then
        return 0,'unsafe-burster-never-bonus',0,zone
    end
    local bomber=family=='bomber' or has(name,'bomber') or has(name,'grenadier')
        or has(name,'flamer') or has(name,'tox')
    local shooter=family=='ranged' or (tags and tags.ranged==true)
        or has(name,'gunner') or has(name,'reaper') or has(name,'shotgunner')
        or has(name,'shooter') or has(name,'rifleman') or has(name,'stalker')
        or has(name,'plasma')
    local rager=has(name,'rager') or has(name,'berzerker')
    local crusher=has(name,'crusher') or has(name,'ogryn_armored_executor')
    local disabler=(tags and tags.disabler==true) or hound or trapper or mutant
    local monster=tags and (tags.monster==true or tags.captain==true or tags.cultist_captain==true)
    local active=c.committed==true
    local toward=c.target_me==true or c.intersects==true
    local tti=tonumber(c.tti)
    if not finite(tti) or tti<=0 or tti>10 or not active or not toward then tti=nil end
    -- UNKNOWN never becomes a synthetic deadline. A native phase can be
    -- committed without a replicated countdown (COMMITTED_TTI_UNKNOWN).
    local native_tti_known=tti~=nil
    local proximity=70/(1+d/6)
    local score=26+proximity
    local reason='ordinary'
    local tier=0
    if hound then score=score+25;reason='hound-specialist146'
    elseif trapper then score=score+23;reason='trapper-specialist146'
    elseif sniper then score=score+21;reason='sniper-specialist146'
    elseif mutant then score=score+17;reason='mutant-specialist146'
    elseif bomber then score=score+17;reason='area-denial146'
    elseif shooter then score=score+12;reason='ranged-pressure146'
    elseif rager then score=score+11;reason='rager-contact137'
    elseif crusher then score=score+8;reason='crusher'
    elseif tags and tags.special then score=score+10;reason='specialist146'
    elseif tags and tags.elite then score=score+7;reason='elite'
    elseif monster then score=score+5;reason='boss' end
    if burster then score=math.max(score,96);reason='team-safe-burster' end
    -- No hard tier from a passive name or a distance-zone boundary.
    -- The current SmartDefense scanner owns `committed`, `intersects` and TTI.
    -- Passive names and unverified attack strings cannot create an emergency.
    if active and toward then
        if disabler then
            tier=4;score=math.max(score,96)
            reason=trapper and 'trapper-committed146' or hound and 'hound-committed146'
                or mutant and 'mutant-charge146' or 'disabler-committed146'
        elseif sniper then
            tier=4;score=math.max(score,96);reason='sniper-firing146'
        elseif family=='melee' or (d<=7 and (has(action,'melee') or has(action,'attack')
            or has(action,'sweep') or has(action,'overhead'))) then
            tier=4;score=math.max(score,94);reason='committed-melee146'
        elseif bomber then
            tier=3;score=math.max(score,92);reason='area-denial-active146'
        elseif shooter then
            tier=3;score=math.max(score,90);reason='shooter-active146'
        else
            tier=2;score=math.max(score,82);reason='native-committed146'
        end
        -- A real native TTI beats distance. Do not fabricate deadlines if absent.
        if native_tti_known then
            if tti<=0.48 then
                -- Do not flatten 35 ms and 450 ms into identical priority.
                -- TTI comes only from a fresh confirmed native attack record.
                tier=5;score=100;reason='native-imminent146'
            elseif tier>=4 then
                -- HOTFIX146 TTI-NATIVE: preserve the hard tier while ranking
                -- 0.49s ahead of 1.20s within that tier. The former 96-point
                -- floor flattened both. 0.48/0.49 differs by <0.05 score;
                -- zone boundaries and native LOS/fire gates are unchanged.
                local early=math.max(0,math.min(1,(1.5-tti)/1.02))
                score=math.max(score,96+3.92*early)
            else
                -- No hard tier promotion merely from an arbitrary TTI.
                local early=math.max(0,math.min(1,(1.5-tti)/1.5))
                score=math.max(score,75+19*early)
            end
        end
    elseif active and (disabler or sniper or bomber or shooter) then
        -- Verified attack to another direction: tactical priority, not a
        -- fake imminent attack on the local player.
        tier=2;score=math.max(score,77)
        reason='active-specialist146'
    end
    if c.imminent146==true then tier=5;score=100;reason='verified-incoming-finish146' end
    -- Native target and phase change offensive ordering ONLY. No synthetic
    -- incoming melee/disabler TTI, manual override, LOS or fire permission.
    local offense_rank,offense_score,offense_reason=M.offensive_class14613(c)
    if offense_score>score then score=offense_score;reason=offense_reason end
    if active and c.intersects==true and (trapper or hound) then
        offense_rank=6
    end
    -- These are offensive protection preferences, NEVER defensive TTI tiers.
    -- Existing 0..6 offensive ranks retain their meaning.
    if c.local_close22 then offense_rank=9;score=math.max(score,96);reason=c.local_close22
    elseif c.ally_protection22=='KNOCKED_DOWN' then offense_rank=8;score=math.max(score,94);reason='INCAPACITATED_ALLY_KNOCKED_DOWN'
    elseif c.ally_protection22=='NETTED' then offense_rank=8;score=math.max(score,94);reason='INCAPACITATED_ALLY_NETTED'
    elseif c.ally_protection22=='STANDING' then offense_rank=7;score=math.max(score,88);reason='STANDING_ALLY_IMMINENT_DAMAGE' end
    local hp=tonumber(c.health_ratio)
    if finite(hp) and hp>0 and hp<.34 and not monster then
        local finisher=math.min(9,(.34-hp)*28)
        -- Finisher benefit is subordinate to a confirmed, shorter TTI.
        -- Do not re-saturate every tier-4 specialist at 100.
        if tier==4 and native_tti_known then finisher=finisher*.04 end
        score=score+finisher
    end
    -- Small source-backed angle-to-turn cost for candidates within existing
    -- acquisition cone. Unknown weapon damage/TTK remains UNKNOWN; never
    -- invent a kill probability or authorize a shot using these hints.
    local angle=tonumber(c.root_error_rad)
    local speed=tonumber(c.aim_speed_deg_s)
    if finite(angle) and angle>=0 and finite(speed) and speed>0 then
        local turn=angle*180/math.pi/speed
        score=score-math.min(7,turn*13)
    end
    return bounded(score,0,0,100),reason,tier,zone,offense_rank
end
-- Separately ranked OFFENSIVE targets; no dodge, fire or camera permission.
-- This tier is NOT a defensive impact deadline. `target_role` must come from
-- the real replicated target_unit_id, not inferred from distance or view.
function M.offensive_class14613(c)
    if type(c)~='table' then return 0,0,'unknown' end
    local name=tostring(c.name or ''):lower()
    local tags=type(c.tags)=='table' and c.tags or nil
    local fam=tostring(c.family or ''):lower()
    local sniper=(tags and tags.sniper==true) or fam=='sniper' or has(name,'sniper')
    local role=tostring(c.native_target_role14613 or 'UNKNOWN')
    local phase=tostring(c.native_sniper_phase14613 or 'UNKNOWN')
    if sniper then
        if phase=='AIMING_CONFIRMED' or phase=='FIRING_CONFIRMED' then
            if role=='LOCAL_CONFIRMED' then return 5,99,'sniper-local-native-aim14613' end
            if role=='ALLY_CONFIRMED' then return 4,97,'sniper-ally-native-aim14613' end
        end
        if role=='LOCAL_CONFIRMED' then return 1,82,'sniper-local-target-phase-unknown14613' end
        if role=='ALLY_CONFIRMED' then return 1,79,'sniper-ally-target-phase-unknown14613' end
        if c.native_ranged_los14613==true then
            if phase=='RECOVERING_CONFIRMED' then return 1,76,'sniper-recovery-preventive14613' end
            return 1,78,'sniper-preventive-unknown-target14613'
        end
        return 0,0,'sniper-native-los-unknown14613'
    end
    local gunner=(tags and tags.ranged==true) or fam=='ranged'
        or has(name,'gunner') or has(name,'reaper') or has(name,'rifleman')
        or has(name,'shooter') or has(name,'stalker') or has(name,'shotgunner') or has(name,'flamer')
        or has(name,'bomber') or has(name,'grenadier')
    if gunner and c.native_ranged_action14613==true and c.native_ranged_los14613==true then
        if role=='LOCAL_CONFIRMED' then
            return 3,88,'ranged-local-native-action14613'
        elseif role=='ALLY_CONFIRMED' then
            return 2,81,'ranged-ally-native-action14613'
        end
    end
    -- Preventive rank is not a claim that the enemy fired, or permission
    -- to shoot. The point selector must still establish a visible first hit.
    if gunner and c.preventive17 and not c.safe_burster then
        return 1,62,"ranged-preventive17"
    end
    return 0,0,'no-native-offensive-evidence'
end
-- Read-only response timing, called with evidence from the CURRENT native
-- scanner and executor. No synthetic action is emitted by this policy.
-- Missing timing/reach/owner readiness is UNKNOWN, not a free attack or dodge.
function M.response_window146(c)
    if type(c)~='table' or c.committed~=true or c.intersects~=true then
        return 'NO_CONFIRMED_INCOMING','NO_COMMITTED_INTERSECTION'
    end
    if c.fresh==false then return 'UNKNOWN','STALE_NATIVE_THREAT' end
    local tti=tonumber(c.tti)
    if not finite(tti) or tti<=0 or tti>10 then
        return 'UNKNOWN','COMMITTED_TTI_UNKNOWN'
    end
    if c.manual_takeover==true then return 'MANUAL_YIELD','PHYSICAL_OWNER' end
    local offense=tonumber(c.time_to_first_effect)
    local defense=tonumber(c.defense_response_time)
    -- First legal effect != proven interrupt. An incoming strike may continue
    -- after a harmless pellet, Soulblaze stack or a non-staggering projectile.
    local fire_legal=c.fire_legal==true and c.effect_can_interrupt==true
        and finite(offense) and offense>=0
    local defend_legal=c.defense_legal==true and finite(defense) and defense>=0
    if defend_legal and defense<tti and (not fire_legal or offense>=tti) then
        return 'DEFEND_CANDIDATE','DEFENSE_PRECEDES_NATIVE_IMPACT'
    end
    if fire_legal and offense<tti and (not defend_legal or offense<=defense) then
        return 'INTERCEPT_CANDIDATE','FIRST_EFFECT_PRECEDES_NATIVE_IMPACT'
    end
    if fire_legal and offense<tti then
        return 'INTERCEPT_CANDIDATE','NATIVE_INTERRUPT_CAPABILITY_VERIFIED'
    end
    if defend_legal and defense<tti then
        return 'DEFEND_CANDIDATE','DEFENSE_ONLY_TIMELY_RESPONSE'
    end
    if fire_legal or defend_legal then return 'NO_TIMELY_ACTION','KNOWN_RESPONSE_TOO_LATE' end
    return 'UNKNOWN','NATIVE_RESPONSE_TIMING_UNAVAILABLE'
end
-- Ranged comparison runs after native admission. A nil result allows the
-- existing geometry, economics and stickiness rules to settle the tie.
-- Ordered classes are independent of inferred damage or successful defense.
function M.protection_order22(c)
    if not c then return 0 end
    local rank=tonumber(c.offense_rank14613) or 0
    if c.urgent_projectile or (c.prophet_orb87 and c.urgent_orb87) then return 6 end
    if (tonumber(c.threat_tier146) or 0)>=4 or c.urgent_disabler then return 5 end
    if rank==9 then return 4 end
    if rank==8 or c.rescue_focus then return 3 end
    if rank==7 then return 2 end
    return 0
end
function M.protection_compare22(a,b)
    if not a or not b then return nil end
    local ra,rb=tonumber(a.offense_rank14613) or 0,tonumber(b.offense_rank14613) or 0
    if ra<7 and rb<7 then return nil end
    local x,y=M.protection_order22(a),M.protection_order22(b)
    if x~=y then return x>y end
end
function M.compare_threat(a,rank_a,tti_a,b,rank_b,tti_b,deadline_margin)
    a,b=tonumber(a) or 0,tonumber(b) or 0
    rank_a,rank_b=tonumber(rank_a) or 0,tonumber(rank_b) or 0
    if rank_a>=7 or rank_b>=7 then
        local x=M.protection_order22({threat_tier146=a,offense_rank14613=rank_a})
        local y=M.protection_order22({threat_tier146=b,offense_rank14613=rank_b})
        if x~=y then return x>y end
    end
    if a~=b then return a>b end
    if a>=4 and finite(tti_a) and finite(tti_b) and tti_a>=0 and tti_b>=0
        and math.abs(tti_a-tti_b)>=(deadline_margin or .12) then return tti_a<tti_b end
    rank_a,rank_b=tonumber(rank_a) or 0,tonumber(rank_b) or 0
    if rank_a~=rank_b and (math.max(rank_a,rank_b)==6
        or a<4 and math.max(rank_a,rank_b)>=1) then return rank_a>rank_b end
end
function M.priority(c)
    local score,reason=M.evaluate(c)
    return score,reason
end
function M.threat_tier(c)
    local _,_,tier=M.evaluate(c)
    return tier
end
function M.describe(c)
    local score,reason,tier,zone,offense_rank=M.evaluate(c)
    local tti=type(c)=='table' and c.tti or nil
    return {priority=score,reason=reason,tier=tier,zone=zone,
        tti=finite(tti) and tti or nil,offense_rank14613=offense_rank,evidence='OFFLINE_NATIVE_SNAPSHOT_NOT_DAMAGE'}
end
function M.adjust(base,priority,fov_deg)
    local amount=bounded(priority,0,0,100)
    local fov=bounded(fov_deg,6,0.1,18)
    return (tonumber(base) or 0)-math.min(17.4,fov*.96)*amount/100
end
function M.root_score(root_error_rad,priority,fov_deg)
    return M.adjust(bounded(root_error_rad,0,0,math.pi)*180/math.pi,priority,fov_deg)
end
return M
