-- HOTFIX61: read-only economic shotgun aim admission.
-- Native shot/ADS/pellet data only. Never modifies input or overrides manual LMB.
-- Pure policy and small bounded cache, safe to test outside the game.
local M = {}
local RAD = math.pi / 180
local function finite(x)
    return type(x)=='number' and x==x and x<math.huge and x>-math.huge
end
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
local function armor_min(shell,armor)
    local values=type(shell.min_num_hits)=='table' and shell.min_num_hits or nil
    if not values then return nil end
    return values[armor]
end
local function maximum_damage_distance(shell)
    local impact=shell.damage and shell.damage.impact
    local dp=impact and impact.damage_profile
    local ranges=dp and dp.ranges
    local upper=ranges and ranges.max
    if type(upper)=='table' and finite(upper[2]) and upper[2]>0 then
        return upper[2]
    end
    return nil
end
local function evaluate_values(shell, special, distance, health_raw, damage_raw, armor, disabler, rescue_focus, radius_raw)
    local d=tonumber(distance)
    local n=type(shell)=='table' and tonumber(shell.num_pellets)
    local angle=type(shell)=='table' and math.max(tonumber(shell.spread_yaw) or -1,
        tonumber(shell.spread_pitch) or -1) or -1
    if not finite(d) or d<=0 or not finite(n) or n<=1 or n>128
        or not finite(angle) or angle<=0 or angle>35 then
        return true,'unknown_shotshell'
    end
    local health=tonumber(health_raw)
    local damage=tonumber(damage_raw)
    if finite(health) and health>0 and finite(damage) and damage>=health then
        return true,'predicted_lethal'
    end
    local close=d<=7.5
    if close then return true,'close_range' end
    if (disabler or rescue_focus) and d<=14 then
        return true,'urgent_disabler'
    end
    -- Hitbox-independent FOV is kept by SmartAiming. For the economic decision,
    -- use a conservative BODY-sized proxy; actual target geometry, armour and
    -- server pellet roll cannot be claimed as exact hit probability.
    local radius=clamp(tonumber(radius_raw) or 0.42,0.20,1.15)
    local angular=math.atan(radius/d)
    local fraction=clamp((angular/(angle*RAD))^2,0,1)
    local expected=math.min(n,(shell.bullseye and 1 or 0)+(n-(shell.bullseye and 1 or 0))*fraction)
    local outer=maximum_damage_distance(shell)
    -- Native damage-profile range is a FALLOFF band, not an absolute range.
    -- Unknown damage ranges do not justify vetoing an otherwise usable shot.
    local retention=1
    if outer then
        local low=outer*.48
        retention=1-0.75*clamp((d-low)/math.max(1,outer-low),0,1)
    end
    local effective=expected/n*retention
    local required=(special and 4.0 or 2.6)
    local min_hits=armor_min(shell,armor)
    if special and finite(min_hits) then required=math.max(required,math.min(10,min_hits*.75)) end
    if d<=12 and expected>=2.0 and effective>=.10 then return true,'middle_range' end
    if expected>=required and effective>=.075 then return true,special and 'stun_coverage' or 'shell_coverage' end
    if finite(damage) and damage>0 and finite(health) and health>0 then
        if damage>=health*.48 and expected>=1.5 then
            return true,'good_damage_breakpoint'
        end
        -- At long range the central bullseye pellet is native; the number
        -- of OTHER pellets cannot be a mandatory prerequisite for a credible
        -- low-HP finish. Damage estimate is model evidence, not a hit claim.
        if shell.bullseye==true and expected>=1 and damage>=health
            and (not outer or retention>.05) then
            return true,'native_bullseye_finisher146'
        end
    end
    -- Beyond falloff, require much better coverage for ordinary targets.
    -- Close danger, high-value disablers and confirmed lethal estimates were
    -- already admitted. There is no fixed absolute max shotgun distance.
    return false, outer and d>outer and 'poor_far_damage' or 'poor_pellet_coverage',
        {expected=expected,total=n,retention=retention,efficient=effective}
end
function M.evaluate(c)
    if type(c)~='table' then return true,'unknown_context' end
    return evaluate_values(c.shell,c.special,c.distance,c.health,c.damage_estimate,
        c.armor,c.disabler,c.rescue_focus,c.body_radius)
end
function M.new()
    local self={stats={checks=0,accepted=0,rejected=0,near=0,lethal=0,
        uninspectable=0,special=0,last_reason='-'},cache=nil}
    function self:reset()
        self.cache=nil
        self.stats={checks=0,accepted=0,rejected=0,near=0,lethal=0,
            uninspectable=0,special=0,last_reason='-'}
    end
    function self:aim(c)
        if not c or not c.weapon or not c.target or not c.weapon.mode
            or c.weapon.mode.family~='pellets' then return true,'not_pellets' end
        local key=c.weapon.template_name or '-'
        local mode=c.weapon.mode_key or '-'
        local d=tonumber(c.target.distance)
        local old=self.cache
        local t=tonumber(c.now) or 0
        -- A short-lived distance cache must not retain a fire/aim decision
        -- across a shell swap, reload-mode change, new armor/health reading,
        -- urgent disabler or rescue, or a changed ballistic/body envelope.
        -- These values can change inside the old 120ms/0.65m window.
        local shell=c.weapon.mode.shotshell
        local special=c.weapon.special_active==true
        local disabler=c.target.disabler==true
        local rescue=c.target.rescue_focus==true
        local radius=tonumber(c.body_radius)
        local old_damage=tonumber(c.target.damage_estimate)
        if old and old.unit==c.target.unit and old.key==key and old.mode==mode
            and old.epoch==c.weapon.owner_epoch18 and old.context==c.weapon.action_context18
            and old.start==c.weapon.action_start18
            and old.shell==shell and old.special==special
            and old.armor==c.armor and old.health==c.health
            and old.damage==old_damage and old.radius==radius
            and old.disabler==disabler and old.rescue==rescue
            and d and d==old.distance and t>=old.t and t-old.t<.075 then
            return old.allowed,old.reason
        end
        local allowed,reason,data=evaluate_values(shell,special,d,c.health,
            c.target.damage_estimate,c.armor,disabler,rescue,c.body_radius)
        -- Single bounded record owned only by this policy instance. Refresh
        -- every admission field after a miss; never share across weapons,
        -- instances, players or decisions. Avoid two ephemeral tables per miss.
        local record=old or {}
        record.unit=c.target.unit;record.key=key;record.mode=mode
        record.epoch=c.weapon.owner_epoch18;record.context=c.weapon.action_context18
        record.start=c.weapon.action_start18
        record.distance=d or 0;record.shell=shell;record.special=special
        record.armor=c.armor;record.health=c.health;record.damage=old_damage
        record.radius=radius;record.disabler=disabler;record.rescue=rescue
        record.t=t;record.allowed=allowed;record.reason=reason
        self.cache=record
        local s=self.stats
        s.checks=s.checks+1
        s[allowed and 'accepted' or 'rejected']=s[allowed and 'accepted' or 'rejected']+1
        if reason=='unknown_shotshell' then s.uninspectable=s.uninspectable+1 end
        if reason=='close_range' then s.near=s.near+1 end
        if reason=='predicted_lethal' then s.lethal=s.lethal+1 end
        if c.weapon.special_active then s.special=s.special+1 end
        s.last_reason=reason
        return allowed,reason,data
    end
    return self
end
return M
