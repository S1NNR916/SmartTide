-- HOTFIX19. Geometric priors, NOT measured collider sizes. Pure/bounded.
local M={VERSION=25, MEMORY_TTL25=.35}
local function n(v,d) v=tonumber(v);if not v or v~=v or v==math.huge or v==-math.huge then return d end;return v end
function M.region(zone,weak)
    zone=tostring(zone or ''):lower()
    if zone=='head' then return 'head',.12,.10 end
    if weak then return 'weakspot',.11,.14 end
    if zone=='torso' or zone=='center_mass' or zone=='chest' or zone=='abdomen' or zone=='stomach' then return 'torso',.29,.025 end
    if zone:find('arm',1,true) or zone:find('hand',1,true) then return 'limb',.085,.22 end
    if zone:find('leg',1,true) or zone:find('foot',1,true) then return 'limb',.11,.16 end
    return 'other',.16,.10
end
-- HOTFIX25: a zone and an aiming point are different identities. Only fresh,
-- independently ray-validated candidates may be returned by this policy.
local function same_weapon(a,b)
    return not a.template_name or not b.template_name or a.template_name==b.template_name
end
function M.point_key25(p)
    if type(p)~='table' then return nil end
    return tostring(p.hit_zone or '')..'@'..tostring(p.node_name or '')..'@'..tostring(p.actor_name28 or '')
end
-- Reuse an already revalidated point for ONE autonomous shot. The
-- request's native receipt or a real takeover retires it, never a timer.
function M.single17(lock,old,wp,player,epoch,now,challenger,policy)
    if not lock or not old or old.objective or old.smart_melee or old.tracking_only146
        or old.rear360 or lock.unit~=old.unit or lock.key~=M.point_key25(old)
        or player~=lock.player or lock.epoch~=epoch or now<lock.at
        or wp.template_name~=lock.template or wp.mode_key~=lock.mode
        or not wp.mode or wp.mode.cadence~="single" or wp.mode.charged then return false end
    if not challenger or challenger.unit==old.unit then return true end
    if challenger.urgent_orb87 or challenger.urgent_projectile or challenger.rescue_focus
        or challenger.urgent_disabler then return false end
    if challenger.tracking_only146 then return true end
    local tier=tonumber(challenger.threat_tier146) or 0
    local urgent=policy.protection_order22(challenger)>0 or tier>=3
    return not (urgent and policy.compare_threat(tier,challenger.offense_rank14613,
        challenger.threat_tti146,old.threat_tier146,old.offense_rank14613,old.threat_tti146)==true)
end

local function point_equal(a,b)
    return a and b and a.unit==b.unit and a.hit_zone==b.hit_zone
        and a.node_name==b.node_name and a.actor_name28==b.actor_name28
end
local function fresh(p,now,reason)
    p.zone_since19=now;p.point_since25=now
    p.zone_pending19=nil;p.zone_pending_since19=nil;p.point_pending25=nil
    return p,reason
end
local function carry(p,old,now)
    p.zone_since19=math.min(now,n(old.zone_since19,now))
    p.point_since25=point_equal(p,old) and math.min(now,n(old.point_since25,now)) or now
    p.zone_pending19=nil;p.zone_pending_since19=nil;p.point_pending25=nil
    return p
