-- HOTFIX57: read-only, weapon-family-specific AUTO-TRIGGER accuracy estimator.
-- Never advances native RNG or alters recoil, spread, projectiles, rate of fire,
-- hitboxes, server state, real mouse input or charge/release semantics.
-- Only a geometric approximation: moving targets, pellet RNG, drag, collision
-- shapes and server interpolation cannot be predicted perfectly offline.
local M = {}
local RAD = math.pi / 180
local GOLDEN_ANGLE = 2.399963229728653
local TTL = 0.06
-- HOTFIX146 NEXT: fixed deterministic unit-circle samples are independent of
-- weapon, camera, native RNG and game state. Computing them once preserves the
-- exact previous sample directions while removing trig from each hot-path call.
local SAMPLE_COS, SAMPLE_SIN = {}, {}
for i=1,24 do
    local a=i*GOLDEN_ANGLE
    SAMPLE_COS[i],SAMPLE_SIN[i]=math.cos(a),math.sin(a)
end
local function finite(v)
    return type(v)=='number' and v==v and v>-math.huge and v<math.huge
end
local function clamp(v,lo,hi) return math.max(lo,math.min(hi,v)) end
local function rad(v) return (tonumber(v) or 0)*RAD end
local function count(t) local n=0 for _ in pairs(t) do n=n+1 end return n end

