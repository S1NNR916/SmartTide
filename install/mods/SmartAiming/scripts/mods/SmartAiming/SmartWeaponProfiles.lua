-- HOTFIX62: live-native, mode-aware ranged aim admission.
-- Read only. Does NOT change native input, firing, RNG, aiming mode or weapon stats.
-- Estimates are economic proxies; they are not server hit probabilities.
local M={}
local RAD=math.pi/180
local function finite(x)
    return type(x)=='number' and x==x and x>-math.huge and x<math.huge
end
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
local function positive(x) return finite(x) and x>0 and x or nil end
local function damage_profile(mode)
    if type(mode)~='table' then return nil end
    local shell=mode.shotshell
    local config=mode.configuration or {}
    local impact=shell and shell.damage and shell.damage.impact
    if not impact then
        local scan=config.hit_scan_template
        impact=scan and scan.damage and scan.damage.impact
    end
    if not impact then
        local projectile=config.projectile
        impact=projectile and projectile.damage and projectile.damage.impact
    end
    if not impact then
        -- DEV36: native FlamerAction.damage_target reads the CURRENT action's
        -- fire_configuration.flamer_gas_template.damage.impact (burst vs auto
        -- per action; the special gas view is already substituted upstream).
        local gas=config.flamer_gas_template
        impact=type(gas)=='table' and type(gas.damage)=='table' and gas.damage.impact or nil
    end
    local d=type(impact)=='table' and impact.damage_profile
    return type(d)=='table' and d or nil
end
local function average(x)
    if finite(x) then return x end
    if type(x)=='table' then
        local a,b=tonumber(x[1]),tonumber(x[2])
        if finite(a) and finite(b) then return .5*(a+b) end
    end
    return nil
end
local function falloff(mode,distance,armor)
    local dp=damage_profile(mode)
    local ranges=dp and dp.ranges
    local inner=ranges and ranges.min
    local outer=ranges and ranges.max
    if type(inner)~='table' or type(outer)~='table' then return 1,nil,'no_native_damage_ranges' end
    local near_end=positive(inner[2])
    local far_end=positive(outer[2])
    if not near_end or not far_end or far_end<=near_end then return 1,nil,'invalid_native_damage_ranges' end
    local weight=clamp((distance-near_end)/(far_end-near_end),0,1)
    local mods=dp.armor_damage_modifier_ranged
    local near=mods and mods.near and mods.near.attack and average(mods.near.attack[armor])
    local far=mods and mods.far and mods.far.attack and average(mods.far.attack[armor])
    if near and far and near>0 and far>=0 then
        return clamp(1-weight+weight*far/near,0,2),far_end,'native_armor_modifier',
            math.max(0,near*(1-weight)+far*weight)
    end
    -- Unknown armour-specific modifiers are NOT invented. Keep the range as
    -- a context signal and let geometric pellet density own the decision.
    return 1,far_end,'native_range_without_modifiers'
end
local function native_range(mode)
    if type(mode)~='table' then return nil end
    if mode.family=='chain-lightning' or mode.family=='stream' then
        local observed=tonumber(mode.native_physical_reach146)
        if observed and observed>0 and observed<math.huge then return observed end
    end
    local fc=mode.configuration or {}
    local shell=mode.shotshell
    if shell then return positive(shell.range) end
    if mode.family=='hitscan' or mode.family=='chain' then
        local scan=fc.hit_scan_template
        if type(scan)=='table' then return positive(scan.range) end
    end
    if mode.family=='stream' then
        local gas=fc.flamer_gas_template
        if type(gas)=='table' then return positive(gas.range) end
    end
    return nil
end
local function estimated_radius(c)
    local r=tonumber(c.body_radius)
    if finite(r) and r>0 then return clamp(r,.20,1.5) end
    if c.monster or c.captain then return 1.05 end
    if c.ogryn then return .75 end
    return .42
