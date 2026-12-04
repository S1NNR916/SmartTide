-- HOTFIX63: one READ-ONLY native weapon admission policy for every ranged
-- acquisition path (ordinary/forced head/sticky/direct/legacy+responsive fire).
-- We never suppress physical input, alter damage/spread, or force ADS.
local M={}
local RAD=math.pi/180
local function finite(n)
    return type(n)=='number' and n==n and n>-math.huge and n<math.huge
end
local function pos(n)
    return finite(n) and n>0 and n or nil
end
local function clamp(n,a,b) return math.max(a,math.min(b,n)) end
local function avg(v)
    if finite(v) then return v end
    if type(v)=='table' then
        local a,b=tonumber(v[1]),tonumber(v[2])
        if finite(a) and finite(b) then return (a+b)*.5 end
    end
end
local function direct_range(mode)
    if type(mode)~='table' then return nil end
    local observed=pos(mode.native_physical_reach146)
    if mode.family=='chain-lightning' then
        if observed then return observed end
    end
    local cfg=mode.configuration or {}
    local native
    if mode.family=='pellets' or mode.family=='single-shell' then
        native=pos(mode.shotshell and mode.shotshell.range)
    elseif mode.family=='hitscan' or mode.family=='chain' then
        native=pos(cfg.hit_scan_template and cfg.hit_scan_template.range)
    elseif mode.family=='stream' then
        native=pos(cfg.flamer_gas_template and cfg.flamer_gas_template.range)
    end
    -- Both values are physical constraints. Observed live reach may shrink;
    -- never expand past the native shotshell or hit_scan_template hard limit.
    if native and observed then return math.min(native,observed) end
    if native then return native end
    if observed and (mode.family=='pellets' or mode.family=='single-shell'
        or mode.family=='hitscan' or mode.family=='chain' or mode.family=='stream') then return observed end
    -- Projectile lifetime/drag/bounce still belongs to the trajectory solver.
    return nil
end
local function damage_profile(mode)
    local cfg=mode.configuration or {}
    local shell=mode.shotshell
    local impact=(shell and shell.damage and shell.damage.impact)
        or (cfg.hit_scan_template and cfg.hit_scan_template.damage and cfg.hit_scan_template.damage.impact)
        or (cfg.projectile and cfg.projectile.damage and cfg.projectile.damage.impact)
    local profile=impact and impact.damage_profile
    return type(profile)=='table' and profile or nil
end
local function native_damage_retention(mode,armor,d)
    local dp=damage_profile(mode)
    local ranges=dp and dp.ranges
    local inner=ranges and ranges.min
    local outer=ranges and ranges.max
    local near_end=type(inner)=='table' and pos(inner[2])
    local far_end=type(outer)=='table' and pos(outer[2])
    local modifier=dp and dp.armor_damage_modifier_ranged
    local near=modifier and modifier.near and modifier.near.attack and avg(modifier.near.attack[armor])
    local far=modifier and modifier.far and modifier.far.attack and avg(modifier.far.attack[armor])
    if not near_end or not far_end or far_end<=near_end or not near or near<=0 or not far or far<0 then
        return nil,far_end
    end
    local x=clamp((d-near_end)/(far_end-near_end),0,1)
    return clamp(1-x+x*far/near,0,10),far_end
end
local function target_radius(c)
    if c.force_head then return .18 end
    local r=pos(c.body_radius)
    if r then return clamp(r,.12,2.1) end
    if c.monster or c.captain then return 1.05 end
    if c.ogryn then return .75 end
    return .42
