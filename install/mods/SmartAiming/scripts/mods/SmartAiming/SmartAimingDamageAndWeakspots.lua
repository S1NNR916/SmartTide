-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartAiming; original lines 1127-1586
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local _action_damage_profiles = shared._action_damage_profiles
    local _angle = shared._angle
    local _breed = shared._breed
    local _dir_to_yaw_pitch = shared._dir_to_yaw_pitch
    local _forward_from_yaw_pitch = shared._forward_from_yaw_pitch
    local _hit_belongs_to_target = shared._hit_belongs_to_target
    local _hook_camera = shared._hook_camera
    local _node_pos = shared._node_pos
    local _normalize = shared._normalize
    local _now = shared._now
    local _safe_setting = shared._safe_setting
    local _shot_first_hit = shared._shot_first_hit
    local _unit_pos = shared._unit_pos
    local mod = shared.mod
    function _objective_point(unit)
        local root = _unit_pos(unit)
        if not root then return nil end
        local candidates = mod._point_scratch
        for i = 1, #candidates do candidates[i] = nil end
        local n = 0
        local head = _node_pos(unit, "j_head")
        if head then n = n + 1; candidates[n] = head end
        local spine = _node_pos(unit, "j_spine")
        if spine then n = n + 1; candidates[n] = spine end
        n = n + 1; candidates[n] = root + Vector3(0, 0, CFG.OBJECTIVE_ROOT_Z)
        n = n + 1; candidates[n] = root
        return candidates
    end

    -- A stable torso anchor, not the geometric center of the whole bounding box.
    -- Its exact first hit is still validated: a shield/arm in front is NOT clear torso.
    function _center_mass_point(unit)
        local upper, lower = _node_pos(unit, "j_spine2"), _node_pos(unit, "j_spine1")
        if upper and lower then return (upper + lower) * 0.5 end
        return upper or lower or _node_pos(unit, "j_spine") or _node_pos(unit, "j_hips")
    end

    -- Built-in hit-zone positions also cover real non-head weakspots. Check the
    -- actors first: HitZone's own fallback to center_mass must not invent a weakspot.
    function _zone_point(unit, zone)
        if not unit or type(zone)~="string" or type(HitZone)~="table"
            or type(HitZone.get_actor_names) ~= "function" or type(HitZone.hit_zone_center_of_mass) ~= "function" then return nil end
        local ok, actors = pcall(HitZone.get_actor_names, unit, zone)
        if not ok or type(actors) ~= "table" or #actors == 0 then return nil end
        local ok_p, point = pcall(HitZone.hit_zone_center_of_mass, unit, zone, true)
        return ok_p and point and Vector3.is_valid(point) and point or nil
    end

    -- Reference insight: a native zone can contain several separated
    -- live actors. Do not copy meshes or derive a world pose from a static
    -- shape table. Native lookup and current actor position remain authority.
    function _zone_actor_names28(unit,zone)
        if not unit or type(zone)~='string' or not HitZone or type(HitZone.get_actor_names)~='function' then return nil end
        local ok,names=pcall(HitZone.get_actor_names,unit,zone)
        if ok and type(names)=='table' and #names>0 then return names end
    end
    function _zone_actor_point28(unit,zone,name)
        if type(name)~='string' then return nil end
        local names=_zone_actor_names28(unit,zone)
        if not names or not Unit or type(Unit.actor)~='function' or not Actor
            or type(Actor.unit)~='function' or type(Actor.is_dynamic)~='function'
            or type(Actor.position)~='function' or type(Actor.center_of_mass)~='function'
            or type(HitZone.get_name)~='function' then return nil end
        local found=false
        for i=1,#names do if names[i]==name then found=true;break end end
        if not found then return nil end
        local ok,point=pcall(function()
            local actor=Unit.actor(unit,name)
            if not actor or Actor.unit(actor)~=unit or HitZone.get_name(unit,actor)~=zone then return nil end
            local p=Actor.is_dynamic(actor) and Actor.center_of_mass(actor) or Actor.position(actor)
            if Vector3.is_valid(p) then return p end
        end)
        return ok and point or nil
    end
    function _natural_weakspot(breed, zone)
        -- Do NOT pass the attacker: guaranteed-weakspot buffs do not turn the whole
        -- body into a geometrical head/weakspot region for the aiming controller.
        if type(zone)~="string" or type(breed)~="table" then return false end
        local types = breed.hit_zone_weakspot_types
        if type(types)=="table" then return types[zone] ~= nil and types[zone] ~= "shield" end
        if type(Weakspot)~="table" or type(Weakspot.hit_weakspot)~="function" then return false end
        local ok, value = pcall(Weakspot.hit_weakspot, breed, zone, nil)
        return ok and value == true
    end


    function mod._headshots_active()
        local enabled = mod:is_enabled() and _safe_setting("enemy_assist",true)
            and _safe_setting("auto_fire",false) and _safe_setting("force_headshots",false)
        return mod._headshots:active(enabled==true,_safe_setting("force_headshots_until_complete",true)==true,
            Managers and Managers.achievements,mod._cached_player,_now())
    end
    function mod._headshots_for_weapon(profile)
        return mod._headshot_policy.supports(profile)==true and mod._headshots_active()==true
    end
    function _smart_penance_headshot_guard(player_unit, target_unit, pos, fwd, distance, profile)
        if not _safe_setting("penance_headshot_spread_check", true)
            or not mod._headshots_for_weapon(profile) then return true end
        local pa = type(get_mod) == "function" and get_mod("PenanceAdvisor") or nil
        local api = pa and pa.smart_auto_penance
        if not api or type(api.is_runtime_active) ~= "function" then return true end
        local ok, active = pcall(api.is_runtime_active)
        if not ok or active ~= true then return true end
        local breed = _breed(target_unit)
        local ok_guard, allowed, reason = pcall(mod._penance_spread.allows, mod._penance_spread, {
            player = player_unit, target = target_unit,
            position = pos, direction = fwd,
            max_distance = distance,
            min_percent = _safe_setting("penance_headshot_min_coverage", 85),
            profile = profile, now = _now(),
            dir_to_angles = _dir_to_yaw_pitch,
            angles_to_dir = _forward_from_yaw_pitch,
            angle = _angle,
            first_hit = _shot_first_hit,
            same_target = _hit_belongs_to_target,
            is_weakspot = function(zone) return _natural_weakspot(breed, zone) end,
        })
        if not ok_guard then
            if not mod._penance_spread_error_logged then
                mod._penance_spread_error_logged = true
                mod:warning("SMARTHEAD spread sampling unavailable; preserving previous trigger: %s", tostring(allowed))
            end
            return true, "penance_spread_unavailable"
        end
        if not allowed then return false, "penance_spread_low" end
        return true, reason
    end

    function mod._headshot_fire_allowed(profile, breed, zone)
        -- Unsupported modes (especially pellets and slug) retain normal
        -- damage-aware aiming and auto-fire; never veto them for body hits.
        if not mod._headshots_for_weapon(profile) then return true end
        if not mod._headshot_policy.is_head(zone,_natural_weakspot(breed,zone)) then
            mod._headshots:note("body_veto");return false,"headshot_wait"
        end
        mod._headshots:note("head_validated")
        return true
    end

    function _armor_type(unit, breed, zone, attack_type)
        -- R12: native Armor.armor_type takes hit_zone_name_or_nil; a nil zone
        -- (flame burst, flame tick, warp_fire/burning DoT) is a valid query.
        if not unit or type(breed)~="table" or (zone~=nil and type(zone)~="string")
            or type(Armor)~="table" or type(Armor.armor_type)~="function" then return nil end
        local ok, value = pcall(Armor.armor_type, unit, breed, zone, attack_type or "ranged")
        return ok and value or nil
    end

    function _armor_weakspot_worthwhile(center, weak)
        if not center or not weak then return false end
        local types = ArmorSettings and ArmorSettings.types
        if type(types)~="table" then return false end
        local ca, wa = center.armor_type, weak.armor_type
        if not ca or not wa then return false end
        if ca ~= types.armored and ca ~= types.super_armor then return false end
        -- An armored torso with a carapace head (e.g. executor) is NOT an upgrade.
        if ca == types.armored and wa == types.super_armor then return false end
        if wa == types.void_shield then return false end
        return true
    end

    -- Resolve a charge-dependent damage type conservatively at the normal/full weapon
    -- charge level used by standard ranged attacks. Charged-action templates are rejected
    -- later unless the selected action itself is already the actual ranged fire action.
    function _damage_type_for(action, damage_profile, index, charge, distance, stat_buffs)
        local fc = action and (action.fire_configuration or (action.fire_configurations and action.fire_configurations[index]))
        -- DEV42: native HitScan.process_hits noncrit armed selection. The armed
        -- type needs the actual hit distance and live attacker stat_buffs; with
        -- either unknown the native non-armed type below stays selected.
        local explode42=fc and action.kind=='shoot_hit_scan' and fc.damage_type_explode
        local scan42=type(explode42)=='string' and type(fc.hit_scan_template)=='table' and fc.hit_scan_template.damage
        if type(scan42)=='table' and type(distance)=='number' and distance==distance and distance>=0
            and type(stat_buffs)=='table' then
            local arm=scan42.explosion_arming_distance or 0
            local m=stat_buffs.explosion_arming_distance_multiplier or 1
            if type(arm)=='number' and type(m)=='number' and arm*m<=distance then return explode42 end
        end
        -- NEXT28 STAFF-28-001: Action.damage_template resolves the projectile
        -- impact profile; its native damage type lives beside that profile.
        -- ActionShootProjectile takes the active fire configuration's
        -- projectile, whereas staff ActionSpawnProjectile uses the action.
        -- Match Action.damage_template's precedence for its first impact.
        local projectile = (fc and fc.projectile) or (action and action.projectile_template)
        local impact = projectile and projectile.damage and projectile.damage.impact
        local explosion=action and action.explosion_template
        local explosion_type=explosion and (damage_profile==explosion.close_damage_profile
            and explosion.close_damage_type or explosion.damage_type)
        local raw = (fc and fc.damage_type) or (impact and impact.damage_type) or explosion_type
            or (damage_profile and damage_profile.damage_type) or (action and action.damage_type)
        if type(raw) == "string" then return raw end
        if type(raw) ~= "table" then return nil end
        -- If a configuration genuinely changes damage type with charge, do not guess
        -- which branch will fire. Equal names across charge entries are safe.
        if type(charge)=='number' then
            local selected
            for _,entry in ipairs(raw) do
                if type(entry)~='table' or type(entry.charge_level)~='number'
                    or type(entry.damage_type)~='string' then return nil end
                if entry.charge_level<=charge then selected=entry.damage_type end
            end
            return selected
        end
        local only_name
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

    function _extension_stats(unit, system)
        local ext = unit and ScriptUnit.has_extension(unit, system)
        if not ext then return {}, nil end
        if type(ext.stat_buffs) ~= "function" then return {}, ext end
        local ok, stats = pcall(ext.stat_buffs, ext)
        return ok and type(stats) == "table" and stats or {}, ext
    end

    function _forecast_health49(unit)
        if not unit then return nil end
        if HEALTH_ALIVE and HEALTH_ALIVE[unit]==false then return 0,nil end
        local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
        local api=core and core.smart_api
        if api and api.forecast_native and (not core.is_enabled or core:is_enabled()) then
            local hp,ext=api:forecast_native(unit,'health_system','current_health')
            return type(hp)=='number' and hp==hp and hp>=0 and hp<math.huge and hp or nil,ext
        end
        local ext=ScriptUnit.has_extension(unit,'health_system')
        if not ext or type(ext.current_health)~='function' then return nil,ext end
        local ok,hp=pcall(ext.current_health,ext)
        return ok and type(hp)=='number' and hp==hp and hp>=0 and hp<math.huge and hp or nil,ext
    end
    function _current_health(unit)
        local ext = unit and ScriptUnit.has_extension(unit, "health_system")
        if not ext or type(ext.current_health) ~= "function" then return nil, ext end
        local ok, value = pcall(ext.current_health, ext)
        value = ok and tonumber(value) or nil
        if not value or value <= 0 then return nil, ext end
        return value, ext
    end

    function _target_stagger_count(unit)
        -- No speculative No Respite stacks: use a live counter only if the runtime
        -- exposes one. Otherwise zero is intentionally conservative.
        local blackboards = rawget(_G, "BLACKBOARDS")
        local bb = blackboards and blackboards[unit]
        local direct = bb and tonumber(bb.stagger_count)
        if direct then return math.max(0, direct) end
        local stagger = bb and bb.stagger
        local nested = stagger and tonumber(stagger.stagger_count)
        if nested then return math.max(0, nested) end
        return 0
    end

    -- HOTFIX122: one bounded, source-compatible reason per weapon/action/stage.
    -- No guessed damage, charged values or artificial breakpoints are produced.
    local function _damage_unavailable122(reason, wp, action, detail)
        local telemetry=mod._damage_reasons122
        if type(telemetry)~="table" then
            telemetry={counts={},seen={},printed=0}
            mod._damage_reasons122=telemetry
        end
        telemetry.counts[reason]=(telemetry.counts[reason] or 0)+1
        local weapon=tostring(wp and wp.template_name or "unknown")
        local action_name=tostring(wp and wp.damage_action_name or action and action.kind or "unknown")
        local signature=weapon.."/"..action_name.."/"..reason
        if not telemetry.seen[signature] and telemetry.printed<24 then
            telemetry.seen[signature]=true
            telemetry.printed=telemetry.printed+1
            if mod.info then pcall(mod.info,mod,
                "SMARTDAMAGE122 event=UNAVAILABLE reason=%s weapon=%s action=%s detail=%s",
                tostring(reason),weapon,action_name,tostring(detail or "-"):sub(1,150)) end
        end
        return nil
    end

    function _estimate_noncrit_damage(player_unit, target_unit, breed, candidate, wp)
        if candidate then candidate.damage_source_profile22=nil end
        if not player_unit or not target_unit or not candidate or not candidate.hit_zone or not candidate.armor_type then
            return _damage_unavailable122("target_or_zone_missing",wp,nil)
        end
        local action = wp and wp.damage_action
        if type(action) ~= "table" then return _damage_unavailable122("native_action_missing",wp,action) end
        -- For explicitly charge-building actions the exact live charge is not available
        -- here; fail closed rather than manufacture a breakpoint.
        local kind = tostring(action.kind or "")
        local charge
        local staff28 = wp and type(wp.template_name)=="string"
            and wp.template_name:match("^forcestaff_p[1234]_m1$") ~= nil
        local immediate_staff28 = staff28 and not action.use_charge
            and (kind=="spawn_projectile" or kind=="flamer_gas_burst")
        local effect_forecast28=staff28 and wp.forecast_effect28
        -- DEV36: ordinary ammo flamer gas (not Purgatus). Native
        -- FlamerAction.damage_target sends hit_zone nil, charge 1 and DEFAULT
        -- power (min_power_level_multiplier 1); the burst uses target_index 1
        -- and the braced stream ramps per target from 1 on the server only,
        -- so index 1 is the conservative first-tick bound. Burn stacks stay
        -- a separate conditional effect and are never priced here.
        local gas_fc36=not staff28 and (kind=="flamer_gas" or kind=="flamer_gas_burst")
            and type(action.fire_configuration)=="table" and action.fire_configuration or nil
        local gas36=gas_fc36~=nil and type(gas_fc36.flamer_gas_template)=="table"
        local selected_scan29=wp and wp.native_collision_config28
        if type(selected_scan29)=='table' and wp.native_collision_kind28=='shoot_hit_scan' then
            charge=1
            if selected_scan29.use_charge==true then
                charge=wp.charge_level146
                if type(charge)~='number' or charge~=charge or charge<0 or charge>1 then
                    return _damage_unavailable122('live_charge_unverified',wp,action)
                end
            end
        elseif effect_forecast28=='native-flame-tick' and kind=='flamer_gas' then
            charge=1 -- native FlamerAction.damage_target, not stored charge
        elseif gas36 then
            charge=1 -- DEV36: same native FlamerAction.damage_target constant
        elseif effect_forecast28=='native-chain-root-interval' and kind=='chain_lightning' then
            charge=wp.charge_level146
            if type(charge)~='number' or charge~=charge or charge<0 or charge>1 then
                return _damage_unavailable122('live_charge_unverified',wp,action)
            end
        elseif immediate_staff28 then
            -- These native actions use charge_template for Peril payment, not
            -- charge construction. Both ActionSpawnProjectile and
            -- FlamerAction.damage_target send charge=1 for these actions.
            charge = 1
        elseif action.use_charge then
            charge=wp and wp.charge_level146
            if type(charge)~='number' or charge~=charge or charge<0 or charge>1 then
                return _damage_unavailable122('live_charge_unverified',wp,action)
            end
        elseif action.charge_template or action.charge_template_name or string.find(kind,'charge',1,true) then
            return _damage_unavailable122('live_charge_unverified',wp,action)
        end

        local profiles = candidate.damage_profile and {candidate.damage_profile} or _action_damage_profiles(action)
        if #profiles == 0 then return _damage_unavailable122("native_damage_profile_missing",wp,action) end

        local attacker_stat_buffs, attacker_buff_extension = _extension_stats(player_unit, "buff_system")
        if staff28 and kind=="spawn_projectile" then
            local modifier=attacker_stat_buffs.charge_level_modifier or 1
            local limits=NetworkConstants and NetworkConstants.weapon_charge_level
            if type(modifier)~="number" or modifier~=modifier or modifier<0 or modifier==math.huge then
                return _damage_unavailable122("native_charge_modifier_missing",wp,action)
            elseif modifier~=1 then
                if not limits or type(limits.min)~="number" or type(limits.max)~="number"
                    or limits.min~=limits.min or limits.max~=limits.max
                    or limits.min<0 or limits.max==math.huge or limits.max<limits.min then
                    return _damage_unavailable122("native_charge_limits_missing",wp,action)
                end
                charge=math.max(limits.min,math.min(limits.max,charge*modifier))
            end
        end
        local target_stat_buffs, target_buff_extension = _extension_stats(target_unit, "buff_system")
        -- DEV37: a prospective native rending debuff adds to the target's
        -- rending_multiplier stat (base 1) for this forecast only.
        if type(candidate.rending37)=='number' then
            target_stat_buffs=setmetatable({rending_multiplier=(tonumber(target_stat_buffs.rending_multiplier) or 1)
                +candidate.rending37},{__index=target_stat_buffs})
        end
        local _, target_health_extension = _current_health(target_unit)
        local target_toughness_extension = ScriptUnit.has_extension(target_unit, "toughness_system")
        local attacker_breed = _breed(player_unit)
        local attack_type_name = wp and wp.attack_type or "ranged"
        local attack_type = AttackSettings.attack_types[attack_type_name] or AttackSettings.attack_types.ranged
        local contact29=candidate.native_contact29
        local critical_forecast30=candidate.critical_forecast30==true and wp.twirl_forecast30==true
            and wp.template_name=='dual_stubpistols_p1_m1' and type(candidate.damage_profile)=='table'
            and (candidate.damage_profile.name=='dual_stub_pistols_base' or candidate.damage_profile.name=='dual_stub_pistols_special')
        -- DEV41: an Arc chain link passes its native node depth as target_index.
        local target_index = effect_forecast28 and candidate.target_index28 or candidate.target_index41 or 1
        -- DEV36: gas armor comes from the native nil-zone query, not the aim zone.
        local armor36=candidate.armor_type
        if gas36 then
            armor36=_armor_type(target_unit,breed,nil,attack_type_name)
            if not armor36 then return _damage_unavailable122('native_gas_armor_unknown',wp,action) end
        end
        if contact29 then
            if wp.native_collision_config28~=contact29.configuration or contact29.unit~=target_unit
                or contact29.zone~=candidate.hit_zone or contact29.armor~=candidate.armor_type
                or contact29.profile~=candidate.damage_profile or contact29.owner~=player_unit
                or contact29.epoch~=wp.owner_epoch18 or contact29.context~=wp.action_context18
                or contact29.start~=wp.action_start18 then return nil end
            target_index=contact29.index;charge=contact29.charge
        end
        -- DEV42: a forecast native explosion victim carries the shot charge and
        -- the WeaponSystem squared falloff instead of the profile range dropoff.
        local ex42=type(candidate.explosion42)=='table' and candidate.explosion42 or nil
        if ex42 then charge=ex42.charge end
        if type(target_index)~='number' or target_index<1 or target_index>8
            or target_index~=math.floor(target_index) then return nil end
        local distance = tonumber(candidate.distance) or 0
        local stagger_count = _target_stagger_count(target_unit)
        local total, counted = 0, 0
        local single_profile22
        local failure_reason, failure_detail

        for i = 1, #profiles do
            local dp = profiles[i]
            local damage_type = contact29 and contact29.damage_type
                or _damage_type_for(action, dp, i, charge, tonumber(candidate.distance), attacker_buff_extension and attacker_stat_buffs or nil)
            if type(dp) == "table" and damage_type then
                local ok_target, target_settings = pcall(DamageProfile.target_settings, dp, target_index)
                local ok_lerp, lerp_values = pcall(DamageProfile.lerp_values, dp, player_unit, target_index)
                local ok_power, power_level = pcall(Action.power_level, action, i)
                if ok_target and target_settings and ok_lerp and type(lerp_values) == "table" and ok_power and power_level then
                    power_level = contact29 and contact29.power or power_level * (tonumber(candidate.power_scale) or 1)
                    local ok_drop, dropoff_scalar = pcall(DamageProfile.dropoff_scalar, distance, dp, lerp_values)
                    if not ok_drop then dropoff_scalar = false end
                    if ex42 then dropoff_scalar=ex42.dropoff end
                    local damage_zone=candidate.native_nil_zone28 and nil or candidate.hit_zone
                    if candidate.native_nil_zone28 or gas36 then damage_zone=nil end
                    local hit_weakspot = damage_zone and _natural_weakspot(breed, damage_zone) or false
                    if contact29 then hit_weakspot=contact29.weakspot
                    elseif type(Weakspot)=='table' and type(Weakspot.hit_weakspot)=='function' then
                        local ok_weak,w=pcall(Weakspot.hit_weakspot,breed,damage_zone,player_unit)
                        if not ok_weak or type(w)~='boolean' then
                            return _damage_unavailable122('native_weakspot_unknown',wp,action)
                        end
                        hit_weakspot=w
                    end
                    -- Ordinary breakpoint evaluation remains noncritical. Only the exact
                    -- DEV26 prospective Twirl comparator requests the separate conditional
                    -- critical value; it never becomes a current damage/receipt estimate.
                    local ok_damage, damage = pcall(DamageCalculation.calculate,
                        dp, damage_type, target_settings, lerp_values, damage_zone,
                        power_level, charge, breed, nil, attacker_breed,
                        critical_forecast30==true, hit_weakspot, false, false, false, dropoff_scalar,
                        attack_type, attacker_stat_buffs, target_stat_buffs,
                        attacker_buff_extension, target_buff_extension, false,
                        target_health_extension, target_toughness_extension, armor36,
                        stagger_count, 0, false, distance, target_unit, false, 0, 0,
                        player_unit, nil, nil, target_index)
                    local raw_result=damage
                    damage = ok_damage and tonumber(damage) or nil
                    if damage and damage>=0 and damage<math.huge then
                        total, counted = total + damage, counted + 1
                        single_profile22=dp.name
                    elseif not failure_reason then
                        failure_reason=ok_damage and "native_damage_nonpositive" or "native_damage_calculation_failed"
                        failure_detail=ok_damage and tostring(raw_result) or tostring(raw_result):sub(1,140)
                    end
                elseif not failure_reason then
                    failure_reason=not ok_target and "native_target_settings_failed"
                        or not target_settings and "native_target_settings_missing"
                        or not ok_lerp and "native_lerp_failed"
                        or type(lerp_values) ~= "table" and "native_lerp_missing"
                        or not ok_power and "native_power_failed" or "native_power_missing"
                    failure_detail=not ok_target and tostring(target_settings)
                        or not ok_lerp and tostring(lerp_values)
                        or not ok_power and tostring(power_level) or "-"
                end
            elseif not failure_reason then
                failure_reason=type(dp)~="table" and "native_profile_invalid" or "native_damage_type_missing"
            end
        end
        candidate.damage_source_profile22=counted==1 and single_profile22 or nil
        if total==0 and counted==#profiles then
            candidate.native_zero_damage18=true
            return _damage_unavailable122("native_damage_nonpositive",wp,action,"exact-zero")
        end
        if total>0 and counted==#profiles then
            local telemetry=mod._damage_reasons122
            if telemetry then telemetry.success=(telemetry.success or 0)+1 end
            return total
        end
        return _damage_unavailable122(failure_reason or "native_no_positive_damage",wp,action,failure_detail)
    end

    -- Conditional native effect forecast. A stream tick is not a shot, and a
    -- root chain interval is not a guaranteed roll or collateral hit. Only
    -- this separate path supplies explicit depth/index/charge to the helper.
    function _staff_effect_forecast28(player_unit,target_unit,wt,action_name,fraction,d,opts)
        if not wt or not d or d.visible~=true or type(fraction)~='number'
            or fraction~=fraction or fraction<0 or fraction>1 then return nil end
        local action=wt.actions and wt.actions[action_name]
        local breed=_breed(target_unit)
        if not action or not breed then return nil end
        local source,lo,hi,index,zone,nil_zone
        if wt.name=='forcestaff_p3_m1' and action.kind=='chain_lightning' then
            -- PsykerSmiteTargetingActionModule takes its initial root from
            -- this exact native targeting service. Another selected unit is
            -- not an initial-depth victim of our prospective chain.
            local ext=ScriptUnit.has_extension(player_unit,'smart_targeting_system')
            local ok,data=pcall(function()return ext:targeting_data() end)
            if not ok or not data or data.unit~=target_unit then return nil end
            local r=action.damage_profile and action.damage_profile.random_damage
            r=r and r[1]
            if type(r)~='table' then return nil end
            lo,hi=r.min,r.max;index=1;zone='center_mass'
            source='native-chain-root-interval'
        elseif wt.name=='forcestaff_p2_m1' and action.kind=='flamer_gas' then
            local fc=action.fire_configuration
            local gas=fc and fc.flamer_gas_template
            local impact=gas and gas.damage and gas.damage.impact
            -- Current native warp_fire_auto has no hit-mass attenuation.
            -- A future template with attenuation needs actual hit-mass data.
            if not impact or impact.min_power_level_multiplier~=1 then return nil end
            index=opts and opts.target_index
            if type(index)~='number' or index<1 or index>8 or index~=math.floor(index) then return nil end
            lo,hi=1,1;zone='center_mass';nil_zone=true
            source='native-flame-tick'
        else return nil end
        if type(lo)~='number' or type(hi)~='number' or lo~=lo or hi~=hi
            or lo<0 or hi<lo or hi==math.huge then return nil end
        local armor_zone=zone
        if nil_zone then armor_zone=nil end
        local armor=_armor_type(target_unit,breed,armor_zone,'ranged')
        if not armor then return nil end
        local c={hit_zone=zone,armor_type=armor,distance=d.distance,
            power_scale=lo,target_index28=index,native_nil_zone28=nil_zone}
        local wp={template_name=wt.name,damage_action=action,damage_action_name=action_name,
            attack_type='ranged',charge_level146=fraction,forecast_effect28=source}
        local lower=_estimate_noncrit_damage(player_unit,target_unit,breed,c,wp)
        local upper=lower
        if hi~=lo then c.power_scale=hi;upper=_estimate_noncrit_damage(player_unit,target_unit,breed,c,wp) end
        if type(lower)~='number' or type(upper)~='number' or lower~=lower or upper~=upper
            or lower<=0 or upper<lower or upper==math.huge then return nil end
        return {damage_min=lower,damage_max=upper,hp=_current_health(target_unit),
            source=source,target_index=index,charge=fraction,effect='UNOBSERVED'}
    end

    -- R12: projected remaining native warp_fire DoT from CURRENT stacks only.
    -- weapon_buff_templates.warp_fire: interval 0.75 s, duration 8 s refreshed
    -- per stack, one stack removed per interval after expiry, tick power
    -- smoothstep(stacks/31)*500 with DamageProfileTemplates.warpfire, attack
    -- type buff, no hit zone. PowerLevel attack diff ratio is 1 and
    -- damage_output.min is 0, so one native calculation at power 500 per
    -- breed/armor scales linearly with smoothstep. Monsters/captains excluded
    -- (diminishing returns). Returns total, hp, seconds until DoT kills or nil.
    local warpfire_tick_r12,warpfire_tick_at_r12={},-math.huge
    local function smooth_r12(s)
        local x=s/31
        return x*x*(3-2*x)
    end
    function _warpfire_dot_r12(player_unit,target_unit,stacks,remaining)
        if not player_unit or not target_unit or type(stacks)~='number' or stacks~=stacks
            or stacks<1 or stacks>31 then return nil end
        local breed=_breed(target_unit)
        local tags=type(breed)=='table' and breed.tags
        if type(breed)~='table' or (type(tags)=='table' and (tags.monster or tags.captain)) then return nil end
        local hp=_current_health(target_unit)
        if not hp then return nil end
        local armor=_armor_type(target_unit,breed,nil,'buff')
        if not armor then return nil end
        local now=_now()
        if now-warpfire_tick_at_r12>2 or now<warpfire_tick_at_r12 then
            warpfire_tick_r12={};warpfire_tick_at_r12=now
        end
        local key=tostring(breed.name)..'|'..tostring(armor)
        local tick=warpfire_tick_r12[key]
        if tick==nil then
            local ok,profiles=pcall(require,'scripts/settings/damage/damage_profile_templates')
            local dp=ok and type(profiles)=='table' and profiles.warpfire
            if type(dp)~='table' then return nil end
            local value=_estimate_noncrit_damage(player_unit,target_unit,breed,
                {hit_zone='torso',native_nil_zone28=true,armor_type=armor,damage_profile=dp},
                {template_name='forcestaff_p2_m1',attack_type='buff',damage_action_name='warp_fire_dot_r12',
                    damage_action={power_level=500,damage_type=dp.damage_type}})
            tick=(type(value)=='number' and value>0 and value<math.huge) and value or false
            warpfire_tick_r12[key]=tick
        end
        if not tick then return nil end
        local n=math.floor(stacks)
        local r=(type(remaining)=='number' and remaining==remaining and remaining>=0
            and remaining<=8) and remaining or 8
        local full=math.max(1,math.floor(r/0.75))
        local total,ttk,step=0,nil,0
        for _=1,full do
            step=step+1;total=total+tick*smooth_r12(n)
            if not ttk and total>=hp then ttk=step*0.75 end
        end
        for k=n-1,1,-1 do
            step=step+1;total=total+tick*smooth_r12(k)
            if not ttk and total>=hp then ttk=step*0.75 end
        end
        return total,hp,ttk
    end

    -- DEV37: one prospective native phosphor_burn interval. weapon_buff_templates
    -- phosphor_burn: interval 0.55 s, max_stacks 1 (power smoothstep(1)*500),
    -- DamageProfileTemplates.phosphor_burning, damage type burning, attack type
    -- buff, no hit zone. Returns the tick (or nil) and whether the target
    -- already carries phosphor_burn (a refresh starts no new interval).
    local phosphor_tick37,phosphor_tick_at37={},-math.huge
    function _phosphor_tick37(player_unit,target_unit)
        if not player_unit or not target_unit then return nil end
        local breed=_breed(target_unit)
        if type(breed)~='table' then return nil end
        local burning=false
        local ext=ScriptUnit.has_extension(target_unit,'buff_system')
        if ext and type(ext.has_buff_using_buff_template)=='function' then
            local ok,value=pcall(ext.has_buff_using_buff_template,ext,'phosphor_burn')
            burning=ok and value==true
        end
        local armor=_armor_type(target_unit,breed,nil,'buff')
        if not armor then return nil,burning end
        local now=_now()
        if now-phosphor_tick_at37>2 or now<phosphor_tick_at37 then
            phosphor_tick37={};phosphor_tick_at37=now
        end
        local key=tostring(breed.name)..'|'..tostring(armor)
        local tick=phosphor_tick37[key]
        if tick==nil then
            local ok,profiles=pcall(require,'scripts/settings/damage/damage_profile_templates')
            local dp=ok and type(profiles)=='table' and profiles.phosphor_burning
            if type(dp)~='table' then return nil,burning end
            local value=_estimate_noncrit_damage(player_unit,target_unit,breed,
                {hit_zone='torso',native_nil_zone28=true,armor_type=armor,damage_profile=dp},
                {template_name='phosphor_pistol_p1_m1',attack_type='buff',damage_action_name='phosphor_burn_dev37',
                    damage_action={power_level=500,damage_type='burning'}})
            tick=(type(value)=='number' and value>0 and value<math.huge) and value or false
            phosphor_tick37[key]=tick
        end
        return tick or nil,burning
    end

    -- DEV37: extra damage of ONE follow-up identical shot on a surviving
    -- direct target after the native phosphor_rending_debuff (rending only
    -- acts on ArmorSettings.rending_armor_type_multiplier armor). False when
    -- the target already carries it (refresh adds nothing) or armor gains 0.
    local phosphor_rend37,phosphor_rend_at37,REND37={},-math.huge,{}
    function _phosphor_rend37(player_unit,target_unit,anchor,wp,amount)
        if not player_unit or not target_unit or type(anchor)~='table' or type(amount)~='number' then return nil end
        local breed=_breed(target_unit)
        if type(breed)~='table' or not anchor.hit_zone or not anchor.armor_type then return nil end
        local ext=ScriptUnit.has_extension(target_unit,'buff_system')
        if not ext or type(ext.has_buff_using_buff_template)~='function' then return nil end
        local ok,has=pcall(ext.has_buff_using_buff_template,ext,'phosphor_rending_debuff')
        if not ok then return nil end
        if has==true then return false end
        local mult=type(ArmorSettings)=='table' and type(ArmorSettings.rending_armor_type_multiplier)=='table'
            and ArmorSettings.rending_armor_type_multiplier[anchor.armor_type]
        if not mult or mult<=0 then return false end
        local now=_now()
        if now-phosphor_rend_at37>2 or now<phosphor_rend_at37 then phosphor_rend37={};phosphor_rend_at37=now end
        local key=tostring(breed.name)..'|'..tostring(anchor.armor_type)..'|'..tostring(anchor.hit_zone)
            ..'|'..tostring(wp and wp.mode_key)
        local v=phosphor_rend37[key]
        if v==nil then
            local c=REND37
            c.hit_zone=anchor.hit_zone;c.armor_type=anchor.armor_type;c.distance=anchor.distance
            c.damage_profile=anchor.damage_profile;c.rending37=nil
            local base=_estimate_noncrit_damage(player_unit,target_unit,breed,c,wp)
            c.rending37=amount
            local rended=_estimate_noncrit_damage(player_unit,target_unit,breed,c,wp)
            c.rending37=nil
            v=type(base)=='number' and type(rended)=='number' and rended>base and rended<math.huge
                and rended-base or false
            phosphor_rend37[key]=v
        end
        return v
    end

    -- DEV41: native Arc Rifle chain link damage per node depth. ChainLightning
    -- .execute_attack: chain_damage_settings profile, DEFAULT power 500, no
    -- charge, hit zone center_mass, target_index = node depth (1 root, 2 and 3
    -- jumps), the action's chain damage and attack type. Returns depth 1..5
    -- values (nil when unknown); a forecast, never a receipt.
    local arc_link41,arc_link_at41={},-math.huge
    function _arc_link41(player_unit,target_unit,arc,distance)
        if not player_unit or not target_unit or type(arc)~='table' or type(arc.profile)~='table'
            or type(arc.damage_type)~='string' then return nil end
        local breed=_breed(target_unit)
        if type(breed)~='table' then return nil end
        local attack=type(arc.attack_type)=='string' and arc.attack_type or 'ranged'
        local armor=_armor_type(target_unit,breed,'center_mass',attack)
        if not armor then return nil end
        local d=tonumber(distance)
        if not d or d~=d or d<0 or d>100 then return nil end
        local now=_now()
        if now-arc_link_at41>2 or now<arc_link_at41 then arc_link41={};arc_link_at41=now end
        local key=tostring(breed.name)..'|'..tostring(armor)..'|'..tostring(arc.profile.name or arc.template)..'|'..math.floor(d)
        local row=arc_link41[key]
        if row==nil then
            row={}
            -- Depth 4+ uses the profile's native default_target settings.
            for depth=1,math.min(5,1+(tonumber(arc.jumps) or 2)) do
                local value=_estimate_noncrit_damage(player_unit,target_unit,breed,
                    {hit_zone='center_mass',armor_type=armor,distance=d,damage_profile=arc.profile,target_index41=depth},
                    {template_name='arc_rifle_p1_m1',attack_type=attack,damage_action_name='arc_chain_link_dev41',
                        damage_action={power_level=500,damage_type=arc.damage_type}})
                row[depth]=(type(value)=='number' and value>0 and value<math.huge) and value or false
            end
            arc_link41[key]=row
        end
        return row[1] or nil,row[2] or nil,row[3] or nil,row[4] or nil,row[5] or nil
    end

    -- Explicit forecast API: prospective charge is never written into the live
    -- aim-point damage cache or reported as observed native charge/contact.
    function _staff_damage_forecast28(player_unit,target_unit,wt,action_name,fraction,d)
        local name=wt and wt.name
        if type(name)~='string' or not name:match('^forcestaff_p[1234]_m1$') then return nil end
        local action=wt.actions and wt.actions[action_name]
        if not action or not d or d.visible~=true or type(fraction)~='number'
            or fraction~=fraction or fraction<0 or fraction>1 then return nil end
        local kind=action.kind
        if kind~='spawn_projectile' and kind~='flamer_gas_burst' and kind~='trigger_explosion' then return nil end
        local breed=_breed(target_unit)
        if not breed then return nil end
        local zone=d.hit_zone or 'torso'
        local distance=d.distance
        local attack_type='ranged'
        if kind=='trigger_explosion' then
            -- Use close explosion damage only with a currently observed marker
            -- near the victim. The release path still repeats its native gate.
            local ude=ScriptUnit.has_extension(player_unit,'unit_data_system')
            local ok,position=pcall(function()
                if name=='forcestaff_p1_m1' and type(shared._staff_blast_marker17)=='function' then
                    return shared._staff_blast_marker17(player_unit)
                end
                local marker=ude:read_component('action_module_position_finder')
                return marker.position_valid==true and marker.position or nil
            end)
            local body=_unit_pos(target_unit)
            if not ok or not position or not body then return nil end
            local gap_ok,gap=pcall(function() return Vector3.length(position-body) end)
            if not gap_ok or type(gap)~='number' or gap~=gap or gap<0 or gap>1 then return nil end
            distance=gap;zone='torso';attack_type='explosion'
        end
        local armor_zone=zone
        if kind=='flamer_gas_burst' then armor_zone=nil end
        local armor=_armor_type(target_unit,breed,armor_zone,attack_type)
        if not armor then return nil end
        local candidate={hit_zone=zone,armor_type=armor,distance=distance,
            native_nil_zone28=kind=='flamer_gas_burst'}
        local forecast={template_name=name,damage_action=action,damage_action_name=action_name,
            attack_type=attack_type,charge_level146=action.use_charge and fraction or nil}
        local damage=_estimate_noncrit_damage(player_unit,target_unit,breed,candidate,forecast)
        if type(damage)~='number' or damage~=damage or damage<=0 or damage==math.huge then return nil end
        return damage,_current_health(target_unit)
    end

    -- NEXT28: one first-contact, non-critical plasma forecast. It does not
    -- count the conditional splash/penetrated victims as guaranteed damage.
    function _plasma_damage_forecast28(player_unit,target_unit,wt,action_name,fraction,d)
        local name=wt and wt.name
        if name~='plasmagun_p1_m1' and name~='plasmagun_p1_m2' then return nil end
        local action=wt.actions and wt.actions[action_name]
        if not action or action.kind~='shoot_hit_scan' or action.use_charge~=true
            or not d or d.visible~=true or type(fraction)~='number'
            or fraction~=fraction or fraction<0 or fraction>1 then return nil end
        local breed=_breed(target_unit)
        if not breed then return nil end
        local zone=d.hit_zone or 'torso'
        local armor=_armor_type(target_unit,breed,zone,'ranged')
        local ok,profile=pcall(Action.damage_template,action,1)
        if not armor or not ok or type(profile)~='table' then return nil end
        local candidate={hit_zone=zone,armor_type=armor,distance=d.distance,damage_profile=profile}
        local wp={template_name=name,damage_action=action,damage_action_name=action_name,
            attack_type='ranged',charge_level146=fraction}
        return _estimate_noncrit_damage(player_unit,target_unit,breed,candidate,wp),_current_health(target_unit)
    end

    function _enemy_points(unit, name, weakspot, allow_body, wp, stop21, basic21)
        local points = {}
        for i = 1, #points do points[i] = nil end
        wp = wp or {}
        -- DEV36: native gas sends hit_zone nil, so a head is never a damage weakspot.
        local useful = weakspot and wp.known and not wp.no_finesse and not wp.pellet and not wp.native_gas36
            and not HEAD_PRIORITY_EXCEPTIONS[name]
        local damage_candidate = weakspot and wp.known and not wp.native_gas36
        local body_allowed = allow_body or not useful
        local function add(point, node, kind, group, weight, damage_weakspot)
            if point then points[#points + 1] = {
                p=point, node_name=node, kind=kind, group=group, weight=weight,
                damage_weakspot=damage_weakspot == true,
            } end
        end
        if body_allowed then
            add(_center_mass_point(unit), "__center_mass", "body", "center", 0)
            for i = 1, 4 do
                if stop21 and stop21() then return points,#points end
                add(_node_pos(unit, BODY_NODES[i]), BODY_NODES[i], "body", "center", 0.02 * i)
            end
        end
        for i = 1, #HEAD_NODES do
            if stop21 and stop21() then return points,#points end
            add(_node_pos(unit, HEAD_NODES[i]), HEAD_NODES[i], useful and "weakspot" or "head",
                useful and "weakspot" or "fallback", useful and 0 or 0.36, damage_candidate)
        end
        -- New/variant enemy rigs do not always expose the legacy j_head/j_neck pivots.  The
        -- authoritative hit-zone center gives us one extra candidate which is still accepted
        -- only when a real player-shot ray first hits this exact unit on a non-shield zone.
        add(_zone_point(unit, "head"), "__zone:head", useful and "weakspot" or "head",
            useful and "weakspot" or "fallback", useful and 0.01 or 0.37, damage_candidate)
        if basic21 and #points>0 then return points,#points end
        local breed = _breed(unit)
        local zones = {}
        for zone, kind in pairs(breed and breed.hit_zone_weakspot_types or {}) do
            if stop21 and stop21() then return points,#points end
            if zone ~= "head" and kind ~= "shield" then zones[#zones + 1] = zone end
        end
        if stop21 and stop21() then return points,#points end
        table.sort(zones) -- deterministic; 0.1.16 deliberately keeps every declared weakspot
        for i = 1, #zones do
            if stop21 and stop21() then return points,#points end
            local zone = zones[i]
            add(_zone_point(unit, zone), "__zone:" .. zone, useful and "weakspot" or "body",
                useful and "weakspot" or "fallback", useful and 0 or 0.36, damage_candidate)
        end
        if body_allowed then
            for i = 5, #BODY_NODES do
                if stop21 and stop21() then return points,#points end
                add(_node_pos(unit, BODY_NODES[i]), BODY_NODES[i], "body", "fallback", 0.40)
            end
        end
        if #points == 0 and body_allowed then
            local rp = _unit_pos(unit)
            add(rp and rp + Vector3(0, 0, CFG.ENEMY_ROOT_Z), nil, "fallback", "fallback", 0.45)
        end
        return points, #points
    end

    CENTER_ZONES = {torso=true, center_mass=true, chest=true, stomach=true, pelvis=true, hips=true}
    function _is_center_zone(zone)
        return zone ~= nil and CENTER_ZONES[zone] == true
    end

    function _manual_head_limit(distance)
        return math.min(CFG.MANUAL_HEAD_MAX_DEG * RAD,
            math.atan2(CFG.MANUAL_HEAD_RADIUS_M, math.max(0.1, distance)))
    end

    -- Unit admission and the final destination are deliberately separate. An arm
    -- inside the small acquisition cone can lead to the center of THAT unit.
    function _select_point(center, weak, fallback, wp, old, intention, damage_weak)
        if intention then intention.choice_reason = "manual_head"; return intention end
        local evaluated_weak = damage_weak or weak
        if center then
            -- Damage-aware choice is allowed even for Arc/no_finesse and pellets, but
            -- only after deterministic NON-CRIT breakpoint/reliability checks pass.
            if evaluated_weak and evaluated_weak.damage_preferred == true then
                evaluated_weak.choice_reason = evaluated_weak.damage_reason == "hold"
                    and "damage_weakspot_hold" or "damage_weakspot"
                return evaluated_weak
            end
            if weak and not wp.pellet and not wp.no_finesse and not wp.native_gas36 then
                -- Legacy armor heuristic remains a fail-safe when the exact runtime
                -- calculator was unavailable. A completed exact evaluation that rejected
                -- the weakspot must not be overridden by this coarse rule.
                if weak.damage_estimate == nil and weak.native_zero_damage18~=true and _armor_weakspot_worthwhile(center, weak) then
                    weak.choice_reason = "armor_weakspot"; return weak
                end
                local was_weak = old and old.unit == center.unit and old.point_group == "weakspot"
                local limit = (was_weak and CFG.WEAKSPOT_EXIT_DEG or CFG.WEAKSPOT_ENTER_DEG) * RAD
                local extra = (was_weak and 0.40 or 0.25) * RAD
                if weak.damage_estimate==nil and center.damage_estimate==nil
                    and weak.native_zero_damage18~=true and weak.error <= limit and weak.error <= center.error + extra then
                    weak.choice_reason = "near_weakspot"; return weak
                end
            end
            center.choice_reason = "center_region"; return center
        end
        -- Without a visible center there is no exact center-vs-weakspot comparison.
        -- Preserve the legacy fallback semantics for no-finesse/pellet heads instead
        -- of turning an unevaluated damage candidate into synthetic head attraction.
        local out = weak or fallback or evaluated_weak
        if out then out.choice_reason = weak and "exposed_weakspot" or "visible_fallback" end
        return out
    end

    function _candidate_score(error_rad, point_weight, distance, objective)
        local deg = error_rad * DEG
        local dterm = math.min(1, distance / (objective and 45 or 55)) * 0.10
        return deg + (point_weight or 0) + dterm
    end

    -- 0.1.16: exact damage is still evaluated only for the final admitted enemy, but
    -- it is no longer restricted to center-vs-one-weakspot. Every declared weakspot
    -- that is geometrically reachable is probed, plus a bounded set of body nodes so
    -- armor-specific torso/limb routes can win when the current weapon/buffs make them
    -- materially better. Weakspot probes are never dropped by the body-ray budget.
    function _damage_cache_estimate(player_unit, target_unit, breed, candidate, wp)
        local now = _now()
        local cache = mod._damage_cache
        if not cache or not cache.entries then
            cache = {entries={},count=0}
            mod._damage_cache = cache
        end
        -- Estimates can only be reused in their sampled frame and player.
        -- Release the prior profiles when that ownership changes.
        if now~=cache.at or player_unit~=cache.player then
            if table.clear then table.clear(cache.entries)
            else for key in pairs(cache.entries) do cache.entries[key]=nil end end
            cache.at,cache.player,cache.count=now,player_unit,0
        end
        local key = table.concat({
            tostring(target_unit), tostring(candidate.hit_zone), tostring(candidate.armor_type),
            tostring(wp and wp.template_name or "?"), tostring(wp and wp.mode_key or "?"), tostring(candidate.distance), tostring(candidate.power_scale), tostring(candidate.damage_profile),
            tostring(wp and wp.charge_level146),
            tostring(wp and wp.calibration13 and wp.calibration13.identity22 or '?'),
            tostring(wp and wp.calibration13 and wp.calibration13.buffs22 or '?'),
        }, "|")
        local entry = cache.entries[key]
        candidate.damage_source_profile22=nil
        candidate.native_zero_damage18=nil
        candidate.shell_coverage=nil
        if entry and entry.weapon146==wp and entry.target==target_unit then
            candidate.damage_source_profile22=entry.profile22
            candidate.shell_coverage=entry.coverage146
            return entry.damage
        end
        local damage
        if wp and wp.pellet then
            if mod._v45_pellet_damage then
                damage = mod._v45_pellet_damage(player_unit,target_unit,breed,candidate,wp)
            end
        else
            damage = _estimate_noncrit_damage(player_unit,target_unit,breed,candidate,wp)
        end
        if damage then
            if not entry and cache.count>=96 then
                cache.entries={}
                cache.count=0
            end
            cache.entries[key]={target=target_unit,damage=damage,profile22=candidate.damage_source_profile22,
                weapon146=wp,coverage146=candidate.shell_coverage}
            if not entry then cache.count=cache.count+1 end
        end
        return damage
    end

    function mod._v45_pellet_damage(player,target,breed,candidate,wp)
        local now=_now()
        if now >= (mod._v45_footprint_until or 0) then
            mod._v45_footprint_until=now+0.10;mod._v45_footprint_rays=0
        end
        local cycle=mod._fire_cycle
        if (mod._v45_footprint_rays or 0)+cycle.FOOTPRINT_RAYS>cycle.FOOTPRINT_BUDGET then return nil end
        local point=candidate.point_box and candidate.point_box:unbox() or candidate.point
        local pos=_hook_camera(nil,mod._cached_player,player)
        if not point or not pos or not wp.mode or not wp.mode.shotshell then return nil end
        local diff=point-pos;local dist=Vector3.length(diff)
        if dist<0.1 then return nil end
        local forward=diff/dist
        local right=_normalize(Vector3.cross(forward,Vector3(0,0,1)))
        if not right then return nil end
        local up=Vector3.cross(right,forward)
        local aoe=mod._aoe116
        local horizontal_pitch=aoe and aoe.horizontal_pellet_pitch and aoe.horizontal_pellet_pitch(wp.mode.shotshell)
        mod._v45_footprint_rays=(mod._v45_footprint_rays or 0)+cycle.FOOTPRINT_RAYS
        local damage,coverage=cycle.footprint(wp.mode.shotshell,function(yaw,pitch)
            local direction=_normalize(forward+right*math.tan(yaw*RAD)+up*math.tan(pitch*RAD))
            local unit,_,zone=_shot_first_hit(pos,direction,dist+2,nil,wp)
            if _hit_belongs_to_target(unit,target) then return zone end
        end,function(zone,scale,dp)
            return _estimate_noncrit_damage(player,target,breed,
                {hit_zone=zone,armor_type=_armor_type(target,breed,zone,"ranged"),distance=dist,
                 power_scale=scale,damage_profile=dp},wp)
        end,_armor_type(target,breed,nil,"ranged"),horizontal_pitch and horizontal_pitch/RAD)
        candidate.shell_coverage=coverage
        return damage
    end


end
