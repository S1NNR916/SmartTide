-- 4.5.47: read-only attack-window classification. No input or game-state writes.
-- The host brain has detailed phases; husks use recent events + enemy-only motion.
-- A player's own forward movement must never turn an idle enemy into a charger.
local M = {}
M.version = '4.5.47'
M.family = {
    chaos_hound='hound', chaos_hound_mutator='hound', chaos_armored_hound='hound',
    cultist_mutant='mutant', cultist_mutant_mutator='mutant',
}
local SAFE = {
    stopping=true, in_air_stagger=true, falling=true, landing=true,
    charged_past=true, navigating=true, grabbed_target=true, throwing=true,
    done=true, idle=true, stagger=true, staggered=true, recover=true,
}
-- Shared immutable keyword sets. Rebuilding these arrays inside each scan
-- previously allocated for every enemy and every classification call.
local SAFE_EVENTS={'stagger','recover','landing','land_','_land','miss',
    'charged_past','charge_stop','stop_charge','leap_stop','stop_leap',
    'throw','grabbed','pounced','death','die'}
local HOUND_EVENTS={'leap','pounce','jump_attack'}
local MUTANT_EVENTS={'charge','prepare_grab'}
local SAFE_ACTIONS={'stagger','recover','idle','miss','throw','landing','stop'}
local function finite(v)
    return type(v)=='number' and v==v and v~=math.huge and v~=-math.huge
end
local function contains(s, words)
    for _,word in ipairs(words) do if s:find(word,1,true) then return true end end
    return false
end
function M.event_kind(event, family)
    local e = tostring(event or ''):lower()
    if e == '' then return nil end
    if contains(e, SAFE_EVENTS) then
        return 'safe'
    end
    if family == 'hound' and contains(e, HOUND_EVENTS) then return 'attack' end
    if family == 'mutant' and (contains(e, MUTANT_EVENTS) and not e:find('discharge',1,true)) then return 'attack' end
    return nil
end
function M.classify(s)
    if not s or (s.family~='hound' and s.family~='mutant') then return false, nil, 'not-disabler' end
    if s.alive == false then return false, nil, 'dead' end
    if s.stunned then return false, nil, 'stagger-or-control' end
    if not finite(s.distance) or s.distance<0 or not finite(s.vertical)
        or s.vertical<0 then return false,nil,'invalid-geometry' end
    -- Validate the same live observation without allocating a key-array every
    -- frame/enemy. Unknown optional fields stay unknown, never invented.
    if s.speed~=nil and not finite(s.speed) then return false,nil,'invalid-speed' end
    if s.closing~=nil and not finite(s.closing) then return false,nil,'invalid-closing' end
    if s.ready_in~=nil and not finite(s.ready_in) then return false,nil,'invalid-ready_in' end
    if s.phase_age~=nil and not finite(s.phase_age) then return false,nil,'invalid-phase_age' end
    if s.event_age~=nil and not finite(s.event_age) then return false,nil,'invalid-event_age' end
    if s.event_t~=nil and not finite(s.event_t) then return false,nil,'invalid-event_t' end
    if s.phase_since~=nil and not finite(s.phase_since) then return false,nil,'invalid-phase_since' end
    if s.speed~=nil and s.speed<0 then return false,nil,'negative-speed' end
    local phase = tostring(s.phase or '')
    local action = tostring(s.action or '')
    local native_leaf = s.family == 'hound' and action == 'leap' or s.family == 'mutant' and action == 'charge'
    if SAFE[phase] then return false, nil, 'native-safe:'..phase end
    if s.action_known and action~="" and action~="unknown" and action~="none" and not native_leaf then return false, nil, 'non-attack-leaf:'..action end
    if contains(action, SAFE_ACTIONS) then
        return false, nil, 'safe-action:'..action
    end
    local age=s.event_age
    local event=(age and age>=0 and age<=1.25) and M.event_kind(s.event,s.family) or nil
    local recent_event=(age and age>=0 and age<=0.55) and event or nil
    -- A recovery event remains negative for its full short observation lifetime.
    if event=='safe' then
        -- A newer observed native phase supersedes an older recovery notification.
        if not native_leaf or phase == '' or (s.event_t or 0) >= (s.phase_since or 0) then
            return false,nil,'recovery-event'
        end
    end
    if (s.vertical or 0) > 3.2 then return false,nil,'vertical-separation' end
    local speed = tonumber(s.speed) or 0
    local closing = tonumber(s.closing) or 0
    local distance = tonumber(s.distance) or math.huge
    local corridor = s.corridor == true
    local windup = s.family == 'hound' and phase == 'starting'
    local active_phase = s.family == 'hound' and (phase == 'leaping' or phase == 'wall_jump')
        or s.family == 'mutant' and phase == 'charging'
    if phase ~= '' and not windup and not active_phase then return false,nil,'unrecognised-phase:'..phase end
    local ready_in = math.max(0, tonumber(s.ready_in) or 0)
    if windup then
        if not s.facing or not (s.target_me or corridor and closing>0.75 and speed>0.75) then return false,nil,'windup-not-at-player' end
        return true, math.max(0.04,ready_in + math.max(0,distance-1.35)/13), 'native-windup'
    end
    -- Native phase alone is not enough after a miss: an enemy travelling past or
    -- away from the player cannot keep ownership through a stale target id.
    if active_phase or native_leaf or recent_event == 'attack' or s.move_attacking then
        if corridor and closing > 0.75 and speed > 0.75 then
            return true, math.max(0.035,ready_in, (distance-(s.family=='hound' and 1.35 or 1.7))/closing), 'kinematic-disabler'
        end
        -- A short stationary launch/grab preparation may precede movement.
        -- Never renew this allowance just because running_action remains unchanged.
        local fresh = ((s.phase_age or math.huge)>=0 and (s.phase_age or math.huge)<=0.22)
            or (recent_event=='attack' and age<=0.22)
        if fresh and s.target_me and s.facing and speed <= 0.75 and distance <= 10 then
            return true, math.max(0.06,ready_in, distance/13), 'bounded-launch-preparation'
        end
        return false,nil,'passed-or-no-intercept'
    end
    -- Last resort for remote husks without a brain/event. This is deliberately
    -- a high-speed ENEMY trajectory, not distance delta or proximity alone.
    local min_speed = s.family=='hound' and 10.5 or 9.0
    if (not s.action_known or action=='' or action=='unknown' or action=='none') and speed >= min_speed and closing > min_speed*0.65
        and corridor and distance <= 13 then
        return true,math.max(0.035,(distance-1.7)/closing),'kinematic-husk-fast-intercept'
    end
    return false,nil,'no-current-attack-evidence'
