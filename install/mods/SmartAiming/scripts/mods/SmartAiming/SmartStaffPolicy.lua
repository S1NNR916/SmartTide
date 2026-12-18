-- HOTFIX146 INFERNO: source-backed Soulblaze snapshot utility, adaptive LPM/PPM
-- ranking, bounded natural stream extension; no fabricated hits or bypasses.
-- HOTFIX134: source-derived native-cone PPM alignment separate from precision LPM.
-- HOTFIX132: distance-aware staff targeting, projectile totems, stronger native burn/chain windows.
-- HOTFIX121: useful-power Voidblast AoE policy, no solo-hound charged RMB.
-- Pure decisions; no inputs, network messages, mutations or game globals here.
-- Source: Darktide 1.13.4 forcestaff_p{1,2,3,4}_m1 and weapon_charge_templates.
local M = {}
local STAFF = {
    forcestaff_p1_m1={name='voidblast',charge_action='action_charge',fire_action='action_trigger_explosion',
        fire_input='trigger_explosion',radius=4.0,reach=21.5,release=0.09,primary=0.075,
        charge_percent=0.30,full_percent=0.06,charge_duration=0.50,slow_duration=3.00,
        charge_template='forcestaff_p1_m1_charge_aoe',fire_template='forcestaff_p1_m1_use_aoe',
        minimum_hold=0.50,stream=false},
    forcestaff_p2_m1={name='inferno',charge_action='action_charge_flame',fire_action='action_shoot_charged_flame',
        fire_input='trigger_charge_flame',radius=3.0,reach=18,release=0.02,primary=0.075,
        charge_percent=0.25,full_percent=0.05,charge_duration=1.50,slow_duration=2.00,
        charge_template='forcestaff_p2_m1_charge',fire_template='forcestaff_p2_m1_flamer_gas',
        minimum_hold=0.50,stream=true},
    forcestaff_p3_m1={name='electrokinetic',charge_action='action_charge',fire_action='action_shoot_charged',
        fire_input='shoot_charged',radius=8.0,reach=19,release=0.15,primary=0.075,
        charge_percent=0.20,full_percent=0.05,charge_duration=0.70,slow_duration=1.40,
        charge_template='forcestaff_p3_m1_charge',fire_template='forcestaff_p3_m1_chain_lightning',
        minimum_hold=0.50,stream=true},
    forcestaff_p4_m1={name='voidstrike',charge_action='action_charge',fire_action='action_shoot_charged',
        fire_input='shoot_charged',radius=1.35,reach=38,release=0.20,primary=0.075,
        charge_percent=0.20,full_percent=0.05,charge_duration=1.50,slow_duration=2.00,
        charge_template='forcestaff_p4_m1_charge_projectile',fire_template='forcestaff_p4_m1_charged_projectile',
        minimum_hold=0.18,stream=false},
}
M.staff = STAFF
local function finite(n)
    return type(n)=='number' and n==n and n>-math.huge and n<math.huge
end
local function clamp(n,low,high) return math.max(low,math.min(high,n)) end
-- The electric primary launches force_staff_ball: native initial_speed=60 m/s,
-- fuse_time=5 s (Darktide 1.13.4). 80% flight margin, only for stationary
-- registered Nurgle totems, and only after a current first-hit ray succeeds.
function M.electro_totem_reach(speed,lifetime)
    local v=tonumber(speed) or 60
    local ttl=tonumber(lifetime) or 5
    if not finite(v) or not finite(ttl) or v<=0 or ttl<=0 then return nil end
    return math.min(240,v*ttl*0.80)
end
-- The native size_of_flame_template is sometimes a stat-range table rather
-- than a number. Its minimum is a *verified* range, not an assumed maximum.
function M.inferno_native_reach(value)
    local n=tonumber(value)
    if finite(n) and n>2 then return n end
    if type(value)=='table' then
        local basic=tonumber(value.lerp_basic)
        local perfect=tonumber(value.lerp_perfect)
        if finite(basic) and basic>2 then
            if finite(perfect) and perfect>2 then return math.min(basic,perfect) end
            return basic
        end
    end
    return nil
end
-- Electric P3 native targeting uses a 20m radius and 45-degree cone; the
-- automatic controller stays much tighter than native targeting, but does
-- not artificially demand 4-degree projectile precision for chain lightning.
-- Inferno P2 is a native spread weapon: spread_angle is equipment-derived.
-- The user's aiming FOV is respected as the base and expanded only for a
-- geometrically appropriate, native-LOS-verified secondary attack.
function M.secondary_alignment_deg(name, user_fov, distance, native_spread, native_chain_cone)
    local base=clamp(tonumber(user_fov) or 4,0.1,10)
    local d=tonumber(distance)
    if name=='forcestaff_p3_m1' then
        -- This data is read from the equipped weapon action graph, not from
        -- a fixed decompilation version. If unavailable, do not widen RMB.
        local native=tonumber(native_chain_cone)
        if not finite(native) or native<=0 or native>math.pi then
            return math.min(base,4)
        end
        local cap=(finite(d) and d<=8) and 14
            or ((finite(d) and d<=15) and 11 or 8)
        return math.min(math.deg(native)*0.85,cap,base*1.8)
    elseif name=='forcestaff_p2_m1' then
        local spread=tonumber(native_spread)
        if not finite(spread) or spread<=0 then spread=7.5 end
        -- ActionFlamerGas shoots multiple native rays inside its equipment
        -- spread. A narrow point-hitbox tolerance loses real close hordes;
        -- keep the native scalar as a hard upper bound, never shoot through LOS.
        local cone=math.min(12,spread*0.80)
        local cap=(finite(d) and d>12) and 8.5 or 11.5
        return math.min(cap,cone,base*1.6)
    elseif name=='forcestaff_p1_m1' then
        return math.min(base,4)
    elseif name=='forcestaff_p4_m1' then
        return math.min(base,2.2)
    end
    return math.min(base,4)
end
-- HOTFIX120: Native Voidblast marker has its own ballistic trajectory (15 m/s,
-- 1.5 s max), not the camera-target ray. These are CONSERVATIVE shot-quality
-- gates, NOT changes to the game's explosion radius or hit registration.
function M.voidblast_marker_gate(gap,charge_fraction)
    if not finite(gap) or gap<0 then return false,0,'marker_unavailable' end
    if not finite(charge_fraction) or charge_fraction<0 or charge_fraction>1.05 then
        return false,0,'charge_unknown'
    end
    -- Native explosion is scaled with charge; only accept a useful near-center
    -- impact instead of the former 5.1 m hard-coded tolerance.
    local max_gap=clamp(2.15+1.20*clamp(charge_fraction,0,1),2.15,3.15)
    return gap<=max_gap,max_gap,(gap<=max_gap and 'verified_impact' or 'off_target')
end
function M.voidblast_charge_deadline(goal,native_duration,measured_fraction,elapsed)
    local g=finite(goal) and clamp(goal,0.30,1) or 0.70
    local d=finite(native_duration) and native_duration>0 and native_duration or 0.50
    -- The 1.13 game charge template's duration is not a complete estimate of
    -- observed charge_fraction progression. HOTFIX120 trace reached 0.27
    -- after 0.50 s and 0.47 after roughly 0.88 s; g*d+0.95 can terminate
    -- a useful 0.70+ explosion just BEFORE it is ready. Bound a measured ETA
    -- and always check real Peril + LOS + marker again before firing.
    local fallback=math.max(g*d+0.95,g*1.95+0.35)
    if finite(measured_fraction) and measured_fraction>0.07
        and measured_fraction<=1 and finite(elapsed) and elapsed>=0.25 then
        local speed=measured_fraction/elapsed
        if finite(speed) and speed>=0.22 then
            local eta=elapsed+math.max(0,g-measured_fraction)/speed+0.24
            fallback=math.max(fallback,eta)
        end
    end
    -- A measured full-charge forecast can require more than the historical
    -- partial-charge ceiling. Keep the existing overall owned-charge timeout.
    local ceiling=(g==1 and finite(measured_fraction) and measured_fraction>0.07) and 3.8 or 2.65
    return clamp(fallback,1.35,ceiling)
