-- Responsibility: Special behavior and damage/profile estimator, charge and slot semantics
-- Smart Family v4.7.10.47; refactored from original solver part 10, subpart 2 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local Breed = require("scripts/utilities/breed")
    local Health23=require("scripts/utilities/health")
    local keywords23=require("scripts/settings/buff/buff_settings").keywords
    local projectile_power=require("scripts/settings/damage/power_level_settings").default_power_level
    function mod._sms.native_manual_special_off18(template,name)
        local tweak=template and template.weapon_special_tweak_data
        return (name=="crowbar_p1_m1" or name=="saw_p1_m1")
            and template and template.weapon_special_class=="WeaponSpecialActivateToggle"
            and tweak and type(tweak.set_inactive_func)=="function"
    end

    -- Damage-variant powered flag used for scoring. The paired Transonic
    -- slot bit selects its moveset, not a powered damage profile, so its
    -- scoring variant stays separate; ctx.runtime_special_active keeps the
    -- live native slot mode for every template.
    function mod._sms.scoring_powered_m02(ctx)
        if type(ctx)~='table' then return false end
        if ctx.scoring_special_active_m02~=nil then return ctx.scoring_special_active_m02==true end
        return ctx.runtime_special_active==true
    end

    function mod._sms.persistent_mode_after_action18(action,special_variant)
        -- Native ActivateToggle has no sweep-finish or damage-window cost.
        -- The Crowbar and Saw accept an off write only with manual_toggle.
        if action.kind~="sweep" then return not special_variant end
        return not (action.toggle_special_off_during_sweep or action.activate_special_during_sweep)
    end

    function mod._sms.native_contact_activations(template,slot,buffs)
        if not template or not slot then return end
        local class=template.weapon_special_class
        -- These native classes switch off after a qualifying hit within
        -- the projected sweep. The cooldown charge buys a new activation.
        if class=="WeaponSpecialShovels" or class=="WeaponSpecialWarpChargedAttacks"
            or class=="WeaponSpecialExplodeOnImpact" or class=="WeaponSpecialExplodeOnImpactCooldown" then
            return 1
        end
        local tweak=template.weapon_special_tweak_data
        if class~="WeaponSpecialDeactivateAfterNumActivations" or not buffs then return end
        local base=tweak and tweak.num_activations
        local used=slot.num_special_charges
        local extra=buffs.weapon_special_max_activations
        if type(base)=="number" and type(used)=="number" and type(extra)=="number" then
            local remaining=base+extra-used
            if remaining==remaining and remaining<math.huge then return math.max(0,remaining) end
        end
    end

    -- DEV35 MELEE04-SHOUT-PROJECTION: native ActionWeaponShout collects its
    -- targets once at shout_at_time: unit root inside the flat cone
    -- (acos(dot(flat view, flat direction)) <= template dot in radians and
    -- 3D distance <= range) or, outside the angle, within 3 m (CLOSE_RANGE 9
    -- squared, unless close_range_dot_product refuses it). A target is hit
    -- when the front, moving at range / (shout_time or total_time) * 4,
    -- reaches it. Lerped template entries use their smaller bound. No LOS in
    -- native collection; broadphase stepping stays an estimate. Returns
    -- per-row {distance, delay} or false, or nil when geometry is unknown.
    local shout_templates35
    local function shout_bound35(v)
        if type(v)=='table' then
            local a,b=tonumber(rawget(v,'lerp_basic')),tonumber(rawget(v,'lerp_perfect'))
            return a and b and math.min(a,b) or nil
        end
        return tonumber(v)
    end
    function mod._sms.shout_cohort_dev35(action,targets,ctx)
        local template=type(ctx)=='table' and ctx.weapon_template
        if type(action)~='table' or action.kind~='weapon_shout' or type(targets)~='table' or type(template)~='table' then return nil end
        if shout_templates35==nil then
            local ok,t=pcall(require,"scripts/settings/equipment/weapon_handling_templates/weapon_shout_templates")
            shout_templates35=ok and type(t)=='table' and t or false
        end
        local name=action.weapon_shout_template or rawget(template,'weapon_shout_template')
        local raw=shout_templates35 and type(name)=='string' and rawget(shout_templates35,name)
        if type(raw)~='table' or rawget(raw,'shape')~='cone' then return nil end
        local range,angle=shout_bound35(rawget(raw,'range')),shout_bound35(rawget(raw,'dot'))
        local duration=tonumber(action.shout_time) or tonumber(action.total_time)
        local at=tonumber(action.shout_at_time)
        if not range or range<=0 or not angle or not duration or duration<=0 or not at then return nil end
        local speed=range/duration*4
        local pc=_local_player_ctx_raw();local u=pc and pc.unit
        local ude=u and ScriptUnit.has_extension(u,'unit_data_system')
        local close_dot=tonumber(action.close_range_dot_product)
        local ok,rows=pcall(function()
            local fp=ude and ude:read_component('first_person')
            local loco=ude and ude:read_component('locomotion')
            if not fp or not fp.rotation or not loco or not loco.position then return nil end
            local forward=Vector3.flat(Quaternion.forward(fp.rotation))
            if Vector3.length(forward)<=0 then return nil end
            forward=Vector3.normalize(forward)
            if action.reverse_direction then forward=-forward end
            local origin=loco.position
            local out={range35=range}
            for i=1,math.min(#targets,3) do
                local row=targets[i]
                local unit=type(row)=='table' and row.unit
                if unit and HEALTH_ALIVE[unit] and row.alive~=false then
                    local pos=Unit.world_position(unit,1)
                    local d2=Vector3.distance_squared(pos,origin)
                    local flat=Vector3.flat(pos-origin)
                    local dir=Vector3.length(flat)>0 and Vector3.normalize(flat) or forward
                    local dot=math.max(-1,math.min(1,Vector3.dot(forward,dir)))
                    local inside=math.acos(dot)<=angle
                    local near=d2<=9 and not (close_dot and dot<close_dot)
                    if (inside and d2<=range*range) or (not inside and near) then
                        local d=math.sqrt(d2)
                        out[i]={distance=d,delay=at+d/speed}
                    else out[i]=false end
                end
            end
            return out
        end)
        return ok and rows or nil
    end

    -- OFFLINE24: current live slot and immutable sweep power are different authorities.
    -- This record is a decision-local scalar hypothesis, never an input or payment receipt.
    local contact_classes24={WeaponSpecialWarpChargedAttacks='warp',
        WeaponSpecialDeactivateAfterNumActivations='counted', WeaponSpecialShovels='fold',
        WeaponSpecialExplodeOnImpactCooldown='impact_cooldown', WeaponSpecialExplodeOnImpact='impact'}
    local function scalar24(value)
        return type(value)=='number' and value==value and value>-math.huge and value<math.huge
    end
    local function copy_slot24(slot)
        local out={};for k,v in pairs(slot) do out[k]=v end;return out
    end
    local function impact_class24(slot)
        return slot.class=='impact' or slot.class=='impact_cooldown'
    end
    -- DEV33 MELEE03-IMPACT-EFFECT: native ExplodeOnImpact[Cooldown].process_hit
    -- blasts once on the first living contact of a powered sweep, plus one
    -- extra on an armored / super_armor target with the exact keyword while
    -- unused in this activation, at the hit point moved 0.5 m toward the
    -- player. Template: the hitting action's weapon_special_tweak_data or the
    -- class tweak; power static 500, charge 1. Radii are native
    -- Explosion.radii with the item's lerp values for this action; WeaponSystem
    -- uses the close profile inside close_radius (distance to the center-mass
    -- node minus breed.explosion_radius), else the outer one. The hit point is
    -- unknown, so each distance is bounded from above (primary center + 0.5 +
    -- the primary's body extent) and a target is credited only where that
    -- bound fits; secondaries also need a positive LOS row. Nothing is mutated
    -- and no explosion is created. Returns raw per-row damage of all blasts.
    local Explosion33=require("scripts/utilities/attack/explosion")
    local impact_classes33={WeaponSpecialExplodeOnImpact=true,WeaponSpecialExplodeOnImpactCooldown=true}
    local function center33(unit)
        local node=Unit.has_node(unit,'j_spine') and Unit.node(unit,'j_spine')
        return node and Unit.world_position(unit,node) or nil
    end
    local function blast_damage33(ctx,memo,action,ex,close,row)
        local unit=row.unit
        local profile=close and ex.close_damage_profile or ex.damage_profile
        local by_unit=memo.damage[profile]
        if not by_unit then by_unit={};memo.damage[profile]=by_unit end
        local known=by_unit[unit]
        if known~=nil then return known or nil end
        local budget=ctx._planner_budget45
        if budget and budget.stop() then return nil end
        local breed=_breed(unit)
        local ok_a,armor=false,nil
        if breed then ok_a,armor=pcall(Armor.armor_type,unit,breed,'torso',AttackSettings.attack_types.explosion) end
        local value
        if ok_a and armor~=nil then
            local subctx={status={unit=unit,distance=tonumber(row.distance) or 0},rec=ctx.rec,
                armor_type=armor,hit_zone='torso',target_health=row.hp,template_name=ctx.template_name,
                power_live_stacks19=ctx.power_live_stacks19,special_charge_required=ctx.special_charge_required}
            local ok,v=pcall(mod._sms.estimate_action_damage,action,true,subctx,{target_index=1,charge_level=1,
                impact_explosion33={profile=profile,power=ex.static_power_level,boss=ex.boss_power_level_modifier,
                    dtype=close and ex.close_damage_type or ex.damage_type}})
            value=ok and scalar24(v) and v>=0 and v or nil
        end
        by_unit[unit]=value or false
        return value
    end
    function mod._sms.impact_explosion_dev33(action,action_name,targets,ctx)
        local template=type(ctx)=='table' and ctx.weapon_template
        if type(action)~='table' or action.kind~='sweep' or type(targets)~='table' or type(template)~='table'
            or not impact_classes33[template.weapon_special_class] then return nil end
        local tweak=action.weapon_special_tweak_data or template.weapon_special_tweak_data
        local ex=type(tweak)=='table' and tweak.explosion_template
        if type(ex)~='table' or type(ex.close_damage_profile)~='table' or type(ex.damage_profile)~='table'
            or ex.damage_falloff or not scalar24(ex.static_power_level) then return nil end
        local memo=ctx._impact_blast_dev33
        if not memo then memo={radii={},damage={},extra={}};ctx._impact_blast_dev33=memo end
        local radii=memo.radii[action]
        if radii==nil then
            radii=false
            local pc=_local_player_ctx_raw();local u=pc and pc.unit
            local ws=pc and _weapon_state(pc)
            local we=u and ScriptUnit.has_extension(u,'weapon_system')
            local be=u and ScriptUnit.has_extension(u,'buff_system')
            if ws and ws.template==template and we and be then
                local ok,r,cr=pcall(function()
                    local lerp=we:explosion_template_lerp_values(ex.name,action_name)
                    return Explosion33.radii(ex,1,lerp,AttackSettings.attack_types.explosion,be:stat_buffs(),_breed(u))
                end)
                if ok and scalar24(r) and scalar24(cr) and r>0 and cr>=0 then radii={r=r,close=cr} end
            end
            memo.radii[action]=radii
        end
        if not radii then return nil end
        local primary=targets[1]
        local unit=type(primary)=='table' and primary.unit
        if not unit or not HEALTH_ALIVE[unit] or primary.alive==false then return nil end
        local extra=memo.extra[unit]
        if extra==nil then
            -- The keyword and the unused flag come from the captured live
            -- slot; a new activation resets the flag natively. A live slot
            -- without a known flag gets no extra.
            local slot=ctx.contact_slot24
            local impact=type(slot)=='table' and impact_class24(slot)
            local keyword=impact and slot.extra_keyword
            if type(keyword)~='boolean' then
                local pc=_local_player_ctx_raw();local be=pc and pc.unit and ScriptUnit.has_extension(pc.unit,'buff_system')
                local ok,v=pcall(function() return be and be:has_keyword('weapon_special_extra_explosion_on_hit_armor') end)
                keyword=ok and v==true
            end
            local unused=ctx.runtime_special_active~=true or (impact and slot.extra_triggered==false)
            local breed=_breed(unit)
            local ok,armor=false,nil
            if keyword and unused and breed then ok,armor=pcall(Armor.armor_type,unit,breed) end
            extra=ok and (armor=='armored' or armor=='super_armor') or false
            memo.extra[unit]=extra
        end
        local breed=_breed(unit)
        local ok_g,c1,reach=pcall(function()
            local c=breed and center33(unit)
            if not c then return nil end
            return c,.5+math.max(tonumber(breed.half_extent_right) or .3,(tonumber(Breed.height(unit,breed)) or 1.8)*.5)
        end)
        if not ok_g or not c1 or not scalar24(reach) then return nil end
        local count=extra and 2 or 1
        local out={count33=count,extra33=extra,close33={}}
        local seen={}
        for i=1,math.min(#targets,3) do
            local row=targets[i]
            local u=type(row)=='table' and row.unit
            if u and not seen[u] and HEALTH_ALIVE[u] and row.alive~=false and (i==1 or row.visible==true) then
                seen[u]=true
                local b=i==1 and breed or _breed(u)
                local c=c1
                if i>1 then
                    local ok_c,v=pcall(center33,u)
                    c=b and ok_c and v or nil
                end
                if c then
                    local d=Vector3.distance(c,c1)+reach-(tonumber(b and b.explosion_radius) or 0)
                    if d<=radii.r then
                        local close=radii.close>0 and d<radii.close
                        local dmg=blast_damage33(ctx,memo,action,ex,close,row)
                        if dmg and dmg>0 then out[i]=dmg*count;out.close33[i]=close end
                    end
                end
            end
        end
        if not out[1] and not out[2] and not out[3] then return nil end
        if not memo.noted33 then
            -- One sample per decision for the IMPACT_BLAST_DEV33 log line.
            memo.noted33=true
            local st=mod._smart_melee_impact_blast_dev33
            if not st then
                st={decisions=0,primary_close=0,primary_outer=0,secondary=0,extra=0}
                mod._smart_melee_impact_blast_dev33=st
            end
            st.decisions=st.decisions+1
            if out[1] then
                if out.close33[1] then st.primary_close=st.primary_close+1 else st.primary_outer=st.primary_outer+1 end
            end
            if out[2] or out[3] then st.secondary=st.secondary+1 end
            if extra then st.extra=st.extra+1 end
        end
        return out
    end
    -- Relative times share the current fixed clock. Unknown start phase is
    -- not promoted to exact native timing. Native window end is inclusive.
    function mod._sms.fixed_tick25(at,step,strict)
        if not scalar24(at) or not scalar24(step) or step<=0 then return nil end
        local n=at/step
        if not scalar24(n) then return nil end
        local near=math.floor(n+.5)
        if math.abs(n-near)<1e-7 then n=near end
        local tick=(strict and math.floor(n)+1 or math.ceil(n))*step
        return scalar24(tick) and tick or nil
    end
    -- ActionSweep uses animation time. ActionPush, ActionWeaponShout and
    -- ActionToggleWeaponSpecial compare fixed time_in_action directly.
    function mod._sms.event_delay142(action,scale,deactivate)
        if not action or not scalar24(scale) or scale<=0 then return nil end
        local t
        if action.kind=='push' then t=action.damage_time or 0
        elseif action.kind=='weapon_shout' then t=action.shout_at_time
        elseif action.kind=='activate_special' or action.kind=='toggle_special'
            or action.kind=='toggle_special_with_block' then
            if deactivate then t=action.deactivation_time else t=action.activation_time end
        elseif action.damage_window_start~=nil then
            local offset=action.action_time_offset or 0
            if scalar24(action.damage_window_start) and scalar24(offset) then
                t=math.max(0,action.damage_window_start-offset)/scale
            end
        end
        if scalar24(t) and t>=0 then return t end
    end
    function mod._sms.contact_window25(action,start,scale,ctx)
        if not scalar24(start) or not scalar24(scale) or scale<=0 or type(action)~='table' or type(ctx)~='table' then return end
        local lo,hi=action.damage_window_start,action.damage_window_end
        local offset=action.action_time_offset or 0
        local dt=ctx.fixed_step27
        if not (ctx.fixed_identity25 and scalar24(lo) and scalar24(hi) and hi>=lo and scalar24(offset)
            and scalar24(dt) and dt>0) or math.abs(start/dt-math.floor(start/dt+.5))>1e-5 then return end
        local enter=mod._sms.fixed_tick25(start+(lo-offset)/scale,dt,false)
        -- Pinned ExtensionSystemConfiguration and ExtensionSystemHolder run the
        -- character-state input transition before weapon fixed_update. The new
        -- action can be sampled at its start tick; never add a universal tick.
        if enter==nil then return end
        enter=math.max(enter,start)
        local exit=mod._sms.fixed_tick25(start+(hi-offset)/scale,dt,true)
        local total=action.total_time
        local terminal=scalar24(total) and mod._sms.fixed_tick25(start+total/scale,dt,true) or nil
        if exit==nil or enter>=exit or terminal and enter>terminal then return nil,nil,terminal end
        return enter,terminal and math.min(exit,terminal) or exit,terminal
    end
    local function deactivate_slot25(slot)
        if not slot.live then return end
        slot.live=false;slot.expiry=nil
        -- Native ordinary deactivation clears num_special_charges; the
        -- shovel's custom function clears it only for manual/max exits.
        if slot.class=='counted' then slot.remaining=slot.maximum;slot.used=0
        elseif impact_class24(slot) then slot.balance=0
        elseif slot.class=='fold' then slot.fold_charges=0 end
    end
    local function expire_slot24(slot,at)
        if not slot.live then return end
        if impact_class24(slot) and slot.hit_count==nil and slot.expiry and at>=slot.expiry then
            slot.known=false;return
        end
        if slot.class=='counted' and slot.remaining~=nil and slot.remaining<=0 then
            deactivate_slot25(slot)
        elseif slot.expiry~=nil and at>=slot.expiry and not (impact_class24(slot) and (slot.hit_count or 0)>0) then
            deactivate_slot25(slot)
        end
    end
    local function advance_slot25(slot,at)
        local prior=slot.at or 0
        if at<prior-1e-7 then slot.known=false;return end
        if math.abs(at-prior)<=1e-7 then return end
        -- Native fixed_update does expiry before charge recovery. Expiry is
        -- skipped with positive impact hit count. Recoveries are scalar
        -- fixed ticks, not observed resource receipts.
        if slot.class=='impact_cooldown' and slot.balance~=nil and slot.recovery~=nil
            and slot.cooldown and slot.capacity and scalar24(slot.step) and slot.step>0 then
            local recovery=slot.recovery
            if slot.live and slot.expiry and slot.hit_count~=nil and slot.hit_count<=0 and slot.expiry<=at then
                local expiry=mod._sms.fixed_tick25(slot.expiry,slot.step,false)
                if expiry and expiry<=at then
                    -- Recovery before an expiry can be cleared by native deactivation.
                    local first=mod._sms.fixed_tick25(math.max(recovery,prior+slot.step),slot.step,false)
                    if first and first<expiry and slot.balance<slot.capacity then
                        slot.balance=math.min(slot.capacity,slot.balance+1)
                        recovery=first+slot.cooldown;slot.recovery=recovery
                    end
                    expire_slot24(slot,expiry)
                    prior=math.max(prior,expiry-slot.step)
                end
            end
            local first=mod._sms.fixed_tick25(math.max(recovery,prior+slot.step),slot.step,false)
            if first and first<=at and slot.balance<slot.capacity then
                local interval=mod._sms.fixed_tick25(slot.cooldown,slot.step,false)
                if interval and interval>0 then
                    local count=math.min(slot.capacity-slot.balance,1+math.floor((at-first)/interval+1e-7))
                    slot.balance=slot.balance+count
                    slot.recovery=first+(count-1)*interval+slot.cooldown
                else slot.known=false end
            end
        end
        expire_slot24(slot,at)
        slot.at=at
    end
    local function exit_slot24(slot,at)
        advance_slot25(slot,at)
        local hits,aborted=slot.pending_hits,slot.pending_abort
        -- Unknown future collision is not a known miss. Keep the scalar
        -- balance unchanged, and do not authorize a new powered forecast.
        if (hits==nil and not (slot.class=='counted' and aborted==true)) or slot.class=='counted' and hits==0 and aborted==nil then
            if slot.live then slot.known=false end
        elseif slot.class=='counted' and slot.live and (aborted==true or hits and hits>0) then
            if slot.remaining==nil then slot.known=false
            else
                slot.remaining=math.max(0,slot.remaining-1)
                if slot.used~=nil then slot.used=slot.used+1 end
                slot.refresh_at=at
                if slot.duration then slot.expiry=at+slot.duration end
                expire_slot24(slot,at)
            end
        elseif (slot.class=='fold' or impact_class24(slot)) and hits and hits>0 then
            deactivate_slot25(slot)
        end
        if impact_class24(slot) then slot.hit_count=0 end
        slot.pending_exit=nil;slot.pending_enter=nil;slot.pending_hits=nil;slot.pending_abort=nil
        slot.window_exited=true
    end
    local function activate_slot25(slot,at,want,clear)
        advance_slot25(slot,at)
        if not slot.known then return end
        if not want then deactivate_slot25(slot);return end
        if slot.live and not slot.reactivate then
            if clear and slot.class=='counted' then slot.used=0;slot.remaining=slot.maximum end
            return
        end
        if slot.class=='impact_cooldown' then
            if not (slot.balance and slot.activation_debit and slot.balance>=slot.activation_debit
                and slot.cooldown and slot.duration) then slot.known=false;return end
            slot.balance=slot.balance-slot.activation_debit
            slot.recovery=at+slot.cooldown+slot.duration
        elseif slot.class=='impact' then slot.balance=0 end
        if impact_class24(slot) then slot.hit_count=0;slot.extra_triggered=false;slot.finish_hits=nil end
        if slot.class=='counted' and clear then slot.used=0;slot.remaining=slot.maximum end
        if slot.class=='counted' and (not slot.remaining or slot.remaining<=0) then slot.known=false;return end
        slot.live=true;slot.activation_at=at;slot.refresh_at=at
        slot.expiry=slot.duration and at+slot.duration or nil
    end
    function mod._sms.contact_slot_at24(source,at,departure)
        if type(source)~='table' then return nil end
        local slot=copy_slot24(source)
        if not scalar24(at) then
            slot.known=false
            return slot
        end
        local departing=scalar24(departure) and departure<=at
        local finish=slot.pending_finish
        if departing then finish=finish and math.min(finish,departure) or departure end
        local exit=slot.pending_exit
        -- Native finish now has observed hit/abort state for an entered
        -- current window. For a future departure the unseen contact stays UNKNOWN.
        if departing and departure==0 and slot.committed and slot.window_stage=='during_damage_window'
            and exit and slot.observed_hits~=nil and slot.observed_abort~=nil then
            slot.pending_hits=slot.observed_hits;slot.pending_abort=slot.observed_abort
        end
        if exit and finish then exit=math.min(exit,finish) end
        local activation=slot.pending_activation
        if activation and activation<=at then
            -- At the same tick as interruption, activation ordering is
            -- not guaranteed by a projection. Never grant speculative power.
            if not finish or activation<finish then
                activate_slot25(slot,activation,slot.activation_want,slot.activation_clear)
            elseif activation==finish then slot.known=false end
            slot.pending_activation=nil
        end
        if exit and exit<=at then
            if slot.pending_enter and exit<=slot.pending_enter then
                -- Interruption before (or ambiguous on) first entry. No
                -- fictional window exit; a same-tick entry is uncertain.
                if exit==slot.pending_enter and slot.live then slot.known=false end
                slot.pending_exit=nil;slot.pending_enter=nil;slot.pending_hits=nil;slot.pending_abort=nil
            else exit_slot24(slot,exit) end
        end
        -- Native finish only exits an entered window and may independently
        -- retire an impact mode on hit. Never debit the same window twice.
        if finish and finish<=at then
            if finish<(slot.at or 0)-1e-7 then slot.known=false
            else advance_slot25(slot,finish) end
            if impact_class24(slot) then
                if slot.finish_hits and slot.finish_hits>0 then deactivate_slot25(slot) end
                slot.hit_count=0;slot.finish_hits=nil
            end
            slot.pending_finish=nil;slot.pending_activation=nil
            slot.committed=false;slot.captured_power=nil
        end
        advance_slot25(slot,at)
        return slot
    end
    -- Native chain validation precedes the source action's same-tick fixed
    -- update, but weapon-special fixed_update precedes chain validation.
    -- This scalar view is only for projected condition checks (DEV24).
    function mod._sms.contact_slot_before_request26(source,at)
        if type(source)~='table' or not scalar24(at) or not scalar24(source.step) or source.step<=0 then return nil end
        local prior=source.at or 0
        if at<prior-1e-7 then return nil end
        if math.abs(at-prior)<=1e-7 then return copy_slot24(source) end
        local previous=at-source.step
        if previous<prior-1e-7 then return nil end
        local slot=mod._sms.contact_slot_at24(source,previous)
        if not slot then return nil end
        advance_slot25(slot,at)
        return slot
    end
    -- Force Sword finish callbacks write the departing action's START,
    -- after native chain validation. Keep it with the existing scalar slot.
    function mod._sms.contact_departure27(source,at,departure,ctx,name,start)
        local s=mod._sms.contact_slot_at24(source,at,departure)
        if not s then return nil end
        if ctx and ctx.force_sword_interval27 and (name=='action_melee_start_left' or name=='action_left_diagonal_light') then
            if not scalar24(start) then s.last_sweep_start27=nil
            else s.last_sweep_start27=start end
        end
        return s
    end
    function mod._sms.contact_slot_power24(slot)
        return slot and slot.known==true and slot.live==true
    end
    function mod._sms.capture_contact_slot24(ws,ctx,buffs)
        if type(ws)~='table' or type(ctx)~='table' then return nil end
        local template=ws.template
        local class=template and contact_classes24[template.weapon_special_class]
        if ctx.template_name=="crowbar_p1_m1" and mod._sms.native_manual_special_off18(template,ctx.template_name) then
            class="crowbar"
        end
        if not class then return nil end
        local slot=ws.slot_component
        local tweak=template.weapon_special_tweak_data or {}
        local s={class=class,known=slot~=nil and type(slot.special_active)=='boolean',
            live=slot~=nil and slot.special_active==true,at=0,step=ctx.fixed_step27,
            reactivate=tweak.allow_reactivation_while_active==true,
            clear_on_activate=tweak.clear_charges_on_activation==true}
        if not ctx.fixed_identity25 or not scalar24(s.step) or s.step<=0 then s.known=false end
        if class=='fold' then
            s.fold_charges=slot and slot.num_special_charges
            -- Selected folding shovel templates preserve their flag on
            -- unwield; other reason-dependent custom callbacks stay unknown.
            s.fold_custom=ctx.template_name=='ogryn_club_p1_m2' or ctx.template_name=='ogryn_club_p1_m3'
                or ctx.template_name=='combataxe_p3_m2' or ctx.template_name=='combataxe_p3_m3'
            if not s.fold_custom then s.known=false end
        elseif class=='impact_cooldown' then
            local resource=ctx.powered_resource146
            if resource and resource.class==template.weapon_special_class and scalar24(resource.balance)
                and scalar24(resource.maximum) and resource.maximum==1
                and scalar24(resource.activation_debit) and scalar24(resource.cooldown)
                and resource.cooldown>0 and scalar24(resource.recovery) then
                s.balance=resource.balance;s.capacity=resource.maximum
                s.activation_debit=resource.activation_debit;s.cooldown=resource.cooldown;s.recovery=resource.recovery
            else s.known=false end
        elseif class=='impact' then s.balance=slot and slot.num_special_charges end
        local duration=tweak.active_duration
        -- Folding Shovels never call WeaponSpecial.update_active from fixed_update.
        if class~='fold' and duration~=nil then
            if scalar24(duration) and duration>0 then
                s.duration=duration
                if s.live then
                    if scalar24(ctx.runtime_special_active_age21) then s.expiry=duration-ctx.runtime_special_active_age21
                    else s.known=false end
                end
            else s.known=false end
        end
        if class=='counted' then
            local base,extra,used=tweak.num_activations,buffs and buffs.weapon_special_max_activations,slot and slot.num_special_charges
            if scalar24(base) and scalar24(extra) and scalar24(used) then
                s.maximum=base+extra;s.used=used;s.remaining=math.max(0,s.maximum-used)
            else s.known=false end
        end
        if impact_class24(s) then
            local pc=_local_player_ctx_raw();local u=pc and pc.unit
            local weapon=u and ScriptUnit.has_extension(u,'weapon_system')
            local equipped=weapon and weapon._weapons and weapon._weapons[ws.slot]
            local impl=equipped and equipped.weapon_special_implementation
            local ude=u and ScriptUnit.has_extension(u,'unit_data_system')
            local ok,hits,extra,keyword=pcall(function()
                if not (ude and impl and equipped.weapon_template==template and weapon._unit_data_extension==ude
                    and impl._weapon_extension==weapon and slot==ude:read_component(ws.slot)
                    and ws.action==ude:read_component('weapon_action')
                    and impl._inventory_slot_component==ude:write_component(ws.slot)) then return end
                local be=impl._buff_extension
                local keyword=be and type(be.has_keyword)=='function' and be:has_keyword('weapon_special_extra_explosion_on_hit_armor')
                return impl._num_hit_enemies,impl._extra_explosion_triggered,keyword
            end)
            if ok and scalar24(hits) and hits>=0 then
                s.hit_count=hits
                if type(keyword)=='boolean' then s.extra_keyword=keyword end
                if extra==nil or type(extra)=='boolean' then s.extra_triggered=extra==true else s.known=false end
            elseif s.live then s.known=false end
        end
        local sweep=ctx.committed_sweep23
        if sweep and sweep.action==ctx.root_action and sweep.slot==ws.slot and sweep.template==ctx.template_name
            and sweep.clock==ws.clock_generation and sweep.simulation==ws.action_simulation_generation
            and sweep.context==ws.action_context_id146 and sweep.start==ws.action_start_t then
            s.captured_power=sweep.powered
            s.committed=true;s.committed_action=sweep.action;s.committed_start=sweep.relative_start
            s.window_stage=sweep.stage;s.observed_hits=sweep.hits;s.observed_abort=sweep.aborted
            if scalar24(sweep.native_end) and scalar24(s.step) and s.step>0 then
                s.pending_finish=mod._sms.fixed_tick25(sweep.native_end,s.step,true)
            end
            local a=template.actions[sweep.action]
            if impact_class24(s) then s.finish_hits=sweep.hits end
            -- Already-exited/sticky native windows must never be debited again.
            -- Neither window exit, penetration stop nor sticky finish can
            -- change the Crowbar mode. Only a native manual_toggle can.
            if class=='crowbar' then return s end
            if not sweep.sticky and sweep.stage~='after_damage_window' and a and scalar24(sweep.relative_start)
                and scalar24(a.damage_window_end) and scalar24(ctx.time_scale27) then
                local enter,exit,finish=mod._sms.contact_window25(a,sweep.relative_start,ctx.time_scale27,ctx)
                s.pending_enter=sweep.stage=='during_damage_window' and scalar24(s.step) and -s.step or enter
                s.pending_exit=exit;s.pending_finish=s.pending_finish or finish
                if not exit or exit<0 then s.known=false;s.pending_exit=nil end
                if scalar24(sweep.hits) and sweep.hits>0 or sweep.aborted==true then
                    s.pending_hits=sweep.hits;s.pending_abort=sweep.aborted
                else
                    -- Remaining current sweep may still hit. No absence receipt.
                    s.pending_hits=nil;s.pending_abort=sweep.aborted==true and true or nil
                end
            elseif not sweep.sticky and sweep.stage~='after_damage_window' and s.live then
                s.known=false
            end
        end
        return s
    end
    function mod._sms.contact_setup25(source,action,ctx,start,scale)
        if type(source)~='table' or type(action)~='table' or type(ctx)~='table'
            or not scalar24(start) or not scalar24(scale) or scale<=0
            or not scalar24(source.step) or source.step<=0 then return nil end
        local s=copy_slot24(source)
        local kind=action.kind
        local total=action.total_time
        if (not scalar24(total) and total~=math.huge) or total<=0 then return nil end
        local duration=total/scale
        if kind=='toggle_special' and s.live and scalar24(action.total_time_deactivate) then
            duration=action.total_time_deactivate/scale
        end
        s.pending_finish=duration<math.huge and mod._sms.fixed_tick25(start+duration,s.step,true) or nil
        if kind=='activate_special' or kind=='toggle_special' then
            if not s.pending_finish then return nil end
            if not s.known then return nil end
            local want=kind=='activate_special' or not s.live
            local trigger=want and action.activation_time or action.deactivation_time
            if not scalar24(trigger) or trigger<0 then return nil end
            -- Native ActionUtility clamps activation_time itself (not time
            -- divided by action scale). It fires on the exact selected tick.
            local offset=math.floor(trigger/s.step+.5)*s.step
            if offset<0 or start+offset>=s.pending_finish then return nil end
            -- Combat folding axes have a native zero activation_time.
            -- A future native transition precedes weapon fixed_update in
            -- the pinned system order; current equal-tick ambiguity remains
            -- an observed-state boundary, never a duplicate activation.
            if offset==0 and start==0 and not (s.class=='crowbar' and kind=='toggle_special'
                and want and trigger==0) then return nil end
            s.pending_activation=start+offset;s.activation_want=want
            s.activation_clear=kind=='activate_special' and (s.reactivate or s.clear_on_activate)
        elseif kind~='windup' and kind~='windup_heavy' and kind~='block_windup' and kind~='block' and kind~='push' then
            return nil
        end
        -- Non-sweep transitions with special-specific automatic activation
        -- or deactivation are not this simple setup contract.
        if action.activate_special_during_windup or action.activate_special_during_sweep
            or action.toggle_special_off_during_sweep then return nil end
        return s
    end
    function mod._sms.contact_current_setup25(source,action,ctx,sample)
        if type(source)~='table' then return nil end
        local s=copy_slot24(source)
        if type(action)~='table' or type(ctx)~='table' or type(sample)~='table'
            or not scalar24(ctx.root_exact_elapsed24) or type(sample.powered)~='boolean' then s.known=false;return s end
        local start=-ctx.root_exact_elapsed24
        local want=action.kind=='activate_special' or not sample.powered
        local trigger=want and action.activation_time or action.deactivation_time
        if not scalar24(trigger) or not scalar24(s.step) or s.step<=0 then s.known=false;return s end
        local at=start+math.floor(trigger/s.step+.5)*s.step
        s.pending_finish=mod._sms.fixed_tick25(ctx.root_native_end25,s.step,true)
        -- Past triggers are represented by the sampled current live slot.
        -- Equal current tick is ambiguous; do not repeat or grant activation.
        if at>1e-7 and s.pending_finish and at<s.pending_finish then
            s.pending_activation=at;s.activation_want=want
            s.activation_clear=action.kind=='activate_special' and (s.reactivate or s.clear_on_activate)
        elseif math.abs(at)<=1e-7 then s.known=false end
        return s
    end
    function mod._sms.contact_slot_key25(slot)
        if type(slot)~='table' then return '' end
        local fields={'class','known','live','at','remaining','used','maximum','expiry','refresh_at','activation_at',
            'balance','capacity','recovery','hit_count','extra_triggered','finish_hits','fold_charges',
            'pending_enter','pending_exit','pending_hits','pending_abort','pending_finish','pending_activation',
            'activation_want','activation_clear','captured_power','committed','committed_start','committed_action',
            'window_stage','observed_hits','observed_abort','window_exited','extra_keyword','conditional',
            'step','duration','cooldown','activation_debit','reactivate','clear_on_activate','fold_custom','last_sweep_start27'}
        local parts={};for i,k in ipairs(fields) do parts[i]=tostring(slot[k]) end
        return table.concat(parts,'|')
    end
    local HazardProp24=require('scripts/utilities/level_props/hazard_prop')
    function mod._sms.contact_slot_hit24(source,action,powered,ctx,pred,start,contact,scale)
        if type(source)~='table' then return nil end
        local s=copy_slot24(source)
        if type(action)~='table' or type(ctx)~='table' then s.known=false;return s end
        local current=source.committed and source.committed_start==start
        s.captured_power=powered==true;s.committed=current==true;s.conditional=true
        s.window_exited=false
        if not current then s.window_stage=nil;s.observed_hits=nil;s.observed_abort=nil end
        if action.kind~='sweep' then
            return mod._sms.contact_slot_at24(s,contact)
        end
        if not scalar24(start) or not scalar24(contact) or not scalar24(scale) or scale<=0 then
            s.known=false;return s
        end
        if current and s.pending_exit and contact<=s.pending_exit then
            -- Native _update_sweep processes the final overlap before exit.
            advance_slot25(s,contact)
        else s=mod._sms.contact_slot_at24(s,contact) end
        local target=ctx.targets and ctx.targets[1] or ctx.status
        local u=target and target.unit
        -- A source-qualified hit hypothesis, not a received hit. Unknown
        -- geometry/collision is never a paid activation or confirmed miss.
        local prealive=u and ALIVE[u] and HEALTH_ALIVE[u]
        local evidence=pred and (pred.exact==true) and (pred.expected or pred.raw or 0)>0
            and prealive and target.visible~=false and ctx.reticle_checked==true
            and ctx.status and ctx.status.unit==u and ctx.status.reachable~=false
        local breed=evidence and _breed(u)
        local character=breed and (Breed.is_character(breed) or Breed.count_as_character(breed))
        local hits=evidence and character and ((current and s.pending_hits or 0)+1) or nil
        local aborted=evidence and pred.forced_abort22==true or nil
        if evidence and s.class=='counted' then
            -- Native callback refreshes timestamp on pre-hit alive even
            -- when inactive. That never reactivates the flag.
            s.refresh_at=contact
            if s.live and s.duration then s.expiry=contact+s.duration end
        elseif evidence and s.known and s.live and s.class=='warp' then
            local ok,hazard,active=pcall(HazardProp24.status,u)
            if ok and breed and (not hazard or active) then deactivate_slot25(s)
            elseif not ok or not breed then s.known=false end
        elseif s.live and s.class=='warp' then s.known=false end
        if impact_class24(s) then
            -- Native process_hit gets a provisional positive count even when
            -- ActionSweep will not increment its living-character count.
            s.hit_count=evidence and ((current and s.finish_hits or 0)+1) or nil
            s.finish_hits=hits or (current and s.finish_hits or nil)
            if evidence and s.live and s.extra_triggered~=true then
                -- Same selected keyword and native body armor predicate.
                -- This is only the conditional class flag, not an explosion receipt.
                if s.extra_keyword==true and breed then
                    local ok,armor=pcall(Armor.armor_type,u,breed)
                    if ok and armor~=nil then
                        if armor=='armored' or armor=='super_armor' then s.extra_triggered=true end
                    else s.extra_triggered=nil end
                elseif s.extra_keyword~=false then s.extra_triggered=nil end
            end
        end
        -- Warp also owns an action terminal even though it has no exit debit.
        if s.class=='warp' or s.class=='crowbar' then
            local _,_,finish=mod._sms.contact_window25(action,start,scale,ctx)
            s.pending_finish=current and s.pending_finish or finish
        end
        if s.class=='counted' or s.class=='fold' or impact_class24(s) then
            local enter,exit,finish=mod._sms.contact_window25(action,start,scale,ctx)
            if not exit then s.known=false;return s end
            local single=type(action.sweeps)=='table' and #action.sweeps==1
            local sticky=pred and pred.sticky_contact22
            s.pending_enter=current and s.pending_enter or enter
            s.pending_finish=current and s.pending_finish or finish
            s.pending_exit=(sticky or single and aborted) and contact or math.max(contact,exit)
            if sticky and not scalar24(sticky.duration) then s.known=false;return s end
            if sticky and s.pending_finish then s.pending_finish=math.max(s.pending_finish,contact+sticky.duration) end
            s.pending_hits=hits or (current and s.pending_hits or nil)
            s.pending_abort=aborted or (current and s.pending_abort or nil)
            -- An unsupported collision cannot authorize further power. The
            -- ordinary no-hit/no-abort case retains the count until expiry.
            if not evidence and s.live then s.known=false end
            if s.pending_exit<=contact then s=mod._sms.contact_slot_at24(s,contact) end
        end
        return s
    end

    function mod._sms.special_behavior(edge, action, actions, ctx)
        if not edge or (edge.kind ~= "special" and edge.kind ~= "special_hold") then return nil end
        if type(action) ~= "table" then return "unknown" end
        local rules=mod._sms.weapon_exceptions
        local native_class=rules and rules.native_special_class146 and rules.native_special_class146(action)
        if native_class=='projectile' then
            -- The existing DualShivsThrow owner performs native charge,
            -- target/LOS, input, fire-time and manual-override checks. A
            -- generic melee activation must not compete for that special.
            return 'utility'
        end
        if native_class=='utility' or native_class=='attack_windup' or native_class=='guard' then
            -- No unpaired special key: this is an intermediate attack-start
            -- node. The complete powered L/H lane is owned by decision_edges.
            return 'utility'
        end
        local desc = mod._sms.action_descriptor(action, edge.action_name)
        local kind = string.lower(tostring(action.kind or ""))
        if ctx and ctx.persistent_mode_after_action18 and native_class=="toggle" then
            if ctx.template_name=="crowbar_p1_m1" and kind=="toggle_special"
                and (edge.action_name=="action_special_activate_1" or edge.action_name=="action_special_activate_2") then
                return "mode_toggle"
            end
            -- R17: the Saw coating is a two-way persistent mode; its single
            -- native toggle switches ON and OFF (manual_toggle).
            if ctx.template_name=="saw_p1_m1" and kind=="toggle_special"
                and edge.action_name=="action_special_coating_toggle"
                and type(ctx.runtime_special_active)=="boolean" then
                return "mode_toggle"
            end
            return ctx.runtime_special_active and "utility" or "activation"
        end

        -- Transonic's stance toggle animation is named `attack_special_parry`/`parry_finished`.
        -- Weapon semantics must win over animation vocabulary or the actual stance edge is discarded.
        if mod._sms.is_transonic_mode_template(ctx)
            and (string.find(tostring(edge.action_name or ""), "action_special_activate", 1, true)
                or string.find(tostring(edge.action_name or ""), "action_special_deactivate", 1, true)
                or string.find(kind, "toggle_special", 1, true)) then
            return "mode_toggle"
        end

        if string.find(desc, "parry", 1, true) then return "parry" end
        -- A defensive special hold/block is not a power-up. Ogryn Slab Shields
        -- and shield-mauls must not repeatedly press the hold as an offensive setup.
        -- Their parry path is already owned by SmartDefense.
        if kind == "block" or kind == "block_windup" then return "utility" end
        if _melee_action_direct_damage(action) then return "direct" end

        -- Paired Transonic Blades use Special as a persistent mode selector, not a one-shot
        -- energise/rev transaction. The exact L/H path still comes from the live action graph.
        if mod._sms.is_transonic_mode_template(ctx) then return "mode_toggle" end

        -- Explicit stance/attunement actions are persistent mode changes.
        if mod._sms._contains_any(desc, { "switch", "attun", "stance", "mode" })
            or (action.kind == "block" and mod._sms.has_attack_continuation(action)) then
            return "mode_toggle"
        end

        -- Fatshark calls many real power activations `toggle_special`. Power Maul is a concrete
        -- example: activation_time + charge gate, while powered attacks change damage type and
        -- enable chain lightning. Treat these as one-way activation/setup, never as "toggle off".
        local powered_effect = mod._sms.weapon_special_effect_score(actions) > 0
        local charge_gated = ctx and (tonumber(ctx.special_charge_required) or 0) > 0 or false
        if kind == "toggle_special" or kind == "toggle_special_with_block" then
            -- Arc Maul's native special_active is persistent. A second special press deactivates it.
            if ctx and ctx.runtime_special_active == true then
                if mod._sms.is_arc_maul_template(ctx) then return "deactivation" end
                -- A powered Power Sword/Force Sword can be switched OFF by the
                -- same native action. It is not another offensive activation.
                -- Without an explicit deactivation policy, fail closed.
                if powered_effect or charge_gated then return "utility" end
            end
            if powered_effect or charge_gated then return "activation" end
            return "mode_toggle"
        end

        if string.find(kind, "activate_special", 1, true)
            or string.find(kind, "rev", 1, true)
            or string.find(kind, "charge", 1, true)
            or action.activation_time ~= nil
            or powered_effect then
            return "activation"
        end

        return "unknown" -- alpha: unknown utility must not become an activation
    end

    function mod._sms.action_features(action, special_active, armor_type)
        -- A retired graph can lose an action before an optional consumer
        -- finishes. Never use nil as a table key or cache an unknown action.
        if type(action)~='table' then
            return {direct=false,attack=0,impact=0,cleave_attack=0,cleave_impact=0,
                armor=0,stagger=0,profile_count=0,special_variant=false,special_effect=0,
                chain_attack=0,chain_impact=0,aoe=0,reach=0,hit_delay=math.huge,unknown_action27=true}
        end
        local cache = mod._sms.feature_cache[action]
        if not cache then cache = {}; mod._sms.feature_cache[action] = cache end
        local lane=special_active==true and 'special50' or 'normal50'
        local by_armor=cache[lane]
        if not by_armor then by_armor={};cache[lane]=by_armor end
        local cache_key=armor_type or false
        if by_armor[cache_key] then return by_armor[cache_key] end
        local f = {
            direct = _melee_action_direct_damage(action), attack = 0, impact = 0, cleave_attack = 0,
            cleave_impact = 0, armor = 0, stagger = 0, profile_count = 0, special_variant = false, special_effect = 0, chain_attack = 0, chain_impact = 0,
            aoe = 0, reach = mod._sms.action_reach(action), hit_delay = math.huge,
            damage_type = action and action.damage_type or nil,
        }
        if type(action) ~= "table" then return f end
        local named_special = mod._sms.named_special_profile(action)
        local ok_n, n = pcall(mod._sms_Action.num_damage_templates, action)
        n = ok_n and math.max(1, tonumber(n) or 1) or 1
        for i = 1, n do
            local ok_p, normal, special = pcall(mod._sms_Action.damage_template, action, i)
            if ok_p then
                if special ~= nil and normal ~= nil and special ~= normal then f.special_variant = true end
                if named_special ~= nil and named_special ~= normal then f.special_variant = true end
                local profile
                if special_active then
                    profile = special or ((i == 1) and named_special or nil) or normal
                else
                    profile = normal or special
                end
                if profile then
                    local pf = mod._sms.profile_features(profile, armor_type)
                    f.attack = f.attack + pf.attack
                    f.impact = f.impact + pf.impact
                    f.cleave_attack = f.cleave_attack + pf.cleave_attack
                    f.cleave_impact = f.cleave_impact + pf.cleave_impact
                    f.armor = f.armor + pf.armor
                    f.stagger = f.stagger + pf.stagger
                    f.profile_count = f.profile_count + 1
                end
            end
            local ok_e, explosion = pcall(mod._sms_Action.explosion_template, action, i)
            if ok_e and explosion ~= nil then f.aoe = f.aoe + 1 end
        end
        if f.profile_count > 1 then
            local d = f.profile_count
            f.attack, f.impact = f.attack / d, f.impact / d
            f.cleave_attack, f.cleave_impact = f.cleave_attack / d, f.cleave_impact / d
            f.armor, f.stagger = f.armor / d, f.stagger / d
        end
        local semantic_special = mod._sms.action_special_effect_score(action)
        if semantic_special > 0 then f.special_variant = true end
        if special_active and semantic_special > 0 then
            f.special_effect = semantic_special
            if action.damage_type_special_active ~= nil and action.damage_type_special_active ~= action.damage_type then
                f.damage_type = action.damage_type_special_active
            end
            -- DEV35: ActionWeaponShout runs no ActionSweep chain setup;
            -- its declared chain settings are not shout damage.
            local shout35 = action.kind == "weapon_shout"
            if action.trigger_chain_while_special_active_only == true and not shout35 then f.aoe = f.aoe + 0.75 end
            if action.weapon_chain_lightning_template ~= nil and not shout35 then f.aoe = f.aoe + 1.25 end
            local chain = not shout35 and action.chain_damage_settings or nil
            local chain_profile = type(chain) == "table" and chain.damage_profile or nil
            if type(chain_profile) == "table" then
                local cpf = mod._sms.profile_features(chain_profile, armor_type)
                f.chain_attack = cpf.attack
                f.chain_impact = cpf.impact + cpf.stagger * 2
                f.aoe = f.aoe + 1.0
            end
        end

        local ok_power, power = pcall(mod._sms_Action.power_level, action, 1)
        if ok_power and tonumber(power) then f.attack = f.attack + tonumber(power) * 0.04 end
        f.aoe = f.aoe + math.max(0, (type(action.sweeps) == "table" and #action.sweeps or 0) - 1) * 0.25
        if tonumber(action.push_radius) and tonumber(action.push_radius) > 0 then f.aoe = f.aoe + 0.75 end
        if action.kind == "push" then f.stagger, f.aoe = f.stagger + 2.5, f.aoe + 1.0 end
        f.hit_delay=mod._sms.event_delay142(action,1,special_active) or math.huge
        by_armor[cache_key] = f
        return f
    end

    function mod._sms.weapon_has_special_damage(actions)
        if mod._sms.special_cap_cache[actions] ~= nil then return mod._sms.special_cap_cache[actions] == true end
        if mod._sms.weapon_special_effect_score(actions) > 0 then
            mod._sms.special_cap_cache[actions] = true
            return true
        end
        for _, action in pairs(actions or {}) do
            if type(action) == "table" then
                local ok_n, n = pcall(mod._sms_Action.num_damage_templates, action)
                n = ok_n and math.max(1, tonumber(n) or 1) or 1
                for i = 1, n do
                    local ok_p, normal, special = pcall(mod._sms_Action.damage_template, action, i)
                    if ok_p and special ~= nil and normal ~= nil and special ~= normal then
                        mod._sms.special_cap_cache[actions] = true
                        return true
                    end
                end
            end
        end
        mod._sms.special_cap_cache[actions] = false
        return false
    end

    function mod._sms.special_setup(action, actions, edge)
        if type(action) ~= "table" then return false end
        if edge then return mod._sms.special_behavior(edge, action, actions, nil) == "activation" end
        if _melee_action_direct_damage(action) then return false end
        local desc = mod._sms.action_descriptor(action, nil)
        if string.find(desc, "parry", 1, true) then return false end
        if mod._sms._contains_any(desc, { "switch", "attun", "stance", "mode" }) then return false end
        local kind = string.lower(tostring(action.kind or ""))
        return string.find(kind, "activate_special", 1, true) ~= nil
            or string.find(kind, "rev", 1, true) ~= nil
            or string.find(kind, "charge", 1, true) ~= nil
            or action.activation_time ~= nil
            or mod._sms.weapon_has_special_damage(actions)
            or (action.kind ~= "block" and action.kind ~= "push")
    end

    local function charging_projection146(ws,slot)
        local owner=_local_player_ctx_raw()
        local unit=owner and owner.unit
        if not unit then return end
        local ok,result=pcall(function()
            local weapon=ScriptUnit.has_extension(unit,"weapon_system")
            local ude=ScriptUnit.has_extension(unit,"unit_data_system")
            local buff=ScriptUnit.has_extension(unit,"buff_system")
            if not weapon or not ude or not buff or weapon._unit_data_extension~=ude
                or ws.action~=ude:read_component("weapon_action") or slot~=ude:read_component(ws.slot) then return end
            local charge=weapon:charge_template()
            local heat=charge and charge.overheat_overtime
            local component=ude:read_component("action_module_charge")
            local stats=buff:stat_buffs()
            local level=component and component.charge_level
            local percentage=slot.overheat_current_percentage
            local state=slot.overheat_state
            local function observed(number)
                return type(number)=="number" and number>=0 and number<math.huge
            end
            if not heat or not stats or not observed(level) or not observed(percentage) or percentage>1
                or not observed(heat.overheat_percent) or not observed(heat.full_charge_overheat_percent)
                or not observed(heat.charge_duration) or heat.charge_duration==0
                or not observed(stats.overheat_amount) or not observed(stats.overheat_immediate_amount)
                or not observed(stats.overheat_over_time_amount) or type(state)~="string" then return end
            local full=level>=1
            local rising=full and heat.full_charge_overheat_percent or heat.overheat_percent/heat.charge_duration
            return {class="WeaponSpecialCharging",balance=percentage,heat_state=state,
                heat_rate=rising*stats.overheat_amount*stats.overheat_over_time_amount,
                sweep_heat=heat.overheat_percent*stats.overheat_amount*stats.overheat_immediate_amount
                    *(heat.use_charge and level or 1),
                soft_lockout=buff:has_keyword("use_overheat_soft_lockout"),
                lockout_enabled=ws.template.overheat_configuration.lockout_enabled==true}
        end)
        if ok then return result end
    end

    local function cooldown_projection146(ws,slot,template,charges,maximum,cost)
        local tweak=template.weapon_special_tweak_data
        local cooldown,duration=tweak.cooldown,tweak.active_duration
        if type(cooldown)~="number" or not (cooldown>0 and cooldown<math.huge)
            or type(duration)~="number" or not (duration>0 and duration<math.huge)
            or cost<=0 or cost>maximum then return end
        local owner=_local_player_ctx_raw()
        local unit=owner and owner.unit
        local weapon=unit and ScriptUnit.has_extension(unit,"weapon_system")
        local equipped=weapon and weapon._weapons and weapon._weapons[ws.slot]
        local implementation=equipped and equipped.weapon_special_implementation
        local ude=unit and ScriptUnit.has_extension(unit,"unit_data_system")
        local registered=ude and implementation and equipped.weapon_template==template
            and weapon._unit_data_extension==ude and implementation._weapon_extension==weapon
            and slot==ude:read_component(ws.slot) and ws.action==ude:read_component("weapon_action")
            and implementation._inventory_slot_component==ude:write_component(ws.slot)
        local fixed=ws.action_now_t
        local recovery=registered and implementation._next_charge_recovery_time
        if type(fixed)=="number" and fixed>=0 and fixed<math.huge
            and type(recovery)=="number" and recovery>=0 and recovery<math.huge then
            recovery=math.max(0,recovery-fixed)
        else
            recovery=nil
        end
        return {class=template.weapon_special_class,balance=charges,maximum=maximum,
            activation_debit=cost,cooldown=cooldown,recovery=recovery,active_duration=duration}
    end

    local default_wave_kill_charges146={captain=10,elite=2,monster=10,ogryn=2,special=2}

    function mod._sms.wave_kill_value146(resource,unit)
        local breed=_breed(unit)
        if not Breed.is_character(breed) then return 0 end
        local amount=0
        for tag,value in pairs(resource.kill_charges) do
            if breed.tags and breed.tags[tag] then amount=amount+value end
        end
        return math.max(resource.default_kill_charges,amount)
    end

    function mod._sms.hammer_contact_target146(unit)
        if not unit or not ALIVE[unit] or not HEALTH_ALIVE[unit] then return end
        local breed=_breed(unit)
        return {character=Breed.is_character(breed) or Breed.count_as_character(breed),
            tags=breed and breed.tags, hazard=not not ScriptUnit.has_extension(unit,"hazard_prop_system")}
    end

    local function wave_projection146(ws,slot,template,charges)
        local tweak=template.weapon_special_tweak_data
        if type(tweak)~="table" then return end
        local duration,interval,debit,maximum=tweak.active_duration,tweak.charge_remove_time,
            tweak.num_charges_to_remove,tweak.max_charges
        if not (type(duration)=="number" and duration>0 and duration<math.huge
            and type(interval)=="number" and interval>0 and interval<math.huge
            and type(debit)=="number" and debit>0 and debit<math.huge
            and type(maximum)=="number" and maximum>0 and maximum<math.huge
            and type(charges)=="number" and charges>=0 and charges<=maximum
            and tweak.clear_charges_on_activation==true) then return end
        -- Both FGS marks have an actual low tier at zero. Bind the readback
        -- to the currently registered equipment; an unknown balance is not zero.
        local owner=_local_player_ctx_raw()
        local unit=owner and owner.unit
        local weapon=unit and ScriptUnit.has_extension(unit,"weapon_system")
        local ude=unit and ScriptUnit.has_extension(unit,"unit_data_system")
        local equipped=weapon and weapon._weapons and weapon._weapons[ws.slot]
        local implementation=equipped and equipped.weapon_special_implementation
        if not (ude and implementation and equipped.weapon_template==template
            and weapon._unit_data_extension==ude and implementation._weapon_extension==weapon
            and ws.slot==ude:read_component("inventory").wielded_slot
            and slot==ude:read_component(ws.slot) and ws.action==ude:read_component("weapon_action")
            and implementation._inventory_slot_component==ude:write_component(ws.slot)
            and type(slot.special_active)=="boolean" and slot.num_special_charges==charges) then return end
        local now,remove_at=ws.action_now_t,slot.special_charge_remove_at_t
        local decay=type(now)=="number" and now>=0 and now<math.huge
            and type(remove_at)=="number" and remove_at>=0 and remove_at<math.huge
            and math.max(0,remove_at-now) or nil
        if charges>0 and decay==nil then return end
        local activated_at=slot.special_active_start_t
        local expires
        if slot.special_active==true and type(activated_at)=="number" and activated_at>=0
            and type(now)=="number" and now>=activated_at and now<math.huge then
            expires=math.max(0,activated_at+duration-now)
        end
        local buff=expires and expires>0 and ScriptUnit.has_extension(unit,"buff_system")
        local buffs=buff and buff.buffs and buff:buffs()
        local levels=tweak.slash_settings and tweak.slash_settings.levels
        local armed
        if buffs and levels then
            for i=1,#buffs do
                local instance=buffs[i]
                local native=instance:template()
                for tier,settings in pairs(levels) do
                    if native.name==settings.buff_to_add then
                        local context=instance:template_context()
                        local started=instance:start_time()
                        local window=native.active_duration
                        if context.item_slot_name==ws.slot and type(started)=="number" and started>=activated_at
                            and type(window)=="number" and started+window>now then
                            armed=tier
                            expires=math.min(expires,started+window-now)
                        end
                        break
                    end
                end
                if armed then break end
            end
        end
        return {class=template.weapon_special_class,balance=charges,maximum=maximum,
            template_name=template.name,slot=ws.slot,context=ws.action_context_id146,
            start=ws.action_start_t,clock=ws.clock_generation,simulation=ws.action_simulation_generation,
            owner_epoch=mod._intent_epoch or 0,
            clear_on_activation=true,active_duration=duration,armed=armed,expires=expires,
            decay=decay,decay_interval=interval,decay_debit=debit,
            kill_charges=tweak.breed_tag_charges or default_wave_kill_charges146,
            default_kill_charges=tweak.default_num_charges_to_add or 1}
    end

    local function hammer_projection146(ws,slot,tweak)
        if type(tweak)~="table" then return end
        local duration,extra=tweak.active_duration,tweak.special_active_hit_extra_time
        if not (type(duration)=="number" and duration>0 and duration<math.huge
            and type(extra)=="number" and extra>=0 and extra<math.huge) then return end
        local fixed,started=ws.action_now_t,slot.special_active_start_t
        local expires
        if slot.special_active==true and type(started)=="number" and started>=0
            and type(fixed)=="number" and fixed>=started and fixed<math.huge then
            expires=math.max(0,started+duration-fixed)
        end
        local finish_hits
        local action=ws.template.actions and ws.template.actions[ws.action_name]
        if slot.special_active==true and action and action.kind=="sweep" then
            local owner=_local_player_ctx_raw()
            local timing=mod._sms.action_timing
            if owner and timing and timing.sweep_state143 then
                local _,_,_,hits=timing.sweep_state143(ws,owner)
                finish_hits=hits
            end
        end
        return {expires=expires,extra=extra,finish_hits=finish_hits,disorientation=tweak.disorientation_type,
            only_abort=tweak.only_deactive_on_abort==true}
    end

    -- DEV34: a template with no weapon special class and no special tweak
    -- (Ogryn 2h hammer, Eviscerator chainsword_2h_p2_m1) has an unmetered
    -- weapon_extra lane; the slot's default zero charges are not a budget.
    function mod._sms.unmetered_lane_dev34(template)
        return type(template)=='table' and template.weapon_special_class==nil
            and template.weapon_special_tweak_data==nil and type(template.actions)=='table'
    end

    function mod._sms.runtime_special_state(ws,project)
        local slot = ws and ws.slot_component or nil
        local template = ws and ws.template or nil
        local tweak = template and template.weapon_special_tweak_data or nil
        -- Cooldown-charge weapons such as powersword_p3_m1 consume charges directly on the
        -- alternate attack lane and do not expose num_charges_to_activate.
        local required = type(tweak) == "table" and (tonumber(tweak.num_charges_to_activate)
            or tonumber(tweak.num_charges_to_consume_on_activation)) or nil
        local charges = slot and tonumber(slot.num_special_charges) or nil
        local max_charges = slot and tonumber(slot.max_num_special_charges) or nil
        -- Live slot.max_num_special_charges is zero on Arc Maul p3 in DT 1.13.3,
        -- while its template explicitly defines max_charges=40. Zero is not a capacity.
        if (max_charges == nil or max_charges <= 0) and type(tweak) == "table" then
            max_charges = tonumber(tweak.max_num_charges) or tonumber(tweak.max_charges)
        end
        local charge_gated = required ~= nil and required > 0
        local ready = true
        local wave=template and template.weapon_special_class=="WeaponSpecialKillCountCharges"
            and (template.name=="forcesword_2h_p1_m1" or template.name=="forcesword_2h_p1_m2")
        if wave then
            ready=type(charges)=="number" and charges>=0 and type(max_charges)=="number"
                and max_charges<math.huge and charges<=max_charges and slot.num_special_charges==charges
        elseif charge_gated then
            ready = required < math.huge and charges ~= nil and charges < math.huge and charges >= required
        end
        local resource
        if project and template and template.weapon_special_class=="WeaponSpecialCharging"
            and slot and slot.special_active==true then
            resource=charging_projection146(ws,slot)
        elseif project and slot and template and template.weapon_special_class=="WeaponSpecialKillCountCharges"
            and (template.name=="forcesword_2h_p1_m1" or template.name=="forcesword_2h_p1_m2") then
            resource=wave_projection146(ws,slot,template,charges)
            ready=resource~=nil
        elseif project and template and slot and charge_gated and charges and charges>=0
            and max_charges and max_charges<math.huge and charges<=max_charges then
            local class=template.weapon_special_class
            if class=="WeaponSpecialHitCharges" and template.name=="powermaul_p3_m1" and slot.special_active==true then
                local sweep=tweak.num_charges_to_consume_on_sweep
                local shout=tweak.num_charges_to_consume_on_special_active_shout
                if type(sweep)=="number" and sweep>0 and sweep<math.huge
                    and type(shout)=="number" and shout>=0 and shout<math.huge then
                    resource={class=class,balance=charges,active_minimum=sweep,
                        sweep_debit=sweep,shout_debit=shout,
                        activation_debit=tweak.num_charges_to_consume_on_activation or 0}
                end
            elseif class=="WeaponSpecialBlockCharges" and required<math.huge
                and (template.name=="powermaul_shield_p1_m1" or template.name=="powermaul_shield_p1_m2") then
                resource={class=class,balance=charges,activation_debit=required}
            elseif class=="WeaponSpecialCooldownCharges" and template.name=="powersword_p3_m1"
                or class=="WeaponSpecialExplodeOnImpactCooldown"
                    and (template.name=="ogryn_powermaul_p1_m1" or template.name=="powermaul_2h_p1_m2") then
                if max_charges==tonumber(slot.max_num_special_charges) then
                    resource=cooldown_projection146(ws,slot,template,charges,max_charges,required)
                end
            end
        end
        return {
            charges = charges,
            max_charges = max_charges,
            required = required,
            charge_gated = charge_gated,
            ready = ready,
            resource=resource,
            hammer=project and slot and template and template.weapon_special_class=="WeaponSpecialSelfDisorientation"
                and (template.name=="thunderhammer_2h_p1_m1" or template.name=="thunderhammer_2h_p1_m2")
                and hammer_projection146(ws,slot,tweak) or nil,
            heat_state=template and slot and template.weapon_special_class=="WeaponSpecialCharging"
                and slot.overheat_state or nil,
        }
    end

    function mod._sms.forecast_health49(unit)
        if not unit or not HEALTH_ALIVE[unit] then return nil end
        if mod.smart_api and mod.smart_api.forecast_native then
            local hp=mod.smart_api:forecast_native(unit,'health_system','current_health')
            return type(hp)=='number' and hp>0 and hp or nil
        end
        return mod._sms.target_health(unit)
    end
    function mod._sms.target_health(unit)
        if not unit or not HEALTH_ALIVE[unit] then return nil end
        local ok_e, he = pcall(ScriptUnit.has_extension, unit, "health_system")
        if not ok_e or not he or type(he.current_health) ~= "function" then return nil end
        local ok_h, hp = pcall(he.current_health, he)
        hp = ok_h and tonumber(hp) or nil
        if hp and hp > 0 then return hp end
        return nil
    end

    function mod._sms._damage_type_for(action, profile, special_active, sweep_index)
        -- PushAttack selects the type from the same inner/outer branch as
        -- its profile; neither action.damage_type nor profile.damage_type
        -- represents that native association. Shared ambiguous profiles
        -- need a branch witness and must remain unclassified.
        if action and action.kind=='push' then
            local inner=profile~=nil and profile==action.inner_damage_profile
            local outer=profile~=nil and profile==action.outer_damage_profile
            if inner and outer and action.inner_damage_type~=action.outer_damage_type then return nil end
            local push_type=inner and action.inner_damage_type or outer and action.outer_damage_type
            if inner or outer then return type(push_type)=='string' and push_type or nil end
        end
        local sweep=action and action.sweeps and action.sweeps[sweep_index or 1]
        local raw=special_active and ((sweep and sweep.damage_type_special_active)
            or (action and action.damage_type_special_active)) or nil
        raw=raw or (sweep and sweep.damage_type) or (action and action.damage_type)
            or (profile and profile.damage_type)
        if type(raw) == "string" then return raw end
        if type(raw) ~= "table" then return nil end
        local only_name = nil
        for i = 1, #raw do
            local entry = raw[i]
            local name = type(entry) == "table" and entry.damage_type or entry
            if type(name) == "string" then
                if only_name and name ~= only_name then return nil end
                only_name = name
            end
        end
        return only_name
    end

    function mod._sms._extension_stats(unit, system)
        local ext = unit and ScriptUnit.has_extension(unit, system)
        if not ext then return {}, nil end
        if type(ext.stat_buffs) ~= "function" then return {}, ext end
        local ok, stats = pcall(ext.stat_buffs, ext)
        return ok and type(stats) == "table" and stats or {}, ext
    end

    function mod._sms._target_stagger_count(unit)
        local blackboards = rawget(_G, "BLACKBOARDS")
        local bb = blackboards and blackboards[unit]
        local direct = bb and tonumber(bb.stagger_count)
        if direct then return math.max(0, direct) end
        local stagger = bb and bb.stagger
        local nested = stagger and tonumber(stagger.stagger_count)
        if nested then return math.max(0, nested) end
        return 0
    end

    -- R16: native minion void shield (captains, twins, wizard). While its
    -- toughness is above zero every hit goes to the shield, clamped per hit to
    -- max * max_hit_percent (_calculate_toughness_damage_minion); overflow is
    -- lost and health is untouched. Armor is breed.toughness_armor_type
    -- (void_shield): rending does not apply to it. A replicated invulnerable
    -- shield takes nothing (cap 0); an unreadable flag keeps the normal cap.
    -- Returns cap, remaining, template or nil.
    function mod._sms.void_shield_r16(unit)
        local toughness = unit and HEALTH_ALIVE[unit] and ScriptUnit.has_extension(unit, "toughness_system")
        if not toughness or type(toughness.current_toughness_percent) ~= "function" then return nil end
        local breed = _breed(unit)
        local template = breed and breed.toughness_template
        local state = Managers.state
        local difficulty = state and state.difficulty
        if type(template) ~= "table" or type(template.max) ~= "table" or not difficulty then return nil end
        local ok, percent = pcall(toughness.current_toughness_percent, toughness)
        percent = ok and tonumber(percent) or nil
        if not percent or percent ~= percent or percent <= 0 then return nil end
        local ok_max, max = pcall(difficulty.get_table_entry_by_challenge, difficulty, template.max)
        max = ok_max and tonumber(max) or nil
        if not max or max <= 0 or max == math.huge then return nil end
        local remaining = max * math.min(1, percent)
        local cap = max
        if type(template.max_hit_percent) == "table" then
            local ok_share, share = pcall(difficulty.get_table_entry_by_challenge, difficulty, template.max_hit_percent)
            share = ok_share and tonumber(share) or nil
            if share and share > 0 then cap = math.floor(max * share + 0.5) end
        end
        if breed.can_have_invulnerable_toughness == true then
            local ok_inv, invulnerable = pcall(function()
                local session = state.game_session and state.game_session:game_session()
                local id = state.unit_spawner and state.unit_spawner:game_object_id(unit)
                return session and id and GameSession.game_object_field(session, id, "is_toughness_invulnerable")
            end)
            if ok_inv and invulnerable == true then cap = 0 end
        end
        return cap, remaining, template
    end

    -- R11 4: deterministic native stagger projection of one sweep hit (native
    -- target_index = hit order, default 1; torso, no crit/weakspot) on the
    -- committed incoming attacker, through the
    -- existing SmartBeastPolicy M:impact (no RNG). Native Stagger replaces the
    -- breed stagger_reduction with the RUNNING action's stagger_type_reduction
    -- [category] or stagger_reduction (e.g. Rager attacks: 50). Returns a native
    -- stagger type, false for a verified no-stagger, or nil when unknown.
    function mod._sms.interrupt_stagger_r11(action, powered, abort, unit, rec, index)
        index = type(index) == "number" and index >= 1 and math.floor(index) or 1
        local policy = mod.beast_policy
        if not policy or type(policy.impact) ~= "function" or not unit
            or not HEALTH_ALIVE[unit] or type(action) ~= "table" or action.kind ~= "sweep" then return nil end
        local breed = _breed(unit)
        local profile, _, power = mod._sms.sweep_profile22(action, powered == true, 1, abort == true, index)
        power = tonumber(power)
        if not breed or type(profile) ~= "table" or not power then return nil end
        local buffs = ScriptUnit.has_extension(unit, "buff_system")
        if buffs and buffs.has_keyword then
            local ok, v = pcall(buffs.has_keyword, buffs, "no_stagger")
            if not ok then return nil end
            if v then return false end
        end
        -- The client husk has no is_stagger_immune(): read the same native
        -- condition (stagger_immune_while_active with toughness left).
        local _, _, shield = mod._sms.void_shield_r16(unit)
        if shield and shield.stagger_immune_while_active then return false end
        local category = profile.stagger_category
        local exact = type(rec) == "table" and rec.unit == unit and rec.action_known == true
            and type(rec.action_data) == "table"
        local reduction
        if exact then
            local data = rec.action_data
            if data.stagger_immune then return false end
            reduction = data.stagger_type_reduction and data.stagger_type_reduction[category]
                or data.stagger_reduction
        else
            -- Online client: the running action is not replicated. Take the
            -- largest override among the breed's native attack actions, so a
            -- positive result holds for any of them.
            local all = mod._sms._breed_actions_r11
            if all == nil then
                local ok, v = pcall(require, "scripts/settings/breed/breed_actions")
                all = ok and type(v) == "table" and v or false
                mod._sms._breed_actions_r11 = all
            end
            local list = all and all[breed.name]
            if type(list) ~= "table" then return nil end
            local base = tonumber(breed.stagger_reduction) or 0
            for name, data in pairs(list) do
                if type(name) == "string" and type(data) == "table"
                    and string.find(name, "attack", 1, true) then
                    local r = tonumber(data.stagger_type_reduction and data.stagger_type_reduction[category]
                        or data.stagger_reduction) or base
                    if not reduction or r > reduction then reduction = r end
                end
            end
            if not reduction then return nil end
        end
        local player = _local_player_ctx_raw()
        local owner = player and player.unit
        if not owner then return nil end
        local ok, kind, sum = pcall(policy.impact, policy, profile, power, "melee", owner, unit, nil, tonumber(reduction), index)
        if not ok then return nil end
        local blackboards = rawget(_G, "BLACKBOARDS")
        local bb = blackboards and blackboards[unit]
        local component = bb and bb.stagger
        local count = component and tonumber(component.count)
        if kind then
            -- reverse_stagger_count breeds lose strength per recent stagger;
            -- the projection assumes count 0.
            if breed.reverse_stagger_count and count ~= 0 then return nil end
            return kind
        end
        -- The stagger count multiplier and the strength pool can only add
        -- strength: a no-stagger is verified only from the exact running
        -- action with a readable empty pool and count.
        if not exact or type(sum) ~= "number" or count ~= 0
            or tonumber(component.stagger_strength_pool) ~= 0 then return nil end
        return false
    end

    -- R11 7: native cleave of one sweep over the modelled victims (slots 1-3).
    -- Order: earliest exported sweep frame whose swept volume contains one of
    -- the victim's body nodes (first_person space, current positions); the
    -- primary counts as first when no node is contained, so its hit mass is
    -- never left out. Each hit adds HitMass.target_hit_mass *
    -- action_armor_hit_mass_mod[armor]; ActionSweep aborts and breaks after
    -- the hit that reaches max_hit_mass (max of DamageProfile.max_hit_mass
    -- attack/impact) or an armor/breed abort. Returns {[slot]=true|false} for
    -- secondaries, or nil when native data is unavailable. Read-only.
    local VICTIM_NODES_R11 = {"j_spine", "j_hips", "j_head"}
    local BODY_HALF_WIDTH_R11 = 0.22
    function mod._sms.sweep_victims_r11(action, powered, targets, template)
        if type(action) ~= "table" or action.kind ~= "sweep" or type(targets) ~= "table"
            or #targets < 2 or type(template) ~= "table" then return nil end
        local reach = mod._sms.reach20
        local player_ctx = _local_player_ctx_raw()
        local player = player_ctx and player_ctx.unit
        if not reach or type(reach.contact_t_r11) ~= "function" or not player
            or not DamageProfile or type(DamageProfile.max_hit_mass) ~= "function" or not Armor then return nil end
        local ok, result = pcall(function()
            local ude = ScriptUnit.has_extension(player, "unit_data_system")
            local fp = ude and ude:read_component("first_person")
            if not fp or not fp.position or not fp.rotation then return nil end
            local origin, inverse = fp.position, Quaternion.inverse(fp.rotation)
            local profile, _, power = mod._sms.sweep_profile22(action, powered == true, 1, false, 1)
            power = tonumber(power)
            if type(profile) ~= "table" or not power then return nil end
            local buffs = ScriptUnit.has_extension(player, "buff_system")
            local max_mass
            if buffs and buffs:has_keyword("melee_infinite_cleave") then
                max_mass = math.huge
            else
                local weapon = ScriptUnit.has_extension(player, "weapon_system")
                local raw = weapon and weapon.damage_profile_lerp_values
                    and weapon:damage_profile_lerp_values(profile.name)
                -- No write into the weapon's shared lerp table.
                local lerps = setmetatable({current_target_settings_lerp_values = {}},
                    {__index = type(raw) == "table" and raw or {}})
                local attack, impact = DamageProfile.max_hit_mass(profile, power, 1, lerps, false, player, "melee")
                attack, impact = tonumber(attack), tonumber(impact)
                if not attack or not impact then return nil end
                max_mass = math.max(attack, impact)
            end
            local HitMass = require("scripts/utilities/attack/hit_mass")
            local ignore_armor = action.ignore_armor_aborts_attack
                or (buffs and (buffs:has_keyword("ignore_armor_aborts_attack")
                    or buffs:has_keyword("use_reduced_hit_mass")))
            local order = {}
            for slot = 1, math.min(#targets, 3) do
                local target = targets[slot]
                local unit = type(target) == "table" and target.unit
                local first
                if unit and HEALTH_ALIVE[unit] and target.visible ~= false and target.alive ~= false then
                    for _, node in ipairs(VICTIM_NODES_R11) do
                        if Unit.has_node(unit, node) then
                            local p = Quaternion.rotate(inverse, Unit.world_position(unit, Unit.node(unit, node)) - origin)
                            -- The native test is the swept box against the hit
                            -- actors, not a point: sample the torso width too.
                            for dx = -1, 1 do
                                if dx == 0 or node == "j_spine" then
                                    local t = reach:contact_t_r11(action, template, p.x + dx * BODY_HALF_WIDTH_R11, p.y, p.z)
                                    if t and (not first or t < first) then first = t end
                                end
                            end
                        end
                    end
                end
                if slot == 1 and unit and not first then first = -math.huge end
                if first then order[#order + 1] = {slot = slot, t = first, unit = unit} end
            end
            table.sort(order, function(a, b) return a.t < b.t end)
            local out = {}
            for slot = 2, math.min(#targets, 3) do out[slot] = false end
            local mass = 0
            for _, victim in ipairs(order) do
                if victim.slot > 1 then out[victim.slot] = true end
                local breed = _breed(victim.unit)
                local armor = Armor.armor_type(victim.unit, breed, "torso", "melee")
                local scale = action.action_armor_hit_mass_mod and action.action_armor_hit_mass_mod[armor] or 1
                local hit_mass = tonumber(HitMass.target_hit_mass(player, victim.unit, false, false, "melee"))
                if not hit_mass then return nil end
                mass = mass + hit_mass * scale
                if max_mass <= mass or (not ignore_armor and Armor.aborts_attack(victim.unit, breed, "torso"))
                    or (breed and mod._sms.sweep_forced_abort22(action, powered == true, breed)) then break end
            end
            return out
        end)
        if ok then return result end
        return nil
    end

    -- DEV22: exact scalar profile/type selection from ActionSweep._damage_profile
    -- and _process_hit. A forced breed abort is conditional on a live contact;
    -- unresolved armor/mass aborts keep the ordinary estimate, not an ACK.
    function mod._sms.sweep_forced_abort22(action, powered, breed)
        if not breed or action.kind~='sweep' or not (Breed.is_character(breed) or Breed.count_as_character(breed)) then return false end
        local tags=powered and action.force_abort_breed_tags_special_active or action.force_abort_breed_tags
        for i=1,#(tags or {}) do
            if breed.tags and breed.tags[tags[i]] then return true end
        end
        return false
    end
    -- A conditional native armor-abort witness, not a predicted collision
    -- receipt. Both crit and noncrit must respect armor for this branch.
    -- Unobserved hit mass and unknown future buff transitions stay UNKNOWN.
    function mod._sms.sweep_abort23(action,powered,unit,breed,zone,ctx)
        if not unit or not breed or not HEALTH_ALIVE[unit] then return nil end
        if mod._sms.sweep_forced_abort22(action,powered,breed) then return 'CONDITIONAL_FORCED_ABORT' end
        local budget=ctx and ctx._planner_budget45
        if not budget or budget.stop() or action.ignore_armor_aborts_attack or type(zone)~='string' then return nil end
        local pc=_local_player_ctx_raw()
        local be=pc and pc.unit and ScriptUnit.has_extension(pc.unit,'buff_system')
        if not be or not be.has_keyword then return nil end
        local ok,result=pcall(function()
            if Health23.is_ragdolled(unit) or be:has_keyword(keywords23.use_reduced_hit_mass)
                or be:has_keyword(keywords23.ignore_armor_aborts_attack)
                or be:has_keyword(keywords23.ignore_armor_aborts_attack_critical_strike) then return false end
            return Armor.aborts_attack(unit,breed,zone)==true
        end)
        if ok and result and not budget.stop() then return 'CONDITIONAL_ARMOR_ABORT' end
    end
    function mod._sms.forced_primary_abort22(action,powered,target,ctx)
        local unit=target and target.unit
        if not unit or not HEALTH_ALIVE[unit] then return false end
        local breed=_breed(unit)
        if mod._sms.sweep_forced_abort22(action,powered,breed) then return true end
        return ctx and ctx.reticle_checked==true and ctx.status and ctx.status.unit==unit
            and mod._sms.sweep_abort23(action,powered,unit,breed,ctx.reticle_hit_zone,ctx)~=nil or false
    end
    function mod._sms.sweep_profile22(action,powered,i,abort,index)
        local ok,normal,special,abort_normal,abort_special=pcall(mod._sms_Action.damage_template,action,i)
        if not ok then return nil end
        special=special or normal
        abort_normal=abort_normal or normal
        abort_special=abort_special or special
        local profile=powered and (abort and abort_special or special)
            or (abort and abort_normal or normal)
        local dtype=action.damage_type
        local da=action.damage_type_on_abort or dtype
        local ds=action.damage_type_special_active or dtype
        local dsa=action.damage_type_special_active_on_abort or ds
        local sweep=action.sweeps and action.sweeps[i]
        if sweep then
            dtype=sweep.damage_type or dtype
            da=sweep.damage_type_on_abort or da or dtype
            ds=sweep.damage_type_special_active or ds or dtype
            dsa=sweep.damage_type_special_active_on_abort or dsa or ds
        end
        dtype=powered and (abort and dsa or ds) or (abort and da or dtype)
        if type(dtype)=='table' then dtype=dtype[index] or dtype.default end
        if type(profile)~='table' or type(dtype)~='string' then return nil end
        return profile,dtype,action.power_level or projectile_power
    end
    function mod._sms.sticky_settings22(action,powered)
        if action.kind~='sweep' then return nil end
        return powered and action.hit_stickyness_settings_special_active or action.hit_stickyness_settings
    end
    -- Separate native fixed-clock delayed contact descriptors. A current
    -- native actor/zone ray is only a preflight: these are conditional on
    -- the selected future sweep reaching that same living actor and zone.
    function mod._sms.sticky_contact22(action,powered,ctx,target)
        local settings=mod._sms.sticky_settings22(action,powered)
        if not settings or not (settings.always_sticky or powered) then return nil,'NO_STICKY' end
        local unit=target and target.unit
        local breed=unit and _breed(unit)
        if not unit or not breed or not HEALTH_ALIVE[unit] or not ALIVE[unit]
            or not ctx.status or ctx.status.unit~=unit or ctx.reticle_checked~=true
            or type(ctx.reticle_hit_zone)~='string' or target.visible==false
            or target.alive==false or target.shield==true or ctx.status.reachable==false
            or (type(action.sweeps)=='table' and #action.sweeps>1) then
            return nil,'CONTACT_UNKNOWN'
        end
        local zone=ctx.reticle_hit_zone
        if string.find(zone,'shield',1,true) then return nil,'CONTACT_DISALLOWED' end
        if Breed.is_prop(breed) and not (breed.tags and breed.tags.objective) then return nil,'PROP_DISALLOWED' end
        for _,z in ipairs(settings.disallowed_hit_zones or {}) do
            if z==zone then return nil,'ZONE_DISALLOWED' end
        end
        local ok,armor=pcall(Armor.armor_type,unit,breed,zone)
        if not ok or armor==nil then return nil,'ARMOR_UNKNOWN' end
        for _,a in ipairs(settings.disallowed_armor_types or {}) do
            if a==armor then return nil,'ARMOR_DISALLOWED' end
        end
        -- Zone/actor/armor exclusions are valid even if the native collision
        -- has not yet established an abort. Do not invent a mass outcome.
        local abort_reason=mod._sms.sweep_abort23(action,powered,unit,breed,zone,ctx)
        if not abort_reason then return nil,'ABORT_UNKNOWN' end
        local dt=tonumber(ctx.fixed_step27)
        local duration=tonumber(settings.duration)
        local extra=tonumber(settings.extra_duration or 0)
        local fraction=tonumber(settings.min_sticky_time or .5)
        local dmg=settings.damage
        local count=dmg and tonumber(dmg.instances or 1)
        if not (dt and dt>0 and dt<math.huge and duration and duration>0 and duration<math.huge
            and extra and extra>=0 and extra<math.huge and fraction and fraction>=0 and fraction<=1
            and count and count%1==0 and count>=1 and count<=16
            and type(dmg.damage_profile)=='table' and type(dmg.damage_type)=='string') then return nil,'TIMING_OR_PROFILE_UNKNOWN' end
        -- Actual native interval is rounded to four places. Keep a conservative
        -- interval-end offset (rather than pretending a future engine tick is observed).
        local offsets={}
        local interval=duration*.9/count
        for i=1,count do
            local nominal=interval*i
            local step=math.max(1,math.ceil((nominal-.00005)/dt))
            -- SweepStickyness rounds the actual interval boundaries to four
            -- decimals and uses (start,end]. Use the conservative interval
            -- end of the projected fixed-step bucket; never move it earlier.
            if math.floor(math.min(duration,step*dt)*10000+.5)/10000<nominal then step=step+1 end
            offsets[i]=math.min(duration,step*dt)
        end
        return {zone=zone,offsets=offsets,count=count,duration=duration,
            extra=extra,dead_minimum=duration*fraction,step=dt,
            lock=settings.disallow_chain_actions==true,dodge_exit=dmg.dodge_damage_profile~=nil,
            -- Dodge/jump entry and stealth terminate native stickyness, and
            -- ActionSweep.finish aborts it on a new interrupting action.
            -- A dodge-specific profile is a conditional route, never an
            -- ordinary extra tick; no forecast of an unobserved dodge.
            dodge_permitted=settings.disallow_dodging~=true,
            interruption23='ACTION_FINISH_OR_NEW_DODGE_JUMP_OR_STEALTH',
            end_extension23=duration},abort_reason
    end
    -- Static fallback comparisons are not the phased TTK frontier. When
    -- the selected action can stick, explicitly carry UNKNOWN unless the
    -- native conditions exclude sticking for this conditional contact.
    function mod._sms.phase_comparison_unknown22(action,powered,ctx)
        local settings=action and mod._sms.sticky_settings22(action,powered)
        if not settings or not (settings.always_sticky or powered) then return false end
        local budget=ctx and ctx._planner_budget45
        if not budget or budget.stop() then return true,'OPTIONAL_PHASE_UNKNOWN' end
        local target=ctx.targets and ctx.targets[1] or ctx.status
        local _,reason=mod._sms.sticky_contact22(action,powered,ctx,target)
        if reason=='CONTACT_DISALLOWED' or reason=='PROP_DISALLOWED' or reason=='ZONE_DISALLOWED'
            or reason=='ARMOR_DISALLOWED' or reason=='NO_STICKY' then return false end
        return true,reason or 'PHASE_COMPARISON_UNKNOWN'
    end
    -- Runtime non-crit estimate in the same units as target health. This deliberately uses the
    -- engine's DamageCalculation rather than treating power_distribution as HP damage. If any
    -- target/action datum is missing, return nil and let the scorer fall back conservatively.
    -- Damage adapter v4.5.35. Every requested profile/target index comes from the
    -- runtime action and target. This is NOT an authoritative hit prediction: it
    -- evaluates HP damage if a hypothetical hit with those parameters occurred.
    -- Separate sweeps are sampled individually; subsequent hits on the SAME body
    -- are probabilistic because the binary swept collision matrices are unavailable.
    function mod._sms.estimate_action_damage(action, special_active, ctx, opts)
        opts = opts or {}
        local status = ctx and ctx.status or nil
        local target_unit = status and status.unit or nil
        local zone = ctx and ctx.hit_zone or nil
        local armor_type = ctx and ctx.armor_type or nil
        if type(action) ~= "table" or not target_unit or not HEALTH_ALIVE[target_unit]
            or type(zone) ~= "string" or armor_type == nil then return nil end
        -- A shield indicator alone cannot certify that HP rather than a shield was damaged.
        if opts.hit_shield == true or string.find(zone, "shield", 1, true) then return nil end
        local witness=ctx and ctx.native_inputs50
        local player_unit=witness and witness.player_unit
        if not player_unit then
            local player_ctx=_local_player_ctx_raw();player_unit=player_ctx and player_ctx.unit
            if witness then witness.player_unit=player_unit end
        end
        if not player_unit then return nil end
        local row=witness and witness.targets[target_unit]
        local target_breed=row and row.breed or _breed(target_unit)
        local attacker_breed=witness and witness.breed or _breed(player_unit)
        if not target_breed or not attacker_breed then return nil end
        if witness then witness.breed=attacker_breed end
        local gauntlet49=opts.gauntlet49==true and action.kind=="melee_explosive"
            and action.damage_profile and action.damage_profile.name=="special_grenadier_gauntlet_smiter"
            and action.explosion_template and action.explosion_template.name=="special_gauntlet_grenade"
        local sweep49=action.kind=="sweep" or gauntlet49
        local native_target31=action.kind=="damage_target"
        local native_shout31=action.kind=="weapon_shout"
        local native_push31=action.kind=="push"
        local projectile=opts.shivs_impact146 and action.kind=="weapon_throw" and action.projectile_template
        local impact=projectile and projectile.damage and projectile.damage.impact
        if opts.shivs_impact146 and not (impact and impact.delete_on_impact==true and impact.damage_profile and impact.damage_type
            and not impact.speed_to_charge_settings and not action.use_charge) then return nil end
        local native_non_sweep31=native_target31 or native_shout31 or native_push31
        local attack_type=AttackSettings.attack_types.melee
        if native_target31 or impact then attack_type=AttackSettings.attack_types.ranged
        elseif native_push31 then attack_type=AttackSettings.attack_types.push
        elseif native_shout31 then
            attack_type=action.attack_type
            -- Shield-Maul native shouts intentionally omit attack_type;
            -- Attack.execute preserves nil. Do not invent a melee default.
            if attack_type~=nil and (type(attack_type)~='string'
                or AttackSettings.attack_types[attack_type]~=attack_type) then return nil end
        end
        if not attack_type and not native_shout31 then return nil end
        -- These native owners choose the hit zone themselves. WeaponShout
        -- always reports torso; DamageTarget prefers the native weakspot.
        -- They also omit target_index in Attack.execute, whose default is 0.
        if native_target31 then
            local weak=target_breed.hit_zone_weakspot_types
            if weak then zone=weak.head and 'head' or next(weak)
            else zone='center_mass' end
        elseif native_shout31 or native_push31 then zone='torso' end
        if type(zone)~='string' or string.find(zone,'shield',1,true) then return nil end
        if native_non_sweep31 or impact then
            local ok,value=pcall(Armor.armor_type,target_unit,target_breed,zone,attack_type)
            if not ok or value==nil then return nil end
            armor_type=value
        end
        local attacker_stats,attacker_buffs
        if witness and witness.attacker_stats then
            attacker_stats,attacker_buffs=witness.attacker_stats,witness.attacker_buffs
        else
            attacker_stats,attacker_buffs=mod._sms._extension_stats(player_unit,"buff_system")
            if witness then witness.attacker_stats,witness.attacker_buffs=attacker_stats,attacker_buffs end
        end
        local target_stats,target_buffs,health_ext,toughness_ext
        if row then
            target_stats,target_buffs,health_ext,toughness_ext=row.stats,row.buffs,row.health,row.toughness
        else
            target_stats,target_buffs=mod._sms._extension_stats(target_unit,"buff_system")
            health_ext=ScriptUnit.has_extension(target_unit,"health_system")
            toughness_ext=ScriptUnit.has_extension(target_unit,"toughness_system")
            if witness then witness.targets[target_unit]={breed=target_breed,stats=target_stats,buffs=target_buffs,health=health_ext,toughness=toughness_ext} end
        end
        -- MELEE02: a projected native target debuff is a planner-built COPY
        -- of the live target stat table; the live table is never written.
        if type(opts.target_stats_m02)=='table' then target_stats=opts.target_stats_m02 end
        -- Project resource-dependent buffs AFTER the native baseline read.
        if mod._sms.economy19 then attacker_stats=mod._sms.economy19.project_stats(attacker_stats,ctx,opts) end
        -- DEV34: projected native windup power stacks on a COPY of the live
        -- stat table (melee_power_level_modifier is an additive multiplier).
        local windup34=opts.edge and tonumber(opts.edge._sms_windup_power34)
        if windup34 and windup34>0 and type(attacker_stats)=='table' and attack_type==AttackSettings.attack_types.melee then
            local copy={}
            for k,v in pairs(attacker_stats) do copy[k]=v end
            copy.melee_power_level_modifier=(tonumber(copy.melee_power_level_modifier) or 1)+windup34
            attacker_stats=copy
        end
        local ordered_index31=math.max(1, math.min(5, math.floor(tonumber(opts.target_index) or 1)))
        local target_index=native_non_sweep31 and 0 or ordered_index31
        local distance = tonumber(status.distance) or tonumber(ctx.rec and ctx.rec.distance) or 0
        -- Reuse only the native witness sampled for this immutable decision
        -- and unit. Direct callers without a witness still read current state.
        local stagger = ctx and ctx.native_stagger_count30
        if type(stagger)~='number' or stagger~=stagger or stagger<0 or stagger==math.huge then
            stagger = mod._sms._target_stagger_count(target_unit)
        end
        local weak_types = target_breed.hit_zone_weakspot_types
        local hit_weakspot = weak_types and weak_types[zone] ~= nil and weak_types[zone] ~= "shield" or false
        local named_special = special_active and mod._sms.named_special_profile(action) or nil
        local charge_level = tonumber(opts.charge_level)
        -- Source authority: ActionSweep.start and server_correction_occurred
        -- initialize charge_level=1 and only read the component for use_charge.
        -- This is a native constant for both Light and Heavy, not a claim that
        -- the hold is complete. Timing and auto_completed stay independent.
        if impact then
            local limits=NetworkConstants and NetworkConstants.weapon_charge_level
            local modifier=attacker_stats and attacker_stats.charge_level_modifier or 1
            if not limits then return nil end
            charge_level=math.clamp(modifier,limits.min,limits.max)
        elseif (sweep49 and not action.use_charge)
            or (native_target31 and not action.use_charge_level) then
            charge_level=1
        elseif native_shout31 or native_push31 then
            charge_level=nil
        elseif native_target31 or (sweep49 and action.use_charge) then
            -- An absent component/projection is not a fully charged action.
            if not charge_level or charge_level~=charge_level or charge_level<0 or charge_level>1 then return nil end
        elseif charge_level ~= nil then
            charge_level = math.max(0.05, math.min(1, charge_level))
        end
        local owner_breed,owner_unit,owner_buffs
        local attacking_unit=player_unit
        if impact then
            -- The projectile has no character component. The live player is
            -- its owner, while the actual projectile identity is not yet known.
            owner_breed,owner_unit,owner_buffs=attacker_breed,player_unit,attacker_buffs
            attacking_unit,attacker_breed,attacker_buffs,attacker_stats=nil,nil,nil,nil
        end
        local auto_completed = opts.auto_completed_action == true
        if native_non_sweep31 or impact then auto_completed=nil end
        local ok_count, count = pcall(mod._sms_Action.num_damage_templates, action)
        count = ok_count and math.max(1, math.min(6, tonumber(count) or 1)) or 1
        local phase22=opts.contact_phase22
        local sticky=phase22 and mod._sms.sticky_settings22(action,special_active)
        if phase22 and not (sticky and sticky.damage and (phase22=='sticky' or phase22=='sticky_last')) then return nil end
        local forced=sweep49 and mod._sms.sweep_abort23(action,special_active,target_unit,target_breed,zone,ctx)~=nil
        if forced and not phase22 then count=1 end
        if phase22 then
            -- Native sticky Attack.execute has target_index=1 and default power,
            -- no auto_completed_action. The selected initial charge is unchanged.
            target_index=1;count=1;auto_completed=nil
            local ok_a,sticky_armor=pcall(Armor.armor_type,target_unit,target_breed,zone,attack_type)
            if not ok_a or sticky_armor==nil then return nil end
            armor_type=sticky_armor
        end
        local impact33=not gauntlet49 and sweep49 and type(opts.impact_explosion33)=='table' and opts.impact_explosion33 or nil
        if opts.gauntlet_explosion27 or impact33 then
            -- DEV27 R01-CONTACT 1: one native WeaponSystem close explosion
            -- hit of the Gauntlet special (close_damage_profile and type,
            -- static power level, charge 1, no dropoff, center-mass torso).
            -- The caller owns the abort, ammunition and close-radius tests.
            -- DEV33: the same native hit for one ExplodeOnImpact[Cooldown]
            -- blast; the caller picks the close or outer profile by radius.
            local ex=gauntlet49 and action.explosion_template or nil
            local profile=ex and ex.close_damage_profile
            local dtype=ex and ex.close_damage_type
            local power=ex and tonumber(ex.static_power_level)
            local boss=ex and ex.boss_power_level_modifier
            if impact33 then profile,dtype,power,boss=impact33.profile,impact33.dtype,tonumber(impact33.power),impact33.boss end
            if type(profile)~='table' or not dtype or not power or power<=0 or phase22 then return nil end
            if boss and target_breed.is_boss then power=power*boss end
            local ex_type=AttackSettings.attack_types.explosion
            local ok_a,ex_armor=pcall(Armor.armor_type,target_unit,target_breed,'torso',ex_type)
            local ok_t,ex_settings=pcall(DamageProfile.target_settings,profile,1)
            local ok_l,ex_lerps=pcall(DamageProfile.lerp_values,profile,player_unit,1)
            if not ok_a or ex_armor==nil or not ok_t or not ex_settings or not ok_l or type(ex_lerps)~='table' then return nil end
            local ex_weak=weak_types and weak_types.torso~=nil and weak_types.torso~='shield' or false
            local ok_d,ex_damage=pcall(DamageCalculation.calculate,
                profile, dtype, ex_settings, ex_lerps, 'torso',
                power, 1, target_breed, nil, attacker_breed,
                false, ex_weak, false, false, false, false,
                ex_type, attacker_stats, target_stats,
                attacker_buffs, target_buffs, false,
                health_ext, toughness_ext, ex_armor,
                stagger, 0, false, 0, target_unit,
                nil, 0, 0, player_unit, nil, nil, 1)
            ex_damage=ok_d and tonumber(ex_damage) or nil
            if not ex_damage or ex_damage<0 then return nil end
            return ex_damage
        end
        local total, accounted = 0, 0
        for i=1,count do
            local ok_p, normal, special = pcall(mod._sms_Action.damage_template, action, i)
            if ok_p then
                local profile,dtype,sweep_power22
                if phase22 then
                    local d=sticky.damage
                    profile=phase22=='sticky_last' and (d.last_damage_profile or d.damage_profile) or d.damage_profile
                    dtype=d.damage_type;sweep_power22=projectile_power
                elseif sweep49 then
                    profile,dtype,sweep_power22=mod._sms.sweep_profile22(action,special_active==true,i,forced,target_index)
                else
                    profile=impact and impact.damage_profile
                        or (special_active and (special or (i==1 and named_special) or normal) or (normal or special))
                    dtype=impact and impact.damage_type or mod._sms._damage_type_for(action,profile,special_active==true,i)
                end
                if type(profile) == "table" and dtype then
                    local ok_target, target_settings = pcall(DamageProfile.target_settings, profile, target_index)
                    local ok_lerp, lerps = pcall(DamageProfile.lerp_values, profile, player_unit, target_index)
                    local ok_power, power_level = pcall(mod._sms_Action.power_level, action, i)
                    if impact then ok_power,power_level=true,projectile_power
                    elseif sweep_power22 then ok_power,power_level=true,sweep_power22 end
                    if ok_target and target_settings and ok_lerp and type(lerps)=="table"
                        and ok_power and tonumber(power_level) then
                        local drop_lerps31=lerps
                        if native_shout31 and ordered_index31~=target_index then
                            local ok,value=pcall(DamageProfile.lerp_values,profile,player_unit,ordered_index31)
                            if not ok or type(value)~='table' then return nil end
                            drop_lerps31=value
                        end
                        local ok_drop, dropoff = pcall(DamageProfile.dropoff_scalar, distance, profile, drop_lerps31)
                        if native_target31 or native_push31 then ok_drop,dropoff=true,nil end
                        if not ok_drop then dropoff = false end
                        local ok_damage, dmg = pcall(DamageCalculation.calculate,
                            profile, dtype, target_settings, lerps, zone,
                            power_level, charge_level, target_breed, owner_breed, attacker_breed,
                            false, hit_weakspot, false, false, false, dropoff,
                            attack_type, attacker_stats, target_stats,
                            attacker_buffs, target_buffs, false,
                            health_ext, toughness_ext, armor_type,
                            stagger, 0, false, distance, target_unit,
                            auto_completed, 0, 0, attacking_unit, owner_unit, owner_buffs, target_index)
                        dmg = ok_damage and tonumber(dmg) or nil
                        if dmg and dmg>=0 then
                            -- 'separate' sweep process mode can produce multiple impacts.
                            -- A secondary sweep hitting the same actor is NOT guaranteed.
                            local weight = i==1 and 1 or 0.55
                            total = total + dmg * weight
                            accounted = accounted + 1
                        end
                    end
                end
            end
        end
        if accounted~=count then return nil end
        return total
    end

end