end
function M.new(deps)
    local self = {deps=deps, motion=setmetatable({}, {__mode='k'}), phases=setmetatable({}, {__mode='k'}),
        windows=setmetatable({}, {__mode='k'})}
    function self:reset()
        self.motion=setmetatable({}, {__mode='k'}); self.phases=setmetatable({}, {__mode='k'})
        self.windows=setmetatable({}, {__mode='k'})
    end
    function self:sample(unit, player_unit, family, action, known, scratchpad, hint, epos, ppos, now)
        local d=self.deps
        if not epos or not ppos then
            self.motion[unit]=nil;self.windows[unit]=nil;self.phases[unit]=nil
            return false,nil,'missing-position'
        end
        if not finite(now) or not finite(epos.x) or not finite(epos.y) or not finite(epos.z)
            or not finite(ppos.x) or not finite(ppos.y) or not finite(ppos.z) then
            self.motion[unit]=nil;self.windows[unit]=nil;self.phases[unit]=nil
            return false,nil,'invalid-position-or-clock'
        end
        local s={family=family,action=action,action_known=known,alive=HEALTH_ALIVE[unit] == true}
        local sp=type(scratchpad)=='table' and scratchpad or {}
        s.phase=sp.state
        if family=='mutant' and action=='charge' and sp.charge_aborted==true then
            self.windows[unit]=nil
            return false,nil,'native-charge-aborted'
        end
        local phase_key=tostring(action or '')..':'..tostring(sp.state or '')
        local oldphase=self.phases[unit]
        if not oldphase or now<oldphase.since or oldphase.key~=phase_key then
            oldphase={key=phase_key,since=now}; self.phases[unit]=oldphase
        end
        s.phase_since=oldphase.since; s.phase_age=now-oldphase.since
        if hint then
            s.event=hint.event; s.event_t=hint.at_t or ((hint.until_t or now)-1.25)
            s.event_age=now-s.event_t
        end
        local globals=rawget(_G,'BLACKBOARDS'); local bb=globals and globals[unit]
        s.move_attacking=bb and bb.behavior and bb.behavior.move_state=='attacking' or false
        if d.stunned then local ok,v=pcall(d.stunned,unit); s.stunned=ok and v==true end
        s.target_me=d.target_is_local(unit,player_unit)
        local dx,dy,dz=ppos.x-epos.x,ppos.y-epos.y,ppos.z-epos.z
        local dist2=dx*dx+dy*dy; local flat=math.sqrt(dist2)
        s.distance=math.sqrt(dist2+dz*dz); s.vertical=math.abs(dz)
        local vx,vy,motion_domain
        local ok,velocity=pcall(d.enemy_velocity,unit)
        if ok and velocity and finite(velocity.x) and finite(velocity.y) then
            vx,vy=velocity.x,velocity.y
            motion_domain='gameplay'
        end
        local old=self.motion[unit]
        if old and now<old.t then old=nil;self.motion[unit]=nil end
        if vx==nil and old and now-old.t>=0.008 and now-old.t<=0.25 then
            vx,vy=(epos.x-old.x)/(now-old.t),(epos.y-old.y)/(now-old.t)
            motion_domain='main'
        elseif vx==nil and old and now-old.t<0.008 then
            vx,vy=old.vx,old.vy;motion_domain=old.domain
        end
        if not old or now-old.t>=0.008 then
            self.motion[unit]={x=epos.x,y=epos.y,t=now,vx=vx,vy=vy,domain=motion_domain}
        end
        if vx~=nil and vy~=nil then
            s.speed=math.sqrt(vx*vx+vy*vy)
            -- Ignore teleports/network position snaps rather than creating panic input.
            if s.speed>45 then s.speed=0; vx,vy=0,0 end
            local relative_x,relative_y=vx,vy
            -- Native enemy/player velocities use the same world seconds.
            -- Preserve enemy OWN speed as attack evidence: a moving player
            -- cannot create a charge by approaching an idle disabler. Missing
            -- player velocity keeps the existing enemy-only projection; never
            -- subtract native velocity from a main-clock position delta.
            if motion_domain=='gameplay' and s.speed>0.75 and d.player_velocity then
                local player_ok,player_velocity=pcall(d.player_velocity,player_unit)
                if player_ok and player_velocity and finite(player_velocity.x) and finite(player_velocity.y)
                    and player_velocity.x*player_velocity.x+player_velocity.y*player_velocity.y<=45*45 then
                    relative_x,relative_y=vx-player_velocity.x,vy-player_velocity.y
                end
            end
            s.closing=flat>0.001 and (relative_x*dx+relative_y*dy)/flat or 0
            local speed=math.sqrt(relative_x*relative_x+relative_y*relative_y)
            if speed>0.001 then
                local along=(relative_x*dx+relative_y*dy)/speed
                local lateral2=math.max(0,dist2-along*along)
                local radius=family=='hound' and 1.85 or 2.10
                s.corridor=along>=-0.10 and lateral2<=radius*radius
            end
        end
        local facing_ok,facing=pcall(function()
            local f=Quaternion.forward(Unit.local_rotation(unit,1))
            return flat<=0.001 or (f.x*dx+f.y*dy)/flat>0.45
        end)
        s.facing=facing_ok and facing==true
        local native_now=d.native_now and d.native_now() or nil
        if not finite(native_now) or native_now<0 then native_now=nil end
        local ready=family=='hound' and sp.start_duration or sp.start_colliding_with_players_timing
        if native_now and finite(ready) and ready>=0 and ready-native_now<3 then
            s.ready_in=math.max(0,ready-native_now)
        end
        local active,tti,reason=M.classify(s)
        -- Native locomotion velocity is per gameplay second. Position deltas
        -- sampled by this observer are per main second. Preserve that origin;
        -- mixed native readiness plus observed-main motion has no proven
        -- conversion and therefore cannot advertise a known impact clock.
        local duration_domain
        if reason=='native-windup' or reason=='bounded-launch-preparation' then
            duration_domain='gameplay'
        elseif reason=='kinematic-disabler' or reason=='kinematic-husk-fast-intercept' then
            duration_domain=motion_domain or 'unknown'
            if duration_domain~='gameplay' and (s.ready_in or 0)>0 then duration_domain='unknown' end
        end
        local window=self.windows[unit] or {episode=0,active=false}
        if window.t and now<window.t then window={episode=window.episode or 0,active=false} end
        local native_proof=active
        local prior_domain=window.last_proven_domain or 'main'
        local continuity_age
        if prior_domain=='main' and window.last_proven_at then
            continuity_age=now-window.last_proven_at
        elseif prior_domain=='gameplay' and native_now and window.last_proven_seen_t then
            continuity_age=native_now-window.last_proven_seen_t
        end
        -- HOTFIX70: replicated hound brain/phase can disappear during the last
        -- 100 ms of a verified leap. Keep ONLY the old, proven attack episode
        -- for a bounded time; neither range alone nor the player's motion may
        -- create a new threat or indefinitely renew an old one.
        if not active and family=='hound' and reason=='no-current-attack-evidence'
            and window.last_proven_at and now>=window.last_proven_at
            and now-window.last_proven_at<=0.160
            and window.last_proven_tti and window.last_proven_tti<=0.320
            and continuity_age and continuity_age>=0
            and s.target_me and s.distance<=2.35 and s.vertical<=1.80
            and s.alive~=false and not s.stunned
            and (s.closing==nil or s.closing>=-0.35)
            and M.event_kind(s.event,family)~='safe' then
            active=true
            tti=math.max(0.035,math.min(0.160,
                window.last_proven_tti-continuity_age))
            reason='verified-hound-leap-continuity70'
            duration_domain=prior_domain
        end
        if not active and reason~='no-current-attack-evidence' then
            -- Explicit contrary evidence ends the attack episode. A later missing
            -- phase must not resurrect the already disproved proof.
            window.last_proven_at=nil;window.last_proven_tti=nil
            window.last_proven_domain=nil;window.last_proven_seen_t=nil
        end
        if native_proof then
            window.last_proven_at=now
            window.last_proven_tti=tti
            window.last_proven_domain=duration_domain
            window.last_proven_seen_t=nil
            if duration_domain=='gameplay' then window.last_proven_seen_t=native_now
            elseif duration_domain=='main' then window.last_proven_seen_t=now end
        end
        if active and not window.active then window.episode=window.episode+1 end
        window.active=active; window.tti=tti; window.reason=reason; window.t=now
        self.windows[unit]=window
        return active,tti,reason,window.episode,duration_domain
    end
    return self
end
return M