end
local function upper_number(n,fallback)
    if finite(n) then return n end
    if type(n)=='table' then
        local a=tonumber(n.lerp_basic)
        local b=tonumber(n.lerp_perfect)
        if finite(a) and finite(b) then return math.max(a,b) end
        return (finite(a) and a) or (finite(b) and b) or fallback
    end
    return fallback
end
local function fastest_duration(n,fallback)
    if finite(n) and n>0 then return n end
    if type(n)=='table' then
        local a=tonumber(n.lerp_basic)
        local b=tonumber(n.lerp_perfect)
        if finite(a) and finite(b) and a>0 and b>0 then return math.min(a,b) end
    end
    return fallback
end
function M.model(name) return STAFF[name] end
function M.charge_fraction(level,elapsed,duration)
    if finite(level) and level>=0 and level<=1 then return level,true end
    if not finite(elapsed) or elapsed<0 or not finite(duration) or duration<=0 then return 0,false end
    return clamp(elapsed/duration,0,1),false
end
-- Darktide p3 action_shoot_charged has native stop_time={0.6,0.6},
-- running_action_state stop_time_reached -> shoot_charged_release.
-- A synthetic channel may never plan beyond this native state window.
local function shortest_native_stop(value)
    if finite(value) and value>0 then return value end
    if type(value)~='table' then return nil end
    local smallest=nil
    for _,key in ipairs({1,2,'lerp_basic','lerp_perfect'}) do
        local n=tonumber(value[key])
        if finite(n) and n>0 and (not smallest or n<smallest) then smallest=n end
    end
    return smallest
end
function M.native_stream_window(name,requested,stop_time)
    local s=STAFF[name]
    if not s or s.stream~=true then return 0,nil end
    -- Inferno's native flamer gas action has infinite total_time and its
    -- own charge_depleted state. The older 1.5s planning limit was artificial.
    -- Never extend P3 lightning beyond its separate 0.60s native stop_time.
    local cap=s.name=='inferno' and 2.4 or 1.5
    local wanted=tonumber(requested)
    local seconds=finite(wanted) and clamp(wanted,0,cap) or 0
    if s.name~='electrokinetic' then return seconds,nil end
    -- Fail closed to the known p3 1.13.4 limit when native info is missing.
    -- Use a 50ms exit margin to avoid stale RMB at automatic end.
    local native=shortest_native_stop(stop_time) or 0.60
    local cap=math.min(native,0.60)
    return math.min(seconds,math.max(0,cap-0.05)),cap
end
-- Source-certified recovery lane for the two single-impact staff casts.
-- Does not authorize an input: current native ActionHandler must also approve it.
function M.recovery_lane(name,wt,wa,elapsed,input_key)
    if name~='forcestaff_p1_m1' and name~='forcestaff_p4_m1' then return false end
    local s=STAFF[name]
    local a=wt and wt.actions and wa and wt.actions[wa.current_action_name]
    if not a or wa.current_action_name~=s.fire_action then return false end
    local link=a.allowed_chain_actions and a.allowed_chain_actions[input_key]
    if type(link)~='table' or not link.action_name then return false end
    local dest=wt.actions[link.action_name]
    if not dest or (input_key=='charge' and link.action_name~=s.charge_action)
        or (input_key~='charge' and input_key~='shoot_pressed') then return false end
    local scale=tonumber(wa.time_scale) or 1
    if not finite(scale) or scale<=0 or not finite(elapsed) then return false end
    local impact=tonumber(a.fire_time) or (name=='forcestaff_p1_m1' and 0 or nil)
    local departure=tonumber(link.chain_time)
    local total=tonumber(a.total_time)
    if not impact or not departure or not total or departure<impact or departure>=total then return false end
    return elapsed>=departure/scale and elapsed>=impact/scale+1/60
end
function M.channel_valid(name,c)
    local s=STAFF[name]
    if not s or not s.stream or not c or c.visible~=true or c.aligned~=true
        or c.manual_attack then return false end
    local d=tonumber(c.distance)
    local reach=s.reach
    if s.name=='inferno' then
        local native=M.inferno_native_reach(c.native_reach)
        reach=native and (native-.45) or 9.5
    elseif finite(tonumber(c.native_reach)) then
        reach=tonumber(c.native_reach)-.35
    end
    return finite(d) and d>=1.5 and d<=reach
end
-- The *weapon* burninating max can be 4..20 while the warp_fire buff's
-- native max_stacks is 31. Source warpfire interval uses smoothstep, not a
-- linear damage-per-stack curve. This is a relative marginal utility only;
-- the native damage system (armour, build, server ticks) remains authoritative.
function M.soulblaze_marginal146(stacks,max_stacks,gain)
    if not finite(stacks) or not finite(max_stacks) or max_stacks<=0
        or not finite(gain) or gain<=0 then return nil end
    local x=clamp(stacks/max_stacks,0,1)
    local y=clamp((stacks+gain)/max_stacks,0,1)
    return math.max(0,(y*y*(3-2*y))-(x*x*(3-2*x)))