-- Public pure policy: can be tested without Darktide. Fractions are *coverage*
-- over a fixed set of directions, NOT mathematically calibrated hit probability.
function M.choose(c)
    if type(c)~='table' or not finite(c.total) or c.total<1 then return true,'no_samples' end
    local family=c.family or 'hitscan'
    local threshold=clamp(tonumber(c.min_target) or .75,.45,.95)
    local target=(c.target_hits or 0)/c.total
    local hostile=(c.hostile_hits or 0)/c.total
    local weak=(c.weak_hits or 0)/c.total
    local other=math.max(0,tonumber(c.other_hostile_hits) or 0)
    local distinct=math.max(0,tonumber(c.distinct_hostiles) or 0)
    if c.penance_accuracy then
        local minimum=family=='pellets' and math.max(.65,threshold*.85) or math.max(.85,threshold)
        local coverage=c.force_head and weak or target
        return coverage>=minimum,coverage>=minimum and 'penance_target_coverage' or 'penance_spread_wait'
    end
    if c.force_head then
        local need=math.max(.65,threshold)
        if family=='pellets' or family=='single-shell' then need=math.max(.4,threshold*.65) end
        return weak>=need,weak>=need and 'weak_coverage' or 'weak_spread_wait'
    end
    -- Fresh incoming attack evidence permits a useful PRIMARY-body finish.
    -- It never turns a wall/another hostile into a valid primary hit, and the
    -- forced-head branch above still owns penance shots.
    if c.imminent==true and target>=.20 and hostile>=target then
        return true,'incoming_primary_finish146'
    end
    -- For short-range targets, accept one physically useful hit instead of
    -- sacrificing combat power to wait for a smaller head-only pattern.
    if c.near and target>0 and (
        family=='projectile' or family=='stream' or family=='single-shell'
        or target>=math.max(.30,threshold-.37)) then
        return true,'near_body'
    end
    if family=='pellets' or family=='single-shell' then
        local required=family=='pellets' and math.max(.32,threshold*.65)
            or math.max(.50,threshold*.85)
        if target>=required then return true,'shell_coverage' end
        -- A shotgun fires several pellets at once. If native dispersion rays
        -- already reach two or more hostile bodies, do not wait for all pellets
        -- to converge on the originally selected one. The caller still requires
        -- a fresh hostile centre ray, native weapon readiness and clear geometry.
        if family=='pellets' and not c.disabler and c.crowd
            and distinct>=2 and other>=math.max(2,math.ceil(c.total*.12))
            and hostile>=math.max(.28,required*.56) then
            return true,'shell_multi_hostile80'
        end
        if not c.disabler and c.crowd and hostile>=math.max(.50,required) then
            return true,'shell_crowd'
        end
        return false,'pellet_spread_wait'
    end
    if family=='stream' then
        if target>0 then return true,'stream_target' end
        if not c.disabler and c.crowd and distinct>=2 and other>=2
            and hostile>=.25 then return true,'stream_multi_hostile80' end
        if not c.disabler and c.crowd and hostile>=.30 then return true,'stream_crowd' end
        return false,'stream_out_of_cone'
    end
    if family=='projectile' then
        -- Splash and bouncing ordnance do not require a direct flesh hit.
        -- Their explosion volumes are not represented by a simple ray.
        if c.explosive then return true,'explosive_native' end
        if target>=math.max(.60,threshold*.8) then return true,'projectile_trajectory' end
        if not c.disabler and c.crowd and hostile>=.85 then return true,'projectile_crowd' end
        return false,'projectile_trajectory_wait'
    end
    if target>=threshold then return true,'target_coverage' end
    -- HOTFIX81: for automatic non-pellet guns the fraction reaching the PRIMARY
    -- hostile matters more than the all-hostiles fraction. A crowd is not a
    -- substitute for primary DPS. Initial bullets remain stricter than a burst.
    -- These are sampled directions, not probabilities of actual server hits.
    if (family=='hitscan' or family=='chain') and not c.disabler then
        local cadence=c.cadence
        if cadence=='auto' then
            local repeat_burst=finite(tonumber(c.shots)) and tonumber(c.shots)>=1
            local primary_need=repeat_burst and math.max(.52,threshold*.70)
                or math.max(.65,threshold*.87)
            if repeat_burst and c.continuing_auto18 then
                -- The exact native hold still has a safe hostile centre ray.
                -- A small sustained-spread change need not force a new press.
                primary_need=math.max(.48,primary_need-.05)
            end
            if target>=primary_need then return true,'auto_primary81' end
            local crowd_need=repeat_burst and math.max(.43,threshold*.58)
                or math.max(.52,threshold*.70)
            if c.crowd and distinct>=2 and other>=2
                and target>=crowd_need and hostile>=.64
                and target/math.max(hostile,.001)>=.55 then
                return true,'auto_primary_crowd81'
            end
            return false,'auto_primary_spread_wait81'
        elseif cadence=='burst' then
            if target>=math.max(.67,threshold*.90) then
                return true,'burst_primary81'
            end
            return false,'burst_spread_wait81'
        elseif cadence=='single' or cadence=='charged' then
            -- HOTFIX136: Galvanic single-shot firing was often vetoed after a
            -- verified clear central ray. Admit only a REAL primary-body
            -- coverage >=61% (still high-risk disablers/head-lock stay strict).
            -- This does not alter native dispersion or fire rate.
            if c.galvanic136 and not c.disabler and c.force_head ~= true
                and target >= math.max(.61, threshold * .81)
                and hostile >= target then
                return true, 'galvanic_verified_primary136'
            end
            return false,'precision_spread_wait81'
        end
    end
    -- Multiple potential targets inside a native automatic-weapon dispersion
    -- envelope can justify an earlier normal burst. Unlike real shotgun
    -- pellets this is an approximation over separate potential bullet rolls.
    if (family=='hitscan' or family=='chain') and not c.disabler
        and c.crowd and distinct>=2 and other>=math.max(3,math.ceil(c.total*.20))
        and hostile>=math.max(.46,threshold*.60) then
        return true,'burst_multi_hostile80'
    end
    if not c.disabler and hostile>=math.max(.64,threshold-.08)
        and (c.crowd or hostile>=.86) then return true,'crowd_collateral' end
    return false,'spread_wait'
end

-- Deterministic, bounded shot pattern. Actual ActionShootPellets uses seeded
-- target_style_spread; here radial rolls sample plausible seeds WITHOUT touching
-- the weapon seed. A single-shell is sampled over alternative roll positions.
function M.pellet_offsets(shell,index,sample_count,phase)
    local n=tonumber(shell.num_pellets) or 0
    local circles=tonumber(shell.num_spread_circles) or 0
    local sy=tonumber(shell.spread_yaw)
    local sp=tonumber(shell.spread_pitch)
    if n<1 or n>1024 or circles<=0 or circles>32 or not finite(sy)
        or not finite(sp) or sy<0 or sp<0 or sy>40 or sp>40 then return nil end
    n=math.floor(n)
    if shell.bullseye and index==1 then return 0,0 end
    local shot=shell.bullseye and index-1 or index
    local total=shell.bullseye and n-1 or n
    if total<1 then return 0,0 end
    local scatter=tonumber(shell.scatter_range)
    local alpha=(index*.61803398875+phase*.38196601125)%1
    local roll_scale= scatter and (1-scatter+scatter*2*alpha) or
        (shell.no_random_roll and 1 or .90+.20*alpha)
    local roll=(tonumber(shell.roll_offset) or 0)
        +roll_scale*(circles/total)*2+circles*(shot/total)-circles/total
    local a=roll*math.pi*2
    local x=math.cos(a)
    local y=math.sin(a)
    local denom=math.sqrt((sy*x)^2+(sp*y)^2)
    local theta=denom>0 and (sp*sy/denom)*RAD or 0
    local layer=math.ceil(shot/(total/circles))
    local pitch_scale=shell.no_random_roll and 1 or math.sqrt(.25+.5*alpha)
    local r=theta*pitch_scale*clamp(layer/circles,0,1)
    return math.sin(a)*r,math.cos(a)*r
