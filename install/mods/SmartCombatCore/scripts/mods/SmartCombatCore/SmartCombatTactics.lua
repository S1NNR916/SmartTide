-- HOTFIX141: bounded counterfactual tactics, NO new input owner or game-state writes.
-- All lethal estimates MUST be based on a fresh, same-unit native damage
-- observation and a geometrically verified currently committed enemy swing.
local M={VERSION='141.1'}
local function finite(v)
    v=tonumber(v)
    if not v or v~=v or v==math.huge or v==-math.huge then return nil end
    return v
end
local function bounded(v,a,b) return math.max(a,math.min(b,v)) end
local function verified(ctx)
    if type(ctx)~='table' or type(ctx.status)~='table' then return false end
    if ctx.incoming_unit==nil or ctx.status.unit~=ctx.incoming_unit then return false end
    if ctx.incoming_proven~=true or ctx.incoming_fresh~=true then return false end
    if ctx.other_urgent141==true or (finite(ctx.melee_pressure) or 0)>1 then return false end
    if not ctx.reticle_checked or ctx.reticle_hit_zone==nil then return false end
    if tostring(ctx.reticle_hit_zone):find('shield',1,true) then return false end
    local hp=finite(ctx.target_health)
    local tti=finite(ctx.imminent_tti)
    return hp~=nil and hp>0 and tti~=nil and tti>0
end
function M.verified_lethal_before_hit(ctx,pred,impact_t)
    if not verified(ctx) or type(pred)~='table' or pred.exact~=true then return false,'unverified' end
    local tti=finite(ctx.imminent_tti)
    local body=finite(pred.native_body22)
    local hp=finite(ctx.target_health)
    local impact=finite(impact_t)
    if not body or not hp or not impact then return false,'unknown-damage-or-time' end
    if (finite(pred.camera_alignment) or 0)<.93 then return false,'unverified-aim' end
    -- Body damage is the conservative zone-independent native *estimate*;
    -- require 5% excess to absorb minor tick/HP discrepancies. This is NOT
    -- a promise that a moving hitbox will actually be hit.
    if body<hp*1.05 or (finite(pred.primary) or 0)<hp*.92 then
        return false,'not-lethal-on-native-body'
    end
    if impact+.12>=tti then return false,'impact-after-contact' end
    return true,'native-first-lethal-before-verified-contact'
end
function M.melee_score(base,ctx,state)
    base=finite(base)
    if not base or type(ctx)~='table' or type(state)~='table' then return base,'unknown' end
    if state.exact==0 or type(state.path)~='table' or #state.path==0 then
        return base,'unknown-project'
    end
    local first=state.first_prediction141
    local at=finite(state.first_impact_t141)
    local hp=finite(ctx.target_health)
    if not first or not at or not hp or hp<=0 then return base,'unknown-contact' end
    local certified,why=M.verified_lethal_before_hit(ctx,first,at)
    if certified then
        -- Competes with high-multi-hit DPS sequences, but cannot authorize an
        -- otherwise illegal native weapon action. First-hit survival > overkill.
        return base*1.34,'first-contact-lethal'
    end
    local tti=finite(ctx.imminent_tti)
    if verified(ctx) and tti and tti>0 then
        if at>=tti-.10 then return base*.67,'enemy-hits-before-our-first-impact' end
        if state.first_lethal_t and state.first_lethal_t+.12<tti then
            return base*1.13,'sequence-lethal-before-contact'
        end
        if (finite(first.control) or 0)>.8 then
            -- Native impact is not a certified stagger: tiny credit only.
            return base*1.025,'possible-control-not-guaranteed'
        end
        return base,'hit-before-contact-but-nonlethal'
    end
    -- No verified, imminent threat: prefer actual multi-target native damage
    -- and short first-kill sequence ONLY as a bounded tie-breaker.
    local first_lethal=finite(state.first_lethal_t)
    if first_lethal and first_lethal<=.65 and state.first_lethal_step==1 then
        return base*1.045,'efficient-first-hit-finish'
    end
    return base,'normal-native-dps'
end

-- Hound: single verified in-cone push can prevent a pounce; under multiple
-- attacks an executable path may avoid more damage than a stationary push.
-- Caller still enforces all push/dodge/native safety and owns input.
function M.hound_choice(o)
    if type(o)~='table' then return 'none','missing-evidence' end
    local push=o.push_ready==true and o.push_safe==true
    local dodge=o.dodge_ready==true
    if not push and not dodge then return 'none','no-native-option' end
    if not push then return 'dodge','push-unavailable' end
    if not dodge then return 'push','escape-unavailable' end
    if (finite(o.concurrent_attacks) or 0)>=2 and o.escape_clears_multiple==true then
        return 'dodge','multi-threat-escape'
    end
    local tti=finite(o.tti)
    local push_impact=finite(o.push_impact)
    if not push_impact or not tti or push_impact+.08>=tti then
        return 'dodge','push-too-late-or-unknown'
    end
    return 'push','verified-single-hound-counter'