end
-- Strategy scores are conservative *relative decision utilities*, NEVER DPS,
-- estimated server damage, hit counts or guaranteed DoT eliminations. Only
-- native-ray-verified group members contribute; missing buff state remains
-- UNKNOWN and cannot be treated as saturation, death or an applied stack.
function M.inferno_strategy146(context)
    local c=context or {}
    local dist=tonumber(c.distance)
    if not finite(dist) or dist<0 then return nil,'distance_unknown' end
    local n=tonumber(c.cluster)
    if not finite(n) then n=1 end
    n=clamp(math.floor(n),1,20)
    local high=c.elite==true or c.special==true or c.disabler==true
    local boss=c.boss==true
    local urgent=c.imminent146==true or c.defense_imminent==true
        or (c.disabler==true and dist<=3.5 and c.committed==true)
    local shots=tonumber(c.breakpoint_shots)
    local quick=finite(shots) and shots>0 and shots<=1
    local tough=finite(shots) and shots>=3
    local soul=c.soulblaze or {}
    local stacks=tonumber(soul.stacks)
    local cap=tonumber(soul.weapon_cap)
    local buff_cap=tonumber(soul.buff_cap)
    local observed=soul.status=='CLIENT_BUFF_OBSERVED'
        and finite(stacks) and stacks>=0
    local at_cap=observed and finite(cap) and cap>0 and stacks>=cap
    local spread_known=c.inferno_spread_geometry36==true and observed
        and finite(cap) and cap>0 and finite(buff_cap) and buff_cap>0 and stacks<=buff_cap
    local headroom=observed and finite(cap) and cap>0
        and clamp((cap-stacks)/cap,0,1) or nil
    -- The buff's global cap is not the weapon's application cap.
    -- Inferno cannot add a new stack when already at/above the latter.
    -- A duration refresh is separate and can only occur at the exact cap.
    local marginal=(observed and finite(cap) and cap>0 and finite(buff_cap) and buff_cap>0)
        and (at_cap and 0 or M.soulblaze_marginal146(stacks,buff_cap,math.min(1,cap-stacks))) or nil
    local sample=c.inferno_group_summary or {}
    local new_targets=tonumber(sample.unburned) or 0
    local elites=tonumber(sample.elites) or 0
    local open=tonumber(sample.open36) or 0
    local refreshable=tonumber(sample.refreshable36) or 0
    local unknown=tonumber(sample.unknown) or n
    new_targets=clamp(new_targets,0,n)
    unknown=clamp(unknown,0,n)
    elites=clamp(elites,0,n)
    -- A common single-target quick primary is cheaper than paid charge.
    -- A narrow imminent attack earns a fast stagger before any channel.
    local focus=1.15+(quick and 1.8 or 0)+(dist<=3 and 0.55 or 0)
        +(urgent and 2.25 or 0)
    local spread=(n>=2 and 1.10+0.30*math.min(n-1,4) or 0)
        +0.20*math.min(new_targets,5)
        +(urgent and 0.75 or 0)
    local group_value=(n-1)*0.70+math.min(new_targets,8)*0.26
        +math.min(elites,4)*0.36
    -- A real buff close to expiration regains marginal value from a
    -- native refresh. This is not a predicted hit or a damage attribution.
    local remaining=tonumber(soul.remaining)
    local expiring=observed and finite(cap) and cap>0 and stacks>0 and stacks==cap
        and finite(remaining) and remaining>0 and remaining<1.5
    -- R12: native warp_fire projection says current stacks kill this target
    -- within 4 s; more stacks or a paid stream on it add no kill value.
    local dot_lethal=observed and soul.dot_lethal_r12==true
    local burn_value=(at_cap and -1.6 or 0)
        +(headroom and 0.9*headroom or 0)
        +(marginal and math.min(0.65,marginal*12) or 0)
        +(expiring and 0.48 or 0)
        -(dot_lethal and 0.9 or 0)
    if dot_lethal and n>=2 and not urgent then
        spread=spread+0.9
        focus=focus-0.6
    end
    -- Peril-aware opportunity cost affects the CHOICE, never native input
    -- permission. Source/native guard still checks costs for every pulse.
    local peril=tonumber(c.peril)
    local high_peril=finite(peril) and peril>=0.65
    local charge_penalty=high_peril
        and clamp(1.15+10*(peril-0.65),1.15,4.7) or 0
    if n>=2 and high_peril then
        spread=spread+0.65
        if not urgent then focus=focus-0.25 end
    end
    local stream=0.55+group_value+burn_value
        +(high and 0.62 or 0)+(boss and 1.0 or 0)
        +(tough and 0.85 or 0)-(quick and 1.75 or 0)
        -(dist>12 and 0.75 or 0)-(urgent and 1.20 or 0)
        -charge_penalty
    local hybrid=(n>=2 and high and urgent)
        and (0.6+group_value+0.85+burn_value-charge_penalty) or -math.huge
    local strategy,best='LPM_FOCUS',focus
    if spread_known and n>=2 and (open+refreshable)>0 and not urgent and spread>best then
        strategy,best='LPM_SPREAD',spread
    end
    if stream>best then strategy,best='PPM_GROUP_STREAM',stream end
    if hybrid>best then strategy,best='HYBRID',hybrid end
    -- Group coverage is not sufficient by itself to override a fast native
    -- shot if every *observed* target is at cap. UNKNOWN is not saturation.
    if finite(c.focus_deadline14609) and c.focus_deadline14609>0 and c.focus_deadline14609<=0.45
        and not c.manual_attack and c.primary_aligned and c.primary_visible then
        strategy='LPM_FOCUS'
    elseif n==1 and (at_cap or dot_lethal) and not boss and not tough then
        strategy='LPM_FOCUS'
    end
    local fast_primary=strategy=='LPM_FOCUS' or strategy=='LPM_SPREAD'
    local fraction=clamp(0.47+0.055*math.min(n,6)
        +(high and 0.075 or 0)+(boss and 0.085 or 0),0.48,0.91)
    local seconds=clamp(0.68+0.15*math.min(n,8)
        +(boss and 0.25 or 0)+(tough and 0.22 or 0),0.7,2.10)
    if at_cap and n<=2 then seconds=math.min(seconds,0.68) end
    return {strategy=strategy,secondary=not fast_primary,
        fraction=fraction,stream_seconds=seconds,
        -- Individual diagnostic scores allocate only on explicit request.
        scores=c.report_scores146 and {focus=focus,spread=spread,
            stream=stream,hybrid=hybrid} or nil,
        group=n,headroom=headroom,marginal=marginal,dot_lethal=dot_lethal or nil,
        observation=observed and 'CLIENT_BUFF_OBSERVED' or 'STACKS_UNKNOWN'}
end
-- Select a preferred *future aim target* from already native-ray-admitted
-- members of a small Inferno cone. This cannot authorize an input, a hit, or
-- a DoT; the normal SmartAim scanner must separately accept the unit on its
-- next frame. Last LPM native start gives only an action event, NOT contact.
-- An unknown buff remains UNKNOWN, never converted to zero or a fake stack.
-- Only known current stack/cap pairs can support a change of anchor. Native
-- application at exact weapon cap refreshes duration; above it does neither.
function M.inferno_spread_value36(soul)
    if type(soul)~='table' or soul.status~='CLIENT_BUFF_OBSERVED' then return nil end
    local stacks,cap,global=soul.stacks,soul.weapon_cap,soul.buff_cap
    if not finite(stacks) or not finite(cap) or not finite(global)
        or stacks<0 or cap<=0 or global<=0 or stacks>global then return nil end
    -- R12: current stacks already kill this unit within 4 s (native warp_fire
    -- tick projection); another stack or a refresh adds no kill value here.
    if soul.dot_lethal_r12==true then return 0,'DOT_LETHAL' end
    if stacks<cap and stacks<global then
        -- Nominal one-stack application, not a confirmed native recipient.
        local gain=M.soulblaze_marginal146(stacks,global,1)
        return gain and gain*12 or nil,'OPEN'
    end
    local remaining=soul.remaining
    if stacks==cap and stacks>0 and finite(remaining) and remaining>0 and remaining<1.5 then
        return 0.48*(1-remaining/1.5),'REFRESH'
    end
    return 0,'NO_ADDITIONAL_STACK'
end
function M.inferno_spread_next146(candidates,current_unit,recent,t,stop20,build)
    if type(candidates)~='table' or not finite(t) then return nil,'no_live_candidates' end
    -- R12: psyker_spread_warpfire_on_kill (offensive_2_2) shares up to 4
    -- stacks from a burning death; bring the incumbent to 4 before moving on.
    local share=type(build)=='table' and build.spread_soulblaze==true
    local best,best_value,incumbent=nil,-math.huge,nil
    for i=1,math.min(#candidates,20) do
        if stop20 and stop20() then return nil,'optional-budget-expired20' end
        local c=candidates[i]
        if type(c)=='table' and c.unit and c.native_los==true and c.alive==true
            and finite(c.distance) and c.distance>=1.5 and c.distance<=20 then
            local value,kind=M.inferno_spread_value36(c.soulblaze)
            if value~=nil then
                local score=value+(c.urgent==true and 5 or 0)
                    +(c.disabler==true and 2.2 or 0)+(c.elite==true and 0.60 or 0)
                    +(c.boss==true and 0.75 or 0)-0.055*c.distance
                local last=recent and recent[c.unit]
                if finite(last) and t>=last and t-last<=0.8 then
                    -- An aim-anchor receipt is not a burn receipt. A small tie
                    -- preference must never outweigh missing native evidence.
                    score=score-0.15*(1-(t-last)/0.8)
                end
                local stacks=c.soulblaze.stacks
                if share and c.unit==current_unit and kind=='OPEN' and stacks>0 and stacks<4 then
                    score=score+0.25
                end
                -- A fresh target's first stack is worth little (smoothstep is
                -- convex), so a dying, non-attacking incumbent must yield.
                if kind=='DOT_LETHAL' and c.unit==current_unit
                    and c.urgent~=true and c.disabler~=true then
                    score=score-1.0
                end
                if c.unit==current_unit then incumbent=score end
                if c.unit~=current_unit and (kind=='OPEN' or kind=='REFRESH') and score>best_value then
                    best,best_value=c,score
                end
            end
        end
    end
    if incumbent==nil then return nil,'incumbent_effect_unknown' end
    if not best or best_value<incumbent+0.12 then return nil,'no_material_gain' end
    return best,'native_visible_group_preference'
