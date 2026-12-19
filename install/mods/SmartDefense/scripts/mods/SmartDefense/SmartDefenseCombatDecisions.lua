-- Generated physical feature source; original execution order is in SmartCombatCore.
local parts = {}
local function attack_generation139(rec,sp)
    return rec.action_start_t or rec.started_t or (sp and sp.start_time)
end
local function reservation_identity139(rec)
    if not rec then return nil end
    local sp=type(rec.scratchpad)=='table' and rec.scratchpad or nil
    return {unit=rec.unit,action=rec.action,generation=attack_generation139(rec,sp),
        episode=rec._v47_attack_episode,event=sp and sp.attack_event,index=sp and sp.attack_index}
end
local function field_changed139(old,current)
    return old~=nil and current~=nil and old~=current
end
local function reservation_changed139(old,rec)
    if not old or not rec then return false end
    local sp=type(rec.scratchpad)=='table' and rec.scratchpad or nil
    -- Moving impact estimates are not new native attacks.
    return old.unit~=rec.unit or field_changed139(old.action,rec.action)
        or field_changed139(old.generation,attack_generation139(rec,sp))
        or field_changed139(old.episode,rec._v47_attack_episode)
        or field_changed139(old.event,sp and sp.attack_event)
        or field_changed139(old.index,sp and sp.attack_index)
end
local function same_attack141(old,rec)
    if not old or not rec or reservation_changed139(old,rec) then return false end
    local sp=type(rec.scratchpad)=='table' and rec.scratchpad or nil
    return (old.generation~=nil and old.generation==attack_generation139(rec,sp))
        or (old.episode~=nil and old.episode==rec._v47_attack_episode)
end

-- Original SmartMain pieces 76,77,78,79,80,81,82,83,84,85,86,87,88,89,90,91,92,93,94,95,96,97,98,99,100,101,102,103,104,105,106,107,108,109,110,111,112,113,114,115,116,117,118
parts[2] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function _remaining_defense_tti14617(rec,now)
        local prediction=mod.smart_global_threat146
        if prediction and prediction.remaining146 then return prediction.remaining146(rec,now) end
        if rec and rec.tti_domain~=nil then return nil end
        return rec and tonumber(rec.tti)
    end
    function _action_committed(name, tags, action)
        if not action then return false end
        if mod._sd_native_melee_leaf23 and mod._sd_native_melee_leaf23(action) then return true end
        if HOUNDS[name] then return action == "leap" end
        if TRAPPERS[name] then return action == "shoot_net" end
        if MUTANTS[name] then return action == "charge" end
        if SNIPERS[name] then return action == "shoot" end
        if FLAMERS[name] then return action == "shoot" end
        if BOMBERS[name] then return action == "throw_grenade" or action == "quick_throw_grenade" end
        if GUNNERS[name] or REAPERS[name] or PLASMA[name] or SHOTGUNNERS[name] then
            local a = tostring(action)
            return a:find("shoot", 1, true) ~= nil or a:find("fire", 1, true) ~= nil or a:find("volley", 1, true) ~= nil
        end
        if BURSTERS[name] then
            return action == "attack_explode" or action == "explode" or action == "suicide_attack" or action == "detonate"
        end
        if action == "void_shield_explosion" and tags
            and (tags.monster or tags.captain or tags.cultist_captain) then return true end
        if action == "melee_attack" then return true end
        local a = tostring(action)
        -- Remote/client BT names are not always the literal melee_attack leaf. For units that
        -- are not tagged as ranged, accept explicit melee/attack action names as committed.
        -- Named specials above keep their stricter family-specific rules.
        if not (tags and tags.ranged) and (a:find("melee", 1, true) or a:find("attack", 1, true)) then
            return true
        end
        if tags and (tags.monster or tags.captain or tags.cultist_captain) then
            return a:find("attack", 1, true) ~= nil or a:find("slam", 1, true) ~= nil
                or a:find("sweep", 1, true) ~= nil or a:find("grab", 1, true) ~= nil
                or a:find("leap", 1, true) ~= nil or a:find("charge", 1, true) ~= nil
        end
        return false
    end

    -- V4.5.19: once a Hound has missed and entered a landing/stagger/recovery leaf, stale
    -- leap events and the near-field radial fallback must immediately stop owning defense input.
    -- Unknown replication state remains fail-safe; only a KNOWN recovery/non-leap state is cleared.
    function mod._sd_hound_recovering(action, action_known, closing)
        if action_known ~= true then return false end
        local a = tostring(action or ""):lower()
        if a == "" or a == "leap" then return false end
        if a:find("stagger", 1, true) or a:find("land", 1, true)
            or a:find("hit_wall", 1, true) or a:find("recover", 1, true)
            or a:find("idle", 1, true) then
            return true
        end
        return (tonumber(closing) or 0) <= CFG.HOUND_RECOVERY_MAX_CLOSING
    end

    function _hound_started_leap(unit)
        local globals = rawget(_G, "BLACKBOARDS")
        local bb = globals and globals[unit]
        local pounce = bb and bb.pounce
        if pounce and pounce.started_leap ~= nil then return pounce.started_leap == true, true end
        return false, false
    end

    mod._motion = mod._motion or setmetatable({}, { __mode = "k" })
    function _closing_speed(unit, distance, t)
        -- Game clock jumps/resimulation and non-finite client coordinates are
        -- never evidence that an attacker is closing. In particular a NaN
        -- speed must not leak into a threat deadline or block/dodge selector.
        if not unit or type(distance) ~= 'number' or distance ~= distance
            or distance < 0 or distance == math.huge or distance == -math.huge
            or type(t) ~= 'number' or t ~= t or t == math.huge or t == -math.huge then
            -- A corrupt sample breaks temporal continuity; do not extrapolate
            -- from its predecessor when the next valid observation arrives.
            if unit then mod._motion[unit] = nil end
            return 0
        end
        local prev = mod._motion[unit]
        if not prev then
            mod._motion[unit] = { d = distance, t = t }
            return 0
        end
        local dt = t - (prev.t or t)
        local v = 0
        if dt >= 0.025 and dt <= 1.0
            and type(prev.d) == 'number' and prev.d == prev.d then
            v = (prev.d - distance) / dt
            -- A teleport, respawn or a damaged motion sample is not an attack
            -- approach velocity. Keep the cache current for the next tick.
            if v ~= v or math.abs(v) > 100 then v = 0 end
        end
        prev.d, prev.t = distance, t
        return v
    end

    -- One cached episode per native captain action. Never reset this timer
    -- while the same action stays active (prevents phantom dodge chains).
    mod._sd_captain_window99 = mod._sd_captain_window99 or setmetatable({}, {__mode='k'})
    -- Native BtMeleeAttackAction identifiers in the supplied behavior trees.
    -- This is a leaf allowlist, never a timing table or inferred attack result.
    -- AiBrain.running_action returns the identifier (not the class name).
    local native_melee_leaves23={
        bayonet_charge_attack=true,
        bayonet_melee_attack=true,
        catapult_attack=true,
        change_target_combo=true,
        claw_attack=true,
        combo_attack=true,
        far_moving_attack=true,
        kick=true,
        leap_attack=true,
        melee_attack=true,
        melee_attack_body_slam_aoe=true,
        melee_attack_bwd=true,
        melee_attack_cleave=true,
        melee_attack_fwd_left=true,
        melee_attack_fwd_right=true,
        melee_attack_kick=true,
        melee_attack_left=true,
        melee_attack_pommel=true,
        melee_attack_punch=true,
        melee_attack_push=true,
        melee_attack_right=true,
        melee_cleave_attack=true,
        melee_slam=true,
        moving_melee_attack=true,
        moving_melee_attack_cleave=true,
        moving_melee_cleave_attack=true,
        plague_stomp=true,
        power_sword_melee_attack=true,
        power_sword_melee_combo_attack=true,
        power_sword_melee_sweep=true,
        power_sword_moving_melee_attack=true,
        power_sword_moving_melee_sweep=true,
        powermaul_ground_slam=true,
        powermaul_melee_attack=true,
        powermaul_melee_cleave=true,
        powermaul_moving_melee_cleave=true,
        powermaul_pommel=true,
        punch=true,
        running_melee_attack=true,
        shield_push=true,
    }
    function mod._sd_native_melee_leaf23(action)
        return native_melee_leaves23[action]==true
    end
    local Trapper102=mod:io_dofile('SmartDefense/scripts/mods/SmartDefense/SmartDefenseTrapper')
    assert(Trapper102 and type(Trapper102.tti)=='function','Trapper102 policy unavailable')
    mod._sd_trapper102=Trapper102
    local CaptainWindow99 = mod:io_dofile('SmartDefense/scripts/mods/SmartDefense/SmartDefenseCaptainWindow')
    -- R20: renegade_plasma_gunner `shoot` is BtShootAction: aim (aim_durations
    -- 0.75 s, scratchpad.aim_duration = absolute end), then the beam after
    -- before_shoot_effect_template_timing 2 s (scratchpad.next_shoot_timing);
    -- the native ranged dodge window is the last 0.75 s before that shot
    -- (shocktrooper shoot_dodge_window). One shot, then cooldown 2-2.4 s.
    -- A client without a scratchpad times the cycle from the first sighting.
    local plasma_seen20=setmetatable({},{__mode='k'})
    local PLASMA_SHOT20,PLASMA_CYCLE20=2.7,4.95
    local function plasma_tti20(scratchpad,unit,t,native_t)
        if type(scratchpad)=='table' and native_t then
            local st=scratchpad.state
            if st=='cooldown' then return nil,'finished-plasma' end
            local shot=st=='shooting' and _sd_finite_continued(scratchpad.next_shoot_timing)
            if not shot and st=='aiming' then
                local aim_end=_sd_finite_continued(scratchpad.aim_duration)
                shot=aim_end and aim_end+2.0
            end
            if shot and shot>=native_t-0.05 and shot<=native_t+4 then
                return math.max(0.02,shot-native_t),'scratchpad-plasma-shot'
            end
        end
        if not unit then return 0.34,'heuristic-plasma' end
        local r=plasma_seen20[unit]
        if not r or t<r.last or t-r.last>0.6 then r={start=t,last=t};plasma_seen20[unit]=r end
        r.last=t
        local left=PLASMA_SHOT20-((t-r.start)%PLASMA_CYCLE20)
        if left< -0.1 then return nil,'plasma-estimate-cooldown-r20' end
        return math.max(0.02,left),'plasma-charge-estimate-r20'
    end
    function _sd_finite_continued(v)
        v=tonumber(v)
        return v and v==v and v~=math.huge and v~=-math.huge and v or nil
    end
    function _tti(name, action, distance, closing, hard_started, scratchpad, t, enemy_unit, native_t)
        distance=_sd_finite_continued(distance)
        closing=_sd_finite_continued(closing) or 0
        t=_sd_finite_continued(t)
        native_t=_sd_finite_continued(native_t)
        if native_t and native_t<0 then native_t=nil end
        if not distance or distance<0 or not t then return nil,'invalid-native-geometry-or-clock' end
        -- NEXT23: a net sweep is updated by BtShootNetAction only while
        -- shooting. A known replacement leaf/finished state cannot inherit
        -- the old event's heuristic TTI. Unknown replication stays unknown.
        if TRAPPERS[name] then
            if type(action)=='string' and action~='' and action~='shoot_net' then
                return nil,'native-net-non-shoot-action'
            end
            local state=type(scratchpad)=='table' and scratchpad.internal_state
            if action=='shoot_net' and (state=='dragging' or state=='shot_finished' or state=='done') then
                return nil,'native-net-finished'
            end
        end
        if action == "void_shield_explosion" then
            if not enemy_unit then return nil,'shield-blast-no-unit' end
            local old = mod._sd_captain_window99[enemy_unit]
            local attack_t = type(scratchpad)=='table' and tonumber(scratchpad.attack_damage_t) or nil
            local dealt = type(scratchpad)=='table' and scratchpad.has_dealt_damage or false
            local remaining, source, state = CaptainWindow99.evaluate(native_t, old, attack_t, dealt)
            mod._sd_captain_window99[enemy_unit] = state
            if old == nil and remaining then
                mod:info('SMARTDEFENSE CAPTAIN99 start action=void_shield_explosion delay=%.3f source=%s',
                    remaining, source)
            end
            return remaining, source
        end
        -- BtMeleeAttackAction stores absolute attack/sweep times in its live scratchpad.
        -- Prefer those runtime values whenever the client exposes them; heuristics are only
        -- a fallback for actions whose exact timing is not replicated to this client.
        if (action == "melee_attack" or (mod._sd_native_melee_leaf23 and mod._sd_native_melee_leaf23(action)))
            and type(scratchpad) == "table" and native_t then
            local t=native_t
            if scratchpad.finished_attack == true then return nil, "finished" end
            local start_sweep_t = _sd_finite_continued(scratchpad.start_sweep_t)
            local stop_sweep_t = _sd_finite_continued(scratchpad.stop_sweep_t)
            if start_sweep_t then
                if stop_sweep_t and t > stop_sweep_t + 0.015 then return nil, "finished-sweep" end
                return math.max(0.01, start_sweep_t - t), "scratchpad-sweep"
            end
            local attack_timing = _sd_finite_continued(scratchpad.attack_timing)
            if attack_timing then
                return math.max(0.01, attack_timing - t), "scratchpad-attack"
            end
        end
        if HOUNDS[name] and action == "leap" then
            if closing > 0.5 then return math.max(0.04, (distance - 1.35) / closing), "kinematic-hound" end
            return (hard_started and math.max(0.08, math.min(0.62, distance / 13)) or math.max(0.12, math.min(0.82, distance / 11))), "heuristic-hound"
        end
        if MUTANTS[name] and action == "charge" then
            if closing > 0.5 then return math.max(0.05, (distance - 1.7) / closing), "kinematic-mutant" end
            return math.max(0.12, math.min(0.85, distance / 14)), "heuristic-mutant"
        end
        if TRAPPERS[name] and action == "shoot_net" then
            local shoot_t=type(scratchpad)=='table' and tonumber(scratchpad.shoot_t) or nil
            local eta,source=Trapper102.tti(native_t,shoot_t,distance,20)
            if eta then return eta,source end
            -- Client may receive only the action leaf but no server scratchpad.
            return math.max(0.12,math.min(0.70,distance/35)),"heuristic-trapper"
        end
        if SNIPERS[name] and action == "shoot" then
            if type(scratchpad) == "table" then
                -- Supplied BtSniperShootAction stores shoot_at_t while aiming
                -- and next_shoot_timing while firing, both gameplay timestamps.
                local phase=scratchpad.shoot_state
                if phase=='cooldown' then return nil,'finished-sniper' end
                local native_shoot=phase=='aiming' and scratchpad.shoot_at_t
                    or phase=='shooting' and scratchpad.next_shoot_timing
                local shoot_t = _sd_finite_continued(native_shoot
                    or scratchpad.shoot_t or scratchpad.fire_t or scratchpad.shooting_t)
                if shoot_t and native_t and shoot_t >= native_t - 0.05 and shoot_t <= native_t + 2.0 then
                    return math.max(0.02, shoot_t - native_t), "scratchpad-sniper-shoot"
                end
            end
            return 0.35, "heuristic-sniper"
        end
        if FLAMERS[name] and action == "shoot" then return 0.30, "heuristic-flamer" end
        if BOMBERS[name] and (action == "throw_grenade" or action == "quick_throw_grenade") then return 0.45, "heuristic-bomber" end
        if SHOTGUNNERS[name] then return 0.30, "heuristic-shotgunner" end
        if PLASMA[name] then return plasma_tti20(scratchpad, enemy_unit, t, native_t) end
        if GUNNERS[name] or REAPERS[name] then return 0.34, "heuristic-ranged" end
        if BURSTERS[name] then
            if closing > 0.5 then return math.max(0.08, math.min(0.65, (distance - 2.5) / closing)), "kinematic-burster" end
            return math.max(0.16, math.min(0.60, distance / 16)), "heuristic-burster"
        end
        if action == "melee_attack" then return 0.40, "heuristic-melee" end
        return 0.38, "heuristic"
    end

    function _timing_confidence(source)
        if source == "scratchpad-sweep" or source == "scratchpad-attack"
            or source == "scratchpad-shield-blast" then return "exact" end
        -- The native sniper shoot clock and native net launch timestamp are
        -- stronger evidence than a generic heuristic, but projectile travel
        -- and collision are NOT confirmed. Keep predicted, never exact. This
        -- changes the real defensive decision lane without granting a dodge.
        -- R11 8: replicated attack-animation start + live native timing.
        if source == "scratchpad-sniper-shoot"
            or source == "native-trapper-shoot-time" or source == "anim-event-r11"
            or source == "anim-event-r11-hound-leap"
            or source == "scratchpad-plasma-shot" or source == "plasma-charge-estimate-r20" then return "predicted" end
        if source and source:find("kinematic", 1, true) then return "predicted" end
        return "heuristic"
    end

    function _fixed_step(native_only)
        local gs = Managers.state and Managers.state.game_session
        local step = gs and gs.fixed_time_step
        if type(step)=="number" and step>0 and step<=0.2 then return step end
        if not native_only then return 1 / 30 end
    end

    -- -------------------------------------------------------------------------
    -- V4.3.23 SmartGuard telemetry / adaptive BLOCK timing / intelligent UI guard
    -- -------------------------------------------------------------------------
    function mod._sg_game_revision()
        return tostring(rawget(_G, "LOCAL_CONTENT_REVISION") or "Unknown")
    end

    function mod._sg_hash_text(text)
        local h = 5381
        text = tostring(text or "")
        for i = 1, #text do
            h = (h * 33 + string.byte(text, i)) % 2147483647
        end
        return tostring(h)
    end

    function mod._sg_talent_signature(ctx, t, observed_profile, profile_observed)
        if mod._sg_build_sig_unit == (ctx and ctx.unit) and t - (mod._sg_build_sig_t or -100) < 1.0 then
            return mod._sg_build_sig or "none:0"
        end
        local profile = observed_profile
        if not profile_observed then profile = ctx and ctx.player and ctx.player:profile() or nil end
        local talents = profile and profile.talents or (ctx and ctx.player and ctx.player._profile and ctx.player._profile.talents) or nil
        local active = {}
        if type(talents) == "table" then
            for name, value in pairs(talents) do
                if value == true or value == 1 or (type(value) == "number" and value > 0) then
                    active[#active + 1] = tostring(name)
                end
            end
        end
        table.sort(active)
        local joined = table.concat(active, ";")
        local sig = mod._sg_hash_text(joined) .. ":" .. tostring(#active)
        mod._sg_build_sig_unit = ctx and ctx.unit or nil
        mod._sg_build_sig_t = t
        mod._sg_build_sig = sig
        return sig
    end

    function mod._sg_weapon_profile_key(ctx, ws, t)
        if not ctx or not ws or not ws.melee or not ws.template then return nil end
        local template_name = ws.template.name or ws.template.weapon_template or "unknown_melee"
        local profile = ctx.player and ctx.player:profile() or nil
        local loadout = profile and profile.loadout or nil
        local item = type(loadout) == "table" and loadout[ws.slot] or nil
        local gear_id = type(item) == "table" and (item.gear_id or item.gearId or item.uuid) or nil
        return table.concat({
            tostring(ctx.archetype or "unknown"),
            tostring(template_name),
            "gear=" .. tostring(gear_id or "template"),
            "tal=" .. mod._sg_talent_signature(ctx, t, profile, true),
            "schema=" .. tostring(CFG.BLOCK_TIMING_SCHEMA),
        }, "|")
    end

    function mod._sg_profiles()
        if mod._sg_block_profiles then return mod._sg_block_profiles end
        local stored = mod._smart_setting_get(CFG.BLOCK_PROFILE_SETTING)
        mod._sg_block_profiles = type(stored) == "table" and stored or {}
        return mod._sg_block_profiles
    end

    function mod._sg_percentile(samples, p)
        if type(samples) ~= "table" or #samples == 0 then return nil end
        local copy = {}
        for i = 1, #samples do
            local v = tonumber(samples[i])
            if v and v > 0 and v < 1 then copy[#copy + 1] = v end
        end
        if #copy == 0 then return nil end
        table.sort(copy)
        local idx = math.max(1, math.min(#copy, math.ceil(#copy * p)))
        return copy[idx]
    end

    function mod._sg_robust_p95(samples)
        if type(samples) ~= "table" or #samples == 0 then return nil end
        local copy = {}
        for i = 1, #samples do
            local v = tonumber(samples[i])
            if v and v > 0 and v < 1 then copy[#copy + 1] = v end
        end
        if #copy == 0 then return nil end
        table.sort(copy)
        -- With small populations a mathematical P95 is simply the single maximum. Ignore one
        -- isolated maximum until the population reaches 20; repeated slow values still move the
        -- second-highest value and therefore the model. Once mature, use the true P95.
        if #copy >= 5 and #copy < 20 then return copy[#copy - 1] end
        local idx = math.max(1, math.min(#copy, math.ceil(#copy * 0.95)))
        return copy[idx]
    end

    function mod._sg_profile_for(key, create)
        if not key then return nil end
        local profiles = mod._sg_profiles()
        local profile = profiles[key]
        if not profile and create then
            profile = {
                revision = mod._sg_game_revision(),
                samples = {},
                schema = CFG.BLOCK_TIMING_SCHEMA,
            }
            profiles[key] = profile
            mod._sg_profiles_dirty = true
        end
        return profile
    end

    function mod._sg_profile_source_stats(profile)
        if type(profile) ~= "table" then return nil, 0, nil, 0 end
        local manual = profile.manual_samples
        local smart = profile.smartguard_samples
        return mod._sg_robust_p95(manual), type(manual) == "table" and #manual or 0,
            mod._sg_robust_p95(smart), type(smart) == "table" and #smart or 0
    end

    function mod._sg_profile_observed_p95(profile)
        if type(profile) ~= "table" then return nil end
        local combined = mod._sg_robust_p95(profile.samples)
        local manual_p95, manual_n, smart_p95, smart_n = mod._sg_profile_source_stats(profile)
        -- Keep source populations separate diagnostically and take the slower credible source.
        -- This prevents a large number of very fast manual blocks from masking a slower
        -- synthetic SmartGuard path (or vice versa).
        local observed = combined
        if manual_n >= 4 and manual_p95 then observed = math.max(observed or 0, manual_p95) end
        if smart_n >= 4 and smart_p95 then observed = math.max(observed or 0, smart_p95) end
        return observed
    end

    function mod._sg_profile_stats(profile)
        local samples = profile and profile.samples or nil
        local p50 = mod._sg_percentile(samples, 0.50)
        local observed_p95 = mod._sg_profile_observed_p95(profile)
        local safe_p95 = profile and tonumber(profile.safe_p95) or nil
        return p50, safe_p95 or observed_p95, samples and #samples or 0
    end

    function mod._sg_profile_refresh_safe_p95(profile, replacing)
        if type(profile) ~= "table" then return end
        local observed = mod._sg_profile_observed_p95(profile)
        if not observed then return end
        local current = tonumber(profile.safe_p95)
        if replacing or not current then
            profile.safe_p95 = observed
        elseif observed > current then
            -- Slower = potentially dangerous: learn immediately.
            profile.safe_p95 = observed
        elseif #(profile.samples or {}) >= 20 then
            -- Faster = only relax very slowly, never one lucky sample at a time.
            profile.safe_p95 = math.max(observed, current - CFG.BLOCK_PROFILE_P95_DECAY)
        end
    end

    function mod._sg_append_bounded(list, value, limit)
        if type(list) ~= "table" then return end
        list[#list + 1] = value
        while #list > limit do table.remove(list, 1) end
    end

    function mod._sg_append_profile_sample(profile, source, elapsed)
        if type(profile) ~= "table" then return end
        profile.samples = type(profile.samples) == "table" and profile.samples or {}
        profile.manual_samples = type(profile.manual_samples) == "table" and profile.manual_samples or {}
        profile.smartguard_samples = type(profile.smartguard_samples) == "table" and profile.smartguard_samples or {}
        mod._sg_append_bounded(profile.samples, elapsed, CFG.BLOCK_PROFILE_MAX_SAMPLES)
        if source == "manual" then
            mod._sg_append_bounded(profile.manual_samples, elapsed, CFG.BLOCK_PROFILE_SOURCE_MAX_SAMPLES)
        else
            mod._sg_append_bounded(profile.smartguard_samples, elapsed, CFG.BLOCK_PROFILE_SOURCE_MAX_SAMPLES)
        end
        mod._sg_profile_refresh_safe_p95(profile, false)
    end

    function mod._sg_high_outlier(profile, elapsed)
        if type(profile) ~= "table" or #(profile.samples or {}) < CFG.BLOCK_OUTLIER_MIN_SAMPLES then return false end
        local reference = tonumber(profile.safe_p95) or mod._sg_profile_observed_p95(profile)
        if not reference then return false end
        local high = math.max(reference + CFG.BLOCK_OUTLIER_HIGH_ADD, reference * CFG.BLOCK_OUTLIER_HIGH_MULT)
        return elapsed > high, reference, high
    end

    function mod._sg_persistent_sample(profile, key, source, elapsed, bypass_outlier_filter)
        if type(profile) ~= "table" then return false end
        local samples = type(profile.samples) == "table" and profile.samples or {}
        profile.samples = samples

        if not bypass_outlier_filter then
            local is_high, reference = mod._sg_high_outlier(profile, elapsed)
            if is_high then
                    local now = _now()
                    mod._sg_outlier_candidates = mod._sg_outlier_candidates or {}
                    local bucket = mod._sg_outlier_candidates[key]
                    if type(bucket) ~= "table" or now - (bucket.last_t or -100) > CFG.BLOCK_OUTLIER_WINDOW then
                        bucket = { values = {}, sources = {}, last_t = now }
                        mod._sg_outlier_candidates[key] = bucket
                    end
                    bucket.last_t = now
                    bucket.values[#bucket.values + 1] = elapsed
                    bucket.sources[#bucket.sources + 1] = source
                    while #bucket.values > CFG.BLOCK_OUTLIER_CONFIRM do
                        table.remove(bucket.values, 1)
                        table.remove(bucket.sources, 1)
                    end
                    if #bucket.values < CFG.BLOCK_OUTLIER_CONFIRM then
                        mod._sg_flight_event(string.format("BLOCK persistent outlier quarantined src=%s %.3fs ref=%.3fs", source, elapsed, reference))
                        return false
                    end
                    -- Repeated slow samples are no longer a spike. Admit the whole confirmed
                    -- cluster so persistent P95 can move upward decisively, then clear quarantine.
                    for i = 1, #bucket.values do
                        mod._sg_append_profile_sample(profile, bucket.sources[i] or source, bucket.values[i])
                    end
                    mod._sg_outlier_candidates[key] = nil
                    mod._sg_flight_event(string.format("BLOCK persistent slowdown confirmed src=%s %.3fs ref=%.3fs", source, elapsed, reference))
                    return true
            end
        end

        mod._sg_append_profile_sample(profile, source, elapsed)
        return true
    end

    function mod._sg_flush_profiles(force)
        if not mod._sg_profiles_dirty then return end
        local t = _now()
        if not force and t - (mod._sg_profiles_last_save_t or -100) < CFG.BLOCK_PROFILE_SAVE_INTERVAL then return end
        mod._smart_setting_set(CFG.BLOCK_PROFILE_SETTING, mod._sg_profiles())
        mod._sg_profiles_dirty = false
        mod._sg_profiles_last_save_t = t
    end

    function mod._sg_session_reset()
        mod._sg_session_samples = {}
        mod._sg_session_sources = { manual = {}, smartguard = {} }
        mod._sg_session_margin = CFG.BLOCK_SESSION_MARGIN_INITIAL
        mod._sg_revalidation = {}
        mod._sg_outlier_candidates = {}
        mod._sg_current_profile_key = nil
        mod._sg_last_learned_profile_key = nil
        mod._sg_last_learned_profile_state = nil
        mod._sg_current_p50 = nil
        mod._sg_current_p95 = nil
        mod._sg_current_profile_n = 0
        mod._sg_current_profile_state = "none"
        mod._sg_block_pending = nil
        mod._sg_last_block_request_t = -100
        mod._sg_last_block_sample_source = nil
        -- V4.3.26 test telemetry for passive manual RMB learning. These are mission-local
        -- counters only; they never affect gameplay decisions or the persistent timing model.
        mod._sg_manual_rmb_seen_count = 0
        mod._sg_manual_armed_count = 0
        mod._sg_manual_confirmed_count = 0
        mod._sg_manual_profile_added_count = 0
        mod._sg_manual_timeout_count = 0
    end

    function _sg_ms(v)
        return type(v) == "number" and string.format("%.0fms", v * 1000) or "-"
    end

    function mod._sg_log_learning_summary(reason)
        if mod._sg_learning_summary_logged then return end
        if not mod._state_mission_combat then return end
        mod._sg_learning_summary_logged = true

        local sources = mod._sg_session_sources or {}
        local mission_manual = type(sources.manual) == "table" and sources.manual or {}
        local mission_smart = type(sources.smartguard) == "table" and sources.smartguard or {}
        local mission_manual_p50 = mod._sg_percentile(mission_manual, 0.50)
        local mission_manual_p95 = mod._sg_robust_p95(mission_manual)
        local summary_key = mod._sg_current_profile_key or mod._sg_last_learned_profile_key
        local summary_state = mod._sg_current_profile_key and mod._sg_current_profile_state or mod._sg_last_learned_profile_state
        local profile = summary_key and mod._sg_profile_for(summary_key, false) or nil
        local profile_manual_p95, profile_manual_n, profile_smart_p95, profile_smart_n = mod._sg_profile_source_stats(profile)
        local profile_p50, profile_p95, profile_n = mod._sg_profile_stats(profile)

        mod:info(
            "SmartDefense LEARNING SUMMARY [%s]: manual RMB seen=%d armed=%d confirmed=%d profile_added=%d timeout=%d | mission_manual=%d p50=%s p95=%s | profile=%s total=%d p50=%s p95=%s manual=%d/%s smart=%d/%s | mission_smart=%d margin=%.0fms",
            tostring(reason or "mission-exit"),
            tonumber(mod._sg_manual_rmb_seen_count) or 0,
            tonumber(mod._sg_manual_armed_count) or 0,
            tonumber(mod._sg_manual_confirmed_count) or 0,
            tonumber(mod._sg_manual_profile_added_count) or 0,
            tonumber(mod._sg_manual_timeout_count) or 0,
            #mission_manual, _sg_ms(mission_manual_p50), _sg_ms(mission_manual_p95),
            tostring(summary_state or "none"), tonumber(profile_n) or 0,
            _sg_ms(profile_p50), _sg_ms(profile_p95),
            tonumber(profile_manual_n) or 0, _sg_ms(profile_manual_p95),
            tonumber(profile_smart_n) or 0, _sg_ms(profile_smart_p95),
            #mission_smart, (tonumber(mod._sg_session_margin) or 0) * 1000
        )
    end

    -- V4.3.27 mission telemetry. These counters are diagnostic only and never influence
    -- threat scoring, action selection or persistent BLOCK learning. They intentionally split
    -- a dodge into request -> InputService fallback -> fixed-frame cache -> movement-state
    -- confirmation so a future log can identify the exact layer that dropped an emergency.
    function mod._sd_stats_reset()
        mod._sd_stats = {
            dodge_requests = 0, dodge_get_pulses = 0, dodge_cache_pulses = 0,
            dodge_confirmed = 0, dodge_expired = 0, manual_dodge_seen = 0,
            dodge_considered = 0, hard_dodge_considered = 0, hard_dodge_requests = 0, hard_360_requests = 0,
            dodge_no_request26 = 0, dodge_preconsider_veto26 = 0,
            dodge_reused26 = 0, dodge_redirect_slide26 = 0,
            hard_preempt_candidates = 0, hard_preempt_requests = 0, hard_latched_controls = 0, hard_unlatched_controls = 0,
            dodge_reject_cooldown = 0, dodge_reject_native_cooldown138 = 0,
            dodge_axes_committed138 = 0, dodge_axes_manual_priority138 = 0, dodge_axes_rejected138 = 0,
            elite140_dodge_preflight_veto = 0, elite140_dodge_commit_veto = 0,
            dodge_reject_tti = 0, dodge_reject_state = 0, dodge_reject_position = 0, dodge_reject_path = 0,
            horde_dodge_suppressed = 0, hard_critical_retries = 0, reload_dodge_requests = 0,
            mutant_idle_radial_suppressed = 0, mutant_blind_radial_active = 0,
            melee_windows = 0, melee_while_ranged = 0, horde_fallback_pulses = 0, block_rearm_suppressed = 0,
            block_considered = 0, block_no_plan = 0, block_too_late = 0, block_ready = 0, block_armed = 0,
            block_native_ack = 0, block_native_retry = 0, block_native_unconfirmed = 0,
            block_native_dodge_fallback = 0, block_native_dodge_confirmed = 0, block_guard_extended = 0, block_native_no_input = 0,
            guard_release_early = 0, guard_release_saved_ms = 0, guard_release_threat_return = 0,
            guard_release_native_stale = 0, guard_release_scan_lost = 0,
            block_no_plan_untargeted = 0, block_no_plan_unknown_timing = 0,
            block_no_plan_geometry = 0, block_no_plan_chain = 0, block_no_plan_ranged = 0,
            disabled_events = 0, ranged_push_requests = 0, voltaic_requests = 0,
            sniper_lock_armed = 0, sniper_beam_loss_candidates = 0,
        }
        mod._sd_injection_counts = {}
        mod._sd_last_disabler = nil
        mod._dodge_get_injected_until = -100
        mod._dodge_get_pulses_request = 0
        mod._dodge_cache_pulses_request = 0
        mod._dodge_get_logged = false
        mod._hard_dodge_retry_next_t = 0
        mod._sd_trace_current23 = nil
    end

    local diagnostic_events146 = {
        block_no_plan='NO_PLAN', block_too_late='LATE',
        block_ready='DEFENSE_PLAN', block_native_ack='NATIVE_START',
        block_native_unconfirmed='DEFENSE_RESULT',
        dodge_confirmed='NATIVE_START', dodge_expired='DEFENSE_RESULT',
        dodge_reject_native_cooldown138='NATIVE_COOLDOWN',
        horde_dodge_suppressed='HORDE_SUPPRESSED',
    }
    -- NEXT23 extends the existing Flight Recorder. Detailed defense evidence
    -- is opt-in through SmartDefense's existing Debug option (default false).
    -- Engine/account/session identifiers never enter the retained event data.
    function mod._sd_trace23(stage,rec,response,reason,extra)
        local owner=type(get_mod)=='function' and get_mod('SmartDefense') or nil
        if not owner or type(owner.get)~='function' or owner:get('debug')~=true
            or not _opt('flight_recorder',true) then return nil end
        local now=_now()
        if type(now)~='number' or now~=now then return nil end
        extra=extra or {}
        local current=mod._sd_trace_current23
        local generation=rec and (rec.action_start_t or rec.started_t)
        local sp=rec and rec.scratchpad
        local event=type(sp)=='table' and sp.attack_event or nil
        local deadline=type(sp)=='table' and sp.attack_duration or nil
        local index=type(sp)=='table' and sp.attack_index or nil
        local same=current and now>=current.at and now-current.at<=1.5
            and current.unit==(rec and rec.unit) and current.action==(rec and rec.action)
            and current.generation==generation and current.epoch==(mod._intent_epoch or 0)
            and current.event==event and current.deadline==deadline and current.index==index
        if not same then
            mod._sd_trace_seq23=(mod._sd_trace_seq23 or 0)+1
            current={id=mod._sd_trace_seq23,at=now,unit=rec and rec.unit,
                action=rec and rec.action,generation=generation,epoch=mod._intent_epoch or 0,
                event=event,deadline=deadline,index=index}
            mod._sd_trace_current23=current
        end
        local key=tostring(stage)..':'..tostring(response)..':'..tostring(reason)
        if current.last_key==key and now-(current.last_at or now)<.20 then return current.id end
        current.last_key,current.last_at=key,now
        local ctx=type(_local_player_ctx)=='function' and _local_player_ctx() or nil
        local ws=ctx and _weapon_state(ctx)
        local stamina=ctx and mod._sd_read_stamina and mod._sd_read_stamina(ctx.unit,now)
        local ds=ctx and type(_dodge_state)=='function' and _dodge_state(ctx) or nil
        local plan=mod._smart_melee_plan
        local left=rec and _remaining_defense_tti14617(rec,now)
        local manual=extra.manual_override
        if manual==nil then manual=mod._physical_rmb_held==true and 'MANUAL_RMB' or 'UNKNOWN' end
        if stage=='DEFENSE_PLANNED' then
            current.response=response
            current.weapon=ws and ws.template
            current.pre_context=ws and ws.action_context_id146
            current.pre_start=ws and ws.action_start_t
            current.clock_generation=ws and ws.clock_generation
            current.simulation_generation=ws and ws.action_simulation_generation
            current.parry_injections=tonumber((mod._sd_injection_counts or {}).parry) or 0
        end
        local e={schema=23,decision_id=current.id,episode_id=current.id,state=stage,
            episode_source=generation~=nil and 'NATIVE_ACTION_TOKEN' or
                (event~=nil and deadline~=nil and 'NATIVE_SCRATCHPAD_TOKEN' or 'LOCAL_OBSERVATION_ONLY'),
            at=now,at_domain='main',input_epoch=mod._intent_epoch or 0,
            family=rec and rec.family or 'UNKNOWN',native_action=rec and rec.action or 'UNKNOWN',
            native_phase=type(sp)=='table' and (sp.internal_state or sp.state) or rec and rec.phase or 'UNKNOWN',
            timestamp_source=rec and rec.timing_source or 'UNKNOWN',
            timestamp_domain=rec and rec.tti_domain or 'UNKNOWN',
            observed_at=rec and rec.tti_seen_t,tti=left,confidence=rec and rec.timing_confidence or 'UNKNOWN',
            selected=response or 'NO_ACTION',reason=reason or 'UNKNOWN',
            critical_attack=extra.critical_attack==true,block_ineffective=extra.block_ineffective==true,
            available=extra.available or response or 'UNKNOWN',rejected=extra.rejected or 'NOT_EVALUATED',
            stamina=stamina and stamina.value,dodge_factor=ds and ds.next_factor,
            native_resource_known=ds and ds.native_ready23,
            offense=plan and (plan.aim_action_name or plan.action_name) or 'UNKNOWN',
            offense_plan_id=plan and (plan.decision_id or plan.plan_id or plan.generation),
            weapon=ws and ws.template_name,player_action=ws and ws.action_name,
            manual_override=manual,
            core_input=stage=='INPUT_ACCEPTED' and 'ACCEPTED' or extra.core_input or 'UNKNOWN',
            native_started=stage=='NATIVE_DEFENSE_STARTED' or stage=='BLOCK_CONFIRMED' or stage=='PARRY_CONFIRMED',
            outcome='UNKNOWN',outcome_target=extra.outcome_target or 'UNKNOWN',
            damage_observed=extra.damage_observed==true}
        if stage=='BLOCK_CONFIRMED' or stage=='PARRY_CONFIRMED' then e.outcome=stage end
        if rec and not current.threat_observed and stage~='THREAT_OBSERVED' then
            current.threat_observed=true
            local observed={};for k,v in pairs(e)do observed[k]=v end
            observed.state,observed.selected,observed.reason='THREAT_OBSERVED','NO_ACTION','source-record-observed'
            observed.core_input,observed.native_started,observed.outcome='UNKNOWN',false,'UNKNOWN'
            observed.damage_observed=false
            mod._sg_flight_event(string.format('SD23 decision=%s state=THREAT_OBSERVED family=%s action=%s phase=%s confidence=%s',
                observed.decision_id,tostring(observed.family),tostring(observed.native_action),
                tostring(observed.native_phase),tostring(observed.confidence)),observed)
        end
        local text=string.format('SD23 decision=%s episode=%s state=%s response=%s family=%s action=%s phase=%s tti=%s clock=%s source=%s confidence=%s stamina=%s dodge=%s offense=%s manual=%s input=%s result=%s reason=%s rejected=%s critical_attack=%s block_ineffective=%s',
            e.decision_id,e.episode_id,tostring(e.state),tostring(e.selected),tostring(e.family),tostring(e.native_action),
            tostring(e.native_phase),tostring(e.tti),tostring(e.timestamp_domain),tostring(e.timestamp_source),tostring(e.confidence),
            tostring(e.stamina),tostring(e.dodge_factor),tostring(e.offense),tostring(e.manual_override),tostring(e.core_input),
            tostring(e.outcome),tostring(e.reason),tostring(e.rejected),tostring(e.critical_attack),tostring(e.block_ineffective))
        mod._sg_flight_event(text,e)
        return current.id
    end
    -- Observation only, sampled by the existing Flight Recorder. A native
    -- parry may finish between samples: missing stages then stay UNKNOWN.
    function mod._sd_trace_parry23(t,ctx,ws)
        local c=mod._sd_trace_current23
        if not c or c.response~='PARRY' or t<c.at or t-c.at>1.5
            or c.epoch~=(mod._intent_epoch or 0) or not ws or ws.template~=c.weapon
            or c.clock_generation~=ws.clock_generation or c.simulation_generation~=ws.action_simulation_generation then return end
        local owner=type(get_mod)=='function' and get_mod('SmartDefense') or nil
        if not owner or type(owner.get)~='function' or owner:get('debug')~=true then return end
        local rec=mod._threat_cache and mod._threat_cache[c.unit]
        if not rec or rec.action~=c.action then return end
        local sp=rec.scratchpad
        if c.generation~=(rec.action_start_t or rec.started_t)
            or c.event~=(type(sp)=='table' and sp.attack_event or nil)
            or c.deadline~=(type(sp)=='table' and sp.attack_duration or nil)
            or c.index~=(type(sp)=='table' and sp.attack_index or nil) then return end
        local count=tonumber((mod._sd_injection_counts or {}).parry) or 0
        if count>(c.parry_injections or count) and not c.accepted then
            c.accepted=true
            mod._sd_trace23('INPUT_ACCEPTED',rec,'PARRY','core-parry-injection-observed')
        end
        if not c.accepted then return end
        local settings=_current_action_settings(ws)
        local id=tonumber(ws.action_context_id146)
        local started=tonumber(ws.action_start_t)
        if settings and settings.parry_block==true and id and c.pre_context and id~=c.pre_context
            and started and c.pre_start and started>c.pre_start then
            if not c.native_started then
                c.native_started,c.native_context=true,id
                mod._sd_trace23('NATIVE_DEFENSE_STARTED',rec,'PARRY','native-parry-context-after-core-input',{core_input='ACCEPTED'})
            end
            local ud=ctx and _unit_data(ctx.unit)
            local ok,block=pcall(function()return ud and ud:read_component('block')end)
            if ok and block and block.has_blocked==true and c.native_context==id then
                if not c.block_observed then
                    c.block_observed=true
                    mod._sd_trace23('PARRY_CONFIRMED',rec,'PARRY','native-parry-has_blocked',{core_input='ACCEPTED'})
                end
                local mapping=settings.running_action_state_to_action_input
                local key=mapping and mapping.has_blocked and mapping.has_blocked.input_name
                local entry=key and settings.allowed_chain_actions and settings.allowed_chain_actions[key]
                local timing=mod._sms and mod._sms.action_timing
                if entry and entry.action_name and timing and timing.native_admission146 and timing.fixed_time
                    and timing.native_admission146(ws,ctx,key,entry.action_name,timing.fixed_time(ws))==true
                    and not c.riposte_available then
                    c.riposte_available,c.riposte_action=true,entry.action_name
                    mod._sd_trace23('RIPOSTE_AVAILABLE',rec,'COUNTER','native-has_blocked-transition-admitted')
                end
            end
        elseif c.riposte_available and ws.action_name==c.riposte_action and id and id~=c.native_context
            and not c.riposte_started then
            c.riposte_started=true
            mod._sd_trace23('RIPOSTE_STARTED',rec,'COUNTER','observed-native-riposte-action')
        end
    end
    function mod.smartdefense_decisions23()
        local result={}
        for _,entry in ipairs(mod._sg_flight_ring or {}) do
            if entry.defense23 then
                local copy={};for k,v in pairs(entry.defense23)do copy[k]=v end
                result[#result+1]=copy
            end
        end
        return result
    end
    function mod._sd_bump(name, amount)
        mod._sd_stats = mod._sd_stats or {}
        mod._sd_stats[name] = (tonumber(mod._sd_stats[name]) or 0) + (amount or 1)
        -- Optional, bounded diagnostics owned by SmartAiming's existing local
        -- logger. No new writer, user IDs, per-frame console spam or gameplay
        -- decisions. When disabled, only an O(1) key lookup is performed.
        local evt=diagnostic_events146[name]
        if evt and type(get_mod)=='function' then
            local aim=get_mod('SmartAiming')
            if aim and type(aim._live_event146)=='function' then
                aim._live_event146(evt,name,_now())
            end
        end
        if name=='dodge_cache_pulses' or name=='dodge_get_pulses' or name=='dodge_confirmed' then
            local rec=mod._threat_cache and mod._threat_cache[mod._dodge_request_unit]
            local pulses=(tonumber(mod._dodge_get_pulses_request) or 0)+(tonumber(mod._dodge_cache_pulses_request) or 0)
            if rec and pulses>0 then
                mod._sd_trace23(name=='dodge_confirmed' and 'NATIVE_DEFENSE_STARTED' or 'INPUT_ACCEPTED',
                    rec,'DODGE',name,{core_input='ACCEPTED'})
            end
        end
    end

    -- Persist only scalar/string diagnostics. Never retain engine unit/vector userdata here.
    -- The latch is deliberately short-lived: it explains a control-state transition after the
    -- attack leaf/target id disappears, but cannot become a stale source of future decisions.
    function mod._sd_latch_disabler(rec, t, decision, priority)
        if not rec or rec.hard_disabler ~= true then return end
        local now = tonumber(t) or _now()
        local new_priority = tonumber(priority) or (rec.committed and 4 or rec.preemptive and 3 or rec.target_me and 2 or 1)
        local old = mod._sd_last_disabler
        if old and now - (tonumber(old.t) or -100) <= CFG.DISABLER_LATCH_TTL
            and (tonumber(old.priority) or 0) > new_priority then
            return
        end
        mod._sd_last_disabler = {
            t = now, priority = new_priority,
            name = tostring(rec.name or "?"), family = tostring(rec.family or "?"), action = tostring(rec.action or "-"),
            distance = tonumber(rec.distance), tti = tonumber(rec.tti),
            target_me = rec.target_me == true, intersects = rec.intersects == true,
            spatial = tostring(rec.spatial_confidence or "-"), timing = tostring(rec.timing_confidence or "-"),
            runtime_committed = rec.runtime_committed == true, preemptive = rec.preemptive == true,
            decision = tostring(decision or "seen"),
        }
    end

    function mod._sd_note_dodge_decision(rec, decision, t)
        if rec and rec.hard_disabler then
            mod._sd_latch_disabler(rec, t, decision, 6)
        end
        if tostring(decision):find('reject',1,true) then
            mod._sd_trace23('UNKNOWN',rec,'NO_ACTION',decision,{rejected='DODGE',core_input='NOT_REQUESTED'})
        end
    end

    -- NEXT26: one terminal bucket per unsuccessful request evaluation.
    -- Counters are bounded by this fixed vocabulary. Detailed event capture
    -- stays in the existing Debug-off Flight Recorder, with its existing cap.
    -- Pre-consideration vetoes and reused requests are deliberately separate
    -- from considered-but-not-requested; this makes the summary reconcilable.
    local dodge_reason_keys26={'clock','expired','stale','disabled','inactive',
        'pending_other','not_local','rager_cleared','proximity_horde','native_resource',
        'native_movement','native_cooldown','synthetic_cooldown','tti','position',
        'path','terrain_unsafe','terrain_unknown','native_inadmissible','budget_deferred','manual_axes','axes_unknown','axes_invalid','other'}
    local dodge_reason_allowed26={}
    for _,key in ipairs(dodge_reason_keys26)do dodge_reason_allowed26[key]=true end
    function mod._sd_dodge_no_request26(rec,bucket,decision,now,considered)
        if not dodge_reason_allowed26[bucket]then bucket='other' end
        mod._sd_bump(considered and 'dodge_no_request26' or 'dodge_preconsider_veto26')
        mod._sd_bump('dodge_veto26_'..bucket)
        mod._sd_note_dodge_decision(rec,decision,now)
        if not tostring(decision):find('reject',1,true) then
            mod._sd_trace23('UNKNOWN',rec,'NO_ACTION',decision,{rejected='DODGE',core_input='NOT_REQUESTED'})
        end
        return false
    end

    function mod._sd_log_defense_summary(reason)
        if mod._sd_summary_logged then return end
        if not mod._state_mission_combat then return end
        mod._sd_summary_logged = true
        local st = mod._sd_stats or {}
        local inj = mod._sd_injection_counts or {}
        local contact50,sweeps={},{}
        for k,v in pairs(st) do
            if type(k)=="string" and k:sub(1,19)=="gauntlet_receipt50_" then
                contact50[#contact50+1]=k:sub(20).."="..tostring(v)
            elseif type(k)=="string" and k:sub(1,17)=="sweep_receipt143_" then
                sweeps[#sweeps+1]=k:sub(18).."="..tostring(v)
            end
        end
        table.sort(sweeps)
        if #sweeps>0 then mod:info("SMARTCONTACT143 %s damage_outcome=UNKNOWN",table.concat(sweeps," ")) end
        table.sort(contact50)
        if #contact50>0 then mod:info("SMARTCONTACT50 %s damage_outcome=UNKNOWN",table.concat(contact50," ")) end
        -- DEV27 R01-CONTACT funnel: offer -> HOLD -> input -> exact native
        -- start (frame observer, or the sweep receipt that consumed it) ->
        -- receipt. Input delivery never certifies a start, contact or damage.
        local tpl27={}
        for k,v in pairs(st) do
            if type(k)=="string" and k:sub(1,20)=="contact_offer_tpl27_" then tpl27[#tpl27+1]=k:sub(21).."="..tostring(v) end
        end
        table.sort(tpl27)
        mod:info("SMARTCONTACT_FUNNEL27 [%s] sweep[offer=%d hold=%d input=%d frame_start=%d receipt_start=%d unobserved=%d] gauntlet[offer=%d hold=%d input=%d frame_start=%d receipt_start=%d unobserved=%d] offers[%s] damage_outcome=UNKNOWN",
            tostring(reason or "mission-exit"),
            tonumber(st.sweep_contact_offer143) or 0,tonumber(st.bash_hold143) or 0,
            tonumber(st.sweep_contact_input143) or 0,tonumber(st.sweep_contact_native_start143) or 0,
            tonumber(st.sweep_receipt143_started) or 0,tonumber(st.sweep_native_start_unobserved143) or 0,
            tonumber(st.gauntlet_contact_offer49) or 0,tonumber(st.gauntlet_press_hold49) or 0,
            tonumber(st.gauntlet_contact_input49) or 0,tonumber(st.gauntlet_contact_native_start49) or 0,
            tonumber(st.gauntlet_receipt50_started) or 0,tonumber(st.gauntlet_native_start_unobserved49) or 0,
            table.concat(tpl27,","))
        -- DEV27 22 / C01: owned HOLD kept over a budget-deferred comparison,
        -- and how a held route ended without a release (native cancel proof
        -- or an unqualified handoff). None of these is a hit.
        mod:info("SMARTCONTACT_HOLD27 [%s] bash[deferred=%d cancel=%d cancel_observed=%d handoff=%d] gauntlet[deferred=%d cancel=%d cancel_observed=%d handoff=%d forced_start=%d]",
            tostring(reason or "mission-exit"),
            tonumber(st.bash_hold_deferred27) or 0,tonumber(st.bash_cancel143) or 0,
            tonumber(st.bash_cancel_observed143) or 0,tonumber(st.bash_handoff_unqualified143) or 0,
            tonumber(st.gauntlet_hold_deferred27) or 0,tonumber(st.gauntlet_cancel_native49) or 0,
            tonumber(st.gauntlet_cancel_observed49) or 0,tonumber(st.gauntlet_handoff_unqualified49) or 0,
            tonumber(st.gauntlet_contact_forced_start49) or 0)
        -- DEV27 1: Gauntlet offers that needed the half-weight close blast
        -- (aborting hit, ammunition, center mass in the minimum close radius).
        mod:info("SMARTCONTACT_BLAST27 [%s] gauntlet_offers=%d blast_priced_offers=%d damage_outcome=UNKNOWN",
            tostring(reason or "mission-exit"),tonumber(st.gauntlet_contact_offer49) or 0,
            tonumber(st.gauntlet_blast_offer27) or 0)
        -- DEV27 3: offensive contact evaluations refused because a damaging
        -- kill would detonate a poxburster on us (frames, not offers).
        mod:info("SMARTCONTACT_BURSTER27 [%s] target_refusals=%d near_blast_refusals=%d unknown_refusals=%d",
            tostring(reason or "mission-exit"),tonumber(st.contact_burster_target27) or 0,
            tonumber(st.contact_burster_near27) or 0,tonumber(st.contact_burster_unknown27) or 0)
        mod:info("SMARTMELEE49 [%s] aggressive=%s finish_sweep_frames=%d confirmed_stagger_clear_samples=%d early_release_decisions=%d guaranteed_stagger=NOT_ASSUMED native_guard_floor=preserved",
            tostring(reason or "mission-exit"), tostring(mod._smart_setting_get("smart_melee_aggressive_v49") ~= false),
            tonumber(st.melee49_finish_sweep) or 0, tonumber(st.melee49_confirmed_stagger_clear) or 0,
            tonumber(st.melee49_guard_release) or 0)
        local finish_reasons={"disabled_setting","inactive_mode","manual_block","no_melee","no_threat","defense_owned",
            "native_action_unknown","damage_window_unknown","window_ended","window_too_long","geometry",
            "other_threat","other_threat_unknown","hard_threat","blockability","not_soft","chain_wait_unknown",
            "timing_unknown","timing_budget","policy_unknown"}
        local finish_counts={}
        for _,key in ipairs(finish_reasons) do finish_counts[#finish_counts+1]="rejected_"..key.."="..tostring(st["melee49_finish_rejected_"..key] or 0) end
        mod:info("SMARTMELEE49 R8 calls=%d eligible=%d accepted=%d skipped_hold=%d skipped_runtime=%d %s",
            st.melee49_finish_calls or 0,st.melee49_finish_eligible or 0,st.melee49_finish_sweep or 0,
            st.melee49_finish_skipped_hold or 0,st.melee49_finish_skipped_runtime or 0,table.concat(finish_counts," "))
        local mode137={}
        local prefix137="melee49_finish_mode137_"
        for k,v in pairs(st) do
            if type(k)=="string" and k:sub(1,#prefix137)==prefix137 then
                mode137[#mode137+1]=k:sub(#prefix137+1).."="..tostring(v)
            end
        end
        table.sort(mode137)
        mod:info("SMARTMELEE49 OWNERSHIP137 %s",table.concat(mode137," "))
        mod:info("SMARTDEFENSE 4.5.44 dodge_pending_reused=%d original_deadline_preserved=true", tonumber(st.dodge_pending_reused) or 0)
        mod:info("SMARTDODGE138 [%s] axes_committed=%d manual_priority=%d axes_rejected=%d native_cd_rejected=%d synthetic_post_lock_rejected=%d native_started=%d expired=%d",
            tostring(reason or "mission-exit"), tonumber(st.dodge_axes_committed138) or 0,
            tonumber(st.dodge_axes_manual_priority138) or 0, tonumber(st.dodge_axes_rejected138) or 0,
            tonumber(st.dodge_reject_native_cooldown138) or 0, tonumber(st.dodge_reject_cooldown) or 0,
            tonumber(st.dodge_confirmed) or 0, tonumber(st.dodge_expired) or 0)
        mod:info("SMARTELITE140 [%s] dodge_preflight_veto=%d dodge_commit_veto=%d attempts=%d native_started=%d expired=%d",
            tostring(reason or "mission-exit"),
            tonumber(st.elite140_dodge_preflight_veto) or 0,
            tonumber(st.elite140_dodge_commit_veto) or 0,
            tonumber(st.dodge_requests) or 0,
            tonumber(st.dodge_confirmed) or 0,
            tonumber(st.dodge_expired) or 0)
        local dodge58,seen58={},{}
        for key,value in pairs(st) do
            if type(key)=='string' and key:sub(1,8)=='dodge58_' then
                local name=key:sub(9)
                dodge58[#dodge58+1]=name..'='..tostring(value);seen58[name]=true
            end
        end
        for _,name in ipairs({'preflight','commit','getter','corridor_probe','cache_hit','player_floor_fallback',
            'alternative_direction','fixed_delivered','getter_delivered','requests_with_input','input_emitted','native_confirmed',
            'candidate_terrain_unsafe','candidate_terrain_unknown','terminal_manual_axes','terminal_native_inadmissible',
            'terminal_expired','terminal_budget_deferred'}) do
            if not seen58[name] then dodge58[#dodge58+1]=name..'=0' end
        end
        table.sort(dodge58)
        mod:info('SMARTDODGE58 [%s] %s optional_budget_gate=none attribution=attempts-not-attacks',tostring(reason or 'mission-exit'),table.concat(dodge58,' '))
        local reasons26={}
        for _,key in ipairs(dodge_reason_keys26)do
            local n=tonumber(st['dodge_veto26_'..key]) or 0
            if n>0 then reasons26[#reasons26+1]=key..'='..tostring(n) end
        end
        mod:info('SMARTDEFENSE_NEXT26 [%s] considered=%d new_request=%d reused=%d slide_redirect=%d no_request=%d preconsider_veto=%d critical_guard[candidate=%d requested=%d] reasons[%s] attribution=attempts-not-attacks effect=UNKNOWN',
            tostring(reason or 'mission-exit'),tonumber(st.dodge_considered) or 0,
            tonumber(st.dodge_requests) or 0,tonumber(st.dodge_reused26) or 0,
            tonumber(st.dodge_redirect_slide26) or 0,tonumber(st.dodge_no_request26) or 0,
            tonumber(st.dodge_preconsider_veto26) or 0,tonumber(st.critical_guard_considered26) or 0,
            tonumber(st.critical_guard_dodge_requested26) or 0,table.concat(reasons26,','))
        mod:info(
            "SmartDefense DEFENSE SUMMARY [%s]: dodge considered=%d request=%d hard=%d 360=%d preempt[candidate=%d request=%d] get=%d cache=%d confirmed=%d expired=%d manual=%d reject[cool=%d tti=%d state=%d pos=%d path=%d] horde_suppressed=%d hard_retry=%d reload-dodge=%d | melee windows=%d fallback_pulse=%d rearm_wait=%d ranged_weapon=%d block[consider=%d no_plan=%d late=%d ready=%d armed=%d inject=%d chat=%d] parry=%d hound-push=%d melee-push=%d counter-push=%d counter-attack=%d ranged-push=%d slide=%d Voltaic-F=%d Doctrine-F=%d disabled=%d latch[yes=%d no=%d] | ranged_push_req=%d Voltaic_req=%d Doctrine_req=%d med-stimm-veto=%d shotgun-special[req=%d inject=%d one-shot-skip=%d low-value-skip=%d unknown-skip=%d] rager-redodge-skip=%d hound-recovery-skip=%d sniper-lock[armed=%d beam-loss=%d] | guard-v37[ack=%d retry=%d unconfirmed=%d dodge_failover=%d dodge_ack=%d sustained=%d no_input=%d no_plan_untargeted=%d no_plan_unknown_timing=%d no_plan_geometry=%d no_plan_chain=%d no_plan_ranged=%d] | guard-v38[early=%d saved_ms=%d threat_return=%d native_stale=%d scan_lost=%d last_terminal=%s]",
            tostring(reason or "mission-exit"),
            tonumber(st.dodge_considered) or 0, tonumber(st.dodge_requests) or 0, tonumber(st.hard_dodge_requests) or 0, tonumber(st.hard_360_requests) or 0,
            tonumber(st.hard_preempt_candidates) or 0, tonumber(st.hard_preempt_requests) or 0,
            tonumber(st.dodge_get_pulses) or 0, tonumber(st.dodge_cache_pulses) or 0, tonumber(st.dodge_confirmed) or 0,
            tonumber(st.dodge_expired) or 0, tonumber(st.manual_dodge_seen) or 0,
            tonumber(st.dodge_reject_cooldown) or 0, tonumber(st.dodge_reject_tti) or 0, tonumber(st.dodge_reject_state) or 0, tonumber(st.dodge_reject_position) or 0, tonumber(st.dodge_reject_path) or 0,
            tonumber(st.horde_dodge_suppressed) or 0, tonumber(st.hard_critical_retries) or 0, tonumber(st.reload_dodge_requests) or 0,
            tonumber(st.melee_windows) or 0, tonumber(st.horde_fallback_pulses) or 0, tonumber(st.block_rearm_suppressed) or 0, tonumber(st.melee_while_ranged) or 0,
            tonumber(st.block_considered) or 0, tonumber(st.block_no_plan) or 0, tonumber(st.block_too_late) or 0, tonumber(st.block_ready) or 0, tonumber(st.block_armed) or 0, tonumber(inj.block) or 0, tonumber(inj["chat-block"]) or 0,
            tonumber(inj.parry) or 0, tonumber(inj["hound-push"]) or 0, tonumber(inj["melee-push"]) or 0, tonumber(inj["melee-counter-push"]) or 0, tonumber(inj["melee-counter-attack"]) or 0, tonumber(inj["ranged-push"]) or 0,
            tonumber(inj.slide) or 0, tonumber(inj["Voltaic-F"]) or 0, tonumber(inj["Doctrine-F"]) or 0, tonumber(st.disabled_events) or 0,
            tonumber(st.hard_latched_controls) or 0, tonumber(st.hard_unlatched_controls) or 0,
            tonumber(st.ranged_push_requests) or 0, tonumber(st.voltaic_requests) or 0, tonumber(st.doctrine_requests) or 0,
            tonumber(st.med_stimm_medicae_veto) or 0,
            tonumber(st.shotgun_special_requests) or 0, tonumber(st.shotgun_special_injected) or 0,
            tonumber(st.shotgun_special_skip_normal_oneshot) or 0, tonumber(st.shotgun_special_skip_low_value) or 0,
            tonumber(st.shotgun_special_skip_unknown_value) or 0, tonumber(st.rager_redodge_suppressed) or 0,
            tonumber(st.hound_recovery_suppressed) or 0,
            tonumber(st.sniper_lock_armed) or 0, tonumber(st.sniper_beam_loss_candidates) or 0,
            tonumber(st.block_native_ack) or 0, tonumber(st.block_native_retry) or 0,
            tonumber(st.block_native_unconfirmed) or 0, tonumber(st.block_native_dodge_fallback) or 0,
            tonumber(st.block_native_dodge_confirmed) or 0, tonumber(st.block_guard_extended) or 0, tonumber(st.block_native_no_input) or 0,
            tonumber(st.block_no_plan_untargeted) or 0,
            tonumber(st.block_no_plan_unknown_timing) or 0, tonumber(st.block_no_plan_geometry) or 0,
            tonumber(st.block_no_plan_chain) or 0, tonumber(st.block_no_plan_ranged) or 0,
            tonumber(st.guard_release_early) or 0, tonumber(st.guard_release_saved_ms) or 0,
            tonumber(st.guard_release_threat_return) or 0, tonumber(st.guard_release_native_stale) or 0,
            tonumber(st.guard_release_scan_lost) or 0,tostring(mod._sd_block_cancel146 or "-")
        )
        mod:info("SMARTDEFENSE ANIM_ATTACK_R11 [%s] events=%d interrupted=%d threats=%d dormant_suppressed_r10=%d hound_leaps=%d hound_leap_ended=%d horde_pressure_dodge=%d source=anim_db+live_breed_actions",
            tostring(reason or "mission-exit"),tonumber(st.anim_attack_events_r11) or 0,
            tonumber(st.anim_attack_interrupted_r11) or 0,tonumber(st.anim_attack_threats_r11) or 0,
            tonumber(st.dormant_defense_suppressed_r10) or 0,tonumber(st.hound_leap_events_r11) or 0,
            tonumber(st.hound_leap_ended_r11) or 0,tonumber(st.horde_dodge_pressure_r11) or 0)
        mod:info("SMARTPUSH_BRANCH27 [%s] ranged_push_req=%d inner=%d outer=%d weak=%d stamina_unknown=%d sweep_route=%d effect=UNKNOWN",
            tostring(reason or "mission-exit"),tonumber(st.ranged_push_requests) or 0,
            tonumber(st.ranged_push_branch27_inner) or 0,tonumber(st.ranged_push_branch27_outer) or 0,
            tonumber(st.ranged_push_branch27_weak) or 0,tonumber(st.ranged_push_branch27_unknown) or 0,
            tonumber(st.ranged_push_branch27_route) or 0)
        mod:info("SMARTBLOCK_R6 [%s] too_late=%d late_attempt=%d native_ack=%d note=late-forecast-still-guards-when-native-chain-admits-block",
            tostring(reason or "mission-exit"),tonumber(st.block_too_late) or 0,
            tonumber(st.block_late_attempt_r6) or 0,tonumber(st.block_native_ack) or 0)
        local cover=mod._sd_cover72 and mod._sd_cover72.stats or {}
        mod:info("SMARTCOVER72 [%s] probes=%d blocked_samples=%d suppressed=%d confirm_wait=%d cache=%d unknown=%d budget=%d camera_fov_gate=false",
            tostring(reason or "mission-exit"), tonumber(cover.probes) or 0,
            tonumber(cover.blocked_samples) or 0, tonumber(cover.suppressed) or 0,
            tonumber(cover.not_ready) or 0,tonumber(cover.cache_hits) or 0,
            tonumber(cover.unknown) or 0,tonumber(cover.budget) or 0)
        mod:info("SMARTSPECIAL61 [%s] shotgun_pre_core_special_edges=%d shotgun_core_auto_requests=%d shotgun_core_auto_injections=%d shockmaul_pre_core_special_edges=%d attribution=pre_core_not_proven_manual injected_not_proven_loaded",
            tostring(reason or 'mission-exit'),tonumber(st.special61_shotgun_pre_core_edge) or 0,
            tonumber(st.shotgun_special_requests) or 0,tonumber(st.shotgun_special_injected) or 0,
            tonumber(st.special61_maul_pre_core_edge) or 0)
        mod:info("SmartDefense MUTANT v39 [%s]: idle_radius_suppressed=%d active_close_approach=%d (real native charge never suppressed)",
            tostring(reason or "mission-exit"),
            tonumber(st.mutant_idle_radial_suppressed) or 0,
            tonumber(st.mutant_blind_radial_active) or 0)
    end

    function mod._sd_status_tick(t, ctx)
        if not ctx then return end
        local ude = _unit_data(ctx.unit)
        local character_state = ude and ude:read_component("character_state") or nil
        if not character_state then return end

        local state_name = tostring(character_state.state_name or "?")
        local state_lower = state_name:lower()
        local disabled = PlayerUnitStatus.is_disabled(character_state) == true
        -- is_disabled() can become true only after the useful evade window (for example a
        -- catapult/throw state). Also watch explicit specialist-control state names so telemetry
        -- records the earliest client-visible transition rather than only the aftermath.
        local explicit_control = disabled
            or state_lower:find("pounc", 1, true) ~= nil
            or state_lower:find("netted", 1, true) ~= nil
            or state_lower:find("mutant", 1, true) ~= nil
            or state_lower:find("catapult", 1, true) ~= nil
            or state_lower:find("grab", 1, true) ~= nil
            or state_lower:find("consumed", 1, true) ~= nil
        local control_transition = explicit_control and state_name ~= mod._sd_prev_control_state_name

        if control_transition then
            mod._sd_bump("disabled_events")
            local hard = mod._summary and mod._summary.hard or nil
            local top = mod._summary and mod._summary.immediate or nil
            local rec = hard or top
            local latch = mod._sd_last_disabler
            local latch_age = latch and (t - (tonumber(latch.t) or t)) or nil
            local latch_valid = latch_age and latch_age >= 0 and latch_age <= CFG.DISABLER_LATCH_TTL
            if latch_valid then mod._sd_bump("hard_latched_controls") else mod._sd_bump("hard_unlatched_controls") end

            local function age58(record)
                local clock=mod.smart_time
                if not record or record.unit~=ctx.unit or type(record.at)~='number' or record.at~=record.at or record.at==math.huge or record.at==-math.huge
                    or t<record.at or (clock and (record.generation~=clock:generation()
                    or record.simulation~=clock:simulation_generation())) then return '-' end
                return string.format('%.3f',t-record.at)
            end
            mod:info('SMARTDODGE58 CONTROL state=%s request_age=%s input_age=%s confirmed_age=%s (main clock; not causality)',
                state_name,age58(mod._sd_dodge_last_requested58),age58(mod._sd_dodge_last_emitted58),age58(mod._sd_last_dodge18))
            mod:info(
                "DISABLE/CONTROL STATE ENTERED: state=%s status_disabled=%s current=%s/%s TTI=%s target=%s spatial=%s | latched=%s/%s age=%s action=%s dist=%s TTI=%s target=%s spatial=%s timing=%s runtime=%s preempt=%s decision=%s | last_dodge_request_age=%.3f",
                state_name, tostring(disabled), tostring(rec and rec.name or "none"),
                tostring(rec and rec.family or "none"), rec and rec.tti and string.format("%.3f", rec.tti) or "-",
                tostring(rec and rec.target_me or false), tostring(rec and rec.spatial_confidence or "-"),
                tostring(latch_valid and latch.name or "none"), tostring(latch_valid and latch.family or "none"),
                latch_valid and string.format("%.3f", latch_age) or "-", tostring(latch_valid and latch.action or "-"),
                latch_valid and latch.distance and string.format("%.2f", latch.distance) or "-",
                latch_valid and latch.tti and string.format("%.3f", latch.tti) or "-",
                tostring(latch_valid and latch.target_me or false), tostring(latch_valid and latch.spatial or "-"),
                tostring(latch_valid and latch.timing or "-"), tostring(latch_valid and latch.runtime_committed or false),
                tostring(latch_valid and latch.preemptive or false), tostring(latch_valid and latch.decision or "-"),
                t - (mod._dodge_request_t or -100)
            )
            if latch_valid then
                mod._sg_flight_event(string.format(
                    "control=%s disabled=%s latched=%s/%s age=%.3f decision=%s",
                    state_name, tostring(disabled), tostring(latch.family), tostring(latch.name),
                    latch_age, tostring(latch.decision)
                ))
            else
                mod._sg_flight_event(string.format("control=%s disabled=%s no recent disabler latch", state_name, tostring(disabled)))
            end
            mod._sg_flight_dump("player entered disabled/control state")
        end
        mod._sd_prev_control_state_name = state_name
        mod._sd_prev_disabled = disabled
    end

    function mod._sg_prepare_block_profile(ctx, ws, t)
        if not _opt("adaptive_block_timing", true) or not ctx or not ws or not ws.melee then
            mod._sg_current_profile_key = nil
            mod._sg_current_p50 = nil
            mod._sg_current_p95 = nil
            mod._sg_current_profile_n = 0
            mod._sg_current_profile_state = "off"
            return
        end
        local key = mod._sg_weapon_profile_key(ctx, ws, t)
        if not key then return end
        local profile = mod._sg_profile_for(key, true)
        -- Backward-compatible migration of V4.3.23 numeric-only profiles. They remain useful
        -- immediately; source-specific populations are filled only by new samples.
        if profile.safe_p95 == nil then
            profile.safe_p95 = mod._sg_profile_observed_p95(profile)
        end
        local p50, p95, n = mod._sg_profile_stats(profile)
        local revision = mod._sg_game_revision()
        local same_revision = tostring(profile.revision or "") == revision
        local state
        if same_revision and n >= CFG.BLOCK_PROFILE_MIN_SAMPLES then
            state = "verified"
        elseif not same_revision and n >= CFG.BLOCK_PROFILE_MIN_SAMPLES then
            state = "stale"
        else
            state = "learning"
        end
        if mod._sg_current_profile_key ~= key then
            if mod._sg_current_profile_key and _opt("flight_recorder", true) then
                mod._sg_flight_event("build/weapon profile changed")
            end
            mod._sg_current_profile_key = key
        end
        mod._sg_current_p50 = p50
        mod._sg_current_p95 = p95
        mod._sg_current_profile_n = n
        mod._sg_current_profile_state = state
    end

    function mod._sg_effective_block_latency()
        if not _opt("adaptive_block_timing", true) then return nil end
        -- Do not let a tiny bootstrap population steer gameplay. Until eight clean samples exist,
        -- runtime action-chain timings plus the static safety floor remain authoritative.
        if (tonumber(mod._sg_current_profile_n) or 0) < CFG.BLOCK_PROFILE_MIN_SAMPLES then return nil end
        local p95 = tonumber(mod._sg_current_p95)
        if not p95 then return nil end
        local margin = tonumber(mod._sg_session_margin) or CFG.BLOCK_SESSION_MARGIN_INITIAL
        if mod._sg_current_profile_state == "stale" then
            margin = math.max(margin, CFG.BLOCK_PROFILE_STALE_EXTRA)
        end
        return p95 + margin
    end

    function mod._sg_update_session_margin()
        local samples = mod._sg_session_samples or {}
        local sources = mod._sg_session_sources or {}
        local p95 = mod._sg_robust_p95(samples)
        local manual_p95 = mod._sg_robust_p95(sources.manual)
        local smart_p95 = mod._sg_robust_p95(sources.smartguard)
        if manual_p95 and #(sources.manual or {}) >= 3 then p95 = math.max(p95 or 0, manual_p95) end
        if smart_p95 and #(sources.smartguard or {}) >= 3 then p95 = math.max(p95 or 0, smart_p95) end
        local p50 = tonumber(mod._sg_current_p50)
        if not p95 or not p50 then return end
        local target = math.clamp(p95 - p50 + CFG.BLOCK_SESSION_SAFETY, CFG.BLOCK_SESSION_MARGIN_MIN, CFG.BLOCK_SESSION_MARGIN_MAX)
        local current = tonumber(mod._sg_session_margin) or CFG.BLOCK_SESSION_MARGIN_INITIAL
        if target > current then
            -- One lag spike may make this mission safer, but may not throw the margin straight
            -- to its maximum. Repeated slow samples can still step it up rapidly.
            current = math.min(target, current + CFG.BLOCK_SESSION_MARGIN_STEP_UP_MAX)
        elseif #samples >= 20 then
            current = math.max(target, current - CFG.BLOCK_SESSION_MARGIN_DECAY)
        end
        mod._sg_session_margin = current
    end

    function mod._sg_record_block_sample(pending, elapsed)
        if not pending or type(elapsed) ~= "number" or elapsed <= 0.003 or elapsed > CFG.BLOCK_SAMPLE_TIMEOUT then return end
        if pending.key ~= mod._sg_current_profile_key then return end
        local source = pending.source == "manual" and "manual" or "smartguard"
        local profile = mod._sg_profile_for(pending.key, true)
        if not profile then return end
        local _, profile_manual_before = mod._sg_profile_source_stats(profile)
        if source == "manual" then
            mod._sg_manual_confirmed_count = (tonumber(mod._sg_manual_confirmed_count) or 0) + 1
        end
        local revision = mod._sg_game_revision()
        profile.samples = type(profile.samples) == "table" and profile.samples or {}

        -- Current-mission learning is robust against one-off stalls. A high spike gets exactly
        -- one immediate +step safety bump, but is not left inside session P95 where the same
        -- single spike could raise the margin again on every following normal sample. Repeated
        -- slow observations each contribute another step and are eventually admitted persistently.
        local same_revision = tostring(profile.revision or "") == revision
        local session_high_spike = false
        if same_revision then session_high_spike = mod._sg_high_outlier(profile, elapsed) == true end
        if session_high_spike then
            local current = tonumber(mod._sg_session_margin) or CFG.BLOCK_SESSION_MARGIN_INITIAL
            mod._sg_session_margin = math.min(CFG.BLOCK_SESSION_MARGIN_MAX, current + CFG.BLOCK_SESSION_MARGIN_STEP_UP_MAX)
        else
            mod._sg_append_bounded(mod._sg_session_samples, elapsed, CFG.BLOCK_PROFILE_MAX_SAMPLES)
            mod._sg_session_sources = mod._sg_session_sources or { manual = {}, smartguard = {} }
            local source_list = mod._sg_session_sources[source]
            if type(source_list) ~= "table" then source_list = {}; mod._sg_session_sources[source] = source_list end
            mod._sg_append_bounded(source_list, elapsed, CFG.BLOCK_PROFILE_SOURCE_MAX_SAMPLES)
        end

        if not same_revision and #profile.samples >= CFG.BLOCK_PROFILE_MIN_SAMPLES then
            local validation = mod._sg_revalidation[pending.key]
            if type(validation) ~= "table" then
                validation = { values = {}, sources = {} }
                mod._sg_revalidation[pending.key] = validation
            end
            validation.values[#validation.values + 1] = elapsed
            validation.sources[#validation.sources + 1] = source
            if #validation.values >= CFG.BLOCK_REVALIDATE_SAMPLES then
                local old_p95 = tonumber(profile.safe_p95) or mod._sg_profile_observed_p95(profile) or elapsed
                local new_p95 = mod._sg_robust_p95(validation.values) or elapsed
                if math.abs(new_p95 - old_p95) <= CFG.BLOCK_REVALIDATE_TOLERANCE then
                    for i = 1, #validation.values do
                        mod._sg_persistent_sample(profile, pending.key, validation.sources[i] or source, validation.values[i], true)
                    end
                else
                    profile.samples = {}
                    profile.manual_samples = {}
                    profile.smartguard_samples = {}
                    profile.safe_p95 = nil
                    for i = 1, #validation.values do
                        mod._sg_persistent_sample(profile, pending.key, validation.sources[i] or source, validation.values[i], true)
                    end
                    mod._sg_profile_refresh_safe_p95(profile, true)
                    mod._sg_flight_event(string.format("stale BLOCK profile replaced old=%.3f new=%.3f", old_p95, new_p95))
                end
                profile.revision = revision
                mod._sg_revalidation[pending.key] = nil
                mod._sg_profiles_dirty = true
            end
        else
            local accepted = mod._sg_persistent_sample(profile, pending.key, source, elapsed, false)
            if accepted then
                profile.revision = revision
                mod._sg_profiles_dirty = true
            end
        end

        local p50, p95, n = mod._sg_profile_stats(profile)
        mod._sg_current_p50, mod._sg_current_p95, mod._sg_current_profile_n = p50, p95, n
        if tostring(profile.revision or "") ~= revision and #(profile.samples or {}) >= CFG.BLOCK_PROFILE_MIN_SAMPLES then
            mod._sg_current_profile_state = "stale"
        else
            mod._sg_current_profile_state = (#(profile.samples or {}) >= CFG.BLOCK_PROFILE_MIN_SAMPLES) and "verified" or "learning"
        end
        mod._sg_last_block_sample_source = source
        mod._sg_last_learned_profile_key = pending.key
        mod._sg_last_learned_profile_state = mod._sg_current_profile_state
        mod._sg_update_session_margin()

        local manual_p95, manual_n = mod._sg_profile_source_stats(profile)
        local added = math.max(0, (tonumber(manual_n) or 0) - (tonumber(profile_manual_before) or 0))
        mod._sg_manual_profile_added_count = (tonumber(mod._sg_manual_profile_added_count) or 0) + added

        if source == "manual" then
            local mission_manual = mod._sg_session_sources and mod._sg_session_sources.manual or {}
            local mission_p50 = mod._sg_percentile(mission_manual, 0.50)
            local mission_p95 = mod._sg_robust_p95(mission_manual)
            mod:info(
                "Manual BLOCK learned: latency=%s | mission confirmed=%d stored=%d p50=%s p95=%s | profile manual=%d p95=%s state=%s",
                _sg_ms(elapsed), tonumber(mod._sg_manual_confirmed_count) or 0,
                tonumber(mod._sg_manual_profile_added_count) or 0,
                _sg_ms(mission_p50), _sg_ms(mission_p95),
                tonumber(manual_n) or 0, _sg_ms(manual_p95), tostring(mod._sg_current_profile_state or "none")
            )
        end
    end

    function _is_block_action_name(name)
        local a = tostring(name or "")
        if a == "action_block" then return true end
        -- Patch-tolerant confirmation for weapon templates that expose a start/hold block
        -- sub-action instead of the canonical action_block name. Never count push transitions.
        return a:find("block", 1, true) ~= nil and a:find("push", 1, true) == nil
    end

    function mod._sg_arm_block_sample(t, ctx, ws, rec, source)
        if not _opt("adaptive_block_timing", true) or not ctx or not ws or not ws.melee then return end
        source = source == "manual" and "manual" or "smartguard"
        if source == "manual" and _is_block_action_name(ws.action_name) then return end
        mod._sg_prepare_block_profile(ctx, ws, t)
        local key = mod._sg_current_profile_key
        if not key or mod._sg_block_pending then return end
        mod._sg_block_pending = {
            t = t, key = key, action = ws.action_name, source = source,
            tti = rec and rec.tti or nil,
            family = rec and rec.family or nil,
            confidence = rec and rec.timing_confidence or nil,
        }
        mod._sg_last_block_request_t = t
        if source == "manual" then
            mod._sg_manual_armed_count = (tonumber(mod._sg_manual_armed_count) or 0) + 1
            mod._sg_flight_event("manual RMB BLOCK sample armed")
        end
    end

    function mod._sg_block_timing_tick(t, ctx)
        if not ctx then return end
        local ws = _weapon_state(ctx)
        if not ws then return end
        mod._sg_prepare_block_profile(ctx, ws, t)
        local pending = mod._sg_block_pending
        if not pending then return end
        local age = t - (pending.t or t)
        if age<0 then mod._sg_block_pending=nil;return end
        if _is_block_action_name(ws.action_name) and pending.key == mod._sg_current_profile_key then
            mod._sg_record_block_sample(pending, age)
            if age > 0.14 then
                mod._sg_flight_event(string.format("BLOCK latency outlier src=%s %.3fs", tostring(pending.source or "smartguard"), age))
            end
            mod._sg_block_pending = nil
        elseif age > CFG.BLOCK_SAMPLE_TIMEOUT or pending.key ~= mod._sg_current_profile_key or mod._med_tx then
            if age > CFG.BLOCK_SAMPLE_TIMEOUT then
                if pending.source == "manual" then
                    mod._sg_manual_timeout_count = (tonumber(mod._sg_manual_timeout_count) or 0) + 1
                    mod:info("Manual BLOCK sample timed out: no block action confirmation within %.0fms (last_action=%s)", CFG.BLOCK_SAMPLE_TIMEOUT * 1000, tostring(ws.action_name))
                end
                mod._sg_flight_dump("BLOCK request not confirmed")
            elseif pending.source == "manual" then
                local reason = mod._med_tx and "med-transaction" or "weapon/build-profile-changed"
                mod:info("Manual BLOCK sample cleared before confirmation: reason=%s age=%.0fms last_action=%s", reason, age * 1000, tostring(ws.action_name))
            end
            mod._sg_block_pending = nil
        end
    end

    function mod._sg_flight_event(message, defense23)
        if not _opt("flight_recorder", true) then return end
        local ring = mod._sg_flight_ring or {}
        mod._sg_flight_ring = ring
        ring[#ring + 1] = { t = _now(), event = tostring(message), defense23 = defense23 }
        while #ring > CFG.FLIGHT_WINDOW do table.remove(ring, 1) end
    end

    function mod._sg_flight_tick(t, ctx)
        if not _opt("flight_recorder", true) or not ctx or t - (mod._sg_flight_last_t or -100) < CFG.FLIGHT_INTERVAL then return end
        mod._sg_flight_last_t = t
        local ws = _weapon_state(ctx)
        if mod._sd_trace_current23 then mod._sd_trace_parry23(t,ctx,ws) end
        local top = mod._summary and mod._summary.immediate or nil
        local hp
        local api=mod.smart_api
        if api and api.forecast_native then
            hp=api:forecast_native(ctx.unit,"health_system","current_health_percent")
        else
            local he = ScriptUnit.has_extension(ctx.unit, "health_system")
            if he and he.current_health_percent then
                local ok, value = pcall(he.current_health_percent, he)
                if ok then hp = value end
            end
        end
        local ring = mod._sg_flight_ring or {}
        mod._sg_flight_ring = ring
        ring[#ring + 1] = {
            t = t, hp = hp,
            weapon = ws and ws.template and (ws.template.name or "?") or "-",
            action = ws and ws.action_name or "-",
            threat = top and (tostring(top.family) .. "/" .. tostring(top.name)) or "-",
            tti = top and top.tti or nil,
            conf = top and top.timing_confidence or nil,
            block = mod._auto_block_required == true,
            active = mod._auto_block_active == true,
            ui = mod._sg_ui_guard_blocked == true,
            profile = mod._sg_current_profile_state,
            margin = mod._sg_session_margin,
            sample_source = mod._sg_last_block_sample_source,
        }
        while #ring > CFG.FLIGHT_WINDOW do table.remove(ring, 1) end

        local prev = mod._sg_flight_prev_hp
        if prev and hp and hp < prev - 0.002 and t - (mod._sg_last_block_request_t or -100) <= 0.60 then
            mod._sg_flight_dump(string.format("HP damage %.3f->%.3f near BLOCK", prev, hp))
        end
        mod._sg_flight_prev_hp = hp
    end

end

-- Original SmartMain pieces 159,160,161,162,163,164,165,166,167,168,169,170
parts[4] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local function _melee133_finite(v) return type(v)=="number" and v==v and v>-math.huge and v<math.huge end
    local function prefer_certain_guard(ctx)
        if ctx.archetype~="zealot" or not mod.smart_until_death24 or not mod.smart_until_death24_policy then return false end
        local passive=mod.smart_until_death24:read(ctx.archetype,ctx.unit)
        local he
        if ScriptUnit and ScriptUnit.has_extension then
            local ok,value=pcall(ScriptUnit.has_extension,ctx.unit,"health_system")
            if ok then he=value end
        end
        local hp
        if he and type(he.current_health_percent)=="function" then
            local ok,value=pcall(he.current_health_percent,he)
            if ok then hp=value end
        end
        if not mod.smart_until_death24_policy.prefer_certain_guard(passive,hp) then return false end
        mod._sd_bump("until_death24_guard_priority")
        return true
    end
    function _smart_melee_current_attack_neutralizes(ctx, ws, rec, now)
        if not _opt("smart_melee_aggressive_v49", true) then return false end
        if not ctx or not ctx.unit or not ws or not ws.melee or not rec or mod._physical_rmb_held==true then return false end
        if not mod._melee49_finish_mode_r8 or not mod._melee49_finish_mode_r8(ctx,ws,now) then return false end
        -- Only a CONFIRMED native low-HP cooldown / expiring passive can veto
        -- the speculative attack-over-block optimization. Normal blocking,
        -- dodges, disabler protection and all manual controls stay unchanged.
        if prefer_certain_guard(ctx) then return false end
        if rec.timing_confidence ~= "exact" or rec.target_me ~= true then return false end
        if rec.family ~= "melee" or rec.is_horde ~= true or rec.hard_disabler then return false end
        local tags = rec.tags or {}
        if tags.elite or tags.special or tags.monster or tags.captain or tags.cultist_captain then return false end
        if not _melee133_finite(rec.tti) or rec.tti <= 0 then return false end
        local action = _current_action_settings(ws)
        if type(action) ~= "table" or action.kind == "push" then return false end
        -- Direct sweep, special or AoE actions may all neutralize ordinary trash if their real
        -- damage/control window lands first.  Do not assume this for a non-damaging charge/rev setup.
        if action.damage_profile == nil and action.damage_profiles == nil and action.sweeps == nil
            and action.damage_window_start == nil then return false end
        local scale = tonumber(ws.time_scale)
        local elapsed = _sd_weapon_action_elapsed(ws, now)
        local offset=action.action_time_offset==nil and 0 or tonumber(action.action_time_offset)
        local window,window_end=tonumber(action.damage_window_start),tonumber(action.damage_window_end)
        if not _melee133_finite(scale) or scale<=0 or not _melee133_finite(elapsed) or elapsed<0
            or not _melee133_finite(offset) or not _melee133_finite(window) or not _melee133_finite(window_end)
            or window_end<window then return false end
        elapsed=elapsed+offset
        if elapsed>=window_end then return false end
        local eta = math.max(0, window - elapsed) / scale
        local remaining=_remaining_defense_tti14617(rec,now)
        if not _melee133_finite(remaining) or eta + CFG.SMART_MELEE_RMB_HORDE_NEUTRALIZE_PAD >= remaining then return false end

        local ppos, epos = _unit_position(ctx.unit), _unit_position(rec.unit)
        local _, forward = _camera(ctx)
        if not ppos or not epos or not forward then return false end
        local delta = epos - ppos
        local distance = Vector3.length(delta)
        if distance <= 0.05 then return false end
        local range_mod = tonumber(action.range_mod) or 1
        local reach = math.max(1.7, CFG.SMART_MELEE_RMB_BASE_REACH * math.max(0.7, range_mod))
        if distance > reach + 0.40 then return false end
        if _angle_between(forward,delta)>CFG.SMART_MELEE_RMB_HORDE_NEUTRALIZE_HALF_ANGLE then return false end
        local plan=mod._smart_melee_plan
        local context=plan and plan.context
        local prediction=plan and plan.decision_engine and plan.decision_engine.first_prediction
        local policy=mod.smart_tactics141
        if not policy or not policy.finish_before_threat146 or not context or not prediction
            or not context.status or context.status.unit~=rec.unit
            or plan.aim_action_name~=ws.action_name or context.template_name~=ws.template_name
            or prediction.exact~=true or (tonumber(prediction.camera_alignment) or 0)<.93
            or elapsed>window+.03 then return false end
        local others=mod._threat_ranked
        if type(others)~="table" or #others>20 then return false end
        for i=1,#others do
            local other=others[i]
            if other~=rec and other.committed and other.intersects
                and policy.current_threat146(other,now) then return false end
        end
        local hp=mod._sms and mod._sms.target_health and mod._sms.target_health(rec.unit)
        return policy.finish_before_threat146({unit=rec.unit,observed_at=context.now,
            damage=prediction.native_body22,health=hp,impact_in=eta,
            native_action=true,geometry=true},rec,now,false)
    end

    -- v4.5.36: automatic defense is NOT gated by the stricter manual-input-veto
    -- flag. It may react to server-targeted, geometrically reachable melee swings with
    -- heuristic impact timing. The old exact-only rule silently rejected all such threats.
    -- Manual RMB always bypasses this policy and remains pure native guard.
    function mod._sd_protected_ordinary_r7(ctx,rec)
        if not ctx or not ctx.unit or not rec or rec.family~="melee" or rec.is_horde~=true
            or rec.hard_disabler or (rec.tags and (rec.tags.witch or rec.tags.monster))
            or _is_heavy_uncertain(rec) or mod._physical_rmb_held==true
            or (mod._sg_ui_guard_active and mod._sg_ui_guard_active()) then return false end
        local api=mod.smart_api
        if not api or type(api.forecast_protection)~="function" or type(mod._smart_feature_enabled)~="function" or not mod._smart_feature_enabled("SmartMelee") then return false end
        local p=api:forecast_protection(ctx.unit)
        if not p or (p.unkillable~=true and p.damage_immune~=true and p.invulnerable~=true) then return false end
        local profile=_damage_profile_from_rec(rec)
        if type(profile)~="table" then return false end
        local data=ScriptUnit.has_extension(ctx.unit,"unit_data_system")
        local breed=data and data:breed();local keys=breed and breed.hit_reaction_keys
        if not keys then return false end
        -- Preserve any explicitly configured displacement, forced view or stun bypass.
        if profile[keys.catapulting_template] or profile[keys.push_template]
            or profile[keys.force_look_function] or profile[keys.ignore_stun_immunity]
            or profile[keys.interrupt_alternate_fire] then return false end
        if (profile[keys.disorientation_type] or profile[keys.toughness_disorientation_type]) and p.stun_immune~=true then return false end
        return true
    end
    -- R18 attack as defense, no HP loss: native melee bleed-through is
    -- lerp(damage,0,toughness_percent*spillover) (damage_taken_calculation),
    -- so at full toughness an ordinary hit costs 0 HP. The hit still applies
    -- the breed's toughness_absorbed_melee stun: human "toughness_melee" has
    -- interrupt_delay .05 (the swing is cut), Ogryn "ogryn_toughness_melee"
    -- has none. So attacking through it pays off only without that interrupt
    -- (Ogryn or stun_immune) and only for one attacker at a time.
    local disorientation_r18
    function mod._sd_attack_through_no_hp_r18(ctx,rec)
        if not ctx or not ctx.unit or not rec or rec.family~="melee" or rec.is_horde~=true
            or rec.hard_disabler or (rec.tags and (rec.tags.witch or rec.tags.monster))
            or _is_heavy_uncertain(rec) or mod._physical_rmb_held==true
            or (mod._summary and mod._summary.melee_count or 0)>1
            or (mod._sg_ui_guard_active and mod._sg_ui_guard_active()) then return false end
        local api=mod.smart_api
        if not api or type(api.forecast_protection)~="function" or type(mod._smart_feature_enabled)~="function"
            or not mod._smart_feature_enabled("SmartMelee") then return false end
        local profile=_damage_profile_from_rec(rec)
        if type(profile)~="table" or profile.on_depleted_toughness_function_override_name
            or (tonumber(profile.toughness_factor_spillover_modifier) or 1)<1
            or (tonumber(profile.melee_toughness_multiplier) or 1)>1 then return false end
        local data=ScriptUnit.has_extension(ctx.unit,"unit_data_system")
        local breed=data and data:breed();local keys=breed and breed.hit_reaction_keys
        if not keys or profile[keys.catapulting_template] or profile[keys.ignore_stun_immunity] then return false end
        local te=ScriptUnit.has_extension(ctx.unit,"toughness_system")
        if not te or type(te.current_toughness_percent)~="function" then return false end
        local ok,pct=pcall(te.current_toughness_percent,te)
        if not ok or type(pct)~="number" or pct~=pct or pct<.999 then return false end
        local p=api:forecast_protection(ctx.unit)
        if not p then return false end
        if p.stun_immune~=true then
            if disorientation_r18==nil then
                local ok2,ds=pcall(require,"scripts/settings/damage/disorientation_settings")
                disorientation_r18=ok2 and type(ds)=="table" and ds.disorientation_templates or false
            end
            local types=breed.hit_reaction_stun_types
            local tpl=disorientation_r18 and types and disorientation_r18[types.toughness_absorbed_melee]
            if type(tpl)~="table" or (type(tpl.stun)=="table" and tpl.stun.interrupt_delay~=nil) then return false end
        end
        return true
    end
    function mod._sd_high_confidence_auto_block(ctx, ws, rec)
        if mod._physical_rmb_held==true or not _opt("auto_block", true) or not ws or not ws.melee or not rec
            or rec.family ~= "melee" or rec.hard_disabler then return false end
        if mod._sd_protected_ordinary_r7(ctx,rec) then return false end
        if mod.smart_tactics141 and mod.smart_tactics141.current_threat146
            and not mod.smart_tactics141.current_threat146(rec,_now()) then return false end
        if rec.tags and rec.tags.witch then return false end -- native attacks ignore_blocked
        if rec.target_me ~= true or rec.committed ~= true or rec.intersects ~= true then return false end
        if rec.spatial_confidence ~= "targeted-range" and rec.spatial_confidence ~= "targeted-proximity" then return false end
        if type(rec.tti) ~= "number" or rec.tti <= 0 then return false end
        if _smart_melee_current_attack_neutralizes(ctx, ws, rec, _now()) then
            mod._sd_bump("smart_melee_attack_over_block")
            return false
        end
        -- R18: attack is the defense when the admitted melee plan natively
        -- staggers/kills this attacker before its damage frame, or when the
        -- hit costs no HP and cannot cut the swing (see above).
        local trigger18=mod._melee_trigger23
        if trigger18 and type(trigger18.interrupt_first_r18)=="function"
            and trigger18:interrupt_first_r18(rec,_now(),ctx.unit,ws.template_name) then
            mod._sd_bump("smart_melee_interrupt_over_block_r18")
            return false
        end
        if mod._sd_attack_through_no_hp_r18(ctx,rec) then
            mod._sd_bump("smart_melee_no_hp_attack_over_block_r18")
            return false
        end
        -- HOTFIX146_22: an exact native action clock can accompany a server-targeted
        -- proximity record even when the stricter movement-veto flag is absent.
        -- Only admit that case when the real attack damage profile exists and the
        -- native blockability+weapon-arc gate independently accepts it. Unknown
        -- attack contracts still fail closed; ordinary horde heuristics stay below.
        local exact_native_profile = rec.timing_confidence == "exact"
            and type(_damage_profile_from_rec(rec)) == "table"
            and _blockability_proven(ctx, ws, rec) == true
        local exact = rec.safety_veto_proven == true and rec.timing_confidence == "exact"
            or exact_native_profile
        if not exact then
            if _is_heavy_uncertain(rec) then return false end
            -- Conservative upper time window. This is a blockable ATTACK, not mere proximity.
            local limit = rec.is_horde and 0.62 or 0.60
            if rec.tti > limit then return false end
            if rec.timing_confidence ~= "heuristic" and rec.timing_confidence ~= "predicted" then return false end
            mod._sd_bump("block_heuristic_candidates")
        end
        return _blockability_proven(ctx, ws, rec) == true
    end

    function _block_plan(ctx, ws, rec, now)
        if not _blockability_proven(ctx, ws, rec) then return nil end
        local tti=_remaining_defense_tti14617(rec,now)
        if not tti then return nil end
        if _is_block_action_name(ws.action_name) then
            return { wait = 0, ready = true, lead = _reaction_lead(rec), minimum_hold = _block_minimum_hold(ws) }
        end

        -- No current action is a valid idle/parser state for melee weapons. `_can_chain` already
        -- treated it as blockable, but `_block_plan` used the stricter helper and therefore made
        -- auto-block impossible from exactly that common state. If action_block exists, RMB is a
        -- valid vanilla transition and the game remains authoritative about accepting the input.
        local current = _current_action_settings(ws)
        if not current then
            local actions = ws.template and ws.template.actions
            if not (actions and actions.action_block) then return nil end
            local lead = _reaction_lead(rec)
            if lead >= tti then
                return { wait = 0, ready = false, too_late = true, lead = lead,
                    minimum_hold = _block_minimum_hold(ws) }
            end
            return { wait = 0, ready = true, lead = lead, minimum_hold = _block_minimum_hold(ws) }
        end

        local wait, entry = _chain_wait(ws, "block", now, "action_block")
        if wait == nil or not entry or entry.action_name ~= "action_block" then
            -- Native ActionHandler.action_input_is_currently_valid only accepts
            -- an active action's allowed_chain_actions["block"] or stop_input.
            -- A template merely containing action_block does NOT make that
            -- transition legal from a running melee attack; stop_input alone
            -- also does not mean a block started. Do not steal an urgent dodge
            -- with an unexecutable speculative RMB plan.
            mod._sd_native_block_veto14623='NO_NATIVE_BLOCK_CHAIN'
            return nil
        end
        local lead = _reaction_lead(rec)
        if wait + lead >= tti then return { wait = wait, ready = false, too_late = true, lead = lead, minimum_hold = _block_minimum_hold(ws) } end
        return { wait = wait, ready = wait <= _fixed_step() * 0.75 + 0.005, lead = lead, minimum_hold = _block_minimum_hold(ws) }
    end

    function _can_block_threat(ctx, ws, rec)
        local plan = _block_plan(ctx, ws, rec, _now())
        return plan ~= nil and plan.ready == true and not plan.too_late
    end

    function _parry_chain_plan(ws, now)
        if not ws or not ws.melee or not ws.template then return nil end
        local actions = ws.template.actions or {}
        local settings = _current_action_settings(ws)
        local timing=mod._sms and mod._sms.action_timing
        local has_native=timing and type(timing.native_admission146)=='function'
        local function admitted(name)
            if has_native then
                local ctx=type(_local_player_ctx_raw)=='function' and _local_player_ctx_raw() or nil
                local fixed=type(timing.fixed_time)=='function' and timing.fixed_time(ws) or nil
                local ok,legal=pcall(timing.native_admission146,ws,ctx,'special_action',name,fixed,'weapon_extra_pressed')
                return ok and legal==true
            end
            -- Legacy source adapters can expose unconditional templates, but
            -- cannot certify a class/resource-dependent parry branch.
            return actions[name] and actions[name].action_condition_func==nil
        end

        -- Same idle-state fix as block: an explicit parry action on the live weapon template is
        -- enough to emit the normal weapon-special edge. The action parser/game still decides
        -- whether it can start; SmartDefense does not force an action state directly.
        if not settings then
            for _,direct_name in ipairs({'action_parry_special','action_parry_special_psyker'}) do
                if actions[direct_name] and admitted(direct_name) then
                    return { wait = 0, entry = nil, action_name = direct_name, settings = actions[direct_name] }
                end
            end
            return nil
        end

        local allowed = settings.allowed_chain_actions
        local v = allowed and allowed.special_action
        if type(v) ~= "table" then return nil end
        local entries = v.action_name and { v } or v
        local best
        for i = 1, #entries do
            local entry = entries[i]
            local name = type(entry) == "table" and entry.action_name or nil
            if name == "action_parry_special" or name == "action_parry_special_psyker" then
                local action_settings = actions[name]
                if action_settings and admitted(name) then
                    local chain_time = tonumber(entry.chain_time) or 0
                    local scale = tonumber(ws.time_scale) or 1
                    if scale <= 0 then scale = 1 end
                    local elapsed = _sd_weapon_action_elapsed(ws, now)
                    if elapsed==nil then return nil end
                    -- The native validator includes conditional alternatives,
                    -- running state, sprint recovery and input-specific times.
                    local wait = has_native and 0 or (chain_time > 0 and math.max(0, chain_time - elapsed) / scale or 0)
                    if not best or wait < best.wait then
                        best = { wait = wait, entry = entry, action_name = name, settings = action_settings }
                    end
                end
            end
        end
        return best
    end

    -- Per-install helpers; no per-call closure or captured call-frame state.
    local function finish_reject(reason)
        mod._sd_bump("melee49_finish_rejected_"..reason)
        return false,reason
    end
    local function finish_finite(v)
        return type(v)=="number" and v==v and v>-math.huge and v<math.huge
    end
    function mod._melee49_finish(ctx,ws,rec,t,stop20)
        if stop20 and stop20() then return false end
        mod._sd_bump("melee49_finish_calls")
        if ws and ws.ranged==true and ws.melee~=true then return finish_reject("no_melee") end
        if mod._physical_rmb_held==true then return finish_reject("manual_block") end
        if not ctx or not ctx.unit or not ws or not ws.melee then return finish_reject("no_melee") end
        if not rec then return finish_reject("no_threat") end
        if rec.target_me~=true or not mod._sd_live_local_attack146(rec,t) then return finish_reject("no_threat") end
        if (mod._survival_input_due14617 and mod._survival_input_due14617(t))
            or (mod._pending_block_unit and t<(mod._pending_block_until or 0)) then
            return finish_reject("defense_owned")
        end
        local action=_current_action_settings(ws)
        if not action or action.kind~="sweep" then return finish_reject("native_action_unknown") end
        local enabled,mode_reason,detail
        if mod._melee49_finish_mode_r8 then enabled,mode_reason,detail=mod._melee49_finish_mode_r8(ctx,ws,t)
        else enabled=mod._melee49_enabled() end
        if detail then mod._sd_bump("melee49_finish_mode137_"..detail) end
        if not enabled then return finish_reject(mode_reason or "inactive_mode") end
        local elapsed=_sd_weapon_action_elapsed(ws,t)
        local scale=tonumber(ws.time_scale)
        local window_start,window_end=tonumber(action.damage_window_start),tonumber(action.damage_window_end)
        local offset=action.action_time_offset==nil and 0 or tonumber(action.action_time_offset)
        if not finish_finite(elapsed) or elapsed<0 or not finish_finite(scale) or scale<=0
            or not finish_finite(window_start) or not finish_finite(window_end) or window_end<window_start
            or not finish_finite(offset) then return finish_reject("damage_window_unknown") end
        -- ActionSweep._update_sweep runs the final overlap on the first frame
        -- after the nominal window. Reserve that frame before budgeting guard.
        local step=_fixed_step(true)
        if not finish_finite(step) or step<=0 then return finish_reject("damage_window_unknown") end
        local finish=(window_end-elapsed-offset)/scale+step
        if finish<=0 then return finish_reject("window_ended") end
        if rec.hard_disabler then return finish_reject("hard_threat") end
        if rec.timing_confidence~="exact" then return finish_reject("timing_unknown") end
        if rec.is_horde~=true then return finish_reject("not_soft") end
        if prefer_certain_guard(ctx) then return finish_reject("until_death_guard_priority") end
        local tti=_remaining_defense_tti14617(rec,t)
        local lead=_reaction_lead(rec)
        if not finish_finite(tti) or tti<=0 or not finish_finite(lead) or lead<0 then return finish_reject("timing_unknown") end
        local wait=_chain_wait(ws,"block",t,"action_block",finish)
        if not finish_finite(wait) or wait<0 then return finish_reject("chain_wait_unknown") end
        local ppos,epos=_unit_position(ctx.unit),_unit_position(rec.unit)
        local _,forward=_camera(ctx)
        if not ppos or not epos or not forward then return finish_reject("geometry") end
        local delta=epos-ppos
        local geometry=Vector3.length(delta)<=math.max(1.7,CFG.SMART_MELEE_RMB_BASE_REACH*(tonumber(action.range_mod) or 1))
            and _angle_between(forward,delta)<=CFG.SMART_MELEE_RMB_HORDE_NEUTRALIZE_HALF_ANGLE
        if not geometry then return finish_reject("geometry") end
        local other=false
        local threats=mod.smart_api and mod.smart_api:threats()
        if type(threats)~="table" then return finish_reject("other_threat_unknown") end
        for _,threat in ipairs(threats) do
            if stop20 and stop20() then return false end
            if type(threat)~="table" then return finish_reject("other_threat_unknown") end
            if threat~=rec and threat.target_me~=false and threat.committed==true and threat.intersects~=false
                and threat.alive~=false and
                (not (mod.smart_tactics141 and mod.smart_tactics141.current_threat146)
                    or mod.smart_tactics141.current_threat146(threat,t)) then
                other=true;break
            end
        end
        mod._sd_bump("melee49_finish_eligible") -- reached policy, not unique swings
        local ok,reason=mod._melee49_policy.finish_window_values(true,mod._physical_rmb_held,ws.melee,true,true,true,false,other,
            _blockability_proven(ctx,ws,rec)==true,finish,wait,lead,tti)
        if stop20 and stop20() then return false end
        if ok then mod._sd_bump("melee49_finish_sweep");return true,reason end
        return finish_reject(reason or "policy_unknown")
    end

    function _parry_peril_alternative146(ctx,ws,rec,now,plan)
        if plan.settings.charge_template~='combatsword_p3_parry_psyker_charge' then return end
        local timing=mod._sms and mod._sms.action_timing
        local safe,reason
        if timing and timing.immediate_peril146 then
            safe,reason=timing.immediate_peril146(ws,ctx,plan.settings,1)
        end
        if safe==true then return end
        local guard=_opt('auto_block',true) and mod._sd_high_confidence_auto_block(ctx,ws,rec)
            and _block_plan(ctx,ws,rec,now)
        if guard and guard.ready and not guard.too_late
            and (mod._auto_block_active or now>=(mod._block_rearm_after or 0)
                and mod._sd_heuristic_block_gate_open(rec,now)) then
            mod._auto_block_required=true
            mod._block_reason=rec
            _arm_block_hold(now,rec,false,_remaining_defense_tti14617(rec,now))
            mod._sd_trace23('DEFENSE_PLANNED',rec,'BLOCK',reason or 'parry-peril-unknown')
            return 'block'
        end
        if _request_dodge(ctx,rec) then
            mod._sd_trace23('DEFENSE_PLANNED',rec,'DODGE',reason or 'parry-peril-unknown')
            return 'dodge'
        end
        plan.peril_residual=true
    end

    function _can_parry(ctx, ws, rec)
        local now = _now()
        local policy146=mod.smart_tactics141
        if rec and (rec.alive==false or (rec.last_seen_t~=nil and policy146 and policy146.current_threat146
            and not policy146.current_threat146(rec,now))) then return false end
        if now < (mod._parry_next_t or 0) then return false end
        -- Only a fresh incoming attack aimed at US may preempt the current
        -- offensive native chain. A nearby swing toward an ally is not a parry.
        if not rec or rec.target_me~=true or rec.committed~=true or
            rec.intersects~=true or rec.alive==false then return false end
        if not _opt("auto_parry", true) or rec.is_horde or rec.family ~= "melee" then return false end
        -- R18: a parry would preempt an admitted swing that natively staggers/kills this attacker first.
        local trigger18=mod._melee_trigger23
        if trigger18 and type(trigger18.interrupt_first_r18)=="function"
            and trigger18:interrupt_first_r18(rec,now,ctx and ctx.unit,ws and ws.template_name) then
            mod._sd_bump("smart_melee_interrupt_over_parry_r18")
            return false
        end
        local plan = _parry_chain_plan(ws, now)
        if not plan then return false end
        -- Native Block.attack_is_blockable also admits an unblockable profile
        -- while the selected action has parry_block. Test that legal FUTURE
        -- action rather than requiring the old ordinary swing to block it.
        local profile=_damage_profile_from_rec(rec)
        local native_parry=type(profile)=='table' and profile.unblockable==true
            and profile.ignore_blocked~=true and plan.settings.parry_block==true
            and _block_angle_allows(ctx,ws,rec.unit)
        if not native_parry and not _blockability_proven(ctx, ws, rec) then return false end
        local lead = _reaction_lead(rec)
        if plan.wait > _fixed_step() * 0.75 + 0.005 then return false end
        local left=_remaining_defense_tti14617(rec,now)
        if not left or left<=plan.wait or left>math.max(CFG.MELEE_PARRY_TTI,lead+0.04) then return false end
        local alternative=_parry_peril_alternative146(ctx,ws,rec,now,plan)
        return alternative==nil,plan,alternative
    end

    function _prepare_parry_request146(ctx,ws,rec,now,plan)
        local threat=rec.scratchpad
        mod._parry_source146={unit=ctx.unit,epoch=mod._intent_epoch or 0,action=ws.action_name,
            start=ws.action_start_t,context=ws.action_context_id146,parry=plan.action_name,
            clock=ws.clock_generation,simulation=ws.action_simulation_generation,
            attack=rec.action,attack_start=rec.action_start_t or rec.started_t,
            event=type(threat)=='table' and threat.attack_event or nil,
            deadline=type(threat)=='table' and threat.attack_duration or nil,
            index=type(threat)=='table' and threat.attack_index or nil}
        mod._parry_request=true
        mod._parry_target146,mod._parry_template146=rec.unit,ws.template
        mod._parry_request_t,mod._parry_next_t=now,now+0.35
        mod._sd_trace23('DEFENSE_PLANNED',rec,'PARRY',plan.peril_residual
            and 'emergency-parry-peril-residual' or 'native-parry-route-admitted')
    end

    function _push_chain_plan(ws, now)
        if not ws or not ws.template or not ws.melee then return nil end
        local actions = ws.template.actions or {}
        local scale = tonumber(ws.time_scale) or 1
        if scale <= 0 then scale = 1 end

        local function entry_plan(settings, base_wait)
            local entry = _chain_entry(settings, "push")
            if not entry or not entry.action_name then return nil end
            local action_settings = actions[entry.action_name]
            if not action_settings or action_settings.kind ~= "push" then return nil end
            local timing=mod._sms and mod._sms.action_timing
            -- Push is a physical action_one_pressed edge. A number-only
            -- shortcut silently ignored native per-input timing tables.
            local chain_time=timing and timing.chain_time
                and timing.chain_time(entry,'action_one_pressed') or tonumber(entry.chain_time)
            local wait = math.max(0, base_wait or 0)
            if settings == _current_action_settings(ws) then
                local elapsed = _sd_weapon_action_elapsed(ws, now)
                if elapsed == nil then return nil end
                if timing and timing.native_chain_window146 then
                    local real=timing.real_elapsed and timing.real_elapsed(ws,elapsed) or elapsed/scale
                    local legal,remaining=timing.native_chain_window146(ws,entry,'action_one_pressed',real)
                    if legal==nil then return nil end
                    wait=math.max(wait,legal and 0 or remaining or 0)
                elseif chain_time and chain_time>0 then
                    wait=math.max(wait,math.max(0,chain_time-elapsed)/scale)
                elseif type(entry.chain_time)=='table' then
                    return nil -- unresolved native time must not become instant push
                end
            elseif chain_time and chain_time>0 then
                -- Future block->push timing starts at block admission, not at
                -- the old melee action's timestamp.
                wait=math.max(wait,chain_time/scale)
            elseif type(entry.chain_time)=='table' and not timing then
                return nil
            end
            return { wait = wait, entry = entry, action_name = entry.action_name, settings = action_settings }
        end

        local current = _current_action_settings(ws)
        if current then
            local direct = entry_plan(current, 0)
            if direct then
                -- Patch 29.09 compatibility: if the player is already in action_block, honour
                -- the live minimum_hold_time even when an older template omitted chain_time.
                if ws.action_name == "action_block" then
                    local min_hold = tonumber(current.minimum_hold_time) or _block_minimum_hold(ws)
                    local elapsed = _sd_weapon_action_elapsed(ws, now)
                    if min_hold > 0 and elapsed then
                        direct.wait = math.max(direct.wait, math.max(0, min_hold - elapsed) / scale)
                    end
                end
                return direct
            end
        end

        -- Future block->push path: needed for automatic Hound defense while the normal melee
        -- weapon is still in an idle/attack action. Every transition is read from the CURRENT
        -- runtime template; no fixed block/push chain timing is invented.
        local block_settings = actions.action_block
        if not block_settings then return nil end
        local block_wait = 0
        if ws.action_name ~= "action_block" then
            if current then
                local w, entry = _chain_wait(ws, "block", now, "action_block")
                if w == nil or not entry then return nil end
                block_wait = w
            else
                -- Idle/no-current-action: start the normal block immediately, then respect the
                -- runtime action_block minimum hold before the push transition.
                block_wait = 0
            end
        end
        local via_block = entry_plan(block_settings, block_wait)
        if not via_block then return nil end
        local min_hold = tonumber(block_settings.minimum_hold_time) or 0
        via_block.wait = math.max(via_block.wait, block_wait + min_hold / scale)
        return via_block
    end

    function _push_action_settings(ws)
        local plan = _push_chain_plan(ws, _now())
        return plan and plan.settings or nil, plan and plan.action_name or nil, plan
    end

    function _push_timing(ws)
        local s, _, plan = _push_action_settings(ws)
        if not s or not plan then return nil end
        -- ActionPush compares both thresholds directly to time_in_action.
        -- The previous swing's time scale only belongs to its own chain.
        local block_duration = tonumber(s.block_duration) or 0
        local damage_time = tonumber(s.damage_time) or 0
        local radius = tonumber(s.push_radius) or tonumber(s.range) or CFG.PUSH_DEFAULT_RADIUS
        local angle = tonumber(s.outer_push_rad) or tonumber(s.push_angle) or CFG.PUSH_DEFAULT_ANGLE
        if angle > TWO_PI then angle = math.rad(angle) end
        return {
            start_wait = math.max(0, plan.wait or 0),
            block_duration = block_duration,
            damage_time = damage_time,
            radius = radius,
            angle = angle,
            settings = s,
            action_name = plan.action_name,
        }
    end

    -- OFFLINE54 / R01-CONTACT ordinal 9. ActionHandler admission only
    -- validates the selected native action, not the current raw-input parser
    -- element. Read the actual fixed-frame parser hierarchy, queue and clock.
    -- This is a read-only witness; the existing Core remains the only writer.
    local function ranged_finite54(v)
        return type(v)=="number" and v==v and v>-math.huge and v<math.huge
    end
    local function ranged_parser54(ctx,ws,key,fixed)
        if not ctx or not ws or not ws.action or not ws.template or not key or not ranged_finite54(fixed) then return nil end
        local ok,sample=pcall(function()
            local ai=ScriptUnit.has_extension(ctx.unit,"action_input_system")
            local parser=ai and ai._action_input_parsers and ai._action_input_parsers.weapon_action
            local name=ws.template.name
            if not parser or parser._unit~=ctx.unit or parser._action_component_name~="weapon_action"
                or parser._action_component~=ws.action or parser._active_slot_name~=ws.slot
                or ws.action.template_name~=name or ws.action.slot_name~=ws.slot
                or ws.action.current_action_name~=ws.action_name or ws.action.start_t~=ws.action_start_t
                or ws.action.action_context_id~=ws.action_context_id146 or ws.action.time_scale~=ws.time_scale
                or not ranged_finite54(parser._last_fixed_frame) or not ranged_finite54(parser._fixed_time_step)
                or parser._last_fixed_frame<1 or parser._fixed_time_step<=0 then return nil end
            local dt=parser._fixed_time_step
            if math.abs(parser._last_fixed_frame*dt-fixed)>0.00001 then return nil end
            local ri=parser._ring_buffer_index
            local positions=parser._hierarchy_position and parser._hierarchy_position[ri]
            local hierarchy=parser._ACTION_INPUT_HIERARCHY and parser._ACTION_INPUT_HIERARCHY[name]
            local sequences=parser._sequences and parser._sequences[ri]
            local lookup=parser._ACTION_INPUT_NETWORK_LOOKUP and parser._ACTION_INPUT_NETWORK_LOOKUP[name]
            local configs=parser._ACTION_INPUT_SEQUENCE_CONFIGS and parser._ACTION_INPUT_SEQUENCE_CONFIGS[name]
            local config=configs and configs[key]
            local declared=ws.template.action_inputs and ws.template.action_inputs[key]
            local seq=declared and declared.input_sequence
            if type(positions)~="table" or type(hierarchy)~="table" or type(sequences)~="table"
                or type(lookup)~="table" or not config or config.action_input_name~=key or type(seq)~="table"
                or type(config.elements)~="table" or #config.elements~=#seq
                or not ranged_finite54(parser._MAX_HIERARCHY_DEPTH) or parser._MAX_HIERARCHY_DEPTH<1 then return nil end
            for i=1,#seq do if config.elements[i]~=seq[i] then return nil end end
            local last
            for i=1,parser._MAX_HIERARCHY_DEPTH do
                local step=positions[i]
                if step==parser._NO_ACTION_INPUT then break end
                local child
                for _,entry in ipairs(hierarchy) do
                    if entry.input==step then child=entry.transition;break end
                end
                if type(child)~="table" then return nil end
                hierarchy=child;last=step
            end
            local index
            for i,entry in ipairs(hierarchy) do if entry.input==key then index=i;break end end
            local queued,raw=parser:peek_next_input()
            local n=lookup[key]
            if type(n)~="number" then return nil end
            return {key=key,parser=parser,sequence=seq,queue=queued,queue_raw=raw,
                queue_t=parser._input_queue_first_entry_became_first_entry_t,dt=dt,
                last=last,index=index,hierarchy=hierarchy,configs=configs,lookup=lookup,sequences=sequences,
                running=sequences[1][n],element=sequences[2][n],element_t=sequences[3][n]}
        end)
        return ok and sample or nil
    end
    local function ranged_root54(ctx,ws,key,fixed,raw,request,route)
        local p=ranged_parser54(ctx,ws,key,fixed)
        if not p then return nil end
        if p.queue~=nil then
            -- Never adopt an already-buffered physical/foreign start. Only an
            -- exact root queued after our existing HOLD/PRESS can be pending.
            if request and request.stage=="hold" and route and p.queue==key and p.queue_raw==raw
                and p.last==key and ranged_finite54(p.queue_t) and p.queue_t>=request.hold_fixed_t then return p end
            return nil
        end
        return p.index and p or nil
    end
    local function ranged_release_phase54(ctx,ws,route,request,fixed)
        local p=ranged_parser54(ctx,ws,route.follow_input_key,fixed)
        if not p or not p.index or p.last~=route.input_key or p.queue~=nil
            or not ranged_finite54(request.hold_fixed_t) or not ranged_finite54(p.element_t) or p.element_t<request.hold_fixed_t-0.00001
            or p.element_t>fixed+0.00001 then return nil end
        local last=p.sequence[#p.sequence]
        if not last or last.input~=route.follow_raw_input or last.value~=false
            or last.time_window~=route.follow_time_window then return nil end
        local hold=route.native_parser_duration_s
        if hold~=nil then
            local first=p.sequence[1]
            if #p.sequence~=2 or not first or first.input~=route.follow_raw_input or first.value~=true
                or (last.auto_complete==true)~=route.parser_auto143
                or first.duration~=hold or p.running~=true then return nil end
            if p.element==1 then
                -- The parser can advance only on a fixed tick. An elapsed
                -- duration or a legal ActionHandler chain alone is not release.
                return {waiting=true,wait=math.max(0,hold-(fixed-p.element_t))+p.dt,
                    deadline=p.element_t+hold+(last.time_window or 0),dt=p.dt}
            end
            if p.element~=2 then return nil end
        elseif #p.sequence~=1 or p.element~=1 then return nil end
        -- A one-step false input may have stopped its running flag while held;
        -- the native parser still evaluates it each tick. Its real element
        -- start and finite window (not the synthetic HOLD time) decide legality.
        local deadline=last.time_window and p.element_t+last.time_window or math.huge
        local next_fixed=fixed+p.dt
        if next_fixed>deadline+0.00001 then return nil end
        -- The parser evaluates sibling keys in hierarchy order. A heavy false
        -- release must not be consumed by an earlier still-eligible light key.
        -- Inspect only siblings sharing the exact same raw false element.
        local wait=0
        for i=1,p.index-1 do
            local sibling=p.hierarchy[i].input
            local n=p.lookup[sibling]
            local config=p.configs[sibling]
            local elem=n and p.sequences[2][n]
            local step=elem and config and config.elements and config.elements[elem]
            if step and step.input==route.follow_raw_input and step.value==false then
                local started=p.sequences[3][n]
                if not ranged_finite54(started) or not ranged_finite54(step.time_window) then return nil end
                local sibling_end=started+step.time_window
                if next_fixed<=sibling_end+0.00001 then wait=math.max(wait,sibling_end-fixed+p.dt) end
            end
        end
        if fixed+wait+p.dt>deadline+0.00001 then return nil end
        return {waiting=wait>0,wait=wait,deadline=deadline,dt=p.dt}
    end

    -- Ranged emergency push uses only a push action already exposed by the currently wielded
    -- ranged template. It never switches to melee. Skitarii/other non-Psyker classes prefer
    -- action_normal_push; Psyker may use action_psyker_push when that is the live chain.
    function _ranged_push_action_settings(ctx, ws)
        if not ws or not ws.template or not ws.ranged then return nil end
        local actions = ws.template.actions or {}
        local current = _current_action_settings(ws)
        -- NEXT25: native idle is a real root, not an absent/unknown action.
        if not current and ws.action_name ~= "none" then return nil end
        local timing = mod._sms and mod._sms.action_timing
        if not timing or type(timing.native_admission146) ~= "function"
            or type(timing.fixed_time) ~= "function" then return nil end
        local key = "special_action_push"
        local input = ws.template.action_inputs and ws.template.action_inputs[key]
        local sequence = input and input.input_sequence
        local first = sequence and sequence[1]
        if not first or sequence[2] or first.input ~= "weapon_extra_pressed"
            or first.value ~= true then return nil end
        local fixed = timing.fixed_time(ws)
        if type(fixed) ~= "number" or fixed ~= fixed or fixed < 0 or fixed == math.huge then return nil end
        local function admitted(name)
            local settings = actions[name]
            if not settings or settings.kind ~= "push" or not ranged_root54(ctx,ws,key,fixed,"weapon_extra_pressed") then return nil end
            local ok, legal = pcall(timing.native_admission146, ws, ctx, key, name, fixed, "weapon_extra_pressed")
            if ok and legal == true then return settings, name, key end
        end
        local preferred = ctx and ctx.archetype == "psyker" and "action_psyker_push" or "action_normal_push"
        if not current then
            if actions[preferred] and actions[preferred].start_input == key then
                local settings, name = admitted(preferred)
                if settings then return settings, name, key end
            end
            for name, settings in pairs(actions) do
                if type(settings) == "table" and settings.kind == "push" and settings.start_input == key then
                    local accepted, selected = admitted(name)
                    if accepted then return accepted, selected, key end
                end
            end
            return nil
        end
        local entry = _chain_entry_named(current, key, preferred)
        if not entry then
            -- Some templates expose only one special push action. Use it only when its action
            -- really exists and is a push; never invent a generic weapon-special.
            local generic = _chain_entry(current, key)
            if generic and actions[generic.action_name] and actions[generic.action_name].kind == "push" then
                entry = generic
            end
        end
        if not entry or not entry.action_name then return nil end
        -- Native conditions, actual selected branch and exact fixed-time window
        -- are authoritative, including a handler change since the planning scan.
        return admitted(entry.action_name)
    end

    -- NEXT25: ask the native scale function with the actual next action's
    -- resolved handling table. Never borrow the previous ranged shot's scale
    -- or mutate its tweak component to predict a future defensive contact.
    local function ranged_special_scale25(ctx, settings)
        local ok, scale = pcall(function()
            local ext = ScriptUnit.has_extension(ctx.unit, "weapon_system")
            local handler = ext and ext._action_handler
            if not handler or type(handler._calculate_time_scale) ~= "function" then return nil end
            local handling
            if settings.weapon_handling_template then
                if type(ext._weapon_tweak_template) ~= "function" then return nil end
                handling = ext:_weapon_tweak_template("weapon_handling", settings.weapon_handling_template)
                if type(handling) ~= "table" or type(handling.time_scale) ~= "number" then return nil end
            end
            local proxy = setmetatable({ _weapon_extension = {
                weapon_handling_template = function() return handling end,
            } }, { __index = handler })
            return handler._calculate_time_scale(proxy, settings)
        end)
        if ok and type(scale) == "number" and scale == scale and scale > 0 and scale < math.huge then return scale end
    end

    function _ranged_special_timing25(ctx, ws, request, contact_possible)
        if not ctx or not ws or not ws.ranged or not ws.template then return nil end
        local aim = get_mod("SmartAiming")
        local service = aim and aim.smartdefense_ranged_special_routes25
        local native = mod._sms and mod._sms.action_timing
        if type(service) ~= "function" or not native or not native.native_admission146 then return nil end
        local fixed = native.fixed_time(ws)
        if type(fixed) ~= "number" or fixed ~= fixed or fixed < 0 or fixed == math.huge then return nil end
        -- A held route is described from its original root; the live
        -- continuation below still has to match its owned windup/context.
        local source_action=ws.action_name
        if request and request.stage=="hold" then source_action=request.source_action end
        if type(source_action)~="string" then return nil end
        local ok, routes = pcall(service, ws.template, source_action)
        if not ok or type(routes) ~= "table" or #routes>16 then return nil end
        local best
        for i = 1, #routes do
            local route = routes[i]
            local start = route and ws.template.actions[route.start_action]
            local contact = route and ws.template.actions[route.contact_action]
            if start and contact and route.start_settings==start and route.contact_settings==contact
                and route.source_action56==source_action
                and (contact.kind == "sweep" or contact.kind == "push"
                    or route.offense_only49==true and contact.kind=="melee_explosive")
                and (route.offense_only49~=true or request and request.scope49=="OFFENSIVE_CONTACT")
                and (route.kind == "sweep" or route.kind == "windup" or route.kind == "push")
                and (not request or not request.route or (request.route.start_action == route.start_action
                    and request.route.contact_action == route.contact_action
                    and request.route.input_key == route.input_key
                    and request.route.raw_input == route.raw_input
                    and request.route.follow_input_key == route.follow_input_key
                    and request.route.follow_raw_input == route.follow_raw_input
                    and request.route.start_settings == route.start_settings
                    and request.route.contact_settings == route.contact_settings
                    and request.route.native_parser_duration_s==route.native_parser_duration_s
                    and request.route.parser_auto143==route.parser_auto143
                    and request.route.forced_end143==route.forced_end143
                    and request.route.follow_entry == route.follow_entry
                    and request.route.source_action56==route.source_action56
                    and request.route.source_settings56==route.source_settings56
                    and request.route.source_link56==route.source_link56
                    and request.route.source_entry56==route.source_entry56
                    and request.route.source_branch56==route.source_branch56)) then
                local scale = ranged_special_scale25(ctx, contact)
                -- ActionPush.fixed_update explicitly defines damage_time or 0.
                -- Sweep has no such default; its missing contact stays unknown.
                local first = scale and mod._sms.event_delay142(contact,scale,false)
                local resource_ready = true
                if route.kind == "windup" and contact.kind == "push" then
                    -- Winding up alone does not check the eventual push's stamina.
                    -- Ask the actual native kind predicate now; full current
                    -- ActionHandler admission is still mandatory at release.
                    local valid_resource, ready_resource = pcall(function()
                        local ext = ScriptUnit.has_extension(ctx.unit, "weapon_system")
                        local handler = ext and ext._action_handler
                        local guard = handler and handler._action_kind_condition_funcs
                        guard = guard and guard.push
                        if type(guard) ~= "function" or type(ext.condition_func_params) ~= "function" then return false end
                        return guard(contact, ext:condition_func_params(), route.follow_raw_input, fixed, 0)
                    end)
                    resource_ready = valid_resource and ready_resource == true
                end
                if resource_ready and scale and type(first) == "number" and first == first and first >= 0 and first < math.huge then
                    local result = { settings = contact, action_name = route.contact_action, route = route,
                        input_key = route.input_key, raw_input = route.raw_input, raw_value = route.raw_value,
                        block_duration = 0, damage_time = first, start_wait = 0, fixed_t = fixed,
                        recovery49=contact.total_time and contact.total_time/scale,
                        native_profile56=contact.damage_profile, native_scale56=scale }
                    local allowed = false
                    if request and request.stage == "hold" and route.kind == "windup" then
                        local start_t=ws.action_start_t
                        local hold_age=ranged_finite54(request.hold_fixed_t) and fixed-request.hold_fixed_t
                        local budget=request.hold_fixed_budget54
                        result.raw_input=route.hold_raw49 or route.raw_input
                        if hold_age and hold_age>=0 and ranged_finite54(budget) and hold_age<=budget then
                            if ws.action_name==route.start_action and ranged_finite54(start_t) and start_t>=request.hold_fixed_t
                                and ranged_finite54(ws.time_scale) and ws.time_scale>0
                                and ws.action_used_input146==route.raw_input
                                and ranged_finite54(request.source_context) and NetworkConstants and NetworkConstants.action_context_id
                                and ws.action_context_id146==math.index_wrapper(request.source_context+1,NetworkConstants.action_context_id.max)
                                and (not request.native_context25 or request.native_context25==ws.action_context_id146)
                                and (not request.native_start_t25 or request.native_start_t25==start_t) then
                                result.native_started=true
                                local phase=ranged_release_phase54(ctx,ws,route,request,fixed)
                                local ready,wait=native.native_chain_window146(ws,route.follow_entry,route.follow_raw_input,fixed-start_t)
                                if phase and (ready==true or ready==false and ranged_finite54(wait) and wait>0) then
                                    local pending=math.max(phase.wait or 0,ready==true and 0 or wait)
                                    if phase.waiting or ready~=true then
                                        result.start_wait=math.max(pending,phase.dt)
                                        result.waiting=true
                                        allowed=fixed+result.start_wait+phase.dt<=phase.deadline+0.00001
                                            and hold_age+result.start_wait<=budget
                                    elseif native.native_admission146(ws,ctx,route.follow_input_key,
                                        route.contact_action,fixed,route.follow_raw_input)==true then
                                        result.input_key,result.raw_input,result.raw_value=route.follow_input_key,
                                            route.follow_raw_input,route.follow_raw_value
                                        result.release=true;result.start_wait=phase.dt;allowed=true
                                    else
                                        -- Native may still reject a running-state condition at
                                        -- an open chain time. Hold only inside the actual parser
                                        -- window/finite lease; never substitute a different key.
                                        result.start_wait=phase.dt;result.waiting=true
                                        allowed=fixed+phase.dt*2<=phase.deadline+0.00001
                                            and hold_age+phase.dt<=budget
                                    end
                                end
                            elseif ws.action_name==request.source_action and ws.action_start_t==request.source_start_t
                                and ws.action_context_id146==request.source_context then
                                local p=ranged_root54(ctx,ws,route.input_key,fixed,route.raw_input,request,route)
                                allowed=p~=nil and native.native_admission146(ws,ctx,route.input_key,
                                    route.start_action,fixed,route.raw_input)==true
                                result.waiting=true;result.start_wait=p and p.dt or 0
                            end
                        end
                    elseif route.kind == "windup" then
                        local p=ranged_root54(ctx,ws,route.input_key,fixed,route.raw_input)
                        local windup_scale=ranged_special_scale25(ctx,start)
                        local chain=route.follow_entry and native.chain_time(route.follow_entry,route.follow_raw_input)
                        local window=route.follow_time_window
                        local parser_hold=route.native_parser_duration_s
                        if p and windup_scale and ranged_finite54(chain) and chain>=0 then
                            if parser_hold~=nil and ranged_finite54(window) then window=window+parser_hold end
                            if route.follow_window_mode=="unbounded" or window==math.huge then
                                window=math.max(chain/windup_scale,parser_hold or 0)+CFG.RANGED_PUSH_REQUEST_TTL
                            end
                            -- A finite native action_end can force the heavy branch
                            -- before a late light release or a slowed parser is ready.
                            local forced=start.conditional_state_to_action_input
                            forced=forced and forced.action_end and forced.action_end.input_name
                            if forced and ranged_finite54(start.total_time) and ranged_finite54(window) then
                                window=math.min(window,start.total_time/windup_scale)
                            end
                            local parser_ready=parser_hold~=nil and parser_hold+p.dt or 0
                            -- Forecast includes discrete input delivery; actual
                            -- release always uses observed native parser time.
                            local ready=math.max(chain/windup_scale,parser_ready)
                            if ranged_finite54(window) and window>0 and ready+p.dt<=window+0.00001
                                and (route.raw_input=="weapon_extra_hold" or route.hold_raw49=="weapon_extra_hold"
                                    and route.raw_input=="weapon_extra_pressed") and route.raw_value==true
                                and route.follow_raw_input=="weapon_extra_hold" and route.follow_raw_value==false then
                                result.start_wait=ready+p.dt*2
                                result.hold_fixed_budget54=window+p.dt*2
                                -- MAIN is a bounded liveness lease only. It never
                                -- determines whether the native false input is due.
                                result.hold_budget=result.hold_fixed_budget54+CFG.RANGED_PUSH_REQUEST_TTL
                                allowed=native.native_admission146(ws,ctx,route.input_key,
                                    route.start_action,fixed,route.raw_input)==true
                            end
                        end
                    else
                        local p=ranged_root54(ctx,ws,route.input_key,fixed,route.raw_input)
                        allowed=p~=nil and native.native_admission146(ws,ctx,route.input_key,
                            route.start_action,fixed,route.raw_input)==true
                        if p then result.start_wait=p.dt end
                    end
                    if allowed and request and request.compare143 then
                        -- Offensive candidates compete on their own hit/profile
                        -- and recovery. Emergency defense still uses first contact.
                        local offer=request.compare143(result)
                        if offer and (not best or offer.gain>best.gain or offer.gain==best.gain
                            and offer.contact_hit52<best.contact_hit52) then best=offer end
                    elseif allowed and (not best or result.start_wait + result.damage_time < best.start_wait + best.damage_time)
                        and (not contact_possible or contact_possible(result)) then
                        best = result
                    end
                end
            end
        end
        return best
    end

    function mod._sd_ranged_start_current54(ctx,ws,request,timing)
        local native=mod._sms and mod._sms.action_timing
        if not native or not ctx or not ws or not request or not timing or request.stage=="hold"
            or timing.release or timing.raw_value~=true or request.action~=timing.action_name
            or ws.action_name~=request.source_action or ws.action_start_t~=request.source_start_t
            or ws.action_context_id146~=request.source_context then return false end
        local route=request.route
        local name=route and route.start_action or timing.action_name
        local key=route and route.input_key or timing.input_key
        local raw=route and route.raw_input or timing.raw_input
        if key~=timing.input_key or raw~=timing.raw_input then return false end
        if route then
            local current=ws.template.actions[ws.action_name]
            if not timing.route or route.source_action56~=ws.action_name
                or route.source_settings56~=current or route.start_settings~=ws.template.actions[name]
                or route.contact_settings~=timing.settings
                or route.source_link56~=(current and current.allowed_chain_actions and current.allowed_chain_actions[key])
                or route.source_link56~=timing.route.source_link56
                or route.source_entry56~=timing.route.source_entry56
                or route.source_branch56~=timing.route.source_branch56 then return false end
        end
        local fixed=native.fixed_time(ws)
        return fixed==timing.fixed_t and ranged_root54(ctx,ws,key,fixed,raw)~=nil
            and native.native_admission146(ws,ctx,key,name,fixed,raw)==true
    end

    function mod._sd_ranged_release_current54(ctx,ws,request,timing)
        local route=request and request.route
        local native=mod._sms and mod._sms.action_timing
        if not route or not timing or not timing.route or not timing.release or not native or request.stage~="hold"
            or route.start_settings~=timing.route.start_settings or route.contact_settings~=timing.settings
            or route.follow_input_key~=timing.input_key or route.follow_raw_input~=timing.raw_input
            or timing.raw_value~=false or ws.action_name~=route.start_action
            or not ranged_finite54(ws.time_scale) or ws.time_scale<=0 then return false end
        local fixed=native.fixed_time(ws)
        if fixed~=timing.fixed_t or not ranged_finite54(ws.action_start_t) or fixed<ws.action_start_t then return false end
        local phase=ranged_release_phase54(ctx,ws,route,request,fixed)
        return phase~=nil and not phase.waiting
            and native.native_chain_window146(ws,route.follow_entry,route.follow_raw_input,fixed-ws.action_start_t)==true
            and native.native_admission146(ws,ctx,route.follow_input_key,route.contact_action,fixed,route.follow_raw_input)==true
    end

    -- DEV27: independent offensive scope. No committed-attack record, fake
    -- TTI or defensive interrupt credit. Compare a currently admitted ADS
    -- projectile against the exact inherited Sweep, charging full recovery.
    local Armor49=require("scripts/utilities/attack/armor")
    local Ammo49=require("scripts/utilities/ammo")
    local function positive49(v) return type(v)=="number" and v>0 and v<math.huge end
    function mod._sd_contact_safe49(now)
        if not mod._smart_feature_enabled("SmartMelee") or not mod._smart_feature_enabled("SmartDefense")
            or not _opt("auto_ranged_push",true) or mod._auto_block_required or mod._auto_push_request
            or mod._dodge_request or mod._parry_request or mod._pending_block_unit
            or now<(mod._input_veto_until or 0) then return false end
        for _,rec in ipairs(mod._threat_ranked or {}) do
            if rec and rec.committed and (rec.intersects or rec.hard_disabler or rec.target_me) then return false end
        end
        return true
    end
    -- Only hip hitscan versus an unmetered sweep. No future reload.
    local function direct_contact143(ws,request)
        local id=ws.template_name
        local p3=id=="autogun_p3_m1" or id=="autogun_p3_m2" or id=="autogun_p3_m3"
        local held=p3 and request and request.stage=="hold" and request.route and request.route.kind=="windup"
            and request.normal49 and request.normal49.direct143 and request.route.start_action==ws.action_name
        return (held or ws.action_name=="none") and ws.slot_component and ws.slot_component.special_active==false
            -- DEV27: Bolter / Bolt pistol action_push is a damaging native
            -- bash sweep (autogun_weapon_special_bash / boltpistol_weapon_special)
            -- with a direct shoot_pressed return chain. Phosphor whip stays
            -- out: its ordinary shot carries an unpriced burn effect.
            and (p3 or id=="stubrevolver_p1_m1" or id=="stubrevolver_p1_m2" or id=="galvanic_rifle_p1_m1"
                or id=="bolter_p1_m1" or id=="bolter_p1_m2" or id=="boltpistol_p1_m1" or id=="boltpistol_p1_m2"
                or id=="dual_autopistols_p1_m1" or id=="autogun_p2_m1" or id=="autogun_p2_m2" or id=="autogun_p2_m3"
                or id=="ogryn_heavystubber_p1_m1" or id=="ogryn_heavystubber_p1_m2" or id=="ogryn_heavystubber_p1_m3")
    end
    function mod._sd_direct_value143(normal,hp,clip,timing,contact,scale)
        local shot=normal.action
        local hit=timing.settings
        if not positive49(hp) or not positive49(contact) or not positive49(normal.damage)
            or not positive49(clip) or not positive49(normal.cost) or not positive49(normal.admission)
            or not positive49(scale) or not positive49(timing.recovery49) or not positive49(timing.native_scale56)
            or not ranged_finite54(normal.startup) or normal.startup<0
            or hit.kind~="sweep" or (hit.ammunition_usage or 0)~=0 or hit.consume_ability_usage_cost
            or hit.activate_special_during_sweep or not hit.damage_profile
            or shot.kind~="shoot_hit_scan" or shot.use_charge or shot.ammunition_usage~=normal.admission then return end
        local key=shot.start_input
        local interval=normal.interval
        local burst,cycle=1
        if normal.cadence=="single" or normal.cadence=="burst" then
            local repeat_edge=shot.allowed_chain_actions and shot.allowed_chain_actions[key]
            if not repeat_edge or repeat_edge.action_name~="action_shoot_hip" or repeat_edge.condition_func
                or repeat_edge.running_action_state_requirement or not positive49(repeat_edge.chain_time)
                or not positive49(shot.total_time) then return end
            cycle=math.min(shot.total_time,repeat_edge.chain_time)/scale
            if normal.cadence=="burst" then
                burst=normal.burst143
                if not positive49(interval) or not positive49(burst) or burst<2 or burst%1~=0
                    or normal.startup+(burst-1)*interval>=cycle then return end
            else interval=cycle end
        elseif normal.cadence~="auto" then return end
        if not positive49(interval) then return end
        local ordinary=math.ceil(hp/normal.damage)
        local follow=math.max(0,math.ceil((hp-contact)/normal.damage))
        local rounds=math.ceil(ordinary/burst)*burst
        local remaining=math.ceil(follow/burst)*burst
        if follow>=ordinary or (rounds-1)*normal.cost+math.max(normal.admission,normal.cost)>clip then return end
        local back=hit.allowed_chain_actions and hit.allowed_chain_actions[key]
        local recovery=timing.recovery49
        if back and back.action_name=="action_shoot_hip" and not back.condition_func
            and not back.running_action_state_requirement and positive49(back.chain_time) then
            recovery=math.min(recovery,back.chain_time/timing.native_scale56)
        end
        if recovery<timing.damage_time then return end
        local function firing_window(hits)
            if burst==1 then
                local last=normal.startup+(hits-1)*interval
                return last,last+interval
            end
            local prior=math.floor((hits-1)/burst)
            return prior*cycle+normal.startup+((hits-1)%burst)*interval,(prior+1)*cycle
        end
        local ordinary_hit,ordinary_ready=firing_window(ordinary)
        local first=timing.start_wait+timing.damage_time
        local ready=timing.start_wait+recovery
        local finish=first
        if follow>0 then
            local last,reset=firing_window(follow)
            finish,ready=ready+last,ready+reset
        end
        local gain=math.min(ordinary_hit-finish,ordinary_ready-ready)
        if not positive49(gain) then return end
        return {unit=normal.unit,normal=normal,timing=timing,gain=gain,contact=contact,ordinary=normal.damage,
            ordinary_rounds52=rounds*normal.cost,contact_rounds_upper52=remaining*normal.cost,
            ordinary_ready52=ordinary_ready,contact_ready52=ready,ordinary_hit52=ordinary_hit,contact_hit52=finish}
    end
    -- DEV27 R01-CONTACT 1: native Gauntlet blast point (first-person look
    -- position plus the rotated explosion_offset, ActionMeleeExplosive) and
    -- the native WeaponSystem close-hit test (center-mass node distance minus
    -- breed.explosion_radius below the close radius). The template's minimum
    -- close radius is used as the conservative radius. Current pose only.
    function mod._sd_gauntlet_close_blast27(ctx,unit,breed,action)
        local ex=type(action)=="table" and action.explosion_template
        local offset=type(action)=="table" and action.explosion_offset
        local radius=ex and tonumber(ex.min_close_radius)
        if not ctx or not unit or not breed or not offset or not radius or radius<=0 then return false end
        local ok,inside=pcall(function()
            local own=ScriptUnit.has_extension(ctx.unit,"unit_data_system")
            local fp=own and own:read_component("first_person")
            local rotation,look=fp and fp.rotation,fp and fp.position
            if not rotation or not look then return false end
            local center=look+Quaternion.rotate(rotation,offset:unbox())
            local ud=ScriptUnit.has_extension(unit,"unit_data_system")
            local names=ud and ud.hit_zone_actors and ud:hit_zone_actors("center_mass")
            local actor=names and names[1] and Unit.actor(unit,names[1])
            if not actor then return false end
            local distance=Vector3.distance(center,Unit.world_position(unit,Actor.node(actor)))
            if type(breed.explosion_radius)=="number" then distance=math.max(distance-breed.explosion_radius,0) end
            return distance<radius
        end)
        return ok and inside==true
    end
    -- DEV27 R01-CONTACT 3: a poxburster killed by any damage profile
    -- detonates the full poxwalker_bomber template (BtChaosPoxwalker-
    -- ExplodeAction: radius up to 6, close radius 3, override_friendly_fire
    -- on heroes), always inside contact reach. Returns why an offensive
    -- contact is unsafe: the target is a burster, or, for the Gauntlet
    -- melee_explosive special, a live burster inside the native blast
    -- bound (largest radius entry times the radius stat buffs, plus its
    -- broadphase radius) that is also inside its own blast radius of us.
    -- Missing native data with a burster present is unsafe; no burster
    -- in the scanner cache is safe. Defense-only burster pushes keep
    -- their existing owner.
    local ExplosionTemplates27=require("scripts/settings/damage/explosion_templates")
    function mod._sd_contact_burster_risk27(ctx,unit,action)
        local ud=unit and ScriptUnit.has_extension(unit,"unit_data_system")
        local breed=ud and ud:breed()
        if not ctx or not breed then return "unknown" end
        if BURSTERS[breed.name] then return "target" end
        local ex=type(action)=="table" and action.kind=="melee_explosive" and action.explosion_template
        if not ex then return nil end
        local near
        for u,rec in pairs(mod._threat_cache or {}) do
            if type(rec)=="table" and BURSTERS[rec.name] and HEALTH_ALIVE[u] then
                near=near or {};near[#near+1]=u
            end
        end
        if not near then return nil end
        local pox=type(ExplosionTemplates27)=="table" and ExplosionTemplates27.poxwalker_bomber
        local pox_r=pox and tonumber(pox.radius)
        local r=ex.radius
        if type(r)=="table" then r=math.max(tonumber(r[1]) or 0,tonumber(r[2]) or 0) end
        r=tonumber(r)
        local offset=action.explosion_offset
        if not positive49(pox_r) or not positive49(r) or not offset then return "unknown" end
        local ok,risk=pcall(function()
            local own=ScriptUnit.has_extension(ctx.unit,"unit_data_system")
            local fp=own and own:read_component("first_person")
            local rotation,look=fp and fp.rotation,fp and fp.position
            local me=POSITION_LOOKUP and POSITION_LOOKUP[ctx.unit]
            if not rotation or not look or not me then return "unknown" end
            local buff=ScriptUnit.has_extension(ctx.unit,"buff_system")
            local st=buff and buff:stat_buffs()
            local m=st and st.explosion_radius_modifier or 1
            for _,name in pairs(ex.radius_stat_buffs or {}) do m=m+((st and st[name]) or 1)-1 end
            if not positive49(m) then return "unknown" end
            local center=look+Quaternion.rotate(rotation,offset:unbox())
            for i=1,#near do
                local u=near[i]
                local p=POSITION_LOOKUP[u]
                if not p then return "unknown" end
                local bud=ScriptUnit.has_extension(u,"unit_data_system")
                local bb=bud and bud:breed()
                local margin=bb and tonumber(bb.broadphase_radius) or 0
                if Vector3.distance(center,p)<=r*m+margin and Vector3.distance(me,p)<pox_r+margin then return "near" end
            end
            return nil
        end)
        if not ok then return "unknown" end
        return risk
    end
    function mod._sd_contact_offer49(ctx,ws,now,request,timing)
        mod._sd_contact_deferred49=nil
        local direct=ws and direct_contact143(ws,request)
        if not ctx or not ws or (not direct and ws.template_name~="ogryn_gauntlet_p1_m1") or ws.slot~="slot_secondary"
            or ws.reload_protected19 or ws.reloading or not mod._sd_contact_safe49(now) then return nil end
        local aim=get_mod("SmartAiming")
        local api=mod.smart_api
        if not aim or not api or not api.run_family_optional or not mod._sms or not mod._sms.reach20 then return nil end
        -- DEV27 22 / C01: a budget-deferred comparison means "not decided
        -- yet", never "no offer"; the Core writer then keeps an owned HOLD.
        local entered49,stopped49,produced49=false,false,false
        local function body49(stop)
            if stop() then return nil end
            local pos,fwd=_camera(ctx)
            local held=direct and request and request.stage=="hold" and request.contact_unit49
            local hint=aim.smartdefense_enemy_hint(ctx,ws,nil,now,{pos=pos,fwd=fwd,stop=stop,direct143=direct,held143=held})
            if not hint or not hint.unit or not HEALTH_ALIVE[hint.unit] or hint.disabler
                or request and request.contact_unit49~=hint.unit then return nil end
            local burster27=mod._sd_contact_burster_risk27(ctx,hint.unit,nil)
            if burster27 then mod._sd_bump("contact_burster_"..burster27.."27") return nil end
            local native=mod._sms.action_timing
            local shot=direct and ws.template.actions.action_shoot_hip or ws.template.actions.action_shoot_zoomed
            local normal=request and request.stage=="hold" and request.normal49 or hint.contact_normal49
            if not normal or normal.owner~=ctx.unit or normal.unit~=hint.unit or normal.template~=ws.template
                or normal.action~=shot or not positive49(normal.damage) or not positive49(hint.target_health) then return nil end
            if not request or request.stage~="hold" then
                if normal.context~=ws.action_context_id146 or normal.start~=ws.action_start_t
                    or type(normal.at)~="number" or now<normal.at or now-normal.at>CFG.MOVE_CAPTURE_TTL
                    then return nil end
                if direct then
                    local fixed=native.fixed_time(ws)
                    if not normal.direct143 or not shot or not normal.raw
                        or not ranged_root54(ctx,ws,shot.start_input,fixed,normal.raw)
                        or native.native_admission146(ws,ctx,shot.start_input,"action_shoot_hip",fixed,normal.raw)~=true then return end
                elseif normal.root72 then
                    local fixed=native.fixed_time(ws)
                    if ws.action_name~='none' or not ranged_root54(ctx,ws,'zoom',fixed,'action_two_hold')
                        or native.native_admission146(ws,ctx,'zoom','action_zoom',fixed,'action_two_hold')~=true
                        or native.native_admission146(ws,ctx,'special_action_start','action_start_special',fixed,'weapon_extra_pressed')~=true then return nil end
                elseif native.native_admission146(ws,ctx,"zoom_shoot","action_shoot_zoomed",native.fixed_time(ws),"action_one_pressed")~=true then return nil end
            end
            local clip=ws.slot_component and Ammo49.current_ammo_in_clips(ws.slot_component)
            if not positive49(clip) or not shot or not positive49(shot.ammunition_usage)
                or clip<shot.ammunition_usage then return nil end
            local scale=ranged_special_scale25(ctx,shot)
            if not scale then return end
            local function evaluate(timing)
                if not timing or not timing.route or not positive49(timing.recovery49) or stop() then return nil end
                if direct then
                    -- DEV27 R01-CONTACT 4: per-mark routes are told apart by
                    -- the native route structure from native_special_routes25,
                    -- not by action names: a direct extra press whose start
                    -- is the sweep itself, or a HOLD windup whose native false
                    -- HOLD branch (light release or the timed heavy parser)
                    -- ends in a sweep. The template identity list in
                    -- direct_contact143 is the per-mark contract.
                    local r=timing.route
                    if r.source_action56~="none" or not (r.kind=="sweep" and r.start_action==r.contact_action
                        and timing.raw_input=="weapon_extra_pressed" or r.kind=="windup" and r.effect_kind=="sweep"
                        and r.raw_input=="weapon_extra_hold" and r.follow_raw_input==r.raw_input
                        and r.follow_raw_value==false) then return end
                elseif not timing.route.offense_only49 then return end
                local reach=mod._sms.reach20:action(timing.settings,ws.template)
                if not positive49(reach) or not pos or not fwd then return nil end
                if direct then
                    -- DEV27 R01-CONTACT: bolt shells (Bolter, Bolt pistol) add a
                    -- hitmass/penetration explosion once the native hit distance
                    -- reaches explosion_arming_distance * its stat multiplier
                    -- (hit_scan.lua). The ordinary estimate does not price that
                    -- explosion, so compare only while it cannot arm at contact.
                    local fc=shot and shot.fire_configuration
                    local hs=fc and fc.hit_scan_template
                    local dcfg=hs and hs.damage
                    local arming=type(dcfg)=="table" and dcfg.explosion_arming_distance or nil
                    if arming~=nil then
                        local buff=ScriptUnit.has_extension(ctx.unit,"buff_system")
                        local st=buff and buff:stat_buffs()
                        local m=st and st.explosion_arming_distance_multiplier or 1
                        if not positive49(arming) or type(m)~="number" or m~=m or m<0
                            or arming*m<=reach+1 then return nil end
                    end
                end
                local status=aim.smartmelee_trigger_target23(ctx.unit,{unit=hint.unit},pos,fwd,reach,PI,now,false,timing.settings,ws.template)
                if not status or status.unit~=hint.unit or status.geometry22~="A" or status.first_surface22~=true
                    or not status.hit_zone or stop() then return nil end
                local ud=ScriptUnit.has_extension(hint.unit,"unit_data_system")
                local breed=ud and ud:breed()
                local armor=breed and Armor49.armor_type(hint.unit,breed,status.hit_zone,"melee")
                if not armor then return nil end
                local dmgctx={status=status,hit_zone=status.hit_zone,armor_type=armor,_planner_budget45={stop=stop}}
                local contact=mod._sms.estimate_action_damage(timing.settings,false,dmgctx,{gauntlet49=true})
                if not positive49(contact) or stop() then return nil end
                if direct then
                    if held then
                        -- The comparison was settled before the first HOLD. A
                        -- changed HP breakpoint cannot turn release into a cancel.
                        return {unit=hint.unit,timing=timing,normal=normal}
                    end
                    if request and request.normal49 and (request.normal49.action~=normal.action
                        or request.normal49.template~=normal.template or request.normal49.unit~=normal.unit
                        or request.normal49.context~=normal.context or request.normal49.start~=normal.start) then return end
                    return mod._sd_direct_value143(normal,hint.target_health,clip,timing,contact,scale)
                end
                return contact,breed,status,dmgctx
            end
            if direct and not timing and not request then
                local best=_ranged_special_timing25(ctx,ws,{scope49="OFFENSIVE_CONTACT",compare143=evaluate})
                return not stop() and best or nil
            end
            timing=timing or _ranged_special_timing25(ctx,ws,request or {scope49="OFFENSIVE_CONTACT"})
            if direct then return evaluate(timing) end
            local contact,breed,status,dmgctx=evaluate(timing)
            if not contact then return end
            local blast27=mod._sd_contact_burster_risk27(ctx,hint.unit,timing.settings)
            if blast27 then mod._sd_bump("contact_burster_"..blast27.."27") return nil end
            if not positive49(shot.total_time) then return end
            local repeat_edge=shot.allowed_chain_actions and shot.allowed_chain_actions.zoom_shoot
            local repeat_time=repeat_edge and repeat_edge.action_name=="action_shoot_zoomed"
                and native.chain_time(repeat_edge,"action_one_pressed")
            local zoom=ws.template.actions.action_zoom
            local zoom_edge=timing.settings.allowed_chain_actions and timing.settings.allowed_chain_actions.zoom
            local zoom_time=zoom_edge and zoom_edge.action_name=="action_zoom" and native.chain_time(zoom_edge,"action_two_hold")
            local fire_edge=zoom and zoom.allowed_chain_actions and zoom.allowed_chain_actions.zoom_shoot
            local fire_time=fire_edge and fire_edge.action_name=="action_shoot_zoomed" and native.chain_time(fire_edge,"action_one_pressed")
            local zoom_scale=zoom and ranged_special_scale25(ctx,zoom)
            local contact_scale=ranged_special_scale25(ctx,timing.settings)
            local ammo_upper=timing.settings.ammunition_usage
            if not positive49(repeat_time) or not positive49(shot.spawn_at_time)
                or not positive49(ammo_upper) or not positive49(zoom_time)
                or not positive49(fire_time) or not positive49(zoom_scale)
                or not positive49(contact_scale) then return nil end
            local interval=math.max(shot.total_time,repeat_time)/scale
            local ordinary_hits=math.max(1,math.ceil(hint.target_health/normal.damage))
            -- DEV27 R01-CONTACT 1: the native melee_explosive contact explodes
            -- only when its sweep aborts on the hit with ammunition in the clip
            -- (ActionMeleeExplosive._process_hit), explosion_delay later at the
            -- look position plus explosion_offset. Price only the close blast
            -- of such a hit on a target whose center mass is inside the minimum
            -- close radius, at half weight (the SmartAiming conditional close
            -- effect rule). Anything else stays unpriced.
            local abort=mod._sms.sweep_abort23(timing.settings,false,hint.unit,breed,status.hit_zone,dmgctx)
            if stop() then return nil end
            local blast=0
            local blast_state=abort and clip>=ammo_upper and "CONDITIONAL_ABORT_WITH_AMMO" or "UNPRICED_UNKNOWN"
            if blast_state=="CONDITIONAL_ABORT_WITH_AMMO" and contact<hint.target_health
                and mod._sd_gauntlet_close_blast27(ctx,hint.unit,breed,timing.settings) then
                local close=mod._sms.estimate_action_damage(timing.settings,false,dmgctx,
                    {gauntlet49=true,gauntlet_explosion27=true})
                if stop() then return nil end
                if positive49(close) then
                    blast=math.min(hint.target_health-contact,close)*.5
                    blast_state="PRICED_CLOSE_HALF_WEIGHT"
                end
            end
            local contact_follow=math.max(0,math.ceil((hint.target_health-contact-blast)/normal.damage))
            -- Compare like-for-like completion and readiness, in the current
            -- clip only. Reload/interrupt behavior is not guessed. Reserve the
            -- full possible native effect debit even when abort is uncertain.
            if ordinary_hits*shot.ammunition_usage>clip
                or ammo_upper+contact_follow*shot.ammunition_usage>clip then return nil end
            local contact_start=timing.start_wait or 0
            -- Both alternatives start at the same admitted root. The ADS
            -- alternative pays its native zoom-to-shot setup; the special
            -- alternative pays the native windup and return to ADS below.
            local setup=normal.root72 and math.max(zoom.total_time or 0,fire_time)/zoom_scale or 0
            local ordinary_ready=setup+ordinary_hits*interval
            local ordinary_hit=setup+(ordinary_hits-1)*interval+shot.spawn_at_time/scale
            local return_zoom=math.max(timing.recovery49,zoom_time/contact_scale)
                +math.max(zoom.total_time or 0,fire_time)/zoom_scale
            local contact_ready=contact_start+return_zoom+contact_follow*interval
            local contact_hit=contact_start+timing.damage_time
            if contact_follow>0 then
                contact_hit=contact_start+return_zoom+(contact_follow-1)*interval+shot.spawn_at_time/scale
            elseif blast>0 and contact<hint.target_health then
                -- Completion relies on the blast, which lands explosion_delay
                -- (unscaled native seconds) after the contact.
                contact_hit=contact_hit+(tonumber(timing.settings.explosion_delay) or 0)
            end
            -- Both the same-target completion and the ordinary-ready window
            -- must favor the direct path.
            local gain=math.min(ordinary_ready-contact_ready,ordinary_hit-contact_hit)
            if not positive49(gain) then return nil end
            return {unit=hint.unit,normal=normal,timing=timing,gain=gain,contact=contact,
                ordinary=normal.damage,conditional_explosion=blast_state,blast_credit27=blast,
                ammo_cost_upper=ammo_upper,ordinary_rounds52=ordinary_hits*shot.ammunition_usage,
                contact_rounds_upper52=ammo_upper+contact_follow*shot.ammunition_usage,
                ordinary_ready52=ordinary_ready,contact_ready52=contact_ready,
                ordinary_hit52=ordinary_hit,contact_hit52=contact_hit}
        end
        local offer49=api:run_family_optional("Core.GauntletContact49",.0015,function(stop_raw)
            entered49=true
            local result49=body49(function()
                if stop_raw() then stopped49=true;return true end
                return false
            end)
            produced49=result49~=nil
            return result49
        end)
        if offer49==nil and (not entered49 or stopped49 or produced49) then mod._sd_contact_deferred49=true end
        return offer49
    end

    function _ranged_push_timing(ctx, ws, request, contact_possible)
        if request and request.route then return _ranged_special_timing25(ctx, ws, request) end
        local settings, action_name, input_key = _ranged_push_action_settings(ctx, ws)
        local scale = settings and ranged_special_scale25(ctx, settings)
        if not scale then return _ranged_special_timing25(ctx, ws, request, contact_possible) end
        local radius = tonumber(settings.push_radius) or tonumber(settings.range) or CFG.PUSH_DEFAULT_RADIUS
        local angle = tonumber(settings.outer_push_rad) or tonumber(settings.push_angle) or CFG.PUSH_DEFAULT_ANGLE
        if angle > TWO_PI then angle = math.rad(angle) end
        local native=mod._sms and mod._sms.action_timing
        local fixed=native and native.fixed_time(ws)
        local parser=ranged_root54(ctx,ws,input_key,fixed,"weapon_extra_pressed")
        if not parser or request and request.action~=action_name then return nil end
        local timing = {
            fixed_t=fixed,start_wait=parser.dt,
            block_duration = tonumber(settings.block_duration) or 0,
            damage_time = settings.damage_time or 0,
            radius = radius,
            angle = angle,
            settings = settings,
            action_name = action_name,
            input_key = input_key,
            raw_input = "weapon_extra_pressed",
            raw_value = true,
        }
        if not contact_possible or contact_possible(timing) then return timing end
        return _ranged_special_timing25(ctx, ws, request, contact_possible)
    end

    -- NEXT25: native PushAttack uses a FLAT outer half-angle directly and a
    -- sphere offset by one forward unit and one vertical unit. Do not borrow
    -- the legacy melee cone's angle/2+4deg approximation for ranged push.
    -- One selected target only: no new enemy scan, no camera write, no hit claim.
    function _ranged_push_geometry25(ctx, timing, unit)
        if not ctx or not ctx.unit or not timing or not unit or not HEALTH_ALIVE[unit] then return false end
        local ok, clear = pcall(function()
            local settings = timing.settings
            if timing.route and settings and (settings.kind == "sweep" or timing.route.offense_only49==true
                and settings.kind=="melee_explosive") then
                local aim = get_mod("SmartAiming")
                local geometry = aim and aim.smartmelee_trigger_target23
                local reach_service = mod._sms and mod._sms.reach20
                local ws = _weapon_state(ctx)
                if type(geometry) ~= "function" or not reach_service or not ws or not ws.ranged then return false end
                local reach = reach_service:action(settings, ws.template)
                if type(reach) ~= "number" or reach <= 0 then return false end
                local pos, forward = _camera(ctx)
                local record = mod._threat_cache and mod._threat_cache[unit]
                local status
                if record and record.family == "burster" then
                    local defensive_geometry = aim.smartdefense_push_target27
                    if type(defensive_geometry) ~= "function" or not _burster_push_profile_proven97(timing) then return false end
                    local now, clock = _now(), mod.smart_time
                    status = defensive_geometry(ctx.unit, { unit = unit }, pos, forward, reach, now, settings, ws.template,
                        { owner = "SmartDefense", player = ctx.unit, unit = unit, template = ws.template,
                            action = settings, record = record, epoch = mod._intent_epoch or 0,
                            main_t = now, time_domain = "main", native_profile = true,
                            generation = clock and clock:generation(), simulation = clock and clock:simulation_generation() })
                else
                    status = geometry(ctx.unit, { unit = unit }, pos, forward, reach, PI, _now(), false, settings, ws.template)
                end
                return status and status.first_surface22 == true and status.geometry22 == "A" and status.needs_turn22 == false
            end
            local radius, outer = settings and settings.push_radius, settings and settings.outer_push_rad
            if type(radius) ~= "number" or radius ~= radius or radius <= 0 or radius == math.huge
                or type(outer) ~= "number" or outer ~= outer or outer < 0 or outer == math.huge then return false end
            local ppos, epos = _unit_position(ctx.unit), _unit_position(unit)
            local _, forward = _camera(ctx)
            if not ppos or not epos or not forward then return false end
            forward = _safe_normalize(_horizontal(forward))
            if not forward then return false end
            local offset = settings.push_offset or 0
            if type(offset) ~= "number" or offset ~= offset or math.abs(offset) == math.huge then return false end
            local push_position = ppos + forward * offset
            local direction = _horizontal(epos - push_position)
            local buff = ScriptUnit.has_extension(ctx.unit, "buff_system")
            local stats = buff and buff:stat_buffs()
            local modifier = stats and stats.outer_push_angle_modifier or 1
            if type(modifier) ~= "number" or modifier ~= modifier or modifier < 0 or modifier == math.huge then return false end
            -- DEV27 R01-CONTACT: PushAttack.push hits a unit inside the inner
            -- OR the outer half-angle (each with its own stat modifier), and a
            -- weak push (current stamina below the weapon push cost) applies
            -- the outer profile to every overlapped unit without an angle test.
            -- The branch is recorded for telemetry only; no damage is credited
            -- to a push and no new veto is added here.
            local inner = settings.inner_push_rad
            local inner_modifier = stats and stats.inner_push_angle_modifier or 1
            local half = outer * modifier
            if type(inner) == "number" and inner == inner and inner >= 0 and inner < math.huge
                and type(inner_modifier) == "number" and inner_modifier == inner_modifier
                and inner_modifier >= 0 and inner_modifier < math.huge then
                half = math.max(half, inner * inner_modifier)
            else
                inner = nil
            end
            -- Lua's and/or cannot carry false: call explicitly.
            local weak
            if type(mod._sd_ranged_push_weak27) == "function" then weak = mod._sd_ranged_push_weak27(ctx, stats) end
            local angle = Vector3.length(direction) >= 0.05 and _angle_between(direction, forward) or 0
            if weak ~= true and angle > half then return false end
            timing.push_branch27 = weak == true and "weak" or weak == nil and "unknown"
                or inner and angle <= inner * inner_modifier and "inner" or "outer"
            if not _geometry_clear(push_position, epos) then return false end
            local wm = Managers.world
            if not wm or not wm:has_world("level_world") then return false end
            local world = wm:world("level_world")
            local pw = world and World.physics_world(world)
            if not pw then return false end
            local actors, count = PhysicsWorld.immediate_overlap(pw, "shape", "sphere",
                "position", push_position + forward + Vector3(0, 0, 1), "size", radius,
                "collision_filter", "filter_player_character_push")
            if type(actors) ~= "table" or type(count) ~= "number" then return false end
            for i = 1, math.min(count, 128) do
                if actors[i] and Actor.unit(actors[i]) == unit then return true end
            end
            return false
        end)
        return ok and clear == true
    end

    -- Current reload ACTION is authoritative. `reload_state` may stay non-none after reload.
    -- `reload_shotgun` is Darktide's incremental shell-by-shell family; other reload kinds are
    -- treated as full-magazine transactions for emergency push/sprint preservation policy.
end

-- Original SmartMain pieces 177,178,179,180,181,182,183,184,185,186,187,188,189,190,191,192,193
parts[6] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function _burster_push_profile_proven97(timing)
        local action=timing and timing.settings
        if not action then return false end
        local function melee(profile)
            return type(profile)=="table" and profile.is_push==true
                and profile.stagger_category=="melee"
        end
        -- The native stagger utility requires is_push and stagger_category=melee.
        -- An outer-cone hit must be covered too: do not assume an inner-cone profile
        -- guarantees a stagger in the whole tested action cone.
        if action.kind == "sweep" then
            -- Some native ranged bashes are real melee push damage profiles.
            -- Others (bayonet/uppercut) are not. Check the actual profiles used
            -- by Action.damage_template, including per-sweep and abort/special
            -- overrides. Geometry/admission/escape are separate decisions.
            if not melee(action.damage_profile) then return false end
            local profile_keys = { "damage_profile", "damage_profile_special_active",
                "damage_profile_on_abort", "damage_profile_special_active_on_abort" }
            for i = 1, #profile_keys do
                local profile = action[profile_keys[i]]
                if profile ~= nil and not melee(profile) then return false end
            end
            local sweeps = action.sweeps
            if type(sweeps) ~= "table" or #sweeps == 0 or #sweeps > 16 then return false end
            for i = 1, #sweeps do
                local sweep = sweeps[i]
                if type(sweep) ~= "table" then return false end
                for j = 1, #profile_keys do
                    local profile = sweep[profile_keys[j]]
                    if profile ~= nil and not melee(profile) then return false end
                end
            end
            return true
        end
        return melee(action.inner_damage_profile) and melee(action.outer_damage_profile)
    end

    function _push_would_neutralize(ctx, timing, rec)
        if not rec or not rec.unit or not HEALTH_ALIVE[rec.unit] then return false end
        if not _target_in_push_cone(ctx, timing, rec.unit, CFG.PUSH_MAX_TARGET_DISTANCE_EXTRA) then return false end
        -- Dump-backed certainty: a Hound pouncing its primary target explicitly observes
        -- action_push.has_pushed. For generic enemies we only claim guaranteed neutralization
        -- for ordinary horde bodies. Elite/special/monster stagger resistance is deliberately
        -- NOT guessed; this keeps the manual-push veto causal instead of optimistic.
        if rec.family == "hound" and rec.target_me then return true end
        -- Native chaos_poxwalker_bomber_breed.always_stagger_on_melee_push=true.
        -- Do not assume stagger for any other elite/special.
        if rec.family == "burster" and rec.breed
            and rec.breed.always_stagger_on_melee_push == true
            and _burster_push_profile_proven97(timing) then return true end
        if rec.tags and (rec.tags.monster or rec.tags.captain or rec.tags.cultist_captain
            or rec.tags.elite or rec.tags.special) then return false end
        return rec.family == "melee" and rec.is_horde == true
    end

    function _push_safety(ctx, ws, now)
        local timing = _push_timing(ws)
        if not timing then return "unknown", nil, nil, nil end
        local unsafe, beneficial = false, false
        local cause
        local benefits = setmetatable({}, { __mode = "k" })
        local records = (mod.smart_api and mod.smart_api:threats()) or {}
        for i = 1, #records do
            local rec = records[i]
            local impact=_remaining_defense_tti14617(rec,now)
            if rec.committed and impact then
                local can_neutralize = _push_would_neutralize(ctx, timing, rec)
                local neutralizes = can_neutralize
                    and (timing.start_wait or 0) + timing.damage_time + CFG.PUSH_SAFETY_MARGIN < impact
                if neutralizes then
                    beneficial = true
                    benefits[rec.unit] = { family = rec.family, target_me = rec.target_me == true }
                end

                -- Causal manual-input veto. A push is UNSAFE only if the CURRENT proven block
                -- would cover a live, exact, local-player-targeted melee impact, while starting
                -- the push would drop blocking before that impact and the push itself cannot
                -- neutralize that attacker first. Notice there is intentionally NO upper bound
                -- at damage_time: an elite can still hit after our push effect if stagger was not
                -- proven, so any impact after block_duration remains unsafe in that case.
                local block_protects = rec.safety_veto_proven == true and _can_block_threat(ctx, ws, rec)
                local vulnerable_window = block_protects
                    and impact > timing.start_wait + timing.block_duration + CFG.PUSH_SAFETY_MARGIN
                if vulnerable_window and not neutralizes then
                    unsafe, cause = true, rec
                    break
                end
            end
        end
        if unsafe then return "unsafe", timing, cause, benefits end
        if beneficial then return "beneficial", timing, nil, benefits end
        return "neutral", timing, nil, benefits
    end

    -- -------------------------------------------------------------------------
    -- Dodge budget / movement geometry
    -- -------------------------------------------------------------------------
    -- Only native dodge component timestamps use this clock. Synthetic ticket
    -- deadlines, input pulse ages and logging throttles deliberately remain on main.
    function mod._sd_dodge_now()
        if mod.smart_time then
            local t=mod.smart_time:now('fixed')
            return t,t and 'fixed' or 'unavailable'
        end
        local fixed = mod._sd_fixed_frame
        if fixed and type(fixed.get_latest_fixed_time) == "function" then
            local ok, t = pcall(fixed.get_latest_fixed_time)
            if ok and type(t) == "number" and t == t and t >= 0 and t < math.huge then
                return t, "fixed"
            end
        end
        return nil, "unavailable" -- fixed component deadlines require fixed time
    end

    local function native_dodge_number23(v)
        return type(v)=='number' and v==v and v>-math.huge and v<math.huge
    end
    function _dodge_state(ctx)
        local ude = _unit_data(ctx.unit)
        local ds = ude and ude:read_component("dodge_character_state")
        local ms = ude and ude:read_component("movement_state")
        local now, clock = mod._sd_dodge_now()

        local weapon_ext = ScriptUnit.has_extension(ctx.unit, "weapon_system")
        local weapon_dodge_template, template_known58
        if weapon_ext and weapon_ext.dodge_template then
            local ok, tpl = pcall(weapon_ext.dodge_template, weapon_ext)
            if ok then weapon_dodge_template,template_known58 = tpl,true end
        end
        local buff_ext = ScriptUnit.has_extension(ctx.unit, "buff_system")
        local stat_buffs,buff_known58
        if buff_ext and buff_ext.stat_buffs then
            local ok, buffs = pcall(buff_ext.stat_buffs, buff_ext)
            if ok and buffs then stat_buffs,buff_known58 = buffs,true end
        end
        stat_buffs = stat_buffs or {}

        local consecutive = ds and tonumber(ds.consecutive_dodges) or 0
        local reset_t = ds and tonumber(ds.consecutive_dodges_cooldown) or 0
        local cooldown_t = ds and tonumber(ds.cooldown) or 0
        local extra = math.round(tonumber(stat_buffs.extra_consecutive_dodges) or 0)
        local dr_start = (weapon_dodge_template and tonumber(weapon_dodge_template.diminishing_return_start) or 2) + extra
        -- Mirror PlayerCharacterStateDodging._calculate_dodge_diminishing_return exactly:
        -- its local `dr_limit` is dr_start + the weapon template's diminishing_return_limit.
        local dr_limit = dr_start + (weapon_dodge_template and tonumber(weapon_dodge_template.diminishing_return_limit) or 1)
        if dr_limit <= 0 then dr_limit = 1 end
        local dr_distance_modifier = weapon_dodge_template and tonumber(weapon_dodge_template.diminishing_return_distance_modifier) or 1
        local reset_ready = now ~= nil and now > reset_t
        local dodge_cost,free_known58=1,false
        if buff_ext and type(buff_ext.has_keyword)=='function' then
            local ok,free=pcall(buff_ext.has_keyword,buff_ext,'free_dodges')
            if ok and type(free)=='boolean' then
                free_known58=true
                if free then dodge_cost=0 end
            end
        end
        local next_count = reset_ready and dodge_cost or consecutive + dodge_cost
        local max_cd = NetworkConstants and NetworkConstants.max_consecutive_dodges or 255
        next_count = math.min(next_count, max_cd)
        local clamped = math.min(next_count, dr_limit + dr_start)
        local base = 1 - dr_distance_modifier
        local next_factor = base + dr_distance_modifier * (1 - math.clamp(clamped - dr_start, 0, dr_limit) / dr_limit)
        local full_remaining = reset_ready and dr_start or math.max(0, dr_start - consecutive)

        -- NEXT23: defaults above mirror native arithmetic, but cannot prove
        -- that a missing replicated component/cooldown is ready for an input.
        local native_ready23=ds~=nil and ms~=nil and now~=nil
            and native_dodge_number23(ds.consecutive_dodges) and ds.consecutive_dodges>=0
            and native_dodge_number23(ds.consecutive_dodges_cooldown) and native_dodge_number23(ds.cooldown)
            and native_dodge_number23(next_factor)
            and template_known58==true and buff_known58==true and free_known58==true
            and (stat_buffs.extra_consecutive_dodges==nil or native_dodge_number23(stat_buffs.extra_consecutive_dodges))

        return {
            component = ds,
            native_ready23 = native_ready23,
            consecutive = consecutive,
            reset_t = reset_t,
            reset_eta = reset_ready and 0 or (now and math.max(0, reset_t - now) or nil),
            cooldown_t = cooldown_t,
            cooldown_eta = now and math.max(0, cooldown_t - now) or nil,
            native_now = now,
            clock = clock,
            clock_known = now ~= nil,
            dodging = ms and ms.is_dodging == true or false,
            sliding = ms and ms.method == "sliding" or false,
            weapon_dodge_template = weapon_dodge_template,
            extra_consecutive = extra,
            dr_start = dr_start,
            dr_limit = dr_limit,
            next_count = next_count,
            next_factor = next_factor,
            dodge_cost58 = dodge_cost,
            full_remaining = full_remaining,
        }
    end

    function _dodge_budget_scarce(ctx)
        local ds = _dodge_state(ctx)
        if ds.dodging or ds.sliding then return true, ds end
        if ds.cooldown_eta and ds.cooldown_eta > 0.01 then return true, ds end
        -- Mirrors the 1.12.5 state machine: a dodge is full-quality through dr_start;
        -- weapon dodge_template and extra_consecutive_dodges are read at runtime so the
        -- September 29 balance patch can change them without a hard-coded charge table.
        local degraded_next = (ds.next_factor or 1) < 0.999
        local last_full = (ds.full_remaining or 0) <= 1
        return degraded_next or last_full, ds
    end

    -- OFFLINE58: the player mover, not the AI navigation mesh, determines
    -- support. Every sample is at exact XY in a bounded local height band.
    -- Nav projection is corroboration only; it cannot substitute for floor.
    local function dodge_ground57(pw,pos,up,down,parent)
        local hit,point,_,normal,actor=PhysicsWorld.raycast(pw,pos+Vector3(0,0,up),Vector3.down(),up+down,
            'closest','collision_filter','filter_player_mover')
        if hit==false then return nil,'terrain-unsafe-no-local-floor' end
        if hit~=true or not point or not normal or not actor
            or not native_dodge_number23(point.z) or not native_dodge_number23(normal.z) then
            return nil,'terrain-unknown-floor-result'
        end
        if point.z<pos.z-down-.001 or point.z>pos.z+up+.001 or normal.z<.55 then
            return nil,'terrain-unsafe-height-or-slope'
        end
        if Actor.is_static(actor) then
            if parent and Actor.unit(actor)~=parent then return nil,'terrain-unknown-platform-transition' end
            return point,nil,parent~=nil
        end
        -- Only a current native platform parent is qualified as non-static
        -- support. Do not treat enemies, movable debris or a lift in motion as
        -- stable ground; moving support is re-probed and never cached.
        if parent and Actor.is_kinematic(actor) and Actor.unit(actor)==parent then
            local platform=ScriptUnit.has_extension(parent,'moveable_platform_system')
            local motion=platform and platform:movement_since_last_fixed_update()
            if motion then
                local len=Vector3.length(motion)
                if native_dodge_number23(len) and len<=.025 then return point,nil,true end
            end
        end
        return nil,'terrain-unknown-moving-support'
    end

    -- Native on_enter distance, not the animation-time approximation. Use
    -- the current next diminishing-return factor and exact sticky semantics.
    -- Allow for a reset or sticky expiry at the imminent native fixed step,
    -- and for the final native velocity integration overshoot, not a blanket
    -- full-quality envelope on every exhausted dodge.
    function mod._sd_dodge_travel57(ctx,ds,phase)
        local ok,travel,prediction,proof,reason=pcall(function()
            local ude=ctx and _unit_data(ctx.unit)
            local ground=ude and ude:read_component('inair_state')
            local loc=ude and ude:read_component('locomotion')
            local state=ude and ude:read_component('character_state')
            local movement=ude and ude:read_component('movement_state')
            local sweep=ude and ude:read_component('action_sweep')
            local action=ude and ude:read_component('weapon_action')
            local inv=ude and ude:read_component('inventory')
            if not ground or not loc or not state or not movement or not sweep or not action or not inv then
                return nil,nil,nil,'native-unknown-components'
            end
            if ground.on_ground~=true then return nil,nil,nil,'native-inadmissible-airborne' end
            if movement.is_dodging or movement.method=='sliding' then
                return nil,nil,nil,'native-inadmissible-movement'
            end
            local weapon=ScriptUnit.has_extension(ctx.unit,'weapon_system')
            local buff=ScriptUnit.has_extension(ctx.unit,'buff_system')
            local archetype=ude:archetype()
            local base=archetype and archetype.dodge
            if not weapon or type(weapon.dodge_template)~='function' or not buff or not base then
                return nil,nil,nil,'native-unknown-template'
            end
            local tpl=weapon:dodge_template()
            local stats=buff:stat_buffs()
            local distance=tpl and tpl.base_distance or base.base_distance
            local scale=tpl and tpl.distance_scale or 1
            local speed=tpl and tpl.speed_modifier or 1
            local db=stats and stats.dodge_distance_modifier
            local sb=stats and stats.dodge_speed_multiplier
            local step=Managers.state.game_session.fixed_time_step
            local curve=tpl and tpl.dodge_speed_at_times or base.dodge_speed_at_times
            ds=ds or _dodge_state(ctx)
            local factor=ds and ds.next_factor
            for _,v in ipairs({distance or false,scale or false,speed or false,db or false,sb or false,step or false,factor or false}) do
                if not native_dodge_number23(v) or v<=0 then return nil,nil,nil,'native-unknown-distance' end
            end
            if not ds.native_ready23 or type(curve)~='table' or #curve==0 or ds.weapon_dodge_template~=tpl then
                return nil,nil,nil,'native-unknown-resource'
            end
            if ds.cooldown_eta and ds.cooldown_eta>((phase=='commit' or phase=='getter') and 0 or math.min(step,.02)) then return nil,nil,nil,'native-inadmissible-cooldown' end
            local sticky,sticky_upper,sticky_t=1,1,0
            if sweep.is_sticky==true then
                local native_template=require('scripts/utilities/weapon/weapon_template').current_weapon_template(action)
                local _,settings=mod._sms_Action.current_action(action,native_template)
                local hit=settings and (action.special_active_at_start and settings.hit_stickyness_settings_special_active
                    or settings.hit_stickyness_settings)
                if not hit or not hit.damage then return nil,nil,nil,'native-unknown-sticky' end
                if hit.disallow_dodging then return nil,nil,nil,'native-inadmissible-sticky' end
                sticky=hit.dodge_factor or (hit.damage.dodge_damage_profile and .75 or 1)
                if not native_dodge_number23(sticky) or sticky<=0 then return nil,nil,nil,'native-unknown-sticky-distance' end
                sticky_t=sweep.sweep_aborted_t
                local duration=hit.duration
                -- Native exits on target death, stealth, or timeout. Use the
                -- minimum dead-target deadline as the earliest stable bound.
                local earliest=native_dodge_number23(duration) and duration*(hit.min_sticky_time or .5)
                local alive=sweep.sweep_aborted_unit and ALIVE[sweep.sweep_aborted_unit]
                local invisible=buff:has_keyword('invisible')
                local stable=native_dodge_number23(sticky_t) and earliest and alive==true and invisible==false
                    and ds.native_now+step*2<sticky_t+earliest
                sticky_upper=stable and sticky or math.max(1,sticky)
            elseif sweep.is_sticky~=false then return nil,nil,nil,'native-unknown-sticky' end
            local upper=factor
            if factor<1 and ds.reset_t<=ds.native_now+step*2 then
                upper=1 -- possible native resource reset before input consumption
            end
            local maximum=0
            for i=1,#curve do
                local v=curve[i].speed
                if not native_dodge_number23(v) or v<0 then return nil,nil,nil,'native-unknown-speed-curve' end
                -- Native scales only the >4 speed curve values with the
                -- unbuffed distance scale; final tail can also be unscaled.
                maximum=math.max(maximum,v,v>4 and v*scale*upper or v)
            end
            local nominal=distance*scale*db*factor*sticky
            local bound=distance*scale*db*upper*sticky_upper
                +maximum*speed*upper*sb*(db/scale)*step+.12
            local p=loc.position
            if not p or not native_dodge_number23(p.x) or not native_dodge_number23(p.y)
                or not native_dodge_number23(p.z) or not native_dodge_number23(bound)
                or bound<nominal or bound>18 then return nil,nil,nil,'native-unknown-envelope' end
            local clock=mod.smart_time
            local main=clock and clock:now('main')
            -- Only scalars and stable identity handles are retained. The
            -- current position and camera direction are re-read for commit.
            local witness={unit=ctx.unit,weapon=weapon,template=tpl,slot=inv.wielded_slot,
                action=action.current_action_name,action_template=action.template_name,
                action_start=action.start_t,action_context=action.action_context_id,
                state=state.state_name,entered=state.entered_t,method=movement.method,
                parent=loc.parent_unit,x=p.x,y=p.y,z=p.z,fixed=ds.native_now,main=main,
                generation=clock and clock:generation(),simulation=clock and clock:simulation_generation(),
                epoch=mod._intent_epoch or 0,sample=mod._sd_dodge_sample58,
                count=ds.consecutive,reset=ds.reset_t,cooldown=ds.cooldown_t,cost=ds.dodge_cost58,
                base_distance=distance,scale=scale,speed=speed,db=db,sb=sb,step=step,
                factor=factor,upper=upper,sticky=sticky,sticky_upper=sticky_upper,sticky_t=sticky_t,
                bound=bound,nominal=nominal}
            return bound,nominal,witness
        end)
        if ok then return travel,prediction,proof,reason end
        return nil,nil,nil,'native-unknown-read-error'
    end

    function _geometry_clear(from, to)
        local ok, clear = pcall(function()
            local wm = Managers.world
            if not wm or not wm:has_world("level_world") then return false end
            local world = wm:world("level_world")
            local pw = world and World.physics_world(world)
            if not pw then return false end
            local diff = to - from
            local dist = Vector3.length(diff)
            if dist < 0.05 then return true end
            local hit = PhysicsWorld.raycast(
                pw, from + Vector3(0, 0, 0.45), diff / dist, dist,
                "closest", "types", "statics", "collision_filter", "filter_ray_aim_assist_line_of_sight"
            )
            return not hit
        end)
        return ok and clear == true
    end

    function _camera_basis(ctx)
        local ok,f,r=pcall(function()
            local ude=ctx and _unit_data(ctx.unit)
            local fp=ude and ude:read_component('first_person')
            local rot=fp and fp.rotation
            if not rot then return nil end
            local forward=_horizontal(Quaternion.forward(rot))
            local len=Vector3.length(forward)
            if not native_dodge_number23(len) or len<.0001 then return nil end
            forward=forward/len
            -- Native Dodge rotates relative axes by the flat first-person
            -- forward; use the corresponding horizontal right, not view roll.
            return forward,Vector3(forward.y,-forward.x,0)
        end)
        if ok then return f,r end
    end

    -- InputService movement is an engine Vector3 userdata. It is valid only for the
    -- current callback/frame; caching it on mod.* across frames can later turn .x/.y into
    -- "Vector3 or Vector4 expected, got userdata". Persist only plain Lua numbers.
    function _move_xy(v)
        if v == nil then return nil, nil end
        if type(v) == "table" then
            return tonumber(v.x) or 0, tonumber(v.y) or 0
        end
        local ok, x, y = pcall(function()
            return v.x or 0, v.y or 0
        end)
        if not ok then return nil, nil end
        return tonumber(x) or 0, tonumber(y) or 0
    end

    function _move_world(ctx)
        local v = mod._move_input
        if not v or _now() - (mod._move_input_t or -100) > CFG.MOVE_CAPTURE_TTL then return nil end
        local x, y = _move_xy(v)
        if x == nil or math.abs(x) + math.abs(y) < 0.2 then return nil end
        local f, r = _camera_basis(ctx)
        if not f or not r then return nil end
        return _safe_normalize(r * x + f * y)
    end

    local function dodge_world58()
        local wm=Managers.world
        local world=wm and wm:has_world('level_world') and wm:world('level_world')
        local pw=world and World.physics_world(world)
        return world,pw
    end

    local function mover_segment58(pw,a,b)
        local delta=b-a
        local len=Vector3.length(delta)
        if not native_dodge_number23(len) then return nil end
        if len<.01 then return true end
        local hit=PhysicsWorld.raycast(pw,a+Vector3(0,0,.50),delta/len,len,
            'closest','collision_filter','filter_player_mover')
        if hit==true then return false end
        if hit==false then return true end
        return nil
    end

    local function corridor58(pw,ppos,dir,distance,nominal,parent,landing_margin)
        if not pw then return false,'terrain-unknown-physics' end
        if not ppos or not dir or not native_dodge_number23(distance) or distance<=0 or distance>18 then
            return false,'terrain-unknown-distance'
        end
        -- Local, progressive floor heights allow stairs and ramps without
        -- snapping a ledge sample to a distant/lower navigation triangle.
        local first,why,moving=dodge_ground57(pw,ppos,.30,.32,parent)
        if not first then return false,why end
        local points={first}
        local previous=first
        local steps=math.max(2,math.ceil(distance/.35))
        for i=1,steps do
            local xy=ppos+dir*(distance*i/steps)
            local ground,err,dynamic=dodge_ground57(pw,Vector3(xy.x,xy.y,previous.z),.45,.38,parent)
            if not ground then return false,err end
            moving=moving or dynamic
            points[#points+1]=ground
            previous=ground
        end
        -- Keep lateral support at both the predicted stop and the bounded
        -- final position. A short dodge need not reserve a full-quality path.
        local side=Vector3(dir.y,-dir.x,0)*landing_margin
        local stops={previous}
        if nominal and distance-nominal>.22 then
            local i=math.max(1,math.min(steps+1,math.floor(nominal/distance*steps+.5)+1))
            local base=points[i]
            local xy=ppos+dir*nominal
            local point,err,dynamic=dodge_ground57(pw,Vector3(xy.x,xy.y,base.z),.45,.38,parent)
            if not point then return false,err end
            moving=moving or dynamic;stops[#stops+1]=point
        end
        for _,stop in ipairs(stops) do
            for _,offset in ipairs({side,-side}) do
                local edge,err,dynamic=dodge_ground57(pw,stop+offset,.36,.34,parent)
                if not edge then return false,err end
                moving=moving or dynamic
            end
        end
        -- A single clear body-height ray is enough on level/linear ground.
        -- For a stair or broken slope use each actual local floor segment;
        -- do not mistake a ramp crest for a solid wall or skip a real wall.
        local linear=true
        for i=2,#points-1 do
            local expected=first.z+(previous.z-first.z)*(i-1)/steps
            if math.abs(points[i].z-expected)>.14 then linear=false;break end
        end
        local clear=linear and mover_segment58(pw,first,previous)
        if not clear then
            for i=2,#points do
                local segment=mover_segment58(pw,points[i-1],points[i])
                if segment~=true then return false,segment==false and 'terrain-unsafe-obstacle' or 'terrain-unknown-obstacle' end
            end
        end
        -- Optional navigation witness, once per corridor, not at every floor
        -- sample. Missing/AI-disconnected mesh does not veto supported player
        -- surfaces. It never makes a missing physical sample safe.
        local nav_ok,on_nav=pcall(function()
            local nmm=Managers.state and Managers.state.nav_mesh
            local nav=nmm and nmm:nav_world()
            if not nav then return false end
            local tl=nmm.client_traverse_logic and nmm:client_traverse_logic()
            local a=NavQueries.position_on_mesh(nav,first,.18,.18,tl)
            local b=NavQueries.position_on_mesh(nav,previous,.18,.18,tl)
            return a and b and NavQueries.ray_can_go_projected(nav,a,b,tl)==true
        end)
        return true,nav_ok and on_nav and 'terrain-supported-nav' or 'terrain-supported-player-mover',not moving
    end

    -- R18: a wall in the dodge path stops the native mover; it does not drop
    -- the player. The native benefit is the dodge state (Dodge.is_dodging
    -- plus target_dodged_during_attack latch): minion melee reach drops to
    -- min(2.4, reach) and the reach cone tightens to 0.94 (minion_attack.lua).
    -- So a dodge cut short by a wall still evades once it gives ~0.8 m of
    -- displacement. Return that bounded distance; floor/ledge checks are
    -- re-run on it by the caller, so a ledge before the wall still vetoes.
    local function obstacle_short_r18(pw,origin,dir,distance)
        if not pw or not origin or not dir or not native_dodge_number23(distance) or distance<1.2 then return nil end
        local hit,_,dist=PhysicsWorld.raycast(pw,origin+Vector3(0,0,.50),dir,distance,
            'closest','collision_filter','filter_player_mover')
        if hit~=true or not native_dodge_number23(dist) then return nil end
        local short=dist-.45
        if short<.80 or short>=distance then return nil end
        return short
    end

    -- Slide and the generic outward-walk caller retain their own distance
    -- contract. Do not require a ready dodge, dodge buffs or dodge cache.
    function _path_clear(ppos,dir,distance)
        local ok,clear,why=pcall(function()
            local _,pw=dodge_world58()
            return corridor58(pw,ppos,dir,distance,nil,nil,.22)
        end)
        if not ok then return false,'terrain-unknown-query-error' end
        return clear==true,why
    end

    local function same_dodge_witness58(a,b)
        if not a or not b then return false end
        for k,v in pairs(a) do if b[k]~=v then return false end end
        for k,v in pairs(b) do if a[k]~=v then return false end end
        return true
    end

    -- A bounded cache for exactly the same main/fixed input sample, equipment,
    -- native state and horizontal path. Re-probe when entering a different
    -- input sample (including commit after main-thread planning); no cache for
    -- moving support. Cache the expensive corridor only, not input admission.
    function mod._sd_dodge_path58(ctx,dir,travel,prediction,proof,phase)
        local ok,clear,why,short=pcall(function()
            if not ctx or not proof or proof.unit~=ctx.unit or not dir
                or not native_dodge_number23(dir.x) or not native_dodge_number23(dir.y) then
                return false,'terrain-unknown-context'
            end
            local world,pw=dodge_world58()
            if not world or not pw then return false,'terrain-unknown-physics' end
            local f,r=_camera_basis(ctx)
            if not f or not r then return false,'terrain-unknown-view' end
            local witness={}
            for k,v in pairs(proof) do witness[k]=v end
            witness.world,witness.physics,witness.fx,witness.fy=world,pw,f.x,f.y
            local cache=mod._sd_dodge_geometry58
            local reusable=proof.parent==nil and proof.sample~=nil and native_dodge_number23(proof.main)
                and native_dodge_number23(proof.fixed) and proof.generation~=nil and proof.simulation~=nil
            if not reusable or not cache or not same_dodge_witness58(cache.witness,witness) then
                cache={witness=witness,entries={}}
                mod._sd_dodge_geometry58=reusable and cache or nil
            end
            for _,entry in ipairs(cache.entries) do
                if entry.x==dir.x and entry.y==dir.y and entry.distance==travel and entry.nominal==prediction then
                    mod._sd_bump('dodge58_cache_hit')
                    return entry.safe,entry.reason,entry.short
                end
            end
            mod._sd_bump('dodge58_corridor_probe')
            local origin=Vector3(proof.x,proof.y,proof.z)
            local safe,reason,static=corridor58(pw,origin,dir,travel,prediction,proof.parent,.22)
            local short
            if not safe and mod._sd_dodge_reason58(reason)=='terrain_unsafe' then
                -- R18: wall-limited dodge; floor and ledge re-checked up to the wall.
                short=obstacle_short_r18(pw,origin,dir,travel)
                if short then
                    local ok2,why2,static2=corridor58(pw,origin,dir,short,nil,proof.parent,.22)
                    if ok2 then
                        safe,reason,static=true,'terrain-supported-short-obstacle',static2
                        mod._sd_bump('dodge58_short_obstacle_r18')
                    else short=nil end
                end
            end
            if safe and reason=='terrain-supported-player-mover' then mod._sd_bump('dodge58_player_floor_fallback') end
            if not safe then mod._sd_bump('dodge58_candidate_'..mod._sd_dodge_reason58(reason)) end
            if safe and static and reusable and #cache.entries<4 then
                cache.entries[#cache.entries+1]={x=dir.x,y=dir.y,distance=travel,nominal=prediction,safe=true,reason=reason,short=short}
            end
            return safe,reason,short
        end)
        if not ok then return false,'terrain-unknown-query-error' end
        return clear==true,why,clear==true and short or nil
    end

    function mod._sd_dodge_reason58(reason)
        local label=tostring(reason or '')
        if label:find('terrain-unsafe',1,true)==1 then return 'terrain_unsafe' end
        if label:find('terrain-unknown',1,true)==1 then return 'terrain_unknown' end
        if label=='native-inadmissible-cooldown' then return 'native_cooldown' end
        if label:find('native-inadmissible',1,true)==1 then return 'native_inadmissible' end
        if label:find('native-unknown',1,true)==1 then return 'native_resource' end
        if label:find('manual',1,true) or label:find('opposed',1,true) then return 'manual_axes' end
        if label:find('deadline',1,true) then return 'expired' end
        if label:find('budget',1,true) then return 'budget_deferred' end
        return 'axes_unknown'
    end

    -- Revalidate native state and the actual (possibly quantized) axes at
    -- input delivery. No native writes or native admission bypass.
    function mod._sd_dodge_commit_geometry57(ctx,physical,planned,phase)
        phase=phase or 'preflight'
        mod._sd_bump('dodge58_'..phase)
        local ok,safe,why=pcall(function()
            local adapter=mod._sd_dodge_axes138
            if not ctx or not adapter then return false,'native-unknown-context' end
            local allowed,why,x,y=adapter.preflight(physical,planned)
            if not allowed then return false,why end
            if planned then x,y=planned.x,planned.y end
            if not native_dodge_number23(x) or not native_dodge_number23(y) then return false,'axes-unavailable' end
            local f,r=_camera_basis(ctx)
            local travel,prediction,proof,reason=mod._sd_dodge_travel57(ctx,nil,phase)
            if not travel then return false,reason end
            if not f or not r then return false,'terrain-unknown-view' end
            local dir=_safe_normalize(r*x+f*y)
            if not dir then return false,'axes-direction-unavailable' end
            return mod._sd_dodge_path58(ctx,dir,travel,prediction,proof,phase)
        end)
        if not ok then safe,why=false,'terrain-unknown-commit-error' end
        -- R20: the same wall-adjacent dodge chosen against a ranged shot
        -- stays valid at delivery (native ranged dodge = dodge state only).
        local wall20=mod._sd_dodge_ranged_wall_r20
        if not safe and why=='terrain-unsafe-obstacle' and wall20 and _now()<wall20.until_t
            and (not planned or (planned.x==wall20.x and planned.y==wall20.y)) then
            safe,why=true,'terrain-supported-ranged-state-r20'
        end
        if not safe then mod._sd_bump('dodge58_veto_'..mod._sd_dodge_reason58(why)) end
        return safe==true,why
    end

    function mod._sd_dodge_terrain_veto57(now,reason)
        mod._sd_settle_dodge_cooldown141(now,false)
        mod._dodge_request,mod._dodge_request_hard=false,false
        mod._dodge_move_override,mod._dodge_force_move=nil,false
        mod._dodge_move_until,mod._dodge_get_injected_until=0,-100
        mod._dodge_manual_axes14615=nil
        mod._dodge_impact_deadline14615=nil
        mod._sd_dodge_geometry58=nil
        mod._dodge_get_ticket58=nil
        local bucket=mod._sd_dodge_reason58(reason)
        if bucket=='terrain_unsafe' or bucket=='terrain_unknown' then mod._sd_bump('dodge_terrain_veto57') end
        mod._sd_bump('elite140_dodge_commit_veto')
        mod._sd_bump('dodge58_terminal_'..bucket)
        if now-(mod._dodge_terrain_log57 or -100)>=2 then
            mod._dodge_terrain_log57=now
            mod:info('SMARTDEFENSE DODGE58 auto input withheld: %s',tostring(reason))
        end
    end

    function _dodge_destination_risk97(ctx,dest,rec)
        local risk=0
        for enemy,evidence in pairs(mod._threat_cache or {}) do
            if enemy~=(rec and rec.unit) and HEALTH_ALIVE[enemy] and evidence then
                local pos=_unit_position(enemy)
                if pos then
                    local d=Vector3.distance(_horizontal(pos),_horizontal(dest))
                    if evidence.family=="burster" and evidence.committed and d<6.0 then
                        -- Avoid escaping one exploding burster into another blast.
                        risk=risk+(6.0-d)*5
                    end
                    if d<3.5 then
                        local name=tostring(evidence.name or '')
                        local disabler=evidence.hard_disabler or name:find('netgunner',1,true)
                            or name:find('mutant',1,true) or name:find('hound',1,true)
                        local crusher=name:find('ogryn_armored_executor',1,true)
                            or name:find('ogryn_executor',1,true)
                        if (disabler or crusher) and d<3.0 then
                            return math.huge
                        end
                        if evidence.committed then
                            risk=risk+math.max(0,3.5-d)*(evidence.hard_disabler and 15 or 3)
                        end
                    end
                end
            end
        end
        return risk
    end

    function _choose_dodge_direction(ctx, rec, allow_backward)
        local ppos, epos = _unit_position(ctx.unit), rec and _unit_position(rec.unit)
        if not ppos or not epos then return nil,'terrain-unknown-position' end
        local incoming = _safe_normalize(_horizontal(ppos - epos))
        local f, r = _camera_basis(ctx)
        if not incoming or not f or not r then return nil,'terrain-unknown-view' end
        local travel,prediction,proof,reason=mod._sd_dodge_travel57(ctx)
        if not travel then return nil,reason end
        ppos=Vector3(proof.x,proof.y,proof.z)
        incoming=_safe_normalize(_horizontal(ppos-epos))
        if not incoming then return nil,'terrain-unknown-incoming' end
        -- V4.3.34: never turn a normal forward push into an automatic back-dodge.
        -- Only hard disablers (Hound/Trapper/Mutant) may override W with BACK because
        -- escaping the disable owns movement. Ordinary melee/ranged threats may synthesize
        -- a lateral dodge only; if neither side is safe, the arbiter keeps its block/fallback.
        local candidates = {
            { x = -1, y = 0, side = true },
            { x = 1, y = 0, side = true },
        }
        local nova = rec.family=="torment_nova"
        local shield_blast = rec.family=="shield_blast97"
        local trapper_net=rec.family=='trapper' and rec.action=='shoot_net' 
        -- Native minion_explosion_templates.poxwalker_bomber radius=6m, close=3m.
        -- Repeated dodges are valuable only if the predicted endpoint moves outward.
        local pox_blast = rec.family=="burster"
        local radial = nova or shield_blast or pox_blast
        local ranged_shot20=(rec.family=="ranged" or rec.family=="sniper")
            and not tostring(rec.name or ""):find("flamer",1,true)
        local physical=(_now()-(mod._move_input_t or -100)<=CFG.MOVE_CAPTURE_TTL) and mod._move_input or nil
        local adapter=mod._sd_dodge_axes138
        if not physical or not adapter then return nil,'physical-axes-unknown' end
        if physical.held14609 then
            -- Never probe a set of synthetic directions that cannot be
            -- delivered over held movement. The actual native manual vector
            -- may be a valid diagonal even when the cardinal paths fail.
            local legal,why,x,y=adapter.preflight(physical,nil)
            if not legal then return nil,why end
            candidates={{x=x,y=y,side=math.abs(x)>math.abs(y)}}
        elseif physical.held14609~=false then return nil,'physical-axes-unknown'
        elseif allow_backward or radial then
            candidates[#candidates + 1] = { x = 0, y = -1, side = false }
        end
        local best,best_score,unsafe_seen,unknown_seen
        for i = 1, #candidates do
            local c = candidates[i]
            local world = _safe_normalize(r * c.x + f * c.y)
            if world then
                local away = Vector3.dot(world, incoming)
                local future=ppos+world*prediction
                local future_radius=Vector3.distance(_horizontal(future),_horizontal(epos))
                -- For the 5m blast, a single dodge can leave the envelope only
                -- when currently near its edge. If deeper inside, still choose
                -- the strongest OUTWARD safe direction; do not pretend it exits.
                local current_radius=Vector3.distance(_horizontal(ppos),_horizontal(epos))
                local radial_escape=not radial or
                    (nova and future_radius>=6.25)
                    or (shield_blast and future_radius>=current_radius+0.70)
                    or (pox_blast and future_radius>=current_radius+0.40)
                -- For a charging Mutant the primary objective is to leave the
                -- enemy->player travel corridor, not merely move away from its
                -- current position. Left/right are camera-relative native
                -- dodges; select whichever is more perpendicular to that path.
                local mutant=rec.family=="mutant"
                local cross=math.abs(world.x*incoming.y-world.y*incoming.x)
                local safe,reason,short
                if (mutant or away >= -0.10) and radial_escape then
                    safe,reason,short=mod._sd_dodge_path58(ctx,world,travel,prediction,proof,'preflight')
                    -- R18: a wall-limited dodge cannot leave a blast radius.
                    if safe and short and radial then safe,reason=false,'terrain-unsafe-short-radial' end
                    -- R20: native ranged shots test only Dodge.is_dodging
                    -- (movement_state.is_dodging + linger), never distance.
                    -- A wall right next to the player does not stop the
                    -- dodge state, so it still evades a plasma/gunner/sniper
                    -- shot. Floor, ledge and slope failures still veto.
                    if not safe and reason=='terrain-unsafe-obstacle' and ranged_shot20 then
                        safe,reason,short=true,'terrain-supported-ranged-state-r20',.05
                        mod._sd_bump('dodge_ranged_wall_state_r20')
                        mod._sd_dodge_ranged_wall_r20={x=c.x,y=c.y,until_t=_now()+1.2}
                    end
                    if not safe then
                        if mod._sd_dodge_reason58(reason)=='terrain_unsafe' then unsafe_seen=true
                        else unknown_seen=true end
                    end
                end
                if safe then
                    if short then future=ppos+world*math.min(prediction,short) end
                    local risk=_dodge_destination_risk97(ctx,future,rec)
                    if risk < math.huge then
                        local score = mutant and (8*cross + away*.75 + (c.side and .25 or 0))
                            or (4 + away*2 + (c.side and .35 or 0))
                        if trapper_net and mod._sd_trapper102 then
                            score=score+mod._sd_trapper102.direction_value(cross,away)
                        end
                        if radial then
                            score=score+math.max(0,future_radius-current_radius)*2
                            if shield_blast and future_radius>5.3 then score=score+6 end
                            if pox_blast and future_radius>=6.25 then score=score+12 end
                            if pox_blast then score=score+math.max(0,future_radius-current_radius)*4 end
                        end
                        score=score-risk
                        -- R18: prefer a full-length direction; a short one still beats none.
                        if short then score=score-1.5 end
                        if not best_score or score > best_score then
                            best, best_score = { x = c.x, y = c.y }, score
                        end
                    end
                end
            end
        end
        if best and (unsafe_seen or unknown_seen) then mod._sd_bump('dodge58_alternative_direction') end
        return best,unknown_seen and 'terrain-unknown-candidate' or unsafe_seen and 'terrain-unsafe-candidate' or 'native-inadmissible-direction'
    end

    function _dodge_escape_available(ctx, rec)
        if not rec or not rec.committed then return false end
        local ds = _dodge_state(ctx)
        if ds.native_ready23==false or (type(ds.next_factor)=='number' and ds.next_factor<=0) then return false end
        if ds.dodging or ds.sliding then return true end
        if ds.clock_known and (ds.cooldown_eta or 0) > 0 then return false end
        -- HOTFIX140: the geometry-only "dodge_ok" signal was unreliable:
        -- a valid lateral navmesh route cannot be executed while manual W is
        -- physically held, and a native cooldown also vetoes the dodge.
        local physical = ( _now() - (mod._move_input_t or -100) <= CFG.MOVE_CAPTURE_TTL )
            and mod._move_input or nil
        local adapter = mod._sd_dodge_axes138
        if not physical or not adapter or not adapter.preflight then return false end
        local ppos = _unit_position(ctx.unit)
        if not ppos then return false end
        local travel,_,proof=mod._sd_dodge_travel57(ctx,ds)
        if not travel then return false end
        ppos=Vector3(proof.x,proof.y,proof.z)
        if physical.held14609 then
            local legal,_,x,y=adapter.preflight(physical,nil)
            if not legal then return false end
            if rec.family=='torment_nova' or rec.family=='shield_blast97' or rec.family=='burster' then
                return _choose_dodge_direction(ctx,rec,true)~=nil
            end
            local f,r=_camera_basis(ctx)
            local move=f and r and _safe_normalize(r*x+f*y)
            local epos=_unit_position(rec.unit)
            local incoming=epos and _safe_normalize(_horizontal(ppos-epos))
            return move and incoming and Vector3.dot(move,incoming)>=-.15
                and mod._sd_dodge_commit_geometry57(ctx,physical,nil)==true or false
        end
        -- A synthetic side/back dodge is available only if it can actually be
        -- committed without replacing manual movement. If not, block/push may
        -- still save us; do not incorrectly veto those choices.
        local synthetic = _choose_dodge_direction(ctx, rec, rec.hard_disabler == true)
        if not synthetic then return false end
        return adapter.preflight(physical, synthetic) == true
    end

    function _request_rear_forward_slide(ctx, ws, rec)
        if mod._sd_protected_ordinary_r7(ctx,rec) then return false end
        if not rec or rec.family ~= "melee" or not rec.committed or not rec.intersects or not rec.target_me then return false end
        if not _opt("auto_slide_forward", true) then return false end
        local now = _now()
        if now < (mod._slide_next_t or 0) then return false end
        local left=_remaining_defense_tti14617(rec,now)
        if not left or left<=0 or left>CFG.REAR_SLIDE_TTI then return false end

        local raw = mod._move_input
        local raw_y = raw and (raw.y or 0) or 0
        if raw_y < CFG.REAR_SLIDE_FORWARD_MIN then return false end

        local ds = _dodge_state(ctx)
        if ds.dodging or ds.sliding then return false end

        -- If the current melee weapon genuinely covers this angle, normal last-moment block stays
        -- preferable. Rear slide is for the blind/backstab cone where RMB cannot protect the hit.
        if ws and ws.melee and _block_angle_allows(ctx, ws, rec.unit) then return false end

        local ppos, epos = _unit_position(ctx.unit), _unit_position(rec.unit)
        local f = select(1, _camera_basis(ctx))
        if not ppos or not epos or not f then return false end
        f = _safe_normalize(_horizontal(f))
        local to_enemy = _safe_normalize(_horizontal(epos - ppos))
        if not f or not to_enemy then return false end
        local angle = _angle_between(f, to_enemy)
        if angle < PI - CFG.REAR_SLIDE_HALF_ANGLE then return false end

        local move = _move_world(ctx) or f
        if not move or not _path_clear(ppos, move, 3.0) then return false end

        mod._slide_request = true
        mod._slide_request_t = now
        mod._slide_hold_until = now + math.min(CFG.SLIDE_HOLD,left)
        mod._slide_requires_forward_min = CFG.REAR_SLIDE_FORWARD_MIN
        mod._slide_next_t = now + CFG.SLIDE_POST_LOCK
        mod._slide_injection_logged = false
        mod._dodge_next_t = math.max(mod._dodge_next_t or 0, now + 0.20)
        mod._sd_note_dodge_decision(rec, "rear-W-slide", now)
        _dbg("rear W slide for %s angle=%.1f TTI=%.2f", tostring(rec.name), angle * 180 / PI, rec.tti or -1)
        return true
    end

    -- A provisional cooldown belongs to the request that set it. A later
    -- independent deadline must survive expiry or cancellation of that request.
    function mod._sd_settle_dodge_cooldown141(now,confirmed)
        mod._sd_dodge_receipt18=nil
        local owner=mod._sd_dodge_cooldown141
        if not owner then return end
        mod._sd_dodge_cooldown141=nil
        if not confirmed and owner.request==mod._dodge_request_t and owner.deadline==mod._dodge_next_t then
            mod._dodge_next_t=math.max(owner.previous,now)
        end
    end

    local function dodge_receipt_current18(ctx)
        local receipt=mod._sd_dodge_receipt18
        local clock=mod.smart_time
        if mod._dodge_request and receipt and receipt.at==mod._dodge_request_t
            and receipt.epoch==(mod._intent_epoch or 0) and (not ctx or receipt.unit==ctx.unit)
            and (not clock or receipt.generation==clock:generation()
                and receipt.simulation==clock:simulation_generation()) then return receipt end
    end

    function mod._sd_dodge_request_current18(ctx)
        local receipt=dodge_receipt_current18(ctx)
        if not receipt then return false end
        local attack=receipt.threat
        if attack and HEALTH_ALIVE[attack.unit]==false then return false end
        local rec=attack and mod._threat_cache and mod._threat_cache[attack.unit]
        return not rec or (rec.alive~=false and rec.committed~=false and rec.intersects~=false
            and not reservation_changed139(attack,rec))
    end

    function mod._sd_note_dodge_input18(ctx)
        local receipt=ctx and dodge_receipt_current18(ctx)
        if not receipt then return false end
        local clock=mod.smart_time
        local fixed=clock and clock:now('fixed')
        local emitted=_now()
        mod._sd_dodge_last_emitted58={unit=ctx.unit,at=emitted,sequence=receipt.sequence,
            epoch=receipt.epoch,generation=receipt.generation,simulation=receipt.simulation,fixed=fixed}
        if not receipt.first_emitted_main58 then
            receipt.first_emitted_main58=emitted
            mod._sd_bump('dodge58_requests_with_input')
            if mod._sd_burster_event17 then mod._sd_burster_event17(mod._dodge_request_unit,"BURSTER_DODGE_INPUT","existing-dodge-owner") end
        end
        mod._sd_bump('dodge58_input_emitted')
        if receipt.edge_fixed then return true end
        if type(fixed)~='number' or not (fixed>=0 and fixed<math.huge)
            or dodge_receipt_current18(ctx)~=receipt then return false end
        local data=_unit_data(ctx.unit)
        local state=data and data:read_component('character_state')
        if not state or state.state_name=='dodging' or type(state.entered_t)~='number' then return false end
        receipt.edge_fixed,receipt.previous_entered,receipt.edge_main=fixed,state.entered_t,emitted
        return true
    end

    function mod._sd_dodge_acknowledged18(sequence,now)
        local last=mod._sd_last_dodge18
        local clock=mod.smart_time
        return sequence~=nil and last and last.sequence==sequence
            and now>=last.at and now-last.at<=CFG.DODGE_HARD_REQUEST_TTL
            and last.epoch==(mod._intent_epoch or 0)
            and (not clock or last.generation==clock:generation()
                and last.simulation==clock:simulation_generation())
    end

    function mod._sd_automatic_dodge_view57(unit)
        if not unit then return false end
        local receipt=mod._sd_dodge_receipt18
        local now=_now()
        local ttl=mod._dodge_request_hard and CFG.DODGE_HARD_REQUEST_TTL or CFG.DODGE_REQUEST_TTL
        -- Preserve the direction between approval and the first native input
        -- sample as well. This does not acknowledge the edge or movement.
        if mod._dodge_request and receipt and receipt.unit==unit and now>=receipt.at and now-receipt.at<=ttl
            and (not mod._dodge_impact_deadline14615 or now<mod._dodge_impact_deadline14615)
            and mod._sd_dodge_request_current18({unit=unit}) then return true end
        local last=mod._sd_last_dodge18
        local clock=mod.smart_time
        if not last or last.unit~=unit or not last.entered or last.epoch~=(mod._intent_epoch or 0) or (clock and
            (last.generation~=clock:generation() or last.simulation~=clock:simulation_generation())) then return false end
        local ok,same=pcall(function()
            local data=_unit_data(unit)
            local state=data and data:read_component('character_state')
            return state and state.state_name=='dodging' and state.entered_t==last.entered
        end)
        return ok and same==true
    end

    function mod._sd_observe_dodge_motion18(now,ctx)
        local receipt=ctx and dodge_receipt_current18(ctx)
        if not receipt or not receipt.edge_fixed then return false end
        local data=_unit_data(ctx.unit)
        local movement=data and data:read_component('movement_state')
        local state=data and data:read_component('character_state')
        -- Native vaults, slides and lunges also set is_dodging. A defensive
        -- dodge requires a new native dodge state after our emitted edge.
        if not movement or movement.method~='dodging' or movement.is_dodging~=true
            or not state or state.state_name~='dodging' or type(state.entered_t)~='number'
            or not (state.entered_t>=receipt.edge_fixed and state.entered_t<math.huge)
            or state.entered_t==receipt.previous_entered then return false end
        mod._sd_last_dodge18={sequence=receipt.sequence,at=now,epoch=receipt.epoch,
            generation=receipt.generation,simulation=receipt.simulation,unit=ctx.unit,entered=state.entered_t,
            request_at=receipt.at,edge_at=receipt.edge_main,edge_fixed=receipt.edge_fixed}
        mod._sd_settle_dodge_cooldown141(now,true)
        mod._sd_bump('dodge58_native_confirmed')
        if mod._sd_burster_event17 then mod._sd_burster_event17(mod._dodge_request_unit,"BURSTER_NATIVE_DODGE_STARTED","existing-dodge-owner") end
        if mod._sd_ragers[mod._dodge_request_name] and mod._dodge_request_unit then
            mod._rager_last_dodge_unit=mod._dodge_request_unit
            mod._rager_last_dodge_action=mod._dodge_request_action
            mod._rager_last_dodge_t=now
        end
        mod._dodge_request,mod._dodge_request_hard=false,false
        mod._dodge_move_override,mod._dodge_force_move=nil,false
        mod._dodge_move_until,mod._dodge_get_injected_until=0,-100
        mod._sd_dodge_geometry58,mod._dodge_get_ticket58=nil,nil
        mod._sd_bump('dodge_confirmed')
        if not mod._dodge_confirm_logged then
            mod._dodge_confirm_logged=true
            mod:info('dodge confirmed by fresh native dodging state')
        end
        return true
    end

    local function request_dodge58(ctx, rec, tti_limit_override)
        if not mod._dodge_request and mod._sd_dodge_cooldown141 then
            mod._sd_settle_dodge_cooldown141(_now(),false)
        end
        if not rec or mod._sd_protected_ordinary_r7(ctx,rec) then return false end
        local now = _now()
        -- Reuse geometry only inside this synchronous request. No result
        -- survives a new call, phase, position, weapon or manual-input sample.
        local escape_checked,escape_allow,escape_value,escape_reason
        local function pick_escape(allow_backward)
            if not escape_checked or escape_allow~=allow_backward then
                escape_value,escape_reason=_choose_dodge_direction(ctx,rec,allow_backward)
                escape_checked,escape_allow=true,allow_backward
            end
            return escape_value
        end
        -- A native TTI is relative to its scanner observation, never a
        -- renewable countdown. Do not request/retry a dodge after impact.
        local remaining_tti=tonumber(rec.tti)
        local observed_tti=tonumber(rec.last_seen_t)
        local duration_age
        if rec.tti_domain~=nil then
            duration_age=mod.smart_time and mod.smart_time:record_elapsed(rec,now)
            if duration_age==nil then
                return mod._sd_dodge_no_request26(rec,'clock','reject-unknown-tti-clock26',now,false)
            end
        elseif observed_tti and observed_tti==observed_tti and now>=observed_tti then
            duration_age=now-observed_tti
        end
        if remaining_tti and remaining_tti==remaining_tti and duration_age then
            remaining_tti=remaining_tti-duration_age
            if remaining_tti<=0 then
                return mod._sd_dodge_no_request26(rec,'expired','reject-observed-impact-expired14612',now,false)
            end
        end
        local policy146=mod.smart_tactics141
        if rec.alive==false or (rec.last_seen_t~=nil and policy146 and policy146.current_threat146
            and not policy146.current_threat146(rec,now)) then
            return mod._sd_dodge_no_request26(rec,'stale','reject-not-current-threat26',now,false)
        end
        if not _opt("auto_dodge", true) then
            return mod._sd_dodge_no_request26(rec,'disabled','reject-auto-dodge-off',now,false)
        end
        if not rec.committed or rec.alive==false
            or (rec.family=='melee' and (rec.target_me==false or rec.intersects==false)) then
            return mod._sd_dodge_no_request26(rec,'inactive','reject-not-defense-active',now,false)
        end
        if not mod._dodge_request and remaining_tti and remaining_tti<=0 then
            return mod._sd_dodge_no_request26(rec,'expired','reject-impact-window-elapsed',now,false)
        end
        mod._sd_bump("dodge_considered")
        -- 4.5.44: an unacknowledged request owns its ORIGINAL deadline and direction.
        -- Hard-threat rescans must not restart the pulse/release sequence every tick.
        -- Let the fixed-frame parser confirm or expire it before accepting another one.
        if mod._dodge_request then
            local pending_age = now - (mod._dodge_request_t or 0)
            local pending_ttl = mod._dodge_request_hard and CFG.DODGE_HARD_REQUEST_TTL or CFG.DODGE_REQUEST_TTL
            if mod._sd_dodge_request_current18(ctx) and pending_age >= 0 and pending_age <= pending_ttl
                and (not mod._dodge_impact_deadline14615 or now<mod._dodge_impact_deadline14615) then
                -- A pending pulse belongs to one native threat. An unrelated threat must
                -- not claim that pulse as its own requested/confirmed dodge. Keep the
                -- original transaction intact: the fixed-frame parser will close it.
                if not same_attack141(mod._sd_dodge_receipt18.threat,rec) then
                    mod._sd_bump("dodge_pending_different_threat146")
                    return mod._sd_dodge_no_request26(rec,'pending_other','pending-different-threat146',now,true)
                end
                local ds_pending=_dodge_state(ctx)
                if ds_pending.dodging or ds_pending.sliding then
                    -- Native movement is already underway; another edge is harmful.
                    mod._sd_bump("dodge_native_state_seen96")
                    mod._sd_bump('dodge_reused26')
                    return true
                end
                local used=(tonumber(mod._dodge_get_pulses_request) or 0)
                    +(tonumber(mod._dodge_cache_pulses_request) or 0)
                local critical_mutant=rec.family=="mutant" and rec.committed
                    and remaining_tti and remaining_tti>0 and remaining_tti<=0.36
                    and rec.unit==mod._dodge_request_unit
                    and tostring(rec.action or "")==tostring(mod._dodge_request_action or "")
                local critical_burster136=rec.family=="burster" and rec.committed
                    and rec.intersects and remaining_tti and remaining_tti>0 and remaining_tti<=0.55
                    and rec.unit==mod._dodge_request_unit
                    and tostring(rec.action or "")==tostring(mod._dodge_request_action or "")
                local recovered=(mod._dodge_emergency_retried_unit==rec.unit
                    and mod._dodge_emergency_retried_action==tostring(rec.action or "")
                    and now-(mod._dodge_emergency_retried_t or -100)<1.75)
                if not ((critical_mutant or critical_burster136) and not recovered and used>0
                    and pending_age>=0.19 and pending_age<=0.44) then
                    mod._sd_bump("dodge_pending_reused")
                    mod._sd_bump('dodge_reused26')
                    mod._sd_note_dodge_decision(rec,"pending-native-confirmation",now)
                    return true
                end
                -- One last chance to make a new input edge while there is still
                -- time to leave the charge corridor. No repeated per-frame spam.
                mod._dodge_emergency_retried_unit=rec.unit
                mod._dodge_emergency_retried_action=tostring(rec.action or "")
                mod._dodge_emergency_retried_t=now
                mod._dodge_emergency_release_until96=now+0.042
                mod._dodge_request,mod._dodge_request_hard=false,false
                mod._sd_settle_dodge_cooldown141(now,false)
                mod._dodge_move_override,mod._dodge_force_move=nil,false
                mod._dodge_move_until=0
                if critical_burster136 then
                    mod._sd_bump("burster_dodge_emergency_retry136")
                    mod._sd_note_dodge_decision(rec,"burster-emergency-retry136",now)
                    mod:info("SMARTDEFENSE BURSTER136 unacknowledged-dodge-retry tti=%.3fs previous_edges=%d",
                        rec.tti, used)
                else
                    mod._sd_bump("mutant_dodge_emergency_retry96")
                    mod._sd_note_dodge_decision(rec,"mutant-emergency-retry96",now)
                end
            end
            -- A UI/consumable owner may have skipped the parser's terminal branch. Retire
            -- this expired ticket once instead of blocking all future requests forever.
            if not mod._sd_observe_dodge_motion18(now,ctx) then
                mod._sd_bump('dodge_expired')
                mod._sd_bump('dodge58_terminal_expired')
                mod._sd_dodge_geometry58,mod._dodge_get_ticket58=nil,nil
                mod._sd_settle_dodge_cooldown141(now,false)
                mod._dodge_request,mod._dodge_request_hard=false,false
                mod._dodge_request_native_start146=nil
                mod._dodge_move_override,mod._dodge_force_move=nil,false
                mod._dodge_move_until,mod._dodge_get_injected_until=0,-100
            end
        end
        -- Source-verified attacks are not automatically threats to the local
        -- player. Never spend a native dodge on an off-target swing or a melee
        -- attack whose intersection is unknown. For a disabler the known path
        -- intersection can independently justify an escape when targeting is
        -- not yet replicated; it is still only a REQUEST, never an ACK.
        local targeted=rec.target_me==true
        local disabler_path=rec.hard_disabler==true and rec.intersects==true
            and (rec.target_me==nil or rec.spatial_confidence=="live-disabler-window"
                or rec.spatial_confidence=="enemy-motion-intercept"
                or rec.spatial_confidence=="native-net-sweep-envelope")
        local radial_burster27=mod._sd_burster_radial27
            and mod._sd_burster_radial27(ctx,rec,now)==true
        if (not radial_burster27 and not targeted and not disabler_path)
            or (rec.family=='melee' and rec.intersects~=true)
            or (type(rec.tti)=='number' and rec.tti<=0) then
            mod._sd_bump('dodge_not_local_or_elapsed146')
            return mod._sd_dodge_no_request26(rec,'not_local','reject-not-local-impact146',now,true)
        end
        if rec.hard_disabler then mod._sd_bump("hard_dodge_considered") end

        -- V4.5.19: do not double-dodge the SAME Rager swing after the first confirmed dodge
        -- already moved the player outside the attacker's travel corridor. A genuinely new
        -- action is evaluated normally, so this does not create a blanket Rager immunity window.
        if mod._sd_ragers[rec.name] and mod._rager_last_dodge_unit == rec.unit
            and now - (tonumber(mod._rager_last_dodge_t) or -100) <= CFG.RAGER_REDODGE_WINDOW
            and tostring(rec.action or "") == tostring(mod._rager_last_dodge_action or "") then
            local rppos = _unit_position(ctx.unit)
            local corridor = rppos and _path_corridor_intersects_player(
                rec.unit, rppos, CFG.RAGER_REDODGE_CORRIDOR_LENGTH, CFG.RAGER_REDODGE_CORRIDOR_RADIUS
            ) or false
            local rclosing = tonumber(rec.closing_speed) or 0
            if rclosing <= -0.25 or (not corridor and rclosing <= 1.25) then
                mod._sd_bump("rager_redodge_suppressed")
                return mod._sd_dodge_no_request26(rec,'rager_cleared','reject-rager-path-cleared',now,true)
            end
        end

        -- The opaque proximity fallback exists to recover a missing horde attack leaf for BLOCK.
        -- Its TTI is deliberately heuristic and must never directly spend dodge; otherwise one
        -- close poxwalker can repeatedly turn normal melee into evasive movement.
        local proximity_horde = rec.is_horde and tostring(rec.timing_source or ""):find("proximity-horde-pulse", 1, true) ~= nil
        local reload_override = tonumber(tti_limit_override) or 0
        local impact=mod._incoming17
        local under_fire=impact and impact.owner==ctx.unit and impact.epoch==mod._intent_epoch
            and impact.t<=now and now-impact.t<=CFG.HORDE_DODGE_TTI and impact.attacker==rec.unit
            and (mod._summary.melee_count or 0)>=2 and impact.t>(mod._dodge_request_t or -100)
        if proximity_horde and not under_fire and reload_override <= CFG.HORDE_DODGE_TTI then
            -- R11 8: the heuristic pulse never spends dodge while a live block can still answer it.
            -- Under real pressure (a hit in the last second with 2+ melee, or health <= 0.30) and
            -- with no ready, timely block, the dodge is the remaining legal reaction.
            local pressed_r11=impact and impact.owner==ctx.unit and impact.epoch==mod._intent_epoch
                and impact.t<=now and now-impact.t<=1.0 and (mod._summary.melee_count or 0)>=2 or false
            if not pressed_r11 and ScriptUnit then
                local okh,he=pcall(ScriptUnit.has_extension,ctx.unit,'health_system')
                if okh and he and type(he.current_health_percent)=='function' then
                    local ok,hp=pcall(he.current_health_percent,he)
                    pressed_r11=ok and type(hp)=='number' and hp<=0.30 or false
                end
            end
            local ws_r11=pressed_r11 and _weapon_state(ctx) or nil
            local guard_r11=ws_r11 and ws_r11.melee and _can_block_threat(ctx,ws_r11,rec)
            if not pressed_r11 or guard_r11 then
                mod._sd_bump("horde_dodge_suppressed")
                return mod._sd_dodge_no_request26(rec,'proximity_horde','reject-proximity-horde-dodge26',now,true)
            end
            mod._sd_bump("horde_dodge_pressure_r11")
        end

        local ds = _dodge_state(ctx)
        if (rec.hard_disabler or radial_burster27) and (ds.dodging or ds.sliding) then
            mod._force_scan=true
        end
        if ds.native_ready23==false or (type(ds.next_factor)=='number' and ds.next_factor<=0) then
            mod._sd_bump('dodge_reject_native_resource23')
            return mod._sd_dodge_no_request26(rec,'native_resource','reject-native-state-or-distance23',now,true)
        end
        -- HOTFIX138: never claim a new dodge during a native dodge or during
        -- its actual component cooldown. This veto is separate from mod debounce.
        if ds.dodging or ds.sliding then
            mod._sd_bump("dodge_reject_state")
            return mod._sd_dodge_no_request26(rec,'native_movement','native-dodge-in-progress',now,true)
        end
        if ds.clock_known and (ds.cooldown_eta or 0) > 0.02 then
            mod._sd_bump("dodge_reject_native_cooldown138")
            return mod._sd_dodge_no_request26(rec,'native_cooldown','native-dodge-cooldown',now,true)
        end
        local critical_retry = false
        local continuation97 = false
        local chain_family = rec.family == 'burster' or rec.family == 'shield_blast97'
            or rec.family == 'torment_nova'
        local last_chain = tonumber(mod._sd_last_chain97) or -100
        if now < (mod._dodge_next_t or 0) and chain_family and rec.committed
            and rec.intersects and remaining_tti and remaining_tti > 0.12 and remaining_tti <= 0.80
            and not ds.dodging and not ds.sliding
            and ds.clock_known and (ds.cooldown_eta or math.huge) <= 0.02
            and (ds.next_factor or 0) >= 0.45
            and now - (mod._dodge_request_t or -100) >= 0.20
            and now-last_chain>=0.20
            and rec.unit == mod._dodge_request_unit
            and pick_escape(true) then
            continuation97=true
            mod._sd_last_chain97=now
            mod._sd_bump('adaptive_dodge_chain97')
            mod._sd_note_dodge_decision(rec,'adaptive-dodge-next-risk-checked97',now)
        end
        if now < (mod._dodge_next_t or 0) and rec.hard_disabler and rec.tti
            and remaining_tti and remaining_tti <= CFG.DISABLER_CRITICAL_RETRY_TTI
            and not ds.dodging and not ds.sliding
            and now >= (mod._hard_dodge_retry_next_t or 0) then
            -- A hard disabler at critical TTI may need a second *edge* even though the normal
            -- post-dodge lock is still active. This specifically fixes the observed Mutant case
            -- where TTI reached ~0.16 s and the only reason for no retry was our own cooldown.
            critical_retry = true
            mod._hard_dodge_retry_next_t = now + CFG.DISABLER_CRITICAL_RETRY_GAP
            mod._sd_bump("hard_critical_retries")
            mod._sd_note_dodge_decision(rec, "critical-retry", now)
        end
        local unresolved=(disabler_path or radial_burster27) and ds.native_ready23==true and ds.clock_known
            and rec.committed and not mod._dodge_request and remaining_tti and remaining_tti<=_dodge_tti_limit(rec)
            and mod._dodge_request_unit==rec.unit and (rec.last_seen_t or -1)>(mod._dodge_request_t or now)
        if now < (mod._dodge_next_t or 0) and not critical_retry and not continuation97 and not unresolved then
            mod._sd_bump("dodge_reject_cooldown")
            return mod._sd_dodge_no_request26(rec,'synthetic_cooldown','reject-cooldown',now,true)
        end
        local limit = math.max(_dodge_tti_limit(rec), tonumber(tti_limit_override) or 0)
        if not remaining_tti or remaining_tti > limit then
            mod._sd_bump("dodge_reject_tti")
            return mod._sd_dodge_no_request26(rec,'tti','reject-tti',now,true)
        end
        if ds.dodging or ds.sliding then
            mod._sd_bump("dodge_reject_state")
            return mod._sd_dodge_no_request26(rec,'native_movement','reject-movement-state',now,true)
        end

        mod._dodge_move_override,mod._dodge_force_move=nil,false
        mod._dodge_move_until=0
        local travel,prediction,proof,travel_reason=mod._sd_dodge_travel57(ctx,ds)
        if not travel then
            return mod._sd_dodge_no_request26(rec,mod._sd_dodge_reason58(travel_reason),'reject-'..tostring(travel_reason),now,true)
        end
        local ppos = Vector3(proof.x,proof.y,proof.z)
        if not ppos then
            mod._sd_bump("dodge_reject_position")
            return mod._sd_dodge_no_request26(rec,'position','reject-no-player-position',now,true)
        end
        local move = _move_world(ctx)
        local raw = mod._move_input
        local manual_world135
        if raw and now-(mod._move_input_t or -100)<=CFG.MOVE_CAPTURE_TTL then
            local ok,_,x,y=mod._sd_dodge_axes138.preflight(raw,nil)
            if ok and x and y then
                local f,r=_camera_basis(ctx)
                if f and r then manual_world135=_safe_normalize(r*x+f*y) end
            end
        end
        if manual_world135 then move=manual_world135 end
        local need_synthetic_direction = not move
        if rec.family=='trapper' and mod._sd_trapper102
            and mod._sd_trapper102.should_dodge({family=rec.family,action=rec.action,
                committed=rec.committed,intersects=rec.intersects,tti=rec.tti,
                tti_domain=rec.tti_domain,tti_age=duration_age,
                last_seen_t=rec.last_seen_t,now=now,limit=limit}) then
            -- A thin net projectile is best escaped laterally. Validate all
            -- navmesh samples and nearby disablers/Crusher before injecting.
            local escape=pick_escape(true)
            if not escape then
                mod._sd_bump('trapper102_no_safe_dodge')
                return mod._sd_dodge_no_request26(rec,mod._sd_dodge_reason58(escape_reason),'trapper102-'..tostring(escape_reason),now,true)
            end
            mod._dodge_move_override=escape
            mod._dodge_move_until=now+CFG.DODGE_HARD_REQUEST_TTL
            mod._dodge_force_move=true
            need_synthetic_direction=false
            move=nil
            mod._sd_bump('trapper102_lateral_plan')
            mod._sd_note_dodge_decision(rec,'trapper102-lateral-escape',now)
        end
        if rec.family=="mutant" and rec.committed then
            -- Force a geometrically safe side/back input even when the player
            -- holds W or is holding a ranged weapon. Do not send a forward dodge.
            local escape=pick_escape(true)
            if escape then
                mod._dodge_move_override=escape
                mod._dodge_move_until=now+CFG.DODGE_HARD_REQUEST_TTL
                mod._dodge_force_move=true
                need_synthetic_direction=false
                move=nil
                mod._sd_bump("mutant_lateral_escape95")
            else
                need_synthetic_direction=true
            end
        end
        if rec.family=="torment_nova" or rec.family=="shield_blast97"
            or rec.family=="burster" then
            -- Native radial AoE ignores melee block. Poxburster base radius=6 m;
            -- when one dodge cannot clear it, move OUTWARD and reconsider on the
            -- next native-ready frame rather than assuming one dodge succeeded.
            local exit=pick_escape(true)
            if not exit then
                return mod._sd_dodge_no_request26(rec,mod._sd_dodge_reason58(escape_reason),'radial98-'..tostring(escape_reason),now,true)
            end
            mod._dodge_move_override=exit
            mod._dodge_move_until=now+CFG.DODGE_FORCE_MOVE_HOLD
            mod._dodge_force_move=true
            need_synthetic_direction=false
            move=nil
        end

        if move then
            local epos = _unit_position(rec.unit)
            local incoming = epos and _safe_normalize(_horizontal(ppos - epos)) or nil
            local raw_y = raw and (raw.y or 0) or 0
            -- Darktide has no ordinary forward dodge. V4.3.14 tried to turn a held W into
            -- a slide, which meant the advertised auto-dodge could silently never emit a dodge.
            -- For an emergency request, keep a real strafe/back input when it is usable; otherwise
            -- replace it for only ~0.2 s with a geometry-checked lateral/back direction.
            if (raw_y > 0.15 and not manual_world135)
                or (incoming and Vector3.dot(move, incoming) < -0.15)
                or not mod._sd_dodge_path58(ctx,move,travel,prediction,proof,'preflight') then
                need_synthetic_direction = true
            end
        end

        if need_synthetic_direction then
            local local_move = pick_escape(rec.hard_disabler == true)
            if local_move then
                mod._dodge_move_override = local_move
                local move_hold = rec.hard_disabler and CFG.DODGE_HARD_REQUEST_TTL or CFG.DODGE_FORCE_MOVE_HOLD
                mod._dodge_move_until = now + move_hold
                mod._dodge_force_move = true
            elseif move and raw and (raw.y or 0) > 0.15
                and _opt("auto_slide_forward", true)
                and (rec.family == "ranged" or rec.family == "sniper")
                and _path_clear(ppos, move, 3.0) then
                -- A forward slide is useful against ranged fire, but must never replace a
                -- failed melee/burster dodge by driving the player farther into the hit.
                mod._slide_request = true
                mod._slide_request_t = now
                mod._slide_hold_until = now + math.min(CFG.SLIDE_HOLD,remaining_tti)
                mod._slide_requires_forward_min = 0.15
                mod._slide_next_t = now + CFG.SLIDE_POST_LOCK
                mod._slide_injection_logged = false
                mod._dodge_next_t = math.max(mod._dodge_next_t or 0, now + 0.20)
                mod._sd_bump('dodge_redirect_slide26')
                mod._sd_note_dodge_decision(rec, "slide-fallback", now)
                _dbg("slide fallback for %s TTI=%.2f", tostring(rec.name), rec.tti or -1)
                return true
            else
                mod._sd_bump("dodge_reject_path")
                return mod._sd_dodge_no_request26(rec,mod._sd_dodge_reason58(escape_reason),'reject-no-safe-path-'..tostring(escape_reason),now,true)
            end
        else
            if rec.family~="torment_nova" and rec.family~="shield_blast97"
                and rec.family~="mutant" and rec.family~="burster" then
                mod._dodge_force_move = false
            end
        end

        -- HOTFIX140: eligibility is checked before a request is counted or
        -- any synthetic debounce is armed. Respect manual movement, including
        -- the case where W is pressed while a lateral escape was planned.
        local manual_axes = (now - (mod._move_input_t or -100) <= CFG.MOVE_CAPTURE_TTL)
            and mod._move_input or nil
        local planned_axes = mod._dodge_move_override
        local adapter140 = mod._sd_dodge_axes138
        -- Lua `and` expressions truncate multiple return values. The previous
        -- expression silently threw away preflight's reason and logged
        -- reject-elite140-nil for every such veto.
        -- A physical side/back direction may be used only if it is itself
        -- legal AND the existing world-space path is proven clear. Never
        -- override W, RMB, or a physical dodge with synthetic movement.
        if manual_axes and planned_axes then
            local mx,my=tonumber(manual_axes.x),tonumber(manual_axes.y)
            if mx and my and mx==mx and my==my and math.abs(mx)+math.abs(my)>0 then
                local manual_world=manual_world135
                local can_manual=adapter140 and adapter140.preflight
                    and adapter140.preflight(manual_axes,nil)==true
                    and manual_world and mod._sd_dodge_path58(ctx,manual_world,travel,prediction,proof,'preflight')
                    and _dodge_destination_risk97(ctx,ppos+manual_world*prediction,rec)<math.huge
                if can_manual then
                    planned_axes=nil
                    mod._dodge_move_override=nil
                    mod._dodge_move_until=0
                    mod._dodge_force_move=false
                    mod._sd_bump('survival14608_manual_lateral_kept')
                end
            end
        end
        -- R15 (user command): a held sprint key must not block a needed dodge, and a planned
        -- escape from a disabler or radial threat overrides held movement for the dodge frame.
        local force_r15 = planned_axes~=nil and mod._dodge_force_move==true and (rec.hard_disabler==true
            or rec.family=="burster" or rec.family=="shield_blast97" or rec.family=="torment_nova"
            or rec.family=="mutant" or rec.family=="trapper"
            or (mod.physical_sprint17 and mod.physical_sprint17(ctx.unit,now))) or false
        local axes_r15 = force_r15 and {x=0,y=0,held14609=false} or manual_axes
        local allowed140, reason140=false,'adapter-unavailable'
        if adapter140 and type(adapter140.preflight)=='function' then
            allowed140,reason140=adapter140.preflight(axes_r15,planned_axes)
        end
        if allowed140 ~= true then
            mod._dodge_move_override = nil
            mod._dodge_move_until = 0
            mod._dodge_force_move = false
            mod._sd_bump("elite140_dodge_preflight_veto")
            local bucket=mod._sd_dodge_reason58(reason140)
            return mod._sd_dodge_no_request26(rec,bucket,'reject-elite140-'..tostring(reason140),now,true)
        end
        local safe57,why57=mod._sd_dodge_commit_geometry57(ctx,axes_r15,planned_axes)
        if not safe57 then
            mod._dodge_move_override,mod._dodge_force_move=nil,false
            mod._dodge_move_until=0
            mod._sd_bump('dodge_terrain_preflight57')
            return mod._sd_dodge_no_request26(rec,mod._sd_dodge_reason58(why57),'reject-terrain58-'..tostring(why57),now,true)
        end
        local hard = rec.hard_disabler or rec.family == "burster"
            or rec.family == "sniper" or rec.family == "shield_blast97"
        mod._dodge_request = true
        mod._dodge_request_t = now
        mod._dodge_force_r15 = force_r15
        if force_r15 then mod._sd_bump("dodge_force_axes_r15") end
        local clock=mod.smart_time
        local attack=reservation_identity139(rec)
        mod._sd_dodge_sequence18=(mod._sd_dodge_sequence18 or 0)+1
        mod._sd_dodge_receipt18={sequence=mod._sd_dodge_sequence18,unit=ctx.unit,at=now,
            epoch=mod._intent_epoch or 0,threat=attack,
            generation=clock and clock:generation(),simulation=clock and clock:simulation_generation()}
        mod._sd_dodge_last_requested58={unit=ctx.unit,at=now,sequence=mod._sd_dodge_sequence18,
            epoch=mod._intent_epoch or 0,generation=clock and clock:generation(),simulation=clock and clock:simulation_generation()}
        mod._dodge_impact_deadline14615 = now + remaining_tti
        mod._dodge_manual_axes14615 = not planned_axes and manual_axes or nil
        -- Generation is local to the observed enemy action. An equal name on
        -- the same unit does not merge two independently started attacks.
        local attack_generation=tonumber(attack.generation)
        mod._dodge_request_native_start146=attack_generation and
            attack_generation==attack_generation and attack_generation or nil
        mod._dodge_request_hard = hard
        mod._dodge_pulses = 0
        mod._dodge_get_pulses_request = 0
        mod._dodge_cache_pulses_request = 0
        mod._dodge_get_injected_until = -100
        mod._dodge_request_name = rec.name
        mod._dodge_request_unit = rec.unit
        if mod._sd_burster_event17 then mod._sd_burster_event17(mod._dodge_request_unit,"BURSTER_DODGE_REQUESTED","existing-dodge-owner") end
        mod._dodge_request_action = rec.action
        mod._sd_trace23('DEFENSE_PLANNED',rec,'DODGE','native-state-and-path-admitted',{core_input='NOT_REQUESTED'})
        mod._sd_bump("dodge_requests")
        if rec.hard_disabler then
            mod._sd_bump("hard_dodge_requests")
            if rec.emergency_360 then mod._sd_bump("hard_360_requests") end
            if rec.preemptive then mod._sd_bump("hard_preempt_requests") end
            mod._sd_note_dodge_decision(rec, rec.preemptive and "dodge-request-preempt" or "dodge-request", now)
        end
        local previous=mod._dodge_next_t or 0
        local deadline=now+(hard and CFG.DODGE_HARD_POST_LOCK or CFG.DODGE_POST_LOCK)
        mod._dodge_next_t=math.max(previous,deadline)
        if deadline>previous then
            mod._sd_dodge_cooldown141={request=mod._dodge_request_t,deadline=deadline,previous=previous}
        end
        _dbg("dodge for %s TTI=%.2f direction=%s,%s synthetic=%s", tostring(rec.name), rec.tti or -1,
            tostring(mod._dodge_move_override and mod._dodge_move_override.x),
            tostring(mod._dodge_move_override and mod._dodge_move_override.y),
            tostring(mod._dodge_force_move))
        return true
    end

    function _request_dodge(ctx,rec,tti_limit_override)
        if mod._sd_dodge_sample58 then return request_dodge58(ctx,rec,tti_limit_override) end
        mod._sd_dodge_sample_serial58=(mod._sd_dodge_sample_serial58 or 0)+1
        mod._sd_dodge_sample58=mod._sd_dodge_sample_serial58
        local ok,result=pcall(request_dodge58,ctx,rec,tti_limit_override)
        mod._sd_dodge_sample58,mod._sd_dodge_geometry58=nil,nil
        if not ok then error(result,0) end
        return result
    end

    -- -------------------------------------------------------------------------
    -- Voltaic: actual Skitarii + actual Voltaic/Discharge combat ability only.
    -- -------------------------------------------------------------------------
end

-- Original SmartMain pieces 441,442,443,444,445,446,447,448,449,450,451,452,453
parts[12] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    -- NEXT23: read the LIVE resolved native stamina template. Base tweak
    -- definitions contain interpolation tables and are not spendable costs.
    -- Third return is the native full-strength push threshold before the
    -- general stamina multiplier; a cheap drain does not make a weak push full.
    function mod._sd_melee_stamina_costs(ws, ctx, rec)
        if not ws or not ws.melee or not ws.template then return nil, nil end
        ctx = ctx or (type(_local_player_ctx_raw) == 'function' and _local_player_ctx_raw())
        if not ctx or not ctx.unit then return nil, nil end
        local function finite(v)
            return type(v) == 'number' and v == v and v >= 0 and v < math.huge
        end
        local ok, push, block, minimum_push = pcall(function()
            local weapon = ScriptUnit.has_extension(ctx.unit, 'weapon_system')
            if not weapon or type(weapon.stamina_template) ~= 'function'
                or type(weapon.weapon_template) ~= 'function'
                or weapon:weapon_template() ~= ws.template then return nil, nil end
            local stamina = weapon:stamina_template()
            if type(stamina) ~= 'table' then return nil, nil end
            local buff = ScriptUnit.has_extension(ctx.unit, 'buff_system')
            local stats = buff and buff:stat_buffs() or {}
            if type(stats) ~= 'table' then return nil, nil end
            local multiplier = stats.stamina_cost_multiplier or 1
            local push_multiplier = stats.push_cost_multiplier or 1
            local push_raw = stamina.push_cost
            if not finite(multiplier) or not finite(push_multiplier) or not finite(push_raw) then return nil, nil end
            local full_push = push_raw * push_multiplier
            local push_drain = full_push * multiplier
            if not finite(push_drain) or not finite(full_push) then return nil, nil end
            if not rec or rec.family ~= 'melee' or not rec.unit then return push_drain, nil, full_push end
            local profile = _damage_profile_from_rec(rec)
            if type(profile) ~= 'table' then return push_drain, nil, full_push end
            -- Warp-charge substitution depends on current peril and native
            -- charge efficiency. Unknown is safer than a fabricated reserve.
            if buff and buff:has_keyword('block_gives_warp_charge') then return push_drain, nil, full_push end
            local group = stamina.block_cost_melee or stamina.block_cost_default
            if type(group) ~= 'table' then return push_drain, nil, full_push end
            local unit_data = ScriptUnit.has_extension(ctx.unit, 'unit_data_system')
            local first_person = unit_data and unit_data:read_component('first_person')
            local player_position = POSITION_LOOKUP and POSITION_LOOKUP[ctx.unit]
            local attacker_position = POSITION_LOOKUP and POSITION_LOOKUP[rec.unit]
            if not first_person or not first_person.rotation or not player_position or not attacker_position then
                return push_drain, nil, full_push
            end
            -- Same flat vector and inner/outer selection as native Block.
            local delta = attacker_position - player_position
            local angle = 0
            if delta.x * delta.x + delta.y * delta.y >= 0.01 then
                local forward = Vector3.normalize(Vector3.cross(Quaternion.right(first_person.rotation), Vector3.down()))
                angle = Vector3.angle(Vector3.normalize(Vector3.flat(delta)), forward)
            end
            if not finite(angle) then return push_drain, nil, full_push end
            local angles = ws.template.block_angles
            angles = angles and (angles.melee or angles.default) or {inner = 0.33 * math.pi, outer = math.pi}
            local inner = finite(angles.inner) and angle <= angles.inner
            local outer = finite(angles.outer) and angle <= angles.outer
            if not inner and not outer then return push_drain, nil, full_push end
            local cost = inner and group.inner or group.outer
            local profile_multiplier = profile.block_cost_multiplier or 1
            local block_multiplier = stats.block_cost_multiplier or 1
            local block_modifier = stats.block_cost_modifier or 1
            if not finite(cost) or not finite(profile_multiplier) or not finite(block_multiplier)
                or not finite(block_modifier) then return push_drain, nil, full_push end
            -- Reserve an ordinary FUTURE block. A current perfect parry or
            -- shield-special discount cannot promise that future state after
            -- a push; deliberately retain this conservative ordinary cost.
            local block_drain = cost * profile_multiplier * block_multiplier * block_modifier * multiplier
            if not finite(block_drain) then return push_drain, nil, full_push end
            return push_drain, block_drain, full_push
        end)
        if not ok then return nil, nil end
        return push, block, minimum_push
    end

    -- DEV27 R01-CONTACT: native ActionPush._push weak_push predicate for the
    -- currently wielded weapon (ranged included): current stamina below
    -- stamina_template.push_cost * push_cost_multiplier (missing template or
    -- cost means math.huge, i.e. always weak). nil when stamina is unknown.
    function mod._sd_ranged_push_weak27(ctx, stats)
        if not ctx or not ctx.unit or type(mod._sd_read_stamina) ~= 'function' then return nil end
        local ok, weak = pcall(function()
            local weapon = ScriptUnit.has_extension(ctx.unit, 'weapon_system')
            if not weapon or type(weapon.stamina_template) ~= 'function' then return nil end
            local template = weapon:stamina_template()
            local raw = type(template) == 'table' and template.push_cost or math.huge
            local multiplier = type(stats) == 'table' and stats.push_cost_multiplier or 1
            if type(raw) ~= 'number' or raw ~= raw or type(multiplier) ~= 'number'
                or multiplier ~= multiplier or multiplier < 0 or multiplier == math.huge then return nil end
            local sample = mod._sd_read_stamina(ctx.unit, _now())
            local current = sample and sample.value
            if type(current) ~= 'number' or current ~= current or current < 0 or current == math.huge then return nil end
            return current < raw * multiplier
        end)
        if not ok then return nil end
        return weak
    end

    -- Reserve only for a current stamina-based defensive obligation. nil
    -- means a relevant cost is unknown; it does not disable ordinary defense.
    function mod._sd_stamina_reserve_need(ctx, ws, now, counter_target, profile)
        local reserve, cause = 0, nil
        local records = mod.smart_api and mod.smart_api:threats() or nil
        if type(records) ~= 'table' then return reserve, cause end
        for i = 1, #records do
            local rec = records[i]
            local left
            if rec and type(_remaining_defense_tti14617) == 'function' then
                left = _remaining_defense_tti14617(rec, now)
            elseif rec and rec.tti_domain == nil then
                left = rec.tti -- untyped compatibility fixture only
            end
            if rec and rec.committed and type(left) == 'number' and left > 0
                and rec.target_me ~= false and rec.alive ~= false
                and (not (mod.smart_tactics141 and mod.smart_tactics141.current_threat146)
                    or mod.smart_tactics141.current_threat146(rec, now)) then
                local need = 0
                if rec.family == 'hound' and rec.target_me == true and _hound_push_possible(ctx, ws, rec) then
                    local timing = profile and profile.timing or _push_timing(ws)
                    local same_neutralized = counter_target == rec and timing and _push_would_neutralize(ctx, timing, rec)
                        and (timing.start_wait or 0) + timing.damage_time + CFG.PUSH_SAFETY_MARGIN < left
                    if not same_neutralized then
                        local push_cost, _, full_push = mod._sd_melee_stamina_costs(ws, ctx, rec)
                        need = push_cost and full_push and math.max(push_cost, full_push) or nil
                    end
                elseif rec.family == 'melee' and mod._sd_high_confidence_auto_block(ctx, ws, rec) then
                    local timing = profile and profile.timing or nil
                    local same_neutralized = counter_target == rec and timing and _push_would_neutralize(ctx, timing, rec)
                        and (timing.start_wait or 0) + timing.damage_time + CFG.PUSH_SAFETY_MARGIN < left
                    if not same_neutralized then
                        local _, block_cost = mod._sd_melee_stamina_costs(ws, ctx, rec)
                        need = block_cost
                    end
                end
                if need == nil then return nil, rec end
                if need > reserve then reserve, cause = need, rec end
            end
        end
        return reserve, cause
    end

    function mod._sd_counter_stamina_allows(ctx, ws, rec, profile, source, now)
        local reserve = mod._sd_stamina_reserve_need(ctx, ws, now, rec, profile)
        if reserve == nil then return false, 'reserve-cost-unknown' end
        -- Physical manual continuation with no defensive obligation keeps
        -- its original native admission; no automatic resource claim is made.
        if source == 'manual' and reserve <= 0 then return true, 'manual-damage-first' end
        local sample = mod._sd_read_stamina(ctx.unit, now)
        if not sample or type(sample.value) ~= 'number' or sample.value ~= sample.value
            or sample.value < 0 or sample.value >= math.huge then return false, 'stamina-unknown' end
        local push_cost, _, full_push = mod._sd_melee_stamina_costs(ws, ctx)
        if push_cost == nil or full_push == nil then return false, 'push-cost-unknown' end
        -- A historical rising EMA does not prove future regeneration after
        -- a drain or while native regeneration_paused is true. Spend only the
        -- current sample; ordinary block and physical input retain ownership.
        local enough = sample.value + 1e-6 >= full_push and sample.value + 1e-6 >= push_cost + reserve
        return enough, source == 'manual' and 'manual-live-reserve' or 'smart-live'
    end

    function mod._sd_melee_counter_await_ttl(source)
        return source == "manual" and CFG.MELEE_COUNTER_MANUAL_AWAIT_PUSH_TTL
            or CFG.MELEE_COUNTER_SMART_AWAIT_PUSH_TTL
    end

    mod._melee_counter_profile_seen = mod._melee_counter_profile_seen or setmetatable({}, { __mode = "k" })
    function _log_melee_counter_profile(ws, profile)
        local template = ws and ws.template
        if not template or mod._melee_counter_profile_seen[template] then return end
        mod._melee_counter_profile_seen[template] = true
        local name = tostring(template.name or template.weapon_template or "runtime-template")
        if not profile then
            mod:info("MELEE COUNTER PROFILE template=%s block/push=unavailable mode=none", name)
            return
        end
        mod:info("MELEE COUNTER PROFILE template=%s push=%s mode=%s follow=%s follow_kind=%s return_block=%s",
            name, tostring(profile.push_action or "-"), tostring(profile.mode or "none"),
            tostring(profile.action_name or "-"), tostring(profile.follow_kind or "-"),
            tostring(profile.mode == "push_attack"))
    end

    function _melee_counter_target_visible(ctx, timing, rec, now)
        if not rec or not rec.unit or not HEALTH_ALIVE[rec.unit] then return false end
        if rec.last_seen_t then
            local observed=_sd_finite_continued(rec.last_seen_t)
            local current=_sd_finite_continued(now)
            if not observed or not current then return false end
            local age=current-observed
            if age<0 or age>CFG.MELEE_COUNTER_TARGET_FRESH then return false end
        end
        local max_dist = math.min(CFG.MELEE_COUNTER_TARGET_MAX,
            (tonumber(timing.radius) or CFG.PUSH_DEFAULT_RADIUS) + 0.30)
        local distance = _sd_finite_continued(rec.distance)
        if not distance or distance<0 or distance>max_dist then return false end
        if not _target_in_push_cone(ctx, timing, rec.unit, 0.12) then return false end
        local ppos, epos = _unit_position(ctx.unit), _unit_position(rec.unit)
        return ppos ~= nil and epos ~= nil and _geometry_clear(ppos, epos)
    end

    function _melee_manual_counter_target(ctx, timing, now)
        local best, best_score
        for unit, rec in pairs(mod._threat_cache or {}) do
            if unit and rec and _melee_counter_target_visible(ctx, timing, rec, now) then
                local tags = rec.tags or {}
                local score = math.max(0, 40 - (tonumber(rec.distance) or 99) * 10)
                if rec.hard_disabler then score = score + 110 end
                if tags.special then score = score + 90 end
                if tags.elite or tags.captain or tags.cultist_captain then score = score + 70 end
                if tags.monster then score = score + 65 end
                if rec.committed then score = score + 35 end
                if rec.is_horde then score = score + 10 end
                if not best or score > best_score then best, best_score = rec, score end
            end
        end
        return best
    end

    function _melee_smart_counter_target(ctx, timing, now)
        local rec = mod._block_hold_reason
        if rec and _melee_counter_target_visible(ctx, timing, rec, now) then return rec end
        -- Replication can clear the original attack record immediately after the block. Prefer a
        -- still-live close target that is currently relevant, but never create a new RMB for it.
        local records = (mod.smart_api and mod.smart_api:threats()) or {}
        for i = 1, #records do
            local candidate = records[i]
            if candidate and _melee_counter_target_visible(ctx, timing, candidate, now) then return candidate end
        end
        return nil
    end

    function _training_counter_target(ctx, timing, now)
        local state = Managers.state
        local ext = state and state.extension
        local side_sys = ext and ext:system("side_system")
        local side = side_sys and side_sys:get_side_from_name(side_sys:get_default_player_side_name())
        local enemies = side and side:relation_units("enemy")
        local ppos = _unit_position(ctx.unit)
        if not enemies or not ppos then return nil end

        local best, best_score
        for i = 1, #enemies do
            local unit = enemies[i]
            if unit and HEALTH_ALIVE[unit] then
                local epos = _unit_position(unit)
                if epos then
                    local distance = Vector3.distance(ppos, epos)
                    local breed, name, tags = _breed(unit)
                    local rec = {
                        unit = unit, breed = breed, name = name, tags = tags or {}, distance = distance,
                        last_seen_t = now, family = "training", committed = false, target_me = false,
                    }
                    if _melee_counter_target_visible(ctx, timing, rec, now) then
                        local score = 100 - distance * 12
                        if tags and tags.special then score = score + 20 end
                        if tags and tags.elite then score = score + 10 end
                        if not best or score > best_score then best, best_score = rec, score end
                    end
                end
            end
        end
        return best
    end

    function _melee_counter_safe(ctx, ws, target, profile, now, training)
        if not target or not profile or not profile.timing then return false end
        if training then return true end
        local safety = _push_safety(ctx, ws, now)
        if safety == "unsafe" then return false end
        if profile.mode ~= "push_attack" then return true end

        -- A damaging follow-up creates a longer exposure than the push itself. Derive it from
        -- the LIVE action graph. If another proven committed hit arrives before native re-block,
        -- counter only when the initial push is itself proven to neutralize that exact attacker.
        local exposure = (profile.timing.start_wait or 0) + (profile.follow_wait or 0)
            + (profile.reblock_wait or 0) + CFG.MELEE_COUNTER_REBLOCK_MARGIN
        local records = (mod.smart_api and mod.smart_api:threats()) or {}
        local policy=mod.smart_tactics141
        local push_before_hit=(profile.timing.start_wait or 0)
            +(tonumber(profile.timing.damage_time) or 0)+CFG.PUSH_SAFETY_MARGIN
        for i = 1, math.min(#records,20) do
            local rec=records[i]
            -- Put inexpensive, certain rejections before the potentially costly
            -- native freshness policy. Off-target, dead and uncommitted swings
            -- cannot veto a local counter. No tables or closures per threat.
            if rec and rec.alive~=false and rec.committed==true
                and rec.target_me==true and rec.intersects~=false
                and type(rec.tti)=='number' and rec.tti>0 and rec.tti<=exposure then
                local fresh=(not policy or not policy.current_threat146
                    or policy.current_threat146(rec,now))
                if fresh then
                    local plausible=rec.intersects==true
                    if rec.intersects==nil then
                        -- UNKNOWN intersection is NOT proven off-target. Admit
                        -- only concrete near-reach geometry or an explicit
                        -- trusted source veto. Far/unsupported snapshots do not
                        -- turn into invented hit predictions.
                        local distance=tonumber(rec.distance)
                        local reach=tonumber(rec.attack_range or rec.melee_range)
                        plausible=rec.safety_veto_proven==true or
                            (distance and reach and distance<=reach+.20 and
                                (rec.timing_confidence=='exact' or
                                 rec.timing_confidence=='high')) or false
                    end
                    if plausible then
                        local neutralized=_push_would_neutralize(ctx,profile.timing,rec)
                            and push_before_hit<rec.tti
                        if not neutralized then return false end
                    end
                end
            end
        end
        return true
    end

    function _melee_block_counter_possible(ctx, ws, now)
        -- Legacy setting id is retained so existing user configuration migrates without a reset.
        -- Do not consume ANY manual guard for unrequested push/attack. Auto counter is
        -- on by default since R11 8 (user command), and only from our own pulse.
        if not _opt("defense_counter_while_blocking", true) or not ws or not ws.melee then return nil end
        local t = tonumber(now) or _now()
        if t < (mod._auto_push_next_t or 0) then return nil end
        local source = _melee_block_source(ws, t)
        if source ~= "smart" then return nil end

        local profile = _melee_counter_profile(ws, t)
        _log_melee_counter_profile(ws, profile)
        if not profile or (profile.timing.start_wait or 0) > _fixed_step() * 1.25 + 0.010 then return nil end

        -- SMART origin is intentionally conservative: one direct damaging counter per defensive
        -- block pulse. If the weapon has only a push (or an unproven multi-step follow-up), the
        -- normal SmartDefense block/push policies remain in charge instead of manufacturing offense.
        if source == "smart" then
            if profile.mode ~= "push_attack" then return nil end
            if tonumber(mod._melee_counter_smart_pulse_id) == tonumber(mod._block_pulse_id) then return nil end
        end

        local rec = source == "manual" and _melee_manual_counter_target(ctx, profile.timing, t)
            or _melee_smart_counter_target(ctx, profile.timing, t)
        -- HOTFIX70: do not manufacture a push-attack from a stale smart block
        -- or an ordinary proximity-only horde heuristic. Reserve these inputs
        -- for a CURRENT, targeted, geometrically intersecting real attack.
        -- R11 8: online clients have no minion behavior tree, so "exact" never exists there.
        -- A replicated attack animation with the native damage time is the same attack proof;
        -- the counter starts from an active block and the native push keeps block_duration.
        local anim_r11=rec and rec.timing_source=="anim-event-r11"
        if source=="smart" and (not rec or rec.committed~=true
            or rec.target_me~=true or rec.intersects~=true
            or not (anim_r11 or rec.timing_confidence=="exact" and rec.safety_veto_proven==true)) then
            return nil
        end
        if not rec or not _melee_counter_safe(ctx, ws, rec, profile, t, false) then return nil end
        local stamina_ok = mod._sd_counter_stamina_allows(ctx, ws, rec, profile, source, t)
        if not stamina_ok then return nil end
        return rec, source, profile
    end

    function _melee_horde_push_possible(ctx, ws, rec, pressure_count, now)
        if mod._sd_protected_ordinary_r7(ctx,rec) then return false end
        if not _opt("defense_auto_horde_push", true) then return false end
        if not ws or not ws.melee or not rec or rec.family ~= "melee" or rec.is_horde ~= true then return false end
        if (tonumber(pressure_count) or 0) < CFG.MELEE_AUTO_PUSH_MIN_TARGETS then return false end
        if (tonumber(now) or _now()) < (mod._auto_push_next_t or 0) then return false end
        local timing = _push_timing(ws)
        local left=_remaining_defense_tti14617(rec,now)
        if not timing or not left or not _push_would_neutralize(ctx, timing, rec) then return false end
        if (timing.start_wait or 0) + timing.damage_time + CFG.PUSH_SAFETY_MARGIN >= left then return false end
        local safety, _, _, benefits = _push_safety(ctx, ws, now)
        if safety ~= "beneficial" then return false end
        -- Require two actually neutralizable horde bodies in the CURRENT push cone. A second
        -- enemy behind the player or an elite that may resist stagger does not qualify.
        return _push_benefit_count(benefits, "melee") >= CFG.MELEE_AUTO_PUSH_MIN_TARGETS
    end

end

-- Original SmartMain pieces 461,462,463,464,465,466,467,468,469,470,471,472,473,474,475
parts[14] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function _ranged_push_worthwhile(ctx, ws, rec)
        if rec and rec.dodge_only then return false end -- no fictional push interrupt on the Beast
        if not _opt("auto_ranged_push", true) or not ws or not ws.ranged or not rec or not rec.committed then return false end
        local now=_now()
        if now < (mod._ranged_push_next_t or 0) then return false end
        local left=_remaining_defense_tti14617(rec,now)
        if not left then return false end
        local tags = rec.tags or {}
        local ordinary = rec.family == "melee" and rec.is_horde == true and not tags.elite
            and not tags.special and not tags.monster and not tags.witch
        local function contact_possible(timing)
            if (timing.start_wait or 0) + timing.damage_time + CFG.PUSH_SAFETY_MARGIN >= left then return false end
            if rec.family == "burster" then
                if not rec.intersects or not rec.breed or rec.breed.always_stagger_on_melee_push ~= true
                    or not _burster_push_profile_proven97(timing) then return false end
            elseif timing.settings.kind == "sweep" and not ordinary then
                return false
            end
            return _ranged_push_geometry25(ctx, timing, rec.unit)
        end
        local timing = _ranged_push_timing(ctx, ws, nil, contact_possible)
        if not timing then return false end

        -- NEXT27: native melee-push profiles in ranged sweeps must reach the
        -- same Burster strategy decision as cone pushes. The owner compares
        -- dodge with push followed by escape; a legal dodge alone is not a
        -- blanket veto. This branch never substitutes a bash name for proof.
        if rec.family == "burster" and type(mod._sd_burster_plan27) == "function" then
            if not rec.intersects or not rec.breed or rec.breed.always_stagger_on_melee_push ~= true
                or not _burster_push_profile_proven97(timing) then return false end
            local plan = mod._sd_burster_plan27(ctx, ws, rec, now, timing)
            return type(plan) == "table" and (plan.response == "PUSH_THEN_ESCAPE" or plan.response == "PUSH"), timing
        end

        local scarce = _dodge_budget_scarce(ctx)
        local dodge_ok = _dodge_escape_available(ctx, rec)
        local reload_mode = mod._sd_ranged_reload_mode(ws)

        -- V4.5.19: push is no longer tied to an empty magazine. A full-magazine reload remains
        -- valuable work, however, so do NOT prefer push during it. Only a hard disabler at
        -- critical TTI with no safe dodge may break such a reload. Incremental/shell reloads
        -- are interruptible without throwing away the already loaded shells and use normal policy.
        if reload_mode == "full" then
            -- Do not PREFER push while a full-mag reload is active. It may still break the
            -- reload as a last-resort survival action when no safe dodge exists and impact is
            -- already inside the critical window. This includes a Hound or ordinary melee hit;
            -- shell-by-shell reloads never enter this branch.
            local last_resort = not dodge_ok and left <= CFG.RANGED_PUSH_LAST_RESORT_TTI
                and ((rec.family == "hound" and rec.target_me) or rec.family == "melee"
                    or rec.family == "burster" or rec.hard_disabler)
            if not last_resort then return false end
        elseif not scarce and dodge_ok and not ordinary and not (rec.family == "hound" and rec.target_me) then
            -- REV2 0.2: an available dodge ranks against push; it is not a
            -- veto for an ordinary horde swing or a Hound on the local player,
            -- where a native ranged push/bash is the direct legal answer and a
            -- horde dodge is otherwise held to the final window.
            return false
        end

        -- A bash/bayonet is a real sweep, not a native push guarantee against
        -- disablers, armored elites or a burster. Keep the existing emergency
        -- policy conservative until that particular stagger is observable.
        if timing.settings.kind == "sweep" then
            return ordinary, timing
        end

        if rec.family == "hound" and rec.target_me then return true, timing end
        if rec.family == "burster" and rec.breed and rec.breed.always_stagger_on_melee_push
            and _burster_push_profile_proven97(timing)
            and rec.intersects and not dodge_ok then return true, timing end
        if rec.family == "melee" and rec.is_horde == true then return true, timing end

        -- For elite/special melee do not claim guaranteed stagger. Native push is only a
        -- last-resort attempt when no usable dodge exists and the collision window is critical.
        local durable_boss = tags.monster or tags.captain or tags.cultist_captain or tags.witch
        if rec.family == "melee" and not durable_boss and not dodge_ok
            and rec.intersects and left <= CFG.RANGED_PUSH_LAST_RESORT_TTI then
            return true, timing
        end
        if rec.hard_disabler and not dodge_ok and left <= CFG.RANGED_PUSH_HARD_TTI then
            return true, timing
        end
        return false
    end

    function _melee_pressure(ctx, ws, now)
        local count, blockable = 0, 0
        local earliest, earliest_plan, latest_tti,earliest_tti = nil, nil, 0,math.huge
        local records=(mod.smart_api and mod.smart_api:threats()) or {}
        for i = 1, math.min(#records,20) do
            local rec=records[i]
            local left=rec.family=='melee' and _remaining_defense_tti14617(rec,now)
            -- A current ATTACK on some other player, or a swing that cannot
            -- intersect us, must not consume multi-threat defense ownership or
            -- suppress a legal first melee contact. Do not confuse nearby
            -- horde proximity with native targeted attack commitment.
            if left and mod._sd_live_local_attack146(rec,now) and rec.committed==true
                and rec.target_me==true and rec.intersects==true
                and left>0 and left<=CFG.MELEE_MULTI_TTI
                and not mod._sd_protected_ordinary_r7(ctx,rec) then
                count = count + 1
                latest_tti = math.max(latest_tti,left)
                local plan = _opt("auto_block", true) and mod._sd_high_confidence_auto_block(ctx, ws, rec)
                    and _block_plan(ctx, ws, rec, now) or nil
                if plan and not plan.too_late then
                    blockable = blockable + 1
                end
                -- NEXT26: the earliest incoming hit owns the decision even
                -- when its block plan is absent. A later blockable swing may
                -- not hide an earlier native-unblockable attack in a cluster.
                if left<earliest_tti then
                    earliest,earliest_plan,earliest_tti=rec,plan,left
                end
            end
        end
        return count, blockable, earliest, earliest_plan, latest_tti
    end

    local function sync_veto134()
        mod._v47_other_veto_until=math.max(mod._v47_block_veto134 or 0,mod._v47_pending_veto134 or 0,mod._v47_independent_veto134 or 0)
        mod._input_veto_until=math.max(mod._v47_hard_veto_until or 0,mod._v47_other_veto_until)
    end
    local function preserve_unowned_veto134()
        -- A pre-existing aggregate without a matching source is not proof
        -- of block ownership (reload/older adapters). Keep it until expiry.
        local old=mod._v47_other_veto_until or 0
        if old>math.max(mod._v47_block_veto134 or 0,mod._v47_pending_veto134 or 0,mod._v47_independent_veto134 or 0) then
            mod._v47_independent_veto134=old
        end
    end
    function mod._sd_release_block_veto134()
        preserve_unowned_veto134();mod._v47_block_veto134=0;sync_veto134()
    end
    function _arm_input_veto(now, ttl, rec, owner)
        preserve_unowned_veto134()
        local until_t = now + math.max(0, ttl or 0)
        if rec and rec.unit and (rec.family == "hound" or rec.family == "mutant") then
            mod._v47_hard_veto_deadlines=mod._v47_hard_veto_deadlines or {}
            mod._v47_hard_veto_deadlines[rec.unit]=until_t
            mod._v47_hard_veto_until=math.max(mod._v47_hard_veto_until or 0,until_t)
        elseif owner=="block" then
            mod._v47_block_veto134=math.max(mod._v47_block_veto134 or 0,until_t)
        elseif owner=="pending_block" then
            mod._v47_pending_veto134=math.max(mod._v47_pending_veto134 or 0,until_t)
        else
            mod._v47_independent_veto134=math.max(mod._v47_independent_veto134 or 0,until_t)
        end
        sync_veto134()
    end

    function _clear_block_reservation()
        mod._pending_block_unit = nil
        mod._pending_block_identity139=nil
        mod._pending_block_owner18=nil
        mod._pending_block_until = 0
        preserve_unowned_veto134();mod._v47_pending_veto134=0;sync_veto134()
    end

    function _ranged_push_attack_matches25(request,rec)
        return request and same_attack141(request.threat,rec)
    end

    function _ranged_push_attack_current25(request,rec,now)
        if not rec or rec.committed~=true or rec.intersects~=true
            or not HEALTH_ALIVE[rec.unit] or not _ranged_push_attack_matches25(request,rec) then return nil end
        local left=_remaining_defense_tti14617(rec,now)
        if type(left)=="number" and left>0 and left<math.huge then return left end
    end

    function mod._sd_request_contact49(ctx,ws,now)
        if not ws or not ws.ranged or mod._ranged_push_request or mod._ranged_push_observation25
            or mod._shotgun_special_request or now<(mod._ranged_push_next_t or 0) then return false end
        local offer=mod._sd_contact_offer49(ctx,ws,now)
        if not offer then return false end
        local ext=ScriptUnit.has_extension(ctx.unit,"weapon_system")
        local clock=mod.smart_time
        if not ext or not ext._action_handler or not clock or type(ws.action_context_id146)~="number" then return false end
        local timing=offer.timing
        mod._ranged_push_context25={scope49="OFFENSIVE_CONTACT",contact_unit49=offer.unit,normal49=offer.normal,
            player=ctx.unit,template=ws.template,slot=ws.slot,action=timing.action_name,route=timing.route,
            source_action=ws.action_name,source_start_t=ws.action_start_t,source_context=ws.action_context_id146,
            handler=ext._action_handler,epoch=mod._intent_epoch or 0,generation=clock:generation(),simulation=clock:simulation_generation()}
        mod._ranged_push_request=true;mod._ranged_push_request_t=now;mod._ranged_push_unit=offer.unit
        mod._sd_bump(offer.normal.direct143 and "sweep_contact_offer143" or "gauntlet_contact_offer49")
        mod._sd_bump("contact_offer_tpl27_"..tostring(ws.template_name or "unknown"))
        if type(offer.blast_credit27)=="number" and offer.blast_credit27>0 then mod._sd_bump("gauntlet_blast_offer27") end
        return true
    end

    function _request_ranged_push(ctx, ws, rec)
        local now=_now()
        -- A new scan must not replace the same observed HOLD/cancel owner.
        if mod._ranged_push_owned25 and mod._ranged_push_owned25(now) then return false end
        local ok,timing=_ranged_push_worthwhile(ctx,ws,rec)
        if not ok then return false end
        local request={threat=reservation_identity139(rec)}
        if not _ranged_push_attack_current25(request,rec,now) then return false end
        local clock=mod.smart_time
        local weapon_ext=ScriptUnit.has_extension(ctx.unit,"weapon_system")
        if not weapon_ext or not weapon_ext._action_handler or type(ws.action_context_id146)~="number" then
            return false
        end
        request.player,request.template,request.slot=ctx.unit,ws.template,ws.slot
        request.action,request.route=timing.action_name,timing.route
        request.source_action,request.source_start_t=ws.action_name,ws.action_start_t
        request.source_context=ws.action_context_id146
        request.handler,request.epoch=weapon_ext._action_handler,mod._intent_epoch or 0
        request.generation=clock and clock:generation()
        request.simulation=clock and clock:simulation_generation()
        mod._ranged_push_request=true
        mod._ranged_push_request_t=now
        mod._ranged_push_unit=rec.unit
        mod._ranged_push_context25=request
        mod._ranged_push_next_t=now+CFG.RANGED_PUSH_POST_LOCK
        mod._sd_bump("ranged_push_requests")
        mod._sd_bump("ranged_push_branch27_"..(timing.push_branch27 or "route"))
        mod._sd_trace23('DEFENSE_PLANNED',rec,'PUSH','native-ranged-push-window',{core_input='NOT_REQUESTED'})
        _dbg("ranged emergency push for %s TTI=%.2f",tostring(rec.name),rec.tti or -1)
        return true
    end

    function mod._sd_expire_reservation_r7(now,ctx,ws)
        if type(now)~="number" or now~=now or now==math.huge or now==-math.huge then return end
        if not mod._dodge_request and mod._sd_dodge_cooldown141 then
            mod._sd_settle_dodge_cooldown141(now,false)
        end
        if mod._pending_block_unit then
            local rec=mod._threat_cache and mod._threat_cache[mod._pending_block_unit]
            local expired=type(mod._pending_block_until)=="number" and now>=mod._pending_block_until
            if ctx and ws then
                -- Same record used by the existing fixed-frame reservation consumer.
                local owner=mod._pending_block_owner18
                local clock=mod.smart_time
                local changed=owner and (owner.unit~=ctx.unit or owner.template~=ws.template or owner.slot~=ws.slot
                    or owner.epoch~=(mod._intent_epoch or 0) or (clock and (owner.clock~=clock:generation()
                        or owner.simulation~=clock:simulation_generation())))
                local remaining=rec and _remaining_defense_tti14617(rec,now)
                expired=expired or changed or reservation_changed139(mod._pending_block_identity139,rec)
                    or not ws.melee or not mod._sd_live_local_attack146(rec,now)
                    or (type(remaining)=="number" and remaining<=0)
                    or mod._sd_protected_ordinary_r7(ctx,rec)
            end
            if expired then _clear_block_reservation() end
        end
        if mod._auto_push_request==true and mod._auto_push_kind~="counter" and type(mod._auto_push_request_t)=="number"
            and now-mod._auto_push_request_t>0.24 and type(_clear_auto_push)=="function" then
            _clear_auto_push()
        end
        if mod._parry_request==true and type(mod._parry_request_t)=="number"
            and now-mod._parry_request_t>0.16 then
            mod._parry_request=false;mod._parry_target146=nil;mod._parry_template146=nil;mod._parry_source146=nil
        end
    end

    function _reserve_block(rec, now, ctx, ws)
        local left=_remaining_defense_tti14617(rec,now)
        if not rec or not rec.unit or not left or left<=0 then return end
        if mod._pending_block_unit and (mod._pending_block_unit~=rec.unit
            or reservation_changed139(mod._pending_block_identity139,rec)) then _clear_block_reservation() end
        mod._pending_block_unit = rec.unit
        mod._pending_block_identity139=reservation_identity139(rec)
        local clock=mod.smart_time
        mod._pending_block_owner18=ctx and ws and {unit=ctx.unit,template=ws.template,slot=ws.slot,
            epoch=mod._intent_epoch or 0,clock=clock and clock:generation(),simulation=clock and clock:simulation_generation()}
        mod._pending_block_until = now + math.min(CFG.BLOCK_RESERVATION_MAX,left+0.06)
    end

    function _is_horde_fallback_pulse(rec)
        return rec and tostring(rec.timing_source or ""):find("proximity-horde-pulse", 1, true) ~= nil
    end

    function mod._sd_heuristic_block_gate_open(rec, now)
        if not rec or rec.is_horde or rec.timing_confidence ~= "heuristic" or not rec.unit then return true end
        local source = tostring(rec.timing_source or "")
        if source ~= "heuristic" and source ~= "heuristic-melee" then return true end
        local gates = mod._heuristic_block_gate
        local gate = gates and gates[rec.unit] or nil
        if not gate or gate.action ~= rec.action then return true end
        return (tonumber(now) or 0) >= (tonumber(gate.until_t) or 0)
    end

    function mod._sd_mark_heuristic_block(rec, now)
        if not rec or rec.is_horde or rec.timing_confidence ~= "heuristic" or not rec.unit then return end
        local source = tostring(rec.timing_source or "")
        if source ~= "heuristic" and source ~= "heuristic-melee" then return end
        mod._heuristic_block_gate = mod._heuristic_block_gate or setmetatable({}, { __mode = "k" })
        mod._heuristic_block_gate[rec.unit] = {
            action = rec.action,
            until_t = (tonumber(now) or 0) + CFG.BLOCK_HEURISTIC_RETRIGGER,
        }
    end

    function _arm_block_hold(now, rec, multi, impact_tti)
        if rec and mod._v44_note_block_request then pcall(mod._v44_note_block_request, rec) end
        mod._sd_mark_heuristic_block(rec, now)
        -- V4.3.35: every incoming swing owns ONE short pulse. A group/series is deliberately
        -- not converted into a maintained stance: hit A -> RMB pulse -> release -> LMB passes ->
        -- hit B -> a new pulse. `multi` is kept only for call-site compatibility/telemetry.
        -- Honor the actual weapon minimum_hold_time; never request a 160ms pulse
        -- when the vanilla action requires 300ms or more. Preserve closely spaced hits.
        local ctx = _local_player_ctx()
        local ws = ctx and _weapon_state(ctx) or nil
        local minimum=ws and _block_minimum_hold(ws)
        local base=math.max(multi and CFG.MELEE_MULTI_BLOCK_HOLD or CFG.MELEE_SINGLE_BLOCK_HOLD,minimum or 0)
        base=mod._melee49_policy.hold(base,minimum,impact_tti,
            mod._melee49_enabled(),rec and rec.timing_confidence=="exact",rec and rec.is_horde==true,multi or ((mod._summary and mod._summary.melee_count or 0)>1))
        local dynamic = math.min(0.60, math.max(base, (impact_tti or 0) + CFG.BLOCK_POST_HIT_GRACE))
        mod._block_hold_until = now + dynamic
        -- Require only one genuine release/fixed-frame gap. This is enough to return attack
        -- ownership to the player but short enough to re-arm for the next combo swing.
        mod._block_rearm_after = mod._block_hold_until + math.max(CFG.BLOCK_REARM_GAP, _fixed_step() * 0.75)
        mod._auto_block_required=true
        mod._block_hold_reason,mod._block_reason=rec,rec
        if mod._pending_block_unit== (rec and rec.unit) and same_attack141(mod._pending_block_identity139,rec) then
            _clear_block_reservation()
        end
        if mod.smart_api then
            mod.smart_api:outcome_request('block','local',nil,
                {weapon=ws and ws.template_name,reason=rec and rec.family},1.5)
        end
        mod._sd_block_watch = { armed_t = now, sent_t = nil, confirmed = false,
            retries = 0, failover = false, weapon = ws and ws.template_name or nil,
            weapon_slot146 = ws and ws.slot or nil,
            owner_epoch146 = mod._intent_epoch or 0,
            -- Native ACK must belong to this block request. An action_block
            -- already running before arming is NOT a new defensive start.
            pre_action = ws and ws.action_name or nil,
            pre_start = ws and ws.action_start_t or nil,
            pre_context_id146 = ws and ws.action_context_id146 or nil,
            rec = rec, identity141 = reservation_identity139(rec),
            reason = rec and rec.name or "unknown",
            refresh_deadline99 = now + dynamic + 0.20,
            -- Store the ORIGINAL forecast as a scalar. rec.tti is mutated by each live scan.
            impact_due_t = rec and rec.timing_confidence == "exact" and type(impact_tti) == "number"
                and now + math.max(0, impact_tti) or nil,
            last_threat_t = now, clear_scan_count = 0, last_release_scan_t = -100 }
        mod._block_pulse_was_active = true
        mod._block_pulse_id = (tonumber(mod._block_pulse_id) or 0) + 1
        if mod._sms_defense_block_selected141 then mod._sms_defense_block_selected141(now,ws,rec) end
        _arm_input_veto(now, dynamic, rec, "block")
        mod._sd_trace23('DEFENSE_PLANNED',rec,'BLOCK',multi and 'overlapping-native-impacts' or 'native-block-window',
            {core_input='NOT_REQUESTED'})
    end

    function _voltaic_policy(rec)
        if not rec then return "none" end
        if rec.dodge_only then return "dodge" end
        if rec.family == "hound" or rec.family == "trapper" then return "interrupt" end
        if rec.family == "mutant" or rec.family == "burster" or rec.family == "sniper" then return "dodge" end
        return "none"
    end

    -- HOTFIX146_13: a confirmed incoming sniper can be more dangerous than
    -- a gunner, but it is NOT a reason to dodge 1.5 seconds early or to
    -- reuse a missed deadline. Core still owns the one dodge input path.
    function _ranged_panic_worth_dodge(ctx, rec, during_reload)
        if not rec or not rec.committed or not rec.target_me or rec.intersects~=true
            or (rec.family~='sniper' and rec.family~='ranged') then return false end
        local now=_now()
        local seen=tonumber(rec.last_seen_t)
        local original=tonumber(rec.tti)
        if type(now)~='number' or not seen or not original
            or now~=now or seen~=seen or original~=original
            or now<seen or now-seen>0.25 or original<=0 or original>10 then return false end
        local age=now-seen
        if rec.tti_domain~=nil then
            age=mod.smart_time and mod.smart_time:record_elapsed(rec,now)
            if age==nil then return false end
        end
        local left=original-age
        if left<=0 then return false end
        if rec.family=='sniper' then
            local limit=during_reload and CFG.RELOAD_RANGED_DODGE_TTI or CFG.RANGED_PANIC_TTI
            return left<=limit
        end
        local state=_survival_state(ctx)
        local close_shotgun=SHOTGUNNERS[rec.name] and (rec.distance or 999)<=12
        local close_flamer=FLAMERS[rec.name] and (rec.distance or 999)<=11
        local evidence=mod._summary and mod._summary.ranged_pressure14613
        -- When new scanner evidence exists, count only actual replicated
        -- local attack leaves. Unknown/inactive enemies behind cover are NOT
        -- equivalent to multiple incoming shots. Old mock-only summaries
        -- continue to use the prior count as a compatibility fallback.
        local count=evidence and evidence.local_attack_leaves or
            (mod._summary and mod._summary.ranged_count or 0)
        local pressure=count>=CFG.RANGED_PRESSURE_COUNT
        local vulnerable=state.recent_damage or (state.toughness and state.toughness<=CFG.RANGED_LOW_TOUGHNESS)
            or (state.health and state.health<=0.35)
        local limit=during_reload and CFG.RELOAD_RANGED_DODGE_TTI or CFG.RANGED_DODGE_TTI
        return left<=limit and (close_shotgun or close_flamer or pressure or vulnerable==true)
    end

    -- v4.5.37: close the loop between "sent block" and the actual native action_block.
    -- A synthetic key in the InputService cache is NOT proof of a successful block.
    -- Retries are bounded; a stale or unverified threat may never force a dodge.
    function _sd_cancel_watch146(t,why)
        local watch146=mod._sd_block_watch
        mod._sd_block_watch=nil
        local w146=mod._sms_native_block_witness146
        if w146 and (not watch146 or watch146.rec and w146.unit==watch146.rec.unit) then
            mod._sms_native_block_witness146=nil
        end
        mod._block_hold_until=t
        mod._block_rearm_after=watch146 and watch146.sent_t
            and t+math.max(CFG.BLOCK_REARM_GAP,_fixed_step()*0.75) or t
        mod._auto_block_required=false;mod._auto_block_active=false
        mod._auto_block_started_t=0
        mod._block_reason=nil;mod._block_hold_reason=nil
        mod._block_pulse_was_active=false
        mod._force_scan=true
        -- Deadline ordering does not establish ownership. Release the pulse
        -- only; pending reservations and other legal responses remain intact.
        mod._sd_release_block_veto134()
        -- Melee ownership is closed by its native scope, final input receipt,
        -- or actual takeover. A block watch must not delete another receipt.
        if watch146 then
            mod._sd_trace23('DEFENSE_CANCELLED',watch146.rec,'BLOCK',why,
                {core_input='OWN_REQUEST_RELEASED',native_started=watch146.confirmed==true})
        end
        mod._sd_block_cancel146=why
    end

    -- Keep the observation state separate from the decision to request RMB.
    -- A missing replicated clock is not negative proof of a block, but may
    -- NEVER be promoted to START_CONFIRMED or attributed as damage avoidance.
    function mod._sd_native_block_state146(ws,watch)
        if not ws or not _is_block_action_name(ws.action_name) then
            return 'ACTION_NOT_STARTED'
        end
        if not watch then return 'START_UNVERIFIED' end
        -- Native ActionHandler action_context_id increments when it starts
        -- a new action. Prefer it over cross-domain timestamp assumptions.
        local previous_id=tonumber(watch.pre_context_id146)
        local current_id=tonumber(ws.action_context_id146)
        local ids_valid=previous_id and current_id
            and previous_id==previous_id and current_id==current_id
            and previous_id>=0 and current_id>=0
            and previous_id<math.huge and current_id<math.huge
        if ids_valid then
            if current_id==previous_id then return 'ACTION_NOT_STARTED' end
            return 'START_CONFIRMED'
        end
        -- Legacy runtime/component without a context ID: compare TWO
        -- starts from the SAME native component, never native vs main time.
        local prior=tonumber(watch.pre_start)
        local current=tonumber(ws.action_start_t)
        if not (prior and current and prior==prior and current==current
            and prior>=0 and current>=0
            and prior<math.huge and current<math.huge) then
            return 'START_UNVERIFIED'
        end
        if current<=prior+0.000001 then return 'ACTION_NOT_STARTED' end
        return 'START_CONFIRMED'
    end

    -- Use the SAME watch, policy and current threat list in fixed input and the arbiter.
    -- Never clear manual guard, a hard owner, or a requested dodge failover.
    function mod._sd_release_protected_watch133(t,ctx,ws)
        local watch=mod._sd_block_watch
        if not watch or not ctx or not ws or not ws.melee or watch.failover or watch.fallback_dodge_requested
            or t<(watch.armed_t or t) or (watch.weapon and watch.weapon~=ws.template_name)
            or (watch.weapon_slot146 and watch.weapon_slot146~=ws.slot)
            or (watch.owner_epoch146~=nil and watch.owner_epoch146~=(mod._intent_epoch or 0)) then return false end
        local owner=watch.rec
        if not mod._sd_protected_ordinary_r7(ctx,owner) then return false end
        if _is_block_action_name(ws.action_name) then
            -- Let runtime correlate a newly observed block before settling it.
            if not watch.confirmed or t-(watch.confirmed_t or t)
                <math.max(_block_minimum_hold(ws),0.08)+0.035 then return false end
        end
        local records=mod._threat_ranked
        if type(records)~="table" or #records>192 then return false end
        for _,other in ipairs(records) do
            if type(other)~="table" then return false end
            -- Preserve uncertain/live competing threats. Only known dead or
            -- ended records may be ignored; absence of a record is not proof.
            if other~=watch.rec and other.alive~=false and other.committed==true and other.intersects~=false
                and other.target_me~=false and not mod._sd_protected_ordinary_r7(ctx,other) then return false end
        end
        _sd_cancel_watch146(t,"protected-ordinary-r7")
        return true
    end
    function _sd_block_runtime_tick(t, ctx, ws, emergency_preempts)
        local watch = mod._sd_block_watch
        if not watch then return end
        if t<(watch.armed_t or t) or not ws or not ws.melee
            or (watch.weapon and watch.weapon ~= ws.template_name)
            or (watch.weapon_slot146 and watch.weapon_slot146~=ws.slot)
            or (watch.owner_epoch146~=nil and watch.owner_epoch146~=(mod._intent_epoch or 0)) then
            _sd_cancel_watch146(t,'clock-weapon-slot-or-owner-changed')
            return false
        end
        if mod._physical_rmb_held==true then
            _sd_cancel_watch146(t,'physical-rmb-takeover')
            return false
        end
        local original=watch.rec
        local current=original and mod._threat_cache and mod._threat_cache[original.unit]
        local rec146=current or original
        local counter=mod._auto_push_request and mod._auto_push_kind=='counter'
            and mod._auto_push_source=='smart' and mod._auto_push_stage~='push'
        if watch.confirmed and ws.action_name~=nil and not counter then
            local id,start=ws.action_context_id146,ws.action_start_t
            if not _is_block_action_name(ws.action_name)
                or (id~=nil and watch.native_id141~=nil and id~=watch.native_id141)
                or (start~=nil and watch.native_start141~=nil and start~=watch.native_start141) then
                _sd_cancel_watch146(t,'native-block-ended-or-replaced')
                return false
            end
        end
        if mod._sd_release_protected_watch133(t,ctx,ws) then return false end

        if not watch.confirmed and not watch.sent_t and t>=(mod._block_hold_until or 0) then
            _sd_cancel_watch146(t,'block-input-never-written')
            return false
        end
        -- NEXT29: an observed native stagger can end the ONLY attack before
        -- our requested block starts. Do not keep retrying RMB/vetoing LMB
        -- for that cancelled attack. This is cancellation, never a block ACK.
        -- A block already visible in the native component (even unverified),
        -- manual RMB, missing observation, or any other threat keeps guard.
        local redirected=rec146 and rec146.family=='melee' and rec146.hard_disabler~=true
            and rec146.target_me==false and rec146.intersects==false
        local neutralized=rec146 and ((rec146.action=="stagger" or rec146.action=="staggered")
            or (watch.identity141 and reservation_changed139(watch.identity141,rec146)))
            and rec146.committed==false and rec146.runtime_committed==false
            and rec146.intersects==false and rec146.tti==nil
        if (redirected or neutralized) and not watch.confirmed and not watch.failover
            and not watch.fallback_dodge_requested and not mod._physical_rmb_held
            and not _is_block_action_name(ws.action_name)
            and rec146.unit and HEALTH_ALIVE[rec146.unit] == true
            and rec146.action_known == true
            and not mod._sg_ui_guard_active() then
            local api29=mod.smart_api
            local scan29=api29 and type(api29.threat_scan_time)=="function"
                and api29:threat_scan_time()
            local seen29=rec146.last_seen_t
            local clock29=mod.smart_time
            local same_generation29=not clock29 or type(clock29.generation)=="function"
                and rec146.clock_generation==clock29:generation()
            if type(scan29)=="number" and type(seen29)=="number" and same_generation29
                and scan29>(watch.armed_t or t) and scan29<=t
                and t-scan29<=CFG.GUARD_RELEASE_SCAN_MAX_AGE
                and math.abs(seen29-scan29)<=0.005 then
                local records29=type(api29.threats)=="function" and api29:threats()
                local clear29=type(records29)=="table" and #records29<=192
                if clear29 then
                    for i29=1,#records29 do
                        local other29=records29[i29]
                        if type(other29)~="table" or (other29~=rec146
                            and other29.alive~=false and other29.committed==true
                            and other29.intersects~=false
                            and other29.target_me~=false) then clear29=false;break end
                    end
                end
                if clear29 then
                    local staggered=rec146.action=="stagger" or rec146.action=="staggered"
                    local reason=redirected and "owner-redirected-before-block-start"
                        or staggered and "native-stagger-before-block-start" or "owner-attack-ended-before-block-start"
                    _sd_cancel_watch146(t,reason)
                    mod._sd_bump("block_cancelled_before_start29")
                    return false
                end
            end
        end
        -- A long-gone attack must not keep an unacknowledged auto-block
        -- alive. Allow its original TTI and a conservative replication grace
        -- first, and never release a physical RMB or a newly observed threat.
        if rec146 and not watch.confirmed and not watch.fallback_dodge_requested
            and not mod._physical_rmb_held and type(rec146.last_seen_t)=='number'
            and t>=rec146.last_seen_t then
            local stale_for=t-rec146.last_seen_t
            local grace=math.max(0.55,math.min(1.35,(tonumber(rec146.tti) or 0)+0.20))
            local newer=mod._summary and (mod._summary.immediate or mod._summary.melee)
            local fresh_other=newer and newer~=rec146
                and mod._sd_live_local_attack146(newer,t)
            if stale_for>grace and not fresh_other then
                _sd_cancel_watch146(t,'stale-unacknowledged-threat')
                return false
            end
        end
        -- NEXT30: death cancels an ordinary melee swing, not an already
        -- launched projectile/explosion or the remaining threats in a scan.
        -- Observe a same-frame native block below before applying its minimum
        -- hold, and retain an armed dodge failover until movement is observed.
        if rec146 and rec146.family=='melee' and not watch.fallback_dodge_requested
            and (watch.confirmed or not _is_block_action_name(ws.action_name))
            and (rec146.alive==false or (rec146.unit and HEALTH_ALIVE[rec146.unit]==false)) then
            local another146=mod._summary and (mod._summary.immediate or mod._summary.melee)
            local protects146=another146 and another146~=rec146
                and mod._sd_live_local_attack146(another146,t)
            local held146=not watch.confirmed or t-(watch.confirmed_t or t)>=math.max(_block_minimum_hold(ws),.08)+.035
            local api30=mod.smart_api
            local scan30=api30 and type(api30.threat_scan_time)=='function' and api30:threat_scan_time()
            -- An unsent reservation has no native input window to finish.
            -- Its still-current arming scan is sufficient; after commit a
            -- subsequent scan is required before releasing synthetic guard.
            local clear30=type(scan30)=='number' and scan30>=(watch.armed_t or t)
                and (scan30>(watch.armed_t or t) or watch.sent_t==nil)
                and scan30<=t and t-scan30<=CFG.GUARD_RELEASE_SCAN_MAX_AGE
            if clear30 then
                local records30=type(api30.threats)=='function' and api30:threats()
                clear30=type(records30)=='table' and #records30<=192
                if clear30 then
                    for i30=1,#records30 do
                        local other30=records30[i30]
                        if type(other30)~='table' or (other30~=rec146
                            and other30.alive~=false and other30.committed==true
                            and other30.intersects~=false
                            and other30.target_me~=false) then clear30=false;break end
                    end
                end
            end
            if held146 and clear30 and not protects146 and not mod._physical_rmb_held then
                _sd_cancel_watch146(t,'owner-dead-no-other-threat')
                return false
            end
        end
        if watch.fallback_dodge_requested then
            if mod._sd_dodge_acknowledged18(watch.fallback_dodge_sequence18,t) then
                mod._sd_bump("block_native_dodge_confirmed")
                mod._sg_flight_event("AUTO BLOCK failover dodge native movement ACK")
                _sd_cancel_watch146(t,'native-dodge-takeover')
                return true
            end
            local pending=mod._sd_dodge_receipt18
            if not pending or pending.sequence~=watch.fallback_dodge_sequence18
                or not mod._sd_dodge_request_current18(ctx) then
                watch.fallback_dodge_requested=false
                watch.fallback_dodge_sequence18=nil
            end
        end
        local block_state146=mod._sd_native_block_state146(ws,watch)
        -- Correlate BEFORE telemetry/outcome ACK. A new action_block observed
        -- without a matching synthetic cache-write baseline is UNVERIFIED.
        local synthetic_correlated146=nil
        if block_state146=='START_CONFIRMED' and not watch.confirmed
            and mod._sms_defense_native_started146 then
            watch.confirmed=true -- transient flag for the synchronous callback
            synthetic_correlated146=mod._sms_defense_native_started146(t,ctx,ws,watch)==true
            watch.confirmed=false
            if not synthetic_correlated146 then
                block_state146='START_UNVERIFIED'
                watch.native_start_unverified146=true
            end
        end
        if block_state146=='START_UNVERIFIED' and not watch.unverified_logged146 then
            watch.unverified_logged146=true
            mod._sd_bump('block_native_clock_or_provenance_unverified146')
        end
        if block_state146=='START_CONFIRMED' then
            if not watch.confirmed then
                -- Synthetic request, native generation, weapon, epoch and
                -- input-cache snapshot were checked above BEFORE publication.
                -- This is not a block-contact or prevented-damage outcome.
                watch.confirmed = true
                watch.confirmed_t = t
                watch.native_id141,watch.native_start141=ws.action_context_id146,ws.action_start_t
                if mod.smart_api then
                    mod.smart_api:outcome_resolve('block','local',nil,true,'native_block_ack')
                end
                if mod.smart_api then
                    mod.smart_api:publish('SmartDefense','action',
                        {type='block',phase='native_ack',weapon=ws and ws.template_name,
                         duration_floor=math.max(_block_minimum_hold(ws),0.08)},.30,t)
                end
                mod._sd_bump("block_native_ack")
                mod._sd_trace23('NATIVE_DEFENSE_STARTED',watch.rec,'BLOCK','correlated-native-action-context',
                    {core_input='ACCEPTED'})
                mod._sg_flight_event(string.format("AUTO BLOCK native ACK action=%s latency=%.3f",
                    tostring(ws.action_name), t - (watch.sent_t or watch.armed_t or t)))
                -- Minimum-hold time starts with the actual block, not with the earlier request.
                local held = math.max(_block_minimum_hold(ws), 0.08) + 0.035
                mod._block_hold_until = math.max(mod._block_hold_until or 0, t + held)
                -- One positively correlated native start may extend the floor.
                watch.refresh_deadline99=math.max(watch.refresh_deadline99 or t,t+held)
                mod._block_rearm_after=mod._block_hold_until+math.max(CFG.BLOCK_REARM_GAP,_fixed_step()*0.75)
                _arm_input_veto(t,mod._block_hold_until-t,watch.rec,"block")
            end
        elseif not watch.confirmed then
            if block_state146=='ACTION_NOT_STARTED'
                and _is_block_action_name(ws.action_name)
                and not watch.stale_action_counted146 then
                watch.stale_action_counted146=true
                mod._sd_bump('block_stale_native_generation146')
            end
            local age = t - (watch.sent_t or watch.armed_t or t)
            if age >= CFG.BLOCK_ACK_RETRY_SEC and watch.retries < 1
                and t < (mod._block_hold_until or 0) then
                watch.retries = 1
                -- Request a fresh native action_two_pressed edge; keep RMB held throughout.
                mod._auto_block_active = false
                mod._sd_bump("block_native_retry")
                if not watch.sent_t then mod._sd_bump("block_native_no_input") end
                mod._sg_flight_event(string.format("AUTO BLOCK retry no native ACK after %.0fms action=%s cache_sent=%s",
                    age * 1000, tostring(ws.action_name), tostring(watch.sent_t ~= nil)))
            end
            if age >= CFG.BLOCK_ACK_FAIL_SEC then
                if not watch.failover then
                    watch.failover = true
                    mod._sd_bump("block_native_unconfirmed")
                    mod._sg_flight_event(string.format("AUTO BLOCK unconfirmed after %.0fms action=%s",
                        age * 1000, tostring(ws.action_name)))
                end
                -- Reconsider only on a new shared scan. A failed/no-candidate
                -- first sample must not consume the recovery opportunity.
                local scan=mod._last_scan_t
                if not emergency_preempts and not watch.fallback_dodge_requested and not mod._physical_rmb_held
                    and (not watch.fallback_sampled14615 or watch.fallback_scan14615~=scan) then
                    watch.fallback_sampled14615,watch.fallback_scan14615=true,scan
                    local time_policy=mod.smart_global_threat146
                    local rec=time_policy and time_policy.block_fallback_choice14615(
                        mod._threat_ranked,watch.rec,t,CFG.BLOCK_ACK_DODGE_TTI)
                    if rec and mod._sd_live_local_attack146(rec,t)
                        and _request_dodge(ctx,rec,CFG.BLOCK_ACK_DODGE_TTI) and mod._sd_dodge_receipt18 then
                        mod._sd_bump("block_native_dodge_fallback")
                        mod._sg_flight_event("AUTO BLOCK missing ACK: emergency native dodge requested, native confirmation pending")
                        watch.fallback_dodge_requested = true
                        watch.fallback_dodge_sequence18=mod._sd_dodge_receipt18.sequence
                        return true
                    end
                end
            end
        end
        if t >= (mod._block_hold_until or 0)
            and (not watch.fallback_dodge_requested or not mod._dodge_request) then
            _sd_cancel_watch146(t,watch.confirmed and 'guard-window-ended' or 'native-block-unconfirmed-expired')
        end
        return false
    end

    function _sd_hold_continuous_guard(t, ctx, ws)
        if not ws.melee or t >= (mod._block_hold_until or 0) then return end
        local watch=mod._sd_block_watch
        if not watch then return end
        local rec = mod._summary and mod._summary.melee
        local prediction=mod.smart_global_threat146
        local remaining=prediction and prediction.remaining146(rec,t)
        -- NEXT26: an older automatic guard cannot protect a newly observed
        -- native-unblockable contact. Use the existing request/path/native
        -- resource gates while keeping guard until movement is observed.
        -- This is one selected shared record, never a second scanner. Mere
        -- proximity, guessed timing, UI ownership and physical RMB cannot
        -- authorize this transition. Native buffs/parries can still block it.
        if remaining and remaining>0 and rec and rec.target_me==true
            and rec.committed==true and rec.intersects==true
            and rec.timing_confidence=='exact' and rec.action_known==true
            and rec.runtime_committed==true and rec.family=='melee'
            and mod._physical_rmb_held~=true and not mod._sg_ui_guard_active()
            and remaining<=_dodge_tti_limit(rec,ws) then
            local profile=_damage_profile_from_rec(rec)
            if type(profile)=='table' and profile.unblockable==true then
                local buff=ScriptUnit.has_extension(ctx.unit,'buff_system')
                local ok,blockable=pcall(Block.attack_is_blockable,profile,ctx.unit,ws.template,buff)
                if ok and blockable==false then
                    mod._sd_bump('critical_guard_considered26')
                    mod._sd_trace23('DEFENSE_CANDIDATE',rec,'DODGE','critical-native-unblockable-through-old-guard',
                        {critical_attack=true,block_ineffective=true,core_input='NOT_REQUESTED'})
                    local previous=mod._dodge_request
                    local accepted=_request_dodge(ctx,rec)
                    if accepted and not previous and mod._dodge_request then
                        mod._sd_bump('critical_guard_dodge_requested26')
                    end
                end
            end
        end
        if watch.failover or watch.fallback_dodge_requested or mod._physical_rmb_held==true then return end
        local owner=watch.identity141 and watch.identity141.unit
        rec=owner and mod._threat_cache and mod._threat_cache[owner]
        remaining=_remaining_defense_tti14617(rec,t)
        if not remaining or remaining<=0 or remaining>CFG.BLOCK_CHAIN_THREAT_TTI then return end
        local deadline=watch.refresh_deadline99
        if type(deadline)~='number' or t>=deadline then return end
        local requested=math.min(deadline,t+math.min(0.68,remaining+CFG.BLOCK_CHAIN_AFTER_HIT))
        local extends=requested>(mod._block_hold_until or 0)+0.02
        local impact=rec.timing_confidence=="exact" and t+remaining or nil
        if not extends and (not impact or impact==watch.impact_due_t) then return end
        if not same_attack141(watch.identity141,rec)
            or not mod._sd_live_local_attack146(rec,t)
            or not mod._sd_high_confidence_auto_block(ctx,ws,rec) then return end
        -- Refresh only the original attack's impact. A subsequent attack of
        -- the same enemy has to qualify for its own defensive decision.
        if impact then watch.impact_due_t=impact end
        if extends then
            mod._block_hold_until = requested
            mod._block_rearm_after = requested + math.max(CFG.BLOCK_REARM_GAP,_fixed_step()*0.75)
            _arm_input_veto(t,requested-t,rec,"block")
            mod._sd_bump("block_guard_extended")
            mod._sd_trace23('DEFENSE_PLAN_UPDATED',rec,'BLOCK','same-native-attack-impact-update')
        end
    end

    -- v4.5.38: conservative threat-confirmed END of guard. The original press/ACK,
    -- 0.40/0.54 s safety reservation, continuous block across hits and dodge fallback
    -- are deliberately unchanged. Only an ALREADY native-confirmed block can be
    -- released earlier than that reservation, and only after two new clear scans.
    -- Neither stale scan data nor a temporary missing enemy can authorize release.
    -- The current threat snapshot is not the same as a committed attack on
    -- the local player. Filter dead, off-target and OBSOLETE records before
    -- allowing an old guard to veto recovery. If an unknown local target is
    -- still freshly attacking, keep the conservative native guard.
    function mod._sd_live_local_attack146(rec, now)
        if type(rec)~='table' or rec.alive==false or rec.target_me==false
            or rec.committed~=true or rec.intersects~=true then return false end
        if rec.unit and HEALTH_ALIVE[rec.unit]==false then return false end
        if type(rec.last_seen_t)=='number' and type(now)=='number'
            and now>=rec.last_seen_t
            and now-rec.last_seen_t>math.max(0.25,tonumber(CFG.GUARD_RELEASE_SCAN_MAX_AGE) or 0.25) then
            return false
        end
        local policy=mod.smart_tactics141
        if policy and type(policy.current_threat146)=='function'
            and not policy.current_threat146(rec,now) then return false end
        return true
    end

    function _sd_guard_release_tick(t, ctx, ws)
        local watch = mod._sd_block_watch
        if not watch or watch.confirmed ~= true or watch.failover == true
            or watch.fallback_dodge_requested or not ws or not ws.melee
            or (watch.weapon and watch.weapon ~= ws.template_name)
            or t >= (mod._block_hold_until or 0) then return false end
        -- Never act on a player-held RMB or on a guard whose native action has vanished.
        local sampled_at=mod._physical_rmb_t
        if mod._physical_rmb_held~=false or type(sampled_at)~="number" or t<sampled_at
            or t-sampled_at>CFG.MELEE_COUNTER_BLOCK_INPUT_TTL then return false end
        if not _is_block_action_name(ws.action_name) then
            if not watch.native_stale_counted then
                watch.native_stale_counted = true
                mod._sd_bump("guard_release_native_stale")
            end
            watch.clear_scan_count = 0
            return false
        end
        if mod._sg_ui_guard_active() then return false end

        local scan_t = tonumber((mod.smart_api and mod.smart_api:threat_scan_time()))
        if not scan_t or scan_t <= (watch.armed_t or t)
            or scan_t>t or t - scan_t > CFG.GUARD_RELEASE_SCAN_MAX_AGE then return false end
        -- Evaluate only on a DIFFERENT actual enemy scan, not 20 identical render frames.
        if scan_t <= (watch.last_release_scan_t or -100) then return false end
        if scan_t - (watch.last_release_scan_t or -100) < CFG.GUARD_RELEASE_SCAN_GAP then return false end
        watch.last_release_scan_t = scan_t

        -- Every committed close melee/disable threat blocks the early-release path,
        -- even when the old (original) attacker has stopped swinging.
        local live = mod.smart_api and mod.smart_api:threats()
        if type(live)~='table' then watch.clear_scan_count=0;return false end
        for i = 1, #live do
            local rec = live[i]
            if mod._sd_live_local_attack146(rec,t) then
                local remaining=rec.family=="melee" and _remaining_defense_tti14617(rec,t)
                local close_melee=remaining and remaining>0 and remaining<=CFG.MELEE_MONITOR_TTI
                local hard = rec.hard_disabler == true or rec.family == "hound"
                    or rec.family == "trapper" or rec.family == "mutant"
                if close_melee or hard then
                    if (watch.clear_scan_count or 0) > 0 then mod._sd_bump("guard_release_threat_return") end
                    watch.clear_scan_count = 0
                    watch.last_threat_t = scan_t
                    return false
                end
            end
        end
        -- Enemy visibility is part of the proof. If the owner was skipped by the
        -- most recent scan (replication/position gap), retain the normal .37 hold.
        local original=watch.rec
        local owner_unit=watch.identity141 and watch.identity141.unit
        local owner=owner_unit and mod._threat_cache and mod._threat_cache[owner_unit] or original
        if owner and owner.unit and HEALTH_ALIVE[owner.unit]~=false then
            if type(owner.last_seen_t) ~= "number" or math.abs(owner.last_seen_t - scan_t) > 0.005 then
                if not watch.scan_lost_counted then
                    watch.scan_lost_counted = true
                    mod._sd_bump("guard_release_scan_lost")
                end
                watch.clear_scan_count = 0
                return false
            end
            if mod._sd_live_local_attack146(owner,t) then
                watch.clear_scan_count = 0
                watch.last_threat_t = scan_t
                return false
            end
        end

        watch.clear_scan_count = (watch.clear_scan_count or 0) + 1
        -- Offense-first native guard: permit one fresh clear scan ONLY when
        -- global threat snapshot independently confirms zero committed threats.
        -- All native ACK, impact, last-threat grace and minimum hold checks BELOW
        -- remain mandatory. Manual RMB is never released by this policy.
        local required_scans=CFG.GUARD_RELEASE_MIN_SCANS
        if mod.smart_api and mod.smart_api:guard_can_resume(
                t,watch.confirmed,mod._physical_rmb_held,scan_t) then
            required_scans=1
        end
        if watch.clear_scan_count < required_scans then return false end
        if scan_t - (watch.last_threat_t or watch.armed_t or scan_t)
            < CFG.GUARD_RELEASE_THREAT_CLEAR_GRACE then return false end
        local native_min = mod._melee49_policy.release_floor(mod._melee49_enabled(),_block_minimum_hold(ws))
        if t - (watch.confirmed_t or t) < native_min + CFG.GUARD_RELEASE_NATIVE_MARGIN then return false end
        -- Exact scratchpad sweep times are trustworthy enough to protect until the
        -- original impact + network margin. Heuristic TTI is NOT a real countdown;
        -- it must never be used to justify earlier release.
        local owner_controlled=mod._melee49_enabled() and owner and owner.unit
            and mod._melee49_controlled(owner.unit,owner.action)
        local owner_retired=owner and owner.unit and (HEALTH_ALIVE[owner.unit]==false
            or (owner.action_known==true and owner.intersects==false
                and (owner.target_me==false or (owner.committed==false
                    and reservation_changed139(watch.identity141,owner)))))
        if not owner_controlled and not owner_retired and watch.impact_due_t
            and t < watch.impact_due_t + CFG.GUARD_RELEASE_EXACT_IMPACT_GRACE then
            return false
        end

        local saved = math.max(0, (mod._block_hold_until or t) - t)
        if saved < _fixed_step() * 0.5 then return false end
        _sd_cancel_watch146(t,'native-guard-clear-scans')
        mod._sd_bump("guard_release_early")
        if mod._melee49_enabled() then mod._sd_bump("melee49_guard_release") end
        mod._sd_bump("guard_release_saved_ms", math.floor(saved * 1000 + 0.5))
        mod._sg_flight_event(string.format("AUTO BLOCK smart release native ACK saved=%.0fms clear_scans=%d",
            saved * 1000, watch.clear_scan_count))
        return true
    end

end

-- Original SmartMain pieces 477
parts[16] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function _manual_attack_would_break_defense(ctx, ws, rec, now, chain_key)
        if not _opt("protect_manual_attack", true) or not ws or not ws.melee or not rec then return false end
        if mod._sd_protected_ordinary_r7(ctx,rec) then return false end
        -- R18: the same no-HP, no-interrupt hit that skips the block must not veto the attack.
        if mod._sd_attack_through_no_hp_r18 and mod._sd_attack_through_no_hp_r18(ctx,rec) then return false end
        if rec.safety_veto_proven ~= true or not _blockability_proven(ctx, ws, rec) then return false end
        local left=_remaining_defense_tti14617(rec,now)
        if not left or left<=0 then return false end
        -- Do not freeze normal attacking just because a future exact hit exists. LMB is vetoed
        -- only in the same last-moment window in which SmartDefense is about to pulse RMB.
        local veto_window = _melee_engage_window(rec, { lead = _reaction_lead(rec) }, false)
        if left > veto_window then return false end
        local settings = _current_action_settings(ws)
        if not settings then return false end
        local actions = ws.template and ws.template.actions or {}
        local entry
        if chain_key then entry=_chain_entry(settings,chain_key)
        else entry=_chain_entry(settings,"start_attack") or _chain_entry(settings,"light_attack") end
        if not entry or not entry.action_name then
            -- If this LMB does not expose an attack transition from the live action, do not steal it.
            return false
        end
        local attack_settings = actions[entry.action_name]
        if not attack_settings then return false end
        local block_entry = _chain_entry_named(attack_settings, "block", "action_block")
        if not block_entry then
            return left <= _reaction_lead(rec) + 0.05
        end
        local chain_time = tonumber(block_entry.chain_time) or 0
        local scale = tonumber(ws.time_scale) or 1
        if scale <= 0 then scale = 1 end
        local block_after_attack = chain_time / scale
        return block_after_attack + _reaction_lead(rec) >= left
    end

    -- Public cooperation API used by SmartPet. It is intentionally read-only: callers ask whether
    -- a local-player-consuming skill can begin; SmartDefense never starts/cancels companion work
    -- by itself unless an already-committed emergency requires SmartPet to release the player.
    -- NEXT27: this helper consumes the existing threat records and requests
    -- only the existing Core-owned defensive transactions. Native settings
    -- are mandatory; an unavailable dependency retains the previous policy.
    local ok27, helper27 = pcall(mod.io_dofile, mod,
        "SmartDefense/scripts/mods/SmartDefense/SmartDefenseBursterWindow")
    if ok27 and type(helper27) == "table" and type(helper27.install) == "function" then
        local installed27, reason27 = helper27.install(shared)
        mod._sd_burster27_installed = installed27 == true
        mod._sd_burster27_install_reason = reason27
    else
        mod._sd_burster27_installed = false
        mod._sd_burster27_install_reason = "helper-import-unavailable"
    end
end

return parts
