-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartAiming; original lines 537-1126
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local _action_damage_profiles = shared._action_damage_profiles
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
        local player = _direct_local_context()
        return player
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
    mod._native_physical_weapon_input = _physical_hold

    local function current_alternate_fire_active()
        local _, unit = _direct_local_context()
        local component = unit and _read_component(unit, "alternate_fire")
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
        return current_alternate_fire_active()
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
            if not ads then
                ads = current_alternate_fire_active()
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
    function _nearby_enemy_units146(player_unit,radius,known_origin,nearest_first,stop21)
        local out=stop21 and {} or mod._rear_nearby_units146
        if not out then out={};mod._rear_nearby_units146=out end
        if stop21 and stop21() then return nil end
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
            if stop21 and stop21() then return nil end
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
        if stop21 and stop21() then return nil end
        return out,true,distances
    end

    -- INFERNO146: local native side-filtered broadphase over the observed
    -- flame reach.  The normal 256-entity rotating scanner can omit a nearby
    -- horde in the current frame; this does not expand that global budget.
    -- Unlike rear360, this NEVER grants camera-turn or fire admission.
    function _nearby_staff_enemy_units146(player_unit,radius,stop21)
        local out={}
        if stop21 and stop21() then return nil end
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
            if stop21 and stop21() then return nil end
            local unit=out[i]
            local pos=unit and _unit_pos(unit)
            local dist=pos and Vector3.length(pos-origin)
            if not unit or not lookup[unit] or not dist or dist>r or dist<.05 then
                out[i]=out[#out];out[#out]=nil
            end
        end
        return out
    end

    function _enemy_units(player_unit, fallback_origin, stop21, identity_only21, private21)
        local out = private21 and {} or mod._enemy_scratch
        local seen = private21 and {} or mod._enemy_seen_scratch
        local broadphase_hits = private21 and {} or mod._broadphase_scratch
        local hostile = private21 and {} or mod._enemy_hostile_scratch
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

        local lookup=side.enemy_units_lookup
        local meta=getmetatable(hostile)
        if type(lookup)=='table' then
            if not meta then meta={};setmetatable(hostile,meta) end
            meta.__index=lookup
        elseif meta then meta.__index=nil end
        if identity_only21 then return out,type(lookup)=='table' end

        local relation_units = side:relation_units("enemy")
        if type(relation_units) == "table" then
            local count=#relation_units
            local cursor=tonumber(mod._enemy_scan_cursor146) or 1
            if cursor<1 or cursor>count then cursor=1 end
            local budget=math.min(count,stop21 and 32 or 256)
            local scanned=0
            for offset=0,budget-1 do
                if stop21 and stop21() then break end
                scanned=scanned+1
                local i=(cursor+offset-1)%count+1
                local unit = relation_units[i]
                if unit and not seen[unit] then
                    seen[unit] = true
                    hostile[unit] = true
                    out[#out + 1] = unit
                    mod._stats.relation_candidates = mod._stats.relation_candidates + 1
                end
            end
            mod._enemy_scan_cursor146=count>0 and ((cursor+scanned-1)%count+1) or 1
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
        if (not stop21 or not stop21()) and (_is_training_mode() or #out == 0) then
            local broadphase_system = ext:system("broadphase_system")
            local broadphase = broadphase_system and broadphase_system.broadphase
            local ppos = (player_unit and _unit_pos(player_unit)) or fallback_origin
            local enemy_side_names = side.relation_side_names and side:relation_side_names("enemy") or nil
            if broadphase and ppos and enemy_side_names then
                local ok, count = pcall(broadphase.query, broadphase, ppos, CFG.TRAINING_BROADPHASE_DISTANCE, broadphase_hits, enemy_side_names)
                if ok and tonumber(count) and count > 0 then
                    local cursor=tonumber(mod._broadphase_scan_cursor146) or 1
                    if cursor<1 or cursor>count then cursor=1 end
                    local budget=math.min(count,stop21 and 32 or 256)
                    local scanned=0
                    for offset=0,budget-1 do
                        if stop21 and stop21() then break end
                        scanned=scanned+1
                        local i=(cursor+offset-1)%count+1
                        local unit = broadphase_hits[i]
                        if unit and not seen[unit] then
                            seen[unit] = true
                            hostile[unit] = true
                            out[#out + 1] = unit
                            mod._stats.broadphase_candidates = mod._stats.broadphase_candidates + 1
                        end
                    end
                    mod._broadphase_scan_cursor146=(cursor+scanned-1)%count+1
                end
            end
        end

        return out,false
    end

    function mod._retire_enemy_scan21()
        for _,list in ipairs({mod._enemy_scratch,mod._broadphase_scratch}) do
            for i=#list,1,-1 do list[i]=nil end
        end
        for unit in pairs(mod._enemy_seen_scratch) do mod._enemy_seen_scratch[unit]=nil end
        local hostile=mod._enemy_hostile_scratch
        local meta=getmetatable(hostile)
        if meta then meta.__index=nil end
        for unit in pairs(hostile) do hostile[unit]=nil end
    end

    function _physics_world()
        local _, _, _, physics = _direct_local_context()
        return physics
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
        if not mod:is_enabled() then return 'unknown' end
        local _, unit, _, world = _direct_local_context()
        if not world or player ~= unit then return 'unknown' end
        local data=ScriptUnit.has_extension(player,'unit_data_system')
        local fp=data and data:read_component('first_person')
        if not fp or not fp.position or not fp.rotation then return 'unknown' end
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

    local function collision_finite28(n)
        return type(n)=='number' and n==n and math.abs(n)<math.huge
    end
    -- nil profile deliberately means the original generic sensor. An
    -- explicitly requested hitscan profile cannot silently fall back to it.
    function _selected_collision28(profile)
        if profile==nil then return nil,'GENERIC' end
        if type(profile)~='table' then return nil,'UNKNOWN' end
        if profile.attack_type=='melee' then return nil,'GENERIC' end
        local kind=profile.native_collision_kind28
        if kind~='shoot_hit_scan' then
            if kind==nil or kind=='unknown' then
                -- Non-hitscan callers keep their own native geometry owner.
                local mode=profile.mode
                if mode and mode.family~='hitscan' and mode.family~='unknown' then return nil,'GENERIC' end
                return nil,'UNKNOWN'
            end
            return nil,'GENERIC'
        end
        local cfg=profile.native_collision_config28
        if type(cfg)~='table' or type(cfg.hit_scan_template)~='table'
            or profile.owner_epoch18~=(mod._targeting_context_epoch18 or 0) then return nil,'UNKNOWN' end
        local _,unit,_,world=_direct_local_context()
        if not unit or not world then return nil,'UNKNOWN' end
        local ok,valid=pcall(function()
            local data=ScriptUnit.has_extension(unit,'unit_data_system')
            if not data or data.is_resimulating~=false then return false end
            local wa=data:read_component('weapon_action')
            local inventory=data:read_component('inventory')
            local slot=data:read_component('slot_secondary')
            if not wa or not inventory or not slot or inventory.wielded_slot~='slot_secondary'
                or wa.template_name~=profile.template_name or wa.action_context_id~=profile.action_context18
                or wa.start_t~=profile.action_start18 or wa.current_action_name~=profile.native_collision_action28
                or type(slot.special_active)~='boolean' or slot.special_active~=profile.special_active then return false end
            local selected=profile.damage_action_name
            local weapon=ScriptUnit.has_extension(unit,'weapon_system')
            local equipped=weapon and weapon._weapons and weapon._weapons.slot_secondary
            local template=equipped and equipped.weapon_template
            local action=template and template.actions and template.actions[selected]
            if template~=profile.native_collision_template28 or action~=profile.native_collision_settings28
                or type(action)~='table' then return false end
            local actual=slot.special_active and action.fire_special_configuration or
                mod._fire_cycle.active_configuration146(action,profile.native_collision_index28)
            if actual~=cfg then return false end
            if profile.native_collision_index28~=nil then
                local shot=data:read_component('action_shoot')
                local index=shot and shot.current_fire_config
                local list=action and action.fire_configurations
                if type(list)~='table' or #list==0 or not collision_finite28(index) or index%1~=0 then return false end
                if wa.current_action_name~=selected then index=math.max(1,math.min(index,#list)) end
                if index~=profile.native_collision_index28 then return false end
            end
            return true
        end)
        if not ok or not valid or profile.owner_epoch18~=(mod._targeting_context_epoch18 or 0) then return nil,'UNKNOWN' end
        return cfg,'SELECTED'
    end
    -- Native 1.13.4 ActionShootHitScan: configured two-test list is a
    -- static ray plus dynamic sphere; no native attack or process_hits call.
    -- All tuples are decision-local and invalid/missing results fail closed.
    local function collision_hits28(pw,from,direction,distance,config)
        if type(HitScan)~='table' or type(HitScan.raycast)~='function' then return nil,'native_api_unavailable' end
        local tests
        if config then
            local template=config.hit_scan_template
            if type(template)~='table' or not collision_finite28(template.range) or template.range<=0 then
                return nil,'native_config_unknown28'
            end
            distance=math.min(distance,template.range)
            tests=template.collision_tests
        end
        if not collision_finite28(distance) or distance<CFG.MIN_RAY_DISTANCE then return nil,'invalid_ray' end
        if tests==nil then
            local ok,hits=pcall(HitScan.raycast,pw,from,direction,distance,'both','filter_player_character_shooting_raycast',0)
            if not ok then return nil,'native_api_error',hits end
            if type(hits)~='table' then return nil,hits==nil and 'native_api_unavailable' or 'native_invalid_result' end
            return hits,nil,distance
        end
        if type(tests)~='table' or #tests~=2 or type(HitScan.sphere_sweep)~='function' then return nil,'native_config_unknown28' end
        local all={};local ray,sphere=false,false
        for i=1,#tests do
            local test=tests[i]
            local ok,hits
            if type(test)~='table' then return nil,'native_config_unknown28' end
            if test.test=='ray' and test.against=='statics' and test.collision_filter=='filter_player_character_shooting_raycast_statics'
                and test.radius==nil and not ray then
                ray=true;ok,hits=pcall(HitScan.raycast,pw,from,direction,distance,test.against,test.collision_filter,0)
            elseif test.test=='sphere' and test.against=='dynamics' and test.collision_filter=='filter_player_character_shooting_raycast_dynamics'
                and collision_finite28(test.radius) and test.radius>0 and not sphere then
                sphere=true;ok,hits=pcall(HitScan.sphere_sweep,pw,from,direction,distance,test.against,test.collision_filter,0,test.radius)
            else return nil,'native_config_unknown28' end
            if not ok then return nil,'native_api_error',hits end
            if type(hits)~='table' or #hits>256 then return nil,'native_invalid_result' end
            for j=1,#hits do
                local h=hits[j];local d=type(h)=='table' and (h.distance or h[2])
                if not collision_finite28(d) or d<0 or d>distance+1e-5 then return nil,'native_invalid_result' end
                all[#all+1]=h
            end
        end
        if not ray or not sphere then return nil,'native_config_unknown28' end
        table.sort(all,function(a,b) return (a.distance or a[2])<(b.distance or b[2]) end)
        return all,nil,distance
    end
    -- OFF99: apply the stock game hit-scan pass-through contract, not a
    -- blanket player/collision filter. No change to native attack execution.
    local ally_native99={
        mass=require("scripts/utilities/attack/hit_mass"),
        friendly=require("scripts/utilities/attack/friendly_fire"),
        scan=require("scripts/utilities/attack/hit_scan"),
        power=require("scripts/settings/damage/power_level_settings"),
    }
    function ally_native99.qualifies(owner,unit,zone,distance,config)
        if not owner or not unit or not zone or zone:find('shield',1,true) or not HEALTH_ALIVE[unit]
            or not Breed.is_player(Breed.unit_breed_or_nil(unit))
            or Managers.state.extension:system("side_system"):is_ally(owner,unit)~=true
            or Health.is_damagable(unit)~=true or Health.is_ragdolled(unit)~=false
            or ally_native99.friendly.is_enabled(owner,unit,"ranged")~=false then return false end
        if ally_native99.scan.inside_faded_player(Breed.unit_breed_or_nil(unit),distance)==true then return true end
        local template=config and config.hit_scan_template
        local damage=template and template.damage
        local impact=damage and damage.impact
        local dp=impact and impact.damage_profile
        if not dp or config.use_charge or impact.destroy_on_impact
            or impact.explosion_template or impact.armor_explosion or impact.hitmass_consumed_explosion
            or impact.explode_on_minion_hit or impact.explode_once then return false end
        local power=template.power_level or ally_native99.power.default_power_level
        if not collision_finite28(power) then return false end
        local lerp=DamageProfile.lerp_values(dp,owner)
        -- Both native critical states and possible weakspot states must
        -- agree: no consumed mass and no native armor/impact stop.
        for crit=0,1 do
            for weak=0,1 do
                if ally_native99.mass.target_hit_mass(owner,unit,weak==1,crit==1,"ranged")~=0 then return false end
            end
            local attack,imp=DamageProfile.max_hit_mass(dp,power,1,lerp,crit==1,owner,"ranged")
            if type(attack)~="number" or type(imp)~="number" or attack~=attack or imp~=imp
                or attack<0 or imp<0 or ally_native99.mass.stopped_attack(unit,zone,attack,imp,impact)~=false then return false end
        end
        return true
    end
    function ally_native99.transparent(owner,unit,zone,distance,config)
        local ok,value=pcall(ally_native99.qualifies,owner,unit,zone,distance,config)
        return ok and value==true
    end
    local function shot_first_hit30(from, direction, distance, preferred_target, profile, contacts29, forecast_config)
        local pw = _physics_world()
        if not pw then _ray_note("no_world"); return nil,nil,nil,nil,nil,nil,'no_world' end
        if not from or not direction or not collision_finite28(distance) or distance < CFG.MIN_RAY_DISTANCE then
            _ray_note("invalid_ray"); return nil,nil,nil,nil,nil,nil,'invalid_ray'
        end
        local config,kind=_selected_collision28(profile)
        if kind=='UNKNOWN' then _ray_note('native_config_unknown28');return nil,nil,nil,nil,nil,nil,'native_config_unknown28' end
        if forecast_config then
            if kind~='SELECTED' then return nil,nil,nil,nil,nil,nil,'native_context_retired28' end
            config=forecast_config -- private exact registered Twirl forecast, not an admission
        end
        local hits,reason,limit=collision_hits28(pw,from,direction,distance,config)
        if not hits then _ray_note(reason,limit);return nil,nil,nil,nil,nil,nil,reason end
        if _physics_world()~=pw then return nil,nil,nil,nil,nil,nil,'native_context_retired28' end
        if contacts29 and (not config or #hits>128) then return nil,nil,nil,nil,nil,nil,'native_contact_limit29' end
        local best_unit, best_position, best_zone, best_distance
        local preferred_position, preferred_zone, preferred_distance
        local nearest_unverified_solid_distance
        local ambiguous_first28=false
        local local_unit = mod._cached_player_unit
        -- One ray may hit several actors of the SAME corpse. Reuse only
        -- adjacent actor classification in THIS native ray; never cache
        -- dynamic cover/door/target identity across frames or ray origins.
        local last_soft_unit,last_soft_result
        for i = 1, #hits do
            if contacts29 and contacts29.stop() then return nil,nil,nil,nil,nil,nil,'native_contact_budget29' end
            local hit = hits[i]
            if type(hit) ~= "table" then
                _ray_note("bad_result", "hit record is not a table"); return nil,nil,nil,nil,nil,nil,'native_invalid_result' 
            end
            local actor = hit.actor or hit[4]
            local position = hit.position or hit[1]
            local hit_distance = hit.distance or hit[2]
            if not actor or not position or not collision_finite28(hit_distance) or hit_distance<0
                or config and hit_distance>limit+1e-5 then
                _ray_note("bad_result", "missing actor/position/distance"); return nil,nil,nil,nil,nil,nil,'native_invalid_result' 
            end
            local actor_ok, hit_unit = pcall(Actor.unit, actor)
            if not actor_ok or not hit_unit then _ray_note("actor_error", hit_unit); return nil,nil,nil,nil,nil,nil,'native_invalid_actor' end
            -- Match stock ordering: own actors are skipped BEFORE hit-zone lookup.
            local own_actor = _hit_belongs_to_target(hit_unit, local_unit)
            local zone,exact_zone29
            if not own_actor then
                local zone_ok
                zone_ok, zone = pcall(HitZone.get_name, hit_unit, actor)
                exact_zone29=zone_ok and type(zone)=="string" and zone or nil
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
                if config and type(collides)~='boolean' then
                    return nil,nil,nil,nil,nil,nil,'native_collision_unknown28'
                end
                if not collides then
                    _ray_note("skip_noncolliding")
                elseif kind=='SELECTED' and hit_unit~=preferred_target and Health
                    and type(Health.is_ragdolled)=='function' and select(2,pcall(Health.is_ragdolled,hit_unit))==true then
                    -- Native HitScan.process_hits (hit_scan.lua): a body owned
                    -- by the death manager is only pushed (attack_ragdoll) and
                    -- the ray continues without consuming hit mass. A corpse in
                    -- front of a living enemy is not a shot obstacle.
                    _ray_note("native_ragdoll_pass")
                elseif kind=='SELECTED' and not contacts29 and not forecast_config and exact_zone29
                    and ally_native99.transparent(local_unit,hit_unit,exact_zone29,hit_distance,config) then
                    _ray_note("native_ally_pass99")
                else
                    if contacts29 then
                        local x,y,z=Vector3.x(position),Vector3.y(position),Vector3.z(position)
                        if not collision_finite28(x) or not collision_finite28(y) or not collision_finite28(z) then
                            return nil,nil,nil,nil,nil,nil,'native_contact_position29'
                        end
                        contacts29[#contacts29+1]={unit=hit_unit,zone=exact_zone29,
                            distance=hit_distance,x=x,y=y,z=z}
                    end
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
                    if best_distance == nil or hit_distance < best_distance-(config and 1e-7 or 0) then
                        best_unit, best_position, best_zone, best_distance = hit_unit, position, zone, hit_distance
                        ambiguous_first28=false
                    elseif config and math.abs(hit_distance-best_distance)<=1e-7
                        and (hit_unit~=best_unit or zone~=best_zone) then
                        -- Equal-depth competing actors/zones have no confirmed
                        -- winning surface. Treat that tie as blocked, never
                        -- prefer a target over static cover or a shield.
                        ambiguous_first28=true
                    end
                end
            end
        end
        if ambiguous_first28 then
            _ray_note('native_ambiguous_first28');return nil,nil,nil,nil,nil,nil,'native_ambiguous_first28'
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

    function _shot_first_hit(from,direction,distance,preferred_target,profile,contacts29)
        return shot_first_hit30(from,direction,distance,preferred_target,profile,contacts29)
    end
    -- Same native ray/actor authority, only the registered equal-geometry
    -- configurations of a hypothetical exact dual-stub route. No guessed index.
    function _twirl_contact_forecast30(from,to,owner,wp,target,action,hand,stop)
        if type(stop)~='function' or stop() or not from or not to or not target
            or owner~=mod._cached_player_unit then return nil end
        local selected,kind=_selected_collision28(wp)
        local wt=wp and wp.native_collision_template28
        if kind~='SELECTED' or not wt or wt.name~='dual_stubpistols_p1_m1' then return nil end
        local name=hand and ('action_special_shoot_'..hand) or 'action_shoot_hip'
        if (hand and hand~='right' and hand~='left') or action~=wt.actions[name]
            or action.kind~='shoot_hit_scan' or action.multi_fire_mode~='single'
            or action.ammunition_usage~=1 or action.use_charge or action.fire_special_configuration then return nil end
        local list=action.fire_configurations
        if type(list)~='table' or #list~=2 then return nil end
        local cfg=list[1]
        local scan=cfg and cfg.hit_scan_template
        local impact=scan and scan.damage and scan.damage.impact
        local dp=impact and impact.damage_profile
        local expected=hand and 'dual_stub_pistols_special' or 'dual_stub_pistols_base'
        if type(dp)~='table' or dp.name~=expected or scan.range~=100 or cfg.use_charge
            or type(cfg.damage_type)~='string' or cfg.ammo_pool_index~=nil then return nil end
        for i=1,#list do
            local c=list[i]
            if c.hit_scan_template~=scan or c.damage_type~=cfg.damage_type or c.ammo_pool_index~=nil
                or c.use_charge or (hand and c.reference_attachment_id~=hand) then return nil end
        end
        local world=_physics_world()
        local delta=to-from;local distance=Vector3.length(delta)
        if not world or not collision_finite28(distance) or distance<CFG.MIN_RAY_DISTANCE
            or distance>scan.range then return nil end
        local hits={stop=stop}
        local u,_,zone=shot_first_hit30(from,delta/distance,scan.range,target,wp,hits,cfg)
        if stop() or u~=target or type(zone)~='string' or not _health_alive(u)
            or not _is_enemy_unit146(owner,u) or _is_blocking_shield_zone(zone,u) then return nil end
        local exact
        for i=1,#hits do
            local h=hits[i]
            if h.unit==u and h.zone==zone and (not exact or h.distance<exact.distance) then exact=h end
        end
        if not exact then return nil end
        local breed=_breed(u)
        local armor=breed and shared._armor_type(u,breed,zone,'ranged')
        if not armor or stop() then return nil end
        -- Detached estimate only: actual resource and admission consumers
        -- retain native arrays and live index. Both hand configurations here
        -- share the same damage and scan; neither is claimed selected.
        local da={};for k,v in pairs(action) do da[k]=v end
        da.fire_configurations=nil;da.fire_configuration=cfg
        local c={hit_zone=zone,armor_type=armor,distance=exact.distance,damage_profile=dp}
        local estimate={damage_action=da,template_name=wt.name,attack_type='ranged',twirl_forecast30=true}
        local damage=shared._estimate_noncrit_damage(owner,u,breed,c,estimate)
        if stop() then return nil end
        c.critical_forecast30=true
        local crit=shared._estimate_noncrit_damage(owner,u,breed,c,estimate)
        if stop() or _physics_world()~=world or _selected_collision28(wp)~=selected
            or not collision_finite28(damage) or damage<=0 or not collision_finite28(crit) or crit<=0 then return nil end
        return {damage=damage,critical_damage=crit,unit=u,zone=zone,profile=dp.name,hand=hand,
            configuration=cfg,selected_index='NOT_ASSERTED',geometry='EXACT_REGISTERED_PROSPECTIVE_FIRST_CONTACT'}
    end

    -- DEV41: native ChainLightning jump line of sight (_has_line_of_sight):
    -- node enemy_aim_target_02 to node, direct then up / right / left offset
    -- rays on filter_chain_lightning_line_of_sight; a target in cover
    -- (breed cover_config and blackboard cover.is_in_cover) skips the check.
    -- Returns true, false, or nil when a node or the world is unknown.
    function _arc_los41(source,target)
        local pw=_physics_world()
        if not pw or not source or not target or not _health_alive(target) then return nil end
        local b=_breed(target)
        local boards=rawget(_G,'BLACKBOARDS')
        local bb=b and b.cover_config and type(boards)=='table' and boards[target]
        if bb and type(bb.cover)=='table' and bb.cover.is_in_cover==true then return true end
        if not Unit.has_node(source,'enemy_aim_target_02') or not Unit.has_node(target,'enemy_aim_target_02') then return nil end
        local from=Unit.world_position(source,Unit.node(source,'enemy_aim_target_02'))
        local to=Unit.world_position(target,Unit.node(target,'enemy_aim_target_02'))
        local delta=to-from
        local distance=Vector3.length(delta)
        if not collision_finite28(distance) then return nil end
        if distance<.01 then return true end
        local direction=delta/distance
        local right=Vector3.cross(direction,Vector3.up())*.5
        local starts={from,from+Vector3.up(),from+right,from-right}
        for i=1,4 do
            local hit=PhysicsWorld.raycast(pw,starts[i],direction,distance,'any','collision_filter',
                'filter_chain_lightning_line_of_sight')
            if not hit then return true end
        end
        return false
    end

    -- DEV42: read-only victims of one conditional native Bolt explosion at a
    -- forecast point (WeaponSystem explosion damage contract): broadphase
    -- enemies whose center-mass actor lies inside the native radius, the
    -- native cover ray (any static cover blocks), the close profile inside the
    -- close radius, else the falloff profile with the native squared dropoff.
    -- No Explosion.create_explosion or Attack call; never a receipt.
    local function bolt_victims42(owner,tpl,center,charge,power,skip,stop)
        local Explosion=require('scripts/utilities/attack/explosion')
        local buff=ScriptUnit.has_extension(owner,'buff_system')
        local ob=_breed(owner)
        local pw=_physics_world()
        if not buff or type(buff.stat_buffs)~='function' or not ob or not pw then return nil end
        local stats=buff:stat_buffs()
        if type(stats)~='table' then return nil end
        local radius,close=Explosion.radii(tpl,charge,Explosion.lerp_values(owner,tpl.name),'explosion',stats,ob)
        power=tpl.static_power_level or power
        if not collision_finite28(radius) or radius<=0 or radius>6 or not collision_finite28(close)
            or close<0 or close>=radius or not collision_finite28(power) or power<=0
            or type(tpl.damage_profile)~='table' or type(tpl.close_damage_profile)~='table' then return nil end
        local units,complete=_nearby_enemy_units146(owner,radius,center,true,stop)
        if complete~=true or type(units)~='table' then return nil end
        local out={radius=radius}
        local core=get_mod('SmartCombatCore');local policy=core and core.daemonhost_policy
        for _,unit in ipairs(units) do
            if stop() then return nil end
            local b=unit~=skip and _health_alive(unit) and not Health.is_ragdolled(unit) and _breed(unit)
            -- Existing dormant Daemonhost safeguard: the consumer rejects it.
            if b and b.tags and b.tags.witch and not (policy and type(policy.offensive_tier)=='function'
                and policy.offensive_tier(unit)==1) then out.witch42=true end
            if #out>=8 then b=nil end
            local names=b and HitZone.get_actor_names(unit,HitZone.hit_zone_names.center_mass)
            local actor=names and names[1] and Unit.actor(unit,names[1])
            local hit=actor and Unit.world_position(unit,Actor.node(actor))
            local offset=hit and hit-center
            local distance=offset and Vector3.length(offset)
            if collision_finite28(distance) and distance<radius then
                local blocked=distance>.001 and PhysicsWorld.raycast(pw,hit,-offset/distance,
                    .95*distance,'closest','types','statics','collision_filter','filter_explosion_cover')
                if collision_finite28(b.explosion_radius) then distance=math.max(distance-b.explosion_radius,0) end
                local zone=HitZone.get(unit,actor);zone=zone and zone.name
                local armor=not blocked and zone and shared._armor_type(unit,b,zone,'explosion')
                if armor then
                    local near=distance<close
                    local drop=false
                    if not near and tpl.damage_falloff then
                        drop=(distance-close)/(radius-close);drop=math.max(0,math.min(1,drop*drop))
                    end
                    local damage=shared._estimate_noncrit_damage(owner,unit,b,{hit_zone=zone,armor_type=armor,
                        distance=0,damage_profile=near and tpl.close_damage_profile or tpl.damage_profile,
                        explosion42={charge=charge,dropoff=drop}},
                        {damage_action={power_level=power,damage_type=near and tpl.close_damage_type or tpl.damage_type},
                        attack_type='explosion'})
                    if collision_finite28(damage) and damage>0 then out[#out+1]={unit=unit,damage=damage,close=near} end
                end
            end
        end
        if stop() or _physics_world()~=pw then return nil end
        return out
    end

    -- DEV25: optional read-only contact forecast for the exact selected scan.
    -- Same current native query as first-hit admission; no actor, native hit
    -- array or transient vector survives this call. No attack/explosion API.
    function _native_contact_forecast29(from,to,owner,wp,primary,zone,stop)
        if type(stop)~='function' or stop() or not from or not to or not primary or not zone then return nil end
        local cfg,kind=_selected_collision28(wp)
        local scan=cfg and cfg.hit_scan_template
        local d=scan and scan.damage
        local impact=type(d)=='table' and d.impact
        local dp=type(impact)=='table' and impact.damage_profile
        if kind~='SELECTED' or type(dp)~='table' or owner~=mod._cached_player_unit then return nil end
        local pw=_physics_world()
        local delta=to-from;local distance=Vector3.length(delta)
        if not pw or not collision_finite28(distance) or distance<CFG.MIN_RAY_DISTANCE
            or distance>scan.range then return nil end
        local direction=delta/distance
        local hits={stop=stop}
        local u,_,z=_shot_first_hit(from,direction,scan.range,primary,wp,hits)
        if stop() or u~=primary or z~=zone or #hits==0 then return nil end
        table.sort(hits,function(a,b) return a.distance<b.distance end)
        local only_primary=true
        for i=1,#hits do
            if hits[i].unit~=primary or type(hits[i].zone)~='string' then only_primary=false;break end
        end
        -- Native helpers below are read-only; never call HitScan.process_hits,
        -- RangedAction.execute_attack, armor_explosion or hitmass_explosion.
        local mass=require('scripts/utilities/attack/hit_mass')
        local route=require('scripts/utilities/action/ranged_action')
        local exit=require('scripts/utilities/attack/object_penetration')
        local power_settings=require('scripts/settings/damage/power_level_settings')
        local power=scan.power_level or power_settings.default_power_level
        local action=wp.native_collision_settings28
        local charge=1
        if type(action)~='table' then return nil end
        if cfg.use_charge==true then
            charge=wp.charge_level146
            if not collision_finite28(charge) or charge<0 or charge>1 then return nil end
        end
        if not collision_finite28(power) or power<=0 then return nil end
        local attack_type=AttackSettings.attack_types.ranged
        local lerp=DamageProfile.lerp_values(dp,owner)
        if type(lerp)~='table' then return nil end
        local ba,bi=DamageProfile.max_hit_mass(dp,power,charge,lerp,false,owner,attack_type)
        -- Native infinite cleave is permitted only as an actual native return.
        local function budget(v) return type(v)=='number' and v==v and v>=0 end
        if not budget(ba) or not budget(bi) then return nil end
        local arming=route.explosion_arming_distance(owner,d)
        if d.explosion_arming_distance~=nil and not collision_finite28(arming) then return nil end
        if arming==nil then arming=0 end -- native absent arming distance
        if arming<0 then return nil end
        local ordinary=cfg.damage_type
        if type(ordinary)=='table' then
            local selected
            for _,e in ipairs(ordinary) do
                if type(e)~='table' or not collision_finite28(e.charge_level) or type(e.damage_type)~='string' then return nil end
                if charge>=e.charge_level then selected=e.damage_type end
            end
            ordinary=selected
        end
        if type(ordinary)~='string' then return nil end
        local pen=d.penetration
        local index,exit_distance,penetrated=0,0,false
        local seen,rows={},{}
        local effects={}
        local outcome={rows=rows,effect_geometry=effects,geometry='CURRENT_SELECTED_QUERY_FORECAST',action=wp.damage_action_name,
            configuration=cfg,epoch=wp.owner_epoch18,context=wp.action_context18,start=wp.action_start18,
            arming=arming,exit_status='NOT_ENCOUNTERED',explosion='NOT_OBSERVED',only_primary_collision30=only_primary}
        for i,h in ipairs(hits) do
            if stop() then return nil end
            local next_hit=hits[i+1]
            if next_hit and math.abs(next_hit.distance-h.distance)<=1e-7
                and (next_hit.unit~=h.unit or next_hit.zone~=h.zone) then break end
            if not seen[h.unit] and h.distance>=exit_distance then
                seen[h.unit]=true
                if Health.is_ragdolled(h.unit) then
                    -- No additional opportunity through a first ragdoll.
                    if #rows==0 then break end
                elseif Health.is_damagable(h.unit)==true then
                    local breed=_breed(h.unit)
                    if not breed or not h.zone or not _health_alive(h.unit) or not _is_enemy_unit146(owner,h.unit)
                        or _is_blocking_shield_zone(h.zone,h.unit) then break end
                    if #rows==0 and (h.unit~=primary or h.zone~=zone) then break end
                    local armor=shared._armor_type(h.unit,breed,h.zone,'ranged')
                    local weak,shield=Weakspot.hit_weakspot(breed,h.zone,owner)
                    if armor==nil or type(weak)~='boolean' or shield then break end
                    local abort=Armor.aborts_attack(h.unit,breed,h.zone)
                    if type(abort)~='boolean' then break end
                    index=route.target_index(index,penetrated,pen)
                    if not collision_finite28(index) or index%1~=0 or index<1 or index>8 then break end
                    local m=mass.target_hit_mass(owner,h.unit,weak,false,attack_type)
                    if not collision_finite28(m) or m<0 then break end
                    ba,bi=mass.consume_hit_mass(owner,h.unit,ba,bi,weak,false,attack_type,m)
                    if not budget(ba) or not budget(bi) then break end
                    local halted=mass.stopped_attack(h.unit,h.zone,ba,bi,impact)
                    if type(halted)~='boolean' then break end
                    local dtype=(h.distance>=arming and cfg.damage_type_explode) or ordinary
                    if type(dtype)~='string' then break end
                    local row={unit=h.unit,zone=h.zone,armor=armor,profile=dp,index=index,
                        charge=charge,power=power,weakspot=weak,damage_type=dtype,owner=owner,
                        configuration=cfg,epoch=wp.owner_epoch18,context=wp.action_context18,start=wp.action_start18,
                        distance=h.distance,penetrated=penetrated,armor_stop=abort,hitmass_stop=mass.hit_mass_limit_reached(ba,bi),
                        arming_met=h.distance>=arming,x=h.x,y=h.y,z=h.z}
                    -- Source-qualified trigger geometry, not splash damage.
                    -- Later R03 owners consume it without inventing collateral.
                    -- Preserve the native armor-conditioned geometry separately
                    -- from actual server explosion/effect/kill evidence. Native
                    -- RangedAction.armor_explosion uses a breed-based estimated
                    -- exit, NOT an observed physical exit surface.
                    local armor_template=row.arming_met and type(impact.armor_explosion)=='table'
                        and impact.armor_explosion[armor] or nil
                    if type(armor_template)=='table' then
                        local extent=breed.player_locomotion_constrain_radius or breed.broadphase_radius or 1
                        if collision_finite28(extent) and extent>0 then
                            local q=Vector3(h.x,h.y,h.z)+direction*extent
                            effects[#effects+1]={kind='armor-conditioned-estimated-exit',template=armor_template,
                                unit=h.unit,zone=h.zone,armor=armor,x=Vector3.x(q),y=Vector3.y(q),z=Vector3.z(q),
                                outcome='CONDITIONAL_SERVER_EFFECT_UNKNOWN'}
                            row.armor_explosion=true
                        end
                    end
                    row.impact_explosion=row.arming_met and type(impact.explosion_template)=='table'
                        and (halted or penetrated or impact.explode_on_minion_hit==true) or false
                    if row.impact_explosion then
                        effects[#effects+1]={kind='impact-conditioned',template=impact.explosion_template,
                            unit=h.unit,zone=h.zone,armor=armor,x=h.x,y=h.y,z=h.z,
                            explode_once=impact.explode_once==true,outcome='CONDITIONAL_SERVER_EFFECT_UNKNOWN'}
                    end
                    if stop() then return nil end
                    local candidate={hit_zone=h.zone,armor_type=armor,distance=h.distance,
                        damage_profile=dp,native_contact29=row}
                    local predicted=shared._estimate_noncrit_damage(owner,h.unit,breed,candidate,wp)
                    if not collision_finite28(predicted) or predicted<=0 then break end
                    row.damage=predicted;rows[#rows+1]=row
                    -- DEV42: native RangedAction.hitmass_explosion for a character
                    -- whose contact depletes the hit-mass budget past the scaled
                    -- arming distance, only when no earlier explosion fired: the
                    -- kill template on a predicted noncrit death (estimated unit
                    -- center), else the stop template at the hit point.
                    local hme=impact.hitmass_consumed_explosion
                    if type(hme)=='table' and row.arming_met and row.hitmass_stop and #effects==0 then
                        local hp=shared._current_health(h.unit)
                        local died=collision_finite28(hp) and hp>0 and predicted>=hp
                        local tpl=collision_finite28(hp) and hp>0
                            and (died and hme.kill_explosion_template or hme.stop_explosion_template) or nil
                        if type(tpl)=='table' then
                            local q=Vector3(h.x,h.y,h.z)
                            if died then
                                q=q+direction*((breed.player_locomotion_constrain_radius or breed.broadphase_radius or 1)*.5)
                            end
                            local off=hme.explosion_position_offset_along_attack_direction
                            if collision_finite28(off) then q=q+direction*off end
                            local victims=bolt_victims42(owner,tpl,q,charge,power,died and h.unit or nil,stop)
                            if stop() then return nil end
                            effects[#effects+1]={kind='hitmass-conditioned',template=tpl,died=died,unit=h.unit,
                                zone=h.zone,x=Vector3.x(q),y=Vector3.y(q),z=Vector3.z(q),victims42=victims,
                                outcome='CONDITIONAL_SERVER_EFFECT_UNKNOWN'}
                            row.hitmass_explosion42=died and 'kill' or 'stop'
                        end
                    end
                    if halted or abort or #rows>=8 then break end
                else
                    -- Initial cover is never bypassed. Native ObjectPenetration
                    -- depth is a thickness bound, not a count of enemies.
                    if #rows==0 or penetrated or impact.destroy_on_impact or type(pen)~='table'
                        or not collision_finite28(pen.depth) or pen.depth<=0 or pen.depth>2
                        or Health.is_damagable(h.unit)~=false then break end
                    local point=Vector3(h.x,h.y,h.z)
                    local ep,_,eu=exit.test_for_penetration(pw,point,direction,pen.depth)
                    if stop() then return nil end
                    local thickness=ep and Vector3.distance(point,ep)
                    if eu~=h.unit or not collision_finite28(thickness) or thickness<=0 or thickness>pen.depth
                        or pen.destroy_on_exit then
                        outcome.exit_status='UNVERIFIED_OR_STOP'
                        -- DEV42: native static stop explosion after surviving
                        -- hit mass: armed, no exit found, explode_once allows.
                        local st=pen.stop_explosion_template
                        if not ep and type(st)=='table' and h.distance>=arming
                            and (impact.explode_once~=true or #effects==0) then
                            local victims=bolt_victims42(owner,st,point,charge,power,nil,stop)
                            if stop() then return nil end
                            effects[#effects+1]={kind='static-stop-conditioned',template=st,unit=h.unit,
                                x=h.x,y=h.y,z=h.z,victims42=victims,outcome='CONDITIONAL_SERVER_EFFECT_UNKNOWN'}
                        end
                        break
                    end
                    penetrated=true;exit_distance=h.distance+thickness
                    outcome.exit_status='SAME_NATIVE_UNIT_EXIT_FORECAST'
                    outcome.exit_distance=exit_distance
                    outcome.exit_explosion=type(pen.exit_explosion_template)=='table'
                    if outcome.exit_explosion then
                        effects[#effects+1]={kind='same-native-unit-static-exit',template=pen.exit_explosion_template,
                            unit=h.unit,x=Vector3.x(ep),y=Vector3.y(ep),z=Vector3.z(ep),
                            explode_once=impact.explode_once==true,outcome='CONDITIONAL_SERVER_EFFECT_UNKNOWN'}
                    end
                end
            end
        end
        if stop() or #rows==0 or rows[1].unit~=primary or rows[1].zone~=zone
            or _physics_world()~=pw or _selected_collision28(wp)~=cfg then return nil end
        return outcome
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

    function _ray_first_hit(from, to, target_unit, generic, profile)
        if not from or not to or not target_unit then _ray_note('invalid_ray'); return false end
        local diff = to - from
        local distance = Vector3.length(diff)
        if not collision_finite28(distance) or distance<=0 then _ray_note('invalid_ray'); return false end
        -- For ordinary targets, gather BOTH actual first contact and a later
        -- target-actor contact from the SAME native all-hits ray. Direct-hit
        -- semantics remain strict for destructibles and center-fire checks.
        local unit, position, zone, later_position, later_zone, unknown_solid_between, native_status =
            _shot_first_hit(from, diff / distance, distance + 0.20,
                not generic and target_unit or nil,not generic and profile or nil)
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

    function _current_center_first_hits(cam_pos, cam_fwd, target_unit, max_distance, generic, profile)
        if not cam_pos or not cam_fwd or not target_unit then return false end
        local direction = _normalize(cam_fwd)
        if not direction then return false end
        local unit, position, zone = _shot_first_hit(cam_pos, direction, math.max(1, max_distance or 60),nil,not generic and profile or nil)
        return _accept_shot_hit(unit, position, zone, target_unit)
    end

    function _smartdefense_busy(t)
        local sd = get_mod("SmartCombatCore")
        -- A new ability transaction validates CURRENT facing/throw geometry. Do not let
        -- aim correction move that heading between validation and native F/G processing.
        if sd and sd._active ~= false and (sd._sa_tx or sd._sa_restore) then return true end
        if sd and sd._active~=false and sd._sd_ranged_special_blocks_primary30
            and sd._sd_ranged_special_blocks_primary30(mod._cached_player_unit,t) then return true end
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
        local _, current = _direct_local_context()
        if not current or mod._melee_target_status ~= s then return nil end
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
        -- The ability coordinator is installed on Core, not the SmartAbilities
        -- settings mod. Yield during its actual lease, including equip/return.
        local tx=core and core._sa_tx
        local view=core and core._sa_view
        if core and core._active==true then
            if tx and tx.def and tx.def.throwable==true then return true end
            if view and ((tx and view.tx==tx) or view.restore==true) then return true end
            if core._sa_assail_focus or core._sa_claw_focus then return true end
        end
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
