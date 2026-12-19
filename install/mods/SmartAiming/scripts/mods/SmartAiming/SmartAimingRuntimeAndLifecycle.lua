-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartAiming; original lines 3188-3816
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local _activation_ok = shared._activation_ok
    local _apply_aim = shared._apply_aim
    local _breed = shared._breed
    local _capture_smart_targeting = shared._capture_smart_targeting
    local _choose_candidate = shared._choose_candidate
    local _companion_owns_view = shared._companion_owns_view
    local _current_center_first_hits = shared._current_center_first_hits
    local _debug = shared._debug
    local _enemy_fov_deg_for_profile = shared._enemy_fov_deg_for_profile
    local _enemy_fov_deg_for_target = shared._enemy_fov_deg_for_target
    local _enemy_settings = shared._enemy_settings
    local _evaluate_enemy = shared._evaluate_enemy
    local _fire_note = shared._fire_note
    local _fire_ready = shared._fire_ready
    local _gameplay_not_hub = shared._gameplay_not_hub
    local _health_alive = shared._health_alive
    local _hook_camera = shared._hook_camera
    local _hook_context = shared._hook_context
    local _inject_fire = shared._inject_fire
    local _input_service = shared._input_service
    local _is_blocking_shield_zone = shared._is_blocking_shield_zone
    local _is_training_mode = shared._is_training_mode
    local _maybe_auto_fire = shared._maybe_auto_fire
    local _melee_counter_hint = shared._melee_counter_hint
    local _now = shared._now
    local _objective_note = shared._objective_note
    local _observe_shot = shared._observe_shot
    local _refresh_locked_candidate = shared._refresh_locked_candidate
    local _safe_setting = shared._safe_setting
    local _smartdefense_busy = shared._smartdefense_busy
    local _stop_fire_simulation = shared._stop_fire_simulation
    local _weapon_action_aim_profile = shared._weapon_action_aim_profile
    local _weapon_is_ranged = shared._weapon_is_ranged
    local mod = shared.mod
    function _reset_stats()
        mod._stats = {
            guidance_starts = 0,
            guidance_frames = 0,
            guidance_arrivals = 0,
            manual_head_frames = 0,
            manual_head_input_frames = 0,
            armor_choices = 0,
            damage_choices = 0,
            damage_evals = 0,
            damage_eval_ok = 0,
            damage_eval_fail = 0,
            point_changes = 0,
            point_upgrades = 0,
            sticky_frames = 0,
            steady_region_frames = 0,
            fire = {},
            fire_gate = {},
            scans = 0,
            rays = 0,
            acquired = 0,
            switches = 0,
            assist_frames = 0,
            weakspot = 0,
            occluded = 0,
            user_release = 0,
            snaps = 0,
            max_correction = 0,
            objective_frames = 0,
            objective_scans = 0,
            objective_visible_candidates = 0,
            objective_validated_rays = 0,
            objective_selected = 0,
            objective_registered = 0,
            objective_occluded = 0,
            objective_fire_veto = 0,
            objective_fires = 0,
            enemy_fires = 0,
            sd_pauses = 0,
            training_scans = 0,
            relation_candidates = 0,
            broadphase_candidates = 0,
            hook_calls = 0,
            ranged_frames = 0,
            melee_counter_frames = 0,
            melee_counter_assist_frames = 0,
            reject_no_orientation = 0,
            reject_no_unit = 0,
            reject_not_ranged = 0,
            reject_camera = 0,
            activation_checks = 0,
            activation_pass = 0,
            activation_ads = 0,
            activation_firing = 0,
            context_sources = {},
            camera_sources = {},
            stock_target_candidates = 0,
            stock_context_frames = 0,
            cached_context_frames = 0,
            manager_context_frames = 0,
            capture_seen = 0,
            capture_local_flag = 0,
            capture_nonremote = 0,
            capture_reject_remote = 0,
            capture_reject_dead = 0,
            capture_reject_no_unit = 0,
            capture_accept = 0,
            shield_reject = 0,
            weapon_no_finesse_frames = 0,
            weapon_pellet_frames = 0,
            companion_pauses = 0,
            input_pauses = 0,
            cooldown_frames = 0,
            scan_throttled = 0,
            nonstandard_hostile_candidates = 0,
            reticle_hits = 0,
            reticle_admitted = 0,
            reticle_nonhostile = 0,
            ray_reasons = {},
        }
    end

    function shared._clear_target_snapshots18()
        mod._shotgun_scene18=nil;mod._aoe116_items=nil;mod._aoe116_pool=nil
        mod._damage_cache=nil
        mod._v45_footprint_until=nil;mod._v45_footprint_rays=nil
        if mod._target then mod._target.special_value137=nil end
        if mod._shotgun61 then mod._shotgun61.cache=nil end
        if mod._projectile_intercept then mod._projectile_intercept:reset() end
    end

    function _reset_runtime()
        mod._single17=nil
        if shared._reset_specialized_fire_owners18 then shared._reset_specialized_fire_owners18() end
        if mod._recoil73 then mod._recoil73:reset() end
        mod._ranged_point_memory25=nil;mod._ranged_point_signature25=nil
        shared._clear_target_snapshots18()
        if mod._growth15 then mod._growth15:reset("runtime-reset") end
        mod._aim_observation13=nil
        mod._shot_auto_authorization13=nil
        if mod._tracking_runtime_services then mod._tracking_runtime_services:reset() end
        if mod._spread57 then mod._spread57:reset() end
        if mod._aim_economy74 then mod._aim_economy74:reset() end
        if mod._shotgun61 then mod._shotgun61:reset() end
        if mod._weaponprofiles62 then mod._weaponprofiles62:reset() end
        if mod._weaponprofiles63 then mod._weaponprofiles63:reset() end
        mod._spread61_legacy_error=nil
        if mod._headshots then mod._headshots:reset();mod._headshots.stats={} end
        mod._fire_ledger = mod._fire_cycle.new()
        if mod._dot_guard146 then mod._dot_guard146:reset() end
        mod._melee_cached_target, mod._melee_cached_key = nil, nil
        mod._melee_next_scan_t = 0
        mod._melee_cached_at14615=nil
        mod._melee_aim_point19=nil;mod._melee_aim_next19=nil
        mod._melee_aim_action19=nil;mod._melee_aim_hp_next11=nil
        mod._melee_close360_identity14624=nil
        mod._aim_wield_paused18=nil
        mod._melee_motion_next21=nil
        mod._aim_clock_last_t_next21=nil
        _stop_fire_simulation()
        _retire_targeting_context()
        mod._fire_observation, mod._fire_release_pending = nil, nil
        mod._sticky_unit, mod._sticky_age = nil, 0
        mod._rear360_occlusion_hold146=nil
        mod._target = nil
        mod._target_sticky_until = 0
        mod._melee_target_status = nil
        mod._melee_candidates_next22 = nil
        mod._melee_cached_context_next22 = nil
        mod._release_until = 0
        mod._manual_turn103=nil
        mod._aim_manual_paused103=nil
        mod._aim_melee_paused103=nil
        mod._manual_fire_release_lane146=nil
        mod._manual_fire_trace_count146=0
        mod._manual_fire_trace_next146=0
        mod._next_scan_t = 0
        mod._next_fire_t = 0
        mod._last_fire_t = -100
        mod._last_final_yaw = nil
        mod._last_final_pitch = nil
        mod._frame_input = nil
        mod._frame_enemy_active = nil
        mod._frame_objective_active = nil
        mod._config_logged = false
        mod._objective_reasons = {}
        mod._ray_error_logged = false
        mod._damage_debug_signature = nil
        mod._next_diag_t = 0
        _reset_stats()
    end

    mod._objectives = {}
    mod._objective_destroyed = setmetatable({}, { __mode="k" })
    mod._objective_reasons = {}
    mod._objective_scratch = {}
    mod._root_scratch = {}
    mod._point_scratch = {}
    mod._enemy_point_scratch = {}
    mod._enemy_scratch = {}
    mod._enemy_seen_scratch = setmetatable({}, { __mode = "k" })
    mod._enemy_hostile_scratch = setmetatable({}, { __mode = "k" })
    mod._broadphase_scratch = {}
    _reset_stats()

    -- Capture Darktide's authoritative local smart-targeting extension.  It already owns
    -- the exact local player unit, first-person component, recoil/sway ray and stock target.
    mod:hook_safe(CLASS.PlayerUnitSmartTargetingExtension, "extensions_ready", function(self)
        _capture_smart_targeting(self, self._unit)
    end)
    mod:hook_safe(CLASS.PlayerUnitSmartTargetingExtension, "fixed_update", function(self, unit, dt, t, fixed_frame)
        _capture_smart_targeting(self, unit)
    end)
    mod:hook_safe(CLASS.PlayerUnitSmartTargetingExtension, "targeting_data", function(self)
        _capture_smart_targeting(self, self and self._unit)
    end)

    -- Register the same collectible destructibles used by markers_aio's Heretical Idol/x/4
    -- tracking. Hook-safe is post-call and does not alter game state.
    mod:hook_safe(CLASS.DestructibleExtension, "set_collectible_data", function(self, data)
        local unit = data and data.unit or (self and self._unit)
        if unit then
            mod._objectives[unit] = self or true
            mod._objective_destroyed[unit] = nil
            mod._stats.objective_registered = (mod._stats.objective_registered or 0) + 1
            _debug("registered collectible destructible unit=%s section=%s", tostring(unit), tostring(data and data.section_id or "-"))
        end
    end)

    -- Destruction callbacks are authoritative. A stale x/4 marker must not
    -- resurrect an already-broken idol and waste shots after completion.
    function _forget_destroyed_objective(self)
        local data=self and self._collectible_data
        local unit=data and data.unit or self and self._unit
        if not unit then return end
        mod._objective_destroyed[unit]=true
        mod._objectives[unit]=nil
        _objective_note("native-destroyed")
    end
    mod:hook_safe(CLASS.DestructibleExtension, "_add_damage", function(self)
        local info=self and self._destruction_info
        -- A unit can have multiple collectible stages. Only its final stage may
        -- retire the entire parent unit; transient zero HP at a stage boundary
        -- must not suppress remaining collectibles on the same unit.
        if info and type(info.health)=="number" and info.health<=0 and
            (type(info.current_stage_index)~="number" or info.current_stage_index<=0) then
            _forget_destroyed_objective(self)
        end
    end)
    mod:hook_safe(CLASS.DestructibleExtension, "rpc_destructible_last_destruction", function(self)
        _forget_destroyed_objective(self)
    end)

    function _log_runtime_diagnostics(label)
        local a17=mod._stats or {}
        mod:info("SMARTSINGLE17 [%s] locks=%d align_wait=%d aligned=%d owned_emissions=%d preempted=%d",
            tostring(label),a17.single_locks17 or 0,a17.single_wait17 or 0,a17.single_aligned17 or 0,
            a17.single_emitted17 or 0,a17.pressure17 or 0)
        mod:info("SMARTPULL_R5 [%s] aligned=%d wait=%d timeout=%d note=pull-to-chosen-point-before-auto-shot max_wait=0.30s",
            tostring(label),a17.pull_aligned_r5 or 0,a17.pull_wait_r5 or 0,a17.pull_timeout_r5 or 0)
        local stats, reasons = mod._stats, mod._stats.ray_reasons
        local cs, cams = stats.context_sources, stats.camera_sources
        mod:info("SMARTAIM CONTEXT P0 [%s] direct_ok=%d fallback_ok=%d connection_gate=%d no_manager=%d no_player=%d player_mismatch=%d no_unit=%d dead_unit=%d no_health=%d weapon_not_ready=%d no_system=%d no_ext=%d registration_mismatch=%d ext_not_local=%d ext_player_mismatch=%d ext_unit_mismatch=%d no_world=%d world_mismatch=%d no_physics=%d physics_mismatch=%d retired_object=%d retirements=%d orientation_player_mismatch=%d orientation_ext_mismatch=%d legacy_physics=%s",
            label, stats.direct_ok or 0, stats.fallback_ok or 0, stats.connection_gate or 0,
            stats.no_manager or 0, stats.no_player or 0, stats.player_mismatch or 0,
            stats.no_unit or 0, stats.dead_unit or 0, stats.no_health or 0, stats.weapon_not_ready or 0, stats.no_system or 0,
            stats.no_ext or 0, stats.registration_mismatch or 0, stats.ext_not_local or 0,
            stats.ext_player_mismatch or 0, stats.ext_unit_mismatch or 0,
            stats.no_world or 0, stats.world_mismatch or 0, stats.no_physics or 0,
            stats.physics_mismatch or 0, stats.retired_object or 0, stats.retirements or 0,
            stats.orientation_player_mismatch or 0, stats.orientation_ext_mismatch or 0,
            stats.legacy_physics or "unsampled")
        mod:info("SMARTAIM PIPELINE [%s] version=0.1.31 hook_calls=%d ranged_frames=%d melee_counter_frames=%d melee_counter_assist=%d reject_orientation=%d reject_unit=%d reject_ranged=%d reject_camera=%d activation=%d/%d ads=%d firing=%d stock_context=%d stock_camera=%d relation_candidates=%d broadphase_candidates=%d stock_targets=%d point_rays=%d sd_pauses=%d",
            label, stats.hook_calls, stats.ranged_frames, stats.melee_counter_frames or 0, stats.melee_counter_assist_frames or 0,
            stats.reject_no_orientation, stats.reject_no_unit, stats.reject_not_ranged, stats.reject_camera,
            stats.activation_pass, stats.activation_checks, stats.activation_ads, stats.activation_firing,
            cs["stock-smart-targeting"] or 0, cams["stock-targeting"] or 0, stats.relation_candidates,
            stats.broadphase_candidates, stats.stock_target_candidates, stats.rays, stats.sd_pauses)
        -- The melee target sensor has a separate pipeline from ranged aim assist.
        -- HOTFIX105: a 60s summary retains actionable aggregate evidence,
        -- while reducing cost of formatting dozens of INFO lines every 10s.
        local md = mod._melee_profile_diagnostics or {}
        mod:info("SMARTMELEE SENSOR [%s] requests=%d live=%d static=%d live_hint=%d missing_action=%d no_unit_data=%d no_weapon_action=%d not_melee=%d missing_live_action=%d sensor_target_frames=%d sensor_empty_frames=%d point_rays=%d requests_scope=PROFILE_COUNTER_LIFETIME point_rays_scope=SHARED_AIM_SESSION_COUNTER melee_scan_point_rays=%d melee_lane_point_rays=%d melee_scans=%d melee_cache_reused=%d",
            label, md.requested or 0, md.live or 0, md.static or 0, md.live_hint or 0,
            md.missing_action or 0, md.missing_unit_data or 0, md.missing_weapon_action or 0,
            md.not_melee_wielded or 0, md.missing_live_action or 0,
            stats.melee_target_sensor_frames or 0, stats.melee_empty_sensor_frames or 0,
            stats.rays or 0, stats.melee_scan_rays_r3 or 0, stats.melee_lane_rays_r3 or 0, stats.melee_scans_r3 or 0, stats.melee_cache_reused_r3 or 0)
        mod:info("SMARTAIM RAY [%s] version=0.1.31 scans=%d acquired=%d assist_frames=%d target=%d miss=%d other_unit=%d shield=%d api_error=%d bad_result=%d actor_error=%d zone_error=%d collision_error=%d no_world=%d invalid_ray=%d skip_self=%d skip_afro=%d skip_noncolliding=%d companion_pauses=%d input_pauses=%d cooldown_frames=%d scan_throttled=%d nonstandard_hostiles=%d",
            label, stats.scans, stats.acquired, stats.assist_frames,
            reasons.target or 0, reasons.miss or 0, reasons.other_unit or 0, reasons.shield or 0,
            reasons.api_error or 0, reasons.bad_result or 0, reasons.actor_error or 0,
            reasons.zone_error or 0, reasons.collision_error or 0, reasons.no_world or 0,
            reasons.invalid_ray or 0, reasons.skip_self or 0, reasons.skip_afro or 0,
            reasons.skip_noncolliding or 0, stats.companion_pauses, stats.input_pauses,
            stats.cooldown_frames, stats.scan_throttled, stats.nonstandard_hostile_candidates or 0)
        mod:info("SMARTAIM PASS_THROUGH_R4 [%s] ragdoll=%d ally=%d soft_actor_los=%d other_unit_first=%d note=native-hitscan-pass-through",
            label, reasons.native_ragdoll_pass or 0, reasons.native_ally_pass99 or 0,
            reasons.soft_actor_los146 or 0, reasons.other_unit or 0)
        do
            local rows, list = mod._melee360_reasons_r6, {}
            if type(rows) == "table" then
                for key, count in pairs(rows) do
                    if key ~= "n" then list[#list + 1] = key .. ":" .. tostring(count) end
                end
            end
            table.sort(list)
            mod:info("SMART360_R6 [%s] frames=%s note=melee-cooperative-turn-yield-reasons",
                label, #list > 0 and table.concat(list, ",") or "none")
        end
        local gate=stats.fire_gate or {}
        mod:info("SMARTAIM FIREGATE14 [%s] empty_mag=%d reload=%d shotgun_wait=%d shotgun_ready=%d ammo_unknown=%d other_not_ready=%d last=%s native=shotgun-chain-only bypass=no settings=unchanged",
            label,gate.no_ammo or 0,gate.reloading or 0,gate.reload_wait or 0,
            gate.shotgun_interrupt_ready or 0,gate.ammo_unknown or 0,
            gate.not_ready or 0,tostring(mod._fire_gate_last_reason or '-'))
        mod:info("SMARTAIM RETICLE [%s] direct_hits=%d priority_admitted=%d nonhostile_rejected=%d cap=%d final_los=mandatory melee_unchanged=true",
            label, stats.reticle_hits or 0, stats.reticle_admitted or 0,
            stats.reticle_nonhostile or 0, CFG.MAX_ROOT_CANDIDATES)
        local f = stats.fire
        mod:info("SMARTFIRE49 LEGACY [%s] auto_fire=%s objective_auto_fire=%s disabled_by_setting_frames=%d zone_wait=%d lethal_wait_frames=%d lethal_predictions=%d enemy_interval=native semi_auto_release=required full_auto=continuous max_hp_wait_ms=0 confirmed_death_cutoff=on",
            label, tostring(_safe_setting("auto_fire",false)), tostring(_safe_setting("objective_auto_fire",true)),
            f.disabled_by_setting or 0, f.zone_wait or 0, f.predicted_lethal_wait or 0, f.predicted_lethal_shots or 0)
        mod:info("SMARTAIM FIRE LEGACY [%s] requested=%d injected=%d hold_frames=%d shot_observed=%d enemy_observed=%d objective_observed=%d unconfirmed=%d manual=%d observation_manual=%d input_blocked=%d defense=%d activation=%d disabled=%d no_target=%d not_ready=%d no_ammo=%d weapon_changed=%d los=%d alignment=%d camera=%d cache_missing=%d expired=%d hold_timeout=%d released=%d release_queued=%d weapon=%s action=%s",
            label, f.requested or 0, f.injected or 0, f.hold_frames or 0, f.shot_observed or 0,
            f.enemy_observed or 0, f.objective_observed or 0, f.unconfirmed or 0, f.manual or 0,
            f.observation_manual or 0, f.input_blocked or 0, f.defense or 0, f.activation or 0,
            f.disabled or 0, f.no_target or 0, f.not_ready or 0, f.no_ammo or 0, f.weapon_changed or 0,
            f.los or 0, f.alignment or 0, f.camera or 0, f.cache_missing or 0, f.expired or 0,
            f.hold_timeout or 0, f.released or 0, f.release_queued or 0, mod._fire_weapon or "-", mod._fire_action or "-")
        mod:info("SMARTWINDOW_R9 AIM [%s] auto_fire_yield_frames=%d note=synthetic-shots-paused-for-SmartAbilities-window",
            label, f.ability_window_r9 or 0)
        mod:info("SMARTFIRE_RECEIPT_OWNER [%s] owner_preflight=%d acknowledged=%d terminal=%d missing=%d registration=%d equipment=%d generation=%d action=%d context=%d observer_frames=%d emissions=%d duplicate_frames=%d",
            label, f.receipt_owner_preflight or 0, f.receipt_owner_acknowledged or 0,
            f.receipt_owner_terminal or 0, f.receipt_owner_missing or 0, f.receipt_owner_registration or 0,
            f.receipt_owner_equipment or 0, f.receipt_owner_generation or 0, f.receipt_owner_action or 0,
            f.receipt_owner_context or 0, f.receipt_owner_observer_frame or 0,
            f.receipt_owner_emission or 0, f.receipt_owner_duplicate_frame or 0)
        if mod._spread57 then
            local sp=mod._spread57.stats or {}
            mod:info("SMARTSPREAD57 [%s] checks=%d pass=%d wait=%d near=%d collateral=%d head=%d narrow=%d first=%d repeat=%d unknown=%d rays=%d reason=%s threshold_pct=%s",
                label,sp.checks or 0,sp.passed or 0,sp.waits or 0,
                sp.near or 0,sp.crowd or 0,sp.head or 0,sp.no_spread or 0,
                sp.first_shot or 0,sp.repeat_shot or 0,sp.unknown or 0,
                sp.sampled_rays or 0,tostring(sp.last_reason or '-'),
                tostring(_safe_setting('smart_spread_min_coverage56',75)))
            local fs=sp.families or {}
            local fallbacks=sp.fallbacks or {}
            mod:info("SMARTSPREAD57 FAMILIES [%s] hitscan=%d chain=%d pellets=%d single_shell=%d projectile=%d stream=%d fallbacks_hitscan=%d fallbacks_chain=%d fallbacks_pellets=%d fallbacks_single_shell=%d fallbacks_projectile=%d fallbacks_stream=%d",
                label,fs.hitscan or 0,fs.chain or 0,fs.pellets or 0,fs['single-shell'] or 0,
                fs.projectile or 0,fs.stream or 0,
                fallbacks.hitscan or 0,fallbacks.chain or 0,fallbacks.pellets or 0,
                fallbacks['single-shell'] or 0,fallbacks.projectile or 0,fallbacks.stream or 0)
        end
        if mod._weaponprofiles62 then
            local s=mod._weaponprofiles62.stats or {}
            mod:info("SMARTWEAPON62 [%s] checks=%d admitted=%d rejected=%d pellets=%d singles=%d hitscan=%d chain=%d projectile=%d stream=%d hip=%d ads=%d outside_native_range=%d unknown=%d last=%s native_modes=true manual_LMB=unchanged",
                label,s.checks or 0,s.allowed or 0,s.rejected or 0,s.pellet or 0,
                s.single_shell or 0,s.hitscan or 0,s.chain or 0,s.projectile or 0,
                s.stream or 0,s.hip or 0,s.ads or 0,s.range_rejected or 0,
                s.unknown or 0,tostring(s.reason or '-'))
            if label=='exit' then
                local items={}
                for weapon,stat in pairs(s.by_weapon or {}) do
                    items[#items+1]={name=weapon,checks=stat.checks or 0,rejected=stat.rejected or 0}
                end
                table.sort(items,function(a,b) return a.name<b.name end)
                for i=1,#items do
                    local item=items[i]
                    mod:info('SMARTWEAPON62 PROFILE [exit] weapon=%s checks=%d rejected=%d',
                        item.name,item.checks,item.rejected)
                end
            end
        end
        if mod._weaponprofiles63 then
            local s=mod._weaponprofiles63.stats or {}
            mod:info('SMARTWEAPON63 [%s] checks=%d allowed=%d rejected=%d native_range=%d damage_zero=%d footprint=%d forced_head=%d sticky=%d direct=%d legacy=%d responsive=%d last=%s manual_LMB=unchanged',
                label,s.checks or 0,s.admitted or 0,s.rejected or 0,s.range or 0,
                s.damage_zero or 0,s.low_footprint or 0,s.head or 0,s.sticky or 0,
                s.direct or 0,s.legacy or 0,s.responsive or 0,tostring(s.last or '-'))
            if label=='exit' then
                local names={}
                for name in pairs(s.by_weapon or {}) do names[#names+1]=name end
                table.sort(names)
                for _,name in ipairs(names) do
                    local entry=s.by_weapon[name]
                    mod:info('SMARTWEAPON63 PROFILE [exit] weapon=%s checks=%d rejected=%d forced_head=%d',
                        name,entry.checked or 0,entry.rejected or 0,entry.head or 0)
                end
            end
        end
        if mod._shotgun61 then
            local ss=mod._shotgun61.stats or {}
            mod:info("SMARTSHOTGUN61 [%s] aim_checks=%d admitted=%d rejected=%d near=%d lethal=%d special=%d unknown=%d last=%s model=pellets+native-falloff manual_LMB=unchanged",
                label,ss.checks or 0,ss.accepted or 0,ss.rejected or 0,
                ss.near or 0,ss.lethal or 0,ss.special or 0,ss.uninspectable or 0,
                tostring(ss.last_reason or '-'))
        end
        mod:info("SMARTAIM POINT [%s] changes=%d limb_upgrades=%d steady_region_frames=%d sticky_frames=%d node=%s group=%s snap=removed",
            label, stats.point_changes, stats.point_upgrades, stats.steady_region_frames, stats.sticky_frames,
            mod._target and mod._target.node_name or "-", mod._target and mod._target.point_group or "-")
        mod:info("SMARTAIM GUIDE [%s] starts=%d frames=%d arrivals=%d manual_head_frames=%d manual_head_input_frames=%d armor_choices=%d damage_choices=%d damage_evals=%d damage_ok=%d damage_fail=%d reason=%s guiding=%s acquisition_fov=%s scope=same-unit destination_cap_deg=8 center=region snap=removed",
            label, stats.guidance_starts, stats.guidance_frames, stats.guidance_arrivals,
            stats.manual_head_frames, stats.manual_head_input_frames, stats.armor_choices,
            stats.damage_choices or 0, stats.damage_evals or 0, stats.damage_eval_ok or 0, stats.damage_eval_fail or 0,
            mod._target and mod._target.choice_reason or "-",
            tostring(mod._target and mod._target.guiding == true),
            tostring(mod._target and not mod._target.objective and _enemy_fov_deg_for_target(mod._target) or _enemy_fov_deg_for_profile(nil)))

    end

    function _log_config()
        if not _safe_setting("auto_fire", false) then
            mod:info("SMARTFIRE 4.5.47 DISABLED_BY_SETTING auto_fire=false; aim assistance remains independent; enemy trigger/anti-overkill automation is inactive; saved preference preserved")
        end
        local trigger_on=_safe_setting("auto_fire",false)==true
        local chosen_fov,effective_strength,effective_speed = _enemy_settings()
        mod:info("SMARTTRIGGER80 enabled=%s selected_profile=%s temporary_legit=%s reason=%s effective_fov=%.3f strength=%.3f speed=%.3f shared_siders=true native-cadence=unchanged",
            tostring(trigger_on), tostring(mod._profiles80 and mod._profiles80:choice() or '-'),
            tostring(mod._spectator80_effective==true),
            tostring(mod._spectators80 and mod._spectators80.reason or '-'),
            _enemy_fov_deg_for_profile(nil), effective_strength, effective_speed)
        mod:info("SMARTAIM STICKY bonus_relative_pct=%s scope=physical-LMB+locked-disabler ramp_ms=80 snap=removed", tostring(_safe_setting("disabler_sticky_bonus", 5)))
        mod:info("SMARTAIM DAMAGE policy=noncrit-breakpoint center-default multi_save_ratio=%.2f one_save_ratio=%.2f pellet_one_save_ratio=%.2f crit_assumed=false scope=final-enemy-only",
            CFG.DAMAGE_MULTI_SAVE_MIN_RATIO, CFG.DAMAGE_ONE_SAVE_MIN_RATIO, CFG.DAMAGE_PELLET_ONE_SAVE_MIN_RATIO)
        local gm = Managers.state and Managers.state.game_mode
        local ok, mode = pcall(function() return gm and gm:game_mode_name() end)
        local base_fov = math.max(0.1, tonumber(_safe_setting("enemy_fov", 1.3)) or 1.3)
        mod:info("SMARTAIM CONFIG HOTFIX80 mode=%s enemy=%s activation=%s selected_profile=%s saved_fov=%s saved_strength=%s saved_speed=%s effective_fov=%.3f effective_strength=%.3f effective_speed=%.3f spectator_legit=%s los=mandatory snap=removed autofire=%s objective=%s",
            tostring(ok and mode or "unknown"), tostring(_safe_setting("enemy_assist", true)),
            tostring(_safe_setting("activation_mode", 3)),
            tostring(mod._profiles80 and mod._profiles80:choice() or '-'),
            tostring(base_fov), tostring(_safe_setting("enemy_strength", 30)),
            tostring(_safe_setting("enemy_max_speed", 720)),
            chosen_fov, effective_strength, effective_speed,
            tostring(mod._spectator80_effective == true),
            tostring(_safe_setting("auto_fire", false)),
            tostring(_safe_setting("objective_assist", true)))
    end

    function _suspend_aim(o)
        mod._single17=nil
        mod._melee_follow98=nil;mod._melee_aim_point19=nil
        if mod._recoil73 then mod._recoil73:reset() end
        mod._ranged_point_memory25=nil;mod._ranged_point_signature25=nil
        mod._shotgun_scene18=nil
        mod._damage_cache=nil
        mod._aim_observation13=nil
        if mod._tracking_runtime_services then mod._tracking_runtime_services:reset() end
        if mod._spread57 then mod._spread57.cache=nil end
        if mod._aim_economy74 then mod._aim_economy74.cache=nil end
        mod._melee_cached_target, mod._melee_cached_key = nil, nil
        mod._melee_next_scan_t = 0
        mod._sticky_unit, mod._sticky_age = nil, 0
        mod._rear360_occlusion_hold146=nil
        mod._target = nil
        mod._target_sticky_until = 0
        mod._melee_target_status = nil
        _stop_fire_simulation()
        mod._last_final_yaw = o and o.yaw or nil
        mod._last_final_pitch = o and o.pitch or nil
    end

    function shared._manual_turn_yield103(self,unit,t,dt)
        local o=self._orientation
        local prior=mod._last_final_yaw
        local consecutive=mod._manual_turn103
        if type(prior)~='number' or type(o.yaw)~='number' then
            mod._manual_turn103=nil
            return false
        end
        local step=shared._angle_delta(prior,o.yaw)
        if math.abs(step)<.00001 then
            mod._manual_turn103=nil
        elseif consecutive and consecutive.unit==unit and t>consecutive.t
            and t-consecutive.t<=.08 and step*consecutive.arc>0 then
            consecutive.t=t
            consecutive.arc=consecutive.arc+step
        else
            consecutive={unit=unit,t=t,arc=step}
            mod._manual_turn103=consecutive
        end
        local turning=mod._manual_turn103 and math.abs(mod._manual_turn103.arc)>=math.rad(.60)
        return shared._manual_override(self,0,0,t,dt,turning) or t<(mod._release_until or 0)
    end

    local function _pause_aim_for_defense146(o,t)
        mod._single17=nil
        local began=mod._defense_pause_started146
        if not began or t<began then
            -- First preempting frame owns FIRE, but does not invalidate the
            -- camera tracking observation just because defense considered a dodge.
            mod._defense_pause_started146=t
            if mod._recoil73 then mod._recoil73:reset() end
            began=t
        end
        -- Defense always owns fire while preempting. Keep the last target and
        -- controller identity during a short verified block/dodge; the next
        -- correction still has to pass fresh native LOS and fire-readiness.
        -- A sustained preemption releases stale state ONCE, not every frame.
        if t-began>0.48 then
            if not mod._defense_pause_reset146 then
                _suspend_aim(o)
                mod._defense_pause_reset146=true
            else
                _stop_fire_simulation()
            end
            return
        end
        _stop_fire_simulation()
        mod._last_final_yaw=o and o.yaw or nil
        mod._last_final_pitch=o and o.pitch or nil
    end

    -- NEXT21: a control-clock reset invalidates targets, deadlines and owned
    -- synthetic requests together. Reuse existing lifecycle cleanup; no hook
    -- or orientation owner is added for the time service.
    function shared._aim_clock_sync_next21(t)
        local core=type(get_mod)=='function' and get_mod('SmartCombatCore') or nil
        local clock=core and core.smart_time
        local main_now=clock and clock:now('main')
        local available=type(t)=='number' and t==t and t>=0 and t<math.huge
            and (not clock or (type(main_now)=='number' and main_now==main_now
                and main_now>=0 and main_now<math.huge))
        local generation=clock and clock:generation() or 0
        local previous=mod._aim_clock_last_t_next21
        local changed=(mod._aim_clock_generation_next21~=nil
            and mod._aim_clock_generation_next21~=generation)
            or (type(previous)=='number' and type(t)=='number' and t<previous)
            or (not available and mod._aim_clock_main_available_next21~=false)
        if changed then _reset_runtime() end
        mod._aim_clock_generation_next21=generation
        mod._aim_clock_last_t_next21=available and t or nil
        mod._aim_clock_main_available_next21=available
        -- _now's legacy numeric fallback is not proof of a working main clock.
        -- Keep yielding every unavailable tick, not only the first epoch reset.
        return changed or not available
    end

    -- Aim correction runs after vanilla orientation has already consumed real mouse input.
    -- That gives manual input first ownership; our tiny correction is then applied on top.
    mod:hook_safe("DefaultPlayerOrientation", "pre_update", function(self, main_t, main_dt, input, _, rotation_constraints)
        if not mod:is_enabled() then return end
        local t = main_t or _now()
        if shared._aim_clock_sync_next21(t) then return end
        local stats = mod._stats
        stats.hook_calls = stats.hook_calls + 1
        local o = self and self._orientation
        if not mod._next_diag_t or mod._next_diag_t <= 0 then mod._next_diag_t = t + 60 end
        if t >= mod._next_diag_t then
            _log_runtime_diagnostics("session-total; cadence=60s")
            mod._next_diag_t = t + 60
        end
        mod._frame_input = input
        mod._frame_enemy_active, mod._frame_objective_active = nil, nil
        if not o then
            stats.reject_no_orientation = stats.reject_no_orientation + 1
            _suspend_aim(nil); return
        end
        -- Respect the exact input service passed by HumanGameplay, including its null
        -- service during menus/cinematics. Physical button polling must not bypass it.
        local null_ok, is_null = pcall(function() return input and input:is_null_service() end)
        local ui = Managers.ui
        local ui_ok, using_ui = pcall(function() return ui and ui:using_input() end)
        if (null_ok and is_null) or (ui_ok and using_ui) then
            stats.input_pauses = stats.input_pauses + 1
            mod._manual_turn103=nil
            mod._aim_manual_paused103=nil
            _suspend_aim(o); return
        end
        local player, unit, context_source, targeting_ext = _hook_context(self)
        if context_source then
            stats.context_sources[context_source] = (stats.context_sources[context_source] or 0) + 1
        end
        if unit == nil then
            stats.reject_no_unit = stats.reject_no_unit + 1
            _suspend_aim(o); return
        end
        -- Yield to physical selection and native equipment changes observed
        -- between fixed input callbacks, including post-ability return.
        local wield_guard=mod._wield_guard85
        if wield_guard and wield_guard:active(t,unit,_read_component(unit,'weapon_action')) then
            if not mod._aim_wield_paused18 then
                mod._aim_wield_paused18=true
                mod._rear360_resume_identity146=nil
                mod._rear360_next_scan146=0
                mod._next_scan_t=0
                mod._melee_close360_identity14624=nil
                _suspend_aim(o)
            else
                mod._last_final_yaw,mod._last_final_pitch=o.yaw,o.pitch
            end
            return
        end
        mod._aim_wield_paused18=nil
        local core=get_mod("SmartCombatCore")
        -- R20: a manual turn yields every camera writer, but it is not a
        -- melee blocker (R18). The melee lane keeps running SENSOR-ONLY in
        -- the player's new view, so the trigger still sees an enemy while the
        -- player runs up to it or turns inside a horde.
        local manual_sensor_r20,manual_ranged_r20=false,false
        if shared._manual_turn_yield103(self,unit,t,main_dt) then
            if not mod._aim_manual_paused103 then
                mod._rear360_resume_identity146=nil
                mod._melee_close360_identity14624=nil
                mod._melee_candidates_next22=nil
                _suspend_aim(o)
                mod._aim_manual_paused103=true
            else
                mod._last_final_yaw,mod._last_final_pitch=o.yaw,o.pitch
            end
            -- Ranged: the existing HOTFIX146 manual-release lane below fires
            -- on the player's own center ray without moving the camera; it
            -- was unreachable while this branch returned for every turn.
            manual_ranged_r20=_weapon_is_ranged(unit)==true
            manual_sensor_r20=true
        else
            mod._aim_manual_paused103=nil
        end
        -- Native dodge direction follows live first-person rotation. Do not
        -- rotate the path we just approved; human look input remains untouched.
        -- R11 3: the melee lane still runs SENSOR-ONLY during that dodge so the
        -- candidate snapshot (0.18 s TTL, bound to the current native action)
        -- stays fresh and the automatic combo keeps its owned hold. Every
        -- camera writer below is skipped while sensor_only_r11 is set.
        local sensor_only_r11=manual_sensor_r20
        if core and core._sd_automatic_dodge_view57 and core._sd_automatic_dodge_view57(unit) then
            mod._last_final_yaw,mod._last_final_pitch=o.yaw,o.pitch
            if not mod._aim_dodge_paused57 then _suspend_aim(o) end
            mod._aim_dodge_paused57=true
            if _weapon_is_ranged(unit) then return end
            sensor_only_r11=true
        else
            mod._aim_dodge_paused57=nil
        end
        -- Gate before rear/close melee camera writers as well as ranged aim.
        if _companion_owns_view() then
            _suspend_aim(o)
            return
        end
        local manual_primary=core and core._smart_melee_aim_source33
        local native_manual=core and core._manual_melee103
        local live
        if native_manual and native_manual.active and native_manual.unit==unit and core.smart_time
            and native_manual.epoch==(core._intent_epoch or 0)
            and native_manual.clock==core.smart_time:generation()
            and native_manual.simulation==core.smart_time:simulation_generation()
            and core._physical_rmb_held==false and type(core._physical_rmb_t)=='number'
            and t>=core._physical_rmb_t and t-core._physical_rmb_t<=.20 then
            local action=_read_component(unit,'weapon_action')
            local inventory=_read_component(unit,'inventory')
            live=inventory and inventory.wielded_slot==native_manual.slot and action
                and action.current_action_name==native_manual.name and action.start_t==native_manual.started
                and action.action_context_id==native_manual.id
        end
        local telemetry=core and core._sms and core._sms.swing_telemetry
        local sweep142=mod._melee_sweep43
        local owner142=live and native_manual or telemetry and telemetry.aim_sweep142
            and telemetry.aim_sweep142(unit,core._intent_epoch or 0,core.smart_time)
        if owner142 and sweep142 and sweep142.contact142 and not sensor_only_r11 then
            local pos,fwd=_hook_camera(self,player,unit,targeting_ext)
            sweep142:contact142(self,unit,owner142,pos,fwd,main_dt,t,rotation_constraints)
            -- This confirmed action owns this callback through recovery.
            -- Do not perform a second correction from a cached sensor.
            if live and not mod._aim_melee_paused103 then _suspend_aim(o)
            else
                _stop_fire_simulation()
                mod._last_final_yaw,mod._last_final_pitch=o.yaw,o.pitch
            end
            mod._aim_melee_paused103=true
            return
        end
        if live or manual_primary and manual_primary.unit==unit and manual_primary.manual_primary==true
            and type(manual_primary.t)=='number' and t>=manual_primary.t and t-manual_primary.t<=.20 then
            if not mod._aim_melee_paused103 then
                mod._melee_candidates_next22=nil
                mod._melee_close360_identity14624=nil
                _suspend_aim(o)
                mod._aim_melee_paused103=true
            else
                mod._last_final_yaw,mod._last_final_pitch=o.yaw,o.pitch
            end
            return
        end
        mod._aim_melee_paused103=nil
        if not mod._config_logged then
            _log_config()
            mod._config_logged = true
        end

        -- HOTFIX142: the same Core-owned Chordclaw target lease also owns
        -- orientation during native multi-stab actions. Ranged/melee aiming
        -- must not overwrite it, whatever the hook registration order.
        local claw_core142=get_mod("SmartCombatCore")
        if claw_core142 and claw_core142._sa_claw_focus then
            _suspend_aim(o)
            return
        end
        -- HOTFIX24 melee lane. Core exposes the selected/committed damaging action for LMB and trigger.
        -- SmartAiming re-evaluates a target every frame inside native action reach +2m; after a push
        -- it may switch away from the knocked-back unit instead of stabbing empty space. This lane
        -- never synthesizes LMB/RMB and physical mouse movement keeps precedence.
        -- Continue only a previously eligible point on the exact current
        -- observed native sweep, before any new rear/close/target scan.
        if mod._melee_follow98 and shared._melee_follow_through98 and not sensor_only_r11 then
            local position,forward=_hook_camera(self,player,unit,targeting_ext)
            if shared._melee_follow_through98(self,unit,position,forward,main_dt or .016,t,rotation_constraints) then
                _stop_fire_simulation()
                mod._last_final_yaw,mod._last_final_pitch=o.yaw,o.pitch
                return
            end
        end
        local rear_hint,turning
        if shared._melee_rear_counter14616 and not sensor_only_r11 then
            rear_hint,turning=shared._melee_rear_counter14616(self,player,unit,targeting_ext,input,t,main_dt,rotation_constraints)
        end
        if turning then
            _suspend_aim(o)
            return
        end
        local counter_hint = rear_hint or _melee_counter_hint(t)
        -- A selection-only hint is not an attack commitment. The existing
        -- 360 callback checks native phase and owner before moving the camera.
        local close360_attempted143=false
        local selection_only143=counter_hint and counter_hint.stage=='smart-solver'
            and counter_hint.allow_select==true and not counter_hint.unit
        if not rear_hint and (not counter_hint or selection_only143)
            and shared._melee_close360_turn14624 and not sensor_only_r11 then
            close360_attempted143=true
            if shared._melee_close360_turn14624(self,player,unit,targeting_ext,input,
                t,main_dt,rotation_constraints,counter_hint) then
            -- The subsequent native target scan occurs only AFTER the rotation.
            -- This turn cannot itself synthesize LMB or make a rear sweep legal.
                _suspend_aim(o)
                return
            end
        end
        if counter_hint then
            local melee_lane_ray_start_r3=stats.rays or 0
            stats.melee_counter_frames = (stats.melee_counter_frames or 0) + 1
            if _companion_owns_view() then
                _suspend_aim(o); return
            end
            local cam_pos, cam_fwd, camera_source = _hook_camera(self, player, unit, targeting_ext)
            if camera_source then stats.camera_sources[camera_source] = (stats.camera_sources[camera_source] or 0) + 1 end
            if not cam_pos or not cam_fwd then
                stats.reject_camera = stats.reject_camera + 1
                _suspend_aim(o); return
            end
            local wp = _weapon_action_aim_profile(unit, counter_hint.follow_action, "melee",
                counter_hint.action_settings, counter_hint.weapon_template_name)
            local melee_max_distance = math.max(0.5, tonumber(counter_hint.max_distance) or 3.7)
            local engage_distance = math.min(melee_max_distance,
                math.max(0.5, tonumber(counter_hint.engage_distance) or melee_max_distance))
            mod._ranged_point_memory25=nil;mod._ranged_point_signature25=nil
            local forced_unit
            if counter_hint.allow_select~=true then forced_unit=counter_hint.unit end
            local core24=get_mod("SmartCombatCore")
            local sensor_ws22=counter_hint.weapon_state_next22
            local reach24=core24 and core24._sms and core24._sms.reach20
            local acquire24=reach24 and reach24.acquisition_angle24 and
                reach24:acquisition_angle24(counter_hint.action_settings,counter_hint.weapon_template)
                or CFG.SMART_MELEE_ACQUIRE_DEG
            -- Acquisition covers the current source-legal frontier. A narrow
            -- Light hint must not hide a point covered by the legal Heavy.
            if reach24 and reach24.acquisition_angle24 then
                for _,edge22 in ipairs(counter_hint.legal_root_actions22 or {}) do
                    acquire24=math.max(acquire24,
                        reach24:acquisition_angle24(edge22.action,counter_hint.weapon_template))
                end
            end
            local function contact24(point)
                return shared._melee_contact24 and shared._melee_contact24(unit,point,
                    counter_hint.action_settings,counter_hint.weapon_template,cam_pos,cam_fwd)
            end
            -- v4.5.26: target selection/raycast is the expensive part. Reuse a validated melee
            -- target for ~85 ms and rescan immediately when the action/stage/forced target changes.
            -- Camera correction still runs every frame, so aim remains smooth without allocating
            -- tens of thousands of ray records per second in Meat Grinder.
            local melee_scan_key = table.concat({
                tostring(counter_hint.follow_action or "-"), tostring(counter_hint.stage or "-"),
                tostring(counter_hint.weapon_template_name or "-"), tostring(unit),
                tostring(forced_unit or "-"), tostring(math.floor(engage_distance * 10 + 0.5)),
                tostring(sensor_ws22 and sensor_ws22.template or counter_hint.weapon_template),
                tostring(sensor_ws22 and sensor_ws22.action_name),
                tostring(sensor_ws22 and sensor_ws22.action_start_t),
                tostring(sensor_ws22 and sensor_ws22.action_context_id146),
                tostring(core24 and core24._intent_epoch or 0),
                tostring(core24 and core24.smart_time and core24.smart_time:generation()),
            }, "|")
            local target = mod._melee_cached_target
            local cached_ok = mod._melee_cached_key == melee_scan_key
                and t >= (mod._melee_cached_at14615 or math.huge)
                and t < (tonumber(mod._melee_next_scan_t) or 0)
                and mod._melee_candidates_next22~=nil
                and (target == nil or _health_alive(target.unit))
            if cached_ok and target and target.point_box and shared._melee_point_next22 then
                local current_point22=shared._melee_point_next22(target)
                if current_point22 and Vector3.length(current_point22-target.point_box:unbox())>.10 then cached_ok=false end
            end
            if not cached_ok then
                local melee_scan_ray_start_r3=stats.rays or 0
                stats.melee_scans_r3=(stats.melee_scans_r3 or 0)+1
                local candidates22={}
                local committed_unit143
                local lock=core24 and core24._smart_melee_charge_lock
                local sms=core24 and core24._sms
                if lock and sensor_ws22 and sms and sms.same_owned_windup138
                    and sms.same_owned_windup138(lock,{unit=unit},sensor_ws22)==true then
                    committed_unit143=lock.target19
                end
                local options22={
                    bypass_activation = true, forced_unit = forced_unit, weapon_profile = wp, fast_melee = true, melee_contact24=contact24,
                    candidates_next22=candidates22,committed_unit143=committed_unit143,
                }
                target = wp and _evaluate_enemy(cam_pos, cam_fwd, acquire24 * RAD, engage_distance, unit, options22) or nil
                if not target and wp and engage_distance + 0.05 < melee_max_distance then
                    target = _evaluate_enemy(cam_pos, cam_fwd, acquire24 * RAD, melee_max_distance, unit, options22)
                end
                if shared._publish_melee_candidates_next22 then
                    shared._publish_melee_candidates_next22(candidates22,sensor_ws22,unit,t,
                        options22.reticle_distance_next22,options22.reticle_unit_next22)
                end
                -- Once per melee acquisition scan, sample the REAL camera ray. The
                -- selected aim candidate may be a head even when the fixed reticle points
                -- at armored torso. This measurement does not change orientation.
                local reticle_zone, reticle_checked = nil, false
                if target and target.unit then
                    local ok_ray, ray_hit, ray_unit, ray_pos, ray_zone = pcall(
                        _current_center_first_hits, cam_pos, cam_fwd, target.unit, melee_max_distance)
                    if ok_ray then
                        reticle_checked = true
                        if ray_hit or _is_blocking_shield_zone(ray_zone, target.unit) then reticle_zone = ray_zone end
                    end
                end
                mod._melee_reticle_target = target and target.unit or nil
                mod._melee_reticle_zone = reticle_zone
                mod._melee_reticle_checked = reticle_checked
                mod._melee_cached_target = target
                mod._melee_cached_key = melee_scan_key
                mod._melee_cached_at14615=t
                mod._melee_next_scan_t = t + CFG.SMART_MELEE_SCAN_INTERVAL
                stats.melee_scan_rays_r3=(stats.melee_scan_rays_r3 or 0)+(stats.rays or 0)-melee_scan_ray_start_r3
            else
                stats.melee_cache_reused_r3=(stats.melee_cache_reused_r3 or 0)+1
            end
            -- SmartMelee owns the offensive primary. Reuse the already
            -- admitted points; never let the camera keep a different winner.
            local primary22
            if sensor_ws22 and core24 and core24._sms and core24._sms.primary_target_next22 then
                primary22=core24._sms.status(t,sensor_ws22)
                target=nil
                if primary22 then
                    local snapshot22=mod._melee_candidates_next22
                    for _,candidate22 in ipairs(snapshot22 and snapshot22.items or {}) do
                        if candidate22.unit==primary22.unit then
                            target={}
                            for key,value in pairs(candidate22) do target[key]=value end
                            for key,value in pairs(primary22) do target[key]=value end
                            break
                        end
                    end
                end
            end
            if target then
                mod._target = target
                mod._target_sticky_until = t + 0.08
                mod._melee_target_status = { unit = target.unit, distance = target.distance,
                    t = mod._melee_cached_at14615,
                    action = counter_hint.follow_action, stage = counter_hint.stage, name = target.name,
                    engage_distance = engage_distance, reachable = target.distance <= engage_distance + 0.05,
                    disabler = target.disabler == true, elite = target.elite == true, special = target.special == true,
                    monster = target.monster == true, captain = target.captain == true,
                    armor_type = target.armor_type, hit_zone = target.hit_zone,
                    reticle_checked = mod._melee_reticle_checked == true and mod._melee_reticle_target == target.unit,
                    reticle_hit_zone = mod._melee_reticle_target == target.unit and mod._melee_reticle_zone or nil }
                if primary22 then mod._melee_target_status=primary22 end
                if rear_hint and core24 and core24._sms_rear_counter14616==rear_hint.rear_counter_ticket14616 then
                    core24._sms_rear_counter14616=nil
                    if mod._live_event146 then mod._live_event146('MELEE_REAR_HANDOFF14616','native_sweep_geometry',t,target.distance) end
                end
                -- Broad read-only sensor still serves the legal attack planner. Optional
                -- camera assistance keeps the independent configured cone/speed cap.
                if shared._melee_aim19 and not sensor_only_r11 then
                    local applied=shared._melee_aim19(self,target,wp,unit,cam_pos,cam_fwd,main_dt or .016,t,counter_hint,rotation_constraints)
                    -- This counter was logged but never incremented in HOTFIX32.
                    if applied then stats.melee_counter_assist_frames=(stats.melee_counter_assist_frames or 0)+1 end
                end
                stats.melee_target_sensor_frames = (stats.melee_target_sensor_frames or 0) + 1
            else
                stats.melee_empty_sensor_frames = (stats.melee_empty_sensor_frames or 0) + 1
                mod._target = nil
                mod._target_sticky_until = 0
                mod._melee_target_status = nil
                if not close360_attempted143 and not rear_hint and shared._melee_close360_turn14624
                    and not sensor_only_r11 then
                    shared._melee_close360_turn14624(self,player,unit,targeting_ext,input,
                        t,main_dt,rotation_constraints)
                end
                -- Keep the nil result cached until SMART_MELEE_SCAN_INTERVAL expires; otherwise
                -- an empty cone would trigger the expensive relation/raycast scan every hook call.
            end
            stats.melee_lane_rays_r3=(stats.melee_lane_rays_r3 or 0)+(stats.rays or 0)-melee_lane_ray_start_r3
            _stop_fire_simulation()
            mod._last_final_yaw = o.yaw
            mod._last_final_pitch = o.pitch
            return
        end

        mod._melee_target_status = nil
        mod._melee_candidates_next22 = nil
        mod._melee_cached_target = nil
        mod._melee_cached_key = nil
        mod._melee_next_scan_t = 0
        if sensor_only_r11 and not manual_ranged_r20 then return end
        if not _weapon_is_ranged(unit) then
            stats.reject_not_ranged = stats.reject_not_ranged + 1
            _suspend_aim(o); return
        end
        mod._melee_close360_identity14624 = nil
        stats.ranged_frames = stats.ranged_frames + 1
        -- Use the single Core-owned ActionSweep lifecycle to avoid a transient
        -- camera tug-of-war on the melee-to-ranged handoff. Unknown state => legacy.
        local core = get_mod("SmartCombatCore")
        local lifecycle = core and (core.smart_api and core.smart_api:lifecycle())
        if lifecycle and lifecycle:defer_optional(t, unit, "SmartAiming", false) then
            stats.action_handoff_waits = (stats.action_handoff_waits or 0) + 1
            _suspend_aim(o); return
        end
        if core and core.physical_sprint17 and core.physical_sprint17(unit,t) then
            _suspend_aim(o)
            return
        end
        if _smartdefense_busy(t) then
            stats.sd_pauses = stats.sd_pauses + 1
            if mod._live_event146 then mod._live_event146('DEFENSE_PREEMPT','native_owner',t) end
            _pause_aim_for_defense146(o,t); return
        end
        mod._defense_pause_started146=nil
        mod._defense_pause_reset146=nil
        if _companion_owns_view() then
            stats.companion_pauses = stats.companion_pauses + 1
            _suspend_aim(o); return
        end
        -- Revoke on manual fire or new secondary input. Sustained native
        -- ADS still has to revalidate the rear threat and ray on every use.
        if mod._target and mod._target.rear360==true
            and shared._input_service and shared._input_bool then
            local service=shared._input_service()
            local alt=_read_component(unit,'alternate_fire')
            if service and (shared._input_bool(service,'action_one_hold')
                or shared._input_bool(service,'action_one_pressed')
                or shared._input_bool(service,'action_two_hold') and not (alt and alt.is_active==true)
                or shared._input_bool(service,'action_two_pressed')) then
                mod._target=nil
                mod._rear360_resume_identity146=nil
                mod._rear360_occlusion_hold146=nil
                mod._target_sticky_until=0
                mod._next_scan_t=0
                if mod._live_event146 then
                    mod._live_event146('REAR360_ABORTED','physical_input',t)
                end
            end
        end
        -- HOTFIX146 MANUAL AIM: release is a CAMERA steering lease only.
        -- A physical mouse movement is not a physical LMB/shot request.
        -- The trigger is evaluated against a fresh native center ray below.
        local manual_camera_release146=t < (mod._release_until or 0)
        if manual_camera_release146 then
            stats.cooldown_frames = stats.cooldown_frames + 1
        mod._single17=nil
        elseif mod._manual_fire_release_lane146 then
            mod._manual_fire_release_lane146=nil
            mod._next_scan_t=0
        end
        -- HOTFIX14: do not acquire, scan or pull toward a target during a
        -- standard reload or with an empty clip. Shotgun shell reload is the
        -- ONLY reload exception: native shoot_pressed must be legal *now*.
        local ready,gate_reason=_fire_ready(unit)
        local gate_stats=stats.fire_gate
        if gate_reason and gate_reason~='shotgun_interrupt_ready' then
            gate_stats[gate_reason]=(gate_stats[gate_reason] or 0)+1
        end
        if not ready then
            _suspend_aim(o)
            mod._next_scan_t=0 -- rescan immediately on the first legal frame
            return
        end
        if gate_reason=='shotgun_interrupt_ready' then
            gate_stats.shotgun_interrupt_ready=(gate_stats.shotgun_interrupt_ready or 0)+1
        end
        local trigger_active19=shared._trigger_activation_ok19()
        local enemy_active = _safe_setting("enemy_assist", true) and _activation_ok(false)
        -- Separate consent for close-range rear rescue. ADS/LMB activation is
        -- not required for this explicitly enabled Rage/Semi Rage option, but
        -- the exact roster/focus/manual/Legit gate is mandatory each frame.
        -- Do not use this permission to assist NORMAL front targets.
        local rear_active146, rear_denial146 = false, nil
        if _safe_setting('enemy_assist',true) and mod._rear360_permission146 then
            rear_active146,rear_denial146=mod._rear360_permission146(t)
            rear_active146=rear_active146==true
        end
        if rear_active146 and mod._rear_allowed_previous14609==false then
            mod._rear360_next_scan146=0
            mod._next_scan_t=0
        end
        mod._rear_allowed_previous14609=rear_active146
        if not rear_active146 then
            if rear_denial146=='not-rage' and mod._target and mod._target.rear360
                and mod._target.unit and mod._target.template_name then
                mod._rear360_resume_identity146={unit=mod._target.unit,
                    target=mod._target,weapon=mod._target.template_name,
                    since=t,expires=t+0.14,reason='profile_restore'}
            elseif rear_denial146~='not-rage' then
                -- Focus/manual/trust/spectator refusal revokes even inert leases.
                mod._rear360_resume_identity146=nil
            end
        end
        local objective_active = (_safe_setting('objective_assist',true)
            or _safe_setting('dt88_enabled',true)) and _activation_ok(true)
        local growth_active = mod._growth15 and mod._growth15:enabled() and (_activation_ok(false) or trigger_active19)
            and (_safe_setting("enemy_assist",true) or _safe_setting("auto_fire",false))
        if not enemy_active and not trigger_active19 and not objective_active and not growth_active
            and not rear_active146 then
            _suspend_aim(o)
            mod._next_scan_t = 0
            return
        end
        local cam_pos, cam_fwd, camera_source = _hook_camera(self, player, unit, targeting_ext)
        if camera_source then
            stats.camera_sources[camera_source] = (stats.camera_sources[camera_source] or 0) + 1
        end
        if not cam_pos or not cam_fwd then
            stats.reject_camera = stats.reject_camera + 1
            _suspend_aim(o); return
        end
        if manual_camera_release146 then
            -- Never move the camera, reacquire a rear lock or reuse an old aim
            -- candidate during a manual takeover.  ResponsiveTrigger owns
            -- its own fresh fixed-step center ray and must not be duplicated.
            -- Legacy needs a verified target for its existing fire ticket.
            if not mod._manual_fire_release_lane146 then
                mod._manual_fire_release_lane146=true
                if mod._recoil73 then mod._recoil73:reset() end
                mod._target=nil
                mod._next_scan_t=0
                _stop_fire_simulation()
            end
            local direct,reason
            local profile=trigger_active19 and _weapon_aim_profile(unit)
            local controller=profile and mod._trigger64_mode(unit,false,profile) or 'off'
            if trigger_active19 and controller=='legacy' then
                if t >= (mod._next_scan_t or 0) then
                    direct,reason=shared._direct_trigger_candidate19(unit,cam_pos,cam_fwd,'manual_release',profile)
                    mod._target=direct
                    mod._next_scan_t=t+0.025
                else
                    direct=mod._target
                    reason=direct and 'cached_until_fresh_fire_alignment' or 'no_current_center_ray'
                end
                if direct then
                    -- _maybe_auto_fire/_inject_fire still verify current LOS,
                    -- admission, cooldown, ammo, physical input and defense.
                    _maybe_auto_fire(direct,cam_pos,cam_fwd,t,unit,profile)
                else
                    _stop_fire_simulation()
                end
            else
                mod._target=nil
                _stop_fire_simulation()
                reason=not trigger_active19 and 'trigger_activation_inactive'
                    or controller=='responsive' and 'fixed_step_responsive_owner'
                    or 'no_verified_router'
            end
            if mod._manual_fire_trace146 then
                mod._manual_fire_trace146('MANUAL_CENTER_RAY',reason,unit,direct,t)
            end
            mod._last_final_yaw=o.yaw
            mod._last_final_pitch=o.pitch
            return
        end
        local target
        if t >= (mod._next_scan_t or 0) then
            local owner=get_mod('SmartCombatCore')
            local shared_api=owner and owner.smart_api
            -- Base scan cost unchanged. A modest 25ms cadence is requested only
            -- when automatic enemy fire is active; Core still owns FPS throttling.
            local requested_interval=trigger_active19 and 0.025 or CFG.SCAN_INTERVAL
            local scan_interval=shared_api and shared_api:aim_scan_interval(
                requested_interval,mod._target and mod._target.disabler==true)
                or requested_interval
            mod._next_scan_t = t + scan_interval
            stats.scans = stats.scans + 1
            if _is_training_mode() then stats.training_scans = stats.training_scans + 1 end
            -- A stale lock must pass fresh LOS/activation before stickiness can retain it.
            -- HOTFIX25 keeps a bounded choice-only record separately. A failed
            -- refresh still clears the live lock; it never authorizes a shot.
            target = _choose_candidate(cam_pos, cam_fwd, t, unit)
            local c=get_mod('SmartCombatCore')
            if c and c.smart_api and target and not target.objective then
                c.smart_api:publish('SmartAiming','target',{
                    source='ranged',zone=tostring(target.hit_zone or 'unknown'),
                    distance=tonumber(target.distance),
                    armor=tostring(target.armor_type or 'unknown'),
                    reason=tostring(target.choice_reason or 'native_candidate'),
                    visible=not target.tracking_only146 or nil},.35,t)
            end
        else
            stats.scan_throttled = stats.scan_throttled + 1
            target = _refresh_locked_candidate(cam_pos, cam_fwd, mod._target)
            mod._target = target
            if shared._remember_ranged_point25 then shared._remember_ranged_point25(target,t) end
            if not target then mod._next_scan_t=0 end
        end
        -- No-target frames are throttled too; the old 'or not target' rescanned the
        -- complete enemy list every render frame during a LOS failure.
        if trigger_active19 and not enemy_active and not (target and (target.objective or target.rear360))
            and not (mod._growth15 and mod._growth15.state.group) then
            target=shared._direct_trigger_candidate19(unit,cam_pos,cam_fwd)
            mod._target=target
        end
        -- HOTFIX62: a second gate protects cached/direct candidates and any
        -- previously acquired target. Main candidate ranking uses the same
        -- native economics BEFORE choosing a final target.
        if target and not target.objective and not target.corruptor
            and _safe_setting('smart_native_weapon_profiles62',true)
            and mod._weaponprofiles62 then
            local wp=shared._weapon_aim_profile(unit)
            if wp and wp.mode then
                local hp=shared._current_health and shared._current_health(target.unit)
                local ok,admit,reason
                if shared._weapon_admission63 then
                    ok=true
                    admit,reason=shared._weapon_admission63(unit,wp,target,'sticky')
                else
                    ok,admit,reason=pcall(mod._weaponprofiles62.aim,mod._weaponprofiles62,{
                        weapon=wp,target=target,health=hp,now=t,armor=target.armor_type,
                        shotgun_enabled=_safe_setting('smart_shotgun_value61',true)})
                end
                if ok and admit==false then
                    mod._target=nil;mod._target_sticky_until=0
                    target=nil
                    mod._next_scan_t=math.min(mod._next_scan_t or t+.04,t+.075)
                elseif not ok and not mod._weaponprofiles62_error then
                    mod._weaponprofiles62_error=true
                    mod:warning('SMARTWEAPON62 safe fallback on aim: %s',tostring(admit))
                end
            end
        end
        -- Legacy HOTFIX61 policy remains available if the new native adapter
        -- is manually disabled. Do not apply two independent shotgun vetoes.
        if target and not target.objective and not target.corruptor
            and not _safe_setting('smart_native_weapon_profiles62',true)
            and _safe_setting('smart_shotgun_value61',true) and mod._shotgun61 then
            -- A technically reachable enemy may still be a terrible shotgun
            -- target. Never steer the user's camera toward such a target while
            -- current HIP/ADS pellet density and falloff predict low value.
            local wp=shared._weapon_aim_profile(unit)
            if wp and wp.mode and wp.mode.family=='pellets' then
                local hp=shared._current_health and shared._current_health(target.unit)
                local ok,good,why=pcall(mod._shotgun61.aim,mod._shotgun61,{
                    weapon=wp,target=target,health=hp,now=t,
                    armor=target.armor_type,
                })
                if ok and good==false then
                    mod._target=nil
                    mod._target_sticky_until=0
                    target=nil
                    mod._next_scan_t=math.min(mod._next_scan_t or t+.04,t+.075)
                elseif not ok and not mod._shotgun61_error then
                    mod._shotgun61_error=true
                    mod:warning('SMARTSHOTGUN61 aim policy fallback: %s',tostring(good))
                end
            end
        end
        local lock17=mod._single17
        if target and enemy_active and trigger_active19 and not target.tracking_only146
            and not target.objective and not target.smart_melee and not target.rear360
            and not (core and core._physical_lmb_held) then
            local wp=shared._weapon_aim_profile(unit)
            if wp and wp.mode and wp.mode.cadence=="single" and not wp.mode.charged
                and wp.template_name==target.template_name then
                local key=mod._zone_policy19.point_key25(target)
                if not lock17 or lock17.unit~=target.unit or lock17.key~=key or lock17.mode~=wp.mode_key then
                    mod._single17={unit=target.unit,player=unit,template=wp.template_name,mode=wp.mode_key,
                        key=key,epoch=mod._targeting_context_epoch18,at=t}
                    stats.single_locks17=(stats.single_locks17 or 0)+1
                end
            else mod._single17=nil end
        else mod._single17=nil end
        if target then
            -- The orientation object is not a PlayerUnit: pass the native unit
            -- already validated by this action hook to recoil read-only sensors.
            mod._recoil73_unit=unit
            if (target.objective and not target.corruptor and objective_active)
                or ((not target.objective or target.corruptor) and
                    (enemy_active or (rear_active146 and target.rear360 == true))) then
                -- Selection or refresh verified this close point above, with
                -- this callback's camera pose. The trigger still tests its own
                -- current center ray and legal native action.
                _apply_aim(self,target,main_dt or .016,t,cam_pos,cam_fwd,target.rear360==true)
            end
            -- A rear-only permission is NOT a general trigger activation.
            -- On the rear lane no shot may be requested until the current
            -- center-ray / native hit zone has actually been verified.
            local shooting_allowed146 = enemy_active or trigger_active19
                or (target.objective and objective_active)
                or (rear_active146 and target.rear360 == true)
            if shooting_allowed146 and (not target.rear360 or target.aim_satisfied == true) then
                _maybe_auto_fire(target, cam_pos, cam_fwd, t, unit)
            else
                _stop_fire_simulation()
            end
        else
            _stop_fire_simulation()
        end
        mod._last_final_yaw = o.yaw
        mod._last_final_pitch = o.pitch
    end)

    mod:hook_safe("HumanInputHandler", "_parse_input", _inject_fire)
    mod._fire_cycle.install(mod,{now=_now,note=_fire_note,context=_direct_local_context})

    -- Read-only cooperation surface for SmartDefense shotgun-special policy.
    -- It exposes only the already selected live enemy; SmartDefense cannot make SmartAiming
    -- acquire/snap/fire through this API.
    local function positive137(n)
        return type(n)=='number' and n==n and n>0 and n<math.huge
    end
    local function special_burn_tick(target,breed,ctx,ws,shell,impact,coverage)
        if impact.buff_to_add~='flamer_assault' or not positive137(coverage)
            or not positive137(impact.stacks_per_pellet) or not positive137(impact.max_stack_per_attack)
            or not positive137(impact.max_stacks) then return end
        local extension=ScriptUnit.has_extension(target.unit,'buff_system')
        if not extension or type(extension.current_stacks)~='function'
            or extension:current_stacks(impact.buff_to_add)~=0 then return end
        local armor=_armor_type(target.unit,breed,nil,'buff')
        local minimum=shell.min_num_hits and shell.min_num_hits[armor]
        if not positive137(minimum) then return end
        -- The native pellet floor applies after contact. Count one estimated
        -- tick at the first possible stack removal, excluding existing burns.
        local stacks=math.min(impact.max_stacks,impact.max_stack_per_attack,
            math.floor(minimum*impact.stacks_per_pellet+.5))
        if stacks<2 then return end
        local profiles=require('scripts/settings/damage/damage_profile_templates')
        if not profiles.burning then return end
        local fraction=(stacks-1)/31
        local power=fraction*fraction*(3-2*fraction)*500
        local damage=_estimate_noncrit_damage(ctx.unit,target.unit,breed,
            {hit_zone='torso',native_nil_zone28=true,armor_type=armor,damage_profile=profiles.burning},
            {template_name=ws.template_name,attack_type='buff',damage_action={power_level=power,damage_type='burning'}})
        if positive137(damage) then return damage,.8 end
    end
    local function cleaving_value18(target,ctx,ws,profile,action,effective,normal_shell,shell,now)
        local scene=mod._shotgun_scene18
        local impact=shell.damage.impact
        if impact.damage_profile.name~='shotgun_cleaving_special' or not scene or scene.player~=ctx.unit
            or scene.template~=ws.template or scene.context~=ws.action_context_id146
            or scene.start~=ws.action_start_t or scene.epoch~=profile.owner_epoch18
            or scene.mode~=profile.mode_key or scene.configuration~=profile.mode.configuration_index146
            or now<scene.at or now-scene.at>.10 then return nil end
        local normal_impact=normal_shell.damage and normal_shell.damage.impact
        if not normal_impact or type(normal_impact.damage_profile)~='table' or #normal_impact~=0 then return nil end
        local aoe=mod._aoe116
        local base={template_name=ws.template_name,attack_type='ranged',damage_action=action,
            mode={family='pellets',shotshell=normal_shell}}
        local alternative={template_name=ws.template_name,attack_type='ranged',damage_action=effective,
            mode={family='pellets',shotshell=shell}}
        local base_geometry,alt_geometry=aoe.profile(base),aoe.profile(alternative)
        if not base_geometry or not alt_geometry then return nil end
        local normal_items,special_items={},{}
        local function add(entry)
            local hp=_current_health(entry.unit)
            if not positive137(hp) then return end
            local breed=_breed(entry.unit)
            if not breed then return end
            local condition={hit_zone=entry.hit_zone,armor_type=entry.armor_type,distance=entry.distance,
                power_scale=1,damage_profile=normal_impact.damage_profile}
            local normal=_estimate_noncrit_damage(ctx.unit,entry.unit,breed,condition,base)
            condition.damage_profile=impact.damage_profile
            local special=_estimate_noncrit_damage(ctx.unit,entry.unit,breed,condition,alternative)
            if not positive137(normal) or not positive137(special) then return end
            local a={unit=entry.unit,position=entry.position,health=hp,damage_estimate=normal,
                armor_type=entry.armor_type,breed_armor_type=_armor_type(entry.unit,breed,nil),
                elite=entry.elite,special=entry.special,
                monster=entry.monster,crusher=entry.crusher}
            local b={};for key,value in pairs(a) do b[key]=value end
            b.damage_estimate=special
            normal_items[#normal_items+1]=a
            special_items[#special_items+1]=b
        end
        if scene.items[1].unit~=target.unit then return nil end
        add(scene.items[1])
        if #normal_items~=1 then return nil end
        for i=2,#scene.items do add(scene.items[i]) end
        if #normal_items<2 then return nil end
        local origin=_hook_camera(nil,mod._cached_player,ctx.unit)
        if not origin then return nil end
        local _,_,_,base_effect=aoe.choose(normal_items,target.unit,origin,base_geometry,true)
        local _,_,covered,alt_effect=aoe.choose(special_items,target.unit,origin,alt_geometry,true)
        if not base_effect or not alt_effect or covered<2 or alt_effect.known_damage_targets<2 then return nil end
        return base_effect.expected_damage_proxy,alt_effect.expected_damage_proxy
    end
    -- DEV26: compare persistent chemical modes without treating a mode as a shell.
    -- Only a current selected collision and observed exact toxin count are usable.
    -- The unselected configuration is a conditional comparison, never a fire permit.
    local function chemical_value30(target,breed,ctx,ws,loader,now,stop)
        if stop() or not ctx or not ws or ws.slot~='slot_secondary' or not ws.slot_component
            or type(ws.slot_component.special_active)~='boolean' or ws.reload_protected19
            or not positive137(target.native_damage22) or not positive137(target.distance)
            or type(target.native_damage_at22)~='number' or now<target.native_damage_at22
            or now-target.native_damage_at22>.12 or not target.point_box then return nil end
        local profile=_weapon_aim_profile(ctx.unit)
        local native=profile and profile.chemical_context29
        if not native or native.template~=ws.template or native.slot~=ws.slot_component
            or native.context~=ws.action_context_id146 or native.start~=ws.action_start_t
            or profile.special_active~=ws.slot_component.special_active then return nil end
        local action=profile.native_collision_settings28
        local _,chem=mod._fire_cycle.effective_action(action,profile.special_active,native)
        if not chem or chem.transition~=loader or chem.selected_configuration~=profile.native_collision_config28
            or chem.selected_special~=ws.slot_component.special_active or not profile.resources
            or action.ammunition_usage~=1 or chem.normal_configuration.ammo_pool_index~=chem.special_configuration.ammo_pool_index
            or not positive137(profile.resources.magazine) then return nil end
        local hp=_current_health(target.unit)
        if not positive137(hp) or hp~=target.target_health or stop() then return nil end
        local origin=_hook_camera(nil,mod._cached_player,ctx.unit)
        local point=target.point_box:unbox()
        local forecast=origin and point and shared._native_contact_forecast29(origin,point,ctx.unit,profile,target.unit,target.hit_zone,stop)
        local row=forecast and forecast.rows and forecast.rows[1]
        if not row or row.unit~=target.unit or row.configuration~=chem.selected_configuration
            or row.index~=1 or row.zone~=target.hit_zone or row.armor_stop~=false
            or not positive137(row.damage) or stop() then return nil end
        local normal,alternate=chem.normal_configuration,chem.special_configuration
        local ns,as=normal.hit_scan_template,alternate.hit_scan_template
        local ni,ai=ns.damage.impact,as.damage.impact
        -- Only shared direct scan fields can carry the same first-contact comparison.
        -- No alternate penetration, later contact, splash or proc is asserted.
        if ns.range~=as.range or ns.collision_tests~=as.collision_tests
            or ns.power_level~=as.power_level or ni.damage_profile~=ai.damage_profile
            or normal.damage_type~=alternate.damage_type or normal.use_charge~=alternate.use_charge then return nil end
        local snap=mod._fire_cycle.native_dot_snapshot146(target.unit,ctx.unit,nil,
            chem.toxin_profile,chem.native_toxin_profile)
        local stacks=snap and snap.native_buff_name==chem.toxin_buff and snap.stacks
        if stacks==nil then
            -- Native current_stacks is known empty only with the actual
            -- stacking registry and no live exact/ambiguous toxin instance.
            local ext=ScriptUnit.has_extension(target.unit,'buff_system')
            local buffs=ext and ext._buffs
            if not ext or ext.__class_name~='MinionBuffExtension' or type(buffs)~='table' or #buffs>32
                or type(ext._stacking_buffs)~='table' or ext._stacking_buffs[chem.toxin_buff]~=nil
                or type(ext.current_stacks)~='function' or ext:current_stacks(chem.toxin_buff)~=0 then return nil end
            for i=1,#buffs do
                local b=buffs[i];local t=b and b._template
                if not t or t.name==chem.toxin_buff
                    or (chem.toxin_profile=='toxin_variant_3' and (t.name=='exploding_toxin_interval_buff'
                        or t.name=='expedition_nurgle_flies_dot' or t.name=='spillway_wizard_warp_lightning_dot')) then return nil end
            end
            stacks=0
        end
        if type(stacks)~='number' or stacks<0 or stacks>chem.toxin_cap or stacks%1~=0 or stop() then return nil end
        local weapon=ScriptUnit.has_extension(ctx.unit,'weapon_system')
        local handler=weapon and rawget(weapon,'_action_handler')
        if not handler or type(handler._calculate_time_scale)~='function'
            or type(handler._action_kind_total_time_funcs)~='table'
            or handler._action_kind_total_time_funcs[loader.kind] then return nil end
        local scale=handler:_calculate_time_scale(loader)
        local fire_scale=handler:_calculate_time_scale(action)
        local chain=mod._fire_cycle.self_chain_time146(action,native.action_name,true)
        if not positive137(scale) or not positive137(fire_scale) or not positive137(chain) then return nil end
        local interval=chain/fire_scale
        local transition_time=loader.total_time/scale
        local armor=Armor.armor_type(target.unit,breed,nil,'buff')
        if not armor or not positive137(chem.toxin_interval) then return nil end
        local function tick(count)
            local c={hit_zone='torso',native_nil_zone28=true,armor_type=armor,distance=0,
                damage_profile=chem.native_toxin_profile}
            local a={damage_type='toxin',power_level=count/chem.toxin_cap*500}
            return _estimate_noncrit_damage(ctx.unit,target.unit,breed,c,{damage_action=a,attack_type='buff'})
        end
        local extra=row.weakspot and chem.weakspot_extra or 0
        local nc=math.min(chem.toxin_cap,stacks+chem.normal_stacks+extra)
        local ac=math.min(chem.toxin_cap,stacks+chem.special_stacks+extra)
        local nt,at=tick(nc),tick(ac)
        if not positive137(nt) or not positive137(at) or stop() then return nil end
        -- Both routes pay the same native round. The extra toxin is conditional
        -- on a successful new native hit. Discount any advantage by full toggle
        -- time and one native interval; do not assume guaranteed crit/application.
        local nd=math.min(hp,row.damage+nt)
        local ad=math.min(hp,row.damage+at)
        -- Explicit bounded opportunity, not a confirmed explosion or damage.
        -- The alternate native stop and kill templates are identical here;
        -- a noncritical predicted surviving first contact is the only supported
        -- direct close-effect opportunity. Never assume a downstream hit.
        local hitmass=ai.hitmass_consumed_explosion
        local explosion=hitmass and hitmass.stop_explosion_template
        local opportunity='UNKNOWN';local close_damage
        if row.hitmass_stop==true and row.arming_met==true and row.damage<hp
            and explosion and explosion==hitmass.kill_explosion_template
            and hitmass.explosion_position_offset_along_attack_direction==nil
            and positive137(explosion.close_radius) and positive137(explosion.static_power_level)
            and type(explosion.close_damage_profile)=='table' and type(explosion.close_damage_type)=='string' then
            local root=shared._unit_pos(target.unit)
            local center=Vector3(row.x,row.y,row.z)
            -- Only a current visible target with root in the native minimum
            -- close radius supplies a conditional close opportunity. No extra
            -- target, radius expansion, server result or per-target receipt.
            local radius=explosion.min_close_radius
            if root and positive137(radius) and Vector3.distance(root,center)<=radius then
                local exarmor=Armor.armor_type(target.unit,breed,nil,'explosion')
                local c={hit_zone='torso',native_nil_zone28=true,armor_type=exarmor,
                    distance=0,damage_profile=explosion.close_damage_profile}
                local a={power_level=explosion.static_power_level,damage_type=explosion.close_damage_type}
                close_damage=_estimate_noncrit_damage(ctx.unit,target.unit,breed,c,{damage_action=a,attack_type='explosion'})
                if positive137(close_damage) then opportunity='CONDITIONAL_FIRST_CONTACT_CLOSE_EFFECT' end
            end
        end
        -- Price the extra effect at a conservative fraction of its native
        -- conditional estimate. This is a decision weight, not damage or odds.
        local credited=positive137(close_damage) and math.min(hp-row.damage,close_damage)*.5 or 0
        -- OFFLINE45: prospective death effects are a separate neighbor value.
        -- The native on-hit proc applies the primer only to a surviving target;
        -- a direct lethal hit, or an already marked target, supplies no new
        -- primer value. A noncritical direct hit plus one predicted toxin tick
        -- must be sufficient on the same first contact. No death is asserted.
        local death_opportunity=chem.alternate_death_buff and 'UNKNOWN_CONDITIONAL' or 'NO_NATIVE_DEATH_PROC'
        local death_neighbors,death_value,death_kind,death_recipient
        if chem.alternate_primer and row.damage<hp and row.damage+at>=hp
            and target.hit_zone~='shield' and not stop() then
            local function empty_native_buff(unit,names)
                local ext=ScriptUnit.has_extension(unit,'buff_system')
                local list=ext and ext._buffs
                if not ext or ext.__class_name~='MinionBuffExtension' or type(list)~='table' or #list>32
                    or type(ext._stacking_buffs)~='table' or type(ext.current_stacks)~='function' then return false end
                for name in pairs(names) do
                    if ext._stacking_buffs[name]~=nil or ext:current_stacks(name)~=0 then return false end
                end
                for i=1,#list do
                    local b=list[i];local t=b and b._template
                    if not t or names[t.name] then return false end
                end
                return true
            end
            local function conditional_primer45()
                if not empty_native_buff(target.unit,{toxin_death_explosion=true,toxin_death_explosion_gas=true,
                    toxin_death_explosion_stun=true}) then return nil end
                local registry=require('scripts/settings/damage/explosion_templates')
                local buffs=require('scripts/settings/buff/buff_templates')
                local Explosion=require('scripts/utilities/attack/explosion')
                local primer=registry[chem.alternate_primer]
                local death=buffs[chem.alternate_death_buff]
                local mk=ws.template.name
                local m1=mk=='needlepistol_p1_m1' and chem.alternate_primer=='primer_explosion'
                    and chem.alternate_death_buff=='toxin_death_explosion'
                local m2=mk=='needlepistol_p1_m2' and chem.alternate_primer=='primer_gas'
                    and chem.alternate_death_buff=='toxin_death_explosion_gas'
                if not (m1 or m2) or not primer or not death or death.explosion_template~=primer
                    or death.duration~=12 or death.predicted~=false
                    or primer.collision_filter~='filter_player_character_explosion' or primer.target_validation_func then return nil end
                local owner_buff=ScriptUnit.has_extension(ctx.unit,'buff_system')
                local owner_breed=_breed(ctx.unit)
                local root=shared._unit_pos(target.unit)
                local world=shared._physics_world()
                if not root or not world or not owner_buff or type(owner_buff.stat_buffs)~='function'
                    or not owner_breed or stop() then return nil end
                local stats=owner_buff:stat_buffs()
                if type(stats)~='table' then return nil end
                local lerp=Explosion.lerp_values(ctx.unit,primer.name)
                local radius,close_radius=Explosion.radii(primer,1,lerp,'explosion',stats,owner_breed)
                if not positive137(radius) or radius>6 or stop() then return nil end
                local center=root+Vector3.up()*.75
                local units,complete=shared._nearby_enemy_units146(ctx.unit,radius,center,true,stop)
                if complete~=true or type(units)~='table' or #units>12 then return nil end
                local core=get_mod('SmartCombatCore');local policy=core and core.daemonhost_policy
                local neighbors=0
                -- Check all admitted nearby enemies for the existing dormant
                -- Daemonhost safeguard before pricing any neighbor benefit.
                for _,unit in ipairs(units) do
                    if stop() then return nil end
                    if unit~=target.unit and _health_alive(unit) then
                        local b=_breed(unit)
                        if not b or (b.tags and b.tags.witch and not (policy and policy.offensive_tier(unit)==1)) then return nil end
                        neighbors=neighbors+1
                    end
                end
                local best,best_kind,best_unit
                local estimates=0
                for _,unit in ipairs(units) do
                    if stop() then return nil end
                    if unit~=target.unit and _health_alive(unit) and estimates<3 then
                        local b=_breed(unit);local uh=_current_health(unit)
                        local names=HitZone.get_actor_names(unit,HitZone.hit_zone_names.center_mass)
                        local actor=names and names[1] and Unit.actor(unit,names[1])
                        local hit=actor and Unit.world_position(unit,Actor.node(actor))
                        local actor_pos=actor and Actor.position(actor)
                        if b and positive137(uh) and hit and actor_pos and Vector3.distance(center,actor_pos)<radius then
                            local offset=hit-center
                            local distance=Vector3.length(offset)
                            -- Native cover ray direction and filter. Treat any
                            -- cover as unknown, even damageable cover. Do not
                            -- expand radius using speculative breed overlap.
                            if positive137(distance) and distance<radius then
                                local blocked=distance>.001 and PhysicsWorld.raycast(world,hit,-offset/distance,
                                    .95*distance,'closest','types','statics','collision_filter','filter_explosion_cover')
                                if not blocked and not stop() then
                                    local value,kind
                                    if m1 and positive137(close_radius) and distance<close_radius
                                        and primer.static_power_level==500 and type(primer.close_damage_profile)=='table'
                                        and primer.close_damage_type=='grenade_frag' then
                                        local zone=HitZone.get(unit,actor);zone=zone and zone.name
                                        local armor=zone and Armor.armor_type(unit,b,zone,'explosion')
                                        if armor then
                                            estimates=estimates+1
                                            value=_estimate_noncrit_damage(ctx.unit,unit,b,{hit_zone=zone,armor_type=armor,
                                                distance=0,damage_profile=primer.close_damage_profile},
                                                {damage_action={power_level=primer.static_power_level,damage_type=primer.close_damage_type},attack_type='explosion'})
                                            kind='M1_CONDITIONAL_NATIVE_CLOSE_EXPLOSION'
                                        end
                                    elseif m2 and primer.static_power_level==600 and type(primer.on_hit_buff_template_name)=='table'
                                        and #primer.on_hit_buff_template_name==1 and primer.on_hit_buff_template_name[1]==chem.toxin_buff
                                        and chem.toxin_buff=='neurotoxin_interval_buff3' and chem.toxin_cap==30
                                        and not primer.on_hit_buff_num_stacks_per_template
                                        and empty_native_buff(unit,{neurotoxin_interval_buff3=true,exploding_toxin_interval_buff=true,
                                            expedition_nurgle_flies_dot=true,spillway_wizard_warp_lightning_dot=true}) then
                                        -- Native primer_gas has zero direct attack distribution;
                                        -- WeaponSystem adds exactly one default toxin stack on hit.
                                        -- Price a single possible tick on a known empty recipient.
                                        local armor=Armor.armor_type(unit,b,nil,'buff')
                                        if armor then
                                            estimates=estimates+1
                                            value=_estimate_noncrit_damage(ctx.unit,unit,b,{hit_zone='torso',native_nil_zone28=true,
                                                armor_type=armor,distance=0,damage_profile=chem.native_toxin_profile},
                                                {damage_action={power_level=500/chem.toxin_cap,damage_type='toxin'},attack_type='buff'})
                                            kind='M2_CONDITIONAL_NATIVE_ONE_STACK_TICK'
                                        end
                                    end
                                    if positive137(value) and (not best or math.min(value,uh)>best) then
                                        best,best_kind,best_unit=math.min(value,uh),kind,unit
                                    end
                                end
                            end
                        end
                    end
                end
                if stop() or shared._physics_world()~=world then return nil end
                return best,best_kind,best_unit,neighbors
            end
            -- Local, read-only optional forecast. A missing native query is
            -- unknown, not an observed death, hit, stack or backend receipt.
            local ok,value,kind,recipient,count=pcall(conditional_primer45)
            if ok then
                death_neighbors=count
                if positive137(value) and recipient then
                    death_value,death_kind,death_recipient=value,kind,recipient
                    death_opportunity='QUALIFIED_CONDITIONAL_NEIGHBOR_ESTIMATE'
                end
            end
        end
        -- At most ONE distinct neighbor, discounted twice relative to the
        -- existing close opportunity: a new surviving hit, death and effect
        -- are all prospective. .25 is decision weight, not native probability.
        local death_credit=positive137(death_value) and death_value*.25 or 0
        local shots=math.min(4,profile.resources.magazine,math.max(1,math.ceil(hp/row.damage)))
        -- One conditional toxin tick and at most one close effect, not a
        -- multiplication of the observed stack count for each projected shot.
        local normal_total=math.min(hp,row.damage*shots+nt)
        local alternate_total=math.min(hp,row.damage*shots+at+credited)+death_credit
        local current=chem.selected_special and alternate_total or normal_total
        local proposed=chem.selected_special and normal_total or alternate_total
        local current_value=current/(interval*shots+chem.toxin_interval)
        local proposed_value=proposed/(interval*shots+chem.toxin_interval+transition_time)
        local gain=proposed_value-current_value
        -- Reversion is restricted to no death-proc and no first-contact
        -- hitmass trigger. A missing downstream/exit witness is UNKNOWN.
        local effect_unknown=chem.alternate_death_buff~=nil or row.hitmass_stop~=false
            or forecast.only_primary_collision30~=true or #forecast.rows~=1 or forecast.exit_status~='NOT_ENCOUNTERED'
            or (forecast.effect_geometry and #forecast.effect_geometry>0)
        local conditional_death_veto=chem.alternate_death_buff~=nil
            and (death_neighbors==nil or death_neighbors>0 or death_opportunity~='NO_NATIVE_DEATH_PROC')
        local change=gain>0 and (not chem.selected_special and (opportunity=='CONDITIONAL_FIRST_CONTACT_CLOSE_EFFECT' or death_credit>0)
            or chem.selected_special and not effect_unknown and not conditional_death_veto)
        if stop() then return nil end
        return {kind='persistent_chemical',loader=loader,at137=now,source_at=target.native_damage_at22,
            unit=target.unit,owner=ctx.unit,template=ws.template,configuration=chem.selected_configuration,
            context=ws.action_context_id146,start=ws.action_start_t,selected_special=chem.selected_special,
            desired_special=not chem.selected_special,normal=nd,special=ad,interval=interval,
            load_time=transition_time,hp=hp,gain137=gain,change=change,
            observed_stacks=stacks,conditional_effect=opportunity,conditional_close_damage=close_damage,
            death_effect=death_opportunity,death_opportunity_neighbors=death_neighbors,
            death_effect_kind45=death_kind,death_effect_recipient45=death_recipient,
            death_effect_conditional_value45=death_value,death_effect_decision_credit45=death_credit,
            death_effect_observation45='NOT_ASSERTED', 
            horizon_rounds=shots,crit='NOT_ASSERTED',
            value_state='CONDITIONAL_NONCRITICAL_ONE_TICK_FORECAST'}
    end
    local function twirl_value30(target,ctx,ws,loader,now,stop)
        local wt=ws and ws.template
        if stop() or not wt or wt.name~='dual_stubpistols_p1_m1' or ws.slot~='slot_secondary'
            or ws.reloading or ws.reload_protected19 or not ws.slot_component
            or ws.slot_component.special_active~=false or not target.point_box
            or type(target.native_damage_at22)~='number' or now<target.native_damage_at22
            or now-target.native_damage_at22>.12 then return nil end
        local actions=wt.actions
        local hand=loader==actions.action_special_twirl_right and 'right'
            or loader==actions.action_special_twirl_left and 'left'
        local shot=hand and actions['action_special_shoot_'..hand]
        local normal=actions.action_shoot_hip
        local chain=loader.allowed_chain_actions and loader.allowed_chain_actions.shoot_pressed
        if not hand or not shot or not normal or not chain or chain.action_name~='action_special_shoot_'..hand
            or chain.chain_time~=.75 or loader.kind~='windup' or loader.total_time~=1.16
            or normal.ammunition_usage~=1 or shot.ammunition_usage~=1 then return nil end
        local profile=_weapon_aim_profile(ctx.unit)
        local hp=_current_health(target.unit)
        if not profile or profile.native_collision_template28~=wt or not positive137(hp)
            or hp~=target.target_health or stop() then return nil end
        local weapon=ScriptUnit.has_extension(ctx.unit,'weapon_system')
        local handler=weapon and rawget(weapon,'_action_handler')
        if not handler or type(handler._calculate_time_scale)~='function'
            or type(handler._action_kind_total_time_funcs)~='table' or handler._action_kind_total_time_funcs[loader.kind]
            or type(weapon._weapon_tweak_template)~='function' then return nil end
        local setup_scale=handler:_calculate_time_scale(loader)
        if not positive137(setup_scale) then return nil end
        local function delay(a)
            local handling=weapon:_weapon_tweak_template('weapon_handling',a.weapon_handling_template)
            local rate=handling and handling.fire_rate
            local f=rate and (rate.fire_time or 0)
            if type(f)~='number' or f<0 or f~=f or f==math.huge then return nil end
            return f,handling
        end
        local normal_delay,normal_handling=delay(normal)
        local special_delay,special_handling=delay(shot)
        if normal_delay==nil or special_delay==nil then return nil end
        local origin=_hook_camera(nil,mod._cached_player,ctx.unit)
        local point=target.point_box:unbox()
        local n=shared._twirl_contact_forecast30(origin,point,ctx.unit,profile,target.unit,normal,nil,stop)
        local a=shared._twirl_contact_forecast30(origin,point,ctx.unit,profile,target.unit,shot,hand,stop)
        if not n or not a or stop() then return nil end
        -- Both native arrays were proved same-pool and identical within each
        -- route by the geometry owner. Read the actual pool; no selected
        -- index, aggregate reserve, or actual future shot payment is inferred.
        local clip=Ammo.current_ammo_in_clips(ws.slot_component,nil)
        local buffs=ScriptUnit.has_extension(ctx.unit,'buff_system')
        if not positive137(clip) or not buffs or type(buffs.has_keyword)~='function' then return nil end
        local cost=buffs:has_keyword('no_ammo_consumption') and 0 or 1
        if cost>0 and buffs:has_keyword('double_ammo_consumption') then cost=2 end
        if cost>0 and buffs:has_keyword('reduced_ammo_consumption') then cost=math.floor(cost/3+.5) end
        if clip<math.max(cost,1) then return nil end
        local player=mod._cached_player
        if not player or player.player_unit~=ctx.unit or type(player.profile)~='function' then return nil end
        local CriticalStrike=require('scripts/utilities/attack/critical_strike')
        local function chance(handling)
            if buffs:has_keyword('prevent_critical_strike') then return 0 end
            if buffs:has_keyword('guaranteed_critical_strike') or buffs:has_keyword('guaranteed_ranged_critical_strike') then return 1 end
            local crit=handling.critical_strike
            if crit and crit.chance_modifier~=nil and type(crit.chance_modifier)~='number' then return nil end
            local q=CriticalStrike.chance(player,handling,true,false,false)
            if type(q)~='number' or q~=q or q<0 or q>1 then return nil end
            return q
        end
        local nc,ac=chance(normal_handling),chance(special_handling)
        if nc==nil or ac==nil or stop() then return nil end
        -- The native chance is a nominal decision weight, not a prediction of
        -- the next PRD draw. No native RNG or critical component is changed.
        local normal_expected=n.damage+(n.critical_damage-n.damage)*nc
        local special_expected=a.damage+(a.critical_damage-a.damage)*ac
        local scale=handler:_calculate_time_scale(normal)
        local repeat_time=mod._fire_cycle.self_chain_time146(normal,'action_shoot_hip',true)
        local follow=shot.allowed_chain_actions and shot.allowed_chain_actions.shoot_pressed
        local shot_scale=handler:_calculate_time_scale(shot)
        if not positive137(scale) or not positive137(shot_scale) or not positive137(repeat_time)
            or not follow or follow.action_name~='action_shoot_hip' or follow.chain_time~=.45 then return nil end
        local interval=repeat_time/scale
        local startup=chain.chain_time/setup_scale
        local normal_hits=math.max(1,math.ceil(hp/n.damage-1e-9))
        local followups=math.max(0,math.ceil((hp-a.damage)/n.damage-1e-9))
        local special_hits=1+followups
        -- One special shot, then normal; no fabricated unlimited twirl chain.
        -- Only a noncritical comparison: a possible crit is not guaranteed.
        local normal_time=normal_delay+(normal_hits-1)*interval
        local special_time=startup+special_delay
        if followups>0 then special_time=math.max(special_time,startup+follow.chain_time/shot_scale+normal_delay+(followups-1)*interval) end
        local gain=normal_time-special_time
        local within=cost==0 or math.max(normal_hits,special_hits)*cost<=clip
        -- Crit probability cannot promote an uncertain future kill to a
        -- breakpoint. Require a positive noncritical advantage as well as
        -- native nominal damage-per-time improvement for the first route.
        local crit_gain=special_expected/(startup+special_delay+interval)-normal_expected/(normal_delay+interval)
        if stop() then return nil end
        return {kind='twirl_setup',loader=loader,at137=now,source_at=target.native_damage_at22,
            owner=ctx.unit,unit=target.unit,template=wt,context=ws.action_context_id146,start=ws.action_start_t,
            configuration=profile.native_collision_config28,selected_special=false,desired_special=false,
            hand=hand,normal=n.damage,special=a.damage,hp=hp,normal_hits=normal_hits,
            special_hits=special_hits,interval=interval,load_time=startup,gain137=gain,
            change=within and gain>0 and crit_gain>0 and special_hits<=normal_hits,
            ammo_opportunity_cost=cost,crit='NATIVE_NOMINAL_CHANCE_NOT_PRD_OUTCOME',
            ordinary_crit_chance=nc,special_crit_chance=ac,ordinary_crit_damage=n.critical_damage,
            special_crit_damage=a.critical_damage,crit_gain=crit_gain,
            geometry='SEPARATE_NATIVE_QUERIES',receipt='SETUP_NOT_A_SHOT'}
    end
    local function special_value137(target,breed,ctx,ws,loader,now)
        if loader and loader.kind=='windup' and ws and ws.template and ws.template.name=='dual_stubpistols_p1_m1' then
            local core=get_mod('SmartCombatCore');local api=core and core.smart_api
            if api and api.run_family_optional then
                return api:run_family_optional('Core.TwirlValue30',.001,function(stop)
                    return twirl_value30(target,ctx,ws,loader,now,stop)
                end)
            end
            return nil
        end
        if loader and loader.kind=='toggle_special' then
            local core=get_mod('SmartCombatCore')
            local api=core and core.smart_api
            if api and api.run_family_optional then
                return api:run_family_optional('Core.ChemicalValue30',.001,function(stop)
                    return chemical_value30(target,breed,ctx,ws,loader,now,stop)
                end)
            end
            return nil
        end
        if not ctx or not ws or not loader or ws.slot~='slot_secondary'
            or target.normal_template_ref137~=ws.template
            or target.normal_unit135~=ctx.unit or target.normal_context137~=ws.action_context_id146
            or target.normal_start137~=ws.action_start_t or not ws.slot_component
            or ws.slot_component.special_active~=false or not positive137(target.native_damage22)
            or not positive137(target.target_health) or not positive137(target.normal_shot_interval137)
            or not positive137(target.distance) or type(target.hit_zone)~='string' then return nil end
        local age=type(target.normal_at135)=='number' and now-target.normal_at135
        if not age or age<0 or age>.12 then return nil end
        local action=target.normal_fire_action137
        local cfg=action and action.fire_configuration
        local shell=cfg and cfg.shotshell_special
        local impact=shell and shell.damage and shell.damage.impact
        if not action or ws.template.actions[target.normal_fire_name137]~=action
            or not cfg or not cfg.shotshell or not shell or not positive137(shell.num_pellets)
            or not impact or type(impact.damage_profile)~='table'
            or type(impact.damage_type or cfg.damage_type)~='string'
            or #impact~=0 or loader.kind~='ranged_load_special' or not positive137(loader.total_time) then return nil end
        local profile=_weapon_aim_profile(ctx.unit)
        if not profile.normal_shell135 or profile.damage_action~=action
            or profile.normal_context137~=ws.action_context_id146 or profile.normal_start137~=ws.action_start_t then return nil end
        local normal=math.max(target.native_damage22,positive137(target.damage_estimate) and target.damage_estimate or 0)
        local hp=_current_health(target.unit)
        if not positive137(hp) or hp~=target.target_health then return nil end
        if normal>=hp and impact.damage_profile.name~='shotgun_cleaving_special' then return nil end
        local weapon=ScriptUnit.has_extension(ctx.unit,'weapon_system')
        local handler=weapon and rawget(weapon,'_action_handler')
        if not handler or type(handler._calculate_time_scale)~='function'
            or type(handler._action_kind_total_time_funcs)~='table'
            or handler._action_kind_total_time_funcs[loader.kind] then return nil end
        local scale=handler:_calculate_time_scale(loader)
        local fire_scale=handler:_calculate_time_scale(action)
        local cached=target.special_value137
        if cached and cached.source_at==target.normal_at135 and cached.loader==loader
            and cached.hp==hp and cached.normal==normal and cached.at137==now
            and cached.scale137==scale and cached.fire_scale137==fire_scale
            and cached.epoch==profile.owner_epoch18 and cached.context==profile.action_context18
            and cached.start==profile.action_start18 and cached.mode==profile.mode_key
            and cached.configuration==profile.mode.configuration_index146 then return cached end
        local chain=mod._fire_cycle.self_chain_time146(action,target.normal_fire_name137,true)
        if not positive137(scale) or not positive137(fire_scale) or not positive137(chain) then return nil end
        -- Keep the actual native shot power source. ActionShootPellets uses
        -- impact.damage_type before the outer configuration damage_type.
        local effective=mod._fire_cycle.effective_action(action,true)
        if not effective or not effective.fire_configuration
            or effective.fire_configuration.shotshell~=shell then return nil end
        -- Only detach the two records we will modify. Never write into a
        -- shared native action or fire_special_configuration.
        if effective==action then
            local copy={};for k,v in pairs(effective) do copy[k]=v end;effective=copy
        end
        if effective.fire_configuration==cfg or effective.fire_configuration==action.fire_special_configuration then
            local copy={};for k,v in pairs(effective.fire_configuration) do copy[k]=v end
            effective.fire_configuration=copy
        end
        effective.fire_configuration.damage_type=impact.damage_type or cfg.damage_type
        effective.power_level=Action.power_level(action,1)
        local candidate={hit_zone=target.hit_zone,armor_type=target.armor_type,distance=target.distance,
            power_scale=1,damage_profile=impact.damage_profile,point_box=target.point_box}
        local special_wp={damage_action=effective,template_name=ws.template_name,attack_type='ranged',
            mode={family='pellets',shotshell=shell}}
        local special
        if shell.num_pellets==1 and shell.bullseye==true then
            special=_estimate_noncrit_damage(ctx.unit,target.unit,breed,candidate,special_wp)
        elseif shell.num_pellets>1 and target.point_box and mod._v45_pellet_damage then
            special=mod._v45_pellet_damage(ctx.unit,target.unit,breed,candidate,special_wp)
        end
        if not positive137(special) then return nil end
        local normal_group,special_group=cleaving_value18(target,ctx,ws,profile,action,effective,cfg.shotshell,shell,now)
        local burn,delay=special_burn_tick(target,breed,ctx,ws,shell,impact,candidate.shell_coverage)
        local value={source_at=target.normal_at135,loader=loader,hp=hp,normal=normal,special=special,
            interval=math.min(target.normal_shot_interval137,chain/fire_scale),load_time=loader.total_time/scale,
            at137=now,scale137=scale,fire_scale137=fire_scale,shell=shell,
            epoch=profile.owner_epoch18,context=profile.action_context18,start=profile.action_start18,
            mode=profile.mode_key,configuration=profile.mode.configuration_index146,
            normal_group=normal_group,special_group=special_group,burn=burn,burn_delay=delay}
        target.special_value137=value
        return value
    end
    function mod.smartdefense_enemy_hint(ctx,ws,loader,now,contact_probe72)
        local _,unit=_direct_local_context()
        if not unit or not ctx or ctx.unit~=unit then return nil end
        -- A native bash windup closes the firearm gate. Keep the accepted
        -- victim for this paid-in-time action only, without steering the camera.
        local held=contact_probe72 and contact_probe72.held143
        local target = held and {unit=held} or mod._target
        if not target or target.objective or not target.unit or not _health_alive(target.unit) then return nil end
        local breed, name, tags = _breed(target.unit)
        if not Breed.is_minion(breed) then return nil end
        if held then
            return {unit=held,disabler=tags and tags.disabler==true,target_health=_current_health(held)}
        end
        local contact=target.contact_normal49
        if contact_probe72 and ws and ws.template_name=='ogryn_gauntlet_p1_m1' and ws.action_name=='none' then
            contact=shared._contact_ordinary72(unit,target,breed,name,contact_probe72.pos,contact_probe72.fwd,contact_probe72.stop,now)
        elseif contact_probe72 and contact_probe72.direct143 and ws and ws.action_name=='none' then
            contact=shared._contact_ordinary72(unit,target,breed,name,contact_probe72.pos,contact_probe72.fwd,contact_probe72.stop,now,ws)
        end
        return {
            unit = target.unit,
            name = name,
            tags = tags,
            distance = target.distance,
            disabler = target.disabler == true or (tags and tags.disabler == true),
            -- These values describe the currently selected NORMAL shot destination. They are
            -- estimates only; SmartDefense treats missing data fail-closed for special-shell use.
            normal_template135=target.normal_template135,normal_unit135=target.normal_unit135,
            normal_at135=target.normal_at135,
            normal_template_ref137=target.normal_template_ref137,normal_context137=target.normal_context137,
            normal_start137=target.normal_start137,normal_fire_action137=target.normal_fire_action137,
            normal_shot_interval137=target.normal_shot_interval137,native_damage22=target.native_damage22,
            special_value137=special_value137(target,breed,ctx,ws,loader,now),
            contact_normal49=contact,
            target_health = contact and contact.root72 and contact.health or tonumber(target.target_health),
            damage_estimate = tonumber(target.damage_estimate),
            breakpoint_shots = tonumber(target.breakpoint_shots),
            armor_type = target.armor_type,
            hit_zone = target.hit_zone,
        }
    end

    function mod.update(dt)
        local t = _now()
        mod._sync_dot_reports(t)
        if shared._aim_clock_sync_next21(t) then return end
        -- Sample teammate health even when no enemy is targeted or no shot is
        -- fired. Otherwise a teammate could die before ever being observed alive.
        -- The detector internally throttles the roster scan to 0.20 seconds.
        if _gameplay_not_hub() and shared._spectator_legit_active80 then
            shared._spectator_legit_active80()
        end
        if t >= (mod._trigger49_next_log or 0) then
            mod._trigger49_next_log=t+60
            mod._trigger49_log("60s") -- HOTFIX105: aggregate telemetry, native trigger unchanged.
            if _safe_setting("force_headshots",false) then
                local active=mod._headshots_active();local h=mod._headshots
                mod:info("SMARTHEAD50 effective=%s reason=%s consecutive20=%s rapid15=%s body_veto=%d head_validated=%d unsupported=%d source=native-achievements-read-only manual=untouched",
                    tostring(active),tostring(h.reason),tostring(h.consecutive),tostring(h.rapid),
                    h.stats.body_veto or 0,h.stats.head_validated or 0,h.stats.unsupported or 0)
                local wp=mod._cached_player and mod._cached_player.player_unit
                    and shared._weapon_aim_profile(mod._cached_player.player_unit)
                local strategy=mod._headshot_policy.strategy(wp)
                mod:info("SMARTHEAD64 [%s] configured=%s active_for_weapon=%s strategy=%s mode=%s no_forced_pellets_or_slug=true",
                    "60s",tostring(active),tostring(mod._headshots_for_weapon(wp)),
                    tostring(strategy),tostring(wp and wp.mode_key or "-"))
            end
        end
        if mod._fire_observation then _observe_shot(t, _input_service()) end
        local ticket = mod._fire_ticket
        if ticket and t >= ticket.deadline then
            _fire_note(ticket.committed and "hold_timeout" or "expired")
            _stop_fire_simulation()
        end
    end

    -- Observe native HUD death state; no dependency on Player State Indicators.
    -- The HUD's _dead / _show_as_dead flags are read only, never changed here.
    mod:hook_safe("HudElementPlayerPanelBase", "_set_dead", function(self, is_dead, show_as_dead)
        if not self then return end
        local panel_player = self._player
        local data_player = self._data and self._data.player
        -- During panel reassignment these two can temporarily differ. Ignore
        -- ambiguous ownership to avoid assigning a dead flag to another human.
        if panel_player and data_player and panel_player ~= data_player then return end
        local player = panel_player or data_player
        mod._team_death_fov:note_panel(player, is_dead, show_as_dead)
    end)

    mod:hook_safe(CLASS.StateGameplay, "on_enter", function()
        if mod._ranged_lifecycle146 then mod._ranged_lifecycle146:shutdown(true) end
        if mod._semi55 then mod._semi55:reset() end
        if mod._wield_guard85 then mod._wield_guard85:reset() end
        mod._trigger49_stop()
        mod._trigger49:reset()
        mod._team_death_fov:reset()
        if mod._spectators80 then mod._spectators80:reset() end
        mod._penance_spread:reset()
        _reset_runtime()
    end)

    mod:hook_safe(CLASS.StateGameplay, "on_exit", function()
        shared._clear_target_snapshots18()
        if mod._ranged_lifecycle146 then mod._ranged_lifecycle146:shutdown(true) end
        if mod._wield_guard85 then mod._wield_guard85:reset() end
        if mod._semi55 then mod._semi55:reset() end
        -- Clear HUD evidence at mission exit, preventing a stale dead-state cap.
        mod._team_death_fov:reset()
        if mod._spectators80 then mod._spectators80:reset() end
        mod._trigger49_log("exit")
        if shared._reset_specialized_fire_owners18 then shared._reset_specialized_fire_owners18() end
        mod._trigger49_stop()
        _stop_fire_simulation()
        if _safe_setting("mission_summary", true) then
            _log_runtime_diagnostics("exit")
            local s = mod._stats
            mod:info(string.format(
                "SMARTAIM SUMMARY scans=%d training_scans=%d rays=%d acquired=%d switches=%d assist_frames=%d weakspot=%d occluded=%d user_release=%d snaps=%d max_correction_deg=%.3f objective_frames=%d objective_occluded=%d objective_fire_veto=%d objective_fires=%d enemy_fires=%d sd_pauses=%d relation_candidates=%d broadphase_candidates=%d hook_calls=%d ranged_frames=%d reject[orientation=%d unit=%d ranged=%d camera=%d] activation=%d/%d ads=%d firing=%d stock_targets=%d shield_reject=%d no_finesse=%d pellet=%d",
                s.scans, s.training_scans, s.rays, s.acquired, s.switches, s.assist_frames, s.weakspot, s.occluded,
                s.user_release, s.snaps, s.max_correction, s.objective_frames, s.objective_occluded,
                s.objective_fire_veto, s.objective_fires, s.enemy_fires, s.sd_pauses, s.relation_candidates, s.broadphase_candidates,
                s.hook_calls or 0, s.ranged_frames or 0, s.reject_no_orientation or 0, s.reject_no_unit or 0,
                s.reject_not_ranged or 0, s.reject_camera or 0, s.activation_pass or 0, s.activation_checks or 0,
                s.activation_ads or 0, s.activation_firing or 0, s.stock_target_candidates or 0, s.shield_reject or 0,
                s.weapon_no_finesse_frames or 0, s.weapon_pellet_frames or 0
            ))
            -- HOTFIX104: one bounded end-of-session sniper audit. These are
            -- candidate-scan counts, not unique enemies or verified hits.
            mod:info("SMARTAIM SNIPER104 seen=%d over_normal_range=%d root_cap_reject=%d los_reject=%d admitted=%d selected_frames=%d normal_limit=setting extended_max=85m FOV=unchanged",
                s.sniper104_seen or 0, s.sniper104_far or 0,
                s.sniper104_rootcap or 0, s.sniper104_los or 0,
                s.sniper104_admitted or 0, s.sniper104_selected or 0)
            local objreasons={}
            for why,amount in pairs(mod._objective_reasons or {}) do
                objreasons[#objreasons+1]={reason=why,count=amount}
            end
            table.sort(objreasons,function(a,b) return a.count==b.count and a.reason<b.reason or a.count>b.count end)
            local objlines={}
            for i=1,math.min(6,#objreasons) do
                local r=objreasons[i]
                objlines[#objlines+1]=r.reason..":"..tostring(r.count)
            end
            mod:info("SMARTAIM OBJECTIVES 4.7.10.11 registered=%d scans=%d visible_candidates=%d rays_valid=%d selected=%d assisted_frames=%d fired=%d occluded=%d top_reject=%s",
                s.objective_registered or 0,s.objective_scans or 0,s.objective_visible_candidates or 0,
                s.objective_validated_rays or 0,s.objective_selected or 0,s.objective_frames or 0,
                s.objective_fires or 0,s.objective_occluded or 0,table.concat(objlines,","))
            local cs = s.context_sources or {}
            mod:info(string.format(
                "SMARTAIM CONTEXT manager=%d stock=%d cached=%d orientation_player=%d none=%d capture[seen=%d accept=%d local_flag=%d nonremote=%d reject_remote=%d reject_no_unit=%d reject_dead=%d]",
                cs["manager-safe-direct"] or 0, cs["stock-smart-targeting"] or 0, cs["cached-smart-targeting"] or 0,
                cs["orientation-player"] or 0, cs["none"] or 0,
                s.capture_seen or 0, s.capture_accept or 0, s.capture_local_flag or 0, s.capture_nonremote or 0,
                s.capture_reject_remote or 0, s.capture_reject_no_unit or 0, s.capture_reject_dead or 0
            ))
            local cams = s.camera_sources or {}
            mod:info(string.format(
                "SMARTAIM CAMERA stock=%d manager=%d orientation_fp=%d none=%d",
                cams["stock-targeting"] or 0, cams["camera-manager"] or 0, cams["orientation-fp"] or 0, cams["none"] or 0
            ))
        end
        mod._target = nil
        mod._ranged_point_memory25=nil;mod._ranged_point_signature25=nil
        _retire_targeting_context()
        mod._frame_input = nil
        mod._frame_enemy_active, mod._frame_objective_active = nil, nil
    end)

    function mod.on_enabled()
        mod._sync_dot_reports(_now(),true)
        mod._team_death_fov:reset()
        if mod._spectators80 then mod._spectators80:reset() end
        mod._penance_spread:reset()
        _reset_runtime()
    end

    function mod.on_setting_changed(id)
        if mod._profiles80 then mod._profiles80:changed(id) end
        -- Keep the confirmed observer sensor alive across UI edits. Otherwise
        -- choosing Rage while someone watches could temporarily lift Legit.
        if id == 'smartaim_spectator_legit80' then
            mod._team_death_fov:reset()
        end
        mod._penance_spread:reset()
        if mod._headshots then mod._headshots:reset() end
        mod._trigger49_stop()
        mod._fire_observation=nil
        mod._config_logged = false
        mod._frame_enemy_active, mod._frame_objective_active = nil, nil
        mod._next_scan_t = 0
        _suspend_aim(nil)
    end

    function mod.on_disabled()
        mod._disconnect_dot_reports()
        if mod._ranged_lifecycle146 then mod._ranged_lifecycle146:shutdown(false) end
        if mod._spectators80 then mod._spectators80:reset() end
        mod._zone_shot19=nil;mod._melee_aim_point19=nil;mod._melee_aim_next19=nil
        mod._zone_handoff81=nil;mod._aim_transition81=nil;mod._aim_last_zone81=nil
        mod._aim_intra_capped81=false
        mod._trigger49_stop()
        _reset_runtime()
    end

    function mod.on_unload(exit_game)
        shared._clear_target_snapshots18()
        if shared._reset_specialized_fire_owners18 then shared._reset_specialized_fire_owners18() end
        if mod._recoil73 then mod._recoil73:reset() end
        mod._disconnect_dot_reports()
        if mod._ranged_lifecycle146 then mod._ranged_lifecycle146:shutdown(exit_game==true) end
        mod._ranged_point_memory25=nil;mod._ranged_point_signature25=nil
        mod._zone_handoff81=nil;mod._aim_transition81=nil;mod._aim_last_zone81=nil
        mod._aim_intra_capped81=false
        mod._trigger49_stop()
        _stop_fire_simulation()
        _retire_targeting_context()
    end

    mod:command('smartaim_profile80_status',
        'Read-only shared aim preset, custom memory and spectator Legit overlay', function()
        local saved=mod._profiles80 and mod._profiles80:values() or {0,0,0}
        local custom=mod._profiles80 and mod._profiles80:custom_values() or {0,0,0}
        local fov,strength,speed=_enemy_settings()
        local spectator=mod._spectators80
        local msg=string.format(
            'SMARTAIM80 selected=%s saved=%.1f/%d/%d custom=%.1f/%d/%d effective=%.1f/%d/%d spectator=%s reason=%s remote_observers=%d SmartMelee=independent',
            tostring(mod._profiles80 and mod._profiles80:choice() or '-'),
            saved[1],saved[2],saved[3],custom[1],custom[2],custom[3],
            fov,strength,speed,tostring(mod._spectator80_effective==true),
            tostring(spectator and spectator.reason or '-'),
            tonumber(spectator and spectator.count or 0) or 0)
        mod:info('%s',msg)
        return msg
    end)

    mod:command('smartaim_zone81_status',
        'Read-only HOTFIX81 head/body spray handoff and intra-enemy correction cap',function()
        local h=mod._zone_handoff81
        local z=mod._aim_transition81
        local a=mod._rate_status18 or {}
        local s=mod._spread57 and mod._spread57.stats or {}
        local msg=string.format(
            'SMARTAIM81 handoff=%s last_event=%s current_reason=%s zone=%s intra_cap=%s configured_rate=%s effective_rate=%s strength=%s fire_gate=%s primary_DPS_guard=ON',
            tostring(h and h.unit and 'active' or 'none'),
            tostring(mod._zone81_last_reason or '-'),
            tostring(mod._zone81_check_reason or '-'),
            tostring(mod._zone81_last_zone or '-'),
            tostring(z and z.to_zone or 'none'),
            tostring(a.configured or '-'),tostring(a.effective or '-'),
            tostring(a.strength or '-'),tostring(s.last_reason or '-'))
        mod:info('%s',msg)
        mod:echo('%s',msg)
        return msg
    end)

    mod:command('smartaim_firegate_status','Read-only ranged-shot readiness and aim suspension',function()
        local p=mod._cached_player
        local u=p and p.player_unit
        local ready,reason=false,'no_local_player'
        if u then ready,reason=_fire_ready(u) end
        local g=mod._stats and mod._stats.fire_gate or {}
        local msg=string.format('SmartAim FIREGATE14 ready=%s reason=%s weapon=%s action=%s empty=%d reload=%d shotgun_wait=%d shotgun_ready=%d',
            tostring(ready),tostring(reason or 'ready'),tostring(mod._fire_weapon or '-'),
            tostring(mod._fire_action or '-'),g.no_ammo or 0,g.reloading or 0,
            g.reload_wait or 0,g.shotgun_interrupt_ready or 0)
        mod:info('%s',msg)
        mod:echo('%s',msg)
    end)
    mod:info("SMARTAIM BUILD modpack=4.7.10.65 HOTFIX25 ranged-point-lock=validated-node strict-speed-cap=ON corruptor=native-shot-commit beast-rescue=verified reload-gate=native-shotgun-chains empty-clip-suspend=ON native-hit-calibration=ON target-motion-feedforward=ON")
    -- The old RAGE1080_REAR6_MULTITARGET_NEXT message was a legacy label,
    -- not evidence that an old code package loaded. Name the actual release.
    -- Log saved/effective controls, not whitelist members or account IDs.
    mod:info("HOTFIX146_RELEASE id=HOTFIX146_27_VALUE_BASED_MELEE_COOPERATIVE_TURN_IO_PL build=VALUE_BASED_MELEE_COOPERATIVE_TURN_IO_PL_146_27 config_schema=146 configured_profile=%s normal_speed=%s rear_speed=%s rear_urgent_speed=%s rear360_semi=%s rear360_rage=%s rear360_max=%s live_diag=%s speed_slider_range=120-3000 native_event=grandfathers_gifts_2026",
        tostring(_safe_setting('aim_profile80','semi_rage')),
        tostring(_safe_setting('enemy_max_speed',1080)),
        tostring(_safe_setting('rear360_turn_speed146',1440)),
        tostring(_safe_setting('rear360_urgent_speed146',1800)),
        tostring(_safe_setting('rear360_semi_rage146',true)),
        tostring(_safe_setting('rear360_rage146',true)),
        tostring(_safe_setting('rear360_max_distance146',5)),
        tostring(_safe_setting('live_diagnostics146',false)))

end
