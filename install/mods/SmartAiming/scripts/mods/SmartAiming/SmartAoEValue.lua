-- HOTFIX146 RAGE1080 MULTITARGET: bounded source-backed shot value selector.
-- Pure selection among CURRENT first-hit-validated hostile surfaces only.
-- Never supplies rays, attack permission, penetration success, server damage or kills.
local M = {}
local sqrt, abs, min, max = math.sqrt, math.abs, math.min, math.max
local function finite(x) return type(x)=='number' and x==x and x>-math.huge and x<math.huge end
local function bounded(x,lo,hi) return max(lo,min(hi,x)) end
local PROFILE={
    voidblast={kind='circle',radius=3.3,minimum=2,limit=12,evidence='legacy-conservative-proxy'},
    inferno={kind='cone',reach=10.5,angle=.26,minimum=2,limit=12,evidence='native-staff-cone-proxy'},
    electro={kind='chain',radius=4.1,minimum=2,limit=10,evidence='chain-proximity-not-confirmed-jump'},
    voidstrike={kind='line',reach=32,width=.25,minimum=2,limit=12,evidence='legacy-conservative-line'},
    thumper={kind='circle',radius=3.0,minimum=2,limit=10,evidence='legacy-conservative-proxy'},
    gauntlet={kind='circle',radius=2.6,minimum=2,limit=10,evidence='legacy-conservative-proxy'},
}
local function impact_of(mode)
    local c=type(mode.configuration)=='table' and mode.configuration or {}
    local scan=c.hit_scan_template
    local projectile=c.projectile
    return (type(scan)=='table' and scan) or (type(projectile)=='table' and projectile) or nil
end
function M.horizontal_pellet_pitch(shell)
    if type(shell)~='table' then return nil end
    local n,circles,scatter=shell.num_pellets,shell.num_spread_circles,shell.scatter_range
    local pitch=shell.spread_pitch
    if shell.bullseye~=true or shell.no_random_roll~=true or shell.roll_offset~=.25
        or not finite(n) or not finite(circles) or circles<1 or n~=2*circles+1 or shell.spread_yaw~=pitch
        or not finite(pitch) or pitch<=0 or pitch>35 or not finite(scatter) or scatter<0 or scatter>=.25 then return nil end
    -- Spread.target_style_spread advances half a roll per pellet here. The
    -- quarter-roll offset places them on the horizontal line, with roll jitter.
    return max(.0001,math.asin(math.sin(pitch*math.pi/180)*math.sin(2*math.pi*scatter)))
end
local function native_profile(wp)
    local mode=wp.mode
    if type(mode)~='table' then return nil end
    if mode.family=='pellets' then
        local s=mode.shotshell
        local n=s and tonumber(s.num_pellets)
        local yaw=s and tonumber(s.spread_yaw)
        local pitch=s and tonumber(s.spread_pitch)
        -- Slug and single-shell modes remain precision shots; unknown spread
        -- never becomes an invented multi-target cone.
        if not finite(n) or n<=1 or n>128 or not finite(yaw) or not finite(pitch)
           or yaw<=0 or pitch<=0 or yaw>35 or pitch>35 then return nil end
        local horizontal_pitch=M.horizontal_pellet_pitch(s)
        return {kind='pellets',shell=s,angle_yaw=yaw*math.pi/180,angle_pitch=horizontal_pitch or pitch*math.pi/180,
            reach=finite(s.range) and s.range or nil,horizontal=horizontal_pitch~=nil,
            minimum=2,limit=12,evidence=horizontal_pitch and 'native-horizontal-shotshell-envelope'
                or 'native-current-shotshell-footprint'}
    end
    local name=tostring(wp.template_name or '')
    local p2=name=='ogryn_heavystubber_p2_m2' or name=='ogryn_heavystubber_p2_m3'
    local plasma=name=='plasmagun_p1_m1' or name=='plasmagun_p1_m2'
    local phosphor=name=='phosphor_pistol_p1_m1'
    local bolt=name=='bolter_p1_m1' or name=='bolter_p1_m2' or name=='boltpistol_p1_m1' or name=='boltpistol_p1_m2'
    if p2 or plasma or phosphor or bolt then
        local cfg=wp.native_collision_config28
        local scan=type(cfg)=='table' and cfg.hit_scan_template
        local d=type(scan)=='table' and scan.damage
        local pen=type(d)=='table' and d.penetration
        local impact=type(d)=='table' and d.impact
        if mode.family~='hitscan' or wp.native_collision_kind28~='shoot_hit_scan'
            or impact_of(mode)~=scan or type(impact)~='table' or type(impact.damage_profile)~='table'
            or not finite(scan.range) or scan.range<=0 then return nil end
        if p2 and (type(pen)~='table' or pen.depth~=.75 or pen.target_index_increase~=3) then return nil end
        if plasma and (type(pen)~='table' or not finite(pen.depth) or pen.depth<=0) then return nil end
        -- DEV42: Bolt conditional effects bind to the exact selected config
        -- through the mode's own references (SmartFireCycle.describe).
        if bolt and (type(pen)~='table' or not finite(pen.depth) or pen.depth<=0
            or not finite(pen.target_index_increase) or not finite(d.explosion_arming_distance)
            or type(impact.hitmass_consumed_explosion)~='table'
            or mode.conditional_hitmass42~=impact.hitmass_consumed_explosion) then return nil end
        local width
        if scan.collision_tests~=nil then
            if type(scan.collision_tests)~='table' then return nil end
            for _,test in ipairs(scan.collision_tests) do
                if type(test)=='table' and test.test=='sphere' and test.against=='dynamics'
                    and finite(test.radius) and test.radius>0 then width=test.radius end
            end
            if not width then return nil end
        end
        -- DEV37: Phosphor M1 inherent backblast. Only the exact selected
        -- template with a once-only on-minion-hit explosion whose profile has
        -- zero attack and applies phosphor_burn is valued, as control plus one
        -- conditional burn interval; never as splash damage. Otherwise deferred.
        local backblast
        if phosphor and impact.explode_on_minion_hit==true and impact.explode_once==true then
            local ex=impact.explosion_template
            local r=type(ex)=='table' and tonumber(ex.radius)
            local edp=type(ex)=='table' and ex.damage_profile
            local pd=type(edp)=='table' and edp.power_distribution
            if finite(r) and r>0 and r<=3 and ex.on_hit_buff_template_name=='phosphor_burn'
                and type(pd)=='table' and pd.attack==0 then
                backblast={template=ex,radius=r,buff='phosphor_burn'}
            end
        end
        return {kind=plasma and 'plasma-conditional' or 'line',native_contacts29=true,
            effect_deferred29=phosphor and not backblast,backblast37=backblast,bolt42=bolt or nil,
            reach=scan.range,width=width,
            depth=type(pen)=='table' and pen.depth or nil,
            native_target_index_step=type(pen)=='table' and pen.target_index_increase or nil,
            minimum=2,limit=8,configuration=cfg,
            evidence='native-current-selected-contact-forecast29'}
    end
    -- DEV41: Arc Rifle chain from the exact action's resolved native tweak.
    local arc=wp.arc_chain41
    if mode.family=='chain' and name=='arc_rifle_p1_m1' and type(arc)=='table' then
        local cached=M._arc41
        if cached and cached.arc41==arc then return cached end
        cached={kind='arc-chain41',arc41=arc,radius=arc.radius,angle=arc.angle,zlim=arc.z,jumps=arc.jumps,
            minimum=2,limit=6,evidence='native-arc-chain-forecast41'} -- limit = damage sample budget
        M._arc41=cached
        return cached
    end
    -- DEV36: ordinary ammo flamer. Native ActionShootFlamerGas[Burst] casts
    -- rays out to size_of_flame_template().range with per-ray spread_angle
    -- (degrees); every living contact takes DEFAULT power (gas
    -- min_power_level_multiplier 1). This is a direct-pulse opportunity
    -- bound over already ray-admitted rows: no hit count, no burn stacks.
    if mode.family=='stream' and not name:find('^forcestaff_') then
        local cfg=type(mode.configuration)=='table' and mode.configuration or nil
        local gas=cfg and cfg.flamer_gas_template
        local reach=tonumber(wp.native_stream_range146)
        local spread=tonumber(wp.native_flame_spread36)
        if type(gas)~='table' or not finite(reach) or reach<=1 or reach>60
            or not finite(spread) or spread<=0 or spread>30 then return nil end
        local cached=M._flame36
        if cached and cached.reach==reach and cached.spread36==spread and cached.gas36==gas then return cached end
        cached={kind='cone',reach=reach,angle=spread*math.pi/180,spread36=spread,gas36=gas,
            direct36=true,burn_deferred36=true,minimum=2,limit=8,evidence='native-current-flame-size36'}
        M._flame36=cached
        return cached
    end
    return nil