end
-- Only a genuine melee-close lethal threat may override the normal resource
-- economy. Don't override a technical weapon range or target immunity.
function M.evaluate(c)
    if type(c)~='table' or type(c.mode)~='table' then return true,'unknown_mode' end
    local mode=c.mode
    local d=tonumber(c.distance)
    if not finite(d) or d<=0 then return true,'unknown_distance' end
    local family=mode.family
    local max_range=native_range(mode)
    if max_range and d>max_range+.35 then return false,'beyond_native_range',
        {native_range=max_range} end
    if family=='hitscan' or family=='chain' then
        -- Arc rifle, lasguns, etc. can be effective past shotgun falloff.
        -- The native hit scan/range and existing LOS/weakpoint paths own these.
        return true,'precision_hitscan',{native_range=max_range,
            native_damage_ranges=damage_profile(mode) and damage_profile(mode).ranges~=nil}
    end
    if family=='single-shell' then
        -- Native slugs have one concentrated pellet and can work like rifles.
        return true,'single_projectile_shell',{native_range=max_range}
    end
    if family=='stream' then
        local gas_profile=damage_profile(mode)
        return true,max_range and 'stream_in_native_range' or 'stream_unknown_range',
            {native_range=max_range,native_gas_profile36=gas_profile and gas_profile.name or nil}
    end
    if family=='projectile' then
        -- Projectile travel/arcing/AoE is not a shotgun hit footprint.
        return true,'projectile_native',{native_range=max_range}
    end
    if family~='pellets' then return true,'unclassified_family' end
    local shell=mode.shotshell
    local pellets=type(shell)=='table' and tonumber(shell.num_pellets)
    local yaw=type(shell)=='table' and tonumber(shell.spread_yaw)
    local pitch=type(shell)=='table' and tonumber(shell.spread_pitch)
    if not finite(pellets) or pellets<=1 or pellets>128
        or not finite(yaw) or yaw<=0 or yaw>35
        or not finite(pitch) or pitch<=0 or pitch>35 then
        return true,'pellet_data_unknown'
    end
    local emergency=c.disabler or c.rescue_focus
    if d<=7.5 then return true,'point_blank',{pellets=pellets} end
    if emergency and d<=14 then return true,'urgent_hostile',{pellets=pellets} end
    local angular=math.atan(estimated_radius(c)/d)
    local envelop=math.max(yaw,pitch)*RAD
    local fraction=clamp((angular/envelop)^2,0,1)
    local central=shell.bullseye==true and 1 or 0
    local expected=central+(pellets-central)*fraction
    local armor=tostring(c.armor or 'unarmored')
    local retention,damage_far,range_source,armor_power=falloff(mode,d,armor)
    local percent=expected/pellets -- geometry only; damage retention is priority evidence
    local impact=shell.damage and shell.damage.impact
    local has_control=impact and impact.buff_to_add~=nil
    local special=c.special==true
    local min=type(shell.min_num_hits)=='table' and tonumber(shell.min_num_hits[armor]) or nil
    -- Special stun/flame uses coverage and purpose, never pretend it is a slug.
    local required=special and (has_control and 3.5 or 3.7) or 2.5
    if special and finite(min) and min>0 then required=math.max(required,math.min(min*.7,10)) end
    if c.monster or c.captain then required=required*.80 end
    local lethal=positive(c.health) and positive(c.damage_estimate)
        and c.damage_estimate>=c.health
    local details={expected_pellets=expected,total_pellets=pellets,
        footprint_fraction=fraction,damage_retention=retention,
        native_range=max_range,native_falloff_end=damage_far,
        range_source=range_source,has_control_effect=has_control==true}
    -- Even a dying target needs an actually plausible pellet landing.
    if lethal and expected>=1.25 then return true,'predicted_finisher',details end
    if lethal and central==1 and expected>=1 and (retention==nil or retention>0) then
        return true,'native_bullseye_finisher146',details
    end
    -- A high-value disabling enemy may justify an otherwise low-density
    -- center-pellet attempt, provided the current native damage estimate
    -- is positive. This is not permission to ignore structural LOS.
    if emergency and central==1 and expected>=1 and positive(c.damage_estimate) then
        return true,'native_bullseye_urgent146',details
    end
    if d<=12 and expected>=2 and percent>=.085 then return true,'close_coverage',details end
    if expected>=required and percent>=.07 then
        return true,special and 'special_coverage' or 'shell_coverage',details
    end
    if emergency and d<=20 and has_control and expected>=2 then
        return true,'critical_control',details
    end
    -- NEXT26: deterministic native shells distribute pellets across discrete
    -- rings, not a uniform disc. Spread.target_style_spread fixes radial scale
    -- to 1 for no_random_roll; using the wider ellipse axis gives a conservative
    -- centered-silhouette count for every native roll/scatter angle. This is
    -- aim economics only: the existing fresh first-hit/LOS gates still own fire.
    local rings=tonumber(shell.num_spread_circles)
    if shell.no_random_roll==true and finite(rings) and rings>=1
        and rings<=pellets and rings==math.floor(rings) then
        local covered=math.min(rings,math.floor(angular/envelop*rings+1e-9))
        local pattern=central+math.floor((pellets-central)/rings*covered+1e-9)
        local native_min=finite(min) and min>=0 and math.min(min,pellets) or 0
        local weighted=armor_power and math.max(pattern,native_min)*armor_power or 0
        local useful=positive(c.health) and positive(c.damage_estimate)
            and c.damage_estimate>=c.health*.5
        local known_return=positive(c.health) and finite(c.damage_estimate)
        details.native_pattern_pellets26=pattern
        details.native_min_power_pellets26=native_min
        details.native_retained_power_pellets26=weighted
        -- A real native minimum amplifies power AFTER a hit. It does not add
        -- physical pellets, guarantee a bullseye hit, or rescue an immune target.
        -- Admit only source-supported useful power or a known two-shot result.
        if pattern>expected and pattern>=required and pattern/pellets>=.07
            and c.damage_estimate~=0
            and (useful or (not known_return and range_source=='native_armor_modifier' and weighted>=required)) then
            return true,'native_deterministic_pattern_value26',details
        end
    end
    return false,'low_pellet_coverage',details