end
-- Assumptions are deliberately conservative: native reach is a hard limit;
-- an unknown spread/falloff is *not* evidence of an impossible shot.
function M.evaluate(c,legacy)
    if type(c)~='table' or type(c.mode)~='table' then return true,'unknown_native_mode' end
    local mode=c.mode
    local family=mode.family
    if mode.configuration_unobserved146 then return false,'active_configuration_unobserved146' end
    local d=tonumber(c.distance)
    if not finite(d) or d<=0 then return true,'unknown_target_distance' end
    local native=direct_range(mode) or pos(c.safe_max_native_range)
    if native and d>native then
        return false,'beyond_native_range63',{native_range=native,distance=d}
    end
    if family=='pellets' and c.shotgun_enabled==false then
        return true,'user_disabled_shotgun_economy',{native_range=native}
    end
    local allow,why,base
    if type(legacy)=='function' then
        -- Legacy shotgun economics accepts an optional silhouette radius. A
        -- head-only request MUST pass a head radius even if its caller did not.
        local legacy_context=c
        if c.force_head and family=='pellets' then
            legacy_context={}
            for k,v in pairs(c) do legacy_context[k]=v end
            legacy_context.body_radius=.18
        end
        allow,why,base=legacy(legacy_context)
        if allow==false then return false,why,base end
    end
    local detail={native_range=native,base_reason=why or '-',family=family}
    if family=='projectile' then
        return true,'projectile_native_trajectory',detail
    end
    if family=='chain-lightning' then
        if d>(native or 20) then return false,'staff_chain_beyond_native_target_radius',detail end
        return true,'staff_chain_native_target_finder',detail
    end
    if family=='stream' then
        -- 1.13.4 flamer gas templates have no hard `range` field.
        -- Conservative synthetic-fire limit; does not affect physical LMB.
        if c.weapon_name=='forcestaff_p2_m1' and d>(native or 9.5) then
            return false,'staff68-inferno-effective-range',detail
        end
        return true,'stream_native_reach',detail
    end
    if family~='hitscan' and family~='chain' and family~='pellets'
        and family~='single-shell' then return true,'native_unknown_family',detail end
    -- The headshot penance requires a real HEAD hit, not body coverage.
    -- Always use the small physical head radius when evaluating pellets.
    -- The legacy pellet estimator uses the radius supplied in c.
    local armor=tostring(c.armor or 'unarmored')
    local retention,falloff_end=native_damage_retention(mode,armor,d)
    detail.damage_retention=retention
    detail.falloff_end=falloff_end
    -- A profile with explicitly ZERO far damage (and no crowd-control effect)
    -- is the only sufficiently certain damage-falloff veto. Low-but-nonzero
    -- damage remains an option, especially for accurate weakspot rifles.
    local shell=mode.shotshell
    local impact=(shell and shell.damage and shell.damage.impact)
        or (mode.configuration and mode.configuration.hit_scan_template
            and mode.configuration.hit_scan_template.damage
            and mode.configuration.hit_scan_template.damage.impact)
    local control=impact and (impact.buff_to_add or impact.explosion_template)
    local dp=damage_profile(mode)
    local modifiers=dp and dp.armor_damage_modifier_ranged
    local near_control=modifiers and modifiers.near and modifiers.near.impact
    local far_control=modifiers and modifiers.far and modifiers.far.impact
    local impact_near=near_control and avg(near_control[armor])
    local impact_far=far_control and avg(far_control[armor])
    if impact_near and impact_near>0 or impact_far and impact_far>0 then control=true end
    if retention~=nil and retention<=0 and not control and not c.special
        and not c.disabler and not c.rescue_focus then
        return false,'native_damage_zero63',detail
    end
    if family=='pellets' then
        if c.force_head and type(shell)=='table' then
            local n=tonumber(shell.num_pellets)
            local spread_y=tonumber(shell.spread_yaw)
            local spread_p=tonumber(shell.spread_pitch)
            if finite(n) and n>1 and n<=128 and finite(spread_y) and finite(spread_p)
                and math.max(spread_y,spread_p)>0 and math.max(spread_y,spread_p)<=35 then
                local a=math.atan(.18/d)
                local fraction=clamp((a/(math.max(spread_y,spread_p)*RAD))^2,0,1)
                local central=shell.bullseye==true and 1 or 0
                local expected=central+(n-central)*fraction
                detail.expected_head_pellets=expected
                local credible_lethal= shell.bullseye==true and expected>=1
                    and pos(c.health) and pos(c.damage_estimate)
                    and c.damage_estimate>=c.health
                if expected<1.45 and not c.disabler and not c.rescue_focus
                    and not credible_lethal then
                    return false,'low_native_head_pellets63',detail
                end
                if credible_lethal and expected<1.45 then
                    detail.native_bullseye_finish=true
                end
            end
        end
        return true,why or 'native_pellet_economy',detail
    end
    -- Hitscan/chain and single-shell: tiny targets at extreme range may
    -- have a negligible footprint even with a technically in-range shot.
    -- Use the native radians spread sensor, never mix degrees and radians.
    local yaw,pitch=tonumber(c.spread_yaw_rad),tonumber(c.spread_pitch_rad)
    if family=='single-shell' and (not finite(yaw) or not finite(pitch)) then
        local s=mode.shotshell
        yaw=s and tonumber(s.spread_yaw)
        pitch=s and tonumber(s.spread_pitch)
        if finite(yaw) and finite(pitch) then yaw,pitch=yaw*RAD,pitch*RAD end
    end
    if finite(yaw) and finite(pitch) and yaw>=0 and pitch>=0 and yaw<=.45 and pitch<=.45 then
        local native_spread=math.max(yaw,pitch)
        local angular=math.atan(target_radius(c)/d)
        local coverage=native_spread>0 and clamp((angular/native_spread)^2,0,1) or 1
        detail.footprint_fraction=coverage
        detail.native_spread_rad=native_spread
        if d>12 and not c.disabler and not c.rescue_focus
            and coverage<(c.force_head and .018 or .035) then
            return false,'low_native_hit_footprint63',detail
        end
    else
        detail.spread_unknown=true
    end
    return true,'native_reach_and_damage63',detail