end
-- Permit one continuation of a currently native-started Inferno stream only
-- while new ray/target/Peril evidence supports it. Its absolute planning cap
-- does not extend a native action when charge_depleted or owner changes.
function M.inferno_extend_stream146(decision,elapsed,planned)
    if type(decision)~='table' or decision.channel_ok~=true
        or not finite(elapsed) or not finite(planned) or elapsed<0
        or planned<=0 or elapsed+0.22<planned then return nil end
    if decision.boss~=true and (tonumber(decision.cluster) or 1)<2
        and decision.inferno_strategy~='PPM_GROUP_STREAM' then return nil end
    if planned>=2.4 then return nil end
    local soul=decision.soulblaze or {}
    if soul.status=='CLIENT_BUFF_OBSERVED' and finite(tonumber(soul.stacks))
        and finite(tonumber(soul.weapon_cap)) and soul.weapon_cap>0
        and soul.stacks>=soul.weapon_cap and (tonumber(decision.cluster) or 1)<2
        then return nil end
    return math.min(2.4,planned+0.38)
end
function M.tactic(name,context)
    local s=STAFF[name]
    if not s then return {use=false,reason='unsupported_staff'} end
    local c=context or {}
    local dist,group=tonumber(c.distance),tonumber(c.cluster) or 0
    local reach=s.reach
    if s.name=='electrokinetic' then
        -- The native chain target finder may differ between game patches.
        local native=tonumber(c.native_reach)
        if finite(native) and native>2 then
            reach=math.max(1.5,native-0.35)
        end
    end
    if s.name=='inferno' then
        local native=M.inferno_native_reach(c.native_reach)
        reach=(native and native>2) and (native-.45) or 9.5
    end
    if not finite(dist) or dist<1.5 or dist>reach then return {use=false,reason='out_of_secondary_range'} end
    if c.visible~=true then return {use=false,reason='los_unverified'} end
    if c.control_recent==true and group<3
        and (name=='forcestaff_p1_m1' or name=='forcestaff_p3_m1') then
        return {use=false,reason='recent_stagger_damage_followup'}
    end
    if c.aligned~=true then return {use=false,reason='alignment_unverified'} end
    if c.manual_attack then return {use=false,reason='physical_lmb'} end
    local high=c.elite==true or c.special==true or c.disabler==true
    local boss=c.boss==true
    local priority=(high and 1 or 0)+(boss and 2 or 0)
    if name=='forcestaff_p1_m1' then
        -- HOTFIX121: a slow, low-damage blast against a hound / mobile
        -- disabler wastes charge and exposes the player. Use native quick LMB;
        -- AoE remains for real, presently verified groups.
        if c.mobile_disabler==true then
            return {use=false,reason='mobile_disabler_use_primary'}
        end
        -- An explicitly verified Bulwark shield is a tactical opening target:
        -- one useful stagger -> real damage follow-up, not continuous CC.
        -- No false hits are invented against walls or unrelated shields.
        if c.shielded_target==true and dist<=16.5 then
            return {use=true,reason='bulwark_shield_opening',
                fraction=clamp(0.70+0.05*math.min(group-1,3),0.70,0.85),
                stream_seconds=0,cluster=group}
        end
        if group>=2 and c.heavy_breakpoint==true and dist<=12 then
            return {use=true,reason='verified_tough_pack_stagger',
                fraction=clamp(0.70+0.06*math.min(group-1,3),0.70,0.86),
                stream_seconds=0,cluster=group}
        end
        if group<3 then return {use=false,reason='low_aoe_dps_use_primary'} end
        return {use=true,reason='aoe_group_value',
            fraction=clamp(0.68+0.07*math.min(4,group-2)+0.05*priority,0.70,0.90),
            stream_seconds=0,cluster=group}
    elseif name=='forcestaff_p2_m1' then
        local plan=M.inferno_strategy146(c)
        if not plan then return {use=false,reason='inferno_strategy_unknown'} end
        local wants_secondary=plan.secondary
        local reason=plan.strategy=='LPM_FOCUS' and 'inferno_fast_primary_focus'
            or plan.strategy=='LPM_SPREAD' and 'inferno_native_spread_control'
            or plan.strategy=='HYBRID' and 'inferno_stagger_then_stream'
            or 'inferno_native_group_stream'
        -- Extra range and action admission remain independent of the policy.
        -- Never turn a tactical score into a projectile or native LOS grant.
        if dist>math.min(reach,12.5) and not boss and group<3 then
            wants_secondary=false;reason='inferno_low_value_at_range'
        end
        return {use=wants_secondary,reason=reason,
            fraction=plan.fraction,stream_seconds=plan.stream_seconds,
            inferno_strategy=plan.strategy,inferno_scores=plan.scores,
            soulblaze=c.soulblaze,cluster=group}
    elseif name=='forcestaff_p3_m1' then
        if not high and not boss and group<2 and c.shielded_target~=true then
            return {use=false,reason='lightning_no_cc_value'}
        end
        -- R12 (Havoc 40 guide, native forcestaff_p3_m1): LMB force_staff_ball
        -- (29 m, critical bonus) is the single-target kill tool for ranged
        -- elites, specials and ragers; chain lightning auto-targets inside its
        -- native cone and keeps groups, fast movers, shields and an attacker
        -- at close range.
        if group<2 and high and not boss and c.shielded_target~=true
            and c.mobile_disabler~=true
            and not (c.imminent146==true and finite(dist) and dist<=5) then
            return {use=false,reason='ek_primary_single_target'}
        end
        local requested=clamp(0.55+0.10*math.min(group,4)+0.08*priority,0.55,1.15)
        local seconds,native_stop=M.native_stream_window(name,requested,c.native_stop_time)
        if seconds<0.05 then return {use=false,reason='native_channel_window_unavailable'} end
        return {use=true,reason='chain_control',fraction=clamp(0.38+0.13*math.min(group-1,3)+0.13*priority,0.40,0.90),
            stream_seconds=seconds,native_stop_time=native_stop,cluster=group}
    else -- Voidstrike, projectile flight is costly on distant moving targets.
        if c.moving==true and dist>27 then return {use=false,reason='slow_projectile_moving_target'} end
        -- R12: native force_staff_ball (LMB) deals 0.1 vs super_armor and 0.6
        -- vs resistant; charged default_force_staff_bfg deals 0.75 / 1.0 with
        -- cleave 10 and ignore_shield, power scaled by charge level. A heavy
        -- primary breakpoint is the charged shot's job and earns a fuller charge.
        local armored=c.heavy_breakpoint==true
        if not high and not boss and group<2 and not armored then return {use=false,reason='pierce_low_value'} end
        return {use=true,reason=armored and 'charged_armor_breakpoint' or 'penetration_or_boss',
            fraction=clamp(0.44+0.12*math.min(group-1,3)+0.11*priority+(armored and 0.20 or 0),0.50,0.98),
            stream_seconds=0,cluster=group}
    end
end
-- HOTFIX112: bounded urgency adaptation; never invent native action inputs.
-- A high Peril level buys a shorter, cheaper burst, not another full charge.
local LOW_FRACTION = {forcestaff_p1_m1=0.46,forcestaff_p2_m1=0.48,
    forcestaff_p3_m1=0.40,forcestaff_p4_m1=0.50}