end

-- The claw charges are *real* and the target is real. Avoid a redundant F
-- against an almost-dead non-elite that auto-melee is already finishing.
-- Never veto penance, rescue, emergency, bosses or multiple live targets.
function M.claw_redundant(s,e,group,charges,penance,emergency)
    if type(s)~='table' or type(e)~='table' or type(group)~='table' then return false end
    if penance or emergency or s.ally_danger or s.smart_melee_lmb~=true then return false end
    -- A low-health or low-toughness player may benefit from a defensive cast
    -- even against one nearly dead trash enemy. Never consume this economy
    -- veto in a plausible survival window.
    local toughness=finite(s.toughness)
    local health=finite(s.health)
    if (toughness and toughness<.60) or (health and health<.45) then return false end
    if e.elite or e.special or e.monster or e.hard or e.boss then return false end
    if (finite(charges) or 0)<4 then return false end
    if (finite(group.total) or 0)~=1 then return false end
    local hp=finite(e.health_fraction)
    local tti=finite(s.tti)
    return hp~=nil and hp>0 and hp<=.12 and tti~=nil and tti>=1.1
end

-- When native first-shot timing is unknown, do not fabricate a hit probability.
-- A short deadline can only soften the dynamic *urgency bonus*, never make an
-- otherwise legal Poxburster safe or expand FOV, range or target admission.
function M.aim_opportunity_priority(priority,ctx)
    priority=finite(priority) or 0
    if type(ctx)~='table' or ctx.committed~=true or ctx.intersects~=true then
        return priority,'no-verified-time-window'
    end
    local tti=finite(ctx.tti)
    local err=finite(ctx.error_rad)
    local speed=finite(ctx.aim_speed_deg_s)
    if not tti or not err or not speed or speed<=0 or tti<=0 then return priority,'unknown-slew' end
    local slew=err*180/math.pi/speed
    if slew+.08>=tti then
        -- Defense is the authoritative survival owner. Keep base type
        -- priority, but do not exaggerate a ranged shot that cannot be aimed
        -- before a verified contact deadline. Do not affect priority 0 (unsafe).
        return math.max(0,priority*0.88),'target-before-aim-not-certified'
    end
    return priority,'aim-window-plausible'
end
-- Shared read-only offense/defense proof. Missing or expired evidence never
-- postpones a necessary block/dodge/push and never manufactures an input.
function M.current_threat146(rec,now)
    if type(rec)~='table' or rec.alive==false then return false end
    local seen=finite(rec.last_seen_t)
    local clock=finite(now)
    return seen~=nil and clock~=nil and clock>=seen and clock-seen<=.20
end
function M.finish_before_threat146(proof,rec,now,other_threat)
    if not M.current_threat146(rec,now) or type(proof)~='table' then return false,'stale-threat' end
    if other_threat or rec.hard_disabler or rec.family~='melee'
        or rec.target_me~=true or rec.committed~=true or rec.intersects~=true
        or rec.timing_confidence~='exact' then return false,'defense-priority' end
    local seen,clock=finite(proof.observed_at),finite(now)
    if not seen or not clock or clock<seen or clock-seen>.10 then return false,'stale-offense' end
    if proof.unit~=rec.unit or proof.native_action~=true or proof.geometry~=true then
        return false,'unconfirmed-native-contact'
    end
    local damage,hp=finite(proof.damage),finite(proof.health)
    local eta,tti=finite(proof.impact_in),finite(rec.tti)
    local observed_at=finite(rec.last_seen_t)
    if not damage or not hp or hp<=0 or damage<hp*1.10 then return false,'nonlethal-or-unknown' end
    -- A forecasted hit deadline belongs to the original native observation,
    -- not the current frame. Never promote an old lethal estimate over defense.
    if not observed_at or now<observed_at then return false,'invalid-native-clock' end
    local duration_age=now-observed_at
    if rec.tti_domain~=nil then
        duration_age=M.time_next21 and M.time_next21:record_elapsed(rec,now) or nil
        if duration_age==nil then return false,'unknown-native-clock' end
    end
    if tti then tti=tti-duration_age end
    if not eta or eta<0 or not tti or tti<=0 or eta+.12>=tti then
        return false,'defense-deadline'
    end
    return true,'fresh-native-lethal-estimate-before-contact'
end

return M
