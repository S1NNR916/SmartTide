-- HOTFIX21: pure per-mission/per-weapon measurements. No combat decisions.
-- Damage means server attack-report damage, NOT exact effective HP removed.
local M={VERSION='1.0.0',SCHEMA=1}
local cats={'horde','elite','special','boss','other','unknown'}
local function finite(x) return type(x)=='number' and x==x and x~=math.huge and x~=-math.huge end
local function n(x) return finite(x) and math.max(0,x) or 0 end
local function add(t,k,v) t[k]=(t[k] or 0)+(v or 1) end
local function copy(x,depth)
    if type(x)~='table' then return x end
    if (depth or 0)>12 then return nil end
    local r={};for k,v in pairs(x) do if type(k)=='string' or type(k)=='number' then
        if type(v)=='table' then r[k]=copy(v,(depth or 0)+1)
        elseif type(v)=='string' or type(v)=='boolean' or finite(v) then r[k]=v end
    end end;return r
end
local function category(c)
    for _,v in ipairs(cats) do if c==v then return c end end
    return 'unknown'
end
local function bucket() return {reported_damage=0,killing_reported_damage=0,reports=0,kills=0,weakspot_reports=0,critical_reports=0,blocked_reports=0,focused_reported_damage=0,focus_matched_reports=0,
        estimated_hit_count=0,unverified_hit_count=0,unverified_reported_damage=0,
        effective_hp_damage=0,overkill_estimate=0,estimated_hit_reported_damage=0,damage_unknown_reasons={}} end
local function row(meta)
    local r={weapon=copy(meta),reported_damage=0,killing_reported_damage=0,reports=0,kills=0,weakspot_reports=0,critical_reports=0,
        blocked_reports=0,equipped_seconds=0,engaged_seconds=0,phase_seconds={},combat_phase_seconds={},
        focus_seconds={},categories={},breeds={},attack_types={},origins={},attribution={},actions={},
        swings_started=0,swings_complete=0,swings_aborted=0,swings_contact=0,swings_no_contact=0,
        swing_contacts=0,shots_emitted=0,channel_emissions=0,ranged_contact_complete=0,
        ranged_contact_hit=0,ranged_no_contact=0,ranged_outcome_unknown=0,ammo_spent=0,
        stance_actions=0,activation_actions=0,charge_actions=0,reload_actions=0,
        native_staggers=0,kill_windows=0,kill_window_seconds=0,kill_windows_team_observed=0,
        estimated_hit_count=0,unverified_hit_count=0,unverified_reported_damage=0,
        effective_hp_damage=0,overkill_estimate=0,estimated_hit_reported_damage=0,damage_unknown_reasons={}}
    for _,c in ipairs(cats) do r.categories[c]=bucket() end
    return r
end
local function measured_hp49(e)
    return e.hp_quality=='estimated' and finite(e.damage) and e.damage>0
        and finite(e.effective_hp) and e.effective_hp>=0
        and finite(e.overkill_estimate) and e.overkill_estimate>=0
        and math.abs(e.effective_hp+e.overkill_estimate-e.damage)<=math.max(.0001,e.damage*1e-8)
end
local function report_into(b,e)
    b.reports=b.reports+1
    if e.result=='damaged' or e.result=='died' then b.reported_damage=b.reported_damage+n(e.damage) end
    if e.result=='died' then b.killing_reported_damage=b.killing_reported_damage+n(e.damage) end
    if e.kill then b.kills=b.kills+1 end
    if e.weakspot==true then b.weakspot_reports=b.weakspot_reports+1 end
    if e.critical==true then b.critical_reports=b.critical_reports+1 end
    if e.result=='blocked' or e.result=='shield_blocked' or e.result=='shield_absorbed' then b.blocked_reports=b.blocked_reports+1 end
    if (e.result=='damaged' or e.result=='died') and n(e.damage)>0 then
        if measured_hp49(e) then
            b.estimated_hit_count=b.estimated_hit_count+1
            b.estimated_hit_reported_damage=b.estimated_hit_reported_damage+n(e.damage)
            b.effective_hp_damage=b.effective_hp_damage+n(e.effective_hp)
            b.overkill_estimate=b.overkill_estimate+n(e.overkill_estimate)
        else
            b.unverified_hit_count=b.unverified_hit_count+1
            b.unverified_reported_damage=b.unverified_reported_damage+n(e.damage)
            add(b.damage_unknown_reasons,e.hp_reason or 'missing_observation')
        end
    end
