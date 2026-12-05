-- Responsibility: Special behavior and damage/profile estimator, charge and slot semantics
-- Smart Family v4.7.10.47; refactored from original solver part 10, subpart 2 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local Breed = require("scripts/utilities/breed")
    local projectile_power=require("scripts/settings/damage/power_level_settings").default_power_level
    function mod._sms.native_manual_special_off18(template,name)
        local tweak=template and template.weapon_special_tweak_data
        return (name=="crowbar_p1_m1" or name=="saw_p1_m1")
            and template and template.weapon_special_class=="WeaponSpecialActivateToggle"
            and tweak and type(tweak.set_inactive_func)=="function"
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
            aoe = 0, reach = mod._sms.action_reach(action), hit_delay = 0.22,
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
            if action.trigger_chain_while_special_active_only == true then f.aoe = f.aoe + 0.75 end
            if action.weapon_chain_lightning_template ~= nil then f.aoe = f.aoe + 1.25 end
            local chain = action.chain_damage_settings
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
        local hit = tonumber(action.damage_window_start)
        if hit then f.hit_delay = math.max(0.04, hit) else
            local total = tonumber(action.total_time)
            if total and total < math.huge then f.hit_delay = math.min(0.55, math.max(0.10, total * 0.30)) end
        end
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
        local now,remove_at=ws.action_now_t,slot.special_charge_remove_at_t
        local decay=type(now)=="number" and now>=0 and now<math.huge
            and type(remove_at)=="number" and remove_at>=0 and remove_at<math.huge
            and math.max(0,remove_at-now) or nil
        local activated_at=slot.special_active_start_t
        local expires
        if slot.special_active==true and type(activated_at)=="number" and activated_at>=0
            and type(now)=="number" and now>=activated_at and now<math.huge then
            expires=math.max(0,activated_at+duration-now)
        end
        local owner=expires and expires>0 and _local_player_ctx_raw()
        local buff=owner and owner.unit and ScriptUnit.has_extension(owner.unit,"buff_system")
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
        if charge_gated then
            ready = required < math.huge and charges ~= nil and charges < math.huge and charges >= required
        end
        local resource
        if project and template and template.weapon_special_class=="WeaponSpecialCharging"
            and slot and slot.special_active==true then
            resource=charging_projection146(ws,slot)
        elseif project and slot and template and template.weapon_special_class=="WeaponSpecialKillCountCharges"
            and (template.name=="forcesword_2h_p1_m1" or template.name=="forcesword_2h_p1_m2") then
            resource=wave_projection146(ws,slot,template,charges)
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
        -- Project resource-dependent buffs AFTER the native baseline read.
        if mod._sms.economy19 then attacker_stats=mod._sms.economy19.project_stats(attacker_stats,ctx,opts) end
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
        elseif (action.kind=="sweep" and not action.use_charge)
            or (native_target31 and not action.use_charge_level) then
            charge_level=1
        elseif native_shout31 or native_push31 then
            charge_level=nil
        elseif native_target31 or (action.kind=="sweep" and action.use_charge) then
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
        local total, accounted = 0, 0
        for i=1,count do
            local ok_p, normal, special = pcall(mod._sms_Action.damage_template, action, i)
            if ok_p then
                local profile = impact and impact.damage_profile
                    or (special_active and (special or (i==1 and named_special) or normal) or (normal or special))
                local dtype = impact and impact.damage_type or mod._sms._damage_type_for(action,profile,special_active==true,i)
                if type(profile) == "table" and dtype then
                    local ok_target, target_settings = pcall(DamageProfile.target_settings, profile, target_index)
                    local ok_lerp, lerps = pcall(DamageProfile.lerp_values, profile, player_unit, target_index)
                    local ok_power, power_level = pcall(mod._sms_Action.power_level, action, i)
                    if impact then ok_power,power_level=true,projectile_power end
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