end
-- Native staff footprint is an opportunity bound, not a hit count or damage.
-- Only the exact static one-root/one-jump graph is resolved here; unknown
-- dynamic graphs retain UNKNOWN. The staff path in ChainLightning ignores
-- its extra-jump stat, so equipped traits alone do not extend this bound.
function M.staff_secondary_geometry(action)
    if type(action)~='table' then return nil end
    if action.kind=='chain_lightning' then
        local c=action.chain_settings
        local depth=type(c)=='table' and c.max_targets_at_depth
        local root=type(depth)=='table' and depth[1]
        if type(c)=='table' and c.staff==true and c.max_jumps==1 and c.max_jumps_at_time==nil
            and c.max_targets_at_time==nil and type(depth)=='table' and #depth==1 and type(root)=='table'
            and root.num_targets==1 and root.num_targets_min==nil and root.num_targets_max==nil
            and finite(c.radius) and c.radius>0 then
            return 'chain',c.radius,2
        end
    elseif action.kind=='spawn_projectile' then
        local p=action.projectile_template
        local l=type(p)=='table' and p.locomotion_template
        local i=type(l)=='table' and l.integrator_parameters
        local v=type(l)=='table' and l.spawn_projectile_parameters
        local fuse=type(p)=='table' and type(p.damage)=='table' and p.damage.fuse
        if type(i)=='table' and type(v)=='table' and type(fuse)=='table'
            and i.gravity==0 and i.drag_coefficient==0 and i.use_actor_mass_radius==false
            and finite(i.radius) and i.radius>0 and finite(i.max_hit_count) and i.max_hit_count>=1
            and finite(v.initial_speed) and v.initial_speed>0
            and finite(fuse.fuse_time) and fuse.fuse_time>0 then
            local reach=v.initial_speed*fuse.fuse_time
            if finite(reach) then return 'line',i.radius,math.min(12,math.floor(i.max_hit_count)),reach end
        end
    end
    return nil
end
function M.profile(wp)
    if type(wp)~='table' or wp.attack_type=='melee' then return nil end
    local mode=type(wp.mode)=='table' and wp.mode or {}
    local dynamic=native_profile(wp)
    if dynamic then return dynamic end
    -- No fabricated plasma splash or shotgun spread when the runtime mode
    -- is unknown or contradicts the assumed weapon geometry.
    local name=tostring(wp.template_name or '')
    if name:find('^plasmagun_') or mode.family=='pellets' or mode.family=='single-shell' then return nil end
    local action=tostring(wp.damage_action_name or '')
    local charged=mode.charged==true or action:find('charged',1,true)~=nil
        or action=='action_trigger_explosion' or action=='action_charge'
    if name=='forcestaff_p1_m1' and (mode.family=='area-explosion' or charged) then
        return PROFILE.voidblast
    elseif name=='forcestaff_p2_m1' and (mode.family=='stream' or charged) then
        return PROFILE.inferno
    elseif name=='forcestaff_p3_m1' and charged then return PROFILE.electro
    elseif name=='forcestaff_p4_m1' and charged then return PROFILE.voidstrike
    elseif name:match('^ogryn_thumper_p1_m%d$') and mode.family=='projectile' then
        -- DEV44: M2 uses its native radii (weapon lerp, charge 1, stat buffs).
        -- first_impact_activated arms on the first hit, so the blast follows a
        -- bounce or the fuse, not the direct contact: the outer reach is cut by
        -- 1 m of displacement, never below the native close radius. Unknown
        -- radii keep the uncertain legacy proxy.
        local t=name=='ogryn_thumper_p1_m2' and wp.thumper44
        if type(t)=='table' and finite(t.radius) and finite(t.close) and t.close>=0 and t.close<t.radius then
            local c=M._thumper44
            local r=max(t.close,t.radius-1)
            if not c or c.radius~=r or c.close44~=t.close or c.falloff44~=t.falloff then
                c={kind='circle',radius=r,close44=t.close,falloff44=t.falloff,displaced44=t.first_impact,
                    minimum=2,limit=10,evidence='native-thumper-m2-radius44'}
                M._thumper44=c
            end
            return c
        end
        return PROFILE.thumper
    elseif name=='ogryn_gauntlet_p1_m1' and mode.family=='projectile' then
        return PROFILE.gauntlet
    end
    return nil