end
function M.new()
    local self={cache=nil,stats={checks=0,allowed=0,rejected=0,
        pellet=0,hitscan=0,single_shell=0,projectile=0,stream=0,chain=0,
        unknown=0,ads=0,hip=0,range_rejected=0,reason='-',
        by_weapon={}}}
    function self:reset()
        self.cache=nil
        self.stats={checks=0,allowed=0,rejected=0,
            pellet=0,hitscan=0,single_shell=0,projectile=0,stream=0,chain=0,
            unknown=0,ads=0,hip=0,range_rejected=0,reason='-',by_weapon={}}
    end
    function self:aim(c)
        if type(c)~='table' or type(c.weapon)~='table' or type(c.target)~='table' then
            return true,'unknown_target'
        end
        local w=c.weapon
        local m=w.mode
        if not m or w.attack_type=='melee' then return true,'not_ranged' end
        local family=m.family
        if family=='pellets' and c.shotgun_enabled==false then return true,'shotgun_setting_off' end
        local t=tonumber(c.now) or 0
        local d=tonumber(c.target.distance)
        local key=w.template_name or '?'
        local mode_key=w.mode_key or '?'
        local armor=tostring(c.armor or '?')
        local cache=self.cache
        if cache and cache.unit==c.target.unit and cache.key==key
            and cache.mode==mode_key and cache.armor==armor
            and finite(d) and cache.distance==d and cache.configuration==m.configuration
            and cache.shell==m.shotshell and cache.family==m.family
            and cache.health==c.health and cache.damage==c.target.damage_estimate
            and cache.radius==c.body_radius and cache.special==(w.special_active==true)
            and cache.disabler==c.target.disabler and cache.rescue==c.target.rescue_focus
            and cache.monster==c.target.monster and cache.captain==c.target.captain
            and cache.ogryn==c.target.ogryn
            and t>=cache.time and t-cache.time<.10 then
            return cache.allowed,cache.reason,cache.details
        end
        local allowed,reason,details=M.evaluate({mode=m,distance=d,
            health=c.health,damage_estimate=c.target.damage_estimate,
            special=w.special_active==true,armor=c.armor,
            disabler=c.target.disabler,rescue_focus=c.target.rescue_focus,
            monster=c.target.monster,captain=c.target.captain,
            ogryn=c.target.ogryn,body_radius=c.body_radius})
        self.cache={unit=c.target.unit,key=key,mode=mode_key,armor=armor,
            configuration=m.configuration,shell=m.shotshell,family=m.family,
            health=c.health,damage=c.target.damage_estimate,radius=c.body_radius,
            special=w.special_active==true,disabler=c.target.disabler,rescue=c.target.rescue_focus,
            monster=c.target.monster,captain=c.target.captain,ogryn=c.target.ogryn,
            distance=d or -1,time=t,allowed=allowed,reason=reason,details=details}
        local s=self.stats
        s.checks=s.checks+1
        s[allowed and 'allowed' or 'rejected']=s[allowed and 'allowed' or 'rejected']+1
        if family=='pellets' then s.pellet=s.pellet+1
        elseif family=='single-shell' then s.single_shell=s.single_shell+1
        elseif s[family]~=nil and type(s[family])=='number' then s[family]=s[family]+1
        else s.unknown=s.unknown+1 end
        if (w.native_state and w.native_state.ads) or
            (not w.native_state and (tostring(w.damage_action_name or ''):find('zoom') or tostring(w.damage_action_name or ''):find('brace'))) then
            s.ads=s.ads+1
        else s.hip=s.hip+1 end
        if reason=='beyond_native_range' then s.range_rejected=s.range_rejected+1 end
        s.reason=reason
        -- Up to 24 keys, no unbounded telemetry growth per weapon.
        local id=key..'/'..tostring(family)..'/'..tostring(w.damage_action_name or 'unknown')
            ..'/'..(w.special_active and 'special' or 'normal')
        local item=s.by_weapon[id]
        if not item then
            local n=0 for _ in pairs(s.by_weapon) do n=n+1 end
            if n<24 then item={checks=0,rejected=0};s.by_weapon[id]=item end
        end
        if item then
            item.checks=item.checks+1
            if not allowed then item.rejected=item.rejected+1 end
        end
        return allowed,reason,details
    end
    return self
end
return M