-- A paid, geometrically valid charge is not restarted when only its
-- economic ranking changes. Native range/LOS/alignment/Peril still gate fire.
function M.continue_committed146(name,d,goal,stream)
    if not d or d.use or not STAFF[name] then return d end
    local soft=d.reason=='low_aoe_dps_use_primary' or d.reason=='lightning_no_cc_value'
        or d.reason=='recent_stagger_damage_followup' or d.reason=='pierce_low_value'
        or d.reason=='no_burn_value' or d.reason=='inferno_low_value_at_range'
        or d.reason=='already_burning_primary_finisher'
        or (d.group_deferred20==true and (d.reason=='inferno_fast_primary_focus'
            or d.reason=='inferno_native_spread_control'))
    if not soft or d.visible~=true or d.aligned~=true or not d.target_unit then return d end
    local distance=tonumber(d.distance)
    local reach=STAFF[name].reach
    if (STAFF[name].name=='inferno' or STAFF[name].name=='electrokinetic') and finite(tonumber(d.native_reach)) then
        reach=tonumber(d.native_reach)-(STAFF[name].name=='inferno' and .45 or .35)
    end
    if not finite(distance) or distance<1.5 or distance>reach then return d end
    local copy={};for k,v in pairs(d)do copy[k]=v end
    copy.use=true;copy.reason='committed_native_charge';copy.fraction=goal or d.fraction
    copy.stream_seconds=stream or 0
    return copy
end
function M.adapt(name, tactic, peril)
    if not tactic or tactic.use~=true then return tactic end
    local s=STAFF[name]
    if not s then return tactic end
    local build=tactic.build or {}
    local onset=(build.peril_crit or build.peril_damage) and 0.56 or 0.35
    local danger=clamp(((tonumber(peril) or 0)-onset)/0.40,0,1)
    local result={}
    for k,v in pairs(tactic) do result[k]=v end
    if s.name=='voidblast' then
        -- HOTFIX121: never turn a costly secondary into a weak 46% puff.
        -- If Peril cannot fund a useful charge, native primary/quell wins.
        result.fraction=clamp((tonumber(tactic.fraction) or 0.74)-0.06*danger,0.70,0.90)
    else
        result.fraction=clamp((tonumber(tactic.fraction) or 0.60)
            -((build.peril_crit or build.peril_damage) and 0.13 or 0.22)*danger,
            LOW_FRACTION[name] or 0.50,1)
    end
    if s.stream then
        local floor=s.name=='inferno' and 0.45 or 0.12
        local desired=(tonumber(tactic.stream_seconds) or 0.55)*(1-0.70*danger)
        result.stream_seconds=M.native_stream_window(name,math.max(floor,desired),
            tactic.native_stop_time)
    end
    result.adaptive=danger>0.01
    return result
end
-- R12 (Havoc 40 guide, native): a live Peril-scaled damage buff (Warp Rider,
-- Unstable Power) is worth a 0.80-0.90 band; the next paid action still lands
-- below 0.94, under Kinetic Deflection's 0.97 limit and the native overload.
function M.keep_high_goal_r12(build,cost,floor)
    if type(build)~='table' or not finite(cost) then return nil end
    if build.peril_damage then return clamp(0.94-cost-0.05,0.66,0.86) end
    if build.peril_crit or build.shriek_vent then return clamp(0.94-cost-0.075,floor,0.84) end
    return nil
end
-- End-of-cycle target with enough room for charge, shot, network latency and
-- a new native decision. This is a recovery target, never an overload cap.
function M.recovery_target(name, budget, peril, build)
    if not STAFF[name] then return nil end
    local cost=budget and tonumber(budget.total) or 0.30
    if not finite(cost) or cost<0 then cost=0.30 end
    local goal=clamp(0.94-cost-0.12,0.32,0.58)
    local high=M.keep_high_goal_r12(build,cost,0.54)
    if high then return high end
    if finite(peril) and peril>=0.85 then goal=math.min(goal,0.52) end
    return goal
end
function M.can_finish_now(name, fraction, elapsed, minimum_hold)
    if not STAFF[name] or not finite(fraction) or not finite(elapsed) then return false end
    return fraction>=0.34 and elapsed>=(minimum_hold or STAFF[name].minimum_hold)
end
function M.budget(name,opts)
    local s=STAFF[name]
    if not s then return nil,'unsupported_staff' end
    local c=opts or {}
    local stats=c.stats or {}
    local charge=c.charge or {}
    local fire=c.fire or {}
    local target=clamp(tonumber(c.target_fraction) or .6,0,1)
    local current=clamp(tonumber(c.current_fraction) or 0,0,1)
    -- percent / fastest-duration is conservative for a fast charging weapon.
    local pct=upper_number(charge.warp_charge_percent,s.charge_percent)
    local duration=fastest_duration(charge.charge_duration,s.charge_duration)
    if not finite(pct) or pct<0 or not finite(duration) or duration<=0 then return nil,'cost_unknown' end
    local otime=(tonumber(stats.warp_charge_over_time_amount) or 1)*(tonumber(stats.warp_charge_amount) or 1)
    local immediate=(tonumber(stats.warp_charge_immediate_amount) or 1)*(tonumber(stats.warp_charge_amount) or 1)
    if not finite(otime) or not finite(immediate) or otime<0 or immediate<0 then return nil,'stats_invalid' end
    -- Never count already-paid charging Peril a second time.
    local native_floor=clamp((s.minimum_hold or 0)/duration,0,1)
    local projected=math.max(target,native_floor)
    local remaining=math.max(0,projected-current)*pct*otime
    local slow=upper_number(charge.charge_duration,s.slow_duration or duration)
    if not finite(slow) or slow<duration then slow=duration end
    local shot=upper_number(fire.warp_charge_percent,s.release)*immediate
    local full_extra=0
    if projected>=.96 and current<.96 then
        full_extra=upper_number(charge.full_charge_warp_charge_percent,s.full_percent)*otime
    end
    -- Voidstrike action_charge_effects also carries a 0.20 immediate
    -- cost; taking the greater value avoids under-budgeting that action.
    if name=='forcestaff_p4_m1' then shot=math.max(shot,0.20*immediate) end
    if s.stream then
        local seconds=clamp(tonumber(c.stream_seconds) or .75,0,1.5)
        if name=='forcestaff_p2_m1' then
            -- Gas consumes Peril while channelled. Conservative per-second budget,
            -- independent from the upfront gas template cost.
            shot=shot+seconds*0.065*otime
        else
            shot=shot+seconds*0.085*otime
        end
    end
    local lead=math.max(.15,(projected-current)*slow)+0.18
    if s.stream then lead=lead+math.min(tonumber(c.stream_seconds) or .8,1.5) end
    return {charge=remaining,release=shot,full_charge=full_extra,
        total=remaining+shot+full_extra,lead=math.min(2,lead),
        rate=pct/duration*otime,full_duration=duration,remaining_fraction=projected-current}
end
-- NEXT67: the live projection is an admission bound, not an inferred hit.
-- Unknown/invalid required scalars never become a free action. Optional charge
-- fields have the same defaults as native ChargeActionModule/WarpCharge.
local function nonnegative(v) return finite(v) and v>=0 end
local function optional_nonnegative(v)
    if v==nil then return 0 end
    if nonnegative(v) then return v end
    return nil