end
function M.xyz(point,out)
    if not point then return nil end
    local x,y,z
    if type(point)=='table' then x,y,z=point.x,point.y,point.z end
    if (not finite(x) or not finite(y) or not finite(z)) and Vector3 and type(Vector3.x)=='function' then
        local ok,a,b,c=pcall(function() return Vector3.x(point),Vector3.y(point),Vector3.z(point) end)
        if ok then x,y,z=a,b,c end
    end
    if finite(x) and finite(y) and finite(z) then
        out=out or {};out.x=x;out.y=y;out.z=z;return out
    end
    return nil
end
local function weight(item)
    local base=1
    if item.elite then base=base+2 end
    if item.special then base=base+2.2 end
    if item.disabler then base=base+3.5 end
    if item.crusher then base=base+3 end
    if item.monster then base=base+3.5 end
    return base
end
-- HOTFIX146 NEXT: per-call snapshot/scratch. No cross-frame coordinates or enemy state
-- are cached. This avoids the former O(K^2) vector normalization/3D sqrt path.
-- Lua executes this synchronously; a reentrant call gets a private scratch arena.
local SIN_SCRATCH={busy=false, origin={}, slots={}}
for i=1,16 do SIN_SCRATCH.slots[i]={} end
local function acquire_scratch()
    if not SIN_SCRATCH.busy then SIN_SCRATCH.busy=true;return SIN_SCRATCH end
    local fallback={busy=true,origin={},slots={}}
    for i=1,16 do fallback.slots[i]={} end
    return fallback
end
local function release_scratch(scratch)
    if scratch==SIN_SCRATCH then SIN_SCRATCH.busy=false end
end
local function fill_snapshots(items,limit,scratch,stop20)
    for i=1,limit do
        if stop20 and stop20() then return false end
        local dst=scratch.slots[i]
        local item=items[i]
        local p=item and item.position
        local vec=p and M.xyz(p,dst)
        dst.valid=vec~=nil and not item.forbidden
        dst.item=item
        if dst.valid then
            dst.weight=weight(item)
            local hp=tonumber(item.health)
            local damage=tonumber(item.damage_estimate)
            dst.known=finite(hp) and hp>0 and finite(damage) and damage>0
            dst.hp=dst.known and hp or 0
            dst.dmg=dst.known and damage or 0
            dst.armor_type=item.armor_type
            dst.breed_armor_type=item.breed_armor_type
            dst.native_armor_stop146=item.native_armor_stop146==true
        else
            dst.known=false
        end
    end
    return true
end
local function factor_for(profile,origin,anchor,target,primary,anchor_dist,ux,uy,uz,reach,tan_angle)
    local dx,dy,dz=target.x-anchor.x,target.y-anchor.y,target.z-anchor.z
    local kind=profile.kind
    if kind=='plasma-conditional' then
        local exp=profile.armor_explosions and profile.armor_explosions[anchor.armor_type]
        local radius=exp and (tonumber(exp.min_radius) or tonumber(exp.radius))
        local arming=profile.arming_distance
        -- The originating shot distance is constant for every collateral target
        -- of a given anchor. Compute it ONCE per anchor in the outer K loop.
        if finite(radius) and radius>0 and radius<=12
            and (not finite(arming) or (anchor_dist and anchor_dist>=arming)) then
            local d2=dx*dx+dy*dy+dz*dz
            if d2<=radius*radius then return 1-.4*d2/(radius*radius) end
        end
    end
    if kind=='circle' or kind=='chain' then
        local radius=profile.radius
        if not finite(radius) or radius<=0 then return 0 end
        local d2=dx*dx+dy*dy+dz*dz
        if d2>radius*radius then return 0 end
        -- DEV44: native close profile inside the close radius, else the
        -- outer profile weighted by the native squared falloff (a decision
        -- weight, not damage).
        local close=profile.close44
        if finite(close) and close<radius then
            if d2<=close*close then return 1-.1*d2/max(close*close,.01) end
            local f=(sqrt(d2)-close)/(radius-close)
            return profile.falloff44 and .65*(1-f*f) or .65
        end
        return 1-.35*d2/(radius*radius)
    end
    if not origin or not ux then return 0 end
    local vx,vy,vz=target.x-origin.x,target.y-origin.y,target.z-origin.z
    local along=vx*ux+vy*uy+vz*uz
    if along<.3 or (finite(reach) and along>reach) then return 0 end
    local perp2=max(0,vx*vx+vy*vy+vz*vz-along*along)
    if kind=='line' or kind=='plasma-conditional' then
        local w=profile.width or .1
        if perp2>w*w then return 0 end
        if primary then return 1 end
        local factor=.70*(1-.30*perp2/(w*w))
        if kind=='plasma-conditional' then
            local anchor_along=(anchor.x-origin.x)*ux+(anchor.y-origin.y)*uy+(anchor.z-origin.z)*uz
            if along>anchor_along+.05 then factor=factor*.70 end
        end
        return factor
    end
    if kind=='pellets' then
        local ya,pa=profile.angle_yaw,profile.angle_pitch
        local yaw_cross=abs(vx*uy-vy*ux)
        local pitch_delta=abs(vz-along*uz)
        if profile.horizontal then
            local planar=sqrt(max(0,1-uz*uz))
            if planar<.001 then return primary and 1 or 0 end
            yaw_cross,pitch_delta=yaw_cross/planar,pitch_delta/planar
        end
        -- Early reject using tan monotonicity; reserve atan for candidates
        -- inside the actual native yaw/pitch spread rectangle.
        local ty=profile._tan_yaw or math.tan(ya)
        local tp=profile._tan_pitch or math.tan(pa)
        if yaw_cross>along*ty or pitch_delta>along*tp then return 0 end
        if primary then return 1 end
        local yaw=math.atan(yaw_cross/along)
        local pitch=math.atan(pitch_delta/along)
        local edge=max(yaw/ya,pitch/pa)
        return bounded(1-edge*edge,0,1)
    end
    local width=tan_angle*along+.25
    if perp2>width*width then return 0 end
    return 1-.30*perp2/(width*width)