end
function M.stabilize(candidates,best,old,weapon,now,cost)
    if type(best)~='table' then return nil,'no-candidate' end
    weapon=type(weapon)=='table' and weapon or {}
    now=n(now,0)
    if weapon.zone_stability19==false then return fresh(best,now,'stability-disabled') end
    local incumbent,same_zone
    if type(old)=='table' and old.unit==best.unit and same_weapon(old,weapon) then
        for _,p in ipairs(type(candidates)=='table' and candidates or {}) do
            if type(p)=='table' and p.unit==old.unit and p.hit_zone==old.hit_zone
                and n(p.damage_estimate,0)>0 then
                same_zone=same_zone or p
                if point_equal(p,old) then incumbent=p;break end
            end
        end
    end
    incumbent=incumbent or same_zone
    if not incumbent then return fresh(best,now,'new-or-unavailable') end
    local exact=point_equal(incumbent,old)
    if best.hit_zone==incumbent.hit_zone then
        -- Keep the exact node/anchored surface, not whichever node moved closest
        -- to the reticle this frame. An unavailable old point is never invented.
        return carry(incumbent,old,now),exact and 'same-point-held' or 'visible-point-fallback'
    end
    local shot=type(weapon.zone_shot19)=='table' and weapon.zone_shot19 or nil
    local firing=weapon.zone_firing19==true or (shot and shot.unit==old.unit and shot.zone==old.hit_zone
        and now>=n(shot.t,now+1) and now-n(shot.t,0)<=.8)
    local a,b
    if type(cost)=='function' then a=n(cost(incumbent),nil);b=n(cost(best),nil) end
    local mode=weapon.mode
    local slew=math.max(0,n(best.error,0))*180/math.pi/math.max(1,n(weapon.model_aim_speed,25))
    local between_shots=firing and not weapon.zone_pending_shot18 and mode and mode.next_shot_observed==true
        and (mode.cadence=='single' or mode.cadence=='auto')
        and n(mode.first_shot_delay,0)>slew+.025
    local protected_shot=firing and not between_shots
    -- Missing estimates are not evidence for a switch. The TTK caller also
    -- checks that the returned candidate has a usable ballistic estimate.
    -- NEXT13: holding a stale torso for the entire hysteresis window can cost
    -- several native hits. A head switch is immediate ONLY when the current
    -- independently ray-verified, native-damage-backed candidate has clearly
    -- superior expected time to kill; an armored/bounce-prone head cannot win.
    -- Do not bypass line of sight, weapon/owner gates or a missing cost model.
    if ((best.hit_zone=='head' and incumbent.hit_zone~='head')
            or (best.kind=='weakspot' and incumbent.hit_zone~='head' and incumbent.kind~='weakspot'))
        and a and b and a>0 and b>0 and b<=a*.85
        and n(best.native_damage22,0)>n(incumbent.native_damage22,math.huge)
        and not protected_shot then
        return fresh(best,now,'material-head-ttk-next13')
    end
    local gain=math.max(.05,math.min(.60,n(weapon.zone_gain19,.20)))
    local material=a and b and a-b>=math.max(.06,a*gain)
    local dwell=math.max(.1,math.min(1.5,n(weapon.zone_dwell19,.35)))
    local key=M.point_key25(best)
    local pending=old.zone_pending19==best.hit_zone
        and (not old.point_pending25 or old.point_pending25==key)
        and n(old.zone_pending_since19,now) or now
    local since=math.min(now,n(old.zone_since19,now))
    if protected_shot or not material or now-since<dwell or now-pending<.25 then
        carry(incumbent,old,now)
        if material then
            incumbent.zone_pending19=best.hit_zone;incumbent.zone_pending_since19=pending
            incumbent.point_pending25=key
        end
        return incumbent,protected_shot and 'active-burst-zone' or 'zone-hysteresis'
    end
    return fresh(best,now,'sustained-ttk-gain')
end

-- One bounded decision record, NOT a valid target or permission to aim/fire.
-- No runtime candidate graph/options are retained. Vector3Box references are
-- engine-safe boxes; an old world-space ray is never used as a live destination.
local memory_fields={
    'unit','template_name','hit_zone','node_name','actor_name28','point_group','kind','point_box',
    'motion_anchor13','error','distance','guide_limit','armor_type','damage_selected',
    'hit_zone_lock','zone_since19','point_since25','zone_pending19',
    'zone_pending_since19','point_pending25','zone_reason19','choice_reason',
}
function M.remember25(previous,target,now)
    if type(target)~='table' or not target.unit or not target.hit_zone
        or not target.template_name or target.objective or target.smart_melee
        or target.force_headshot then return nil end
    now=n(now,0)
    local valid_previous=type(previous)=='table' and previous.unit==target.unit
        and previous.template_name==target.template_name and previous.hit_zone==target.hit_zone
        and now>=n(previous.saved_at25,now+1)
        and now-n(previous.saved_at25,0)<=M.MEMORY_TTL25
    -- Manual head admission may bypass the damage scorer. Preserve the zone's
    -- age, not an obsolete pending switch, when it is still the same point/zone.
    if not n(target.zone_since19,nil) then
        target.zone_since19=valid_previous and previous.zone_since19 or now
    end
    if not n(target.point_since25,nil) then
        target.point_since25=valid_previous and point_equal(previous,target)
            and previous.point_since25 or now
    end
    local record={saved_at25=now}
    for _,key in ipairs(memory_fields) do record[key]=target[key] end
    return record
end
function M.recall25(record,unit,weapon,now)
    if type(record)~='table' or type(weapon)~='table' or not unit
        or record.unit~=unit or not weapon.template_name
        or record.template_name~=weapon.template_name or weapon.attack_type=='melee' then return nil end
    now=n(now,0)
    local age=now-n(record.saved_at25,now+1)
    if age<0 or age>M.MEMORY_TTL25 then return nil end
    return record
end
return M