end
function M.runtime_budget(name,c)
    local s=STAFF[name]
    if not s or type(c)~='table' then return nil,'unsupported_staff' end
    local ct,fire,stats=c.charge,c.fire,c.stats
    if type(ct)~='table' or type(fire)~='table' or type(stats)~='table' then return nil,'native_templates_missing' end
    local pct,duration,full=ct.warp_charge_percent,ct.charge_duration,ct.full_charge_warp_charge_percent
    local immediate=fire.warp_charge_percent
    local up=stats.charge_up_time
    local total,over,instant=stats.warp_charge_amount,stats.warp_charge_over_time_amount,stats.warp_charge_immediate_amount
    if not nonnegative(pct) or not finite(duration) or duration<=0 or not nonnegative(full)
        or not nonnegative(immediate) or not finite(up) or up<=0 or not nonnegative(total)
        or not nonnegative(over) or not nonnegative(instant) then return nil,'native_scalar_unresolved' end
    if c.in_charge and c.in_fire then return nil,'native_phase_conflict' end
    local current,target=c.current_fraction,c.target_fraction
    if not finite(current) or current<0 or current>1 or not finite(target) or target<0 or target>1 then
        return nil,'native_fraction_unresolved'
    end
    target=math.max(current,target)
    local minimum=optional_nonnegative(c.minimum_hold)
    local elapsed=optional_nonnegative(c.elapsed)
    local min_charge=optional_nonnegative(ct.min_charge)
    local delay=optional_nonnegative(ct.charge_delay)
    local start_cost=optional_nonnegative(ct.start_warp_charge_percent)
    local fire_delay=optional_nonnegative(c.fire_delay)
    local minimum_fire=optional_nonnegative(c.minimum_fire_hold)
    local fire_elapsed=optional_nonnegative(c.fire_elapsed)
    local stream=optional_nonnegative(c.stream_seconds)
    if minimum==nil or elapsed==nil or min_charge==nil or min_charge>=1 or delay==nil
        or start_cost==nil or fire_delay==nil or minimum_fire==nil or fire_elapsed==nil or stream==nil then
        return nil,'native_timing_unresolved'
    end
    if s.stream and c.stream_seconds==nil then return nil,'native_stream_unresolved' end
    if fire.use_charge~=nil and type(fire.use_charge)~='boolean' then return nil,'native_release_unresolved' end
    local charge_seconds=math.max(0,target-current)*duration*up/(1-min_charge)
    -- At zero observed charge the native delay may still be outstanding.
    if current==0 and not c.in_fire then
        charge_seconds=charge_seconds+math.max(0,delay-(c.in_charge and elapsed or 0))
    end
    local seconds=math.max(charge_seconds,math.max(0,minimum-elapsed))
    local until_full=(1-current)*duration*up/(1-min_charge)
    if current==0 then until_full=until_full+math.max(0,delay-(c.in_charge and elapsed or 0)) end
    if c.in_fire then seconds=0 end
    local normal=math.min(seconds,until_full)
    local full_cost=full*math.max(0,seconds-normal)*total*over
    local charge=pct/duration*normal*total*over+full_cost
    if not c.in_charge and not c.in_fire then charge=charge+start_cost*total*over end
    -- All four 1.13.4 staff fire templates use fixed immediate cost. If a
    -- future scalar template scales by charge, the upper bound is full charge.
    local release=immediate*total*instant
    local pulses=1
    if s.name=='inferno' then
        -- ActionFlamerGas inherits ActionShoot: each native pulse pays. The
        -- minimum fire hold can outlast a requested short stream. Reserve the
        -- remaining hold, with one extra pulse for the unresolved phase edge.
        local interval=c.pulse_interval
        if not finite(interval) or interval<=0 then return nil,'native_pulse_interval_missing' end
        stream=math.max(stream,math.max(0,minimum_fire-(c.in_fire and fire_elapsed or 0)))
        pulses=1+math.ceil(stream/interval)
        release=release*pulses
    elseif c.in_fire and (s.name=='voidblast' or s.name=='electrokinetic') then
        -- Native ActionExplosion.start / ActionChainLightning start modules
        -- pay immediately. Projectile action entry alone does not prove payment.
        release=0
    end
    local lead=seconds+stream+fire_delay
    local rate=pct/duration*total*over
    if not nonnegative(charge) or not nonnegative(release) or not nonnegative(charge+release)
        or not nonnegative(lead) or not nonnegative(rate) then return nil,'native_projection_invalid' end
    return {charge=charge,release=release,full_charge=full_cost,
        total=charge+release,lead=lead,rate=rate,full_duration=duration*up,
        remaining_fraction=target-current,pulses=pulses,source='native-runtime-scalar'}
end
function M.primary_budget(name,opts)
    if not STAFF[name] then return nil,'unsupported_staff' end
    local c=opts or {}
    local fire,stats=c.fire,c.stats
    if type(fire)~='table' or type(stats)~='table' then return nil,'native_templates_missing' end
    local value,total,instant=fire.warp_charge_percent,stats.warp_charge_amount,stats.warp_charge_immediate_amount
    if not nonnegative(value) or not nonnegative(total) or not nonnegative(instant) then
        return nil,'native_scalar_unresolved'
    end
    local cost=value*total*instant
    if not nonnegative(cost) then return nil,'native_projection_invalid' end
    return cost
end
-- Shared admission for the existing controller AND generic primary router.
-- SmartOverloads remains the only vent/overload owner. No guard is not a
-- resource exemption. The fallback is local and applies to synthetic input only.
function M.resource_admission(peril,cost,lead,guard)
    if not finite(peril) or peril<0 or peril>1.2 then return false,'peril_unknown' end
    if not nonnegative(cost) or not nonnegative(lead) then return false,'resource_projection_unknown' end
    if guard then
        if type(guard.is_enabled)=='function' then
            local ok,enabled=pcall(guard.is_enabled,guard)
            if not ok or type(enabled)~='boolean' then return false,'guard_state_unknown' end
            if not enabled then guard=nil end
        end
        if guard then
            if type(guard._sc_auto_attack_allowed67)~='function' then return false,'guard_api_missing' end
            local ok,allowed,why=pcall(guard._sc_auto_attack_allowed67,'staff',cost,lead)
            if not ok then return false,'guard_error' end
            if allowed~=true then return false,tostring(why or 'guard_veto') end
            if why~='guard_disabled_by_user' then return true,why end
        end
    end
    if peril+cost+0.075>=0.94 then return false,'fallback_peril_cap' end
    return true,'fallback_bounded'
end
-- HOTFIX113 / Havoc 40: contextual, uptime-oriented LMB versus charged RMB.
-- The score is a priority policy, not a claim of precise real-world DPS.
-- Proven native safety and player inputs always win over the preference.
local PRIMARY_REACH = {forcestaff_p1_m1=29,forcestaff_p2_m1=18,
    forcestaff_p3_m1=29,forcestaff_p4_m1=33}
function M.primary_tactic(name,c)
    local s=STAFF[name]
    if not s then return {use=false,reason='unsupported_staff'} end
    c=c or {}
    if c.manual_attack then return {use=false,reason='manual_input'} end
    -- Secondary chain/flame alignment can be wider than a primary bolt.
    -- Never let the expanded charged cone authorize an inaccurate LMB.
    local primary_aligned=c.primary_aligned
    if primary_aligned==nil then primary_aligned=c.aligned end
    if c.visible~=true or primary_aligned~=true or c.primary_visible==false then
        return {use=false,reason='los_or_alignment_unverified'}
    end
    local d=tonumber(c.distance)
    if not finite(d) or d<1.5 then return {use=false,reason='invalid_distance'} end
    local limit=PRIMARY_REACH[name]
    if name=='forcestaff_p2_m1' then
        local native=M.inferno_native_reach(c.native_reach)
        -- Both flame actions use the equipped weapon's live size-of-flame
        -- range, not an arbitrary 11.3 m ceiling. Unknown fails closed.
        limit=(finite(native) and native>2) and math.min(limit,native-0.60) or 9.5
    end
    -- Warp-bolt primary is slower than hitscan. A far moving target is not a
    -- verified hit opportunity just because a ray from the camera is clear.
    if c.moving and (name=='forcestaff_p3_m1' or name=='forcestaff_p4_m1') then
        limit=math.min(limit,25)
    end
    if name=='forcestaff_p3_m1' and c.staff_totem==true then
        -- No generic long-range targeting. Static registered totem only.
        limit=M.electro_totem_reach()
        if c.moving==true or not limit then
            return {use=false,reason='totem_motion_or_native_range_unknown'}
        end
    end
    if d>limit then return {use=false,reason='primary_out_of_range'} end
    return {use=true,reason='verified_native_primary',reach=limit}
