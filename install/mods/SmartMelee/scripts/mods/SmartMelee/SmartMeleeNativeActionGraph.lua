-- Responsibility: Action graph normalization, distinct native branch edges, frontier and stance graph signatures
-- Smart Family v4.7.10.47; refactored from original solver part 10, subpart 4 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function mod._sms.direct_special_penalty(edge, action, features, immediate, normal_best, normal_attack_best, ctx)
        if not edge or (edge.kind ~= "special" and edge.kind ~= "special_hold") then return 0 end
        if not features or features.direct ~= true then return 0 end
        local aoe = tonumber(features.aoe) or 0
        local control_only = mod._sms.control_only_special(edge, action, features)
        local hard_target = ctx and (ctx.high or ctx.monster or ctx.hard_armor) or false

        -- A knife punch / weapon-butt / bash is a control tool, not a boss DPS route.  On a
        -- Pack Master, boss or hard-armour single target it is rejected unless it is genuinely
        -- an AoE/control action.  This is action-semantic, not a Combat-Blade name check.
        if control_only and aoe < 0.50 then
            if hard_target then return CFG.SMART_MELEE_SOLVER_CONTROL_PENALTY end
            if ctx and not ctx.dense and (tonumber(ctx.cluster) or 0) <= 1 then return 18.0 end
            if ctx and ctx.incoming_horde and ((tonumber(features.impact) or 0) + (tonumber(features.stagger) or 0) * 2) >= 4 then
                return 1.5
            end
            return 9.0
        end

        -- Real AoE/control specials stay eligible; they may correctly beat L/H under pressure.
        if aoe >= 0.50 then return 0 end
        local best = tonumber(normal_best) or -math.huge
        local best_attack = math.max(0, tonumber(normal_attack_best) or 0)
        local direct_attack = math.max(0, tonumber(features.attack) or 0)
        if hard_target and best_attack > 0 and direct_attack < best_attack * 0.90 then return 12.0 end
        if best <= 0 then return 0 end
        if (tonumber(immediate) or 0) >= best * 0.90 then return 0 end
        if hard_target then return 7.0 end
        return 2.5
    end

    local fixed_ok18, fixed_frame18=pcall(require,"scripts/utilities/fixed_frame")
    local handling_ok18, handling_settings18=pcall(require,
        "scripts/settings/equipment/weapon_templates/weapon_tweak_template_settings")
    local speed_effect_stats18={
        zealot_combat_ability_attack_speed_increase='attack_speed',
        zealot_combat_ability_attack_speed_increased_duration='attack_speed',
        adamant_forceful_offensive_duration='attack_speed',
        broker_punk_rage_stance='melee_attack_speed',
        ogryn_charge_speed_on_lunge='melee_attack_speed',
    }
    local function positive18(n)
        return type(n)=='number' and n>0 and n<math.huge
    end
    local function read_timing18(unit)
        local weapon=ScriptUnit.has_extension(unit,"weapon_system")
        local buff=ScriptUnit.has_extension(unit,"buff_system")
        return weapon,buff,buff and buff:stat_buffs()
    end
    local function buff_ends18(instance,name,stat,now)
        local template=instance._template
        local start,duration,buffs
        if name=='ogryn_charge_speed_on_lunge' then
            -- Bull Rush has a persistent proc instance, even between charges.
            if not instance:_can_add_stat_and_keywords(now) then return end
            start,duration=instance:active_start_time(),instance:_active_duration()
            buffs=template.proc_stat_buffs
        else
            start,duration=instance:start_time(),instance:duration()
            buffs=template.stat_buffs
        end
        if type(start)~='number' or not positive18(duration) or now<start or now>start+duration then return end
        local delta=buffs and buffs[stat]
        -- Only project a removable additive stat. Punk Rage also supplies
        -- unrelated conditional rending and interpolated FOV effects.
        local override=instance._template_override_data
        if positive18(delta) and not (override and (override.stat_buffs or override.proc_stat_buffs
                or override.conditional_stat_buffs or override.lerped_stat_buffs
                or override.conditional_lerped_stat_buffs))
            and not (template.stat_buff_multiplier or (template.stat_buff_multipliers and template.stat_buff_multipliers[stat])
                or (template.conditional_stat_buffs and template.conditional_stat_buffs[stat])
                or (template.lerped_stat_buffs and template.lerped_stat_buffs[stat])
                or (template.conditional_lerped_stat_buffs and template.conditional_lerped_stat_buffs[stat])) then
            delta=delta*instance:stat_buff_stacking_count()
        else
            delta=nil
        end
        return start+duration,delta
    end
    local function earlier_effect_end18(a,b)
        return a.expires<b.expires
    end
    local function speed_effects18(buff,stats,now)
        local changes,expires
        for _,instance in ipairs(buff:buffs()) do
            local template=instance._template
            local name=template and template.name
            local stat=speed_effect_stats18[name]
            if stat and type(stats[stat])=='number' then
                local ends,delta=buff_ends18(instance,name,stat,now)
                if ends then
                    expires=math.min(expires or ends,ends)
                    if positive18(delta) then
                        changes=changes or {}
                        changes[#changes+1]={at=ends-now,expires=ends,stat=stat,delta=delta}
                    end
                end
            end
        end
        if changes and #changes>1 then table.sort(changes,earlier_effect_end18) end
        return changes,expires
    end
    local function projected_handling18(view)
        return view.handling
    end
    local function projected_stats18(view)
        return view.stats
    end
    local function projected_scale18(timing,action,stats)
        local name=action.weapon_handling_template
        local handling
        if name and name~='none' then
            handling=timing.weapon:_weapon_tweak_template(handling_settings18.template_types.weapon_handling,name)
        end
        -- The engine sets the handling template before sampling time_scale.
        -- Supply that prospective value to its calculator without changing the live component.
        timing._weapon_extension.handling=handling
        timing._buff_extension.stats=stats
        return timing.calculate(timing,action)
    end
    function mod._sms.native_melee_timing18()
        local player=_local_player_ctx_raw and _local_player_ctx_raw()
        if not player or not player.unit or not ScriptUnit or not ScriptUnit.has_extension then return end
        local ok,weapon,buff,stats=pcall(read_timing18,player.unit)
        if not ok or not weapon or not buff or type(stats)~='table'
            or not weapon._action_handler or type(weapon._action_handler._calculate_time_scale)~='function' then return end
        local expires,remaining,changes
        if fixed_ok18 and (positive18(stats.attack_speed) or positive18(stats.melee_attack_speed)) then
            local sampled,now=pcall(fixed_frame18.get_latest_fixed_time)
            if sampled and type(now)=='number' then
                local known,sampled_changes,sampled_end=pcall(speed_effects18,buff,stats,now)
                changes=known and sampled_changes or nil
                expires=known and sampled_end or nil
                remaining=expires and expires-now
            end
        end
        local key=table.concat({tostring(stats.attack_speed),tostring(stats.melee_attack_speed),
            tostring(stats.charge_up_time),tostring(stats.wield_speed),tostring(expires)},':')
        if changes then
            for _,change in ipairs(changes) do key=key..':'..change.stat..':'..change.expires..':'..change.delta end
        end
        local timing=handling_ok18 and {weapon=weapon,calculate=weapon._action_handler._calculate_time_scale,
            stats=stats,changes=changes,changed_stats=changes and setmetatable({},{__index=stats}),
            _buff_extension={stat_buffs=projected_stats18},_weapon_extension={weapon_handling_template=projected_handling18}}
        return key,timing,remaining
    end
    function mod._sms.action_time_scale18(ctx,action,start_after)
        local observed=tonumber(ctx and ctx.time_scale27)
        local fallback=positive18(observed) and math.max(.1,observed) or 1
        if not ctx or type(action)~='table' then return fallback end
        local samples=ctx.action_scales18
        local timing=ctx.timing_handler18
        if not timing then return samples and samples[action] or fallback end
        local stats=timing.stats
        if start_after and timing.changes and start_after>(ctx.speed_remaining18 or 0) then
            local attack_speed,melee_attack_speed=stats.attack_speed,stats.melee_attack_speed
            local expired_count=0
            for index,change in ipairs(timing.changes) do
                if start_after<=change.at+.000001 then break end
                if change.stat=='attack_speed' then
                    attack_speed=attack_speed-change.delta
                else
                    melee_attack_speed=melee_attack_speed-change.delta
                end
                expired_count=index
            end
            if expired_count>0 then
                local expired=ctx.expired_scales18
                if not expired then expired={};ctx.expired_scales18=expired end
                samples=expired[expired_count]
                if not samples then samples={};expired[expired_count]=samples end
                stats=timing.changed_stats
                stats.attack_speed=attack_speed
                stats.melee_attack_speed=melee_attack_speed
            end
        end
        if samples and samples[action] then return samples[action] end
        if not samples then samples={};ctx.action_scales18=samples end
        local ok,value=pcall(projected_scale18,timing,action,stats)
        local scale=ok and positive18(value) and value or fallback
        samples[action]=scale
        return scale
    end

    function mod._sms.edge_time(edge, target, ctx, elapsed)
        -- Chain/damage windows use native action seconds. Threat deadlines and
        -- the accumulated planner horizon use real seconds, as ActionHandler
        -- and ActionSweep divide these windows by the live time_scale.
        local root=(tonumber(elapsed) or 0)<=.0001 and ctx and ctx.root_native_running18~=false
            and edge and edge.source_action==ctx.root_action
        local actions=ctx and ctx.weapon_template and ctx.weapon_template.actions
        local source=actions and edge and actions[edge.source_action]
        local scale=root and mod._sms.action_time_scale18(ctx,nil) or mod._sms.action_time_scale18(ctx,source)
        local impact_scale=mod._sms.action_time_scale18(ctx,target)
        local prep = math.max(0, tonumber(edge and edge.prep_time) or 0)
        if root then
            prep = math.max(0, prep - math.max(0, tonumber(ctx.root_elapsed) or 0))
        end
        local hit = target and tonumber(target.damage_window_start) or nil
        if hit then return math.max(CFG.SMART_MELEE_SOLVER_MIN_STEP,prep/scale+hit/impact_scale) end
        local total = target and tonumber(target.total_time) or nil
        if total and total < math.huge then
            return math.max(CFG.SMART_MELEE_SOLVER_MIN_STEP,prep/scale+math.min(.55,total*.30)/impact_scale)
        end
        return math.max(CFG.SMART_MELEE_SOLVER_MIN_STEP,prep/scale+.18/impact_scale)
    end

    function mod._sms.add_edge(out, seen, edge)
        if not edge or type(edge.action_name) ~= "string" then return end
        -- Two native keys may reach the same attack through different
        -- special/normal lanes. They are NOT interchangeable commands.
        -- Native arrays can contain several links to the SAME action with
        -- different state requirements, conditions or chain windows. They are
        -- distinct legal options: collapsing them by action name loses the only
        -- valid transition on some combo/stance variants. Table identity is
        -- stable for the lifetime of this source action graph.
        local key = table.concat({tostring(edge.kind),edge.action_name,
            tostring(edge.chain_key or ''),tostring(edge.start_action or ''),
            tostring(edge.start_chain_key or ''),tostring(edge._sms_special_lane == true),
            tostring(edge.start_entry or ''),tostring(edge.entry or '')},'|')
        if seen[key] then return end
        seen[key] = true
        out[#out + 1] = edge
    end

    -- Native ActionHandler resolves per-input chain_time from the *physical*
    -- key, not from a generic attack kind. The default melee parser sends
    -- light_attack as action_one_hold=false and powered-light as
    -- weapon_extra_hold=false, NOT *_release=true. This source-based mapping
    -- affects PREP estimates only; runtime parser and Handler still decide.
    local chain_raw146={start_attack='action_one_hold',light_attack='action_one_hold',
        heavy_attack='action_one_hold',start_attack_special='weapon_extra_hold',
        light_attack_special='weapon_extra_hold',heavy_attack_special='weapon_extra_hold',
        special_action='weapon_extra_pressed',special_action_hold='weapon_extra_hold',
        push='action_one_pressed',push_follow_up='action_one_hold',block='action_two_hold'}
    local function native_prep146(entry,key)
        if type(entry)~='table' then return nil end
        local value=entry.chain_time
        if type(value)=='table' then
            local used=chain_raw146[key]
            value=used and value[used] or nil
            if value==nil then value=entry.chain_time.default end
        end
        value=tonumber(value)
        if not value or value~=value or value==math.huge or value==-math.huge then return nil end
        return math.max(0,value)
    end

    function mod._sms.combo_edge_time18(edge,action,ctx,state)
        local timing=ctx.timing_handler18
        if not timing or not timing.changes or not edge.entry then return end
        local actions=ctx.weapon_template and ctx.weapon_template.actions
        local source=actions and actions[edge.source_action]
        local impact=action and action.damage_window_start
        if not source or type(impact)~='number' or impact~=impact or impact<0 or impact==math.huge then return end
        local root=#state.path==0 and edge.source_action==ctx.root_action and ctx.root_native_running18~=false
        local source_scale=root and mod._sms.action_time_scale18(ctx,nil)
            or state.action_scale18 or mod._sms.action_time_scale18(ctx,source)
        local source_start=root and -(ctx.root_elapsed or 0)/source_scale or state.elapsed-state.prev_hit_delay
        local ready=math.max(0,tonumber(edge.prep_time) or 0)
        local hold=math.max(0,tonumber(edge._sms_charge_hold) or 0)
        local start
        if edge.start_action then
            local windup=actions[edge.start_action]
            local chain=native_prep146(edge.entry,edge.chain_key)
            if not windup or not chain then return end
            local request=math.max(state.elapsed,source_start+math.max(0,ready-chain)/source_scale)
            local windup_scale=mod._sms.action_time_scale18(ctx,windup,request)
            start=request+math.max(chain,hold)/windup_scale
        else
            if hold>0 and source.kind~='windup' and source.kind~='block_windup'
                and source.kind~='charge' and source.kind~='windup_heavy' then return end
            start=math.max(state.elapsed,source_start+math.max(ready,hold)/source_scale)
        end
        local scale=mod._sms.action_time_scale18(ctx,action,start)
        return math.max(CFG.SMART_MELEE_SOLVER_MIN_STEP,start-state.elapsed+impact/scale),scale
    end
    -- NEXT21: native tables can mutate within the same frame/action generation.
    -- A generation-only shortcut is therefore not proof that cached topology
    -- is live. Capture only dependencies actually read by decision_edges.
    -- Triples (table,key,value) have an explicit count because value may be nil;
    -- false is a private length sentinel, never a native chain key. Build-time
    -- deduplication keeps repeated root/nested table references out of the hot
    -- loop. Validation allocates nothing and never serializes the source graph.
    local graph_direct_keys_next21={
        'special_action','special_action_hold','special_action_release',
        'push','push_follow_up','block'
    }
    local graph_start_keys_next21={'start_attack','start_attack_special'}
    local graph_attack_keys_next21={
        'light_attack','heavy_attack','light_attack_special','heavy_attack_special'
    }
    local current_actions = {}
    local function capture_graph_next21(actions,name)
        local root=type(actions)=='table' and actions[name]
        if type(root)~='table' then return nil end
        local witness={count=0}
        local seen={}
        local function watch(owner,key)
            if type(owner)~='table' then return end
            local keys=seen[owner]
            if not keys then keys={};seen[owner]=keys end
            if keys[key] then return end
            keys[key]=true
            local n=witness.count
            -- The cache value must not strongly retain its weak action-table
            -- key on LuaJIT. Supply the currently equipped graph at read time.
            witness[n+1]=owner==actions and current_actions or owner
            witness[n+2]=key
            witness[n+3]=key==false and #owner or owner[key]
            witness.count=n+3
        end
        local function entry(value,key)
            if type(value)~='table' then return end
            watch(value,'action_name')
            -- Target existence participates in edge eligibility. Remember a
            -- nil target as well, so a later addition invalidates an empty edge.
            if type(value.action_name)=='string' then watch(actions,value.action_name) end
            watch(value,'chain_time')
            local timing=value.chain_time
            if type(timing)=='table' then
                watch(timing,'default')
                local raw=chain_raw146[key]
                if raw then watch(timing,raw) end
            end
        end
        local function link(owner,key)
            watch(owner,'allowed_chain_actions')
            local links=owner.allowed_chain_actions
            if type(links)~='table' then return nil end
            watch(links,key)
            local value=links[key]
            if type(value)~='table' then return value end
            watch(value,'action_name')
            if type(value.action_name)=='string' then
                entry(value,key)
            else
                watch(value,false)
                for i=1,#value do watch(value,i);entry(value[i],key) end
            end
            return value
        end
        watch(actions,name)
        watch(root,'kind')
        watch(root,'damage_window_end')
        watch(CFG,'SMART_MELEE_SOLVER_RESET_COST')
        local windup=root.kind=='windup' or root.kind=='block_windup'
        if windup then
            for i=1,#graph_attack_keys_next21 do link(root,graph_attack_keys_next21[i]) end
        else
            for i=1,#graph_start_keys_next21 do
                local value=link(root,graph_start_keys_next21[i])
                if type(value)=='table' then
                    local single=type(value.action_name)=='string'
                    for j=1,(single and 1 or #value) do
                        local e=single and value or value[j]
                        local nested=type(e)=='table' and actions[e.action_name]
                        if type(nested)=='table' then
                            for k=1,#graph_attack_keys_next21 do link(nested,graph_attack_keys_next21[k]) end
                        end
                    end
                end
            end
        end
        for i=1,#graph_direct_keys_next21 do link(root,graph_direct_keys_next21[i]) end
        return witness
    end
    local function graph_live_next21(witness,actions)
        if not witness then return false end
        for i=1,witness.count,3 do
            local owner,key=witness[i],witness[i+1]
            if owner==current_actions then owner=actions end
            local value=key==false and #owner or owner[key]
            if value~=witness[i+2] then return false end
        end
        return true
    end
    local graph_cache=setmetatable({}, {__mode='k'})
    mod._sms.moveset_component_cache=setmetatable({}, {__mode='k'})
    function mod._sms.invalidate_native_graph146(actions)
        if type(actions) ~= 'table' then return end
        graph_cache[actions] = nil
        if mod._sms.moveset_component_cache then
            mod._sms.moveset_component_cache[actions] = nil
        end
    end
    function mod._sms.decision_edges(actions, action_name)
        local cache=actions and graph_cache[actions]
        local remembered=cache and cache[action_name]
        local source=actions and actions[action_name]
        if remembered and graph_live_next21(remembered.source_watch,actions) then
            local copy={}
            for i,e in ipairs(remembered.edges) do
                local edge={}
                for k,v in pairs(e) do edge[k]=v end
                copy[i]=edge
            end
            return copy
        end
        if remembered and mod._sms.moveset_component_cache then
            mod._sms.moveset_component_cache[actions]=nil
        end
        local out, seen = {}, {}
        local settings = actions and action_name and actions[action_name] or nil
        if type(settings) ~= "table" then return out end

        local function direct(chain_key, kind, opts)
            local entries = mod._sms.chain_entries(settings, chain_key)
            for i = 1, #entries do
                local e = entries[i]
                if actions[e.action_name] then
                    local edge = {
                        kind = kind, chain_key = chain_key, action_name = e.action_name,
                        source_action = action_name, prep_time = native_prep146(e,chain_key) or 0, entry = e,
                    }
                    if opts then for k, v in pairs(opts) do edge[k] = v end end
                    mod._sms.add_edge(out, seen, edge)
                end
            end
        end

        local function add_attack_start(start_key, attack_keys, opts)
            local starts = mod._sms.chain_entries(settings, start_key)
            for i = 1, #starts do
                local se = starts[i]
                local windup = actions[se.action_name]
                if type(windup) == "table" then
                    for j = 1, #attack_keys do
                        local chain_key, kind = attack_keys[j][1], attack_keys[j][2]
                        local nexts = mod._sms.chain_entries(windup, chain_key)
                        for k = 1, #nexts do
                            local ne = nexts[k]
                            if actions[ne.action_name] then
                                local edge = {
                                    kind = kind, chain_key = chain_key, action_name = ne.action_name,
                                    source_action = action_name, start_action = se.action_name, start_chain_key = start_key,
                                    prep_time = (native_prep146(se,start_key) or 0) + (native_prep146(ne,chain_key) or 0),
                                    entry = ne, start_entry = se,
                                }
                                if opts then for ok, ov in pairs(opts) do edge[ok] = ov end end
                                mod._sms.add_edge(out, seen, edge)
                            end
                        end
                    end
                end
            end
        end

        -- Ogryn shields use native block_windup for offensive L/H charging.
        -- It has the same light/heavy chain keys; treating it as a finished action
        -- discards legal continuations even though ActionHandler accepts them.
        if settings.kind == "windup" or settings.kind == "block_windup" then
            direct("light_attack", "light")
            direct("heavy_attack", "heavy")
            direct("light_attack_special", "light", {
                _sms_special_lane = true, _sms_forces_special_active = true, input_lane = "weapon_extra",
            })
            direct("heavy_attack_special", "heavy", {
                _sms_special_lane = true, _sms_forces_special_active = true, input_lane = "weapon_extra",
            })
        else
            add_attack_start("start_attack", { {"light_attack", "light"}, {"heavy_attack", "heavy"} })
            -- powersword_p3_m1: this is a complete powered L/H lane, not a setup action.
            add_attack_start("start_attack_special",
                { {"light_attack_special", "light"}, {"heavy_attack_special", "heavy"} },
                { _sms_special_lane = true, _sms_forces_special_active = true, input_lane = "weapon_extra" })
        end

        direct("special_action", "special")
        direct("special_action_hold", "special_hold")
        -- Shield-maul and Slabshield have an explicit native SPECIAL release.
        -- Catalog this key but never score it as an offensive special attack.
        direct("special_action_release", "special_release")
        direct("push", "push")
        direct("push_follow_up", "push_follow_up")

        if settings.kind ~= "block" then
            local blocks = mod._sms.chain_entries(settings, "block")
            for i = 1, #blocks do
                local e = blocks[i]
                if actions[e.action_name] then
                    mod._sms.add_edge(out, seen, {
                        kind = "reset", chain_key = "block", action_name = e.action_name,
                        prep_time = (native_prep146(e,"block") or 0) + CFG.SMART_MELEE_SOLVER_RESET_COST, entry = e,
                    })
                end
            end
        end
        for i = 1, #out do
            local edge=out[i]
            edge.source_action=action_name
            local link=edge.start_entry or edge.entry
            local native=native_prep146(link,edge.start_entry and edge.start_chain_key or edge.chain_key)
            local finish=tonumber(settings.damage_window_end)
            if settings.kind=='sweep' and native and finish and native<finish
                and (edge.kind=='light' or edge.kind=='heavy' or edge.kind=='push_follow_up') then
                edge.prep_time=edge.prep_time+finish-native
                edge._sms_window_floor=finish
            end
        end
        if not cache then cache={};graph_cache[actions]=cache end
        local topology={}
        for i,e in ipairs(out) do
            local edge={}
            for k,v in pairs(e) do edge[k]=v end
            topology[i]=edge
        end
        cache[action_name]={settings=settings,links=settings.allowed_chain_actions,
            source_watch=capture_graph_next21(actions,action_name),edges=topology}
        return out
    end

    -- NEXT3 hot path: only frontier/moveset READERS may observe cached edges
    -- directly. The public decision_edges still returns fresh mutable copies
    -- because the planner annotates edges with charge and context. This view
    -- must never escape to mutating planners or survive graph invalidation.
    function mod._sms.decision_edges_readonly146(actions,action_name)
        local cache=type(actions)=='table' and graph_cache[actions] or nil
        local source=cache and actions[action_name] or nil
        local entry=cache and cache[action_name] or nil
        if entry and graph_live_next21(entry.source_watch,actions) then
            return entry.edges
        end
        local built=mod._sms.decision_edges(actions,action_name)
        cache=type(actions)=='table' and graph_cache[actions] or nil
        entry=cache and cache[action_name] or nil
        -- decision_edges just rebuilt/validated this entry in the same Lua call.
        -- Do not scan the same witness twice after a cache miss.
        if entry then return entry.edges end
        return built
    end

    function mod._sms.frontier_snapshot(actions, action_name, special_active, ctx)
        local snap = {
            value = -math.huge, attack = 0, effective_attack = 0, useful_damage = 0, hits = nil, aoe = 0,
            control = 0, armor = 0, reach = 0, hit_delay = math.huge, action_name = nil,
        }
        local edges = mod._sms.decision_edges_readonly146(actions, action_name)
        for i = 1, #edges do
            local edge = edges[i]
            if (edge.kind == "light" or edge.kind == "heavy" or edge.kind == "push_follow_up")
                and (edge._sms_special_lane ~= true or special_active == true) then
                local action = actions[edge.action_name]
                local utility, features, dmg = mod._sms.attack_utility(action, special_active == true, ctx)
                if features and features.direct then
                    dmg = dmg or mod._sms.damage_snapshot(features, ctx, action, special_active == true)
                    local aoe = math.max(tonumber(features.aoe) or 0,
                        (tonumber(features.cleave_attack) or 0) + (tonumber(features.cleave_impact) or 0))
                    local control = (tonumber(features.impact) or 0) + (tonumber(features.stagger) or 0) * 2
                        + (tonumber(features.chain_impact) or 0)
                    if utility > snap.value then
                        snap.value = utility
                        snap.action_name = edge.action_name
                    end
                    snap.useful_damage = math.max(snap.useful_damage, tonumber(dmg.useful) or 0)
                    if dmg.hits ~= nil and (snap.hits == nil or dmg.hits < snap.hits) then snap.hits = dmg.hits end
                    -- Keep `attack` in the same raw units returned by v4.5.27 frontier_value so the
                    -- existing Combat Blade direct-special guard receives unchanged attack semantics.
                    snap.attack = math.max(snap.attack, tonumber(features.attack) or 0)
                    snap.effective_attack = math.max(snap.effective_attack, tonumber(dmg.raw) or 0)
                    snap.aoe = math.max(snap.aoe, aoe)
                    snap.control = math.max(snap.control, control)
                    snap.armor = math.max(snap.armor, tonumber(features.armor) or 0)
                    snap.reach = math.max(snap.reach, tonumber(features.reach) or 0)
                    snap.hit_delay = math.min(snap.hit_delay, tonumber(features.hit_delay) or math.huge)
                end
            end
        end
        return snap
    end

    function mod._sms.frontier_value(actions, action_name, special_active, ctx)
        local s = mod._sms.frontier_snapshot(actions, action_name, special_active, ctx)
        return s.value, s.attack, s.aoe
    end

    -- Walk the entire NORMAL L/H combo component instead of looking only one edge ahead.
    -- The one-edge v4.5.28 signature changed on every L1/L2/L3 and therefore described combo phase,
    -- not Transonic stance. Special/reset/push edges are intentionally excluded so the traversal
    -- cannot cross the stance switch itself or a defensive detour.
    function mod._sms.normal_moveset_entries(actions, action_name)
        if type(actions) ~= "table" or type(action_name) ~= "string" or type(actions[action_name])~='table' then
            return {}
        end
        local max_nodes = math.max(8, tonumber(CFG.SMART_MELEE_SOLVER_MOVESET_MAX_NODES) or 40)
        local root_cache = mod._sms.moveset_component_cache[actions]
        local cached = root_cache and root_cache[action_name]
        if cached and cached.max_nodes==max_nodes
            and type(cached.witnesses_next21)=='table' then
            local live=true
            -- Every visited component node can change a later continuation;
            -- checking only the root's links loses downstream combo mutations.
            for i=1,#cached.witnesses_next21 do
                if not graph_live_next21(cached.witnesses_next21[i],actions) then live=false;break end
            end
            if live then return cached.entries end
            mod._sms.moveset_component_cache[actions]=nil
        end
        local queue = { { name = action_name, depth = 0 } }
        local qi = 1
        local visited = {}
        local out, seen_attack = {}, {}
        local witnesses={}
        local expanded = 0

        while qi <= #queue and expanded < max_nodes do
            local item = queue[qi]
            qi = qi + 1
            local node = item.name
            if not visited[node] and actions[node] then
                visited[node] = true
                expanded = expanded + 1
                local edges = mod._sms.decision_edges_readonly146(actions, node)
                local record=graph_cache[actions] and graph_cache[actions][node]
                if record and record.source_watch then witnesses[#witnesses+1]=record.source_watch end
                for i = 1, #edges do
                    local edge = edges[i]
                    if (edge.kind == "light" or edge.kind == "heavy") and edge._sms_special_lane ~= true
                        and actions[edge.action_name] then
                        local key = tostring(edge.kind) .. ":" .. tostring(edge.action_name)
                        if not seen_attack[key] then
                            seen_attack[key] = true
                            out[#out + 1] = {
                                kind = edge.kind, action_name = edge.action_name, depth = (item.depth or 0) + 1,
                            }
                        end
                        if not visited[edge.action_name] and #queue < max_nodes * 2 then
                            queue[#queue + 1] = { name = edge.action_name, depth = (item.depth or 0) + 1 }
                        end
                    end
                end
            end
        end
        table.sort(out, function(a, b)
            local ak = tostring(a.kind) .. ":" .. tostring(a.action_name)
            local bk = tostring(b.kind) .. ":" .. tostring(b.action_name)
            return ak < bk
        end)
        -- A downstream edge rebuild may clear the component map during BFS.
        -- Store in the current map, never an orphaned pre-rebuild table.
        root_cache=mod._sms.moveset_component_cache[actions]
        if not root_cache then root_cache={};mod._sms.moveset_component_cache[actions]=root_cache end
        root_cache[action_name] = {entries=out,
            witnesses_next21=witnesses,max_nodes=max_nodes}
        return out
    end

    function mod._sms.moveset_signature(actions, action_name)
        local entries = mod._sms.normal_moveset_entries(actions, action_name)
        local names = {}
        for i = 1, #entries do
            names[#names + 1] = tostring(entries[i].kind) .. ":" .. tostring(entries[i].action_name)
        end
        if #names == 0 then return tostring(action_name or "-"), 0, entries end
        return table.concat(names, ","), #names, entries
    end

    -- During block/special/wield transitions the current node can temporarily expose no normal L/H.
    -- Keep the last proven full combo component for that weapon template instead of inventing a
    -- stance change from a transient node.
    function mod._sms.runtime_moveset_signature(ws)
        local actions = ws and ws.template and ws.template.actions or {}
        local template_name = tostring(ws and (ws.template_name or (ws.template and (ws.template.name or ws.template.weapon_template))) or "")
        -- A powered toggle can replace individual native chain entries without
        -- replacing the actions/allowed_chain_actions tables. Never replay a
        -- cached old stance after a new weapon action or observed active toggle.
        local action_name = ws and ws.action_name or nil
        local action_start = ws and ws.action_start_t or nil
        local powered = ws and ws.slot_component and ws.slot_component.special_active == true or false
        local prior = mod._smart_melee_graph_probe146
        if not prior or prior.actions ~= actions or prior.name ~= action_name
            or prior.start ~= action_start or prior.powered ~= powered then
            -- NEXT22: time/name changes select a per-root cache; they do not
            -- change topology. Every read still validates all source fields.
            -- Keep equipment/powered and explicit-owner resets conservative.
            if not prior or prior.actions~=actions or prior.powered~=powered then
                if prior and prior.actions~=actions then mod._sms.invalidate_native_graph146(prior.actions) end
                mod._sms.invalidate_native_graph146(actions)
            end
            mod._smart_melee_graph_probe146 = {
                actions=actions,name=action_name,start=action_start,powered=powered,
            }
        end
        local sig, count, entries = mod._sms.moveset_signature(actions, action_name)
        if count > 0 then
            mod._smart_melee_moveset_cache[template_name] = { sig = sig, count = count, entries = entries, actions = actions, source_action_next21=action_name }
            return sig, count, entries
        end
        local cached = mod._smart_melee_moveset_cache[template_name]
        -- A new equipment/stance template must not inherit a moveset
        -- signature from a DIFFERENT action graph with the same displayed id.
        if cached and cached.actions==actions and type(cached.source_action_next21)=='string' then
            local old_root=cached.source_action_next21
            local fresh_sig,fresh_count,fresh_entries=mod._sms.moveset_signature(actions,old_root)
            if fresh_count>0 then
                cached.sig,cached.count,cached.entries=fresh_sig,fresh_count,fresh_entries
                return fresh_sig,fresh_count,fresh_entries
            end
            -- The original normal component disappeared. A transient block
            -- cannot keep attacks that no longer exist in this native graph.
            mod._smart_melee_moveset_cache[template_name]=nil
        end
        return sig, count, entries
    end

    -- Aggregate the best useful frontier anywhere in the current normal combo component. This is
    -- used only for setup/stance evaluation; the real solver still executes the first legal edge.
    function mod._sms.entries_frontier_snapshot(actions, entries, special_active, ctx)
        local snap = {
            value = -math.huge, attack = 0, effective_attack = 0, useful_damage = 0, hits = nil, aoe = 0,
            control = 0, armor = 0, reach = 0, hit_delay = math.huge, action_name = nil,
        }
        for i = 1, #(entries or {}) do
            local item = entries[i]
            local action = actions[item.action_name]
            local utility, features, dmg = mod._sms.attack_utility(action, special_active == true, ctx)
            if features and features.direct then
                local depth_penalty = math.max(0, (tonumber(item.depth) or 1) - 1) * 0.10
                local value = utility - depth_penalty
                local aoe = math.max(tonumber(features.aoe) or 0,
                    (tonumber(features.cleave_attack) or 0) + (tonumber(features.cleave_impact) or 0))
                local control = (tonumber(features.impact) or 0) + (tonumber(features.stagger) or 0) * 2
                    + (tonumber(features.chain_impact) or 0)
                if value > snap.value then
                    snap.value = value
                    snap.action_name = item.action_name
                end
                snap.useful_damage = math.max(snap.useful_damage, tonumber(dmg and dmg.useful) or 0)
                if dmg and dmg.hits ~= nil and (snap.hits == nil or dmg.hits < snap.hits) then snap.hits = dmg.hits end
                snap.attack = math.max(snap.attack, tonumber(features.attack) or 0)
                snap.effective_attack = math.max(snap.effective_attack, tonumber(dmg and dmg.raw) or tonumber(features.attack) or 0)
                snap.aoe = math.max(snap.aoe, aoe)
                snap.control = math.max(snap.control, control)
                snap.armor = math.max(snap.armor, tonumber(features.armor) or 0)
                snap.reach = math.max(snap.reach, tonumber(features.reach) or 0)
                local combo_delay = math.max(0, (tonumber(item.depth) or 1) - 1) * 0.10
                snap.hit_delay = math.min(snap.hit_delay, (tonumber(features.hit_delay) or math.huge) + combo_delay)
            end
        end
        return snap
    end

    function mod._sms.reachable_frontier_snapshot(actions, action_name, special_active, ctx)
        local cache = ctx and ctx.frontier_cache or nil
        local key = tostring(action_name) .. "|" .. tostring(special_active == true)
        -- Validate the component before consulting a context-local value cache.
        -- A stable action-name string is not a graph version or a weapon ID.
        local entries = mod._sms.normal_moveset_entries(actions, action_name)
        local prior=cache and cache[key]
        if prior and prior._sms_graph_actions_next21==actions
            and prior._sms_graph_entries_next21==entries then return prior end
        local snap
        if #entries == 0 then
            snap = mod._sms.frontier_snapshot(actions, action_name, special_active, ctx)
        else
            snap = mod._sms.entries_frontier_snapshot(actions, entries, special_active, ctx)
        end
        if cache then
            snap._sms_graph_actions_next21=actions
            snap._sms_graph_entries_next21=entries
            cache[key] = snap
        end
        return snap
    end

end
