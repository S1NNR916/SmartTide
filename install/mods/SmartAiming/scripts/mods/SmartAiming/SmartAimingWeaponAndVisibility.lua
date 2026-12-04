-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartAiming; original lines 537-1126
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local _action_damage_profiles = shared._action_damage_profiles
    local _alive = shared._alive
    local _gameplay_not_hub = shared._gameplay_not_hub
    local _is_training_mode = shared._is_training_mode
    local _normalize = shared._normalize
    local _now = shared._now
    local _safe_setting = shared._safe_setting
    local _unit_pos = shared._unit_pos
    local mod = shared.mod
    local function local_active_player()
        local pm = Managers and Managers.player
        if not pm then return nil end
        if type(pm.local_player_safe) == 'function' then
            local ok, player = pcall(pm.local_player_safe, pm, 1)
            if ok and player and not player.__deleted then return player end
        end
        return mod._cached_player and not mod._cached_player.__deleted and mod._cached_player or nil
    end

    -- Stable closure: no new callback allocation in the 60-Hz aim loop.
    -- HOTFIX103: the account/Steam whitelist ALWAYS exempts a human from
    -- spectator-triggered Legit. Legacy saved smartaim_trusted_observers91=false
    -- must not disable this exemption. Unknown trust state is fail-safe: do not
    -- force Legit until the shared registry can be queried successfully.
    local function trusted_observer91(player)
        local ok_core, core = pcall(get_mod, 'SmartCombatCore')
        local registry = ok_core and core and core.trusted_players91
        if not registry or type(registry.is_trusted) ~= 'function' then return true end
        local ok, trusted = pcall(registry.is_trusted, registry, player)
        if not ok then return true end
        return trusted == true
    end
    -- Runtime overlay, never a saved DMF preset change. Both camera correction
    -- and the synthetic trigger see the same effective trio.
    function _spectator_legit_active80()
        if not _safe_setting('smartaim_spectator_legit80', true)
            or not _gameplay_not_hub() or not mod._spectators80 then
            mod._spectator80_effective = false
            return false
        end
        local player = local_active_player()
        if not player then mod._spectator80_effective = false; return false end
        local dead = false
        if mod._team_death_fov then
            local ok, detected = pcall(mod._team_death_fov.active,
                mod._team_death_fov, _now(), player, trusted_observer91)
            dead = ok and detected == true
        end
        local ok, active = pcall(mod._spectators80.active, mod._spectators80,
            _now(), player, dead, trusted_observer91)
        mod._spectator80_effective = ok and active == true
        return mod._spectator80_effective
    end
    function _team_dead_profile_fov_cap()
        -- The old 3-degree-only Safety profile was superseded by the complete
        -- 1.6/20/360 temporary Legit overlay. No hidden cap on Custom or Rage.
        return nil
    end
    function _enemy_settings()
        if _spectator_legit_active80() then return 1.6, 20, 360 end
        return mod._trigger_profile.select(
            _safe_setting('enemy_fov', 6),
            _safe_setting('enemy_strength', 30),
            _safe_setting('enemy_max_speed', 720),
            _safe_setting('enemy_fov', 6),
            _safe_setting('enemy_strength', 30),
            _safe_setting('enemy_max_speed', 720),
            false)
    end

    local function model_fov(base, bonus)
        local cap = _team_dead_profile_fov_cap()
        local selected = mod._trigger_profile.fov(base, bonus, cap)
        -- HOTFIX56: model guidance must NEVER widen enemy ACQUISITION FOV.
        -- The FOV admits a visible enemy silhouette, not its chosen hitbox.
        return selected
    end
    function _enemy_fov_deg_for_profile(profile)
        local base = _enemy_settings()
        local bonus = not mod._spectator80_effective and profile and profile.pellet
            and CFG.SHOTGUN_FOV_BONUS_DEG or 0
        return model_fov(base, bonus)
    end

    function _enemy_fov_deg_for_target(target)
        local base = _enemy_settings()
        local bonus = not mod._spectator80_effective and target and target.pellet
            and CFG.SHOTGUN_FOV_BONUS_DEG or 0
        return model_fov(base, bonus)
    end

    -- v4.7.10.2: instrument the read-only SmartMelee target sensor. A failed weapon
    -- profile previously made this lane skip ALL ray/candidate work with no log.
    function _melee_profile_note(reason)
        local d = mod._melee_profile_diagnostics
        if not d then
            d = {}
            mod._melee_profile_diagnostics = d
        end
        d[reason] = (d[reason] or 0) + 1
    end

    -- v4.7.10.3: This helper MUST be declared before _weapon_action_aim_profile.
    -- A later `local function` is not visible to earlier Lua closures; calling its
    -- global namesake from inside pcall silently failed every melee-slot check.
    -- Keep the userdata method lookup INSIDE pcall: a destroyed engine extension
    -- can throw during the method call. This local closure is defined once.
    function _safe_extension_component(ude, component_name)
        return ude:read_component(component_name)
    end

    function _weapon_action_aim_profile(unit, action_name, attack_type, hint_action, hint_template_name)
        _melee_profile_note("requested")
        if unit == nil or type(action_name) ~= "string" then
            _melee_profile_note("missing_action")
            return nil
        end
        local ok_ext, ude = pcall(ScriptUnit.has_extension, unit, "unit_data_system")
        if not ok_ext or not ude then
            _melee_profile_note("missing_unit_data")
            return nil
        end
        local ok_inv, inv = pcall(_safe_extension_component, ude, "inventory")
        if not ok_inv or not inv or inv.wielded_slot ~= "slot_primary" then
            _melee_profile_note("not_melee_wielded")
            return nil
        end
        local ok_wa, wa = pcall(_safe_extension_component, ude, "weapon_action")
        if not ok_wa or not wa then
            _melee_profile_note("missing_weapon_action")
            return nil
        end
        local live_name = tostring(wa.template_name or "")
        local action, source = nil, nil

        -- SmartDefense builds its runtime combo graph from weapon_system:weapon_template().
        -- Use the very same live template first; WeaponTemplate.current_weapon_template(wa)
        -- can be missing/different while the live melee slot is already operational.
        local ok_we, we = pcall(ScriptUnit.has_extension, unit, "weapon_system")
        if ok_we and we then
            local ok_live, wt = pcall(function() return we:weapon_template() end)
            if ok_live and type(wt) == "table" and type(wt.actions) == "table" then
                action = wt.actions[action_name]
                if type(action) == "table" then source = "live" end
            end
        end
        if type(action) ~= "table" then
            local ok_static, wt = pcall(WeaponTemplate.current_weapon_template, wa)
            if ok_static and type(wt) == "table" and type(wt.actions) == "table" then
                action = wt.actions[action_name]
                if type(action) == "table" then source = "static" end
            end
        end

        -- If the two public lookups cannot resolve the selected action, accept ONLY
        -- the exact action table from SmartDefense's live graph, and ONLY when its
        -- weapon template ID still matches the currently equipped slot. This is a
        -- READ-ONLY sensor handoff, not an input, target or damage override.
        if type(action) ~= "table" and type(hint_action) == "table"
            and live_name ~= "" and type(hint_template_name) == "string"
            and hint_template_name == live_name then
            action, source = hint_action, "live_hint"
        end
        if type(action) ~= "table" then
            _melee_profile_note("missing_live_action")
            return nil
        end
        _melee_profile_note(source)
        local profiles = _action_damage_profiles(action)
        return {
            known = #profiles > 0, pellet = false, no_finesse = false,
            template_name = live_name ~= "" and live_name or "-",
            damage_types = {}, damage_action = action, damage_action_name = action_name,
            attack_type = attack_type or "melee",
        }
    end

    function _weapon_is_ranged(unit)
        if unit == nil then return false end
        local ude = ScriptUnit.has_extension(unit, "unit_data_system")
        if not ude then return false end
        local ok_inv, inv = pcall(ude.read_component, ude, "inventory")
        -- V4.4.24: slot_secondary is the authoritative ranged gate.  The old extra
        -- current_action_name check could remain on action_wield/action_unwield long enough
        -- to suppress the entire SmartAiming hot path; the mission log then showed scans=0.
        return ok_inv and inv ~= nil and inv.wielded_slot == "slot_secondary"
    end

    function _input_service()
        local im = Managers.input
        local s = mod._frame_input or (im and im:get_input_service("Ingame")) or nil
        if not s then return nil end
        local ok_null, is_null = pcall(s.is_null_service, s)
        if ok_null and is_null then return nil end
        return s
    end

    function _input_bool(service, name)
        if not service then return false end

        -- Read the physical action rule first, matching the proven SmartPet path.  This avoids
        -- depending on whether another mod/game system happened to poll InputService:_get
        -- on this exact frame and ignores simulated input owned by automation.
        local rule = service._actions and service._actions[name]
        if rule then
            local ok_real, real = pcall(function()
                local out
                if rule.filter then
                    out = rule.eval_func(rule.eval_obj, rule.eval_param)
                else
                    out = rule.default_func()
                    local action_type = rule.type
                    local meta = InputService.ACTION_TYPES and InputService.ACTION_TYPES[action_type]
                    local combiner = meta and meta.combine_func
                    if combiner and rule.callbacks then
                        for _, cb in ipairs(rule.callbacks) do
                            out = combiner(out, cb())
                        end
                    end
                end
                return out
            end)
            if ok_real and real ~= nil then return real == true end
        end

        local ok_has, has = pcall(service.has, service, name)
        if ok_has and not has then return false end
        local ok, value = pcall(service.get, service, name)
        if ok and value ~= nil then return value == true end
        ok, value = pcall(service._get, service, name)
        return ok and value == true or false
    end

    -- Unlike _input_bool, this NEVER falls back to service:get (which can be simulated).
    function _physical_hold(service,action_name)
        local rule = service and service._actions
            and service._actions[action_name or 'action_one_hold']
        if not rule then return false, false end
        local ok, value = pcall(function()
            if rule.filter then return rule.eval_func(rule.eval_obj, rule.eval_param) end
            local out = rule.default_func()
            local meta = InputService.ACTION_TYPES and InputService.ACTION_TYPES[rule.type]
            local combine = meta and meta.combine_func
            if combine and rule.callbacks then
                for _, cb in ipairs(rule.callbacks) do out = combine(out, cb()) end
            end
            return out
        end)
        return ok and value == true, ok and type(value)=="boolean"
    end

    function _safe_alternate_fire_active(ude)
        local component = ude:read_component("alternate_fire")
        return component ~= nil and component.is_active == true
    end

    function _safe_extension_resimulating(ude)
        return ude.is_resimulating
    end

    function _trigger_activation_ok19()
        if not _safe_setting("auto_fire",false) then return false end
        local mode=tonumber(_safe_setting("trigger_activation_mode19",4)) or 4
        if mode==4 then return true end
        if mode~=1 then return false end
        local service=_input_service()
        if _input_bool(service,"action_two_hold") or _input_bool(service,"action_two_pressed") then return true end
        local ext=mod._smart_targeting_ext
        local ude=ext and ext._unit_data_extension
        local ok,active=pcall(function() return ude and _safe_alternate_fire_active(ude) end)
        return ok and active==true
    end
    function _activation_ok(objective)
        -- One cached decision per render frame, not one counter per candidate/ray.
        local key = objective and "_frame_objective_active" or "_frame_enemy_active"
        if mod[key] ~= nil then return mod[key] end
        mod._stats.activation_checks = (mod._stats.activation_checks or 0) + 1
        local pass
        if objective and _safe_setting("objective_always_active", true) then
            pass = true
        else
            local service = _input_service()
            local ads = _input_bool(service, "action_two_hold") or _input_bool(service, "action_two_pressed")
            local firing = _input_bool(service, "action_one_hold") or _input_bool(service, "action_one_pressed")
            -- Toggle-ADS is an actual weapon state even when RMB is no longer held.
            local ext = mod._smart_targeting_ext
            local ude = ext and ext._unit_data_extension
            if not ads and ude then
                local ok, active = pcall(_safe_alternate_fire_active, ude)
                ads = ok and active == true
            end
            if ads then mod._stats.activation_ads = mod._stats.activation_ads + 1 end
            if firing then mod._stats.activation_firing = mod._stats.activation_firing + 1 end
            local mode = tonumber(_safe_setting("activation_mode", 3)) or 3
            if mode == 1 then pass = ads
            elseif mode == 2 then pass = firing
            elseif mode == 4 then pass = true
            else pass = ads or firing end
        end
        pass = pass == true
        mod[key] = pass
        if pass then mod._stats.activation_pass = mod._stats.activation_pass + 1 end
        return pass
    end

    function _breed(unit)
        local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
        if core and core.smart_api and core.smart_api.forecast_native and (not core.is_enabled or core:is_enabled()) then
            local breed=core.smart_api:forecast_native(unit,'unit_data_system','breed')
            if not breed then return nil,nil,nil end
            return breed,breed.name,breed.tags or {}
        end
        local ude = unit and ScriptUnit.has_extension(unit, "unit_data_system")
        if not ude or not ude.breed then return nil, nil, nil end
        local ok, breed = pcall(ude.breed, ude)
        if not ok or not breed then return nil, nil, nil end
        return breed, breed.name, breed.tags or {}
    end

    function _health_alive(unit)
        if unit == nil then return false end
        -- HOTFIX20: native health can already report death while the shared lookup
        -- is still true. Never wait speculatively, but never let stale TRUE revive a corpse.
        local ok_he, he = pcall(ScriptUnit.has_extension, unit, "health_system")
        if ok_he and he and type(he.is_alive)=="function" then
            local ok, v = pcall(he.is_alive, he)
            if ok and type(v)=="boolean" then return v end
        end
        return HEALTH_ALIVE and HEALTH_ALIVE[unit] == true or false
    end

    -- RAGE360: native short-radius query, not the ordinary 256-unit rotation.
    -- Source: broadphase_system.broadphase:query(pos,radius,out,side_names).
    -- Scratch storage belongs solely to this function; no shared scanner
    -- tables or global budgets are modified. Fail closed on missing side data.
    local function _rear_enemy_side146(player_unit)
        local ext=Managers and Managers.state and Managers.state.extension
        local ss=ext and ext:system('side_system')
        local side=ss and ss.side_by_unit and ss.side_by_unit[player_unit]
        return side,ext
    end
    function _is_enemy_unit146(player_unit,target_unit)
        if not player_unit or not target_unit then return false end
        local side=_rear_enemy_side146(player_unit)
        local lookup=side and side.enemy_units_lookup
        return type(lookup)=='table' and lookup[target_unit]~=nil and lookup[target_unit]~=false
    end
    function _nearby_enemy_units146(player_unit,radius,known_origin,nearest_first)
        local out=mod._rear_nearby_units146
        if not out then out={};mod._rear_nearby_units146=out end
        for i=#out,1,-1 do out[i]=nil end
        local r=tonumber(radius)
        if not r or r~=r or r<0.05 or r>6 then return out end
        local side,ext=_rear_enemy_side146(player_unit)
        if not side or type(side.relation_side_names)~='function'
            or type(side.enemy_units_lookup)~='table' then return out end
        local ok_names,names=pcall(side.relation_side_names,side,'enemy')
        if not ok_names or type(names)~='table' or not next(names) then return out end
        local sys=ext and ext:system('broadphase_system')
        local broadphase=sys and sys.broadphase
        local origin=known_origin or _unit_pos(player_unit)
        if not broadphase or type(broadphase.query)~='function' or not origin then return out end
        local ok,n=pcall(broadphase.query,broadphase,origin,r+0.000001,out,names)
        if not ok or type(n)~='number' or n<0 then
            for i=#out,1,-1 do out[i]=nil end
            return out
        end
        -- Native side lookup is an independent second authorization gate.
        -- Apply the exact radius to prevent a broadphase oversized cell from
        -- admitting an enemy outside the active 6m cap. No invented line-of-sight shortcut.
        local lookup=side.enemy_units_lookup
        local distances=nearest_first and {} or nil
        for i=#out,1,-1 do
            local unit=out[i]
            local pos=unit and _unit_pos(unit)
            local d=pos and Vector3.length(pos-origin)
            if not unit or not lookup[unit] or not d or d~=d or d>r then
                out[i]=out[#out];out[#out]=nil
            elseif distances then
                distances[unit]=d
            end
        end
        -- Reuse the already measured player-root distances. Only consumers
        -- requesting proximity ordering pay for this sort; no extra rays.
        if distances and #out>1 then
            table.sort(out,function(a,b)
                if distances[a]~=distances[b] then return distances[a]<distances[b] end
                return tostring(a)<tostring(b)
            end)
        end
        return out,true,distances
    end

    -- INFERNO146: local native side-filtered broadphase over the observed
    -- flame reach.  The normal 256-entity rotating scanner can omit a nearby
    -- horde in the current frame; this does not expand that global budget.
    -- Unlike rear360, this NEVER grants camera-turn or fire admission.
    function _nearby_staff_enemy_units146(player_unit,radius)
        local out=mod._staff_nearby_units146
        if not out then out={};mod._staff_nearby_units146=out end
        for i=#out,1,-1 do out[i]=nil end
        local r=tonumber(radius)
        if not r or r~=r or r==math.huge or r==-math.huge
            or r<1.0 or r>20.0 then return nil end
        local side,ext=_rear_enemy_side146(player_unit)
        if not side or type(side.relation_side_names)~='function'
            or type(side.enemy_units_lookup)~='table' then return nil end
        local names_ok,names=pcall(side.relation_side_names,side,'enemy')
        if not names_ok or type(names)~='table' or not next(names) then return nil end
        local sys=ext and ext:system('broadphase_system')
        local broadphase=sys and sys.broadphase
        local origin=_unit_pos(player_unit)
        if not broadphase or type(broadphase.query)~='function' or not origin then return nil end
        local ok,n=pcall(broadphase.query,broadphase,origin,r,out,names)
        if not ok or type(n)~='number' or n<0 then
            for i=#out,1,-1 do out[i]=nil end
            return nil
        end
        local lookup=side.enemy_units_lookup
        for i=#out,1,-1 do
            local unit=out[i]
            local pos=unit and _unit_pos(unit)
            local dist=pos and Vector3.length(pos-origin)
            if not unit or not lookup[unit] or not dist or dist>r or dist<.05 then
                out[i]=out[#out];out[#out]=nil
            end
        end
        return out
    end

    function _enemy_units(player_unit, fallback_origin)
        local out = mod._enemy_scratch
        local seen = mod._enemy_seen_scratch
        local broadphase_hits = mod._broadphase_scratch
        local hostile = mod._enemy_hostile_scratch
        local old_meta=getmetatable(hostile)
        if old_meta then old_meta.__index=nil end -- invalidate even on early world/side exit
        for i = #out, 1, -1 do out[i] = nil end
        for unit in pairs(seen) do seen[unit] = nil end
        for unit in pairs(hostile) do hostile[unit] = nil end
        for i = #broadphase_hits, 1, -1 do broadphase_hits[i] = nil end

        local ext = Managers.state and Managers.state.extension
        local side_sys = ext and ext:system("side_system")
        if not side_sys then return out end

        local side = player_unit and side_sys.side_by_unit and side_sys.side_by_unit[player_unit] or nil
        if not side then
            local side_name = side_sys:get_default_player_side_name()
            side = side_name and side_sys:get_side_from_name(side_name) or nil
        end
        if not side then return out end

        local relation_units = side:relation_units("enemy")
        if type(relation_units) == "table" then
            local count=#relation_units
            local cursor=tonumber(mod._enemy_scan_cursor146) or 1
            if cursor<1 or cursor>count then cursor=1 end
            local budget=math.min(count,256)
            for offset=0,budget-1 do
                local i=(cursor+offset-1)%count+1
                local unit = relation_units[i]
                if unit and not seen[unit] then
                    seen[unit] = true
                    hostile[unit] = true
                    out[#out + 1] = unit
                    mod._stats.relation_candidates = mod._stats.relation_candidates + 1
                end
            end
            mod._enemy_scan_cursor146=count>0 and ((cursor+budget-1)%count+1) or 1
        end

        local lookup=side.enemy_units_lookup
        local meta=getmetatable(hostile)
        if type(lookup)=='table' then
            if not meta then meta={};setmetatable(hostile,meta) end
            meta.__index=lookup
            local locked=mod._target and mod._target.unit
            if locked and lookup[locked] and not seen[locked] then
                out[#out+1]=locked;seen[locked]=true;hostile[locked]=true
            end
        elseif meta then meta.__index=nil end

        -- Psykhanium / Meat Grinder is special: spawned targets are discoverable through
        -- the enemy broadphase even when relation_units() is empty or incomplete. Reuse
        -- the same side-name broadphase path that Enemies Improved successfully uses there.
        -- Outside training this is only a fallback when relation_units returned nothing.
        if _is_training_mode() or #out == 0 then
            local broadphase_system = ext:system("broadphase_system")
            local broadphase = broadphase_system and broadphase_system.broadphase
            local ppos = (player_unit and _unit_pos(player_unit)) or fallback_origin
            local enemy_side_names = side.relation_side_names and side:relation_side_names("enemy") or nil
            if broadphase and ppos and enemy_side_names then
                local ok, count = pcall(broadphase.query, broadphase, ppos, CFG.TRAINING_BROADPHASE_DISTANCE, broadphase_hits, enemy_side_names)
                if ok and tonumber(count) and count > 0 then
                    local cursor=tonumber(mod._broadphase_scan_cursor146) or 1
                    if cursor<1 or cursor>count then cursor=1 end
                    local budget=math.min(count,256)
                    mod._broadphase_scan_cursor146=(cursor+budget-1)%count+1
                    for offset=0,budget-1 do
                        local i=(cursor+offset-1)%count+1
                        local unit = broadphase_hits[i]
                        if unit and not seen[unit] then
                            seen[unit] = true
                            hostile[unit] = true
                            out[#out + 1] = unit
                            mod._stats.broadphase_candidates = mod._stats.broadphase_candidates + 1
                        end
                    end
                end
            end
        end

        return out
    end

    function _physics_world()
        local ext = mod._smart_targeting_ext
        if ext and ext._unit == mod._cached_player_unit and ext._physics_world then
            return ext._physics_world
        end
        local wm = Managers.world
        if not wm or not wm:has_world("level_world") then return nil end
        local world = wm:world("level_world")
        return world and World.physics_world(world) or nil
    end

    function _hit_belongs_to_target(hit_unit, target_unit)
        if not hit_unit or not target_unit then return false end
        if hit_unit == target_unit then return true end
        local ok_parent, parent = pcall(Unit.get_data, hit_unit, "parent_unit")
        if ok_parent and parent == target_unit then return true end
        local ok_owner, owner = pcall(Unit.get_data, hit_unit, "owner_unit")
        return ok_owner and owner == target_unit or false
    end

    function mod.smartmelee_manual_surface18(player)
        if not mod:is_enabled() or player~=mod._cached_player_unit or not ALIVE[player] then return 'unknown' end
        local data=ScriptUnit.has_extension(player,'unit_data_system')
        local fp=data and data:read_component('first_person')
        local world=_physics_world()
        if not world or not fp or not fp.position or not fp.rotation then return 'unknown' end
        -- One short reticle query for unowned physical input. The sweep's
        -- collision filter excludes unrelated sensors. This query cannot
        -- certify a melee contact or authorize an attack against an object.
        local hits=PhysicsWorld.raycast(world,fp.position,Quaternion.forward(fp.rotation),6,
            'all','types','both','collision_filter','filter_player_character_melee_sweep')
        if hits==nil then return 'clear' end
        if type(hits)~='table' then return 'unknown' end
        local nearest_unit,nearest_actor,nearest_distance
        for i=1,#hits do
            local hit=hits[i]
            local actor=type(hit)=='table' and hit[4]
            local distance=actor and hit[2]
            if not actor or type(distance)~='number' or not (distance>=0 and distance<=6) then return 'unknown' end
            if not nearest_distance or distance<nearest_distance then
                local unit=Actor.unit(actor)
                if not unit then return 'unknown' end
                if not _hit_belongs_to_target(unit,player) then
                    nearest_unit,nearest_actor,nearest_distance=unit,actor,distance
                end
            end
        end
        if not nearest_unit then return 'clear' end
        local core=get_mod('SmartCombatCore')
        local policy=core and core.daemonhost_policy
        if _health_alive(nearest_unit) and _is_enemy_unit146(player,nearest_unit) then
            local breed,name=_breed(nearest_unit)
            if breed and policy and policy.target_allowed(nearest_unit,breed)
                and not (CLOSE_BURSTER_NAMES and CLOSE_BURSTER_NAMES[name])
                and Health.can_actor_collide_with_attack_type(nearest_unit,nearest_actor,'melee')==true then
                return 'hostile',nearest_unit,nearest_distance
            end
        end
        local destructible=mod._destructible88
        if destructible and destructible:known(nearest_unit) and destructible:manual_surface(nearest_unit,nearest_actor) then
            return 'mission-object'
        end
        return 'unsupported-surface'
    end

    function _hit_zone_name(target_unit, actor)
        if not target_unit or not actor then return nil end
        local ok, name = pcall(HitZone.get_name, target_unit, actor)
        return ok and name or nil
    end

    function _is_blocking_shield_zone(name, target_unit)
        if name == "shield" then return true end
        if name ~= "captain_void_shield" then return false end
        local guard = mod._boss_burster97
        local breed = target_unit and shared._breed and shared._breed(target_unit)
        -- Never accept a shield ray on an unknown target or an invulnerable
        -- phase. The exact boss shield collision is admitted when destructible.
        return not (target_unit and guard and guard.shield_damageable
            and guard.shield_damageable(target_unit, breed))
    end

    function _ray_note(reason, detail)
        local reasons = mod._stats.ray_reasons
        reasons[reason] = (reasons[reason] or 0) + 1
        if detail and not mod._ray_error_logged then
            mod._ray_error_logged = true
            mod:info("SMARTAIM RAY ERROR version=0.1.20 %s", tostring(detail))
        end
    end

    -- HOTFIX146 SOLID-WALL LOS: visibility is terrain/solid-cover geometry,
    -- NOT the first character hit by a shooting ray. Native projectile collision
    -- is still checked separately by _shot_first_hit and the actual fire gate.
    -- Uses the same *static* shooting-collision filter as the game's native
    -- object-penetration code. Missing world/API is UNKNOWN, never clear.
    local function _native_solid_direction146(from,to)
        local delta=to-from
        local distance=Vector3.length(delta)
        return distance>0.001 and delta/distance or nil,distance
    end
    function _solid_wall_los146(from, to)
        local pw = _physics_world()
        if not pw or not PhysicsWorld or type(PhysicsWorld.raycast) ~= 'function'
            or not from or not to then return nil, 'no-physics-world' end
        -- No per-ray closure or scratch allocation in the 60Hz path.
        local ok_delta, direction, distance = pcall(_native_solid_direction146, from, to)
        if not ok_delta or not distance or distance ~= distance or distance == math.huge
            or distance <= 0.001 or not direction then return nil, 'invalid-ray' end
        local ok, hit = pcall(PhysicsWorld.raycast, pw, from, direction,
            math.max(0.001, distance - 0.04), 'closest', 'types', 'statics',
            'collision_filter', 'filter_player_character_shooting_raycast_statics')
        if not ok then
            _ray_note('solid_los_error146')
            return nil, 'static-ray-error'
        end
        return not hit, hit and 'hard-wall146' or 'clear-solid146'
    end

    -- Native source: Breed.is_character excludes props, while Health.is_ragdolled
    -- recognizes bodies already owned by the death manager. Keep hard *dynamic*
    -- cover (e.g. door/prop) separate from people/minions/corpses. Unknown
    -- actors fail closed; they are not silently classified as characters.
    local function _soft_character_actor146(unit)
        if not unit then return false end
        -- Live characters are common; the native breed check is cheaper than
        -- asking the death manager on every ranged target ray.
        if Breed and type(Breed.unit_breed_or_nil)=='function'
            and type(Breed.is_character)=='function' then
            local ok,breed=pcall(Breed.unit_breed_or_nil,unit)
            if ok and breed then
                local check,is_character=pcall(Breed.is_character,breed)
                if check and is_character==true then return true end
            end
        end
        if Health and type(Health.is_ragdolled)=='function' then
            local ok, dead=pcall(Health.is_ragdolled,unit)
            if ok and dead==true then return true end
        end
        return false
    end

    function _shot_first_hit(from, direction, distance, preferred_target)
        local pw = _physics_world()
        if not pw then _ray_note("no_world"); return nil,nil,nil,nil,nil,nil,'no_world' end
        if not from or not direction or not distance or distance < CFG.MIN_RAY_DISTANCE then
            _ray_note("invalid_ray"); return nil,nil,nil,nil,nil,nil,'invalid_ray'
        end
        -- The stock player-shot query includes static AND dynamic shooting actors.
        -- A minion LOS query is an obstruction test (no hit means clear); it cannot
        -- prove a body hit. Never call process_hits: this function is read-only.
        -- Rewind=0 is also the stock policy for a local player, both host and client.
        local ok, hits = pcall(HitScan.raycast, pw, from, direction, distance,
            "both", "filter_player_character_shooting_raycast", 0)
        if not ok then _ray_note("api_error", hits); return nil,nil,nil,nil,nil,nil,'native_api_error' end
        if not hits then _ray_note("miss"); return nil,nil,nil,nil,nil,nil,'native_api_unavailable' end
        if type(hits) ~= "table" then _ray_note("bad_result", type(hits)); return nil,nil,nil,nil,nil,nil,'native_invalid_result' end
        local best_unit, best_position, best_zone, best_distance
        local preferred_position, preferred_zone, preferred_distance
        local nearest_unverified_solid_distance
        local local_unit = mod._cached_player_unit
        -- One ray may hit several actors of the SAME corpse. Reuse only
        -- adjacent actor classification in THIS native ray; never cache
        -- dynamic cover/door/target identity across frames or ray origins.
        local last_soft_unit,last_soft_result
        for i = 1, #hits do
            local hit = hits[i]
            if type(hit) ~= "table" then
                _ray_note("bad_result", "hit record is not a table"); return nil,nil,nil,nil,nil,nil,'native_invalid_result' 
            end
            local actor = hit.actor or hit[4]
            local position = hit.position or hit[1]
            local hit_distance = hit.distance or hit[2]
            if not actor or not position or type(hit_distance) ~= "number" then
                _ray_note("bad_result", "missing actor/position/distance"); return nil,nil,nil,nil,nil,nil,'native_invalid_result' 
            end
            local actor_ok, hit_unit = pcall(Actor.unit, actor)
            if not actor_ok or not hit_unit then _ray_note("actor_error", hit_unit); return nil,nil,nil,nil,nil,nil,'native_invalid_actor' end
            -- Match stock ordering: own actors are skipped BEFORE hit-zone lookup.
            local own_actor = _hit_belongs_to_target(hit_unit, local_unit)
            local zone
            if not own_actor then
                local zone_ok
                zone_ok, zone = pcall(HitZone.get_name, hit_unit, actor)
                if not zone_ok or zone == nil then
                    if mod._prophet87 and mod._prophet87:healthy(hit_unit) then
                        zone="prophet_orb87"
                    -- Collectible destructibles may have no minion HitZone table.
                    -- The native player-shot ray + explicit collectible registration
                    -- still identifies their actual shooting collision actors.
                    elseif mod._objectives and mod._objectives[hit_unit] and
                        not (mod._objective_destroyed and mod._objective_destroyed[hit_unit]) then
                        zone="collectible"
                    elseif mod._destructible88 and mod._destructible88:shot_actor_ok(hit_unit,actor) then
                        zone='destructible88'
                    else
                        -- HitZone.get_name may legally return nil for an actor
                        -- with no registered hit-zone. Stock ActionShootPellets
                        -- applies center_mass to REAL minions in a variant of
                        -- native ranged damage; it does not classify the world
                        -- or props as hostile bodies. Preserve occlusion.
                        local valid_breed=false
                        if zone_ok and Breed and type(Breed.unit_breed_or_nil)=="function" then
                            local ok_b, breed=pcall(Breed.unit_breed_or_nil,hit_unit)
                            valid_breed=ok_b and breed~=nil
                        end
                        if valid_breed then
                            zone="center_mass"
                            _ray_note("zone_fallback_minion95")
                        else
                            -- This actor still participates in the raycast.
                            -- Let Health decide whether it can obstruct the shot;
                            -- do NOT skip it and shoot through a wall.
                            zone="unclassified_obstacle95"
                            _ray_note("zone_non_minion95")
                        end
                    end
                end
            end
            if own_actor then
                _ray_note("skip_self")
            elseif mod._destructible88 and mod._destructible88:known(hit_unit)
                and not mod._destructible88:shot_actor_ok(hit_unit,actor) then
                -- Broken or non-shootable proxy, even when native HitZone calls it center_mass.
                _ray_note('skip_nonshootable_prop_actor')
            elseif zone == "afro" then
                -- Suppression/proximity shell, not flesh. Stock HitScan skips it too.
                -- Continue to the real body OR wall behind it; never accept the shell.
                _ray_note("skip_afro")
            else
                local collide_ok, collides = pcall(Health.can_actor_collide_with_attack_type, hit_unit, actor, "ranged")
                if not collide_ok then
                    local orb_actor
                    if mod._prophet87 and mod._prophet87:healthy(hit_unit)
                        and Unit and type(Unit.actor)=="function" then
                        local good, native_actor=pcall(Unit.actor,hit_unit,"destructible_ranged")
                        if good then orb_actor=native_actor end
                    end
                    if orb_actor and orb_actor==actor then
                        -- Only the exact native breakable ranged actor is admissible.
                        collides=true
                    elseif mod._objectives and mod._objectives[hit_unit] and
                        not (mod._objective_destroyed and mod._objective_destroyed[hit_unit]) then
                        -- Health.can_actor_collide is defined for minions; a verified
                        -- destructible must be evaluated by its shooting-ray actor.
                        collides=true
                    elseif mod._destructible88 and mod._destructible88:shot_actor_ok(hit_unit,actor) then
                        -- Native shootable prop actor, already validated by registry.
                        collides=true
                    elseif zone=="unclassified_obstacle95" then
                        -- No minion Health interface: unknown world actor
                        -- remains an opaque obstacle, never shot through.
                        collides=true
                        _ray_note("zone_opaque_obstacle95")
                    else
                        _ray_note("collision_error", collides); return nil,nil,nil,nil,nil,nil,'native_collision_error' 
                    end
                end
                if not collides then
                    _ray_note("skip_noncolliding")
                else
                    -- Keep the true ballistic FIRST hit for the fire gate, but
                    -- separately remember a real later collision with our target.
                    -- Never invent a hit-zone/target actor from geometry alone.
                    if preferred_target then
                        if _hit_belongs_to_target(hit_unit, preferred_target) then
                            if not preferred_distance or hit_distance < preferred_distance then
                                preferred_position, preferred_zone, preferred_distance = position, zone, hit_distance
                            end
                        elseif not preferred_distance or hit_distance<preferred_distance then
                            local soft
                            if hit_unit==last_soft_unit then soft=last_soft_result
                            else
                                soft=_soft_character_actor146(hit_unit)
                                last_soft_unit,last_soft_result=hit_unit,soft
                            end
                            if not soft and (not nearest_unverified_solid_distance
                                or hit_distance < nearest_unverified_solid_distance) then
                                nearest_unverified_solid_distance=hit_distance
                            end
                        end
                    end
                    if best_distance == nil or hit_distance < best_distance then
                        best_unit, best_position, best_zone, best_distance = hit_unit, position, zone, hit_distance
                    end
                end
            end
        end
        if not best_unit then
            _ray_note("miss")
            return nil,nil,nil,nil,nil,nil,'native_miss'
        end
        -- A non-character collider without a target-actor hit is UNKNOWN cover.
        -- Do not misclassify it as a soft actor just because the static ray is clear.
        local dynamic_obstacle = nearest_unverified_solid_distance ~= nil and
            (not preferred_distance or nearest_unverified_solid_distance < preferred_distance - 0.005)
        return best_unit, best_position, best_zone, preferred_position, preferred_zone,
            dynamic_obstacle == true, 'native_hits_valid'
    end

    function _accept_shot_hit(hit_unit, hit_position, hit_zone, target_unit)
        if not hit_unit then return false, nil, nil end
        if _is_blocking_shield_zone(hit_zone, target_unit) then
            mod._stats.shield_reject = mod._stats.shield_reject + 1
            _ray_note("shield")
            return false, hit_unit, hit_position, hit_zone
        end
        if not _hit_belongs_to_target(hit_unit, target_unit) then
            _ray_note("other_unit")
            return false, hit_unit, hit_position, hit_zone
        end
        _ray_note("target")
        return true, hit_unit, hit_position, hit_zone
    end

    function _ray_first_hit(from, to, target_unit, generic)
        if not from or not to or not target_unit then _ray_note('invalid_ray'); return false end
        local diff = to - from
        local distance = Vector3.length(diff)
        if distance < CFG.MIN_RAY_DISTANCE then _ray_note('invalid_ray'); return false end
        -- For ordinary targets, gather BOTH actual first contact and a later
        -- target-actor contact from the SAME native all-hits ray. Direct-hit
        -- semantics remain strict for destructibles and center-fire checks.
        local unit, position, zone, later_position, later_zone, unknown_solid_between, native_status =
            _shot_first_hit(from, diff / distance, distance + 0.20,
                generic and nil or target_unit)
        local admitted, hit_unit, hit_position, hit_zone =
            _accept_shot_hit(unit, position, zone, target_unit)
        if admitted then return true, hit_unit, hit_position, hit_zone, 'native-first-contact146', true end
        if generic then return false, hit_unit, hit_position, hit_zone, 'strict-objective146' end
        if not unit and not later_position then
            -- HitScan produced no usable actor at all. No native target hit
            -- can be verified; a second wall ray on each such empty candidate
            -- cannot make the aim/action legal, so do not spend it here.
            if native_status ~= 'native_miss' and native_status ~= 'native_hits_valid' then
                return false,nil,nil,nil,'native-query-unverified146',nil
            end
            return false, nil, nil, nil, 'native-target-unverified146',nil
        end
        -- A shield on the target is a real native shot obstacle, not a soft
        -- character occluder. Preserve all existing shield/rescue gates.
        if unit and _hit_belongs_to_target(unit, target_unit) then
            return false, hit_unit, hit_position, hit_zone, 'target-shield-or-invalid146'
        end
        local solid_clear, solid_reason = _solid_wall_los146(from, later_position or to)
        if solid_clear == false then
            _ray_note('hard_wall_los146')
            return false, hit_unit, hit_position, hit_zone, 'hard-wall146',false
        end
        if solid_clear==true and unknown_solid_between then
            _ray_note('unknown_dynamic_cover146')
            return false, hit_unit, hit_position, hit_zone, 'dynamic-solid-unverified146',true
        end
        if solid_clear == true and later_position and later_zone
            and not _is_blocking_shield_zone(later_zone, target_unit) then
            -- A player, living enemy or dead ragdoll is NOT hard terrain.
            -- This permits target acquisition/retention past soft actors,
            -- but does NOT grant FIRE or multi-hit. _current_center_first_hits
            -- still requires that the target is the real first collidable unit.
            _ray_note('soft_actor_los146')
            return true, target_unit, later_position, later_zone, 'soft-actor-clear146',true
        end
        -- No target actor/zone: do not claim a valid headshot or melee contact,
        -- even when the map geometry is clear. Distinguish from a hard wall.
        return false, hit_unit, hit_position, hit_zone,
            solid_clear == true and 'target-actor-unverified146' or (solid_reason or 'unknown-los146'),solid_clear
    end

    -- Three INDEPENDENT contracts: a native hit-zone is not structural LOS;
    -- structural CLEAR is not authority for ballistic fire. Return scalar values
    -- (no per-candidate table allocation) and reuse the static ray already
    -- performed by _ray_first_hit. Missing native data never becomes a head hit.
    function _target_los_status146(from,to,target,reason,solid_clear)
        if not target or not to or not from or type(shared._target_alive)~='function'
            or not shared._target_alive(target,false) or not _unit_pos(target) then
            return 'UNKNOWN','INVALID','DENIED','invalid-target146'
        end
        if reason=='hard-wall146' then return 'HARD_BLOCKED','VALID','DENIED',reason end
        if reason~='native-target-unverified146'
            and reason~='target-actor-unverified146' then
            return 'UNKNOWN','VALID','DENIED',reason or 'native-unknown146'
        end
        if solid_clear==nil then
            local clear,why=_solid_wall_los146(from,to)
            solid_clear=clear
            if clear==nil then return 'UNKNOWN','VALID','DENIED',why end
        end
        if solid_clear==false then return 'HARD_BLOCKED','VALID','DENIED','hard-wall146' end
        return 'CLEAR','VALID_POSITION_ONLY','UNVERIFIED',reason
    end
    function _target_los_admission146(from,to,target,generic)
        local visible,unit,position,zone,reason,clear=_ray_first_hit(from,to,target,generic)
        if visible then
            if type(shared._target_alive)~='function'
                or not shared._target_alive(target,false) or not _unit_pos(target) then
                return 'UNKNOWN','INVALID','DENIED','invalid-target146'
            end
            return 'CLEAR','VALID',reason=='native-first-contact146'
                and 'FIRST_CONTACT' or 'DENIED_SOFT_ACTOR',reason,zone,position
        end
        if generic then return 'UNKNOWN','UNVERIFIED','DENIED',reason end
        local structural,target_state,fire,why=_target_los_status146(from,to,target,reason,clear)
        return structural,target_state,fire,why,nil,nil
    end

    function _current_center_first_hits(cam_pos, cam_fwd, target_unit, max_distance, generic)
        if not cam_pos or not cam_fwd or not target_unit then return false end
        local direction = _normalize(cam_fwd)
        if not direction then return false end
        local unit, position, zone = _shot_first_hit(cam_pos, direction, math.max(1, max_distance or 60))
        return _accept_shot_hit(unit, position, zone, target_unit)
    end

    function _smartdefense_busy(t)
        local sd = get_mod("SmartCombatCore")
        -- A new ability transaction validates CURRENT facing/throw geometry. Do not let
        -- aim correction move that heading between validation and native F/G processing.
        if sd and sd._active ~= false and (sd._sa_tx or sd._sa_restore) then return true end
        if not _safe_setting("pause_for_smartdefense", true) then return false end
        if not sd or sd._active == false or (sd.is_enabled and not sd:is_enabled()) then return false end
        if type(sd._survival_input_due14617)=="function" then
            -- Core owns the deadlines and the admitted ranged-special hold.
            -- Use its current input decision for both camera and auto-fire.
            return sd._survival_input_due14617(t) or t < (tonumber(sd._input_veto_until) or 0)
        end
        -- A stale flag is not an indefinite camera veto. Match the Core
        -- source request TTLs (0.26 normal / 0.62 hard dodge), and require a
        -- real current timestamp; input arbitration remains authoritative.
        local function pending(flag,started,ttl)
            if not flag then return false end
            local at=tonumber(started)
            return at and at==at and at~=math.huge and at~=-math.huge
                and t>=at and t-at<=ttl
        end
        if pending(sd._dodge_request,sd._dodge_request_t,
            sd._dodge_request_hard and .62 or .26)
            or pending(sd._slide_request,sd._slide_request_t,.62)
            or pending(sd._parry_request,sd._parry_request_t,.40) then return true end
        if t < (tonumber(sd._block_hold_until) or 0) then return true end
        if t < (tonumber(sd._input_veto_until) or 0) then return true end
        -- An arbitrary v4.4 transaction (e.g. an ammo crate) is NOT a critical defense.
        return false
    end

    function _melee_counter_hint(t)
        local sd = get_mod("SmartCombatCore")
        if not sd or sd._active == false or (sd.is_enabled and not sd:is_enabled()) then return nil end
        local provider = type(sd.smartaim_melee_counter_hint) == "function" and sd.smartaim_melee_counter_hint
            or sd.smartaim_knife_hint
        if type(provider) ~= "function" then return nil end
        local ok, hint = pcall(provider, t)
        if not ok or type(hint) ~= "table" then return nil end
        -- V4.5.23 bugfix: an allow_select hint intentionally has unit=nil.  Requiring
        -- _health_alive(nil) discarded the whole pre-aim lane before it could select anything.
        if hint.allow_select ~= true and not _health_alive(hint.unit) then return nil end
        return hint
    end

    function mod.smartdefense_melee_target_status(now)
        local s = mod._melee_target_status
        if type(s) ~= "table" then return nil end
        local t = tonumber(now) or _now()
        local sampled_at=tonumber(s.t)
        if not sampled_at or t<sampled_at or t-sampled_at>0.18 then return nil end
        if s.unit ~= nil and not _health_alive(s.unit) then return nil end
        return s
    end

    function _companion_owns_view()
        -- A bounded Dual Shivs throw is owned by the Core input/view arbiter.
        -- Melee auto-aim must not tug the same orientation between snap and restore.
        local core = get_mod("SmartCombatCore")
        if core and core._shivs_tx ~= nil then return true end
        local ability = get_mod("SmartAbilities")
        -- A single bounded native G transaction owns the camera during
        -- verified aim. Never let regular ranged/melee aim tug against it.
        if ability and ability._sa_tx and ability._sa_view
            and ability._sa_view.tx==ability._sa_tx
            and not ability._sa_view.restore then return true end
        local ss = get_mod("SmartPetCommander")
        if not ss or (ss.is_enabled and not ss:is_enabled()) then return false end
        return ss._order_cancel ~= nil or ss._flame_auto_stage ~= nil or ss._heal_auto_stage ~= nil
            or ss._flame_view_restore_pending == true or ss._heal_view_restore_pending == true
    end

    OBJECTIVES = mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartAiming_objective_state")
    function _objective_note(reason)
        local d=mod._objective_reasons
        if not d then return end
        reason=tostring(reason or "unknown")
        d[reason]=(d[reason] or 0)+1
    end
    function _objective_alive(unit, known_extension)
        if mod._prophet87 and mod._prophet87:is_orb(unit) then
            return mod._prophet87:healthy(unit)
        end
        if mod._objective_destroyed and mod._objective_destroyed[unit] then
            _objective_note("already-destroyed");return false
        end
        local obj=known_extension or mod._objectives[unit]
        if obj==nil then
            -- A marker from markers_aio still represents native collectible data.
            obj=true
        end
        local he
        if ScriptUnit and ScriptUnit.has_extension then
            local ok,value=pcall(ScriptUnit.has_extension,unit,"health_system")
            if ok then he=value end
        end
        -- Only actual native Unit.alive determines if this destructible prop
        -- exists. Minion ALIVE[] can be false for a valid collectible unit.
        local function objective_native_alive(u)
            if not Unit or not Unit.alive then return false end
            local valid,live=pcall(Unit.alive,u)
            return valid and live==true
        end
        local ok,reason=OBJECTIVES.intact(unit,obj,objective_native_alive,he)
        if not ok then _objective_note(reason) end
        return ok
    end
    function _target_alive(unit, objective)
        if objective then return _objective_alive(unit) end
        if not _health_alive(unit) then return false end
        local breed=shared._breed and shared._breed(unit)
        return not (mod._boss_burster97 and mod._boss_burster97.boss_blocked(unit,breed))
    end
    function _objective_units()
        local out = mod._objective_scratch
        for k in pairs(out) do out[k] = nil end

        for unit, extension in pairs(mod._objectives) do
            if _objective_alive(unit,extension) then
                out[#out + 1] = unit
            else
                mod._objectives[unit] = nil
            end
        end

        -- markers_aio already tracks the x/4 Heretical Idol collectible destructibles. Reuse
        -- this public runtime table when available so SmartAiming works even if its registration
        -- hook was installed after an idol spawned during a hot reload.
        local markers = get_mod("markers_aio")
        local tracked = markers and markers.current_heretical_idol_markers
        if type(tracked) == "table" then
            for _, unit in pairs(tracked) do
                if _objective_alive(unit) then
                    local seen = false
                    for i = 1, #out do
                        if out[i] == unit then seen = true break end
                    end
                    if not seen then out[#out + 1] = unit end
                end
            end
        end
        return out
    end


end