end
function M.new(legacy)
    local self={cache=setmetatable({},{__mode='k'}),stats={},_props={}}
    local function fresh()
        return {checks=0,admitted=0,rejected=0,range=0,damage_zero=0,
            low_footprint=0,head=0,sticky=0,legacy=0,responsive=0,
            direct=0,candidate=0,unknown=0,cached=0,last='-',
            families={},reasons={},by_weapon={}}
    end
    self.stats=fresh()
    function self:reset()
        self.cache=setmetatable({},{__mode='k'})
        self.stats=fresh()
    end
    function self:admit(c)
        if type(c)~='table' or type(c.weapon)~='table' or type(c.target)~='table' then
            return true,'missing_context'
        end
        local weapon=c.weapon
        if weapon.attack_type=='melee' then return true,'melee_unchanged' end
        local mode=weapon.mode
        if type(mode)~='table' then return true,'native_mode_missing' end
        local t=c.target
        local d=tonumber(t.distance)
        local now=tonumber(c.now) or 0
        local head=c.force_head==true
        local armor=tostring(c.armor or t.armor_type or 'unarmored')
        local key=t.unit
        local cache=key and self.cache[key]
        -- Every policy input participates in invalidation. Approximate distance
        -- reuse can cross a hard native range or pellet/footprint breakpoint.
        if cache and cache.template==weapon.template_name and cache.mode_key==weapon.mode_key
            and cache.epoch==weapon.owner_epoch18 and cache.context==weapon.action_context18
            and cache.start==weapon.action_start18 and cache.configuration_index==mode.configuration_index146
            and cache.head==head and cache.armor==armor
            and finite(d) and (cache.distance==d or (cache.distance_independent and d>0
                and (not cache.hard_range or d<=cache.hard_range)))
            and cache.configuration==mode.configuration
            and cache.configuration_unknown==(mode.configuration_unobserved146==true)
            and cache.observed_reach==mode.native_physical_reach146
            and cache.shell==mode.shotshell and cache.family==mode.family
            and cache.health==c.health and cache.damage==t.damage_estimate
            and cache.radius==c.body_radius and cache.special==(weapon.special_active==true)
            and cache.disabler==(t.disabler==true) and cache.rescue==(t.rescue_focus==true)
            and cache.monster==(t.monster==true) and cache.captain==(t.captain==true)
            and cache.ogryn==(t.ogryn==true) and cache.shotgun==(c.shotgun_enabled~=false)
            and cache.native_range==weapon.safe_max_native_range63
            and now>=cache.time and now-cache.time<.045
            and cache.yaw==c.spread_yaw_rad and cache.pitch==c.spread_pitch_rad then
            self.stats.cached=self.stats.cached+1
            return cache.allowed,cache.reason,cache.details
        end
        -- Formatting is only used by miss-path accounting. Comparing the raw
        -- immutable identifiers avoids a concatenation on every cache hit and
        -- also avoids collisions when an identifier contains a slash.
        local stage=tostring(c.stage or 'unknown')
        local family=tostring(mode.family or 'unknown')
        -- One bounded, synchronous scratch for the current admission, not a
        -- per-candidate heap table. M.evaluate and the legacy evaluator are
        -- pure; neither may retain this scratch after returning. Every
        -- field (including optional nil) is overwritten to avoid stale HP,
        -- armor, shell, ADS/HIP spread or manual action context.
        local props=self._props
        props.mode=mode;props.distance=d;props.weapon_name=weapon.template_name
        props.armor=armor;props.force_head=head
        props.body_radius=head and .18 or c.body_radius
        props.disabler=t.disabler==true;props.rescue_focus=t.rescue_focus==true
        props.monster=t.monster==true;props.captain=t.captain==true
        props.ogryn=t.ogryn==true;props.health=c.health
        props.damage_estimate=t.damage_estimate;props.special=weapon.special_active==true
        props.shotgun_enabled=c.shotgun_enabled~=false
        props.safe_max_native_range=weapon.safe_max_native_range63
        props.spread_yaw_rad=c.spread_yaw_rad;props.spread_pitch_rad=c.spread_pitch_rad
        local prior=legacy and legacy.evaluate
        local allow,reason,details=M.evaluate(props,prior)
        props.mode=nil
        if key and finite(d) then
            local dp=damage_profile(mode)
            -- Precision hitscan with no spread/falloff model has a constant
            -- decision inside its hard native range. Reuse that proven plateau,
            -- never an approximate-distance result for pellets or footprints.
            local constant_distance=allow and (family=='hitscan' or family=='chain')
                and c.spread_yaw_rad==nil and c.spread_pitch_rad==nil
                and not (dp and dp.ranges)
                and details and (details.base_reason=='precision_hitscan' or not prior)
            local record=cache or {}
            record.template=weapon.template_name;record.mode_key=weapon.mode_key
            record.epoch=weapon.owner_epoch18;record.context=weapon.action_context18
            record.start=weapon.action_start18;record.configuration_index=mode.configuration_index146
            record.head=head;record.armor=armor;record.distance=d;record.time=now
            record.distance_independent=constant_distance
            record.hard_range=details and details.native_range
            record.configuration=mode.configuration;record.shell=mode.shotshell
            record.family=mode.family
            record.configuration_unknown=(mode.configuration_unobserved146==true)
            record.observed_reach=mode.native_physical_reach146
            record.health=c.health;record.damage=t.damage_estimate
            record.radius=c.body_radius;record.special=weapon.special_active==true
            record.disabler=t.disabler==true;record.rescue=t.rescue_focus==true
            record.monster=t.monster==true;record.captain=t.captain==true
            record.ogryn=t.ogryn==true;record.shotgun=c.shotgun_enabled~=false
            record.native_range=weapon.safe_max_native_range63
            record.yaw=c.spread_yaw_rad;record.pitch=c.spread_pitch_rad
            record.allowed=allow;record.reason=reason;record.details=details
            self.cache[key]=record
        end
        local s=self.stats
        s.checks=s.checks+1
        s[allow and 'admitted' or 'rejected']=s[allow and 'admitted' or 'rejected']+1
        s.families[family]=(s.families[family] or 0)+1
        s.reasons[reason]=(s.reasons[reason] or 0)+1
        s.last=reason
        if head then s.head=s.head+1 end
        if family=='unknown' then s.unknown=s.unknown+1 end
        if reason=='low_native_head_pellets63' then s.low_footprint=s.low_footprint+1 end
        if s[stage]~=nil and type(s[stage])=='number' then s[stage]=s[stage]+1 end
        if reason=='beyond_native_range63' then s.range=s.range+1
        elseif reason=='native_damage_zero63' then s.damage_zero=s.damage_zero+1
        elseif reason=='low_native_hit_footprint63' then s.low_footprint=s.low_footprint+1 end
        local id=tostring(weapon.template_name)..'/'..family..'/'..tostring(weapon.damage_action_name or '-')
        local w=s.by_weapon[id]
        if not w then
            local n=0 for _ in pairs(s.by_weapon) do n=n+1 end
            if n<32 then w={checked=0,rejected=0,head=0};s.by_weapon[id]=w end
        end
        if w then
            w.checked=w.checked+1
            if not allow then w.rejected=w.rejected+1 end
            if head then w.head=w.head+1 end
        end
        return allow,reason,details
    end
    return self
end
return M