end
-- Current contact rows are supplied by the existing ray owner within the
-- shared optional deadline. They are never stored in the reusable scratch arena.
local XYZ37={}
local function choose_contacts29(items,original,profile,stop,query)
    if type(stop)~='function' or type(query)~='function' or profile.effect_deferred29 then return nil end
    local allowed={}
    local limit=math.min(#items,profile.limit or 8)
    for i=1,limit do
        local item=items[i]
        if not item.forbidden and not item.urgent then allowed[item.unit]=item end
    end
    local ordinary=allowed[original]
    if not ordinary then return nil end
    local banned42
    if profile.bolt42 then
        banned42={}
        for i=1,#items do if items[i].forbidden then banned42[items[i].unit]=true end end
    end
    local function score(item,primary_only)
        if stop() then return nil end
        local witness=query(item,stop)
        if type(witness)~='table' or witness.configuration~=profile.configuration
            or type(witness.rows)~='table' or #witness.rows==0 then return nil end
        local first=witness.rows[1]
        if first.unit~=item.unit or first.zone~=item.anchor.hit_zone then return nil end
        local value,count,damage,kills=0,0,0,0
        local bb=not primary_only and profile.backblast37 or nil
        local bolt=not primary_only and profile.bolt42 or nil
        local dealt=(bb or bolt) and {} or nil
        for i,r in ipairs(witness.rows) do
            if stop() then return nil end
            if primary_only and i>1 then break end
            local target=allowed[r.unit]
            if not target then break end
            local hp=target.health
            if not finite(hp) or hp<=0 or not finite(r.damage) or r.damage<=0 then break end
            local w=weight(target)
            local fraction=i==1 and 1 or .70 -- forecast confidence, never a native multiplier
            local benefit=min(hp,r.damage)/hp*w*fraction
            damage=damage+benefit;count=count+1
            local k=r.damage>=hp*1.05 and fraction*.92 or 0
            kills=kills+k;value=value+k*100+benefit*9+w*fraction
            if dealt then dealt[r.unit]=r.damage end
        end
        if count==0 then return nil end
        -- DEV37: one native backblast at the first-hit point (explode_once).
        -- Neighbors inside its radius get the zero-attack impact (control) and,
        -- like the direct target (on-equip phosphor_burn_on_ranged, 1 stack),
        -- one conditional burn interval when not already burning. The burn is
        -- half-confidence and never a direct hit, receipt or full 20 s DoT.
        local effect37=0
        if bb then
            local blast
            local geo=type(witness.effect_geometry)=='table' and witness.effect_geometry or nil
            for _,e in ipairs(geo or {}) do
                if type(e)=='table' and e.kind=='impact-conditioned' and e.template==bb.template
                    and e.unit==first.unit then blast=e;break end
            end
            if blast and finite(blast.x) and finite(blast.y) and finite(blast.z) then
                local r2=bb.radius*bb.radius
                for i=1,limit do
                    if stop() then return nil end
                    local target=allowed[items[i].unit]
                    local hp=target and target.health
                    local p=target and finite(hp) and hp>0 and M.xyz(target.position,XYZ37)
                    local inside=p and ((p.x-blast.x)^2+(p.y-blast.y)^2+(p.z-blast.z)^2)<=r2
                    local direct=target and dealt[target.unit]
                    if inside or (direct and target.unit==first.unit) then
                        local left=hp-(direct or 0)
                        if left>0 then
                            local w=weight(target)
                            local tick=tonumber(target.burn_tick37)
                            local burn=target.burning37~=true and finite(tick) and tick>0 and tick or 0
                            local benefit=min(left,burn)/hp*w*.5
                            local k=burn>0 and burn>=left*1.05 and .46 or 0
                            kills=kills+k;damage=damage+benefit
                            value=value+k*100+benefit*9+(direct and 0 or w*.25)
                            -- DEV37: on-equip rending on the surviving direct
                            -- target, priced as ONE follow-up shot's extra damage
                            -- at half confidence; future value, never a kill.
                            local rend=direct and target.unit==first.unit and tonumber(target.rend37)
                            if finite(rend) and rend>0 and left-burn>0 then
                                local extra=min(left-burn,rend)/hp*w*.5
                                damage=damage+extra;value=value+extra*9
                            end
                            if not direct then count=count+1;effect37=effect37+1 end
                        end
                    end
                end
            end
        end
        witness.backblast37=effect37
        -- DEV42: one conditional native Bolt explosion: the hitmass kill/stop
        -- on the depleting contact, or the static stop after surviving hit
        -- mass. Victims, radius, cover and falloff come from the forecast's
        -- native estimate; each is a 0.6-confidence forecast, never a receipt.
        -- A forbidden unit or dormant Daemonhost in the blast rejects the ray.
        local effect42=0
        if bolt then
            for _,e in ipairs(type(witness.effect_geometry)=='table' and witness.effect_geometry or {}) do
                local list=type(e)=='table' and (e.kind=='hitmass-conditioned' or e.kind=='static-stop-conditioned')
                    and e.victims42 or nil
                if type(list)=='table' then
                    if list.witch42 then return nil end
                    for _,v in ipairs(list) do
                        if stop() then return nil end
                        if banned42[v.unit] then return nil end
                        local target=allowed[v.unit]
                        local hp=target and target.health
                        local left=finite(hp) and hp-(dealt[v.unit] or 0) or 0
                        if left>0 and finite(v.damage) and v.damage>0 then
                            local w=weight(target)
                            local benefit=min(left,v.damage)/hp*w*.6
                            local k=v.damage>=left*1.05 and .55 or 0
                            kills=kills+k;damage=damage+benefit
                            value=value+k*100+benefit*9+(dealt[v.unit] and 0 or w*.6)
                            if not dealt[v.unit] then count=count+1;effect42=effect42+1 end
                            dealt[v.unit]=(dealt[v.unit] or 0)+v.damage
                        end
                    end
                end
            end
        end
        witness.bolt42=effect42
        return value,count,damage,kills,witness
    end
    -- Compare ordinary current best on its actual ray, including any
    -- independently available downstream opportunity, not a weaker fake baseline.
    local bv,bc=score(ordinary,false)
    if not bv then return nil end
    local best,bv2,bc2,bd,bk,bw
    for i=1,limit do
        if stop() then return nil end
        local item=items[i]
        if item.unit~=original and allowed[item.unit] then
            local v,c,d,k,w=score(item,false)
            if v and c>=2 and v-bv>=max(2.3,abs(bv)*.20) and (not bv2 or v>bv2) then
                best,bv2,bc2,bd,bk,bw=item,v,c,d,k,w
            end
        end
    end
    if stop() or not best then return nil end
    -- Only scalar diagnostics escape; no native hit/actor/config arrays.
    return best,bv2,bc2,{confidence='CURRENT_GEOMETRY_NONCRIT_FORECAST_NOT_NATIVE_HIT',
        predicted_kills_proxy=bk,expected_damage_proxy=bd,coverage=bc2,known_damage_targets=bc2,
        geometry_source=profile.evidence,native_collision='CURRENT_SELECTED_QUERY',
        server_damage='NOT_OBSERVED',confirmed_kills='NOT_OBSERVED',
        penetration_confidence=bw.exit_status,armor_abort='NATIVE_READ_ONLY_GUARDS',
        conditional_effect_targets37=bw.backblast37,conditional_explosion_targets42=bw.bolt42,
        baseline_coverage=bc,selected_action=bw.action}
end
-- DEV41: native Arc Rifle chain (ActionShootHitScan._try_make_chain_from_shoot,
-- ChainLightning.jump / is_valid_target). Root = the hit minion if it survives
-- the direct shot (it takes link depth 1), else an enemy within radius of the
-- dead one (any direction). Then up to `jumps` single-child jumps from each
-- source: within radius, |dz| <= zlim, flat angle between the travel
-- direction (toward the player, later toward the parent) and source - target
-- <= angle. Each node electrocutes itself, so jumps need no prior effect.
-- Broadphase order is unknown: the WORST eligible candidate is taken. Links
-- are 0.6-confidence forecasts; no LOS ray, never a receipt.
local ARC41={a={},t={},o={}}
local LINK_KEYS41={'arc_link41_1','arc_link41_2','arc_link41_3','arc_link41_4','arc_link41_5'}
local function arc_score41(items,limit,idx,origin,profile,allowed,stop,los)
    local anchor=items[idx]
    local A=anchor and allowed[anchor.unit]
    local hp=A and A.health
    local direct=A and tonumber(A.damage_estimate)
    local pa=A and M.xyz(A.position,ARC41.a)
    local po=M.xyz(origin,ARC41.o)
    if not pa or not po or not finite(hp) or hp<=0 or not finite(direct) or direct<=0 then return nil end
    local w=weight(A)
    local kills=direct>=hp*1.05 and .92 or 0
    local benefit=min(hp,direct)/hp*w
    local value,count,damage,links=kills*100+benefit*9+w,1,benefit,0
    local visited={[A.unit]=true}
    local radius,zlim,angle=profile.radius,profile.zlim,profile.angle
    local r2=radius*radius
    local cos_limit=math.cos(angle)
    -- Unknown link damage still consumes the jump (zero credit): conservative.
    local function credit(item,depth,left)
        local key=LINK_KEYS41[depth]
        local l=key and tonumber(item[key])
        if not finite(l) or l<=0 or left<=0 then return 0,0 end
        return min(left,l)/item.health*weight(item)*.6,(l>=left*1.05 and .6*.92 or 0)
    end
    local sx,sy,sz,src
    local tx,ty -- flat travel direction
    if direct<hp then
        src=A.unit
        local b,k=credit(A,1,hp-direct)
        if b>0 then value=value+k*100+b*9;kills=kills+k;damage=damage+b;links=links+1 end
        sx,sy,sz=pa.x,pa.y,pa.z
    else
        -- Native fallback root: an enemy within radius of the dead target.
        local worst,wb,wk,wx,wy,wz
        for i=1,limit do
            if stop() then return nil end
            local it=allowed[items[i].unit]
            local p=it and not visited[it.unit] and finite(it.health) and it.health>0 and M.xyz(it.position,ARC41.t)
            if p and (p.x-pa.x)^2+(p.y-pa.y)^2+(p.z-pa.z)^2<=r2 then
                local b,k=credit(it,1,it.health)
                if not worst or b<wb then worst,wb,wk,wx,wy,wz=it,b,k,p.x,p.y,p.z end
            end
        end
        if not worst then return value,count,damage,kills,links end
        value=value+wk*100+wb*9+weight(worst)*.25;kills=kills+wk;damage=damage+wb
        count=count+1;links=links+1;visited[worst.unit]=true
        sx,sy,sz,src=wx,wy,wz,worst.unit
    end
    tx,ty=po.x-sx,po.y-sy
    local tl=sqrt(tx*tx+ty*ty)
    if tl<.1 then return value,count,damage,kills,links end
    tx,ty=tx/tl,ty/tl
    local blocked={}
    for depth=2,1+(profile.jumps or 0) do
        local worst,wb,wk,wx,wy,wz
        for k in pairs(blocked) do blocked[k]=nil end -- LOS is per source
        for i=1,limit do
            if stop() then return nil end
            local it=allowed[items[i].unit]
            local p=it and not visited[it.unit] and not blocked[it.unit] and finite(it.health) and it.health>0
                and M.xyz(it.position,ARC41.t)
            if p and abs(p.z-sz)<=zlim then
                local dx,dy=sx-p.x,sy-p.y
                local fl=sqrt(dx*dx+dy*dy)
                if fl>=.1 and dx*dx+dy*dy+(sz-p.z)^2<=r2 and (dx*tx+dy*ty)/fl>=cos_limit then
                    local b,k=credit(it,depth,it.health)
                    if not worst or b<wb then worst,wb,wk,wx,wy,wz=it,b,k,p.x,p.y,p.z end
                end
            end
        end
        if not worst then break end
        -- DEV41: native jump needs line of sight from the source (or target
        -- cover). A blocked worst candidate is dropped and the next worst is
        -- tried for the same jump; unknown LOS ends the credited chain.
        if los then
            local seen=los(src,worst.unit)
            if seen==nil then break end
            if seen==false then
                blocked[worst.unit]=true
                local retry=true
                worst=nil
                while retry do
                    retry=false
                    for i=1,limit do
                        if stop() then return nil end
                        local it=allowed[items[i].unit]
                        local p=it and not visited[it.unit] and not blocked[it.unit] and finite(it.health)
                            and it.health>0 and M.xyz(it.position,ARC41.t)
                        if p and abs(p.z-sz)<=zlim then
                            local dx,dy=sx-p.x,sy-p.y
                            local fl=sqrt(dx*dx+dy*dy)
                            if fl>=.1 and dx*dx+dy*dy+(sz-p.z)^2<=r2 and (dx*tx+dy*ty)/fl>=cos_limit then
                                local b,k=credit(it,depth,it.health)
                                if not worst or b<wb then worst,wb,wk,wx,wy,wz=it,b,k,p.x,p.y,p.z end
                            end
                        end
                    end
                    if worst then
                        local again=los(src,worst.unit)
                        if again==nil then worst=nil
                        elseif again==false then blocked[worst.unit]=true;worst=nil;retry=true end
                    end
                end
                if not worst then break end
            end
        end
        value=value+wk*100+wb*9+weight(worst)*.25;kills=kills+wk;damage=damage+wb
        count=count+1;links=links+1;visited[worst.unit]=true
        src=worst.unit
        local nx,ny=sx-wx,sy-wy
        local nl=sqrt(nx*nx+ny*ny)
        if nl<.1 then break end
        tx,ty=nx/nl,ny/nl
        sx,sy,sz=wx,wy,wz
    end
    return value,count,damage,kills,links
end
local function choose_arc41(items,original,origin,profile,stop,los)
    if type(stop)~='function' then stop=function() return false end end
    local limit=min(#items,profile.limit or 8)
    local allowed={}
    for i=1,limit do
        local item=items[i]
        if not item.forbidden and not item.urgent then allowed[item.unit]=item end
    end
    local oi
    for i=1,limit do if items[i].unit==original then oi=i;break end end
    if not oi or not allowed[original] then return nil end
    local bv,bc=arc_score41(items,limit,oi,origin,profile,allowed,stop,los)
    if not bv then return nil end
    local best,v2,c2,d2,k2,l2
    for i=1,limit do
        if stop() then return nil end
        if i~=oi and allowed[items[i].unit] then
            local v,c,d,k,l=arc_score41(items,limit,i,origin,profile,allowed,stop,los)
            if v and c>=2 and v-bv>=max(2.3,abs(bv)*.20) and (not v2 or v>v2) then
                best,v2,c2,d2,k2,l2=items[i],v,c,d,k,l
            end
        end
    end
    if stop() or not best then return nil end
    return best,v2,c2,{confidence='CURRENT_GEOMETRY_NONCRIT_FORECAST_NOT_NATIVE_HIT',
        predicted_kills_proxy=k2,expected_damage_proxy=d2,coverage=c2,known_damage_targets=c2,
        geometry_source=profile.evidence,chain_links41=l2,server_damage='NOT_OBSERVED',
        confirmed_kills='NOT_OBSERVED',baseline_coverage=bc}
end
function M.choose(items,original,origin,profile,original_only,stop18,query29)
    if stop18 and stop18() then return nil end
    if not profile or type(items)~='table' or #items<2 then return nil end
    if profile.kind=='arc-chain41' then
        if original_only then return nil end
        return choose_arc41(items,original,origin,profile,stop18,query29)
    end
    if profile.native_contacts29 then
        if original_only then return nil end
        return choose_contacts29(items,original,profile,stop18,query29)
    end
    local limit=min(#items,profile.limit or 12)
    local original_idx
    for i=1,limit do if items[i].unit==original then original_idx=i;break end end
    if not original_idx then return nil end
    local original_item=items[original_idx]
    -- Never redirect from an urgent first-hit-verified disabler or rescue.
    if original_item.urgent or original_item.forbidden then return nil end
    local scratch=acquire_scratch()
    -- Never leave the one reusable arena marked busy when a malformed native
    -- snapshot, metamethod or vector conversion raises during selection.
    local ok146,choice146,score146,covered146,evidence146=pcall(function()
    local pos=M.xyz(origin,scratch.origin)
    if not fill_snapshots(items,limit,scratch,stop18) then return nil end
    local slots=scratch.slots
    local best,best_key,best_count=nil,nil,0
    local best_known,best_kills,best_damage=0,0,0
    local baseline=nil
    local tan_angle=math.tan(profile.angle or .2)
    for i=original_only and original_idx or 1,original_only and original_idx or limit do
        if stop18 and stop18() then return nil end
        local anchor=slots[i]
        if anchor.valid then
            local ux,uy,uz,anchor_dist=nil,nil,nil,nil
            if pos then
                local ax,ay,az=anchor.x-pos.x,anchor.y-pos.y,anchor.z-pos.z
                local al2=ax*ax+ay*ay+az*az
                if al2>=.0625 then
                    anchor_dist=sqrt(al2)
                    local il=1/anchor_dist
                    ux,uy,uz=ax*il,ay*il,az*il
                end
            end
            local kills,damage,threat,count,known=0,0,0,0,0
            local factors=scratch.factors or {}
            scratch.factors=factors
            local pellet_sum=0
            local nearest_armor_stop=nil
            if profile.kind=='line' or profile.kind=='plasma-conditional' then
                -- Native Armor.aborts_attack can terminate a line before a
                -- downstream enemy. The runtime capture is an exact armor
                -- override at THIS validated hit zone; unknown != clear.
                for j=1,limit do
                    if stop18 and stop18() then return nil end
                    local other=slots[j]
                    if other.valid and other.native_armor_stop146 and pos and ux then
                        local vx,vy,vz=other.x-pos.x,other.y-pos.y,other.z-pos.z
                        local t=vx*ux+vy*uy+vz*uz
                        local p2=math.max(0,vx*vx+vy*vy+vz*vz-t*t)
                        if t>0 and p2<=((profile.width or .1)^2) and
                            (not nearest_armor_stop or t<nearest_armor_stop) then
                            nearest_armor_stop=t
                        end
                    end
                end
            end
            if profile.kind=='pellets' then
                for j=1,limit do
                    if stop18 and stop18() then return nil end
                    local other=slots[j]
                    local f=other.valid and factor_for(profile,pos,anchor,other,j==i,
                        anchor_dist,ux,uy,uz,profile.reach,tan_angle) or 0
                    factors[j]=f
                    pellet_sum=pellet_sum+f
                end
            end
            for j=1,limit do
                if stop18 and stop18() then return nil end
                local other=slots[j]
                if other.valid then
                    local factor,power_factor
                    if profile.kind=='pellets' then
                        -- Share the physical pellet budget. Native min_num_hits
                        -- floors damage power only after a pellet has connected.
                        factor=factors[j]/math.max(1,pellet_sum)
                        local shell=profile.shell or {}
                        local n=tonumber(shell.num_pellets)
                        if not finite(n) or n*factor<1 then factor=0 end
                        local floor=type(shell.min_num_hits)=='table' and other.breed_armor_type
                            and tonumber(shell.min_num_hits[other.breed_armor_type])
                        if factor>0 and finite(floor) and floor>0 and floor<=n then
                            power_factor=max(factor,floor/n)
                        end
                    else
                        factor=factor_for(profile,pos,anchor,other,j==i,
                            anchor_dist,ux,uy,uz,profile.reach,tan_angle)
                        if factor>0 and nearest_armor_stop and pos and ux then
                            local tx,ty,tz=other.x-pos.x,other.y-pos.y,other.z-pos.z
                            local t=tx*ux+ty*uy+tz*uz
                            if t>nearest_armor_stop+.05 then factor=0 end
                        end
                    end
                    if factor>0 then
                        count=count+1
                        local w=other.weight
                        local k=0
                        if other.known then
                            local dealt=other.dmg*(power_factor or factor)
                            if dealt>=other.hp*1.05 then
                                k=j==i and .92 or factor*.72
                            end
                            damage=damage+min(other.hp,dealt)/max(1,other.hp)*w
                            known=known+1
                        end
                        kills=kills+k
                        threat=threat+w*factor
                    end
                end
            end
            local key=kills*100+damage*9+threat
            if i==original_idx then baseline=key end
            if count>=(original_only and 1 or profile.minimum or 2) and
                (not best_key or key>best_key or (key==best_key and i==original_idx)) then
                best,best_key,best_count=anchor.item,key,count
                best_known,best_kills,best_damage=known,kills,damage
            end
        end
    end
    if (stop18 and stop18()) or not best or not baseline then return nil end
    if not original_only and (best.unit==original or best_key-baseline<max(2.3,abs(baseline)*.20) or best_count<2) then return nil end
    return best,best_key,best_count,{
        predicted_kills_proxy=best_known>0 and best_kills or nil,
        expected_damage_proxy=best_known>0 and best_damage or nil,
        known_damage_targets=best_known,coverage=best_count,
        confidence='HEURISTIC_OFFLINE_NOT_NATIVE_HIT',
        geometry_source=profile.evidence or 'unverified-legacy-model',
        native_collision='NOT_REPLAYED_BY_LOCAL_SCORER',
        server_damage='NOT_OBSERVED',confirmed_kills='NOT_OBSERVED',
        penetration_confidence=(profile.kind=='line' or profile.kind=='plasma-conditional')
            and 'UNCONFIRMED_HIT_MASS_STOP_CONSERVATIVE' or 'NOT_APPLICABLE',
        pellet_allocation=profile.kind=='pellets' and 'SHARED_SHELL_POOL_ESTIMATE' or 'NOT_APPLICABLE',
        armor_abort=(profile.kind=='line' or profile.kind=='plasma-conditional')
            and 'SOURCE_KNOWN_STOP_CHECK_ONLY' or 'NOT_APPLICABLE'}
    end)
    for i=1,limit do
        local slot=scratch.slots[i]
        slot.item=nil;slot.valid=false;slot.known=false
    end
    release_scratch(scratch)
    if not ok146 then return nil end
    return choice146,score146,covered146,evidence146
end
-- HOTFIX146: native head-triggered explosion sensor for the 2026 event.
-- Co-located with the bounded multi-target planner to preserve the original
-- 760 production Lua files, single module loader and historical runner layout.
do
    -- HOTFIX146: The Grandfather's Gifts / Mutated Horrors, native 2026 condition.
    -- This is a READ-ONLY sensor and scorer, NOT a projectile or hit producer.
    -- Sources: mutator_live_event_nurgle_explosion_2026_templates,
    -- mutator_buff_templates, minion_explosion_templates, mutator_manager.
    -- A ranged HEAD damage proc explodes only once current HP <= 30%.
    -- The explosion has radius 4.5m and override_friendly_fire=true.
    -- Explosion damage does NOT establish chained ranged head procs.
    local N={}
    N.mutator='mutator_nurgle_explosion_2026_headshot_parasite_enemies'
    N.keyword='has_nurgle_parasite'
    -- Exact 2026 explosion template (not the older 6m head_parasite):
    -- nurgle_head_parasite_nurgle_explosion_2026 {min_radius=1,radius=4.5,
    -- scalable_radius=true}. Source buff_stop invokes Explosion.create_explosion
    -- with charge_level=1, so Explosion.radii returns 4.5 for this event.
    N.radius=4.5
    N.native_charge_level=1
    N.friend_clearance=5.0
    local sqrt=math.sqrt
    local function finite(n) return type(n)=='number' and n==n and n>-math.huge and n<math.huge end
    local function xyz(p)
        if type(p)=='table' and finite(p.x) and finite(p.y) and finite(p.z) then
            return p.x,p.y,p.z
        end
        if p and Vector3 and type(Vector3.x)=='function' then
            local ok,x,y,z=pcall(function() return Vector3.x(p),Vector3.y(p),Vector3.z(p) end)
            if ok and finite(x) and finite(y) and finite(z) then return x,y,z end
        end
    end
    local function dist(a,b)
        local x,y,z=xyz(a)
        local xx,yy,zz=xyz(b)
        if not x or not xx then return nil end
        return sqrt((x-xx)^2+(y-yy)^2+(z-zz)^2)
    end
    N.distance=dist
    function N.event_active()
        local managers=rawget(_G,'Managers')
        local manager=managers and managers.state and managers.state.mutator
        if not manager or type(manager.mutator)~='function' then return false,'mutator_unavailable' end
        local ok,entry=pcall(manager.mutator,manager,N.mutator)
        if not ok or not entry or type(entry.is_active)~='function' then return false,'mutator_not_active' end
        local valid,active=pcall(entry.is_active,entry)
        return valid and active==true,valid and 'native_mutator' or 'mutator_unknown'
    end
    function N.unit_mutated(unit)
        local script=rawget(_G,'ScriptUnit')
        if not unit or not script or type(script.has_extension)~='function' then
            return false,'buff_unavailable'
        end
        local ok,buff=pcall(script.has_extension,unit,'buff_system')
        if not ok or not buff or type(buff.has_keyword)~='function' then
            return false,'buff_unavailable'
        end
        local good,flag=pcall(buff.has_keyword,buff,N.keyword)
        return good and flag==true,good and 'native_buff' or 'buff_unknown'
    end
    function N.current_health_ratio(unit)
        local script=rawget(_G,'ScriptUnit')
        if not unit or not script or type(script.has_extension)~='function' then return nil end
        local ok,ext=pcall(script.has_extension,unit,'health_system')
        if not ok or not ext or type(ext.current_health_percent)~='function' then return nil end
        local yes,fraction=pcall(ext.current_health_percent,ext)
        return yes and finite(fraction) and fraction>=0 and fraction<=1 and fraction or nil
    end
    function N.supported_mode(wp)
        if type(wp)~='table' or wp.attack_type=='melee' then return false end
        local mode=wp.mode
        local family=type(mode)=='table' and mode.family
        -- Native spray, pellets and AoE are not proven HEAD hit-zone delivery.
        -- Single bullet, direct hitscan and a separately validated slug can qualify.
        return wp.pellet~=true and (family=='hitscan' or family=='single-shell')
    end
    function N.unit_position(unit)
        local lookup=rawget(_G,'POSITION_LOOKUP')
        local point=lookup and lookup[unit]
        if xyz(point) then return point end
        local U=rawget(_G,'Unit')
        if U and type(U.world_position)=='function' then
            local ok,p=pcall(U.world_position,unit,1)
            if ok and xyz(p) then return p end
        end
        return nil
    end
    function N.friend_safe(unit,player_unit)
        local managers=rawget(_G,'Managers')
        local player_manager=managers and managers.player
        if not player_manager or type(player_manager.players)~='function' then
            return false,'roster_unavailable'
        end
        local origin=N.unit_position(unit)
        if not origin then return false,'explosion_origin_unknown' end
        local ok,players=pcall(player_manager.players,player_manager)
        if not ok or type(players)~='table' then return false,'roster_unavailable' end
        if not player_unit then return false,'player_unknown' end
        local witnessed=false
        for _,player in pairs(players) do
            if type(player)=='table' then
                local friend=player.player_unit
                if friend then
                    if friend==player_unit then witnessed=true end
                    local p=N.unit_position(friend)
                    local d=p and dist(origin,p)
                    if not d then return false,'ally_position_unknown' end
                    if d<N.friend_clearance then return false,'friend_in_blast' end
                end
            end
        end
        if not witnessed then
            local p=N.unit_position(player_unit)
            local d=p and dist(origin,p)
            if not d then return false,'player_position_unknown' end
            if d<N.friend_clearance then return false,'player_in_blast' end
        end
        return true,'friend_clearance_native_radius'
    end
    -- Strictly confirms the source HEAD proc's post-damage 30%-HP condition.
    -- A native estimate is a hypothesis, never reported server damage.
    function N.trigger_possible(unit,damage,hp)
        local fraction=N.current_health_ratio(unit)
        if fraction==nil then return false,'health_fraction_unknown' end
        if fraction<=.30 then return true,'below_30pct_pre_hit' end
        if not finite(damage) or damage<=0 or not finite(hp) or hp<=0 then
            return false,'damage_unavailable'
        end
        if fraction*math.max(0,1-damage/hp)<=.30 then
            return true,'predicted_after_hit_below_30pct'
        end
        return false,'not_below_native_trigger_threshold'
    end
    function N.probe(unit,player_unit,wp,head,damage,hp)
        if not head or head.hit_zone~='head' or not head.point_box then return nil,'head_not_ray_admitted' end
        if not N.supported_mode(wp) then return nil,'native_headshot_mode_unverified' end
        local alive=rawget(_G,'HEALTH_ALIVE')
        if type(alive)=='table' and alive[unit]==false then return nil,'target_dead' end
        if not N.event_active() then return nil,'event_inactive' end
        if not N.unit_mutated(unit) then return nil,'unit_not_mutated' end
        local may,why=N.trigger_possible(unit,damage,hp)
        if not may then return nil,why end
        local safe,reason=N.friend_safe(unit,player_unit)
        if not safe then return nil,reason end
        return {trigger='PREDICTED_NOT_CONFIRMED',trigger_reason=why,
            explosion_radius=N.radius,explosion_charge_level=N.native_charge_level,
            friendly_fire_override=true,chain_reaction='NOT_SOURCE_CONFIRMED',
            head_hit='REQUEST_ONLY',explosion_start='UNKNOWN_SERVER',
            damage='UNKNOWN_SERVER',kills='UNKNOWN_SERVER',source='2026-native-head-ranged-30pct'}
    end
    function N.choose(items,incumbent,player_unit,wp,stop18)
        if type(items)~='table' or #items<2 or not incumbent
            or not N.supported_mode(wp) or not N.event_active() then return nil end
        if incumbent.rescue_focus or incumbent.safe_burster97 or incumbent.daemon_focus then return nil end
        local best,report,score=nil,nil,0
        local positions={}
        for i=1,math.min(#items,12) do
            if stop18 and stop18() then return nil end
            local item=items[i]
            if item and not item.forbidden then positions[i]=N.unit_position(item.unit) end
        end
        for i=1,math.min(#items,12) do
            if stop18 and stop18() then return nil end
            local entry=items[i]
            if entry and not entry.forbidden and entry.head and entry.seed then
                local event=N.probe(entry.unit,player_unit,wp,entry.head,entry.head_damage,entry.health)
                if event then
                    local center=positions[i]
                    local nearby=0
                    for j=1,math.min(#items,12) do
                        if stop18 and stop18() then return nil end
                        if j~=i and items[j] and not items[j].forbidden then
                            local other=positions[j]
                            local d=center and other and dist(center,other)
                            if d and d<=N.radius then nearby=nearby+1 end
                        end
                    end
                    -- Geometric group control only; no invented damage or kill chance.
                    local close=tonumber(entry.seed.threat_tier146) or 0
                    local candidate_score=nearby*3+math.min(2,close)
                    if nearby>=1 and candidate_score>score and
                        (entry.unit==incumbent.unit or close>=(tonumber(incumbent.threat_tier146) or 0)) then
                        best,score=entry.head,candidate_score
                        report={coverage_geometric=nearby+1,expected_kills=nil,
                            expected_damage=nil,confidence='NATIVE_PROC_CONDITION_PREDICTED_ONLY',
                            event=event,chain='NO_UNVERIFIED_CHAIN'}
                    end
                end
            end
        end
        if (stop18 and stop18()) or not best or (best.unit==incumbent.unit and incumbent.hit_zone=='head') then return nil end
        return best,report
    end
    M.nurgle2026=N
end
return M