end
-- HOTFIX115: staff combo phase selection, not melee combos. Native safety
-- admits every charge/release separately; no Peril percentage is an attack ban.
-- NEXT28 STAFF-28-002: a bounded two-action forecast on the existing native
-- action graph. It never admits input or assumes that a forecast was a hit.
-- Unknown damage/conditional chains retain the existing family policy.
-- NEXT30: ActionHandler scales charge-chain windows inversely when its
-- current kind is in the native inverted-timescale table. A known positive
-- scale below one is usable timing data, not an unknown damage forecast.
-- This only predicts the earliest chain window; admission remains native.
function M.native_chain_time30(action,link,scale,inverted,used_input)
    if type(action)~='table' or type(link)~='table' or not finite(scale) or scale<=0 then return nil end
    local value=link.chain_time
    if type(value)=='table' then value=value[used_input] or value.default end
    if value==nil then value=0 end
    if not finite(value) or value<0 or link.chain_until~=nil then return nil end
    if scale<1 then
        if type(inverted)~='table' then return nil end
        if inverted[action.kind] then return value*scale end
    end
    return value/scale
end
function M.plan_native28(wt,d,e)
    local stop18=e and e.stop18
    if stop18 and stop18() then return nil end
    if type(wt)~='table' or type(d)~='table' or type(e)~='table'
        or e.source~='native-damage-forecast' or not finite(e.hp) or e.hp<=0
        or not finite(e.peril) or d.visible~=true or d.manual==true
        or ((tonumber(d.cluster) or 1)>1 and e.anchor_only14~=true) then return nil end
    local anchor_only=e.anchor_only14==true
    if anchor_only and (d.use~=true or not finite(e.minimum_fraction14)
        or e.minimum_fraction14<0 or e.minimum_fraction14>1) then return nil end
    local actions=wt.actions
    if type(actions)~='table' then return nil end
    local options={}
    local function add(x)
        if type(x)~='table' or not finite(x.damage) or x.damage<=0
            or not finite(x.lead) or x.lead<0 or not finite(x.cost) or x.cost<0
            or not finite(x.cast_start) or x.cast_start<0
            or type(actions[x.action_name])~='table' or type(actions[x.entry_action])~='table'
            or e.peril+x.cost+0.075>=0.94 then return end
        if anchor_only and (x.mode~='secondary' or not finite(x.fraction) or x.fraction<e.minimum_fraction14) then return end
        if x.mode=='primary' and d.primary_ok~=true then return end
        if x.mode=='secondary' and ((d.channel_ok~=true and d.secondary_geometry28~=true) or d.aligned~=true
            or not finite(x.fraction) or x.fraction<0 or x.fraction>1) then return end
        options[#options+1]=x
    end
    add(e.primary)
    for i=1,math.min(3,#(e.secondaries or {})) do add(e.secondaries[i]) end
    local best
    local function consider(first,second,ttk,cost,third)
        if not finite(ttk) or ttk<0 or e.peril+cost+0.075>=0.94 then return end
        if best and (ttk>best.ttk+0.015 or (math.abs(ttk-best.ttk)<=0.015 and cost>=best.cost)) then return end
        best={source=third and 'native-damage-three-action-forecast' or 'native-damage-two-action-forecast',mode=first.mode,fraction=first.fraction,
            ttk=ttk,cost=cost,first_damage=first.lead,damage=first.damage+(second and second.damage or 0)+(third and third.damage or 0),
            sequence=first.action_name..(second and ('>'..second.action_name) or '')..(third and ('>'..third.action_name) or ''),
            followup=second and second.action_name or nil,scope=anchor_only and 'single-anchor-secondary-refinement' or 'single-target-frozen-state',
            sequence_count29=third and 3 or second and 2 or 1,
            stream_seconds=first.stream_seconds,damage_max=first.damage_max,
            damage_semantics=first.damage_semantics or (second and second.damage_semantics)
                or 'CONDITIONAL_DIRECT_HIT',
            native_admission='REQUIRED_AT_COMMIT',effect='UNOBSERVED'}
    end
    for _,a in ipairs(options) do
        if stop18 and stop18() then return nil end
        if a.damage>=e.hp then consider(a,nil,a.lead,a.cost) end
        if not anchor_only and a.damage<e.hp then
            for _,b in ipairs(options) do
                if stop18 and stop18() then return nil end
                local link=actions[a.action_name].allowed_chain_actions
                link=link and link[b.input]
                local scale=e.scales and e.scales[a.action_name]
                if type(link)=='table' and link.action_name==b.entry_action
                    and link.running_action_state_requirement==nil
                    and finite(link.chain_time) and finite(scale) and scale>0
                    and M.native_chain_time30(actions[a.action_name],link,scale,e.inverted_kinds30,b.input)~=nil then
                    local wait=M.native_chain_time30(actions[a.action_name],link,scale,e.inverted_kinds30,b.input)
                    -- Native staff primary action_condition_func has a fixed
                    -- repeat cadence in addition to its scaled self-chain.
                    if a.mode=='primary' and b.mode=='primary' then wait=math.max(wait,link.chain_time) end
                    local second_time=a.cast_start+wait+b.lead
                    if a.damage+b.damage>=e.hp then
                        local ttk=math.max(a.lead,second_time)
                        if b.damage>=e.hp then ttk=math.min(ttk,second_time) end
                        consider(a,b,ttk,a.cost+b.cost)
                    elseif link.condition_func==nil then
                        -- NEXT29: reuse the same four bounded native options.
                        -- One more confirmed graph edge can beat a costly
                        -- charged opening; no new damage/world queries occur.
                        -- Only the first action is selected. Every follow-up
                        -- must be re-evaluated and admitted in its live state.
                        for _,c in ipairs(options)do
                            if stop18 and stop18() then return nil end
                            local next_link=actions[b.action_name].allowed_chain_actions
                            next_link=next_link and next_link[c.input]
                            local next_scale=e.scales and e.scales[b.action_name]
                            if a.damage+b.damage+c.damage>=e.hp and type(next_link)=='table'
                                and next_link.action_name==c.entry_action
                                and next_link.condition_func==nil
                                and next_link.running_action_state_requirement==nil
                                and finite(next_link.chain_time) and next_link.chain_time>=0
                                and finite(next_scale) and next_scale>0
                                and M.native_chain_time30(actions[b.action_name],next_link,next_scale,e.inverted_kinds30,c.input)~=nil then
                                local next_wait=M.native_chain_time30(actions[b.action_name],next_link,next_scale,e.inverted_kinds30,c.input)
                                if b.mode=='primary' and c.mode=='primary' then
                                    next_wait=math.max(next_wait,next_link.chain_time)
                                end
                                local third_time=a.cast_start+wait+b.cast_start+next_wait+c.lead
                                -- Projectiles may arrive out of action order.
                                -- Three exact conditional events suffice; do
                                -- not count an earlier unarrived projectile.
                                local t1,t2,t3=a.lead,second_time,third_time
                                local d1,d2,d3=a.damage,b.damage,c.damage
                                if t2<t1 then t1,t2,d1,d2=t2,t1,d2,d1 end
                                if t3<t2 then t2,t3,d2,d3=t3,t2,d3,d2 end
                                if t2<t1 then t1,t2,d1,d2=t2,t1,d2,d1 end
                                local ttk=d1>=e.hp and t1 or d1+d2>=e.hp and t2 or t3
                                consider(a,b,ttk,a.cost+b.cost+c.cost,c)
                            end
                        end
                    end
                end
            end
        end
    end
    -- For stream/chain damage without a verified complete damage schedule, a
    -- lethal primary can still dominate the earliest possible charged contact.
    -- No extrapolated DoT, random chain damage or collateral is manufactured.
    if best and best.mode=='primary' and #(e.secondaries or {})==0 then
        if not finite(e.secondary_lower_bound) or best.ttk>=e.secondary_lower_bound
            or best.followup~=nil then return nil end
    end
    return best
end

function M.combat_mode(name,d,peril,primary_streak,secondary_streak)
    if d and d.secondary_resource_checked==true and not d.secondary_budget then
        return d.primary_ok==true and 'primary' or 'idle','secondary_resource_unknown'
    end
    local plan28=d and d.native_plan28
    if plan28 and (plan28.source=='native-damage-two-action-forecast'
        or plan28.source=='native-damage-three-action-forecast')
        and plan28.scope=='single-target-frozen-state' then
        if plan28.mode=='primary' and d.primary_ok==true then return 'primary','native_ttk_forecast' end
        if plan28.mode=='secondary' and d.use==true then return 'secondary','native_ttk_forecast' end
    end
    if not STAFF[name] or not d then return 'idle','unknown_staff_or_target' end
    local primary=d.primary_ok==true
    local secondary=d.use==true
    if not primary and not secondary then return 'idle','no_verified_hit' end
    if not secondary then return 'primary',d.reason or 'secondary_low_value' end
    if not primary then return 'secondary','primary_unavailable' end
    local n=math.max(1,tonumber(d.cluster) or 1)
    local dist=tonumber(d.distance) or 99
    local high=d.elite==true or d.special==true
    local urgent=d.disabler==true
    local boss=d.boss==true
    local build=d.build or {}
    local first=tonumber(primary_streak) or 0
    local second=tonumber(secondary_streak) or 0
    -- HOTFIX139: high live Peril + native secondary charge/release estimate
    -- must not starve a cheap primary by planning an unaffordable long channel.
    -- Estimates are an admission preference, not a replacement for the
    -- engine/SmartOverloads native Peril checks at input commit.
    local live_peril=tonumber(peril)
    local native_staff=STAFF[name]
    local secondary_fraction=tonumber(d.fraction) or 0.65
    local budget_secondary=native_staff and
        native_staff.charge_percent*math.max(0,math.min(1,secondary_fraction))
        +native_staff.release or 0
    local observed=d.secondary_budget and tonumber(d.secondary_budget.total)
    if finite(observed) and observed>=0 then budget_secondary=observed end
    if primary and live_peril and live_peril>=0 and live_peril<=1
        and live_peril+budget_secondary+0.035 >= 0.95
        and not urgent and not boss then
        return 'primary','secondary_estimated_peril_headroom'
    end
    -- A HYBRID score alone is not the opening LMB. Require a native
    -- primary admission and a fresh ACK per enemy identity before starting
    -- the PPM charge; the controller records ACK, never simulated damage.
    if name=='forcestaff_p2_m1' and d.inferno_strategy=='HYBRID'
        and d.hybrid_need_primary==true and primary then
        return 'primary','inferno_hybrid_native_primary_opening'
    end
    local heavy=tonumber(d.breakpoint_shots) and d.breakpoint_shots>=3
    if name=='forcestaff_p1_m1' then
        -- Only one tactical opening per target within the bounded cooldown;
        -- group value may still justify a second explosion on multiple enemies.
        if d.mobile_disabler then return 'primary','mobile_disabler_quick_primary' end
        if d.shielded_target and dist<=16.5 then
            return 'secondary','bulwark_verified_stagger_opening'
        end
        if n==2 and (tonumber(d.breakpoint_shots) or 0)>=3 and dist<=12 then
            return 'secondary','verified_tough_pack_stagger'
        end
        if n<3 then return 'primary','low_aoe_dps_quick_primary' end
        -- If the existing target evaluation predicts a fast primary kill on
        -- a disabler/special, finishing it is better than starting a slow CC.
        -- This is only a hint from an already-computed *native* breakpoint;
        -- there is no invented Voidblast damage or HP threshold here.
        local shots=tonumber(d.breakpoint_shots)
        if shots and shots>0 and shots<=2 and not boss
            and (d.disabler or d.special) then
            return 'primary','priority_fast_kill_breakpoint'
        end
        -- Before the ballistic marker exists, avoid long-range RMB guesses;
        -- the marker is verified again DURING charge before any LMB release.
        local group_reach=(n>=4 and 16.5) or 12.75
        if (n>=3 and dist<=group_reach) or (urgent and dist<=16.5)
            or ((high or boss) and n>=2 and dist<=13.5) then
            return 'secondary','voidblast_group_stagger'
        end
    elseif name=='forcestaff_p2_m1' then
        -- The tactic is an observed build/stack/LOS-aware relative choice.
        -- Hybrid emits one quick native LMB and then uses the ordinary native
        -- charge lane after ACK; never injects an additional input in flight.
        if d.inferno_strategy=='HYBRID' then
            if d.hybrid_need_primary==true or
                (d.hybrid_need_primary==nil and first<1) then
                return 'primary','inferno_native_hybrid_stagger_first'
            end
            return 'secondary','inferno_native_hybrid_stream'
        end
        if d.inferno_strategy=='PPM_GROUP_STREAM' then
            return 'secondary','inferno_native_group_stream'
        end
        if d.inferno_strategy=='LPM_FOCUS' or
            d.inferno_strategy=='LPM_SPREAD' then
            return 'primary','inferno_native_quick_burn'
        end
        -- Retain the source-grounded previous policy for external callers
        -- that do not provide the new Inferno tactical observation.
        local native=M.inferno_native_reach(d.native_reach)
        local flame_combo_range=(finite(native) and native>2)
            and math.min(15.5,native-0.75) or 9.5
        if dist<=flame_combo_range and (n>=3
            or (n>=2 and (high or first>=1))
            or (high and dist<=math.min(7.5,flame_combo_range))
            or boss) then
            return 'secondary','inferno_native_burn_combo'
        end
    elseif name=='forcestaff_p3_m1' then
        -- Lightning is worth charging for actual chain targets, a verified
        -- shield opening, or an urgent disabler. Avoid no-value solo CC loops.
        if (d.shielded_target and dist<=16)
            or (urgent and dist<=17)
            or (n>=3 and dist<=16)
            or (n>=2 and high and dist<=18)
            or (n>=2 and first>=2 and dist<=15)
            or (boss and dist<=18) then
            return 'secondary', d.shielded_target and 'electrokinetic_shield_interrupt'
                or 'electrokinetic_chain_interrupt'
        end
    elseif name=='forcestaff_p4_m1' then
        if n>=2 or (boss and dist<=29) or
            (high and heavy and not d.moving and dist<=27) then
            return 'secondary','voidstrike_pierce_weakspot'
        end
    end
    return 'primary','native_quick_combo'
end
function M.primary_quell_goal(name,cost,peril,build)
    if not STAFF[name] then return nil end
    local effective=finite(cost) and math.max(0,cost) or 0.10
    local high=M.keep_high_goal_r12(build,effective,0.60)
    if high then return high end
    return clamp(0.94-2*effective-0.09,0.44,0.66)
end
return M
