-- HOTFIX15. Read-only sensors and deterministic native-impact projection.
-- Never calls Attack.execute, Stagger.force_stagger or the RNG-using duration calculator.
return function(core)
    local Rules=core:io_dofile("SmartCombatCore/scripts/mods/SmartCombatCore/SmartBeastRules")
    local M={rules=Rules,cache={},seen={},episodes=setmetatable({},{__mode="k"}),next_scan=0,
        stats={consumed=0,released=0,lost=0,projections=0,errors=0},pending={}}
    local function safe(f,...)
        if type(f)~="function" then return nil end
        local ok,v=pcall(f,...);if ok then return v end;return nil
    end
    local function field(o,k) return o and safe(function() return o[k] end) end
    local function ext(u,k) return u and safe(ScriptUnit.has_extension,u,k) end
    local function method(o,k,...) return o and safe(o[k],o,...) end
    local function comp(u,k) return method(ext(u,"unit_data_system"),"read_component",k) end
    local function pos(u) return u and safe(Unit.world_position,u,1) end
    local function alive(u) return u and method(ext(u,"health_system"),"is_alive")==true end
    local function breed(u) return method(ext(u,"unit_data_system"),"breed") end
    local function now()
        if core.smart_time then return core.smart_time:now('gameplay') end
        return method(Managers and Managers.time,"time","gameplay")
    end
    local function load(path) local ok,v=pcall(require,path);return ok and v or nil end
    local DP=load("scripts/utilities/attack/damage_profile")
    local PL=load("scripts/utilities/attack/power_level")
    local PS=load("scripts/settings/damage/power_level_settings")
    local ST=load("scripts/settings/damage/stagger_settings")
    local Profiles=load("scripts/settings/damage/damage_profile_templates")
    local Explosions=load("scripts/settings/damage/explosion_templates")
    local Lunges=load("scripts/settings/lunge/lunge_templates")
    local Psyker=load("scripts/settings/ability/ability_templates/psyker_shout")
    local Shouts=load("scripts/settings/ability/shout_target_templates")
    local Talents=load("scripts/settings/talent/talent_settings")
    local Veteran=load("scripts/settings/ability/ability_templates/veteran_combat_ability")
    local registry={
        veteran_frag_grenade={explosion="frag_grenade"},veteran_krak_grenade={explosion="krak_grenade"},
        ogryn_grenade_frag={explosion="ogryn_grenade_frag"},
        adamant_grenade={explosion="adamant_grenade"},adamant_grenade_improved={explosion="adamant_grenade"},
        -- Smoke and zero-impact shock are deliberately NOT inferred to be release tools.
        ogryn_charge={lunge="ogryn_charge"},ogryn_charge_increased_distance={lunge="ogryn_charge_increased_distance"},
        ogryn_charge_cooldown_reduction={lunge="ogryn_charge"},ogryn_charge_damage={lunge="ogryn_charge_damage"},
        ogryn_charge_bleed={lunge="ogryn_charge_bleed"},
        veteran_combat_ability_shout={shout="veteran_shout",range=8},
        broker_ability_punk_rage={shout="broker_rage_shout",range=4.5,rule="broker_rage_improved_shout"},
        psyker_discharge_shout={psyker=true},psyker_discharge_shout_improved={psyker=true},
    }
    function M:reset()
        self.cache={};self.seen={};self.episodes=setmetatable({},{__mode="k"});self.next_scan=0;self.pending={};self.owner=nil
    end
    function M:rescues(t,owner)
        if self.owner~=owner or t<self.next_scan-0.11 then self:reset() end
        if t<self.next_scan and self.owner==owner then return self.cache end
        self.next_scan=t+.10;self.owner=owner
        local map,seen={},{}
        local players=method(Managers.player,"players") or {}
        local here=pos(owner)
        for _,p in pairs(players) do
            local u=p.player_unit
            if u and u~=owner then
                local cs=comp(u,"character_state")
                local ds=comp(u,"disabled_character_state")
                local state=field(cs,"state_name")
                local beast=field(ds,"disabling_unit")
                local b=beast and breed(beast)
                local bp=beast and pos(beast)
                local nearby=not here or bp and Vector3.length_squared(bp-here)<=3600
                if state=="consumed" and field(ds,"disabling_type")=="consumed"
                    and b and b.name=="chaos_beast_of_nurgle" and alive(beast) and alive(u) and nearby then
                    local previous=self.seen[u]
                    local first=previous and previous.beast==beast and previous.since or t
                    if not previous then self.stats.consumed=self.stats.consumed+1 end
                    local rec=core._threat_cache and core._threat_cache[beast]
                    local action=rec and rec.action
                    local phase="unknown"
                    if action=="consume" then phase="consuming"
                    elseif action=="run_away" or action=="spit_out" then phase="digesting"
                    elseif t-first>=5.2 then phase="digesting" end
                    -- 5.2s is a conservative fallback beyond the longest native
                    -- 4.7667s eat animation; it is not an invented release signal.
                    local r={victim=u,beast=beast,since=first,phase=phase,observed=t}
                    map[beast]=r;seen[u]=r
                end
            end
        end
        for victim,r in pairs(self.seen) do
            if not seen[victim] then
                local state=field(comp(victim,"character_state"),"state_name")
                if alive(victim) and state and state~="consumed" then
                    self.stats.released=self.stats.released+1
                    core:info("SMARTBEAST15 RELEASE_OBSERVED victim=%s state=%s cause=unattributed",tostring(victim),tostring(state))
                else self.stats.lost=self.stats.lost+1 end
            end
        end
        self.cache,self.seen=map,seen
        return map
    end
    function M:threat(enemy,owner,action,known,data,scratch,t,distance,closing,target_me,native_t)
        local e=self.episodes[enemy]
        if not e or e.action~=action or t<e.t then e={action=action,t=t};self.episodes[enemy]=e end
        local hips_node=safe(Unit.node,owner,"j_hips")
        local mouth_node=safe(Unit.node,enemy,"j_righthand")
        local hips=hips_node and safe(Unit.world_position,owner,hips_node)
        local mouth=mouth_node and safe(Unit.world_position,enemy,mouth_node)
        local own,ep=pos(owner),pos(enemy)
        local dot=-1
        local rot=safe(Unit.world_rotation,enemy,1)
        if own and ep and rot then
            local d=Vector3.flat(own-ep);local length=Vector3.length(d)
            if length>.05 then dot=Vector3.dot(Quaternion.forward(rot),d/length) end
        end
        local buffs=ext(owner,"buff_system")
        local stacks=method(buffs,"current_stacks","chaos_beast_of_nurgle_hit_by_vomit")
        local cs=field(comp(owner,"character_state"),"state_name")
        local bb=BLACKBOARDS and BLACKBOARDS[enemy]
        local behavior=bb and field(bb,"behavior")
        local due=field(scratch,"consume_timing")
        native_t=native_t or now()
        local native_known=type(native_t)=='number' and native_t==native_t
            and native_t>=0 and native_t<math.huge
        local s={target_me=target_me,local_disabled=cs~="walking" and cs~="sprinting" and cs~="dodging",
            distance=distance,action=action,action_known=known==true,
            mouth_distance=hips and mouth and Vector3.length(hips-mouth),
            exact_tti=type(due)=="number" and native_known and due-native_t or nil,age=t-e.t,
            wants_to_eat=field(behavior,"wants_to_eat")==true,vomit_stacks=tonumber(stacks) or 0,
            closing=closing,facing_dot=dot}
        if action=="vomit" then
            local ctx=core._smart_source_context
            s.line_clear=ctx and ctx._sniper_has_strict_los and ctx._sniper_has_strict_los(owner,enemy)==true
        end
        return Rules.threat(s)
    end
    -- Deterministic part of StaggerCalculation. No duration/extents/RNG and no
    -- fictional weakspot, crit, accumulation or repeated-stagger bonus.
    -- R11 4: reduction_override is the target's running-action override
    -- (Stagger _get_action_data_overrides); it replaces breed stagger_reduction.
    function M:impact(profile,power,attack_type,owner,target,dropoff,reduction_override,target_index)
        if not (profile and DP and PL and PS and ST) then return nil end
        local b=breed(target);if not b then return nil end
        -- Native Attack._execute: target_settings and current lerp values come
        -- from the hit's target_index (sweep hit order); default 1.
        local index=type(target_index)=="number" and target_index>=1 and math.floor(target_index) or 1
        local target_settings=DP.target_settings(profile,index)
        -- Match the native lerp structure WITHOUT calling lerp_values(), which
        -- writes current_target_settings_lerp_values into the weapon's shared table.
        local lerps={current_target_settings_lerp_values={}}
        local raw=attack_type~="explosion" and method(ext(owner,"weapon_system"),"damage_profile_lerp_values",profile.name)
        if type(raw)=="table" then
            for k,v in pairs(raw) do lerps[k]=v end
            local targets=raw.targets
            lerps.current_target_settings_lerp_values=targets and (targets[index] or targets.default_target) or {}
        end
        if target_settings.power_level_multiplier then
            local v=target_settings.power_level_multiplier
            if type(v)=="table" then
                v=DP.lerp_damage_profile_entry(v,DP.lerp_value_from_path(lerps,"targets",1,"power_level_multiplier"))
            end
            if type(v)~="number" then return nil end
            power=power*v
        end
        if profile.charge_level_scaler then power=PL.scale_by_charge_level(power,nil,profile.charge_level_scaler) end
        local ab=method(ext(owner,"buff_system"),"stat_buffs") or {}
        local tb=method(ext(target,"buff_system"),"stat_buffs") or {}
        local armor=b.armor_type
        local impact=DP.power_distribution_from_power_level(power,"impact",profile,target_settings,
            false,dropoff,armor,lerps,ab,attack_type,false,owner,target)
        local multiplier=(ab.impact_modifier or 1)+(tb.impact_modifier or 1)-1
        local key=attack_type=="explosion" and "explosion_impact_modifier" or attack_type=="shout" and "shout_impact_modifier" or attack_type=="melee" and "melee_impact_modifier" or nil
        if key then multiplier=multiplier+(ab[key] or 1)-1 end
        local output=PS.stagger_strength_output[armor]
        if not output then return nil end
        local strength=output.min+(output.max-output.min)*PL.power_level_percentage(impact*multiplier)
        local override=type(reduction_override)=="number" and reduction_override or nil
        local reduction=profile.ignore_stagger_reduction and 0 or (override or b.stagger_reduction or 0)
        if profile.is_push and not profile.ignore_stagger_reduction then reduction=reduction*.5 end
        local am=DP.armor_damage_modifier("impact",profile,target_settings,lerps,armor,false,dropoff)
        local thresholds={}
        for k,v in pairs(ST.default_stagger_thresholds) do thresholds[k]=v end
        for k,v in pairs(b.stagger_thresholds or {}) do thresholds[k]=v end
        local mutator=method(Managers.state and Managers.state.mutator,"mutator","mutator_higher_stagger_thresholds")
        local overrides=method(mutator,"stagger_overrides")
        local mt=overrides and overrides.stagger_thresholds and overrides.stagger_thresholds[b.name]
        if type(mt)=="table" then
            thresholds={}
            for k,v in pairs(ST.default_stagger_thresholds) do thresholds[k]=v end
            for k,v in pairs(mt) do thresholds[k]=v end
        end
        for _,tag in ipairs(profile.no_stagger_breed_tags or {}) do if b.tags and b.tags[tag] then return nil end end
        return Rules.stagger_type(strength,reduction,am,profile.stagger_category,
            thresholds,ST.stagger_categories,(b.stagger_resistance or 1)*(profile.stagger_resistance_modifier or 1),profile.stagger_override)
    end
    function M:capability(id,a,s,e,rescue)
        local spec=registry[id]
        if not spec or not Profiles or not rescue or e.controlled then return nil end
        if spec.rule and method(ext(s.unit,"talent_system"),"has_special_rule",spec.rule)~=true then return nil end
        if method(ext(e.unit,"buff_system"),"has_keyword","no_stagger")==true then return nil end
        local profile,power,attack_type,range,dot,min_distance,forced,close_radius
        if spec.lunge then
            local lt=Lunges and Lunges[spec.lunge]
            if not lt or type(a.range)~="number" then return nil end
            profile=lt.damage_profile;power=1000;attack_type="melee";range=math.min(a.range,12);dot=.98;min_distance=2
        elseif spec.explosion then
            local xp=Explosions and Explosions[spec.explosion]
            if not xp or not xp.close_damage_profile then return nil end
            profile=xp.close_damage_profile;power=xp.static_power_level;attack_type="explosion"
            close_radius=tonumber(xp.close_radius)
            if not close_radius or close_radius<=0 then return nil end
            range=14;dot=.90;min_distance=3
        elseif spec.shout then
            local settings=Shouts and Shouts[spec.shout] and Shouts[spec.shout].enemies
            if not settings then return nil end
            profile=settings.damage_profile;power=settings.power_level;attack_type="shout";range=spec.range;dot=-1
            if spec.shout=="veteran_shout" then
                local action=Veteran and Veteran.actions and Veteran.actions.action_veteran_combat_ability
                if not action or type(action.radius)~="number" then return nil end
                range=math.min(range,action.radius)
            elseif spec.shout=="broker_rage_shout" then
                local t=Talents and Talents.broker and Talents.broker.combat_ability
                local radius=t and t.punk_rage and t.punk_rage.shout_radius
                if type(radius)~="number" then return nil end
                range=math.min(range,radius)
            end
            forced=settings.force_stagger_type_if_not_staggered
        elseif spec.psyker then
            local action=Psyker and Psyker.actions and Psyker.actions.action_shout
            if not action or type(s.peril)~="number" then return nil end
            range=action.shout_range;dot=action.shout_dot;profile=action.damage_profile
            if not range or not dot then return nil end
            local d=e.distance;local minrange=.15*range
            local scale=1-(math.max(d,minrange)-minrange)/(range-minrange)
            power=(action.power_level or 500)*(1+s.peril)*(.25+.75*scale*scale)
            attack_type=action.attack_type or "shout"
            if method(ext(s.unit,"buff_system"),"has_keyword","shout_forces_strong_stagger")==true then forced="explosion" end
        end
        if not range or e.distance>range or e.dot<(dot or -1) or e.distance<(min_distance or 0) then return nil end
        local kind,forced_used
        if profile and type(power)=="number" then
            local ok,k=pcall(self.impact,self,profile,power,attack_type,s.unit,e.unit,nil)
            if ok then kind=k else self.stats.errors=self.stats.errors+1 end
        end
        -- Native veteran/broker fallback forces heavy only if the normal hit did
        -- not stagger. Psyker's explicit keyword forces explosion after its wave.
        if spec.psyker and forced then kind=forced;forced_used=true
        elseif not kind and forced then kind=forced;forced_used=true end
        if not Rules.release_type(kind,rescue.phase) then return nil end
        local rec=core._threat_cache and core._threat_cache[e.unit]
        if not forced_used and rec and rec.action_data and rec.action_data.stagger_immune then return nil end
        if not forced_used and method(ext(e.unit,"toughness_system"),"is_stagger_immune")==true then return nil end
        local bb=BLACKBOARDS and BLACKBOARDS[e.unit]
        local sc=bb and field(bb,"stagger")
        if not forced_used and field(sc,"controlled_stagger")==true then return nil end
        local immune=field(sc,"immune_time")
        local native_now=now()
        if not forced_used and type(immune)=="number" and immune>0
            and type(native_now)~='number' then return nil end
        if not forced_used and type(immune)=="number" and native_now and immune>native_now then
            local old=field(sc,"type")
            local priority=ST and ST.stagger_impact_comparison or {}
            if (priority[kind] or 0)<=(priority[old] or math.huge) then return nil end
        end
        self.stats.projections=self.stats.projections+1
        return {release_type=kind,range=range,dot=dot,min_distance=min_distance,
            forced=forced_used==true,throwable=spec.explosion~=nil,close_radius=close_radius}
    end
    function M:decorate(s)
        local rescues=self:rescues(s.now,s.unit)
        s.beast_caps={}
        for _,e in ipairs(s.enemies or {}) do
            local r=rescues[e.unit]
            if r then
                e.beast_rescue=true;s.ally_danger=true
                for id,a in pairs(s.abilities or {}) do
                    local ok,cap=pcall(self.capability,self,id,a,s,e,r)
                    if ok and cap then
                        s.beast_caps[id]=s.beast_caps[id] or {};s.beast_caps[id][e.unit]=cap
                    elseif not ok then self.stats.errors=self.stats.errors+1 end
                end
            end
        end
    end
    if core.command then core:command("smartbeast_status","Native swallow/rescue observations",function()
        core:info("SMARTBEAST15 active=%s consumed_seen=%d release_observed=%d lost_unknown=%d projections=%d errors=%d cause=unattributed",
            tostring(next(M.cache)~=nil),M.stats.consumed,M.stats.released,M.stats.lost,M.stats.projections,M.stats.errors)
    end) end
    return M
end