end

function M.new(api)
    local self={cache=nil,stats={checks=0,passed=0,waits=0,near=0,crowd=0,
        head=0,first_shot=0,repeat_shot=0,unknown=0,sampled_rays=0,
        no_spread=0,last_reason='-',families={},fallbacks={}}}
    function self:reset()
        self.cache=nil
        self.stats={checks=0,passed=0,waits=0,near=0,crowd=0,
            head=0,first_shot=0,repeat_shot=0,unknown=0,sampled_rays=0,
            no_spread=0,last_reason='-',families={},fallbacks={}}
    end
    function self:note(key) self.stats[key]=(self.stats[key] or 0)+1 end
    function self:fallback(family,why)
        self:note('unknown')
        self.stats.fallbacks[family]=(self.stats.fallbacks[family] or 0)+1
        self.stats.last_reason=why
        return true,why
    end
    local function ray_hit(self,player,pos,dir,range,hit_target,hit_hostile,hit_weak,other,weight,profile)
        local unit,_,zone=api.first_hit(pos,dir,range,profile)
        self:note('sampled_rays')
        if not unit or not api.valid_zone(zone) then return hit_target,hit_hostile,hit_weak end
        -- An EXACTLY zero native dispersion cone has one possible ray. Count
        -- it as all the former identical samples, but perform a NEW physical
        -- ray on every fresh admission (no cross-frame geometry caching).
        weight=weight or 1
        if api.same_target(unit,self._target) then
            hit_target=hit_target+weight;hit_hostile=hit_hostile+weight
            if zone=='head' or api.is_weak(unit,zone) then hit_weak=hit_weak+weight end
            other[unit]=true
        elseif api.hostile(player,unit) then
            hit_hostile=hit_hostile+weight;other[unit]=true
        end
        return hit_target,hit_hostile,hit_weak
    end
    -- ProjectileIntegration.integrate_position uses velocity-Verlet with
    -- v^2 drag, gravity in negative z; sample each short segment and test
    -- the first potential obstruction. Static target motion is not predicted.
    local function projectile_hit(self,c,direction,spec,other)
        local pos=spec.position
        local velocity=direction*spec.speed
        -- Native ProjectileIntegrationData starts with ZERO acceleration; only
        -- the next integration step applies gravity/drag. Start with zero too.
        local acceleration=api.gravity(0,0,0)
        local travel=clamp((c.distance+3)/math.max(spec.speed,1)*1.35,.02,1.10)
        local straight=spec.gravity==0 and spec.air_drag==0
        local count_steps=straight and 1 or clamp(math.ceil(travel/.07),4,12)
        local dt=travel/count_steps
        for _=1,count_steps do
            local nextpos=pos+velocity*dt+acceleration*(.5*dt*dt)
            local drag_accel=velocity*(-spec.air_drag*api.length(velocity))
            local nextaccel=drag_accel+api.gravity(0,0,-spec.gravity)
            local nextvel=velocity+(acceleration+nextaccel)*(.5*dt)
            local displacement=nextpos-pos
            local len=api.length(displacement)
            if not finite(len) or len<.00001 then return nil,'invalid_segment' end
            local unit,_,zone=api.first_hit(pos,displacement/len,len+.012)
            self:note('sampled_rays')
            if unit then return {unit=unit,zone=zone},nil end
            pos,velocity,acceleration=nextpos,nextvel,nextaccel
        end
        return nil,nil
    end
    function self:allows(c)
        if type(c)~='table' or not c.player or not c.target or not c.position
            or not c.direction or not finite(c.distance) then
            return self:fallback('unknown','unknown_context')
        end
        local mode=c.profile and c.profile.mode
        local family=mode and mode.family or 'unknown'
        if family~='hitscan' and family~='chain' and family~='pellets'
            and family~='single-shell' and family~='projectile'
            and family~='stream' then return self:fallback(family,'unclassified_native') end
        local info=api.family_info(c.player,c.profile)
        if type(info)~='table' then return self:fallback(family,'missing_weapon_family_data') end
        if mode.charged and not (c.requested and c.requested.projectile_forecast146
            and c.requested.projectile_forecast146.at==c.now) then
            -- A charged action must be completed by the original action graph,
            -- not restarted/held by a generic semi/full-auto controller.
            return self:fallback(family,'native_charge_cycle')
        end
        local yaw,pitch,shots,recoil_yaw,recoil_pitch,lower
        local success
        if family=='stream' then
            yaw,pitch,shots,recoil_yaw,recoil_pitch,lower=0,0,0,0,0,0
            success=true
        else
            success,yaw,pitch,shots,recoil_yaw,recoil_pitch,lower=pcall(api.read_spread,c.player,c.profile)
        end
        if not success or not finite(yaw) or not finite(pitch) or yaw<0 or pitch<0
            or yaw>.45 or pitch>.45 then return self:fallback(family,'spread_sensor_unavailable') end
        -- A missing native recoil component is UNKNOWN, not zero recoil.
        -- Fall back to the original native auto-fire cycle rather than
        -- incorrectly approving a synthetic shot based on a fabricated zero.
        if not finite(recoil_yaw) or not finite(recoil_pitch) then
            return self:fallback(family,'recoil_sensor_unavailable')
        end
        lower=clamp(finite(lower) and lower or 0,0,1)
        local angles_y,angles_p=api.to_angles(c.direction)
        if not finite(angles_y) or not finite(angles_p) then
            return self:fallback(family,'invalid_camera')
        end
        angles_y=angles_y+recoil_yaw
        angles_p=angles_p+recoil_pitch
        -- Moving finite-flight targets use the SAME freshly collision-checked
        -- forecast as tracking/admission. Static rays at the led empty point
        -- would otherwise veto every correctly intercepted moving target.
        local forecast=c.requested and c.requested.projectile_forecast146
        if family=='projectile' and forecast and forecast.unit==c.target
            and forecast.weapon==c.profile.mode_key and forecast.at==c.now
            and finite(forecast.angle) and finite(forecast.aim_x) then
            local desired=api.gravity(forecast.aim_x,forecast.aim_y,forecast.aim_z)-c.position
            local dy,dp=api.to_angles(desired)
            local n,hits=19,0
            for i=1,n do
                local r=lower+(1-lower)*(i-.5)/n
                local dir=api.to_direction(angles_y+SAMPLE_COS[i]*r*yaw,
                    angles_p+SAMPLE_SIN[i]*r*pitch)
                if api.angle(dir,desired)<=forecast.angle then hits=hits+1 end
            end
            local weak=c.zone=='head' or api.is_weak(c.target,c.zone)
            local allowed,reason=M.choose({family='projectile',total=n,
                target_hits=hits,hostile_hits=hits,weak_hits=weak and hits or 0,
                force_head=c.force_head==true,disabler=c.disabler==true,
                min_target=clamp((tonumber(api.min_percent()) or 75)/100,.45,.95)})
            self:note('checks');self:note(allowed and 'passed' or 'waits')
            self.stats.families[family]=(self.stats.families[family] or 0)+1
            self.stats.last_reason=allowed and 'intercept_coverage146' or reason
            return allowed,self.stats.last_reason
        end
        local shell,flame,projectile=info.shotshell,info.flame,info.projectile
        if (family=='pellets' or family=='single-shell') and type(shell)~='table' then
            return self:fallback(family,'shotshell_template_unavailable')
        end
        if family=='stream' and (type(flame)~='table'
            or not finite(flame.range) or not finite(flame.spread_angle)) then
            return self:fallback(family,'flame_template_unavailable')
        end
        if family=='projectile' and (not projectile or projectile.predictable~=true) then
            return self:fallback(family,'projectile_trajectory_unverified')
        end
        if family=='projectile' and (not api.launch_projectile or not api.gravity or not api.length) then
            return self:fallback(family,'no_projectile_geometry')
        end
        local now=finite(c.now) and c.now or 0
        local key=c.profile and c.profile.template_name or '?'
        local minimum=clamp((tonumber(api.min_percent()) or 75)/100,.45,.95)
        local cache=self.cache
        if c.fresh~=true and not c.penance_accuracy and cache and not cache.penance_accuracy
            and cache.player==c.player and cache.target==c.target
            and cache.family==family and cache.weapon==key and cache.mode==c.profile.mode_key
            and cache.force_head==(c.force_head==true) and cache.disabler==(c.disabler==true)
            and cache.imminent==(c.imminent==true)
            and cache.continuing_auto18==(c.continuing_auto18==true)
            and cache.distance==c.distance and cache.max_distance==c.max_distance
            and cache.minimum==minimum and cache.lower==lower and cache.cadence==mode.cadence
            and cache.configuration==mode.configuration and cache.shell==shell
            and cache.shots==shots and now>=cache.now and now-cache.now<TTL
            and math.abs(cache.yaw-yaw)<.000025 and math.abs(cache.pitch-pitch)<.000025
            and math.abs(cache.ry-recoil_yaw)<.0003 and math.abs(cache.rp-recoil_pitch)<.0003
            and api.angle(cache.direction,c.direction)<.06*RAD
            and api.distance(cache.position,c.position)<.07 then
            self.stats.last_reason=cache.reason
            return cache.allowed,cache.reason
        end
        self:note('checks')
        self.stats.families[family]=(self.stats.families[family] or 0)+1
        if shots==0 then self:note('first_shot') else self:note('repeat_shot') end
        local n=(family=='hitscan' or family=='chain') and 19 or
            (family=='stream' and 8 or family=='projectile' and 5 or
                math.min(24,math.max(1,math.floor(tonumber(shell.num_pellets) or 1))))
        -- A single-shot shotshell has random orientation/roll. Model alternative
        -- plausible positions instead of treating it as a guaranteed centre ray.
        if family=='single-shell' then n=9 end
        if family=='projectile' and projectile.explosive then
            -- A splash or fuse cannot be evaluated with a direct ray.
            self:note('no_spread');self:note('passed')
            self.stats.last_reason='explosive_native'
            return true,'explosive_native'
        end
        local max_dist=math.max(c.distance+3,tonumber(c.max_distance) or 55)
        if (family=='pellets' or family=='single-shell') then
            local reach=tonumber(shell.range)
            if finite(reach) and reach>0 then
                if c.distance>reach+.5 then
                    self:note('waits');self.stats.last_reason='shotshell_range'
                    return false,'shotshell_range'
                end
                max_dist=math.min(max_dist,reach)
            end
        elseif family=='stream' then
            if c.distance>flame.range+.5 then
                self:note('waits');self.stats.last_reason='stream_range'
                return false,'stream_range'
            end
            max_dist=math.min(max_dist,flame.range)
        end
        local target_hits,hostile_hits,weak_hits=0,0,0
        -- The scratch set never escapes allows(). Clear it on each invocation;
        -- enemy/friendly membership is still sampled anew for every shot.
        local distinct=self._distinct
        if not distinct then distinct={};self._distinct=distinct end
        for unit in pairs(distinct) do distinct[unit]=nil end
        self._target=c.target
        -- Only the truly zero-spread hitscan/chain cone can be collapsed.
        -- Nonzero cone, single-shell RNG, pellet, stream and projectile all
        -- retain their full native-geometry sampling and safety gates.
        local one_ray=(family=='hitscan' or family=='chain') and yaw==0 and pitch==0
        local samples=one_ray and 1 or n
        for i=1,samples do
            local fraction=(i-.5)/n
            local r=lower+(1-lower)*fraction
            local base_y=SAMPLE_COS[i]*r*yaw
            local base_p=SAMPLE_SIN[i]*r*pitch
            local off_y,off_p=0,0
            if family=='pellets' or family=='single-shell' then
                local idx=family=='single-shell' and 1 or
                    math.max(1,math.floor((i-.5)*(shell.num_pellets/n)+1))
                off_y,off_p=M.pellet_offsets(shell,idx,n,i)
                if not off_y then
                    self._target=nil
                    return self:fallback(family,'invalid_shotshell_geometry')
                end
            elseif family=='stream' then
                -- Native ActionFlamerGas sends ray #1 exactly along camera
                -- forward, then random disk samples for the other seven.
                local disk=i==1 and 0 or math.sqrt((i-1)/(n-1))
                off_y=SAMPLE_COS[i]*disk*rad(flame.spread_angle)
                off_p=SAMPLE_SIN[i]*disk*rad(flame.spread_angle)
            end
            local dir=api.to_direction(angles_y+base_y+off_y,angles_p+base_p+off_p)
            if family=='projectile' then
                local spec=api.launch_projectile(c,dir,projectile)
                if type(spec)~='table' or not finite(spec.speed) or spec.speed<1
                    or not finite(spec.gravity) or not finite(spec.air_drag)
                    or not spec.position or not spec.direction then
                    self._target=nil
                    return self:fallback(family,'projectile_launch_unavailable')
                end
                local result,err=projectile_hit(self,c,spec.direction,spec,distinct)
                if err then self._target=nil;return self:fallback(family,err) end
                if result and api.valid_zone(result.zone) then
                    if api.same_target(result.unit,c.target) then
                        target_hits=target_hits+1;hostile_hits=hostile_hits+1
                        distinct[c.target]=true
                        if result.zone=='head' or api.is_weak(c.target,result.zone) then
                            weak_hits=weak_hits+1
                        end
                    elseif api.hostile(c.player,result.unit) then
                        hostile_hits=hostile_hits+1;distinct[result.unit]=true
                    end
                end
            else
                target_hits,hostile_hits,weak_hits=ray_hit(self,c.player,c.position,
                    dir,max_dist,target_hits,hostile_hits,weak_hits,distinct,one_ray and n or 1,c.profile)
            end
        end
        self._target=nil
        local distinct_count=count(distinct)
        local crowded=distinct_count>=2 or hostile_hits-target_hits>=math.ceil(n*.22)
        -- Reuse a private policy argument table instead of allocating one
        -- for every render/fixed-frame shot check. choose() is pure.
        local decision=self._decision
        if not decision then decision={};self._decision=decision end
        decision.family,decision.total=family,n
        decision.target_hits,decision.hostile_hits,decision.weak_hits=target_hits,hostile_hits,weak_hits
        decision.other_hostile_hits=math.max(0,hostile_hits-target_hits)
        decision.distinct_hostiles=distinct_count
        decision.min_target=minimum
        decision.near,decision.crowd,decision.disabler=c.distance<=7,crowded,c.disabler==true
        decision.cadence,decision.shots=mode.cadence,shots
        decision.continuing_auto18=c.continuing_auto18==true
        decision.galvanic136=key=='galvanic_rifle_p1_m1'
        decision.imminent=c.imminent==true
        decision.force_head=c.force_head==true
        decision.explosive=projectile and projectile.explosive
        decision.penance_accuracy=c.penance_accuracy==true
        local allowed,reason=M.choose(decision)
        if allowed then self:note('passed') else self:note('waits') end
        if reason=='near_body' then self:note('near') end
        if reason:find('crowd',1,true) or reason:find('multi_hostile80',1,true)
            or reason=='crowd_collateral' then self:note('crowd') end
        if reason=='weak_coverage' then self:note('head') end
        self.stats.last_reason=reason
        local snapshot=self.cache
        if not snapshot then snapshot={};self.cache=snapshot end
        snapshot.now,snapshot.player,snapshot.target,snapshot.family=now,c.player,c.target,family
        snapshot.force_head,snapshot.disabler=c.force_head==true,c.disabler==true
        snapshot.penance_accuracy=decision.penance_accuracy
        snapshot.imminent=c.imminent==true
        snapshot.continuing_auto18=c.continuing_auto18==true
        snapshot.distance,snapshot.max_distance=c.distance,c.max_distance
        snapshot.minimum,snapshot.lower,snapshot.cadence=minimum,lower,mode.cadence
        snapshot.configuration,snapshot.shell=mode.configuration,shell
        snapshot.mode,snapshot.weapon,snapshot.shots=c.profile.mode_key,key,shots
        snapshot.yaw,snapshot.pitch,snapshot.ry,snapshot.rp=yaw,pitch,recoil_yaw,recoil_pitch
        snapshot.direction,snapshot.position=c.direction,c.position
        snapshot.allowed,snapshot.reason=allowed,reason
        return allowed,reason,true
    end
    return self
end
return M
