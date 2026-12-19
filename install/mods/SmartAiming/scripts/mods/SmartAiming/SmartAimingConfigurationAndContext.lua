-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartAiming; original lines 1-536
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    -- SmartCombatCore is a required module for all Smart* feature controllers.
    local core18 = assert(get_mod("SmartCombatCore"), "SmartAiming requires enabled SmartCombatCore")
    -- Modpack 4.5.44 / SmartAiming 0.1.26: lifecycle cache and order-abort coordination; aim strength unchanged.
    -- Modpack 4.5.27 / SmartAiming 0.1.25: v4.5.26 aim/target behavior preserved; package tag advanced for v4.5.27 special-activation diagnostics.
    mod = get_mod("SmartAiming")
    -- HOTFIX105: after past troubleshooting, return noisy per-target debug
    -- to OFF exactly once. Users may turn it back ON deliberately later.
    local quiet_marker105="_smarta_hotfix105_quiet_migrated"
    if mod:get(quiet_marker105)~=true then
        if mod:get("debug")==true then mod:set("debug",false,false) end
        mod:set(quiet_marker105,true,false)
    end
    mod._fire_cycle = mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartFireCycle")
    mod._fire_ledger = mod._fire_cycle.new()
    mod._trigger_profile = mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartTriggerProfile")
    mod._headshot_policy = mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/ForceHeadshots")
    mod._headshots = mod._headshot_policy.new()
    mod._team_death_fov = mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/TeamDeathFov").new()
    mod._penance_spread = mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/PenanceHeadshotSpread").new()
    mod._smart_ballistics=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartAimingBallistics')
    mod._smart_ttk_planner=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartAimingTTKPlanner')
    mod._tracking_runtime_services=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartAimingTrackingController').new()
    local Recoil73=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartAimingRecoil')
    mod._recoil73=Recoil73.new(Recoil73.native_reader)

    -- One-time migration from the old 3x/2x/2x auto-fire profile to independent
    -- user-editable values. Preserve the old normal settings without changing them.
    DIRECT_PROFILE_MIGRATION = "_smarta_direct_profiles_v467_migrated"
    function _migrate_direct_profiles_once()
        if mod:get(DIRECT_PROFILE_MIGRATION) == true then return end
        local function old_number(key, default)
            local value = tonumber(mod:get(key))
            return value and value == value and value or default
        end
        local function migrated(key, current_default, source, factor, maximum, decimals)
            local current = tonumber(mod:get(key))
            if current and math.abs(current-current_default) > 0.00001 then return end
            local result = math.min(maximum, math.max(0, source * factor))
            if decimals == 1 then result = math.floor(result * 10 + 0.5) / 10 end
            if decimals == 0 then result = math.floor(result + 0.5) end
            mod:set(key, result, false)
        end
        migrated("enemy_autofire_fov", 3.9, old_number("enemy_fov", 1.3), 3, 18, 1)
        migrated("enemy_autofire_strength", 40, old_number("enemy_strength", 20), 2, 100, 0)
        migrated("enemy_autofire_max_speed", 50, old_number("enemy_max_speed", 25), 2, 100, 0)
        mod:set(DIRECT_PROFILE_MIGRATION, true, false)
    end
    _migrate_direct_profiles_once()

    -- v4.6.8: an installation that saved the former Safety auto-fire default of 9
    -- must not retain it after upgrading. Only the two Safety caps are normalized;
    -- the independent enemy aim profiles and trigger settings remain unchanged.
    SAFETY_3_MIGRATION = "_smarta_safety_caps_3_v468_migrated"
    function _migrate_safety_3_once()
        if mod:get(SAFETY_3_MIGRATION) == true then return end
        for _, key in ipairs({"safety_regular_fov", "safety_autofire_fov"}) do
            local value = tonumber(mod:get(key))
            if value and (value ~= value or value > 3.0) then
                mod:set(key, 3.0, false)
            end
        end
        mod:set(SAFETY_3_MIGRATION, true, false)
    end
    _migrate_safety_3_once()

    -- HOTFIX55: DMF stores old defaults after upgrades. Move ONLY recognisable
    -- previous defaults; intentionally customised settings remain intact.
    local function migrate55()
        local marker='_smarta_hotfix55_defaults_migrated'
        if mod:get(marker)==true then return end
        local changes={
            {'enemy_max_speed',25,180}, {'enemy_autofire_max_speed',50,300},
            {'objective_fov',7,10}, {'objective_strength',42,65},
            {'objective_max_speed',45,240}, {'objective_fire_interval',0.16,0.10},
        }
        for _,item in ipairs(changes) do
            local value=tonumber(mod:get(item[1]))
            if value and value==value and math.abs(value-item[2])<0.0001 then
                mod:set(item[1],item[3],false)
            end
        end
        mod:set(marker,true,false)
    end
    migrate55()

    -- HOTFIX56: old values persist in DMF. Keep intentionally customised values.
    local function migrate56()
        local marker = '_smarta_hotfix56_defaults_migrated'
        if mod:get(marker) == true then return end
        local numeric = {
            {'enemy_strength', 20, 10},
            {'enemy_max_speed', 180, 720},
            {'enemy_autofire_fov', 3.9, 3.0},
            {'enemy_autofire_strength', 40, 10},
            {'enemy_autofire_max_speed', 300, 720},
        }
        for _, row in ipairs(numeric) do
            local value = tonumber(mod:get(row[1]))
            if value and math.abs(value - row[2]) < 0.00001 then
                mod:set(row[1], row[3], false)
            end
        end
        -- These two switches were explicitly requested ON by default. A saved
        -- OFF is indistinguishable from the previous OFF default; only migrate
        -- it once, leaving subsequent intentional OFF changes untouched.
        for _, key in ipairs({'auto_fire', 'full_auto_semi55'}) do
            if mod:get(key) == false then mod:set(key, true, false) end
        end
        mod:set(marker, true, false)
    end
    migrate56()
    -- Normalize only invalid or out-of-range legacy radius values. Preserve
    -- previously saved valid values, including the former 4m default.
    local function migrate_rear4_once()
        local marker='_smarta_rear4_14610_migrated'
        if mod:get(marker)==true then return end
        local raw=mod:get('rear360_max_distance146')
        local saved=tonumber(raw)
        local valid=saved and saved==saved and saved~=math.huge and saved~=-math.huge
        local result=valid and math.min(5.0,math.max(1.0,saved)) or 5.0
        if not valid or math.abs(result-saved)>0.000001 then
            mod:set('rear360_max_distance146',result,false)
        end
        mod:set(marker,true,false)
    end
    migrate_rear4_once()
    -- HOTFIX146_11: one-shot normalization of pre-existing slider values;
    -- only out-of-range/non-finite values are changed. Existing 1080/1440/1800
    -- settings remain exactly as saved, including custom per-profile speed.
    -- This never edits the 4m radius, weapon settings or Rage selection.
    local function migrate_speed_controls_14611_once()
        local marker='_smarta_speed_14611_migrated'
        if mod:get(marker)==true then return end
        for _,control in ipairs({
            {'enemy_max_speed',1080},
            {'rear360_turn_speed146',1440},
            {'rear360_urgent_speed146',1800},
        }) do
            local raw=mod:get(control[1])
            if raw~=nil then
                local n=tonumber(raw)
                local valid=n and n==n and n~=math.huge and n~=-math.huge
                local normalized=valid and math.max(120,math.min(3000,n)) or control[2]
                if not valid or math.abs(normalized-n)>0.00001 then
                    mod:set(control[1],normalized,false)
                end
            end
        end
        mod:set(marker,true,false)
    end
    migrate_speed_controls_14611_once()
    local profiles80 = mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartAimProfiles')
    mod._profiles80 = profiles80.new({
        get = function(id) return mod:get(id) end,
        set = function(id, value) mod:set(id, value, false) end,
    })
    mod._profiles80:initialize()
    mod._spectators80 = mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartAimSpectators').new()

    Ammo = require("scripts/utilities/ammo")
    Armor = require("scripts/utilities/attack/armor")
    ArmorSettings = require("scripts/settings/damage/armor_settings")
    AttackSettings = require("scripts/settings/damage/attack_settings")
    DamageCalculation = require("scripts/utilities/attack/damage_calculation")
    DamageProfile = require("scripts/utilities/attack/damage_profile")
    Action = require("scripts/utilities/action/action")
    Breed = require("scripts/utilities/breed")
    Health = require("scripts/utilities/health")
    HitScan = require("scripts/utilities/attack/hit_scan")
    HitZone = require("scripts/utilities/attack/hit_zone")
    Weakspot = require("scripts/utilities/attack/weakspot")
    WeaponTemplate = require("scripts/utilities/weapon/weapon_template")

    PI = math.pi
    TWO_PI = PI * 2
    RAD = PI / 180
    DEG = 180 / PI

    -- V4.5.4 one-time settings migration.  Changing a DMF default does not overwrite an
    -- already-saved user value, so installations upgraded from pre-0.1.15 would remain at
    -- 0.10 despite the new 0.15 default. Migrate ONLY the untouched legacy value; every
    -- intentional custom value is preserved.
    OVERRIDE_015_MIGRATION = "_smarta_user_override_010_to_015_v1"
    function _migrate_override_015_once()
        if mod:get(OVERRIDE_015_MIGRATION) == true then return end
        local current = tonumber(mod:get("user_override_threshold"))
        if current and math.abs(current - 0.10) < 0.0001 then
            mod:set("user_override_threshold", 0.15, false)
            mod:info("SMARTAIM settings migration: user_override_threshold 0.10 -> 0.15")
        end
        mod:set(OVERRIDE_015_MIGRATION, true, false)
    end

    _migrate_override_015_once()

    -- SmartAiming 0.1.16 / Modpack V4.5.4 live-DPS hit-zone selector
    -- Design:
    --   * normal enemy profile = small-FOV aim friction, never target acquisition from far off-axis;
    --   * every candidate point must be directly shootable from the current camera position;
    --   * weakspot/head is preferred only when that exact point is visible; otherwise a visible body point may win;
    --   * opposing/manual mouse input immediately releases the target and creates a short reacquire cooldown;
    --   * x/4 collectible destructibles use a stronger profile and may auto-fire by default, but ONLY when the
    --     CURRENT center ray already first-hits the exact objective unit. Aim prediction is never permission to fire;
    --   * no snap path; enemy auto-fire is opt-in and uses the normal fixed-frame input cache;
    --   * SmartDefense critical windows always outrank SmartAiming.

    CFG = {
        SCAN_INTERVAL = 0.030,
        MAX_ROOT_CANDIDATES = 12,
        MAX_POINT_RAYS = 30,
        FINAL_DAMAGE_BODY_RAYS = 14, -- all weakspots are always probed; this caps only extra body probes
        DAMAGE_CACHE_TTL = 0.10,
        TARGET_SWITCH_MARGIN = 0.22,
        TARGET_FOV_GRACE = 1.25,
        SHOTGUN_FOV_BONUS_DEG = 0.30, -- runtime pellet/shotshell weapons only; no UI setting mutation
        FIRE_REQUEST_TTL = 0.120,
        FIRE_HOLD_MAX = 0.250,
        FIRE_OBSERVE_TIME = 0.600,
        STICKY_RAMP_TIME = 0.080,
        AIM_DEADZONE_DEG = 0.020,
        INTRA_UNIT_MAX_DEG = 18.0, -- destination only; NEVER new-unit acquisition
        SMART_MELEE_ACQUIRE_DEG = 18.0,
        SMART_MELEE_STRENGTH = 25.5, -- v4.5.26: another 50% reduction from v4.5.25
        SMART_MELEE_MAX_SPEED = 41.25, -- v4.5.26: another 50% reduction from v4.5.25
        SMART_MELEE_SCAN_INTERVAL = 0.085,
        SMART_MELEE_MAX_ROOT_CANDIDATES = 6,
        SMART_MELEE_MAX_POINT_RAYS = 10,
        MANUAL_HEAD_RADIUS_M = 0.12,
        MANUAL_HEAD_MAX_DEG = 0.650,
        CENTER_REGION_EXIT = 1.20,
        WEAKSPOT_ENTER_DEG = 0.650,
        WEAKSPOT_EXIT_DEG = 0.800,
        -- Damage-aware weakspot policy. Center mass stays the default. A one-shot
        -- breakpoint gain needs a strong non-crit damage advantage because spread /
        -- recoil can erase a paper-only headshot gain. Pellet weapons are stricter.
        DAMAGE_MULTI_SAVE_MIN_RATIO = 1.20,
        DAMAGE_ONE_SAVE_MIN_RATIO = 1.35,
        DAMAGE_HOLD_MIN_RATIO = 1.20,
        DAMAGE_NO_HP_MIN_RATIO = 1.75,
        DAMAGE_PELLET_MULTI_SAVE_MIN_RATIO = 1.80,
        DAMAGE_PELLET_ONE_SAVE_MIN_RATIO = 1.80,
        DAMAGE_PELLET_HOLD_MIN_RATIO = 1.50,
        DAMAGE_PELLET_NO_HP_MIN_RATIO = 2.25,
        FIRE_DEFAULT_INTERVAL = 0.16,
        RECENT_MANUAL_HARD_DEG = 0.80,
        OBJECTIVE_ROOT_Z = 0.35,
        ENEMY_ROOT_Z = 1.10,
        MIN_RAY_DISTANCE = 0.08,
        DIRECT_HIT_TOLERANCE = 0.30,
        TRAINING_BROADPHASE_DISTANCE = 100.0,
    }

    HEAD_NODES = {
        "j_head",
        "j_neck",
    }

    BODY_NODES = {
        "j_spine2",
        "j_spine1",
        "j_spine",
        "j_hips",
        "j_leftarm",
        "j_rightarm",
        "j_leftforearm",
        "j_rightforearm",
        "j_leftupleg",
        "j_rightupleg",
        "j_leftleg",
        "j_rightleg",
    }

    -- Known exceptions where blindly preferring the head is worse than center mass.
    -- This is intentionally short and conservative. A visible head can still be used as a body fallback.
    HEAD_PRIORITY_EXCEPTIONS = {
        renegade_executor = true,
        renegade_executor_swordsman = true,
    }

    CLOSE_BURSTER_NAMES = {
        chaos_poxwalker_bomber = true,
    }

    function _now()
        local core=type(get_mod)=='function' and get_mod('SmartCombatCore') or nil
        if core and core.smart_time then return core.smart_time:now('main') or 0 end
        local tm = Managers.time
        return tm and tm:time("main") or 0
    end

    function _alive(unit)
        if unit == nil then return false end
        local cached = ALIVE and ALIVE[unit]
        if cached ~= nil then return cached == true end
        local ok, alive = pcall(Unit.alive, unit)
        return ok and alive == true
    end

    function _player_is_local_human(player)
        if not player or player.__deleted then return false end
        local human = true
        if type(player.is_human_controlled) == "function" then
            local ok, value = pcall(player.is_human_controlled, player)
            human = ok and value == true
        end
        -- This is the same local-player discriminator used by Darktide's own
        -- HumanPlayer leaves remote nil; RemotePlayer sets it true. Use the stock falsy test, not == false.
        return not player.remote and human
    end

    local function registered_targeting_context(hint)
        return core18._registered_targeting_context18(hint or mod._cached_player, mod._stats)
    end

    function _retire_targeting_context(owner_lost)
        local retired = mod._smart_targeting_ext ~= nil
        mod._smart_targeting_ext = nil
        mod._cached_player_unit = nil
        mod._cached_player = nil
        mod._frame_enemy_active, mod._frame_objective_active = nil, nil
        if retired then
            local stats = mod._stats
            if stats then stats.retirements = (stats.retirements or 0) + 1 end
            mod._melee_candidates_next22, mod._melee_target_status = nil, nil
            mod._melee_cached_target, mod._melee_cached_context_next22 = nil, nil
            mod._melee_cached_key, mod._melee_cached_at14615, mod._melee_next_scan_t = nil, nil, 0
            mod._melee_reticle_target, mod._melee_reticle_zone, mod._melee_reticle_checked = nil, nil, nil
            mod._melee_aim_point19, mod._melee_close360_identity14624 = nil, nil
            mod._melee_aim_action19, mod._melee_aim_next19, mod._melee_aim_hp_next11 = nil, nil, nil
            mod._sticky_unit, mod._sticky_age, mod._target_sticky_until = nil, 0, 0
            mod._last_final_yaw, mod._last_final_pitch = nil, nil
            mod._next_scan_t = 0
            mod._targeting_context_epoch18 = (mod._targeting_context_epoch18 or 0) + 1
            mod._target=nil
            mod._fire_ticket=nil;mod._fire_observation=nil;mod._fire_release_pending=nil
            mod._shot_auto_authorization13=nil;mod._zone_shot19=nil
            if mod._trigger49 then mod._trigger49:cancel('targeting_owner_retired') end
            if owner_lost and mod._ranged_lifecycle146 then mod._ranged_lifecycle146:shutdown(true) end
            if shared._clear_target_snapshots18 then shared._clear_target_snapshots18() end
            if shared._reset_specialized_fire_owners18 then shared._reset_specialized_fire_owners18() end
        end
    end

    local function remember_targeting_context(player, unit, ext)
        if mod._smart_targeting_ext ~= ext or mod._cached_player_unit ~= unit
            or mod._cached_player ~= player then
            _retire_targeting_context(true)
            mod._smart_targeting_ext = ext
            mod._cached_player_unit = unit
            mod._cached_player = player
        end
    end

    function _capture_smart_targeting(ext, unit_arg)
        if not ext or not mod:is_enabled() then return false end
        local stats = mod._stats
        if stats then stats.capture_seen = (stats.capture_seen or 0) + 1 end

        if ext.__deleted then
            if stats then stats.retired_object = (stats.retired_object or 0) + 1 end
            return false
        end
        local player = ext._player
        local by_flag = ext._is_local_unit == true
        local by_player = _player_is_local_human(player)
        if stats then
            if by_flag then stats.capture_local_flag = (stats.capture_local_flag or 0) + 1 end
            if by_player then stats.capture_nonremote = (stats.capture_nonremote or 0) + 1 end
        end
        if not by_flag and not by_player then
            if stats then stats.capture_reject_remote = (stats.capture_reject_remote or 0) + 1 end
            return false
        end

        local unit = unit_arg or ext._unit
        if unit == nil then
            if stats then stats.capture_reject_no_unit = (stats.capture_reject_no_unit or 0) + 1 end
            return false
        end

        local owner, current_unit, registered, _, reason = registered_targeting_context(player)
        if not registered then
            if reason == "dead_unit" and stats then
                stats.capture_reject_dead = (stats.capture_reject_dead or 0) + 1
            end
            _retire_targeting_context(true)
            return false
        end
        -- A late callback must not restore its extension or evict the current one.
        remember_targeting_context(owner, current_unit, registered)
        if owner ~= player then
            if stats then stats.player_mismatch = (stats.player_mismatch or 0) + 1 end
            return false
        end
        if current_unit ~= unit then
            if stats then stats.ext_unit_mismatch = (stats.ext_unit_mismatch or 0) + 1 end
            return false
        end
        if registered ~= ext then
            if stats then stats.registration_mismatch = (stats.registration_mismatch or 0) + 1 end
            return false
        end
        if stats then stats.capture_accept = (stats.capture_accept or 0) + 1 end
        return true
    end

    local function current_targeting_context(hint)
        local player, unit, ext, physics, route = registered_targeting_context(hint)
        if not ext then
            _retire_targeting_context(true)
            return
        end
        if mod:is_enabled() then remember_targeting_context(player, unit, ext) end
        return player, unit, ext, physics, route
    end

    function _direct_local_context()
        local player, unit, ext, physics = current_targeting_context()
        return player, unit, ext, physics
    end

    function _stock_targeting_context(orientation)
        local cached = mod._smart_targeting_ext
        local player, unit, ext, physics, route = current_targeting_context(orientation and orientation._player)
        if not ext then return end
        if orientation then
            local stats = mod._stats
            if orientation._player ~= player then
                if stats then stats.orientation_player_mismatch = (stats.orientation_player_mismatch or 0) + 1 end
                return
            end
            if orientation._smart_targeting_extension ~= ext then
                if stats then stats.orientation_ext_mismatch = (stats.orientation_ext_mismatch or 0) + 1 end
                return
            end
        end
        local source = cached == ext and "stock-smart-targeting"
            or route == "fallback_ok" and "orientation-player" or "manager-safe-direct"
        return player, unit, ext, physics, source
    end

    function _is_training_mode()
        local state = Managers.state
        local gm = state and state.game_mode
        if not gm or type(gm.game_mode_name) ~= "function" then return false end
        local ok, name = pcall(gm.game_mode_name, gm)
        return ok and (name == "shooting_range" or name == "training_grounds") or false
    end

    function _player_unit(player)
        local unit = player and player.player_unit or nil
        if unit == nil then return nil end
        local ok, ext = pcall(ScriptUnit.has_extension, unit, "unit_data_system")
        return ok and ext and unit or nil
    end

    function _owner_player(unit)
        if not _alive(unit) then return nil end
        local spawn = Managers.state and Managers.state.player_unit_spawn
        if not spawn or type(spawn.owner) ~= "function" then return nil end
        local ok, player = pcall(spawn.owner, spawn, unit)
        return ok and player or nil
    end

    function _gameplay_not_hub()
        local state = Managers.state
        local gm = state and state.game_mode
        if not state or not state.player_unit_spawn or not state.camera or not gm then return false end
        if gm.is_social_hub then
            local ok, v = pcall(gm.is_social_hub, gm)
            if ok and v then return false end
        end
        if gm.is_prologue_hub then
            local ok, v = pcall(gm.is_prologue_hub, gm)
            if ok and v then return false end
        end
        return true
    end

    function _hook_context(self)
        if not self then return nil, nil, "none", nil end
        local player, unit, ext, _, source = _stock_targeting_context(self)
        if ext then
            return player, unit, source, ext
        end
        return nil, nil, "none", nil
    end

    _camera = nil

    local function _vector3_magnitude(value)
        if value == nil then return nil end
        local ok, length = pcall(Vector3.length, value)
        if not ok or type(length) ~= "number" or length ~= length
            or length < 0 or length >= math.huge then return nil end
        return length
    end

    function _hook_camera(self, player, player_unit, targeting_ext)
        -- Use the exact ray Darktide smart-targeting uses: first-person position plus
        -- weapon recoil and sway. This avoids a second, subtly different camera model.
        local owner, unit, ext = _direct_local_context()
        if not ext or owner ~= player or unit ~= player_unit or (targeting_ext and targeting_ext ~= ext)
            or (self and (self._player ~= owner or self._smart_targeting_extension ~= ext)) then
            return nil, nil, "none"
        end
        if type(ext._targeting_parameters) == "function" then
            local ok, pos, fwd = pcall(ext._targeting_parameters, ext)
            if ok and _vector3_magnitude(pos) ~= nil
                and (_vector3_magnitude(fwd) or 0) > 0.0001 then
                return pos, fwd, "stock-targeting"
            end
        end

        local pos, fwd = _camera(player)
        if _vector3_magnitude(pos) ~= nil
            and (_vector3_magnitude(fwd) or 0) > 0.0001 then
            return pos, fwd, "camera-manager"
        end

        local fp = self and self._first_person_component
        local o = self and self._orientation
        local p = fp and fp.position
        if _vector3_magnitude(p) ~= nil and o
            and type(o.yaw) == "number" and type(o.pitch) == "number"
            and o.yaw == o.yaw and o.pitch == o.pitch
            and math.abs(o.yaw) < math.huge and math.abs(o.pitch) < math.huge then
            local cp = math.cos(o.pitch)
            return p, Vector3(-cp * math.sin(o.yaw), cp * math.cos(o.yaw), math.sin(o.pitch)), "orientation-fp"
        end
        return nil, nil, "none"
    end

    function _unit_pos(unit, node)
        if unit == nil then return nil end
        local ok, pos
        if node then
            ok, pos = pcall(Unit.world_position, unit, node)
        else
            ok, pos = pcall(Unit.world_position, unit, 1)
        end
        return ok and pos or nil
    end

    function _node_pos(unit, node_name)
        if unit == nil or not node_name then return nil end
        local ok_has, has = pcall(Unit.has_node, unit, node_name)
        if not ok_has or not has then return nil end
        local ok_node, node = pcall(Unit.node, unit, node_name)
        if not ok_node or node == nil then return nil end
        return _unit_pos(unit, node)
    end

    _camera = function(player)
        local cm = Managers.state and Managers.state.camera
        if not cm then return nil end
        -- StateGameplay itself uses viewport "player1".  Psykhanium can expose a Player
        -- object without viewport_name for a short window, so never make that field a gate.
        local vp = (player and player.viewport_name) or "player1"
        local ok_p, pos = pcall(cm.camera_position, cm, vp)
        local ok_r, rot = pcall(cm.camera_rotation, cm, vp)
        if not ok_p or not ok_r or not pos or not rot then return nil end
        return pos, Quaternion.forward(rot), rot
    end

    function _normalize(v)
        local length = _vector3_magnitude(v)
        if not length or length < 0.0001 then return nil end
        return v / length
    end

    function _angle(a, b)
        local aa, bb = _normalize(a), _normalize(b)
        if not aa or not bb then return PI end
        return math.acos(math.clamp(Vector3.dot(aa, bb), -1, 1))
    end

    function _angle_delta(cur, want)
        return (want - cur + PI) % TWO_PI - PI
    end

    function _dir_to_yaw_pitch(dir)
        dir = _normalize(dir)
        if not dir then return nil end
        local pitch = math.asin(math.clamp(dir.z, -1, 1))
        local yaw = math.atan2(-dir.x, dir.y)
        return math.mod_two_pi(yaw), pitch
    end

    function _forward_from_yaw_pitch(yaw, pitch)
        local cp = math.cos(pitch)
        return Vector3(-cp * math.sin(yaw), cp * math.cos(yaw), math.sin(pitch))
    end

    function _safe_setting(name, fallback)
        local ok, value = pcall(mod.get, mod, name)
        if not ok or value == nil then return fallback end
        return value
    end

    function shared._range_plan146(profile)
        local saved=tonumber(_safe_setting('max_enemy_distance',55)) or 55
        local policy=_safe_setting('range_policy146','auto_native')
        -- Migrate legacy non-default caps conservatively, exactly once. Existing
        -- explicit 55m caps are selectable with MANUAL; old default becomes AUTO.
        local marker='_native_range146_migrated'
        if not _safe_setting(marker,false) and type(mod.set)=='function' then
            if saved~=55 and policy=='auto_native' then policy='manual';mod:set('range_policy146',policy) end
            mod:set(marker,true)
        end
        return mod._native_range136.plan(profile,saved,true,policy)
    end

    local debug_bucket, debug_lines, debug_suppressed = nil, 0, 0
    function _debug(fmt, ...)
        if not _safe_setting("debug", false) then return end
        local current = _now()
        if type(current) == "number" and current == current and current >= 0 then
            local bucket = math.floor(current)
            if debug_bucket ~= bucket then
                if debug_suppressed > 0 then
                    mod:info("SMARTAIM DEBUG previous_second_suppressed=%d", debug_suppressed)
                end
                debug_bucket, debug_lines, debug_suppressed = bucket, 0, 0
            end
            -- HOTFIX104: 2 debug lines per second instead of 4 reduces
            -- repeated disk logging while mission-level counters remain intact.
            if debug_lines >= 2 then
                debug_suppressed = debug_suppressed + 1
                return
            end
            debug_lines = debug_lines + 1
        end
        mod:info("SMARTAIM " .. string.format(fmt, ...))
    end

    PELLET_DAMAGE_TYPES = {
        pellet = true,
        pellet_heavy = true,
        pellet_incendiary = true,
        pellet_shock = true,
        rippergun_pellet = true,
        rippergun_flechette = true,
    }

    function _action_damage_profiles(action)
        local out = {}
        if type(action) ~= "table" then return out end
        local ok_n, n = pcall(Action.num_damage_templates, action)
        if ok_n and type(n) == "number" then
            for i = 1, n do
                local ok_p, profile = pcall(Action.damage_template, action, i)
                if ok_p and type(profile) == "table" then out[#out + 1] = profile end
            end
        end
        if #out == 0 and type(action.damage_profile) == "table" then out[1] = action.damage_profile end
        return out
    end

    function _action_looks_ranged_fire(action)
        if type(action) ~= "table" then return false end
        local kind = tostring(action.kind or "")
        return action.fire_configuration ~= nil
            or action.fire_configurations ~= nil
            or action.ammunition_usage ~= nil
            or action.start_input == "shoot_pressed"
            or string.find(kind, "shoot", 1, true) ~= nil
            or string.find(kind, "projectile", 1, true) ~= nil
    end

    local _weapon_reach_cache63=setmetatable({},{__mode='k'})
    local function _weapon_max_direct_reach63(wt)
        if type(wt)~='table' then return nil end
        local prior=_weapon_reach_cache63[wt]
        -- A single static native fire-action graph needs no repeated action
        -- scan. Its nested physical reach is STILL sampled every call, because
        -- the current mode can change the hit-scan/shell range in place.
        -- The native weapon ACTION graph itself is immutable until re-equip;
        -- replacing actions or any of its fire config tables invalidates this
        -- fast path. Multi-mode/multi-action templates use full source readback.
        if prior and prior.actions==wt.actions and prior.single_action
            and prior.single_action.kind~='shoot_projectile'
            and prior.single_action.kind~='spawn_projectile'
            and prior.single_action.fire_configuration==prior.single_config
            and not prior.single_action.fire_special_configuration
            and not prior.single_action.fire_configurations
            and not prior.single_config.shotshell_special then
            local cfg=prior.single_config
            local shell=cfg.shotshell or cfg.shotshell_special
            local scan=cfg.hit_scan_template
            local gas=cfg.flamer_gas_template
            local range=tonumber(shell and shell.range or scan and scan.range or gas and gas.range)
            local value=range and range>0 and range<math.huge and range==range and range or nil
            prior.value=value
            return value
        end
        local maximum,unknown,seen=nil,false,false
        local single_action,single_config,action_count=nil,nil,0
        local function examine_config(fc)
            if type(fc)~='table' then unknown=true;return end
            local shell=fc.shotshell or fc.shotshell_special
            local scan=fc.hit_scan_template
            local gas=fc.flamer_gas_template
            local range=shell and shell.range or scan and scan.range or gas and gas.range
            range=tonumber(range)
            if range and range>0 and range<math.huge then
                maximum=math.max(maximum or 0,range)
            else
                unknown=true
            end
        end
        for _,action in pairs(wt.actions or {}) do
            if type(action)=='table' and _action_looks_ranged_fire(action) then
                local direct=action.fire_configuration or action.fire_configurations
                if direct~=nil then
                    seen=true
                    -- Projectile shotshell metadata is not direct-hit range.
                    -- Unknown flight physics cannot supply an acquisition cap.
                    if action.kind=='shoot_projectile' or action.kind=='spawn_projectile' then unknown=true end
                    action_count=action_count+1
                    if action.fire_configuration and not action.fire_special_configuration
                        and not action.fire_configurations then
                        single_action=action
                        single_config=action.fire_configuration
                    end
                    if action.fire_configuration then examine_config(action.fire_configuration) end
                    if action.fire_special_configuration then examine_config(action.fire_special_configuration) end
                    if type(action.fire_configurations)=='table' then
                        for _,fc in ipairs(action.fire_configurations) do
                            examine_config(fc)
                            if type(fc)=='table' and fc.shotshell_special then
                                examine_config({shotshell=fc.shotshell_special})
                            end
                        end
                    end
                    -- Special shell may have a different range from the base shell.
                    local cfg=action.fire_configuration
                    if cfg and cfg.shotshell_special then
                        examine_config({shotshell=cfg.shotshell_special})
                    end
                end
            end
        end
        local value=seen and not unknown and maximum or nil
        local slot=prior or {}
        slot.actions=wt.actions
        slot.value=value
        slot.single_action=not unknown and action_count==1 and single_action
            and not single_config.shotshell_special and single_action or nil
        slot.single_config=slot.single_action and single_config or nil
        if not prior then _weapon_reach_cache63[wt]=slot end
        return value
    end

    -- Immutable action lookup shared by calls; live weapon/charge/buff data is
    -- still sampled for every profile. No cross-frame profile cache.
    local STAFF_SECONDARY_ACTIONS={
        forcestaff_p1_m1={action_charge='action_trigger_explosion',action_trigger_explosion='action_trigger_explosion'},
        forcestaff_p2_m1={action_charge_flame='action_shoot_charged_flame',action_shoot_charged_flame='action_shoot_charged_flame'},
        forcestaff_p3_m1={action_charge='action_shoot_charged',action_shoot_charged='action_shoot_charged'},
        forcestaff_p4_m1={action_charge='action_shoot_charged',action_shoot_charged='action_shoot_charged'},
    }
    mod._native_input146=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput')
    assert(mod._native_input146 and mod._native_input146.charge_route,'native ranged input adapter missing')
    function mod.smartdefense_ranged_special_routes25(template,current_action)
        return mod._native_input146.native_special_routes25(template,current_action)
    end
    function _weapon_aim_profile(unit,contact_only72)
        local out={known=false,pellet=false,no_finesse=false,template_name="-",damage_types={},attack_type="ranged"}
        local player, current, targeting, world = _direct_local_context()
        if not unit or unit ~= current then return out end
        out.owner_epoch18=mod._targeting_context_epoch18 or 0
        local ok,wa,wt,slot,rate,we=pcall(function()
            local ude=ScriptUnit.has_extension(unit,"unit_data_system")
            if not ude then return end
            local inv=ude:read_component("inventory")
            if not inv or inv.wielded_slot~="slot_secondary" then return end
            local wa=ude:read_component("weapon_action")
            local slot=ude:read_component("slot_secondary")
            local we=ScriptUnit.has_extension(unit,"weapon_system")
            local handling=we and we.weapon_handling_template and we:weapon_handling_template()
            return wa,WeaponTemplate.current_weapon_template(wa),slot,handling and handling.fire_rate,we
        end)
        if not ok or not wa or type(wt)~="table" then return out end
        out.action_context18=wa.action_context_id
        out.action_start18=wa.start_t
        out.template_name=tostring(wa.template_name or "-")
        out.safe_max_native_range63=_weapon_max_direct_reach63(wt)
        out.acquisition_native_range29=out.safe_max_native_range63
        -- Native 1.13.4 ActionFlamerGas/ActionFlamerGasBurst ray length is
        -- weapon_system:size_of_flame_template().range, NOT objective scan
        -- distance, projectile suppression radius or damage falloff. Retain
        -- an independent OBSERVED flag; the old conservative enemy fallback
        -- must never authorize synthetic attacks on an objective.
        out.native_flame_reach_verified146=false
        out.native_flame_reach146=nil
        local sampled_stream_range
        if out.template_name=='forcestaff_p2_m1' and we and
            type(we.size_of_flame_template)=='function' then
            -- FlamerGasTemplates has no `range`; the weapon-size template
            -- has the actual lerped native range (1.13.4: 10..17.5 m).
            local ok,flame=pcall(we.size_of_flame_template,we)
            sampled_stream_range=true
            local value=ok and type(flame)=='table' and tonumber(flame.range)
            out.native_stream_range146=value or nil
            if value and value==value and value>2 and value<100 then
                out.native_flame_reach_verified146=true
                out.native_flame_reach146=value
                out.safe_max_native_range63=value-.45
            else
                out.safe_max_native_range63=9.5 -- safe fallback, never 55m
            end
        end
        local native={special_active=slot and slot.special_active==true}
        pcall(function()
            local data=ScriptUnit.has_extension(unit,"unit_data_system")
            native.alternate_active=data:read_component("alternate_fire").is_active==true
            native.sprinting=data:read_component("sprint_character_state").is_sprinting==true
        end)
        local validator146=function()return false end
        if we and mod._native_input146 and type(mod._native_input146.live_validator)=='function' then
            local ok_clock,fixed=pcall(function()
                return require('scripts/utilities/fixed_frame').get_latest_fixed_time()
            end)
            if ok_clock and type(fixed)=='number' then
                validator146=mod._native_input146.live_validator(wt,wa,we,unit,fixed)
            end
        end
        local action,name,reason=mod._fire_cycle.resolve(wt,wa.current_action_name,function(key,expected)
            local raw=mod._native_input146.primary_raw(wt,key)
            if not raw then return false end
            return validator146(key,raw,expected)
        end,native)
        -- Gauntlet has no simultaneous ADS-fire/Extra edge. Compare from
        -- the exact common idle root, using a private read-only projectile
        -- profile. Never return this prospective profile to the fire writer.
        local native_input146=mod._native_input146
        if contact_only72 then
            if wt.name~='ogryn_gauntlet_p1_m1' or wa.current_action_name~='none' or native.alternate_active~=false or not we then return out end
            local registered,_,registered_slot,equipped,_,lane=mod._fire_cycle.native_weapon_owner(mod,unit,wa,we,nil,player,targeting,world)
            local zoom,shot,special=wt.actions.action_zoom,wt.actions.action_shoot_zoomed,wt.actions.action_start_special
            local edge=zoom and zoom.allowed_chain_actions and zoom.allowed_chain_actions.zoom_shoot
            if not registered or registered_slot~='slot_secondary' or not equipped or equipped.weapon_template~=wt
                or not lane or lane.running_action~=nil or not zoom or zoom.kind~='aim' or zoom.start_input~='zoom'
                or not shot or shot.kind~='shoot_projectile' or shot.start_input~='zoom_shoot'
                or not special or special.start_input~='special_action_start' or not edge or edge.action_name~='action_shoot_zoomed' then return out end
            local zoom_ok,zoom_name=validator146('zoom','action_two_hold','action_zoom')
            local extra_ok,extra_name=validator146('special_action_start','weapon_extra_pressed','action_start_special')
            if zoom_ok~=true or zoom_name~='action_zoom' or extra_ok~=true or extra_name~='action_start_special' then return out end
            action,name,reason=shot,'action_shoot_zoomed','comparison-only-common-root72'
            out.contact_root72=true
        end
        local charge_route146=native_input146 and native_input146.charge_route(wt,wa.current_action_name,native.alternate_active,validator146)
        if charge_route146 then
            action=charge_route146.shot;name=charge_route146.shot_name;reason='native-charge-release-graph'
        end
        -- HOTFIX4: the currently registered braced charge has a structural
        -- charged-shot profile even while its positive LMB chain is not legal.
        -- No readiness inference: the specialized owner revalidates the live
        -- selected input and action generation before every charged commit.
        if native_input146 and wa.current_action_name=='action_charge' then
            local shot,root=native_input146.plasma_brace_route04(wt)
            if shot and root and we then
                local player,owner,targeting,physics=_direct_local_context()
                local component,_,registered_slot,equipped,_,lane=mod._fire_cycle.native_weapon_owner(
                    mod,unit,wa,we,nil,player,targeting,physics)
                if owner==unit and component and registered_slot=='slot_secondary'
                    and equipped.weapon_template==wt and equipped.actions
                    and lane.running_action==equipped.actions.action_charge
                    and lane.running_action and lane.running_action:action_settings()==root then
                    action=shot;name='action_shoot_charged';reason='native-plasma-brace-structural04'
                    out.plasma_brace_structural04=true
                    local ok_ready,legal,resolved=pcall(validator146,'shoot_braced','action_one_pressed',name)
                    out.plasma_brace_native_ready04=ok_ready and legal==true and resolved==name
                end
            end
        end
        -- Plasma's quick shot follows the native fully-charged state. Its
        -- ordinary parser root is the charge, so the shot has no direct
        -- primary input for the standard profile resolver.
        if not action and native_input146 and out.template_name:match('^plasmagun_') then
            local root=wt.actions.action_charge_direct
            local shot=wt.actions.action_shoot
            local states=root and root.running_action_state_to_action_input
            local ready=states and states.fully_charged
            local chain=ready and root.allowed_chain_actions and root.allowed_chain_actions[ready.input_name]
            local raw=root and native_input146.primary_raw(wt,root.start_input)
            if shot and shot.kind=='shoot_hit_scan' and shot.use_charge==true and root
                and root.kind=='overload_charge' and raw=='action_one_pressed'
                and chain and chain.action_name=='action_shoot' then
                local active=wa.current_action_name=='action_charge_direct'
                if wa.current_action_name=='none' then
                    local legal,resolved=validator146(root.start_input,raw,'action_charge_direct')
                    active=legal==true and (not resolved or resolved=='action_charge_direct')
                end
                if active then action=shot;name='action_shoot';reason='native-plasma-quick-charge-graph' end
            end
        end
        -- HOTFIX68: resolve each staff's native secondary action only while
        -- charging/channeling; ordinary idle and LMB keep their own profile.
        local secondary_name=STAFF_SECONDARY_ACTIONS[out.template_name] and STAFF_SECONDARY_ACTIONS[out.template_name][wa.current_action_name]
        if secondary_name and wt.actions and wt.actions[secondary_name] then
            action=wt.actions[secondary_name]
            name=secondary_name;reason='staff68-native-secondary'
        end
        out.normal_shell135=slot and slot.special_active==false and native.alternate_active==false
            and type(action)=='table' and type(action.fire_configuration)=='table'
            and out.template_name:find('^shotgun_')~=nil
        out.contact_normal49=wt.name=='ogryn_gauntlet_p1_m1' and name=='action_shoot_zoomed'
            and action==wt.actions.action_shoot_zoomed and action.kind=='shoot_projectile'
            and (native.alternate_active==true or out.contact_root72==true)
        if out.contact_normal49 then
            out.contact_context49=wa.action_context_id;out.contact_start49=wa.start_t
            out.contact_template49=wt;out.contact_action49=action
        end
        if out.normal_shell135 then
            out.normal_template_ref137=wt
            out.normal_context137=wa.action_context_id
            out.normal_start137=wa.start_t
        end
        out.special_active=slot and slot.special_active==true or false
        -- DEV39: native ActionShoot.start activates the special itself for an
        -- activate_special_on_required_ammo action (P2 double barrel) when
        -- ammunition_usage <= current clip ammo; with less ammo the ordinary
        -- shell fires (allow_shots_with_less_than_required_ammo). Prospective
        -- view only, before that action starts; never a native write.
        local prospective39=false
        if not out.special_active and slot and type(action)=='table'
            and action.activate_special_on_required_ammo==true and wa.current_action_name~=name
            and Ammo and type(Ammo.current_ammo_in_clips)=='function' then
            local need=tonumber(action.ammunition_usage)
            local ok39,clip=pcall(Ammo.current_ammo_in_clips,slot)
            prospective39=ok39 and type(clip)=='number' and need~=nil and need>0 and clip>=need
        end
        out.prospective_special39=prospective39 or nil
        -- DEV41: Arc Rifle hitscan chain. Exact action tweak (hip or braced),
        -- never the currently active chain of another action; scalars from the
        -- read-only native ChainLightning.targeting_parameters. Its third
        -- return (vertical angle, pi * 0.33) is what the native jump receives
        -- as max_z_diff (argument order in chain_lightning_action).
        if out.template_name=='arc_rifle_p1_m1' and type(action)=='table' and action.kind=='shoot_hit_scan'
            and type(action.weapon_chain_lightning_template)=='string' and type(action.chain_damage_settings)=='table'
            and we and type(we._weapon_tweak_template)=='function' then
            pcall(function()
                local tpl=we:_weapon_tweak_template('weapon_chain_lightning',action.weapon_chain_lightning_template)
                local CL=require('scripts/utilities/action/chain_lightning')
                local be=ScriptUnit.has_extension(unit,'buff_system')
                local stats=be and be:stat_buffs()
                if type(tpl)~='table' or type(CL)~='table' or type(CL.targeting_parameters)~='function'
                    or type(stats)~='table' then return end
                local angle,_,zlim,_,jumps,radius=CL.targeting_parameters(0,tpl,stats)
                local cds=action.chain_damage_settings
                local function ok41(x,lo,hi) return type(x)=='number' and x==x and x>=lo and x<=hi end
                if ok41(angle,0,3.2) and ok41(zlim,0,10) and ok41(jumps,0,8) and ok41(radius,.1,20)
                    and type(cds.damage_profile)=='table' and type(cds.damage_type)=='string' then
                    out.arc_chain41={angle=angle,z=zlim,jumps=math.min(4,math.floor(jumps)),radius=radius,
                        profile=cds.damage_profile,damage_type=cds.damage_type,attack_type=cds.attack_type,
                        template=action.weapon_chain_lightning_template}
                end
            end)
        end
        -- DEV37: Phosphor on-equip rending proc (phosphor_rending_on_ranged)
        -- and its native debuff amount (phosphor_rending_debuff, max 1 stack).
        if out.template_name=='phosphor_pistol_p1_m1' and type(wt.buffs)=='table'
            and type(wt.buffs.on_equip)=='table' then
            pcall(function()
                local listed=false
                for _,n in ipairs(wt.buffs.on_equip) do if n=='phosphor_rending_on_ranged' then listed=true end end
                local bt=listed and require('scripts/settings/buff/buff_templates')
                local proc=bt and bt.phosphor_rending_on_ranged
                local deb=bt and bt.phosphor_rending_debuff
                local v=type(deb)=='table' and type(deb.stat_buffs)=='table' and deb.stat_buffs.rending_multiplier
                if type(proc)=='table' and type(proc.target_buff_data)=='table'
                    and proc.target_buff_data.internal_buff_name=='phosphor_rending_debuff'
                    and deb.max_stacks==1 and type(v)=='number' and v>0 and v<=1 then
                    out.phosphor_rending37=v
                end
            end)
        end
        -- DEV44: Rumbler M2 grenade radii from the exact selected projectile's
        -- impact/fuse explosion (one template), the native charge 1 of an
        -- ActionShoot without use_charge, the weapon lerp and stat buffs.
        if out.template_name=='ogryn_thumper_p1_m2' and type(action)=='table' and action.kind=='shoot_projectile' then
            pcall(function()
                local fc=action.fire_configuration
                local dm=type(fc)=='table' and type(fc.projectile)=='table' and fc.projectile.damage
                local ex=type(dm)=='table' and type(dm.impact)=='table' and dm.impact.explosion_template
                if type(ex)~='table' or type(dm.fuse)~='table' or dm.fuse.explosion_template~=ex
                    or fc.use_charge then return end
                local E=require('scripts/utilities/attack/explosion')
                local be=ScriptUnit.has_extension(unit,'buff_system')
                local stats=be and be:stat_buffs()
                local br=shared._breed and shared._breed(unit)
                if type(stats)~='table' or not br then return end
                local r,c=E.radii(ex,1,E.lerp_values(unit,ex.name),'explosion',stats,br)
                if type(r)=='number' and r==r and r>0 and r<=15 and type(c)=='number' and c==c and c>=0 and c<r then
                    out.thumper44={radius=r,close=c,falloff=ex.damage_falloff==true,
                        first_impact=dm.impact.first_impact_activated==true,min_lifetime=dm.fuse.min_lifetime}
                end
            end)
        end
        out.damage_action=mod._fire_cycle.effective_action(action,out.special_active or prospective39)
        out.damage_action_name=name;out.mode_reason=reason
        if charge_route146 and wa.current_action_name~=charge_route146.charge_name
            and wa.current_action_name~=charge_route146.shot_name then
            out.charge_level146=0;out.charge_source146='native-charge-not-started'
        end
        if action and action.use_charge==true then
            pcall(function()
                local data=ScriptUnit.has_extension(unit,'unit_data_system')
                local current=wt.actions and wt.actions[wa.current_action_name]
                local value,source
                if wa.current_action_name==name then
                    -- NEXT28: ActionSpawnProjectile/ActionExplosion consume
                    -- action_module_charge without writing ActionShoot's
                    -- shooting_charge_level. A value left by another weapon
                    -- is not the charge of this projectile or explosion.
                    if action.kind=='spawn_projectile' or action.kind=='trigger_explosion' then
                        source='native-charge-consumed-unobserved'
                    else
                        local shot=data:read_component('action_shoot')
                        value=shot and shot.shooting_charge_level
                        source='native-action-shoot'
                    end
                elseif current and (current.charge_template or current.charge_template_name
                    or tostring(current.kind):find('charge',1,true)) then
                    value=data:read_component('action_module_charge').charge_level
                    source='native-module-charge'
                end
                out.charge_source146=source
                if type(value)=='number' and value==value and value>=0 and value<=1 then
                    out.charge_level146=value;out.charge_source146=source
                end
            end)
        end
        if type(mod._fire_cycle.live_description)=='function' then
            out.mode=mod._fire_cycle.live_description(action,
                wa.current_action_name==name and rate or nil,we,wa,unit,nil,name)
        else
            out.mode=mod._fire_cycle.describe(out.damage_action,wa.current_action_name==name and rate or nil)
        end
        if native_input146 and not out.mode.charged and native_input146.fire_route(wt,wa.current_action_name,name) then
            out.mode.native_lifecycle=true
        end
        if charge_route146 then
            out.charge_route146=charge_route146
            if wa.current_action_name==charge_route146.charge_name then
                pcall(function()
                    local data=ScriptUnit.has_extension(unit,'unit_data_system')
                    local charge=data:read_component('action_module_charge')
                    local ct=we:charge_template()
                    local buff=ScriptUnit.has_extension(unit,'buff_system'):stat_buffs()
                    local duration=ct.charge_duration*buff.charge_up_time
                    local minimum=ct.min_charge or 0
                    local cap=math.min(charge.max_charge,ct.fully_charged_charge_level or 1)
                    local fixed=require('scripts/utilities/fixed_frame').get_latest_fixed_time()
                    if duration>0 and duration<10 and minimum>=0 and minimum<1 and cap>0 and cap<=1 then
                        local due=charge.charge_start_time+(ct.charge_delay or 0)
                            +duration*math.max(0,cap-minimum)/(1-minimum)
                        out.mode.first_shot_delay=(out.mode.first_shot_delay or 0)+math.max(0,due-fixed)
                        out.mode.charge_timing_confidence='native-capped-linear-charge'
                    end
                end)
            end
        end
        -- Special shell/configuration remains the authority for damage geometry.
        if (out.special_active or out.prospective_special39) and out.damage_action~=action then
            out.mode=mod._fire_cycle.special_description66_1(out.damage_action,out.mode)
        end
        local resource_action=out.damage_action
        -- The special gas view changes only effect geometry. The actual
        -- native ActionShoot resource configuration remains the original.
        if action and (action.kind=='flamer_gas' or action.kind=='flamer_gas_burst') then
            resource_action=action
        end
        if resource_action and resource_action.fire_configurations and out.mode.configuration_index146 then
            local configuration=mod._fire_cycle.active_configuration146(resource_action,out.mode.configuration_index146)
            if configuration then
                local selected={}
                for key,value in pairs(resource_action) do selected[key]=value end
                selected.fire_configuration=configuration
                selected.fire_configurations=nil
                out.damage_action=selected
                -- Damage may use a selected view; resources retain the native array.
            end
        end
        -- DEV25: exact selected native configuration, not a weapon-name
        -- radius or a damage-only copy. The registered owner and observed
        -- mode/index must agree before a selected geometry query is possible.
        out.native_collision_kind28=action and action.kind or 'unknown'
        if action and action.kind=='shoot_hit_scan' and slot and type(slot.special_active)=='boolean' and out.mode and not out.mode.configuration_unobserved146 then
            local ok_owner,registered,_,registered_slot,equipped=pcall(mod._fire_cycle.native_weapon_owner,
                mod,unit,wa,we,nil,player,targeting,world)
            if ok_owner and registered and registered_slot=='slot_secondary' and equipped
                and equipped.weapon_template==wt and wt.actions[name]==action then
                local cfg
                if out.special_active and type(action.fire_special_configuration)=='table' then
                    cfg=action.fire_special_configuration
                else
                    cfg=mod._fire_cycle.active_configuration146(action,out.mode.configuration_index146)
                end
                if type(cfg)=='table' and type(cfg.hit_scan_template)=='table'
                    and out.mode.configuration and out.mode.configuration.hit_scan_template==cfg.hit_scan_template then
                    out.native_collision_config28=cfg
                    out.native_collision_template28=wt
                    out.native_collision_settings28=action
                    out.native_collision_action28=wa.current_action_name
                    out.native_collision_index28=out.mode.configuration_index146
                    if mod._fire_cycle.chemical_template29(wt.name) then
                        -- Bind only the already verified native context here. The
                        -- optional target-value owner performs the buff scan under
                        -- its existing shared deadline, not the mandatory resource path.
                        out.chemical_context29={unit=unit,template=wt,equipped=equipped,slot=slot,
                            action_name=name,configuration=cfg,weapon_action=wa,
                            current_action=wa.current_action_name,context=wa.action_context_id,start=wa.start_t}
                        out.mode.chemical_mode29='UNKNOWN_UNTIL_OPTIONAL_OBSERVATION'
                    end
                end
            end
        end
        local resources_ok,resources=pcall(function()
            local buffs=ScriptUnit.has_extension(unit,'buff_system')
            local context={}
            if resource_action and resource_action.fire_configurations then
                context.configuration_index146=out.mode.configuration_index146
                context.configuration_source18=out.mode.configuration_source18
                context.configuration=out.mode.configuration
                context.native_action=action
                context.native_action_name=name
                context.special_active=out.special_active
            end
            local manager=Managers and Managers.state and Managers.state.game_mode
            if manager and type(manager.infinite_ammo_reserve)=='function' then
                context.unlimited_reserve=manager:infinite_ammo_reserve()==true
            end
            local data=ScriptUnit.has_extension(unit,'unit_data_system')
            if out.damage_action and out.damage_action.use_charge and data then
                context.charge_level=out.charge_level146
            end
            local running=wt.actions and wt.actions[wa.current_action_name]
            if running and running.kind=='reload_state' then
                local fixed=require('scripts/utilities/fixed_frame').get_latest_fixed_time()
                context.reload_elapsed=math.max(0,fixed-wa.start_t)
                context.reload_scale=wa.time_scale
            end
            return mod._fire_cycle.resources(resource_action,wt,slot,Ammo,buffs,context)
        end)
        if resources_ok then
            out.resources=resources
            -- Startup already includes the running reload's legal handoff.
            -- Do not charge that same wait again at the first magazine boundary.
            local current=wt.actions and wt.actions[wa.current_action_name]
            if resources and current and current.kind=='reload_state' and out.mode.transition_wait then
                resources.first_reload_time=math.max(0,(resources.first_reload_time or 0)-out.mode.transition_wait)
            end
        end
        if out.mode.family=='chain-lightning' then
            local ok_target,range=pcall(function()
                local data=ScriptUnit.has_extension(unit,'unit_data_system')
                local fixed=require('scripts/utilities/fixed_frame').get_latest_fixed_time()
                local targeting=require('scripts/utilities/smart_targeting').smart_targeting_template(fixed,wa,
                    data:read_component('combat_ability_action'),data:read_component('grenade_ability_action'))
                return targeting and targeting.precision_target and targeting.precision_target.max_range
            end)
            if ok_target then out.native_target_range146=tonumber(range) end
        end
        if out.mode.family=='stream' and not sampled_stream_range
            and we and type(we.size_of_flame_template)=='function' then
            -- DEV36: ordinary gas damage is native nil-zone (no weakspot from aim).
            local gas_cfg36=type(out.mode.configuration)=='table' and out.mode.configuration or nil
            out.native_gas36=gas_cfg36~=nil and type(gas_cfg36.flamer_gas_template)=='table'
                and not tostring(out.template_name):find('^forcestaff_') or nil
            local ok_size,size=pcall(function()
                if not slot or type(slot.special_active)~='boolean' then return nil end
                local expected=slot.special_active and wt.special_size_of_flame_template or wt.size_of_flame_template
                local data=ScriptUnit.has_extension(unit,'unit_data_system')
                local tweak=data and data:read_component('weapon_tweak_templates')
                if type(expected)~='string' or not tweak or tweak.size_of_flame_template_name~=expected then return nil end
                return we:size_of_flame_template()
            end)
            if ok_size and type(size)=='table' then
                out.native_stream_range146=tonumber(size.range)
                -- DEV36: the same verified lerped size template drives native
                -- ActionShootFlamerGas[Burst] ray spread (degrees, per ray).
                out.native_flame_spread36=tonumber(size.spread_angle)
            end
        end
        if mod._native_range136 and mod._native_range136.active_native_range then
            out.safe_max_native_range63=mod._native_range136.active_native_range(out)
        end
        out.mode.native_physical_reach146=out.safe_max_native_range63
        out.pellet=out.mode.family=="pellets"
        out.native_state=type(mod._fire_cycle.native_state)=='function' and mod._fire_cycle.native_state(wt,wa,native)
            or {name='unknown',source='native-state-reader-unavailable'}
        local configuration_identity29=mod._fire_cycle.configuration_identity29
            and mod._fire_cycle.configuration_identity29(action,out.mode) or out.mode.configuration_index146 or 1
        -- A legally admitted shot from an active native aim transition uses
        -- the same ADS fire configuration after the shot action starts. Keep
        -- the observable transition state; normalize only its fire identity.
        local fire_state143=out.native_state.name
        if fire_state143=='ads_enter' and out.native_state.ads==true
            and out.mode.native_lifecycle==true and name and action then
            fire_state143='ads'
        end
        out.mode_key=table.concat({tostring(name),tostring(out.special_active)..(out.prospective_special39 and '+p39' or ''),out.mode.family,out.mode.cadence,fire_state143,tostring(configuration_identity29)},":")
        local profiles=_action_damage_profiles(out.damage_action)
        out.priority_damage_profile18=out.mode.shotshell and out.mode.shotshell.damage
            and out.mode.shotshell.damage.impact and out.mode.shotshell.damage.impact.damage_profile
            or profiles[1]
        local no_finesse=#profiles>0
        for _,dp in ipairs(profiles)do no_finesse=no_finesse and dp.no_finesse_boost==true end
        out.known=#profiles>0;out.no_finesse=no_finesse
        if mod._decorate_calibration_weapon13 then mod._decorate_calibration_weapon13(unit,out) end
        return out
    end

    -- V4.5.21: a narrow profile for SmartDefense's already-running native melee push-follow-up.
    -- It never chooses or starts an action; it only lets the existing best-DPS point logic
    -- evaluate the native melee action that SmartDefense has already committed to.

end
