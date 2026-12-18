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
    function mod._sms.action_time_scale18(ctx,action,start_after,strict25)
        local observed=tonumber(ctx and ctx.time_scale27)
        local fallback=positive18(observed) and math.max(.1,observed) or 1
        if not ctx or type(action)~='table' then return not strict25 and fallback or nil end
        local samples=ctx.action_scales18
        local timing=ctx.timing_handler18
        if not timing then return not strict25 and (samples and samples[action] or fallback) or nil end
        local stats=timing.stats
        if type(stats)~='table' then return not strict25 and fallback or nil end
        if start_after and timing.changes and start_after>(ctx.speed_remaining18 or 0) then
            local attack_speed,melee_attack_speed=stats.attack_speed,stats.melee_attack_speed
            local expired_count=0
            for index,change in ipairs(timing.changes) do
                if start_after<=change.at+.000001 then break end
                if change.stat=='attack_speed' then
                    if type(attack_speed)~='number' then return not strict25 and fallback or nil end
                    attack_speed=attack_speed-change.delta
                else
                    if type(melee_attack_speed)~='number' then return not strict25 and fallback or nil end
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
                if type(stats)~='table' then return not strict25 and fallback or nil end
                stats.attack_speed=attack_speed
                stats.melee_attack_speed=melee_attack_speed
            end
        end
        if samples and samples[action] and (not strict25 or samples._exact25 and samples._exact25[action]) then
            return samples[action]
        end
        if not samples then samples={};ctx.action_scales18=samples end
        if strict25 and ctx._planner_budget45 and ctx._planner_budget45.stop() then return nil end
        local ok,value=pcall(projected_scale18,timing,action,stats)
        local exact=ok and positive18(value)
        if strict25 and not exact then return nil end
        local scale=exact and value or fallback
        samples[action]=scale
        if exact then samples._exact25=samples._exact25 or {};samples._exact25[action]=true end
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
        local prep = math.max(0, tonumber(edge and edge.prep_time) or 0)
        if root then
            prep = math.max(0, prep - math.max(0, tonumber(ctx.root_elapsed) or 0))
        end
        local ready=prep/scale
        local impact_scale=mod._sms.action_time_scale18(ctx,target,(elapsed or 0)+ready)
        local off=edge and (edge._sms_special_behavior=='deactivation'
            or edge._sms_special_behavior=='mode_toggle' and ctx.runtime_special_active)
        local delay=mod._sms.event_delay142(target,impact_scale,off)
        if delay then return math.max(CFG.SMART_MELEE_SOLVER_MIN_STEP,ready+delay) end
        if target and target.kind=='sweep' then return math.huge end
        local total = target and tonumber(target.total_time) or nil
        -- Generic reset releases guard before the next ordinary attack. Native
        -- ActionHandler._update_stop_input measures minimum_hold_time in fixed
        -- clock seconds, not action-scaled seconds. This is a lower bound only;
        -- native chain push/parry routes do not necessarily use stop_input.
        local hold=target and tonumber(target.minimum_hold_time)
        if edge and edge.kind=='reset' and target and target.kind=='block'
            and target.stop_input=='block_release' and hold and hold==hold
            and hold>=0 and hold<math.huge then
            local entry=math.max(0,(tonumber(edge.prep_time) or 0)-CFG.SMART_MELEE_SOLVER_RESET_COST)
            if root then entry=math.max(0,entry-math.max(0,tonumber(ctx.root_elapsed) or 0)) end
            return math.max(CFG.SMART_MELEE_SOLVER_MIN_STEP,entry/scale+hold)
        end
        if not total or total~=total or total<0 or total==math.huge then return math.huge end
        return math.max(CFG.SMART_MELEE_SOLVER_MIN_STEP,ready+total/impact_scale)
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

    -- Only a projected, still-live source sweep with a source-qualified
    -- single native link can continue after a predicted sticky lock. Ordered
    -- multiple alternatives and dynamic callback state stay UNKNOWN here.
    function mod._sms.post_sticky_edge_time22(edge,action,ctx,state)
        if type(edge)~='table' or type(action)~='table' or type(ctx)~='table' or type(state)~='table' then return nil end
        if ctx.contact_slot24 or ctx.ordered_native27 then
            local step,scale,start,windup,contact,slot=mod._sms.contact_route_time25(edge,action,ctx,state)
            if step then return step,scale,windup or start,start,contact,slot end
            return nil
        end
        local actions=ctx.weapon_template and ctx.weapon_template.actions
        local source=actions and actions[edge.source_action]
        if not source or source.kind~='sweep' or edge.source_action~=state.node
            or not state.sticky_action_end22 or not state.sticky_action_start22
            or not state.action_scale18 or not edge.entry then return nil end
        local function request(link,key,owner,at,begin,scale,ending,parser_start)
            if not link or link.running_action_state_requirement or not owner.allowed_chain_actions then return nil end
            local dest=actions[link.action_name]
            if not dest or dest.action_condition_func or link.condition_func then return nil end
            local raw=chain_raw146[key]
            local parser=ctx.weapon_template.action_inputs and ctx.weapon_template.action_inputs[key]
            local seq=parser and parser.input_sequence
            local first=seq and seq[1]
            -- Only source-static simple sequences. No hypothetical setting
            -- branch, modifier state or unknown multi-step parser receipt.
            if not first or first.setting or first.input_setting or first.inputs or first.hold_input or first.input~=raw
                or (first.value~=true and first.value~=false) or #seq>2 then return nil end
            if #seq==2 and (seq[2].input~=raw or seq[2].auto_complete~=true or seq[2].value~=false) then return nil end
            local hold=tonumber(first.duration) or 0
            if hold<0 or hold~=hold or hold==math.huge then return nil end
            at=math.max(at,(parser_start or at)+hold)
            local entries=mod._sms.chain_entries(owner,key)
            if #entries~=1 or entries[1]~=link or not raw then return nil end
            local function window(value)
                if type(value)=='table' then value=value[raw] or value.default end
                if type(value)=='number' and value==value and value>=0 and value<math.huge then return value/scale end
            end
            local low,upper=window(link.chain_time),window(link.chain_until)
            if link.chain_time~=nil and not low then return nil end
            if link.chain_until~=nil and not upper then return nil end
            local elapsed=math.max(0,at-begin)
            -- Exact native inclusive OR semantics; an early chain_until
            -- interval and a later chain_time interval may be disjoint.
            if low and elapsed<low and not (upper and elapsed<=upper) then at=begin+low end
            if at>=ending then return nil end
            return at
        end
        local begin=state.sticky_action_start22
        local scale=state.action_scale18
        -- Lockless sticky may be interrupted at the next source-qualified
        -- input boundary. A locked route may only start after retirement.
        local at=math.max(state.elapsed,state.sticky_lock_until22 or state.elapsed)
        if not state.sticky_pending23 then
            at=math.max(at,begin+math.max(0,tonumber(source.damage_window_end) or 0)/scale)
        end
        local start=request(edge.start_entry or edge.entry,edge.start_entry and edge.start_chain_key or edge.chain_key,
            source,at,begin,scale,state.sticky_action_end22)
        if not start then return nil end
        local interrupt_at=start
        local hold=math.max(0,tonumber(edge._sms_charge_hold) or 0)
        if edge.start_action then
            local windup=actions[edge.start_action]
            local ws=windup and mod._sms.action_time_scale18(ctx,windup,start,ctx.contact_slot24~=nil)
            local total=windup and tonumber(windup.total_time)
            if not positive18(ws) or not positive18(total) then return nil end
            start=request(edge.entry,edge.chain_key,windup,start+hold/ws,start,ws,start+total/ws,start)
            if not start then return nil end
        elseif hold>0 then return nil end
        local impact=tonumber(action and action.damage_window_start)
        if not impact or impact<0 or impact==math.huge then return nil end
        local action_scale=mod._sms.action_time_scale18(ctx,action,start,ctx.contact_slot24~=nil)
        if not action_scale then return nil end
        if ctx.contact_slot24 then
            if not ctx.fixed_identity25 then return nil end
            local dt=ctx.fixed_step27
            -- Do not round a previously validated request into an unverified
            -- chain_until interval; non-lattice routes remain unknown here.
            local exact_interrupt=mod._sms.fixed_tick25(interrupt_at,dt,false)
            local exact_start=mod._sms.fixed_tick25(start,dt,false)
            if not exact_interrupt or not exact_start or math.abs(exact_interrupt-interrupt_at)>1e-7
                or math.abs(exact_start-start)>1e-7 then return nil end
            local contact=mod._sms.contact_window25(action,exact_start,action_scale,ctx)
            if not contact then return nil end
            return math.max(CFG.SMART_MELEE_SOLVER_MIN_STEP,contact-state.elapsed),action_scale,exact_interrupt,exact_start,contact
        end
        return math.max(CFG.SMART_MELEE_SOLVER_MIN_STEP,start-state.elapsed+impact/action_scale),action_scale,interrupt_at,start
    end
    -- Source-qualified scalar timeline for the contact-slot model. No
    -- arbitrary action condition callbacks against hypothetical components.
    -- Unresolved ordered siblings are deliberately left to DEV24.
    -- DEV24 first increment: exact scalar predicates from the pinned
    -- selected Chainaxe/Folding Shovel templates. Unknown earlier sibling
    -- conditions cannot be skipped; actual live admission is unchanged.
    local projected_slot_predicates26={
        chainaxe_p1_m1={action_melee_start_left_special=true},
        ogryn_club_p1_m2={action_melee_start_left_special=true,action_left_light_special=true,
            action_left_heavy_special=true,action_melee_start_right=false,action_melee_start_right_2=false},
        ogryn_club_p1_m3={action_melee_start_left_special=true,action_left_light_special=true,
            action_left_heavy_special=true,action_melee_start_right=false},
        combataxe_p3_m2={action_melee_start_left_special=true,action_left_down_light_special=true,
            action_left_heavy_special=true},
        combataxe_p3_m3={action_melee_start_left_special=true,action_left_down_light_special=true,
            action_left_heavy_special=true},
    }
    -- Crowbar generates separate 550/600-power actions after each stance
    -- change. Their copied native guards read the same slot flag. The
    -- unguarded sibling wins only if the earlier guarded entry is false.
    local crowbar143={action_pushfollow_special=true}
    for _,root in ipairs({'action_melee_start_left','action_melee_start_right',
        'action_light_1','action_heavy_1','action_light_2','action_heavy_2'}) do
        crowbar143[root..'_special']=true
        crowbar143[root..'_special_from_activate']=true
    end
    projected_slot_predicates26.crowbar_p1_m1=crowbar143
    local force_intervals27={forcesword_p1_m1=.6,forcesword_p1_m2=.6,forcesword_p1_m3=.575}
    local slide_marks27={forcesword_p1_m1=true,ogryn_pickaxe_2h_p1_m1=true,
        ogryn_pickaxe_2h_p1_m2=true,ogryn_pickaxe_2h_p1_m3=true,ogryn_powermaul_p1_m1=true}
    function mod._sms.ordered_mark27(name)
        return projected_slot_predicates26[name]~=nil or force_intervals27[name]~=nil
            or slide_marks27[name]==true or name=='thunderhammer_2h_p1_m1' or name=='thunderhammer_2h_p1_m2'
    end
    function mod._sms.force_interval27(name) return force_intervals27[name] end
    local function projected_condition27(ctx,name,dest,slot,at)
        if not dest then return nil end
        -- The selected native activate_special kind has no additional
        -- cooldown predicate when activation_cooldown is absent. Otherwise
        -- do not substitute fixed time for its native gameplay clock.
        if dest.kind=='activate_special' and dest.activation_cooldown~=nil then return nil end
        -- No projected stamina, target-finder or other mutable kind predicate.
        if ctx.ordered_native27 and dest.kind~='sweep' and dest.kind~='windup'
            and dest.kind~='block_windup' and dest.kind~='block' and dest.kind~='activate_special'
            and dest.kind~='toggle_special' and dest.kind~='wield' then return nil end
        if not dest.action_condition_func then return true end
        local predicates=projected_slot_predicates26[ctx.template_name]
        local need=predicates and predicates[name]
        if need~=nil then
            if not slot or not slot.known then return nil end
            return slot.live==need
        end
        local interval=force_intervals27[ctx.template_name]
        if interval and name=='action_melee_start_left' then
            local last=slot and slot.last_sweep_start27
            if type(last)~="number" or type(at)~="number" then return nil end
            return last+interval<=at+1e-7
        end
        if slide_marks27[ctx.template_name] and name=='action_melee_start_slide' then
            -- Never project a future slide from the current locomotion sample.
            if at==0 then return ctx.current_slide27 end
            return nil
        end
        if ctx.template_name=='ogryn_powermaul_p1_m1' and
            (name=='action_weapon_special' or name=='action_weapon_special_right') then
            if not slot or slot.class~='impact_cooldown' or not slot.known
                or type(slot.balance)~="number" or type(slot.activation_debit)~="number" then return nil end
            return slot.balance>=slot.activation_debit
        end
        return nil
    end
    -- ActionBase returns nil for these selected running actions. Block's
    -- has_blocked state, charged action callbacks and unsupported conditions
    -- remain unknown for a hypothetical future request.
    local base_running27={sweep=true,windup=true,activate_special=true,toggle_special=true,wield=true}
    function mod._sms.projected_chain_first26(owner,key,link,expected,raw,elapsed,scale,ctx,slot,at)
        if type(owner)~='table' or type(ctx)~='table' or type(key)~='string' or type(expected)~='string'
            or type(raw)~='string' or type(elapsed)~='number' or elapsed~=elapsed or not positive18(scale) then return nil end
        local actions=ctx.weapon_template and ctx.weapon_template.actions
        local entries=mod._sms.chain_entries(owner,key)
        if type(actions)~='table' or #entries==0 then return nil end
        for i=1,#entries do
            local candidate=entries[i]
            local dest=actions[candidate.action_name]
            local function window(value)
                if type(value)=='table' then value=value[raw] or value.default end
                if type(value)=='number' and value>=0 and value<math.huge then return value/scale end
            end
            local lower,upper=window(candidate.chain_time),window(candidate.chain_until)
            if candidate.chain_time~=nil and not lower or candidate.chain_until~=nil and not upper then return nil end
            local valid=not lower or lower<=elapsed+1e-7 or upper and elapsed<=upper+1e-7
            if valid and candidate.running_action_state_requirement then
                if not base_running27[owner.kind] then return nil end
                valid=false -- known native nil state cannot satisfy a requirement
            end
            if valid then
                if not dest or candidate.condition_func then return nil end
                valid=projected_condition27(ctx,candidate.action_name,dest,slot,at)
                if valid==nil then return nil end
                -- Generic native availability and actual input are still
                -- checked by the existing live executor, not asserted here.
                if valid then return candidate==link and candidate.action_name==expected end
            end
        end
        return false
    end
    -- Projected idle is a different native resolver: exact start_input and
    -- action_priority, not an arbitrary wield-chain link. Equal priority or
    -- a higher unknown candidate cannot certify an alternative.
    function mod._sms.projected_idle_first27(ctx,key,expected,slot,at)
        if type(ctx)~='table' or type(expected)~='string' then return nil end
        local actions=ctx.weapon_template and ctx.weapon_template.actions
        if not actions or type(key)~='string' then return nil end
        local best,priority,uncertain,tie=nil,-math.huge,-math.huge,false
        for name,a in pairs(actions) do
            if type(a)=='table' and a.start_input==key then
                local p=a.action_priority or math.huge
                if type(p)~='number' or p~=p then return nil end
                local valid=projected_condition27(ctx,name,a,slot,at)
                if valid==nil then uncertain=math.max(uncertain,p)
                elseif valid then
                    if p>priority or not best then best,priority,tie=name,p,false
                    elseif p==priority then tie=true end
                end
            end
        end
        if uncertain>=priority or tie then return nil end
        return best==expected
    end
    function mod._sms.contact_route_time25(edge,action,ctx,state)
        if type(edge)~='table' or type(action)~='table' or type(ctx)~='table' or type(state)~='table'
            or type(state.path)~='table' or type(state.elapsed)~='number' or state.elapsed~=state.elapsed
            or state.elapsed==math.huge or state.elapsed<0 then return nil end
        local actions=ctx.weapon_template and ctx.weapon_template.actions
        local source=actions and actions[edge.source_action]
        local timing=mod._sms.action_timing
        local dt=ctx.fixed_step27
        if type(source)~='table' or type(timing)~='table' or type(timing.parser_raw)~='function'
            or type(timing.resolve_input_sequence21)~='function' or type(timing.native_admission146)~='function'
            or type(timing.fixed_time)~='function' or not ctx.fixed_identity25 or not positive18(dt)
            or not ctx.timing_handler18 or edge.source_action~=state.node then return nil end
        local pc=_local_player_ctx_raw()
        local root=#state.path==0 and edge.source_action==ctx.root_action and not state.projected_idle27
        local idle=root and ctx.root_native_running18==false
        local projected_idle=state.projected_idle27==true
        local begin=state.sticky_action_start22 or (root and (idle and 0 or ctx.root_exact_elapsed24 and -ctx.root_exact_elapsed24))
            or state.sweep_start23
        if type(begin)~='number' or begin~=begin or math.abs(begin)==math.huge then return nil end
        local scale=root and ctx.time_scale27 or state.action_scale18
        if not positive18(scale) then return nil end
        local finish=state.sticky_action_end22 or (root and ctx.root_native_end25)
            or state.contact_slot24 and state.contact_slot24.pending_finish
        if not root and finish and not state.sticky_action_end22 then
            -- pending_finish is the first retirement tick, not an
            -- extension of native chain permission.
            finish=finish-dt
        end
        if not finish and type(source.total_time)=='number' and source.total_time<math.huge then
            finish=begin+source.total_time/scale
        end
        local function request(link,key,owner,at,source_start,source_scale,ending,initial,expected,hold_from,slot_source)
            if type(key)~='string' or type(expected)~='string' or type(owner)~='table'
                or type(at)~='number' or at~=at or math.abs(at)==math.huge
                or type(source_start)~='number' or not positive18(source_scale) then return nil end
            local raw=timing.parser_raw(ctx.weapon_template,key,pc)
            local seq=timing.resolve_input_sequence21(ctx.weapon_template,key,pc)
            local first=type(seq)=='table' and seq[1]
            if type(raw)~='string' or type(first)~='table' or first.inputs or first.hold_input or first.input~=raw
                or first.condition_func or #seq>2 or (first.value~=true and first.value~=false) then return nil end
            if #seq==2 and (type(seq[2])~='table' or seq[2].input~=raw or seq[2].value~=false or seq[2].inputs
                or seq[2].hold_input or seq[2].condition_func or seq[2].auto_complete~=true) then return nil end
            if initial and not root and not projected_idle and (owner.kind=='windup' or owner.kind=='block_windup')
                and (key=='light_attack' or key=='heavy_attack' or key=='light_attack_special' or key=='heavy_attack_special') then
                if state.input_raw28~=raw or state.input_held28~=true then return nil end
                hold_from=source_start
            end
            local parser_hold=tonumber(first.duration) or 0
            if parser_hold<0 or parser_hold~=parser_hold or parser_hold==math.huge then return nil end
            -- Do not project a release after its selected parser time window.
            -- Unknown queued input is not a projected native release witness.
            local release_deadline
            if first.value==false and hold_from~=nil and first.time_window~=nil then
                local window=first.time_window
                if type(window)~='number' or window~=window or window<0 then return nil end
                release_deadline=hold_from+window
            end
            at=math.max(at,(hold_from or at)+parser_hold)
            at=mod._sms.fixed_tick25(at,dt,false)
            if at==nil then return nil end
            if initial and root and at==0 then
                local ws=pc and _weapon_state(pc)
                if ws and ws.template==ctx.weapon_template
                    and timing.native_admission146(ws,pc,key,expected,timing.fixed_time(ws,ctx.now),raw)==true then
                    return 0
                end
                if idle then return nil end
            end
            if idle and initial then return nil end
            if projected_idle and initial then
                local projected=mod._sms.contact_slot_before_request26(slot_source,at)
                if mod._sms.projected_idle_first27(ctx,key,expected,projected,at)==true then return at end
                return nil
            end
            if not link or link.action_name~=expected or not actions[expected] then return nil end
            local function window(v)
                if type(v)=='table' then v=v[raw] or v.default end
                if type(v)=='number' and v>=0 and v<math.huge then return v/source_scale end
            end
            local lower,upper=window(link.chain_time),window(link.chain_until)
            if link.chain_time~=nil and not lower or link.chain_until~=nil and not upper then return nil end
            local elapsed=at-source_start
            if lower and elapsed<lower and not (upper and elapsed<=upper) then
                at=mod._sms.fixed_tick25(source_start+lower,dt,false)
                if at==nil then return nil end
            end
            -- Consider only actual supported scalar event boundaries, not
            -- an unbounded tick scan. A false earlier alternative can change
            -- at activation/expiry/exit or the selected Force Sword gate.
            local times={at}
            local function add_tick(value,strict)
                local tick=mod._sms.fixed_tick25(value,dt,strict)
                if tick~=nil then times[#times+1]=tick end
            end
            if slot_source then
                for _,v in ipairs({'pending_activation','pending_exit','expiry','pending_finish','recovery'}) do
                    local t=slot_source[v]
                    if type(t)=='number' and t>=at then
                        add_tick(t,false)
                        add_tick(t,true)
                    end
                end
                local last=slot_source.last_sweep_start27
                if type(ctx.force_sword_interval27)=='number' and type(last)=='number' then
                    local t=last+ctx.force_sword_interval27
                    if t>at then add_tick(t,false) end
                end
            end
            -- Earlier siblings can cease to shadow this link at their own
            -- boundaries, even when the expected link's window is unchanged.
            for _,sibling in ipairs(mod._sms.chain_entries(owner,key)) do
                local lo,hi=window(sibling.chain_time),window(sibling.chain_until)
                if lo and source_start+lo>at then add_tick(source_start+lo,false) end
                if hi and source_start+hi>=at then add_tick(source_start+hi,true) end
            end
            table.sort(times)
            local budget=ctx._planner_budget45
            local prior
            for _,t in ipairs(times) do
                if budget and budget.stop() then return nil end
                if t~=prior and (not ending or t<=ending+1e-7)
                    and (not release_deadline or t<=release_deadline+1e-7) and not (initial and root and t==0) then
                    local projected=mod._sms.contact_slot_before_request26(slot_source,t)
                    if mod._sms.projected_chain_first26(owner,key,link,expected,raw,t-source_start,source_scale,ctx,projected,t)==true then return t end
                end
                prior=t
            end
            return nil
        end
        local first=edge.start_entry or edge.entry
        local key=edge.start_entry and edge.start_chain_key or edge.chain_key
        local expected=edge.start_action or edge.action_name
        -- The previous sample was taken after its fixed update. At a new
        -- predicted native idle tick, the source is already retired.
        local requested=state.elapsed+((root or projected_idle) and 0 or dt)
        -- Guard preparation is a fixed-clock lower bound. Never count a
        -- projected guard as a free offensive opening or a proven block.
        if not projected_idle and source.kind=='block' and source.stop_input=='block_release' then
            local hold=source.minimum_hold_time
            if hold~=nil and (type(hold)~='number' or hold~=hold or hold<0 or hold==math.huge) then return nil end
            if hold then requested=math.max(requested,begin+hold) end
        end
        if state.sticky_action_end22 then
            requested=math.max(requested,state.sticky_lock_until22 or requested)
        end
        if root and ctx.committed_sweep23 and ctx.committed_sweep23.sticky then
            local lock=ctx.committed_forecast25 and ctx.committed_forecast25.lock_until
            if not ctx.committed_forecast25 then return nil end
            requested=math.max(requested,lock or requested)
        end
        local at=request(first,key,source,requested,begin,scale,finish,true,expected,nil,state.contact_slot24)
        if at==nil then return nil end
        local start,windup_request=at,nil
        local arrival
        if projected_idle then arrival=mod._sms.contact_slot_at24(state.contact_slot24,at)
        else arrival=mod._sms.contact_departure27(state.contact_slot24,at,at,ctx,edge.source_action,begin) end
        if edge.start_action then
            local windup=actions[edge.start_action]
            local ws=windup and mod._sms.action_time_scale18(ctx,windup,at,true)
            local total=windup and tonumber(windup.total_time)
            if not ws or ws<=0 or not total or total<=0 then return nil end
            windup_request=at
            local start_raw=timing.parser_raw(ctx.weapon_template,edge.start_chain_key,pc)
            local end_raw=timing.parser_raw(ctx.weapon_template,edge.chain_key,pc)
            if not start_raw or start_raw~=end_raw then return nil end
            local hold=math.max(0,tonumber(edge._sms_charge_hold) or 0)
            local windup_slot=arrival and mod._sms.contact_setup25(arrival,windup,ctx,at,ws)
            if state.contact_slot24 and not windup_slot then return nil end
            start=request(edge.entry,edge.chain_key,windup,at+hold/ws,at,ws,at+total/ws,false,edge.action_name,at,windup_slot)
            if start==nil then return nil end
            arrival=mod._sms.contact_departure27(windup_slot,start,start,ctx,edge.start_action,at)
        end
        local target_scale=mod._sms.action_time_scale18(ctx,action,start,true)
        if not positive18(target_scale) then return nil end
        if action.kind=='sweep' then
            local contact=mod._sms.contact_window25(action,start,target_scale,ctx)
            if contact==nil then return nil end
            return math.max(CFG.SMART_MELEE_SOLVER_MIN_STEP,contact-state.elapsed),target_scale,start,windup_request,contact,arrival
        end
        local next_slot=arrival and mod._sms.contact_setup25(arrival,action,ctx,start,target_scale)
        if state.contact_slot24 and not next_slot then return nil end
        local hammer_sample
        if not next_slot and ctx.hammer146 and action.kind=='activate_special' then
            local trigger,total=action.activation_time,action.total_time
            if type(trigger)~='number' or trigger<=0 or type(total)~='number' or total==math.huge then return nil end
            hammer_sample=start+math.floor(trigger/dt+.5)*dt
            if hammer_sample>=start+total/target_scale then return nil end
        end
        if not next_slot and not hammer_sample and action.kind~='windup' and action.kind~='block_windup' and action.kind~='block' then return nil end
        -- Keep a still-running setup available for native chain windows.
        -- The activation remains pending until its fixed trigger is crossed.
        local sample=next_slot and next_slot.pending_activation or hammer_sample or mod._sms.fixed_tick25(start+dt,dt,false)
        if type(sample)~='number' or sample~=sample or math.abs(sample)==math.huge then return nil end
        return math.max(dt,sample-state.elapsed),target_scale,start,windup_request,sample,arrival
    end
    function mod._sms.combo_edge_time18(edge,action,ctx,state)
        if ctx.contact_slot24 or ctx.ordered_native27 then return mod._sms.contact_route_time25(edge,action,ctx,state) end
        local timing=ctx.timing_handler18
        if not timing or not (timing.changes or ctx.contact_slot24) or not edge.entry then return end
        local actions=ctx.weapon_template and ctx.weapon_template.actions
        local source=actions and actions[edge.source_action]
        local impact=action and action.damage_window_start
        if not source or type(impact)~='number' or impact~=impact or impact<0 or impact==math.huge then return end
        local root=#state.path==0 and edge.source_action==ctx.root_action and ctx.root_native_running18~=false
        local source_scale=root and mod._sms.action_time_scale18(ctx,nil)
            or state.action_scale18 or mod._sms.action_time_scale18(ctx,source)
        local idle=#state.path==0 and ctx.root_native_running18==false and edge.source_action==ctx.root_action
        local source_start=root and -(ctx.root_elapsed or 0)/source_scale
            or state.sweep_start23 or state.elapsed-state.prev_hit_delay
        if ctx.contact_slot24 then
            -- Do not reconstruct a sweep start from its clamped damage step.
            if root then
                local sample=ctx.committed_sweep23
                if sample and sample.action==edge.source_action then
                    source_start=sample.relative_start
                elseif type(ctx.root_exact_elapsed24)=='number' then source_start=-ctx.root_exact_elapsed24
                else return end
            elseif idle then source_start=state.elapsed
            else source_start=state.sweep_start23 end
            if source_start==nil then return end
        end
        local ready=math.max(0,tonumber(edge.prep_time) or 0)
        local hold=math.max(0,tonumber(edge._sms_charge_hold) or 0)
        local start,windup_request
        if edge.start_action then
            local windup=actions[edge.start_action]
            local chain=native_prep146(edge.entry,edge.chain_key)
            if not windup or not chain then return end
            local request=math.max(state.elapsed,source_start+math.max(0,ready-chain)/source_scale)
            windup_request=request
            local windup_scale=mod._sms.action_time_scale18(ctx,windup,request)
            start=request+math.max(chain,hold)/windup_scale
        else
            if hold>0 and source.kind~='windup' and source.kind~='block_windup'
                and source.kind~='charge' and source.kind~='windup_heavy' then return end
            start=math.max(state.elapsed,source_start+math.max(ready,hold)/source_scale)
        end
        local scale=mod._sms.action_time_scale18(ctx,action,start)
        return math.max(CFG.SMART_MELEE_SOLVER_MIN_STEP,start-state.elapsed+impact/scale),scale,start,windup_request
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
            -- DEV34: the weapon_extra lane is an input identity, not a power
            -- state. Native ActionSweep.start powers only a destination with
            -- activate_special_during_sweep / toggle_special_on_during_sweep
            -- (Ogryn 2h hammer special lights are ordinary action_light_1/4).
            if edge._sms_special_lane then
                local destination=actions[edge.action_name]
                if type(destination)=='table' and destination.kind=='sweep' then
                    edge._sms_forces_special_active=destination.activate_special_during_sweep==true
                        or destination.toggle_special_on_during_sweep==true
                end
            end
            local link=edge.start_entry or edge.entry
            local native=native_prep146(link,edge.start_entry and edge.start_chain_key or edge.chain_key)
            local finish=tonumber(settings.damage_window_end)
            -- MELEE02: ActionSweep locks every non-guard chain until its
            -- final damage window ends; a chained direct special sweep has
            -- the same floor as L/H, never an earlier release.
            local destination=edge.kind=='special' and actions[edge.action_name]
            local rules=destination and mod._sms.weapon_exceptions
            local direct_special=rules and type(rules.native_special_class146)=='function'
                and destination.kind=='sweep' and rules.native_special_class146(destination)=='direct'
            if settings.kind=='sweep' and native and finish and native<finish
                and (edge.kind=='light' or edge.kind=='heavy' or edge.kind=='push_follow_up' or direct_special) then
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

    -- Build a transient idle frontier from real start_input declarations only.
    -- The shared projected idle resolver decides actual priority at request.
    function mod._sms.projected_idle_edges27(actions,source,ctx,state)
        local out,seen={},{}
        for name,a in pairs(actions) do
            if ctx._planner_budget45 and ctx._planner_budget45.stop() then return nil end
            if a.start_input=='start_attack' or a.start_input=='start_attack_special' then
                if a.kind=='windup' or a.kind=='block_windup' then
                    for _,e in ipairs(mod._sms.decision_edges_readonly146(actions,name)) do
                        if not e.start_action and (e.kind=='light' or e.kind=='heavy') then
                            local edge={};for k,v in pairs(e) do edge[k]=v end
                            edge.source_action=source;edge.start_action=name
                            edge.start_chain_key=a.start_input;edge.start_entry={action_name=name}
                            edge._sms_projected_idle27=true
                            mod._sms.add_edge(out,seen,edge)
                        end
                    end
                end
            end
        end
        return out
    end
    -- DEV24: retain a native intermediate input as its own transition.
    -- In particular a chain-only windup has no idle start_input, but can
    -- still be reached from the actual activation node's ordered links.
    function mod._sms.ordered_setup_edges28(actions,ctx,state)
        local out={}
        local budget=ctx._planner_budget45
        if not budget or budget.stop() then return nil end
        local source=actions[state.node]
        if type(source)~='table' then return nil end
        local function add(name,key,link)
            local dest=actions[name]
            if type(dest)=='table' and (dest.kind=='windup' or dest.kind=='block_windup' or dest.kind=='block') then
                out[#out+1]={kind=dest.kind=='block' and 'reset' or 'setup',source_action=state.node,
                    action_name=name,chain_key=key,entry=link}
            end
        end
        if state.projected_idle27 then
            for name,dest in pairs(actions) do
                if budget.stop() then return nil end
                if type(dest)=='table' and (dest.start_input=='start_attack' or dest.start_input=='start_attack_special'
                    or dest.start_input=='block') then add(name,dest.start_input,{action_name=name}) end
            end
        else
            for _,key in ipairs({'start_attack','start_attack_special','block'}) do
                for _,link in ipairs(mod._sms.chain_entries(source,key)) do
                    if budget.stop() then return nil end
                    add(link.action_name,key,link)
                end
            end
            if #state.path==0 and ctx.root_native_running18==false then
                local pc=_local_player_ctx_raw();local ws=pc and _weapon_state(pc)
                local timing=mod._sms.action_timing
                if ws and ws.template==ctx.weapon_template and timing and type(timing.native_root_windup146)=='function'
                    and type(timing.fixed_time)=='function' then
                    local name=timing.native_root_windup146(ws,pc,'start_attack',timing.fixed_time(ws,ctx.now))
                    if name then add(name,'start_attack',{action_name=name}) end
                end
            end
        end
        return out
    end
    function mod._sms.route_state_key27(state)
        if type(state)~='table' then return '' end
        return table.concat({mod._sms.contact_slot_key25(state.contact_slot24),tostring(state.elapsed),
            tostring(state.sweep_start23),tostring(state.action_scale18),tostring(state.powered),
            tostring(state.special_expiry),tostring(state.projected_idle27),tostring(state.input_key28),
            tostring(state.input_raw28),tostring(state.input_held28)},'|')
    end
    function mod._sms.route_input28(state,ctx,edge)
        if type(state)~='table' or type(ctx)~='table' or type(edge)~='table' then return false end
        local timing=mod._sms.action_timing
        local pc=_local_player_ctx_raw()
        local seq=timing and timing.resolve_input_sequence21(ctx.weapon_template,edge.chain_key,pc)
        local raw=timing and timing.parser_raw(ctx.weapon_template,edge.chain_key,pc)
        if type(seq)~='table' or type(raw)~='string' or type(seq[1])~='table' then return false end
        state.input_key28=edge.chain_key;state.input_raw28=raw
        state.input_held28=#seq==1 and seq[1].input==raw and seq[1].value==true
        return true
    end
    function mod._sms.ordered_setup_state27(actions,ctx,state,edge)
        if type(actions)~='table' or type(ctx)~='table' or type(state)~='table' or type(edge)~='table' then return nil end
        local action=actions[edge.action_name]
        if not action or action.kind=='sweep' then return nil end
        local step,scale,start,windup,sample,arrival=mod._sms.combo_edge_time18(edge,action,ctx,state)
        if not step or not sample or start==nil or not scale then return nil end
        local slot=arrival and mod._sms.contact_setup25(arrival,action,ctx,start,scale)
        if state.contact_slot24 and (not slot or not slot.known) then return nil end
        local path={};for i=1,#state.path do path[i]=state.path[i] end;path[#path+1]=edge.action_name
        local next_state={node=edge.action_name,path=path,elapsed=sample,prev_hit_delay=0,
            sweep_start23=start,action_scale18=scale,contact_slot24=slot,
            powered=state.powered,special_expiry=state.special_expiry}
        if not mod._sms.route_input28(next_state,ctx,edge) then return nil end
        if slot then
            next_state.contact_slot24=mod._sms.contact_slot_at24(slot,sample)
            if not next_state.contact_slot24 or not next_state.contact_slot24.known then return nil end
            next_state.powered=mod._sms.contact_slot_power24(next_state.contact_slot24)
        elseif ctx.hammer146 and action.kind=='activate_special' then
            local tweak=ctx.weapon_template.weapon_special_tweak_data
            local duration=tweak and tweak.active_duration
            if type(duration)~='number' or duration<=0 or duration==math.huge then return nil end
            -- Reuse the native hammer expiry model. This setup path ends at
            -- the first sweep; projected contact is never a payment receipt.
            next_state.powered=true;next_state.special_expiry=sample+duration
        elseif not slot and action.kind~='windup' and action.kind~='block_windup' and action.kind~='block' then return nil end
        return next_state
    end
    function mod._sms.ordered_post_activation27(actions,ctx,state)
        if type(actions)~='table' or type(ctx)~='table' or type(state)~='table'
            or type(state.sweep_start23)~='number' or type(state.elapsed)~='number'
            or not positive18(state.action_scale18) then return nil end
        local action=actions[state.node]
        if not action or type(action.total_time)~='number' or action.total_time==math.huge then return nil end
        -- A native direct attack route must not be replaced by an invented
        -- idle route merely because the currently qualified comparison failed.
        for _,e in ipairs(mod._sms.decision_edges_readonly146(actions,state.node)) do
            if e.kind=='light' or e.kind=='heavy' or e.kind=='push_follow_up' then return nil end
        end
        local extra=mod._sms.ordered_setup_edges28(actions,ctx,state)
        if not extra then return nil end
        for _,e in ipairs(extra) do
            local dest=actions[e.action_name]
            -- An unqualified offensive setup must not be bypassed through
            -- idle merely because optional comparison could not price it.
            if dest and (dest.kind=='windup' or dest.kind=='block_windup') then return nil end
        end
        local terminal=state.contact_slot24 and state.contact_slot24.pending_finish
            or mod._sms.fixed_tick25(state.sweep_start23+action.total_time/state.action_scale18,ctx.fixed_step27,true)
        if not terminal or terminal<state.elapsed then return nil end
        local slot=mod._sms.contact_departure27(state.contact_slot24,terminal,terminal,ctx,state.node,state.sweep_start23)
        if state.contact_slot24 and (not slot or not slot.known) then return nil end
        return {node=state.node,path={true},elapsed=terminal,prev_hit_delay=0,sweep_start23=terminal,
            action_scale18=1,contact_slot24=slot,projected_idle27=true,
            powered=not slot and state.powered or mod._sms.contact_slot_power24(slot),
            special_expiry=state.special_expiry}
    end
    function mod._sms.ordered_frontier27(actions,ctx,state)
        local snap={value=-math.huge,attack=0,effective_attack=0,useful_damage=0,aoe=0,
            control=0,armor=0,reach=0,hit_delay=math.huge,phase_unknown22=true}
        local budget=ctx and ctx._planner_budget45
        if not budget or budget.stop() or type(actions)~='table' or type(state)~='table'
            or type(state.path)~='table' or type(mod._sms.phase_root_route23)~='function' then return snap end
        local queue={state};local head=1;local visited={};local best
        local limit=math.max(1,math.min(5,tonumber(CFG.SMART_MELEE_SOLVER_DEPTH) or 4))
        local cap=math.max(8,tonumber(CFG.SMART_MELEE_SOLVER_MOVESET_MAX_NODES) or 40)
        local horizon=CFG.SMART_MELEE_SOLVER_HORIZON
        if not positive18(horizon) then return snap end
        while head<=#queue do
            if budget.stop() or head>cap then return snap end
            local current=queue[head];head=head+1
            local edges
            if current.projected_idle27 then edges=mod._sms.projected_idle_edges27(actions,current.node,ctx,current)
            elseif #current.path==0 then
                local pc=_local_player_ctx_raw();local ws=pc and _weapon_state(pc)
                local timing=mod._sms.action_timing
                if not ws or ws.template~=ctx.weapon_template or type(timing)~='table'
                    or type(timing.native_root_edges146)~='function' or type(timing.fixed_time)~='function' then return snap end
                edges=timing.native_root_edges146(actions,current.node,ws,pc,timing.fixed_time(ws,ctx.now),mod._sms.decision_edges_readonly146)
            else edges=mod._sms.decision_edges_readonly146(actions,current.node) end
            if type(edges)~='table' then return snap end
            for _,e in ipairs(edges) do
                if budget.stop() then return snap end
                if (e.kind=='light' or e.kind=='heavy' or e.kind=='push_follow_up') and not e._sms_special_lane then
                    local r=mod._sms.phase_root_route23(actions,e,nil,ctx,current)
                    if r and (not best or r.projected_lethal and (not best.projected_lethal or r.projected_lethal<best.projected_lethal)
                        or not r.projected_lethal and not best.projected_lethal and r.value>best.value) then best=r end
                end
            end
            if #current.path<limit then
                local setup=mod._sms.ordered_setup_edges28(actions,ctx,current)
                if not setup then return snap end
                for _,e in ipairs(setup) do
                    if budget.stop() then return snap end
                    local child=mod._sms.ordered_setup_state27(actions,ctx,current,e)
                    if child and child.elapsed>current.elapsed and child.elapsed<horizon then
                        local key=child.node..'|'..mod._sms.route_state_key27(child)
                        if not visited[key] then
                            if #queue>=cap then return snap end
                            visited[key]=true;queue[#queue+1]=child
                        end
                    end
                end
            end
        end
        if not best or budget.stop() then return snap end
        snap.value=best.value;snap.action_name=best.action_name;snap.useful_damage=best.useful
        snap.attack=best.attack27 or 0;snap.effective_attack=best.initial;snap.aoe=best.aoe27 or 0
        snap.control=best.control27 or 0;snap.armor=best.armor27 or 0;snap.reach=best.reach27 or 0
        snap.hit_delay=best.contact;snap.phase_frontier23=best;snap.phase_unknown22=false
        -- This is a qualified reachable subset, not proof all unknown routes
        -- are inferior. The caller must not assert exhaustive optimality.
        snap.conditional_frontier27=true
        return snap
    end
    function mod._sms.frontier_snapshot(actions, action_name, special_active, ctx, state27)
        if ctx and ctx.ordered_native27 then
            local state=state27 or (action_name==ctx.root_action and special_active==ctx.runtime_special_active and
                {node=action_name,path={},elapsed=0,prev_hit_delay=0,contact_slot24=ctx.contact_slot24})
            return mod._sms.ordered_frontier27(actions,ctx,state)
        end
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
                    if dmg.phase_unknown22 then snap.phase_unknown22=true end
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
        if snap.phase_unknown22 and ctx and ctx.root_action==action_name
            and mod._sms.phase_root_frontier23 then
            snap.phase_frontier23=mod._sms.phase_root_frontier23(actions,action_name,special_active,ctx)
        end
        return snap
    end

    function mod._sms.frontier_value(actions, action_name, special_active, ctx, state27)
        local s = mod._sms.frontier_snapshot(actions, action_name, special_active, ctx,state27)
        return s.value, s.attack, s.aoe, s.phase_unknown22==true, s.phase_frontier23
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
                        local item_entry=seen_attack[key]
                        if not item_entry then
                            item_entry={kind=edge.kind,action_name=edge.action_name,depth=(item.depth or 0)+1,
                                routes27={}}
                            seen_attack[key]=item_entry
                            out[#out+1]=item_entry
                        end
                        -- Preserve all native ordered link witnesses, not projected state.
                        item_entry.routes27[#item_entry.routes27+1]={source_action=edge.source_action,
                            chain_key=edge.chain_key,entry=edge.entry,start_action=edge.start_action,
                            start_chain_key=edge.start_chain_key,start_entry=edge.start_entry}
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
    function mod._sms.entries_frontier_snapshot(actions, entries, special_active, ctx,state27)
        if ctx and ctx.ordered_native27 then
            return mod._sms.ordered_frontier27(actions,ctx,state27)
        end
        local snap = {
            value = -math.huge, attack = 0, effective_attack = 0, useful_damage = 0, hits = nil, aoe = 0,
            control = 0, armor = 0, reach = 0, hit_delay = math.huge, action_name = nil,
        }
        for i = 1, #(entries or {}) do
            local item = entries[i]
            local action = actions[item.action_name]
            local utility, features, dmg = mod._sms.attack_utility(action, special_active == true, ctx)
            if features and features.direct then
                if dmg and dmg.phase_unknown22 then snap.phase_unknown22=true end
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

    function mod._sms.reachable_frontier_snapshot(actions, action_name, special_active, ctx,state27)
        if ctx and ctx.ordered_native27 then return mod._sms.frontier_snapshot(actions,action_name,special_active,ctx,state27) end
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