end
function M.new()
    local self={run=nil,rows={},state=nil,last_t=nil,engaged_until=-1,targets={},target_count=0,ended=false}
    function self:begin(meta,t)
        assert(not self.run,'mission must be finished before begin')
        assert(type(meta)=='table' and type(meta.id)=='string' and finite(t),'invalid mission')
        self.run={format='SmartWeaponMission',schema=1,modpack='4.7.10.90',mission=copy(meta),
            started_clock=t,ended_clock=t,observed_seconds=0,clock_gap_seconds=0,
            weapons={},unattributed={reported_damage=0,reports=0,reasons={},by_attack_type={},
                effective_hp_damage=0,overkill_estimate=0,estimated_hit_count=0,
                unverified_hit_count=0,unverified_reported_damage=0,damage_unknown_reasons={}},
            coverage={native_reports=0,attributed_reports=0,attributed_damage=0,all_local_damage=0,
                estimated_hit_count=0,unverified_hit_count=0,estimated_hp_damage=0,estimated_overkill=0,unverified_reported_damage=0,
                non_enemy_reports=0,observer_errors=0,kill_target_unknown=0},
            semantics={damage='native server report damage; may include lethal overkill; not exact effective HP',
                effective_hp='InformationOverload team_damage health-cache estimate; NEVER server-authoritative; unknown hits excluded',
                overkill='same IO overkill estimate; unknown hits are NOT assumed zero',
                quality='estimated means IO health-cache budget, NOT guaranteed exact; NULL when no measurable hits',
                denominator='equipped weapon offensive actions + ongoing combat overhead + 2s bounded tail; no walking-only time',
                category_dps='damage to category / ALL engaged seconds of this weapon (additive contribution)',
                focus_time='observed intended target, not damage attribution; unknown if unavailable',
                kill_window='first local report to local killing report; may contain team damage, not solo TTK',
                stagger='server-side native result only; client absence means unknown, not zero control',
                misses='completed local no-contact sweeps/hitscan; unknown projectile outcome is NOT miss',
                scope='local human only; no account/player names; mission slice since join; no causal weapon ranking'}}
        self.rows={};self.targets={};self.target_count=0;self.state=nil;self.last_t=t;self.engaged_until=-1;self.ended=false
        self.report_seen51={};self.report_ring51={};self.report_cursor51=1
    end
    function self:register(meta)
        if not self.run or type(meta)~='table' or type(meta.key)~='string' then return nil end
        if not self.rows[meta.key] then
            local count=0;for _ in pairs(self.rows) do count=count+1 end
            if count>=64 then add(self.run.coverage,'weapon_limit');return nil end
            self.rows[meta.key]=row(meta)
        end
        return meta.key
    end
    function self:advance(t)
        if not self.run or not finite(t) then return end
        local from=self.last_t or t
        if t<from then add(self.run.coverage,'clock_regressions');self.last_t=t;self.state=nil;return end
        self.last_t=t
        local dt=t-from
        self.run.ended_clock=t
        self.run.observed_seconds=self.run.observed_seconds+dt
        -- Unobserved long freeze is explicitly excluded, not silently credited as attacking.
        if dt>5 then self.run.clock_gap_seconds=self.run.clock_gap_seconds+dt;self.state=nil;return end
        local s=self.state;local r=s and self.rows[s.key]
        if not r then return end
        r.equipped_seconds=r.equipped_seconds+dt;add(r.phase_seconds,s.phase,dt)
        local duration
        if s.offensive or s.overhead then duration=dt
        else duration=math.max(0,math.min(t,self.engaged_until)-from) end
        if duration>0 then
            r.engaged_seconds=r.engaged_seconds+duration
            add(r.combat_phase_seconds,s.phase,duration)
            add(r.focus_seconds,category(s.focus),duration)
        end
    end
    function self:set_state(key,phase,focus,t,offensive,overhead)
        if not finite(t) then return end
        self:advance(t)
        if not self.run then return end
        if not key or not self.rows[key] then self.state=nil;return end
        if offensive then self.engaged_until=t+2 end
        self.state={key=key,phase=phase or 'idle',focus=category(focus),offensive=offensive==true,
            overhead=overhead==true and (self.engaged_until>=t or (self.state and (self.state.offensive or self.state.overhead))) or false}
    end
    function self:action(key,name,phase,focus,t,offensive,overhead)
        if not finite(t) then return end
        self:set_state(key,phase,focus,t,offensive,overhead)
        local r=self.rows[key];if not r then return end
        if phase=='stance' then r.stance_actions=r.stance_actions+1 end
        if phase=='activation' then r.activation_actions=r.activation_actions+1 end
        if phase=='windup' then r.charge_actions=r.charge_actions+1 end
        if phase=='reload' then r.reload_actions=r.reload_actions+1 end
        local a=r.actions[name or 'unknown']
        if not a then
            local num=0;for _ in pairs(r.actions) do num=num+1 end
            name=num<128 and (name or 'unknown') or 'other_actions'
            a=r.actions[name] or {starts=0,reported_damage=0,reports=0};r.actions[name]=a
        end
        a.starts=a.starts+1
    end
    function self:finish_action(key,t)
        if not finite(t) then return end
        self:advance(t)
        if self.state and self.state.key==key then
            if self.state.offensive or self.state.overhead then self.engaged_until=t+2 end
            self.state={key=key,phase='recovery',focus=self.state.focus,offensive=false,overhead=false}
        end
    end
    function self:signal(key,t)
        if not finite(t) then return end
        self:advance(t)
        if self.state and self.state.key==key then self.engaged_until=t+2 end
    end
    function self:count(key,metric,value) local r=self.rows[key];if r then add(r,metric,value) end end
    function self:other_damage(victim,t)
        local v=victim and self.targets[victim]
        if v then v.team_observed=true end
    end
    function self:report(e,key,reason)
        if not self.run then return end
        local cov=self.run.coverage
        -- Only an explicit upstream report identity can deduplicate. Two
        -- identical-looking hits with different report IDs remain separate.
        local id=e.report_id
        if (type(id)=='string' and id~='') or (finite(id) and id>=0) then
            if self.report_seen51[id] then add(cov,'duplicate_report_ids51');return false end
            local cursor=self.report_cursor51
            local old=self.report_ring51[cursor]
            if old~=nil then self.report_seen51[old]=nil end
            self.report_ring51[cursor]=id;self.report_seen51[id]=true
            self.report_cursor51=cursor%4096+1
        end
        cov.native_reports=cov.native_reports+1
        if e.enemy~=true and e.enemy~=nil then cov.non_enemy_reports=cov.non_enemy_reports+1;return end
        local damage=(e.result=='damaged' or e.result=='died') and n(e.damage) or 0
        cov.all_local_damage=cov.all_local_damage+damage
        if damage>0 then
            if measured_hp49(e) then
                cov.estimated_hit_count=cov.estimated_hit_count+1
                cov.estimated_hp_damage=cov.estimated_hp_damage+n(e.effective_hp)
                cov.estimated_overkill=cov.estimated_overkill+n(e.overkill_estimate)
            else
                cov.unverified_hit_count=cov.unverified_hit_count+1
                cov.unverified_reported_damage=cov.unverified_reported_damage+damage
            end
        end
        if e.enemy~=true then key=nil;reason='unknown_target_kind' end
        local r=key and self.rows[key]
        if not r then
            local u=self.run.unattributed;u.reports=u.reports+1;u.reported_damage=u.reported_damage+damage
            add(u.reasons,reason or 'no_weapon_proof');add(u.by_attack_type,e.attack_type or 'unknown',damage)
            if damage>0 then
                if measured_hp49(e) then
                    u.estimated_hit_count=u.estimated_hit_count+1
                    u.effective_hp_damage=u.effective_hp_damage+n(e.effective_hp)
                    u.overkill_estimate=u.overkill_estimate+n(e.overkill_estimate)
                else
                    u.unverified_hit_count=u.unverified_hit_count+1
                    u.unverified_reported_damage=u.unverified_reported_damage+damage
                    add(u.damage_unknown_reasons,e.hp_reason or 'missing_observation')
                end
            end
            return
        end
        cov.attributed_reports=cov.attributed_reports+1;cov.attributed_damage=cov.attributed_damage+damage
        local target=e.victim;local v=target and self.targets[target]
        if not v and target then
            if self.target_count>=4096 then self.targets={};self.target_count=0;add(cov,'target_window_resets') end
            v={first=e.t,key=key};self.targets[target]=v;self.target_count=self.target_count+1
        end
        if v and v.key~=key then v.mixed_weapon=true end
        e.kill=e.result=='died' and (not v or not v.dead)
        if e.kill and v then
            v.dead=true
            if not v.mixed_weapon and finite(e.t) and finite(v.first) and e.t>=v.first then
                r.kill_windows=r.kill_windows+1;r.kill_window_seconds=r.kill_window_seconds+(e.t-v.first)
                if v.team_observed then r.kill_windows_team_observed=r.kill_windows_team_observed+1 end
            end
        elseif e.kill and not v then cov.kill_target_unknown=cov.kill_target_unknown+1 end
        report_into(r,e)
        local at=(e.damage_source=='arc_direct' or e.damage_source=='arc_chain') and e.damage_source or e.attack_type or 'unknown'
        r.attack_types[at]=r.attack_types[at] or bucket();report_into(r.attack_types[at],e)
        local c=category(e.category);report_into(r.categories[c],e)
        if e.focus_category==c and c~='unknown' then
            local cb=r.categories[c];cb.focused_reported_damage=cb.focused_reported_damage+damage;cb.focus_matched_reports=cb.focus_matched_reports+1
        end
        local breed=e.breed or 'unknown'
        if not r.breeds[breed] then
            local count=0;for _ in pairs(r.breeds) do count=count+1 end
            if count>=128 then breed='other_breeds' end
            r.breeds[breed]=r.breeds[breed] or bucket()
        end
        report_into(r.breeds[breed],e)
        add(r.attribution,reason or 'unknown');add(r.origins,e.origin or 'manual_or_unmatched',damage)
        if e.action and r.actions[e.action] then
            local a=r.actions[e.action];a.reports=a.reports+1;a.reported_damage=a.reported_damage+damage
        end
    end
    function self:finish(t,reason)
        if not self.run then return nil end
        self:advance(t)
        local result=self.run
        result.mission.end_reason=reason or 'scene_exit'
        for _,r in pairs(self.rows) do
            r.dps_engaged=r.engaged_seconds>0 and r.reported_damage/r.engaged_seconds or nil
            r.dps_equipped=r.equipped_seconds>0 and r.reported_damage/r.equipped_seconds or nil
            r.kill_window_mean_seconds=r.kill_windows>0 and r.kill_window_seconds/r.kill_windows or nil
            -- Never turn missing HP into zero (or pretend measured subset is whole-mission DPS).
            r.effective_hp_quality=r.estimated_hit_count>0 and
                (r.unverified_hit_count>0 and 'estimated_partial' or 'estimated_all_observed') or 'unknown'
            r.effective_hp_damage=r.estimated_hit_count>0 and r.effective_hp_damage or nil
            r.overkill_estimate=r.estimated_hit_count>0 and r.overkill_estimate or nil
            r.effective_hp_dps_engaged=r.effective_hp_damage and r.engaged_seconds>0 and r.effective_hp_damage/r.engaged_seconds or nil
            r.effective_hp_dps_equipped=r.effective_hp_damage and r.equipped_seconds>0 and r.effective_hp_damage/r.equipped_seconds or nil
            -- Legacy key supported; identical to partial engaged estimate, not exact DPS.
            r.effective_hp_dps=r.effective_hp_dps_engaged
            r.effective_hp_coverage_hits=(r.estimated_hit_count+r.unverified_hit_count)>0 and
                r.estimated_hit_count/(r.estimated_hit_count+r.unverified_hit_count) or nil
            for _,b in pairs(r.attack_types) do
                b.dps_contribution=r.engaged_seconds>0 and b.reported_damage/r.engaged_seconds or nil
                b.effective_hp_quality=b.estimated_hit_count>0 and 'estimated_partial' or 'unknown'
                if b.estimated_hit_count==0 then b.effective_hp_damage=nil;b.overkill_estimate=nil end
            end
            for c,b in pairs(r.categories) do
                local fs=r.focus_seconds[c] or 0
                b.focused_dps_observational=fs>0 and b.focus_matched_reports>0 and b.focused_reported_damage/fs or nil
                b.dps_contribution=r.engaged_seconds>0 and b.reported_damage/r.engaged_seconds or nil
                b.effective_hp_quality=b.estimated_hit_count>0 and 'estimated_partial' or 'unknown'
                if b.estimated_hit_count==0 then b.effective_hp_damage=nil;b.overkill_estimate=nil end
            end
            for _,b in pairs(r.breeds) do
                b.effective_hp_quality=b.estimated_hit_count>0 and 'estimated_partial' or 'unknown'
                if b.estimated_hit_count==0 then b.effective_hp_damage=nil;b.overkill_estimate=nil end
            end
            result.weapons[#result.weapons+1]=r
        end
        table.sort(result.weapons,function(a,b) return a.weapon.key<b.weapon.key end)
        local cv=result.coverage
        cv.damage_attribution_ratio=cv.all_local_damage>0 and cv.attributed_damage/cv.all_local_damage or nil
        result.method_version='native-report21-v2-hp-estimate50-engagement-tail2'
        local u=result.unattributed
        u.effective_hp_quality=u.estimated_hit_count>0 and 'estimated_partial' or 'unknown'
        if u.estimated_hit_count==0 then u.effective_hp_damage=nil;u.overkill_estimate=nil end
        cv.effective_hp_quality=cv.estimated_hit_count>0 and 'estimated_partial' or 'unknown'
        if cv.estimated_hit_count==0 then cv.estimated_hp_damage=nil;cv.estimated_overkill=nil end
        self.run=nil;self.state=nil;self.rows={};self.targets={};self.ended=true
        return result
    end
    return self
end
return M
