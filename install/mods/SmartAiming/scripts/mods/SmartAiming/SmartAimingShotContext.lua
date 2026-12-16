-- Pure shared key construction: sampler and TTK must use identical cohorts.
local M={}
local function n(v,d) v=tonumber(v);return v and v==v and v~=math.huge and v~=-math.huge and v or d end
function M.distance(v)
    v=n(v,nil)
    if not v or v<0 then return 'unknown' end
    return v<6 and '1' or (v<14 and '2' or (v<28 and '3' or '4'))
end
function M.spread(y,p)
    y,p=n(y,nil),n(p,nil)
    if not y or not p then return 'unknown' end
    local a=math.sqrt(y*y+p*p)*180/math.pi
    return a<.25 and 'tight' or (a<.75 and 'medium' or (a<2 and 'wide' or 'very_wide'))
end
function M.native_origin14615(auth,unit,weapon,action,now,held,held_known,pressed,pressed_known,native_start,fixed,native_component,native_context)
    local raw_primary=held or pressed
    if raw_primary then
        local receipt=type(auth)=='table' and auth.primary_admission143
        if not (receipt and auth.origin=='auto_trigger' and auth.player==unit and auth.weapon==weapon
            and auth.action==action and held_known and pressed_known and receipt.hold==held and receipt.press==pressed
            and n(native_start,nil) and n(fixed,nil) and receipt.start==native_start and receipt.fixed==fixed
            and native_context~=nil and receipt.context==native_context
            and receipt.component~=nil and receipt.component==native_component and type(now)=='number' and type(auth.t)=='number'
            and now>=auth.t and now-auth.t<=.12) then return 'manual_unassisted' end
    end
    now=n(now,nil)
    if not now or not held_known or not pressed_known or type(auth)~='table' or auth.player~=unit
        or type(weapon)~='string' or auth.weapon~=weapon
        or type(action)~='string' or auth.action~=action then return 'unknown' end
    local issued=n(auth.t,nil)
    if not issued or now<issued or now-issued>.12 then return 'unknown' end
    if auth.origin=='auto_trigger' or auth.origin=='auto_legacy' or auth.origin=='auto_charge_native' then
        return auth.origin
    end
    return 'unknown'
end
local plain_native_kinds31={shoot_hit_scan=true,shoot_pellets=true,shoot_projectile=true,spawn_projectile=true}
local domains31={hitscan='hitscan',chain='hitscan',pellets='pellet_shell',['single-shell']='pellet_shell',
    projectile='projectile',stream='stream',['chain-lightning']='chain-lightning',['area-explosion']='area-explosion'}
function M.domain31(weapon,observed)
    if type(observed)=='string' and observed~='' then return observed end
    weapon=type(weapon)=='table' and weapon or {}
    local mode=type(weapon.mode)=='table' and weapon.mode or {}
    return domains31[mode.family] or (weapon.pellet==true and 'pellet_shell' or 'unknown')
end
function M.make(weapon,point,origin,phase)
    weapon=type(weapon)=='table' and weapon or {};point=type(point)=='table' and point or {}
    local k=type(weapon.calibration13)=='table' and weapon.calibration13 or {}
    local mode=type(weapon.mode)=='table' and weapon.mode or {}
    local source=origin or k.origin or 'unknown'
    local expected_phase=(source=='auto_trigger' or source=='auto_legacy') and 'trigger_verified' or 'settled'
    local motion=k.target_motion or 'unknown'
    if k.motion_unit~=nil and k.motion_unit~=point.unit then motion='unknown' end
    local a=weapon.damage_action
    local plain=type(a)=='table' and plain_native_kinds31[a.kind]==true
        and not a.use_charge and not a.charge_template and not a.charge_template_name
        and not tostring(a.kind or ''):find('charge',1,true)
    -- The production reader exposes actual native charge as charge_level146.
    -- Missing descriptors never prove charge=1; invalid observed charge cannot
    -- be replaced by an older or invented full-charge value.
    local observed=weapon.charge_level146
    if observed==nil then observed=weapon.charge_level end
    local charge=n(observed,nil)
    if charge and (charge<0 or charge>1) then charge=nil end
    if observed==nil and plain then charge=1 end
    return {weapon=weapon.template_name or 'unknown',mode=weapon.mode_key or weapon.damage_action_name or 'unknown',
        family=mode.family or 'unknown',armor=point.armor_type or 'unknown',zone=point.hit_zone or 'unknown',
        distance=M.distance(point.distance),stance=k.stance or 'unknown',motion=k.motion or 'unknown',
        spread=M.spread(weapon.native_spread_yaw_rad,weapon.native_spread_pitch_rad),
        origin=source,phase=phase or expected_phase,
        domain=M.domain31(weapon,k.domain),
        target_motion=motion,visible=point.visible~=false,live=point.live~=false,
        identity22=k.identity22,buffs22=k.buffs22,charge22=charge or 'unknown'}
end
return M
