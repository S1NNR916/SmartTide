-- Responsibility: Bounded per-decision native damage cache and primary-target budget reservation
-- Refactored from SmartMeleeNativeChainSolver_09.lua, source lines 5-179; load order preserved.
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    -- Shared immutable metatable, separate per-decision weak maps. No shared
    -- mutable entries and no per-call construction of identical metatables.
    local weak_keys146={__mode='k'}
    -- Scalar equivalence is narrower than action equivalence. Distinct native
    -- swings retain their own geometry, timing and admission; only the exact
    -- profile/type/power inputs consumed by estimate_action_damage may share a
    -- per-decision value. Conditional resource/zone/target keys remain below.
    local function scalar_owner30(cache,action,powered)
        local sms,A=mod._sms,mod._sms_Action
        if not A or type(A.num_damage_templates)~='function'
            or type(A.damage_template)~='function' or type(A.power_level)~='function'
            or type(sms._damage_type_for)~='function' then return action end
        local owners=cache.scalar_actions30
        if not owners then
            owners=setmetatable({},weak_keys146);cache.scalar_actions30=owners
            cache.scalar_signatures30={};cache.scalar_profiles30={};cache.scalar_profile_count30=0
        end
        local entry=owners[action]
        if not entry then entry={};owners[action]=entry end
        local lane=powered==true and 'special' or 'normal'
        if entry[lane] then
            if powered==true then return entry[lane],entry.special_native_charge31 end
            return entry[lane],entry.normal_native_charge31
        end
        entry[lane]=action -- Unknown metadata preserves the original isolation.
        local valid,count=pcall(A.num_damage_templates,action)
        if not valid or type(count)~='number' or count<1 or count>6 or count%1~=0 then return action end
        local named
        if powered==true and type(sms.named_special_profile)=='function' then
            local ok,value=pcall(sms.named_special_profile,action)
            if not ok then return action end
            named=value
        end
        -- ActionDamageTarget and ActionWeaponShout consume different native
        -- attack type/target-index/zone contracts even with identical scalar
        -- profiles. Never share a sweep's estimate across those owners.
        if action.kind=='weapon_shout' and action.attack_type~=nil
            and type(action.attack_type)~='string' then return action end
        local parts={tostring(count),tostring(action.kind),tostring(action.attack_type)}
        for i=1,count do
            local ok,normal,special=pcall(A.damage_template,action,i)
            if not ok then return action end
            local profile=powered==true and (special or (i==1 and named) or normal) or (normal or special)
            local power_ok,power=pcall(A.power_level,action,i)
            local type_ok,dtype=pcall(sms._damage_type_for,action,profile,powered==true,i)
            if type(profile)~='table' or not power_ok or type(power)~='number'
                or power~=power or power==math.huge or power==-math.huge
                or not type_ok or type(dtype)~='string' then return action end
            local id=cache.scalar_profiles30[profile]
            if not id then
                id=cache.scalar_profile_count30+1;cache.scalar_profile_count30=id
                cache.scalar_profiles30[profile]=id
            end
            parts[#parts+1]=tostring(id)
            parts[#parts+1]=string.format('%.17g',power)
            parts[#parts+1]=dtype
        end
        local signature=table.concat(parts,'|')
        local owner=cache.scalar_signatures30[signature]
        if not owner then owner=action;cache.scalar_signatures30[signature]=owner end
        entry[lane]=owner
        -- A kind label alone does not certify a native damage descriptor.
        -- Normalize only after every native profile/type/power input above
        -- was resolved; generic providers and incomplete metadata keep their
        -- original charge identity. This witness is reused within the same
        -- immutable decision, without another metadata walk per request.
        local native_charge31
        if (action.kind=="sweep" and not action.use_charge)
            or (action.kind=="damage_target" and not action.use_charge_level) then
            native_charge31=1
        elseif action.kind=="weapon_shout" or action.kind=="push" then
            native_charge31=false -- Native Attack.execute leaves charge nil.
        end
        if powered==true then entry.special_native_charge31=native_charge31
        else entry.normal_native_charge31=native_charge31 end
        return owner,native_charge31
    end
    -- Exact typed tuple entries, scoped to one immutable decision. The hot
    -- slot avoids scanning the bounded cold list on repeated queries.
    local function memo_slot146(slot, powered, zone, charge, completion, index, hp,
        distance, armor, stacks, spend, power, stagger, value)
        slot.powered=powered;slot.zone=zone;slot.charge=charge
        slot.completion=completion;slot.index=index;slot.hp=hp
        slot.distance=distance;slot.armor=armor;slot.stacks=stacks
        slot.spend=spend;slot.power=power;slot.stagger=stagger;slot.value=value
    end
    local function memo_hot146(bucket, powered, zone, charge, completion, index, hp,
        distance, armor, stacks, spend, power, stagger, value)
        bucket.h_valid146=true;bucket.h_powered146=powered;bucket.h_zone146=zone
        bucket.h_charge146=charge;bucket.h_completion146=completion
        bucket.h_index146=index;bucket.h_hp146=hp
        bucket.h_distance146=distance;bucket.h_armor146=armor
        bucket.h_stacks146=stacks;bucket.h_spend146=spend
        bucket.h_power146=power;bucket.h_stagger146=stagger
        bucket.h_value146=value
    end
    -- One entry per distinct native evaluation, bounded by the existing global
    -- forecast cap. Exact tuple equality avoids tostring collisions and the
    -- previous string/temporary-array allocation on every cold lookup.
    local function memo_insert50(bucket, powered, zone, charge, completion,
        index, hp, distance, armor, stacks, spend, power, stagger, value)
        local entries=bucket.entries50
        if not entries then entries={};bucket.entries50=entries end
        local slot={};entries[#entries+1]=slot
        memo_slot146(slot,powered,zone,charge,completion,index,hp,distance,
            armor,stacks,spend,power,stagger,value)
    end
    function mod._sms.decision_native_damage(action, powered, zone, ctx, target, opts)
        target = target or (ctx.targets and ctx.targets[1]) or {unit=ctx.status and ctx.status.unit}
        opts = opts or {}
        local unit = target and target.unit
        if not unit or not HEALTH_ALIVE[unit] or not action or opts.hit_shield==true then return nil end
        local now = tonumber(ctx.now) or _now()
        local cache = mod._smart_melee_native_damage_cache
        if not cache or cache.template~=ctx.template_name or cache.context~=ctx
            or cache.epoch~=ctx.damage_epoch4 or now<cache.created_at or now>=(cache.expires_t or 0) then
            -- Damage depends on live buffs, charge, armor, stagger and target
            -- state. Memoize only within one immutable planner invocation.
            cache={template=ctx.template_name,context=ctx,epoch=ctx.damage_epoch4,
                created_at=now,expires_t=now+0.14,calls=0,secondary_calls30=0,
                values=setmetatable({},weak_keys146)}
            mod._smart_melee_native_damage_cache=cache
        end
        local per_unit=cache.values[unit]
        if not per_unit then per_unit=setmetatable({},weak_keys146);cache.values[unit]=per_unit end
        local scalar_action,native_charge31
        if action.kind=='sweep' then
            -- Exact action identity preserves abort tags/profile/type, sticky
            -- settings and per-target type tables. Never alias different routes.
            scalar_action=action
            if not action.use_charge then native_charge31=1 end
        else scalar_action,native_charge31=scalar_owner30(cache,action,powered) end
        local bucket=per_unit[scalar_action]
        if not bucket then bucket={};per_unit[scalar_action]=bucket end
        local phase22=opts.contact_phase22
        if phase22 then
            if phase22~='sticky' and phase22~='sticky_last' then return nil end
            local phase_bucket=bucket[phase22]
            if not phase_bucket then phase_bucket={};bucket[phase22]=phase_bucket end
            bucket=phase_bucket
        end
        -- Hypothetical remaining HP belongs to the plan's score, never to
        -- the native damage query or its cache identity. Keep the observed
        -- target-health witness across successive simulated combo hits.
        local hp=tonumber(target.native_hp_next18) or tonumber(target.hp)
            or mod._sms.target_health(unit) or -1
        -- One immutable decision snapshot may ask for the same target's native
        -- stagger state dozens of times. Sample it ONCE, scoped to the current
        -- planner ctx and actual unit; never reuse across game frames.
        if per_unit._stagger_sampled146~=true then
            per_unit._stagger_sampled146=true
            per_unit._stagger_value146=mod._sms._target_stagger_count(unit)
        end
        -- The old memo allocated an 11-element temporary table AND a joined
        -- string on every request, even for the common same-decision cache hit.
        -- Compare every source-sensitive field first, without allocations.
        -- Scope remains immutable planner context + unit + action; no global
        -- mutable scratch and no reuse across decisions or frames.
        local edge=opts.edge
        local charge=opts.charge_level
        -- Canonicalize only a metadata-proven native scalar before lookup.
        -- Keep real charge, auto-completion, projected stacks/spend, target
        -- identity and immutable decision epochs in their existing keys.
        if native_charge31~=nil then charge=native_charge31 or nil end
        local completion=opts.auto_completed_action
        local target_index=opts.target_index or 1
        if native_charge31~=nil and action.kind=="sweep" then
            completion=completion==true
            local i=tonumber(target_index)
            if i and i==i and i%1==0 then target_index=math.max(1,math.min(5,i)) end
        end
        -- Native damage_target/push select their own zone, target index and
        -- auto-completed flag. Their estimator also resolves actual armor.
        -- Reuse only the identical native scalar, not geometry or admission.
        local requested_zone47=zone
        if native_charge31~=nil and (action.kind=='damage_target' or action.kind=='push') then
            zone='native_selected_zone47';target_index=0;completion=false
        end
        local distance=target.distance
        local armor=ctx.armor_type
        local stacks=edge and edge._sms_future_stacks19
        -- DEV34: projected windup power is part of the native input identity.
        local windup34=edge and edge._sms_windup_power34
        if windup34 then stacks=tostring(stacks)..'|w'..tostring(windup34) end
        local spend=edge and edge._sms_projected_spend19
        local power=ctx.power_live_stacks19
        local stagger=per_unit._stagger_value146
        if bucket.h_valid146 and bucket.h_powered146==powered and bucket.h_zone146==zone
            and bucket.h_charge146==charge and bucket.h_completion146==completion
            and bucket.h_index146==target_index and bucket.h_hp146==hp
            and bucket.h_distance146==distance and bucket.h_armor146==armor
            and bucket.h_stacks146==stacks and bucket.h_spend146==spend
            and bucket.h_power146==power and bucket.h_stagger146==stagger then
            if bucket.h_value146==false then return nil end
            return bucket.h_value146
        end
        local ring=bucket.entries50
        if ring then
            for i=1,#ring do
                local slot=ring[i]
                if slot.powered==powered and slot.zone==zone
                    and slot.charge==charge and slot.completion==completion
                    and slot.index==target_index and slot.hp==hp
                    and slot.distance==distance and slot.armor==armor
                    and slot.stacks==stacks and slot.spend==spend
                    and slot.power==power and slot.stagger==stagger then
                    memo_hot146(bucket,powered,zone,charge,completion,target_index,
                        hp,distance,armor,stacks,spend,power,stagger,slot.value)
                    if slot.value==false then return nil end
                    return slot.value
                end
            end
        end
        local cap=ctx.combo27 and 96 or 36
        -- Never raise the next decision cap after a denial. Same fixed budget per decision.
        local budget=ctx._planner_budget45
        if budget and budget.stop() then
            ctx._native_cpu_skipped45=(ctx._native_cpu_skipped45 or 0)+1
            return nil
        end
        -- A secondary cleave estimate may not consume the budget needed
        -- to evaluate a first damaging hit. A positional target_index is not
        -- reliable when the planner reorders candidates: use the actual
        -- reticle/status unit, not the iteration order, for the reservation.
        local primary_unit=ctx.status and ctx.status.unit
            or (ctx.targets and ctx.targets[1] and ctx.targets[1].unit)
        -- Charge only secondary estimates to their reserved half. Counting
        -- primary calls here stranded unused total budget after a projected
        -- kill and hid a better legal follow-up. Global caps are unchanged.
        if unit~=primary_unit and ctx._native_primary_forecast_complete30~=true
            and cache.secondary_calls30>=cap-math.floor(cap/2) then
            ctx._secondary_budget_skipped146=(ctx._secondary_budget_skipped146 or 0)+1
            mod._smart_melee_native_secondary_skips146=
                (mod._smart_melee_native_secondary_skips146 or 0)+1
            return nil
        end
        if cache.calls>=cap then
            -- Denials are per attempt, not proven failed first hits. Preserve
            -- the global bounded cap while distinguishing CPU-starvation from
            -- geometry/native-admission rejection in fallback diagnostics.
            ctx._native_budget_denied146=(ctx._native_budget_denied146 or 0)+1
            mod._smart_melee_native_budget_blocked=(mod._smart_melee_native_budget_blocked or 0)+1
            if budget then budget.native_exhausted=true end
            return nil
        end
        cache.calls=cache.calls+1
        if unit~=primary_unit then cache.secondary_calls30=cache.secondary_calls30+1 end
        local actual_armor=armor
        local armor_by_zone=per_unit._armor_by_zone37
        if not armor_by_zone then armor_by_zone={};per_unit._armor_by_zone37=armor_by_zone end
        local zone_key=requested_zone47 or false
        local native_armor=armor_by_zone[zone_key]
        if native_armor==nil then
            local breed=_breed(unit)
            local ok,v=false,nil
            if breed then ok,v=pcall(Armor.armor_type,unit,breed,requested_zone47,"melee") end
            native_armor=ok and v or false
            armor_by_zone[zone_key]=native_armor
        end
        if native_armor~=false then actual_armor=native_armor end
        local distance=tonumber(target.distance) or tonumber(ctx.target_distance) or 0
        if not cache.native_inputs50 then cache.native_inputs50={targets={}} end
        local subctx={status={unit=unit,distance=distance},rec=ctx.rec,native_stagger_count30=stagger,
            native_inputs50=cache.native_inputs50,
            armor_type=actual_armor,hit_zone=requested_zone47,target_health=hp,template_name=ctx.template_name,
            power_live_stacks19=ctx.power_live_stacks19,special_charge_required=ctx.special_charge_required}
        local ok,v=pcall(mod._sms.estimate_action_damage,action,powered==true,subctx,opts)
        v=ok and tonumber(v) or nil
        local result=v and v>=0 and v<math.huge and v or false
        memo_insert50(bucket,powered,zone,charge,completion,target_index,
            hp,distance,armor,stacks,spend,power,stagger,result)
        memo_hot146(bucket,powered,zone,charge,completion,target_index,
            hp,distance,armor,stacks,spend,power,stagger,result)
        if result==false then return nil end
        return result
    end

    -- MELEE02 (checklist 6): native on-hit debuffs of equipped weapon procs.
    -- Ogryn pickaxe `ogryn_pick_axe_weapon_special_debuff` and P2 sword
    -- `combatsword_p2_weapon_special_debuff` (proc_buff, on_hit, check
    -- on_item_match + on_melee_weapon_special_hit) add their internal debuff
    -- to the hit unit, capped by target_buff_data.max_stacks (1); at the cap
    -- the proc only refreshes. Values come from the native templates and the
    -- live target buff extension; unknown means no credit.
    -- damage_taken_modifier (pickaxe): DamageCalculation adds it to the
    -- target's additive modifiers (damage_taken + melee_damage_taken - 1), so
    -- a later melee hit scales by (D + added) / D for any profile.
    -- rending_multiplier (P2 sword): the effect depends on the later hit's
    -- armor modifier, armor type and the capped rending sum, so the later
    -- hit is recomputed natively with a projected COPY of the target stats.
    local debuff_procs_m02={ogryn_pick_axe_weapon_special_debuff=true,
        combatsword_p2_weapon_special_debuff=true}
    local buff_templates_m02
    local function debuff_room_m02(unit,internal,cap,per_proc)
        local ext=unit and HEALTH_ALIVE[unit] and ScriptUnit.has_extension(unit,'buff_system')
        if not ext or type(ext.current_stacks)~='function'
            or type(ext.stat_buffs)~='function' then return nil end
        local ok_stacks,stacks=pcall(ext.current_stacks,ext,internal)
        local ok_stats,stats=pcall(ext.stat_buffs,ext)
        if not ok_stacks or type(stacks)~='number' or not ok_stats
            or type(stats)~='table' then return nil end
        local added=math.min(per_proc,math.max(cap-stacks,0))
        if added<=0 then return nil end
        return added,stats
    end
    -- Ratio of the later hit with / without the projected stack, at torso
    -- and (if present) head; the lower one is used, so a less armored zone
    -- never inflates the credit.
    local function rending_later_hit_m02(action,powered,unit,row,ctx,internal,cap,per_proc,rending)
        local added,stats=debuff_room_m02(unit,internal,cap,per_proc)
        local breed=added and _breed(unit)
        if not breed or type(action)~='table' then return nil end
        local projected={}
        for k,v in pairs(stats) do projected[k]=v end
        projected.rending_multiplier=(tonumber(stats.rending_multiplier) or 1)+rending*added
        local distance=tonumber(row and row.distance) or tonumber(ctx.target_distance) or 0
        local hp=tonumber(row and (row.native_hp_next18 or row.hp)) or mod._sms.target_health(unit) or -1
        local best
        for _,zone in ipairs({'torso','head'}) do
            local ok_a,armor=pcall(Armor.armor_type,unit,breed,zone,"melee")
            if ok_a and armor~=nil and (zone=='torso' or breed.hit_zone_weakspot_types
                and breed.hit_zone_weakspot_types.head~=nil) then
                local subctx={status={unit=unit,distance=distance},armor_type=armor,hit_zone=zone,
                    target_health=hp,template_name=ctx.template_name,
                    power_live_stacks19=ctx.power_live_stacks19,
                    special_charge_required=ctx.special_charge_required}
                local ok_b,base=pcall(mod._sms.estimate_action_damage,action,powered==true,subctx,{target_index=1})
                local ok_p,lifted=pcall(mod._sms.estimate_action_damage,action,powered==true,subctx,
                    {target_index=1,target_stats_m02=projected})
                base=ok_b and tonumber(base);lifted=ok_p and tonumber(lifted)
                if not base or not lifted or base<=0 or lifted<base or lifted==math.huge then return nil end
                best=math.min(best or math.huge,lifted/base)
            end
        end
        return best
    end
    function mod._sms.special_debuff_m02(ctx)
        local template=ctx and ctx.weapon_template
        local equip=template and template.buffs and template.buffs.on_equip
        if type(equip)~='table' then return nil end
        if buff_templates_m02==nil then
            local ok,templates=pcall(require,"scripts/settings/buff/buff_templates")
            buff_templates_m02=ok and type(templates)=='table' and templates or false
        end
        local templates=buff_templates_m02
        if not templates then return nil end
        for _,name in ipairs(equip) do
            local proc=debuff_procs_m02[name] and templates[name]
            local data=type(proc)=='table' and proc.class_name=='proc_buff' and proc.target_buff_data
            local internal=type(data)=='table' and data.internal_buff_name
            local debuff=internal and templates[internal]
            local stat_buffs=type(debuff)=='table' and type(debuff.stat_buffs)=='table' and debuff.stat_buffs
            local taken=stat_buffs and stat_buffs.damage_taken_modifier
            local rending=stat_buffs and stat_buffs.rending_multiplier
            local duration=type(debuff)=='table' and debuff.duration
            local cap,per_proc=data and data.max_stacks,data and data.num_stacks_on_proc
            local valid=type(duration)=='number' and duration>0 and duration<math.huge
                and type(cap)=='number' and cap>=1 and type(per_proc)=='number' and per_proc>=1
            if valid and type(taken)=='number' and taken>0 and taken<1 then
                return {name=name,internal=internal,duration=duration,
                    factor=function(unit)
                        local added,stats=debuff_room_m02(unit,internal,cap,per_proc)
                        if not added then return nil end
                        local modifier=(tonumber(stats.damage_taken_modifier) or 1)
                            +(tonumber(stats.melee_damage_taken_modifier) or 1)-1
                        if modifier~=modifier or modifier<=0 or modifier==math.huge then return nil end
                        return (modifier+taken*added)/modifier
                    end}
            elseif valid and type(rending)=='number' and rending>0 and rending<1 then
                return {name=name,internal=internal,duration=duration,per_action=true,
                    action_scale=function(action,powered,unit,row,ctx)
                        return rending_later_hit_m02(action,powered,unit,row,ctx,internal,cap,per_proc,rending)
                    end}
            end
        end
        return nil
    end
    -- R17 saw_p1_m1: the on_equip proc saw_p1_coating_poison_brittleness
    -- (on_hit melee outside the shield zone; on_damage_dealt of sticky
    -- attacks) adds number_of_dots_special saw_rending_debuff stacks per hit
    -- while special_active (rending_multiplier 0.025 each, max_stacks 15,
    -- 5 s refresh) and neurotoxin_interval_buff3 stacks while inactive.
    -- ArmorSettings applies rending only to armored, super_armor, resistant
    -- and berserker; the native recompute below returns 1 for other armor.
    -- The neurotoxin DoT (toxin_variant_3, power 500*stacks/30, one stack
    -- removed per 0.35 s interval) is not credited.
    local saw_coat_r17
    function mod._sms.saw_rending_ramp_r17(action,unit,row,ctx)
        if saw_coat_r17==nil then
            saw_coat_r17=false
            if buff_templates_m02==nil then
                local ok,templates=pcall(require,"scripts/settings/buff/buff_templates")
                buff_templates_m02=ok and type(templates)=='table' and templates or false
            end
            local templates=buff_templates_m02
            local proc=templates and templates.saw_p1_coating_poison_brittleness
            local list=type(proc)=='table' and proc.special_enabled_hit_debuffs
            local internal=type(list)=='table' and #list==1 and list[1]
            local debuff=internal and templates[internal]
            local stat_buffs=type(debuff)=='table' and type(debuff.stat_buffs)=='table' and debuff.stat_buffs
            local rending=stat_buffs and stat_buffs.rending_multiplier
            local cap=type(debuff)=='table' and debuff.max_stacks
            local per_proc=type(proc)=='table' and proc.number_of_dots_special
            if type(rending)=='number' and rending>0 and rending<1 and type(cap)=='number' and cap>=1
                and type(per_proc)=='number' and per_proc>=1 then
                saw_coat_r17={internal=internal,rending=rending,cap=cap,per_proc=per_proc}
            end
        end
        local coat=saw_coat_r17
        if not coat or type(ctx)~='table' then return nil end
        return rending_later_hit_m02(action,true,unit,row,ctx,coat.internal,coat.cap,coat.per_proc,coat.rending)
    end

end
