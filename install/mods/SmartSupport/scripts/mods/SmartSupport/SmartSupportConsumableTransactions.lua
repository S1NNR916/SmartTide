-- Generated physical feature source; original execution order is in SmartCombatCore.
local parts = {}
-- Original SmartSupportV44Inner pieces 0,1,2,3,4,5
parts[1] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    -- Shared read-only Medicae availability probe. AutoUseHPStimm consumes the same
    -- positively-charged station rule as automatic Medical Crate deployment.
    mod._v44_active_medicae_near = active_medicae_near
    mod._v44_cfg = CFG
    mod._v44_stats = mod._v44_stats or {}
    mod._v44_recent_ability_uses = mod._v44_recent_ability_uses or {}

    function bump(key, n)
        n = n or 1
        mod._v44_stats[key] = (tonumber(mod._v44_stats[key]) or 0) + n
    end

end

-- Original SmartSupportV44Inner pieces 18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60
parts[9] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function action_handler_hook(self, id, action_objects, action_name, action_params, action_settings, used_input)
        local unit = local_unit()
        if not unit or not self or self._unit ~= unit then return end
        local tx = mod._v44_tx
        if mod.smart_learning then mod.smart_learning.melee_started(action_name) end
        local an = tostring(action_name or "")
        local ui = tostring(used_input or "")
        if tx and not tx.use_confirmed then
            if tx.kind == "crate" and an == "action_place_complete" then
                tx.use_confirmed = true
                tx.stage = "return"
                tx.stage_t = now()
                tx.return_not_before_t = tx.stage_t + 0.10
                tx.ping_pending_until = tx.stage_t + CFG.DEPLOY_PING_SCAN
                -- Frame-temporary Vector3 must not survive the frame: box it (L1219 crate fix).
                local pp = unit_pos(unit)
                tx.place_pos = pp and Vector3Box and Vector3Box(pp) or nil
                mod._v44_pending_ping = {
                    item_kind = tx.item_kind,
                    until_t = tx.ping_pending_until,
                    place_pos = tx.place_pos,
                    preexisting = tx.preexisting,
                }
                bump(tx.item_kind == "ammo" and "ammo_crate_deployed" or "med_crate_deployed")
                if mod.smart_learning then
                    mod.smart_learning.observe('SmartSupport',
                        { item = tx.item_kind, reason = tx.reason }, 'deploy_crate', 0.35,
                        'native_crate_placement')
                end
                mod:info("SmartSupport auto crate deployed: kind=%s reason=%s",
                    tostring(tx.item_kind), tostring(tx.reason or ""))
            elseif tx.kind == "stimm" and (an == "action_use_self" or an:find("use_self", 1, true) ~= nil) then
                confirm_stimm_tx(tx, "action")
            end
        end
        if ui == "combat_ability_pressed" then
            mod._v44_note_ability_use(mod._v44_last_ability_request_source or "accepted-action")
            mod._v44_last_ability_request_source = nil
        end
    end

    -- R8 audit (live log 2026-12-17): CLASS.ActionHandler did not exist yet
    -- when this part ran, so this observer was never registered (no crate /
    -- stimm action confirmation). Register by class name so DMF delays it
    -- until the class exists, through the Core multiplexer: SmartAbilities
    -- hooks the same function under this DMF identity.
    if type(mod._smart_hook_mux146) == "function" then
        mod._smart_hook_mux146("hook_safe", "ActionHandler", "start_action", "support_consumables", action_handler_hook)
    else
        mod:hook_safe("ActionHandler", "start_action", action_handler_hook)
    end
    local evidence = mod.smart_damage44
    if evidence and evidence.subscribe then
        -- R9 audit: subscribe under this module's own bus owner. The bus keeps
        -- one callback per owner and topic, so a SmartDefense subscription
        -- would otherwise silently replace this defense-learning feed.
        evidence:subscribe("SmartSupport", function(report)
            if not report.owner or report.victim ~= report.owner or not report.attacker then return end
            local result = tostring(report.result or "")
            learn_attack_result(report.attacker, result)
            if type(mod._defense_learning_observe_result) == "function" then
                mod._defense_learning_observe_result(report.attacker, result)
            end
        end)
    end

    function external_busy()
        if mod._med_tx or mod._sa_tx then return true end
        local ok, al = pcall(get_mod, "AutoLoot")
        if ok and al and al.smart_action_busy then
            local ok_b, busy = pcall(al.smart_action_busy)
            if ok_b and busy then return true end
        end
        local ok_s, smartpet = pcall(get_mod, "SmartPetCommander")
        if ok_s and smartpet and smartpet.smartdefense_skill_state then
            local ok_b, busy = pcall(smartpet.smartdefense_skill_state)
            if ok_b and busy then return true end
        end
        return false
    end

    local function preparing_disabler(t)
        local threat=mod._summary and mod._summary.windup
        local policy=mod.smart_survival14608
        return policy and policy.preparation and policy.preparation(threat,t)
    end
    -- Optional medical/consumable starts must not steal a scarce safe window
    -- while replicated ranged attacks are actually targeting the local player.
    -- No new input owner and no interruption of an already native-started item.
    local function ranged_team_emergency14613(t,toughness)
        if type(toughness)~='number' or toughness>=0.62 then return false end
        local ok,core=pcall(function() return get_mod('SmartCombatCore') end)
        if not ok or not core or core._active~=true then return false end
        local scan=tonumber(core._last_scan_t)
        if not scan or type(t)~='number' or t<scan or t-scan>0.25 then return false end
        local pressure=core._summary and core._summary.ranged_pressure14613
        return pressure and (pressure.local_attack_leaves>=2
            or pressure.local_sniper_aiming>=1) or false
    end
    function hard_safe_start(t, unit)
        if preparing_disabler(t) then return false,"disabler-windup" end
        if external_busy() then return false, "external-busy" end
        if doctrine_active(unit) then return false, "doctrine-active" end
        local s = mod._auto_med_snapshot and mod._auto_med_snapshot(t, { unit = unit, player = local_player() }) or nil
        if not s then return false, "no-snapshot" end
        if ranged_team_emergency14613(t,s.toughness) then return false,'ranged-local-emergency14613' end
        if not mod._auto_med_safe_window then return false, "no-safety-api" end
        local safe, why = mod._auto_med_safe_window(t, s, false, false,
            { unit = unit, player = local_player(), archetype = nil })
        if not safe then return false, why end
        local summary = mod.summary and mod.summary() or nil
        local immediate = summary and summary.immediate
        if immediate and immediate.tti and immediate.tti <= 3.0 then return false, "threat-near" end
        return true
    end

    function rare_stimm_safe_start(t, unit)
        if preparing_disabler(t) then return false,"disabler-windup" end
        if external_busy() then return false, "external-busy" end
        if doctrine_active(unit) then return false, "doctrine-active" end
        local s = mod._auto_med_snapshot and mod._auto_med_snapshot(t, { unit = unit, player = local_player() }) or nil
        if not s then return false, "no-snapshot" end
        if ranged_team_emergency14613(t,s.toughness) then return false,'ranged-local-emergency14613' end
        if s.state_name ~= "walking" and s.state_name ~= "sprinting" then return false, "state:" .. tostring(s.state_name) end
        if s.wielded_slot ~= "slot_primary" and s.wielded_slot ~= "slot_secondary" then return false, "not-on-weapon" end
        if s.reloading then return false, "reloading" end

        local input_manager = Managers.input
        if input_manager and input_manager.cursor_active and input_manager:cursor_active() then return false, "cursor" end
        if mod._pending_push or mod._auto_block_required or mod._auto_block_active or mod._parry_request
            or mod._dodge_request or mod._slide_request or mod._voltaic_request or mod._doctrine_request
            or mod._auto_push_request or mod._ranged_push_request then
            return false, "defense-owned"
        end
        if t - (mod._med_last_action_input_t or -100) < CFG.RARE_STIMM_INPUT_QUIET then return false, "active-player-input" end
        if t - (mod._med_last_damage_t or -100) < CFG.RARE_STIMM_DAMAGE_GRACE then return false, "recent-damage" end

        local summary = mod.summary and mod.summary() or nil
        local immediate = summary and summary.immediate
        if immediate and (not immediate.tti or immediate.tti <= CFG.RARE_STIMM_ABORT_TTI) then
            return false, "threat-near"
        end
        local ppos = unit_pos(unit)
        for enemy, rec in pairs(mod._threat_cache or {}) do
            if ppos and enemy and ALIVE[enemy] and rec and rec.distance and rec.distance <= CFG.RARE_STIMM_CLEAR_RADIUS then
                return false, "enemy-near"
            end
        end
        return true
    end

    function update_doctrine_reload_window(t, unit)
        local active = doctrine_active(unit)
        if active then
            mod._v44_doctrine_was_active = true
            mod._v44_doctrine_inactive_since = nil
            mod._v44_doctrine_reload_pending = false
            return
        end
        if mod._v44_doctrine_was_active then
            mod._v44_doctrine_inactive_since = mod._v44_doctrine_inactive_since or t
            if t - mod._v44_doctrine_inactive_since >= CFG.DOCTRINE_END_CONFIRM then
                mod._v44_doctrine_was_active = false
                mod._v44_doctrine_inactive_since = nil
                mod._v44_doctrine_reload_pending = true
                mod._v44_doctrine_reload_until = t + CFG.DOCTRINE_RELOAD_WINDOW
                bump("doctrine_reload_armed")
            end
        end
    end

    function doctrine_reload_can_emit(t, unit)
        if not mod._v44_doctrine_reload_pending then return false, "not-pending" end
        if t > (mod._v44_doctrine_reload_until or 0) then
            mod._v44_doctrine_reload_pending = false
            bump("doctrine_reload_expired")
            return false, "expired"
        end
        if mod._v44_tx or mod._med_tx or external_busy() then return false, "busy" end
        local ws = current_weapon_state(unit)
        if not ws or not ws.ranged or ws.slot ~= "slot_secondary" then
            -- Do not force-switch back to ranged.  A manual weapon change after Doctrine ends
            -- is authoritative; keep the pending window alive only in case the player naturally
            -- returns to secondary while the 5 s bonus still exists.
            return false, "not-secondary"
        end
        if ws.reloading or tostring(ws.action_name or ""):find("reload", 1, true) ~= nil then
            mod._v44_doctrine_reload_pending = false
            bump("doctrine_reload_native")
            return false, "already-reloading"
        end
        if (tonumber(ws.max_clip) or 0) <= 0 or (tonumber(ws.reserve) or 0) <= 0
            or (tonumber(ws.clip) or 0) >= (tonumber(ws.max_clip) or 0) then
            mod._v44_doctrine_reload_pending = false
            bump("doctrine_reload_not_needed")
            return false, "not-needed"
        end
        local frac = (tonumber(ws.clip) or 0) / math.max(1, tonumber(ws.max_clip) or 1)
        if frac > CFG.DOCTRINE_RELOAD_MAX_CLIP_FRAC then
            mod._v44_doctrine_reload_pending = false
            bump("doctrine_reload_not_needed")
            return false, "clip-high"
        end
        -- Reload is interruptible and already protected by Reload Sprint Guard, so use the
        -- shorter rare-stimm safety window rather than the crate/Medicae transaction gate.
        -- This keeps the 5 s post-Doctrines bonus usable without reloading into immediate melee.
        local safe, why = rare_stimm_safe_start(t, unit)
        if not safe then return false, why end
        return true, ws
    end

    function existing_deployables(kind)
        local set = setmetatable({}, { __mode = "k" })
        local map = interactee_map()
        if not map then return set end
        local want = kind == "ammo" and "ammo_cache_deployable" or "medical_crate_deployable"
        for u in pairs(map) do
            if u and ALIVE[u] and ((kind=="medical" and native_medical_crate(u))
                or (kind=="ammo" and Unit.has_data(u,"pickup_type")
                    and Unit.get_data(u,"pickup_type")==want)) then set[u]=true end
        end
        return set
    end

    function begin_tx(t, kind, item_kind, reason)
        local unit = local_unit()
        local inv = inventory(unit)
        if not unit or not inv then return false end
        local return_slot = inv.wielded_slot
        if return_slot ~= "slot_primary" and return_slot ~= "slot_secondary" then return false end
        local pre_small_kind, pre_small_value = small_item_kind(inv)
        mod._v44_tx = {
            kind = kind, item_kind = item_kind, reason = tostring(reason or ""),
            started_t = t, stage_t = t, stage = "wield", return_slot = return_slot,
            use_pulsed = false, use_confirmed = false,
            pre_small_kind = kind == "stimm" and pre_small_kind or nil,
            pre_small_value = kind == "stimm" and pre_small_value or nil,
            preexisting = kind == "crate" and existing_deployables(item_kind) or nil,
        }
        bump(kind == "crate" and (item_kind .. "_crate_considered") or ("stimm_considered_" .. item_kind))
        return true
    end

    function try_begin_crate(t, unit)
        if mod._smart_setting_get("smart_auto_deploy_crates") == false then return false end
        local inv = inventory(unit)
        local kind = large_item_kind(inv)
        if not kind then return false end
        local safe = hard_safe_start(t, unit)
        if not safe then bump(kind .. "_crate_reject_unsafe"); return false end
        if kind == "ammo" then
            local c = team_ammo_context(unit)
            if not c then return false end
            if c.nearby_other < 1 then
                bump("ammo_crate_reject_team_distance")
                return false
            end
            if (c.nearby_good_other or 0) < 1 and c.nearby_other < 2 then
                bump("ammo_crate_reject_team_spacing")
                return false
            end
            local last_mag = c.own.max_clip > 0 and c.own.current <= c.own.max_clip
            local team_need = c.own.missing >= CFG.AMMO_DEPLOY_TEAM_SELF
                and c.high_deficit >= CFG.AMMO_DEPLOY_TEAM_HIGH_COUNT
                and c.average >= CFG.AMMO_DEPLOY_TEAM_AVG
            local teammate_last_mag = c.own.missing >= CFG.AMMO_DEPLOY_TEAM_SELF
                and c.critical_other >= 1 and c.average >= 0.30
            if not last_mag and not team_need and not teammate_last_mag then
                bump("ammo_crate_reject_deficit")
                return false
            end
            local mission=finale82:current(t)
            local pressure=mission or 1
            local radius=last_mag and CFG.AMMO_ALT_EMERGENCY_RADIUS or CFG.AMMO_ALT_RADIUS
            if t - (mod._v82_last_ammo_probe_t or -100) < CFG.AMMO_ALT_SCAN_INTERVAL then
                return false
            end
            mod._v82_last_ammo_probe_t=t
            local alt=nearby_ammo_alternatives(unit,radius,t)
            if alt.pending>0 and not mod._v82_ammo_pending_since then
                mod._v82_ammo_pending_since=t
            end
            if alt.pending>0 and t-(mod._v82_ammo_pending_since or t)<0.50 then
                bump("ammo_crate_wait_path")
                return false
            end
            mod._v82_ammo_pending_since=nil
            local enough,estimate=loose_ammo_blocks_deploy(alt,c,pressure)
            if enough then
                bump("ammo_crate_reject_sufficient_pickups")
                if alt.crate then bump("ammo_crate_reject_existing_crate") end
                return false
            end
            local reason=string.format("82 ammo=%s own=%.0f%% avg=%.0f%% team=%d other_low=%d path=%dm L=%d S=%d remaining_critical=%d finale=%s/%s",
                last_mag and "last-mag" or (teammate_last_mag and "team-last-mag" or "team-need"),
                c.own.missing*100,c.average*100,c.nearby_other,c.critical_other,radius,
                alt.large,alt.small,estimate and estimate.critical or -1,
                mission and mission.name or "unknown",mission and mission.phase or "unknown")
            return begin_tx(t,"crate","ammo",reason)
        end
        if kind == "medical" then
            local c=team_health_context(unit)
            if not c then return false end
            local mission=finale82:current(t)
            local long_final=mission and mission.long_finale==true
            local in_final=mission and mission.phase=="final"
            local own_critical=c.own.hp_fraction<=0.25 and c.own.healable_missing>0
            local urgent=own_critical or c.critical>=2
            local normal=c.own.healable_missing_fraction>=CFG.MED_DEPLOY_SELF
            local team_override=c.nearby_other>=1 and c.nearby_good_other>=1
                and (c.average_healable_missing>=CFG.MED_DEPLOY_TEAM_AVG
                    or c.critical>=CFG.MED_DEPLOY_TEAM_CRITICAL_COUNT)
            -- Two severely injured teammates may need a crate while its owner is at full HP.
            local rescue_team=c.critical>=2 and c.nearby_good_other>=1
            local finale_preparation=in_final and long_final and c.nearby_good_other>=1
                and c.average_healable_missing>=CFG.MED_FINAL_PREP_AVG
            local improved_corruption=c.improved and c.nearby_good_other>=1
                and c.average_corruption>=0.25 and not c.hive_field_active
            if not normal and not team_override and not rescue_team
                and not finale_preparation and not improved_corruption then
                bump("med_crate_reject_deficit")
                return false
            end
            if long_final and mission and mission.objective_verified==true and mission.verified==true
                and mission.phase=="approach" and not urgent
                and c.own.hp_fraction>CFG.MED_DEPLOY_TEAM_CRITICAL_HP
                and c.average_healable_missing<0.60 then
                bump("med_crate_preserved_for_finale")
                return false
            end
            -- An available healing syringe is a real alternative, but one syringe
            -- never vetoes treatment for multiple seriously wounded teammates.
            if not urgent and not in_final and c.healable_players>0
                and c.stimms_covering>=c.healable_players
                and c.average_healable_missing<0.50 then
                bump("med_crate_reject_personal_stimms")
                return false
            end
            local medicae=active_medicae_near(unit)
            local med_crate=available_med_crate_near(unit,t)
            if medicae==true then bump("med_crate_reject_medicae");return false end
            if med_crate==true then bump("med_crate_reject_existing_crate");return false end
            -- Wait briefly for pending native path checks, not indefinitely: preserving
            -- a life-saving crate is ideal, but lack of nav data must not strand a team.
            if medicae==nil or med_crate==nil then
                if not mod._v82_med_pending_since then mod._v82_med_pending_since=t end
                if t-mod._v82_med_pending_since < 1.0 then
                    bump("med_crate_wait_accessibility")
                    return false
                end
            else
                mod._v82_med_pending_since=nil
            end
            local reason=string.format("82 medical own=%.0f%% team=%.0f%% critical=%d corruption=%.0f%% improved=%s final=%s/%s",
                c.own.healable_missing_fraction*100,c.average_healable_missing*100,
                c.critical,c.average_corruption*100,tostring(c.improved),
                mission and mission.name or "unknown",mission and mission.phase or "unknown")
            return begin_tx(t,"crate","medical",reason)
        end
        return false
    end

    function note_stimm_reject(t, kind, reason)
        local key = tostring(kind or "unknown") .. ":" .. tostring(reason or "unknown")
        mod._v44_stimm_reject_last = mod._v44_stimm_reject_last or {}
        local last = tonumber(mod._v44_stimm_reject_last[key]) or -100
        if t - last >= 1.0 then
            mod._v44_stimm_reject_last[key] = t
            bump("stimm_reject_" .. tostring(kind or "unknown") .. "_" .. tostring(reason or "unknown"))
        end
        return nil
    end

    function rare_stimm_decision(t, unit)
        if mod._smart_setting_get("smart_rare_stimms") == false then return nil end
        if t - (mod._v44_last_rare_stimm_t or -100) < CFG.RARE_STIMM_COOLDOWN then return nil end
        local inv = inventory(unit)
        local kind = small_item_kind(inv)
        if kind ~= "combat" and kind ~= "celerity" and kind ~= "concentration" then return nil end
        if doctrine_active(unit) then return note_stimm_reject(t, kind, "doctrine_active") end
        if t - (mod._v44_last_offense_t or -100) > CFG.OFFENSE_RECENT then
            return note_stimm_reject(t, kind, "no_recent_offense")
        end
        local safe, unsafe_reason = rare_stimm_safe_start(t, unit)
        if not safe then
            bump("stimm_reject_unsafe")
            return note_stimm_reject(t, kind, "unsafe")
        end

        local sev = combat_severity(mod, unit)
        local ws = current_weapon_state(unit)
        local boss_worth = sev.boss > 0 and boss_has_value(unit)
        if kind == "combat" then
            if sev.score < CFG.COMBAT_STIMM_SEVERITY then return note_stimm_reject(t, kind, "severity") end
            -- Power/Combat Stimm: boss presence is not enough. Require the boss to be in the
            -- player's current firing cone AND genuine offensive input in the last 650 ms.
            -- A truly dense elite/special fight remains independently valid even if the boss
            -- is off-screen, so this does not waste a stimm opportunity during real mass pressure.
            local mass_worth = (sev.elite + sev.special + sev.heavy) >= 4
                and (sev.horde >= 8 or sev.melee_close >= 3 or (sev.elite + sev.special) >= 5)
            local boss_burn = boss_worth
                and t - (mod._v44_last_offense_t or -100) <= CFG.COMBAT_STIMM_BOSS_OFFENSE_RECENT
                and boss_in_active_burn_window(unit)
            if not boss_burn and not mass_worth then
                if boss_worth then return note_stimm_reject(t, kind, "boss_not_engaged") end
                return note_stimm_reject(t, kind, "fight_value")
            end
            return kind, boss_burn and "boss-burn-engaged" or ("mass-severity=" .. string.format("%.1f", sev.score))
        elseif kind == "celerity" then
            if sev.score < CFG.CELERITY_STIMM_SEVERITY or not ws then return note_stimm_reject(t, kind, "severity") end
            local melee_bottleneck = ws.melee and (sev.melee_close >= 3 or (sev.horde >= 12 and sev.elite + sev.special >= 1))
            local ranged_bottleneck = ws.ranged and ws.max_clip > 0 and ws.reserve > 0
                and ws.clip / ws.max_clip <= 0.40 and not ws.reloading
                and (boss_worth or sev.elite + sev.special >= 2 or sev.horde >= 12)
            if not boss_worth and not melee_bottleneck and not ranged_bottleneck then
                return note_stimm_reject(t, kind, "fight_value")
            end
            if boss_worth then return kind, "boss-tempo" end
            return kind, melee_bottleneck and "melee-tempo" or "ranged-reload-tempo"
        elseif kind == "concentration" then
            if sev.score < CFG.CONCENTRATION_STIMM_SEVERITY then return note_stimm_reject(t, kind, "severity") end
            local ab = ability_state(unit)
            if not ab then return note_stimm_reject(t, kind, "no_ability") end
            local valuable, why = ability_usage_value(t, ab)
            if valuable then return kind, why end

            -- Bootstrap path: do not require several historical ability uses before the FIRST
            -- useful Concentration Stimm.  A valuable live fight plus a materially depleted
            -- charge/cooldown is sufficient; subsequent missions still benefit from learned use.
            local fight_worth = boss_worth or ((sev.elite + sev.special + sev.heavy) >= 4 and sev.score >= 8.0)
            if not fight_worth then return note_stimm_reject(t, kind, "fight_value") end
            if ab.max_charges and ab.max_charges > 1 then
                local frac = ab.max_charges > 0 and ab.charges / ab.max_charges or 1
                if ab.charges < ab.max_charges and frac <= 0.67 then return kind, "charge-recovery" end
            elseif (ab.remaining or 0) >= 8.0 then
                return kind, "cooldown-recovery"
            end
            return note_stimm_reject(t, kind, "ability_not_depleted")
        end
        return nil
    end

    function try_begin_rare_stimm(t, unit)
        local kind, reason = rare_stimm_decision(t, unit)
        if not kind then return false end
        return begin_tx(t, "stimm", kind, reason)
    end

    function cancel_tx(reason, retry_delay)
        local tx = mod._v44_tx
        if not tx then return end
        bump("transaction_cancelled")
        mod:info("SmartSupport transaction cancelled: %s (%s/%s)", tostring(reason), tostring(tx.kind), tostring(tx.item_kind))
        mod._v44_tx = nil
        -- A cancelled automatic consumable must not fight the player. Manual intent gets the
        -- longest backoff; placement/confirmation failures use the normal conservative retry.
        local delay = tonumber(retry_delay)
        if not delay then
            local r = tostring(reason or "")
            if r:find("manual:", 1, true) == 1 then delay = 10.0
            elseif r == "new-threat" then delay = 1.25
            else delay = CFG.CONSUMABLE_RETRY end
        end
        mod._v44_next_attempt_t = now() + math.max(0.45, delay)
    end

    function scan_new_deployable(tx)
        local deadline = tx and (tx.ping_pending_until or tx.until_t) or nil
        if not tx or not deadline or now() > deadline then return false end
        local map = interactee_map()
        if not map then return false end
        local want = tx.item_kind == "ammo" and "ammo_cache_deployable" or "medical_crate_deployable"
        local best, best_d = nil, math.huge
        for u in pairs(map) do
            if u and ALIVE[u] and not (tx.preexisting and tx.preexisting[u])
                and ((tx.item_kind=="medical" and native_medical_crate(u))
                    or (tx.item_kind=="ammo" and Unit.has_data(u,"pickup_type")
                        and Unit.get_data(u,"pickup_type")==want)) then
                local box, up = tx.place_pos, unit_pos(u)
                local pp = box and box.unbox and box:unbox() or nil
                local d = pp and up and Vector3.distance(pp, up) or math.huge
                if d <= CFG.DEPLOY_PING_RADIUS and d < best_d then best, best_d = u, d end
            end
        end
        if best then
            if tx.item_kind == "ammo" and not tx.self_refill_handoff then
                local al = get_mod("AutoLoot")
                if al and al.prioritize_deployed_ammo then
                    local ok, accepted = pcall(al.prioritize_deployed_ammo, best, 7.0)
                    if ok and accepted == true then
                        tx.self_refill_handoff = true
                        bump("ammo_self_refill_handoff")
                    end
                end
            end
            if smart_tag(best) then
                tx.ping_pending_until = nil
                bump("crate_pinged")
                return true
            end
        end
        return false
    end

    function mod._v44_transaction_active()
        return mod._v44_tx ~= nil
    end

    function note_raw_sprint_input(action_name, raw_value, t)
        if action_name ~= "sprint" and action_name ~= "sprinting" then return end
        mod._v44_reload_sprint_raw = mod._v44_reload_sprint_raw or {}
        local state = mod._v44_reload_sprint_raw[action_name] or {}
        -- Holding Shift across R keeps the full-magazine protection. A new
        -- physical edge inside this reload explicitly chooses movement.
        if mod._v44_reload_guard_active and raw_value==true and state.value==false
            and state.t and t>=state.t and t-state.t<=CFG.RELOAD_SPRINT_RAW_FRESH then
            mod._sprint_takeover17=true
            mod._v44_reload_manual_interrupt=true
            clear_sprint_resume()
        end
        state.value = raw_value == true
        state.t = t or now()
        mod._v44_reload_sprint_raw[action_name] = state
    end

    function raw_sprint_is_held(t)
        local states = mod._v44_reload_sprint_raw
        if type(states) ~= "table" then return false end
        for _, name in ipairs({ "sprint", "sprinting" }) do
            local state = states[name]
            if state and state.value == true and state.t and t>=state.t and t - (tonumber(state.t) or -100) <= CFG.RELOAD_SPRINT_RAW_FRESH then
                return true
            end
        end
        return false
    end

    function clear_sprint_resume()
        mod._v44_reload_sprint_resume_pending = false
        mod._v44_reload_sprint_resume_until = 0
        mod._v44_reload_sprint_get_emitted = false
    end

    function arm_sprint_resume(t)
        if raw_sprint_is_held(t) then
            mod._v44_reload_sprint_resume_pending = true
            mod._v44_reload_sprint_resume_until = t + CFG.RELOAD_SPRINT_RESUME_WINDOW
            mod._v44_reload_sprint_get_emitted = false
            bump("reload_guard_sprint_resume_armed")
        else
            clear_sprint_resume()
        end
    end

    function mark_sprint_blocked(t)
        local last = tonumber(mod._v44_reload_sprint_blocked_t) or -100
        if t - last > 0.050 then
            bump("reload_guard_sprint_blocked")
            mod._v44_reload_sprint_blocked_t = t
            mod._v44_reload_guard_sprint_was_blocked = true
        end
    end

    function reload_action_active(ws)
        if not ws or not ws.ranged then return false end
        local kind=reload_action_kind(ws)
        return kind=="reload_state" or kind=="reload_shotgun"
    end

    function reload_action_kind(ws)
        if not ws or not ws.template or not ws.action_name then return nil end
        local actions = ws.template.actions or {}
        local settings = actions[ws.action_name]
        return settings and settings.kind or nil
    end

    function reload_guard_is_incremental(ws)
        return reload_action_kind(ws) == "reload_shotgun"
    end

    function reload_guard_blocks_sprint(t)
        if not mod._v44_reload_guard_active or mod._sprint_takeover17 then return false end
        -- Unknown start-intent stays protected only until the real action reveals its kind.
        -- Confirmed shell-by-shell reloads never get the hard sprint veto: sprint may cancel
        -- the current shell animation, but already inserted shells are retained.
        if mod._v44_reload_guard_incremental == true then return false end
        return true
    end

    function reload_ammo_can_progress(ws)
        return ws and ws.ranged and (tonumber(ws.max_clip) or 0) > 0
            and (tonumber(ws.clip) or 0) < (tonumber(ws.max_clip) or 0)
            and (tonumber(ws.reserve) or 0) > 0
    end

    function reload_guard_trace(kind, ws, reason)
        -- HOTFIX105: START/END are routine reload events (hundreds per mission).
        -- Detailed lines are explicitly opt-in; the mission-end decision summary
        -- still contains reload_guard_* counters and remains enabled by default.
        -- Never change the actual reload/sprint guard state machine here.
        if mod._smart_setting_get("decision_recorder") == false then return end
        if mod._smart_setting_get("debug") ~= true then return end
        mod:info("RELOAD_GUARD %s reason=%s action=%s reload_state=%s clip=%s/%s reserve=%s",
            tostring(kind), tostring(reason or "-"), tostring(ws and ws.action_name or "nil"),
            tostring(ws and ws.component and ws.component.reload_state or "nil"),
            tostring(ws and ws.clip or "nil"), tostring(ws and ws.max_clip or "nil"),
            tostring(ws and ws.reserve or "nil"))
    end

    function clear_reload_guard_state()
        mod._sprint_takeover17=nil
        mod._v44_reload_guard_active = false
        mod._v44_reload_guard_slot = nil
        mod._v44_reload_manual_interrupt = false
        mod._v44_reload_last_seen_t = -100
        mod._v44_reload_guard_incremental = nil
        mod._v44_reload_guard_sprint_was_blocked = false
    end

    function finish_reload_guard(t, ws, reason, natural_end)
        if not mod._v44_reload_guard_active then return end

        if reason == "completed" then
            bump("reload_guard_completed")
        elseif reason == "manual" then
            bump("reload_guard_manual_interrupt")
        else
            bump("reload_guard_native_end")
        end

        local manual_sprint17=mod._sprint_takeover17
        local sprint_was_blocked = mod._v44_reload_guard_sprint_was_blocked == true
        reload_guard_trace("END", ws, reason)
        clear_reload_guard_state()
        mod._v44_reload_intent_until = 0

        if natural_end and sprint_was_blocked and not manual_sprint17 then
            arm_sprint_resume(t)
        else
            clear_sprint_resume()
        end
    end

    function start_reload_guard(t, ws, reason)
        if not ws or not ws.ranged then return false end
        if not mod._v44_reload_guard_active then
            bump("reloads_protected")
            mod._v44_reload_manual_interrupt = false
            reload_guard_trace("START", ws, reason)
        end
        mod._v44_reload_guard_active = true
        mod._v44_reload_guard_slot = ws.slot
        mod._v44_reload_guard_incremental = reload_action_active(ws) and reload_guard_is_incremental(ws) or nil
        mod._v44_reload_last_seen_t = t
        mod._v44_reload_intent_until = 0
        return true
    end

    -- V4.4.16 state machine. `reload_state` is useful as telemetry but is NOT allowed to
    -- keep the sprint veto alive indefinitely. The live weapon action is authoritative.
    -- A short intent window closes the R+SHIFT same-frame race, and a 180 ms action grace
    -- bridges multi-stage/shell reload transitions. After that the guard self-releases.
    function sync_reload_guard(t, ws)
        if mod._smart_setting_get("reload_sprint_guard") == false or not ws then
            if mod._v44_reload_guard_active then
                reload_guard_trace("END", ws, "disabled-or-no-weapon")
            end
            clear_reload_guard_state()
            clear_sprint_resume()
            return false
        end

        local action_reload = reload_action_active(ws)
        local intent_live = t <= (tonumber(mod._v44_reload_intent_until) or 0)
        local same_slot = mod._v44_reload_guard_active and ws.ranged and ws.slot == mod._v44_reload_guard_slot

        if mod._v44_reload_guard_active then
            if not same_slot then
                finish_reload_guard(t, ws, "weapon-change", false)
                return false
            end

            if mod._v44_reload_manual_interrupt == true then
                finish_reload_guard(t, ws, "manual", false)
                return false
            end

            if action_reload then
                mod._v44_reload_last_seen_t = t
                mod._v44_reload_guard_incremental = reload_guard_is_incremental(ws)
                return true
            end

            -- Keep the veto only for a tiny transition gap. This is the critical V4.4.16
            -- fail-safe: a stale component.reload_state can no longer make sprint permanently false.
            if t - (tonumber(mod._v44_reload_last_seen_t) or -100) <= CFG.RELOAD_GUARD_ACTION_GRACE then
                return true
            end

            local ammo_complete = ws.max_clip <= 0 or ws.clip >= ws.max_clip or ws.reserve <= 0
            finish_reload_guard(t, ws, ammo_complete and "completed" or "action-end", true)
            return false
        end

        -- Normal activation uses the real reload action. The short reload-intent edge is only
        -- a start-of-action bridge; it expires before it could affect ordinary sprinting.
        if reload_ammo_can_progress(ws) and (action_reload or intent_live) then
            return start_reload_guard(t, ws, action_reload and "reload-action" or "reload-intent")
        end

        return false
    end

    function ensure_reload_guard_active(t)
        local unit = local_unit()
        local ws = unit and current_weapon_state(unit) or nil
        return sync_reload_guard(t, ws)
    end

    -- `raw_value` is the unmodified InputService value captured by SmartDefense.lua before
    -- this guard vetoes sprint. Raw sprint/sprinting are still observed so held-SHIFT intent can
    -- be restored after a NATURAL reload end, while a new manual press can interrupt.
    function mod._v44_input_get(action_name, raw_value)
        local t = now()
        local is_sprint_input = action_name == "sprint" or action_name == "sprinting" or action_name == "sprint_pressed"

        if action_name == "sprint" or action_name == "sprinting" then
            note_raw_sprint_input(action_name, raw_value, t)
        elseif action_name=="sprint_pressed" and raw_value==true and mod._v44_reload_guard_active then
            mod._v44_reload_manual_interrupt=true
            mod._sprint_takeover17=true
            clear_sprint_resume()
        elseif action_name == "weapon_reload_pressed" and raw_value == true then
            mod._v44_reload_intent_until = t + CFG.RELOAD_GUARD_INTENT_WINDOW
        end

        if is_sprint_input and ensure_reload_guard_active(t) and reload_guard_blocks_sprint(t) then
            if raw_value == true then mark_sprint_blocked(t) end
            return false
        end

        if mod._v44_reload_sprint_resume_pending then
            if t > (mod._v44_reload_sprint_resume_until or 0) or not raw_sprint_is_held(t) then
                clear_sprint_resume()
            elseif action_name == "sprint_pressed" and not mod._v44_reload_sprint_get_emitted then
                -- Re-create exactly one press edge after reload; continuous state is native again
                -- because the reload latch has already been released.
                mod._v44_reload_sprint_get_emitted = true
                return true
            end
        end
        return nil
    end

    manual_cancel_inputs = {
        "wield_1", "wield_2", "quick_wield", "wield_scroll_up", "wield_scroll_down",
        "action_one_pressed", "action_two_pressed", "weapon_reload_pressed", "combat_ability_pressed",
        "grenade_ability_pressed", "pocketable_ability_pressed", "interact", "dodge",
    }
    suppress_inputs = {
        "action_one_pressed", "action_one_hold", "action_one_release", "action_one_released",
        "action_two_pressed", "action_two_hold", "action_two_release", "action_two_released",
        "weapon_extra_pressed", "weapon_extra_hold", "weapon_reload_pressed",
        "combat_ability_pressed", "grenade_ability_pressed", "pocketable_ability_pressed",
        "interact", "interact_pressed", "interact_hold", "wield_3", "wield_4", "wield_5",
    }

    function cache_get(cache, lookup, name, index)
        local idx = lookup and lookup[name]; local slot = idx and cache and cache[idx]
        return slot and slot[index]
    end
    function cache_set(cache, lookup, name, index, value)
        local idx = lookup and lookup[name]; local slot = idx and cache and cache[idx]
        if slot then slot[index] = value; return true end
        return false
    end

    function mod._v44_parse_input(cache, lookup, index, t)
        -- Observe genuine offensive activity for rare-stimm value. The transaction code below
        -- runs before synthetic action_one insertion, so our own injection cannot self-prime it.
        if cache_get(cache, lookup, "action_one_pressed", index) or cache_get(cache, lookup, "action_one_hold", index) then
            mod._v44_last_offense_t = t
        end

        if cache_get(cache, lookup, "weapon_reload_pressed", index) == true then
            mod._v44_reload_intent_until = math.max(tonumber(mod._v44_reload_intent_until) or 0, t + CFG.RELOAD_GUARD_INTENT_WINDOW)
        end

        local reload19=mod.smart_api and mod.smart_api:reload_protection19(nil,cache,lookup,index)
        local reload_guard_now = ensure_reload_guard_active(t)
        if reload_guard_now and cache_get(cache,lookup,"sprint_pressed",index)==true then
            mod._v44_reload_manual_interrupt=true
            mod._sprint_takeover17=true
            clear_sprint_resume()
        end
        if reload_guard_now and reload_guard_blocks_sprint(t) then
            -- Fixed-frame fallback for full-mag/unknown reload transactions. Confirmed
            -- shell-by-shell (`reload_shotgun`) actions deliberately bypass this hard veto.
            for _, sprint_name in ipairs({ "sprint", "sprinting", "sprint_pressed" }) do
                if cache_get(cache, lookup, sprint_name, index) == true then
                    mark_sprint_blocked(t)
                end
                if lookup[sprint_name] then cache_set(cache, lookup, sprint_name, index, false) end
            end

            local interrupt_names = {
                "action_one_pressed", "action_two_pressed", "dodge", "combat_ability_pressed",
                "grenade_ability_pressed", "pocketable_ability_pressed", "interact",
                "wield_1", "wield_2", "wield_3", "wield_4", "quick_wield",
                "wield_scroll_up", "wield_scroll_down",
            }
            for i = 1, #interrupt_names do
                local name = interrupt_names[i]
                local active = cache_get(cache, lookup, name, index) == true
                local own_dodge = name == "dodge" and active and mod._dodge_request
                    and t <= (tonumber(mod._dodge_get_injected_until) or -100)
                if active and not own_dodge then
                    mod._v44_reload_manual_interrupt = true
                    break
                end
            end
        end

        if mod._v44_reload_sprint_resume_pending and not reload19 then
            -- After the reload latch is released, if SHIFT is still physically held,
            -- restore native continuous sprint state and recreate one rising edge.
            if t > (mod._v44_reload_sprint_resume_until or 0) or not raw_sprint_is_held(t) then
                clear_sprint_resume()
            else
                if lookup.sprint then cache_set(cache, lookup, "sprint", index, true) end
                if lookup.sprinting then cache_set(cache, lookup, "sprinting", index, true) end
                if lookup.sprint_pressed then cache_set(cache, lookup, "sprint_pressed", index, true) end
                bump("reload_guard_sprint_resumed")
                clear_sprint_resume()
            end
        end

        -- V4.4.20: exploit the 5 s post-Doctrines reload-speed window without stealing
        -- weapon choice.  A physical/manual reload wins, otherwise one synthetic R edge is
        -- emitted only after all safety/value gates pass.
        if mod._v44_doctrine_reload_pending then
            if cache_get(cache, lookup, "weapon_reload_pressed", index) == true then
                mod._v44_doctrine_reload_pending = false
                bump("doctrine_reload_native")
            elseif not reload19 then
                local unit = local_unit()
                local can_reload = unit and doctrine_reload_can_emit(t, unit) or false
                if can_reload and cache_set(cache, lookup, "weapon_reload_pressed", index, true) then
                    mod._v44_doctrine_reload_pending = false
                    mod._v44_reload_intent_until = math.max(tonumber(mod._v44_reload_intent_until) or 0, t + CFG.RELOAD_GUARD_INTENT_WINDOW)
                    if mod.smart_api then mod.smart_api:reload_protection19(unit,cache,lookup,index,true,"doctrine-native-reload20") end
                    bump("doctrine_reload_emitted")
                end
            end
        end

        local tx = mod._v44_tx
        if not tx then return false end
        local protected20,why20=true,"reload-owner-unavailable20"
        if mod.smart_api then protected20,why20=mod.smart_api:reload_protection19(nil,cache,lookup,index) end
        if protected20 then
            -- No new equip, injection, crate placement, suppression or
            -- competing weapon return. Existing committed observer lives on.
            if not tx.use_pulsed then
                mod._v44_tx=nil
                mod._v44_next_attempt_t=math.max(mod._v44_next_attempt_t or 0,t+.10)
                bump("reload_deferred19")
            elseif why20=="reload_state" or why20=="reload_shotgun" then
                tx.reload_retired20=true
            end
            return false
        end
        -- An old use edge may still have a native acknowledgement pending.
        -- It must never resume suppressing inputs, holding, or restoring.
        if tx.reload_retired20 then return false end

        -- Player intent wins before the placement/injection edge. Never swallow an emergency
        -- action just because an automatic consumable was in its wield stage.
        if not tx.use_pulsed then
            for i = 1, #manual_cancel_inputs do
                local name = manual_cancel_inputs[i]
                if cache_get(cache, lookup, name, index) then
                    -- Our own target-slot wield keys are inserted later, never visible here.
                    cancel_tx("manual:" .. name)
                    return false
                end
            end
        end

        for i = 1, #suppress_inputs do
            if lookup[suppress_inputs[i]] then cache_set(cache, lookup, suppress_inputs[i], index, false) end
        end

        if tx.stage == "wield" then
            local name = tx.kind == "crate" and "wield_3" or "wield_4"
            cache_set(cache, lookup, name, index, true)
            return true
        elseif tx.stage == "use" then
            if t >= (tx.use_not_before_t or tx.stage_t or t) then
                if tx.kind == "crate" and lookup.action_one_hold then
                    cache_set(cache, lookup, "action_one_hold", index, true)
                end
                if not tx.use_pulsed and cache_set(cache, lookup, "action_one_pressed", index, true) then
                    tx.use_pulsed = true
                    tx.stage_t = t
                end
            end
            return true
        elseif tx.stage == "return" then
            if t < (tx.return_not_before_t or tx.stage_t or t) then return true end
            local name = tx.return_slot == "slot_secondary" and "wield_2" or "wield_1"
            cache_set(cache, lookup, name, index, true)
            return true
        end
        return true
    end

    function update_reload_guard(unit, ws)
        sync_reload_guard(now(), ws)
    end

    function mod._v44_update(t)
        local unit = local_unit()
        if not unit then return end
        -- Mission metadata and stage only; never search pickups without an Ammo Crate.
        -- The native terror-event definitions are analyzed once per mission session.
        if mod._smart_feature_enabled("SmartSupport")
            and t >= (mod._v84_next_mission_probe or -100) then
            mod._v84_next_mission_probe = t + 2.5
            if finale82 then finale82:current(t) end
        end
        local carried = large_item_kind(inventory(unit))
        if carried == "ammo" then
            -- Poll one existing query; never scan pickups in this update loop.
            resources82:tick(t)
            mod._v82_had_ammo=true
        elseif mod._v82_had_ammo then
            -- Release an unfinished native AStar when the crate leaves the pocket.
            resources82:reset()
            mod._v82_had_ammo=false
            mod._v82_ammo_pending_since=nil
        end
        local ws = current_weapon_state(unit)
        update_reload_guard(unit, ws)
        if mod._smart_feature_enabled("SmartSupport") then
            update_doctrine_reload_window(t, unit)
        else
            mod._v44_doctrine_reload_pending = false
            mod._v44_doctrine_reload_until = 0
        end
        mod._v44_flush(false)

        if mod._v44_pending_ping then
            if scan_new_deployable(mod._v44_pending_ping) or t > (mod._v44_pending_ping.until_t or 0) then
                mod._v44_pending_ping = nil
            end
        end

        local tx = mod._v44_tx
        if tx then
            if t - (tx.started_t or t) > CFG.CONSUMABLE_TOTAL_TIMEOUT then cancel_tx("total-timeout"); return end
            local summary = mod.summary and mod.summary() or nil
            local immediate = summary and summary.immediate
            if not tx.use_pulsed and immediate and immediate.tti and immediate.tti <= CFG.CONSUMABLE_ABORT_TTI then
                cancel_tx("new-threat"); return
            end
            local inv = inventory(unit)
            local wielded = inv and inv.wielded_slot
            if tx.stage == "wield" then
                local target_slot = tx.kind == "crate" and "slot_pocketable" or "slot_pocketable_small"
                if wielded == target_slot then
                    tx.stage = "use"
                    tx.stage_t = t
                    tx.use_not_before_t = t + CFG.CONSUMABLE_EQUIP_SETTLE
                elseif t - (tx.stage_t or t) > CFG.CONSUMABLE_WIELD_TIMEOUT then
                    cancel_tx("wield-timeout")
                end
            elseif tx.stage == "use" then
                local use_timeout = tx.kind == "crate" and CFG.CRATE_USE_TIMEOUT or CFG.CONSUMABLE_USE_TIMEOUT
                if tx.kind == "stimm" and tx.use_pulsed
                    and t - (tx.stage_t or t) >= CFG.STIMM_INVENTORY_CONFIRM_GRACE then
                    local current_kind = small_item_kind(inv)
                    -- Inventory authority is a stronger confirmation than animation naming:
                    -- the exact rare stimm we owned before the synthetic use edge vanished
                    -- (or was replaced by a different pocket item). This cannot be caused by
                    -- a weapon wield because slot_pocketable_small is the inventory slot.
                    if current_kind ~= tx.item_kind then
                        confirm_stimm_tx(tx, "inventory")
                        return
                    end
                end
                if tx.use_pulsed and t - (tx.stage_t or t) > use_timeout then
                    mod:info("SMARTSUPPORT100 no-native-use kind=%s item=%s wielded=%s action=%s age=%.2f pulse=true; no-auto-retry-edge",
                        tostring(tx.kind),tostring(tx.item_kind),tostring(wielded),
                        tostring(ws and ws.action_name or "unknown"),t-(tx.stage_t or t))
                    cancel_tx("use-not-confirmed")
                end
            elseif tx.stage == "return" then
                if t < (tx.return_not_before_t or tx.stage_t or t) then return end
                if wielded == tx.return_slot then
                    mod._v44_tx = nil
                    mod._v44_next_attempt_t = t + CFG.CONSUMABLE_RETRY
                elseif tx.reload_retired20 or t - (tx.stage_t or t) > CFG.CONSUMABLE_RETURN_TIMEOUT then
                    mod:info("SmartSupport return retired after confirmed %s/%s", tostring(tx.kind), tostring(tx.item_kind))
                    mod._v44_tx = nil
                    mod._v44_next_attempt_t = t + CFG.CONSUMABLE_RETRY
                end
            end
            return
        end

        if t < (mod._v44_next_attempt_t or 0) or mod._med_tx then return end
        if try_begin_crate(t, unit) then return end
        if try_begin_rare_stimm(t, unit) then return end
    end

    function mod._v44_reset()
        mod._v44_tx = nil
        mod._v44_pending_ping = nil
        mod._v44_next_attempt_t = 0
        mod._v82_last_ammo_probe_t = -100
        mod._v82_ammo_pending_since = nil
        mod._v82_med_pending_since = nil
        mod._v82_had_ammo = false
        mod._v84_next_mission_probe = -100
        if resources82 then resources82:reset() end
        if finale82 then finale82:reset() end
        mod._v44_last_offense_t = -100
        mod._v44_last_rare_stimm_t = -100
        mod._v44_stimm_reject_last = {}
        mod._v44_doctrine_was_active = false
        mod._v44_doctrine_inactive_since = nil
        mod._v44_doctrine_reload_pending = false
        mod._v44_doctrine_reload_until = 0
        mod._sprint_takeover17=nil
        mod._v44_reload_guard_active = false
        mod._v44_reload_guard_slot = nil
        mod._v44_reload_manual_interrupt = false
        mod._v44_reload_last_seen_t = -100
        mod._v44_reload_guard_incremental = nil
        mod._v44_reload_guard_sprint_was_blocked = false
        mod._v44_reload_intent_until = 0
        mod._v44_reload_sprint_raw = {}
        mod._v44_reload_sprint_resume_pending = false
        mod._v44_reload_sprint_resume_until = 0
        mod._v44_reload_sprint_get_emitted = false
        mod._v44_reload_sprint_blocked_t = -100
        mod._v44_block_attempts = setmetatable({}, { __mode = "k" })
        mod._v44_recent_ability_uses = {}
        mod._v44_ability_last_use_by_key = {}
        mod._v44_stats = {}
        mod._v44_summary_logged = false
    end

    function mod._v44_log_summary(reason)
        if mod._smart_setting_get("decision_recorder") == false or mod._v44_summary_logged then return end
        local s = mod._v44_stats or {}
        -- Zero-state exit/unload summaries repeatedly dump the same historical
        -- model even when the mission never made a new decision.
        local meaningful = false
        for _, count in pairs(s) do
            if type(count) == "number" and count > 0 then meaningful = true; break end
        end
        if not meaningful then return end
        mod._v44_summary_logged = true
        mod:info("SMARTDEFENSE 4.4 DECISION SUMMARY [%s] family_attempts=%d blocked=%d failed=%d reloads_protected=%d reload_full=%d reload_manual_interrupt=%d reload_native_end=%d reload_sprint_blocked=%d reload_sprint_resume_armed=%d reload_sprint_resumed=%d doctrine_reload_armed=%d doctrine_reload_emitted=%d doctrine_reload_native=%d doctrine_reload_expired=%d ammo_crate_considered=%d ammo_crate_deployed=%d ammo_reject_deficit=%d ammo_reject_distance=%d ammo_reject_alternative=%d ammo_reject_existing_crate=%d ammo_reject_unsafe=%d ammo_reject_spacing=%d ammo_self_refill_handoff=%d med_crate_considered=%d med_crate_deployed=%d med_reject_deficit=%d med_reject_unsafe=%d medicae_veto=%d combat_stimm=%d celerity_stimm=%d concentration_stimm=%d ability_uses=%d crate_pings=%d tx_cancelled=%d",
            tostring(reason or "mission"),
            s.family_block_attempts or 0, s.family_blocked or 0, s.family_failed or 0,
            s.reloads_protected or 0, s.reload_guard_completed or 0,
            s.reload_guard_manual_interrupt or 0, s.reload_guard_native_end or 0,
            s.reload_guard_sprint_blocked or 0,
            s.reload_guard_sprint_resume_armed or 0, s.reload_guard_sprint_resumed or 0,
            s.doctrine_reload_armed or 0, s.doctrine_reload_emitted or 0,
            s.doctrine_reload_native or 0, s.doctrine_reload_expired or 0,
            s.ammo_crate_considered or 0, s.ammo_crate_deployed or 0,
            s.ammo_crate_reject_deficit or 0, s.ammo_crate_reject_team_distance or 0,
            s.ammo_crate_reject_alternative or 0, s.ammo_crate_reject_existing_crate or 0,
            s.ammo_crate_reject_unsafe or 0, s.ammo_crate_reject_team_spacing or 0, s.ammo_self_refill_handoff or 0,
            s.medical_crate_considered or 0, s.med_crate_deployed or 0,
            s.med_crate_reject_deficit or 0, s.med_crate_reject_unsafe or 0,
            s.med_crate_reject_medicae or 0,
            s.stimm_used_combat or 0, s.stimm_used_celerity or 0, s.stimm_used_concentration or 0,
            s.ability_uses or 0, s.crate_pinged or 0, s.transaction_cancelled or 0)

        mod:info("SMARTDEFENSE 4.4 STIMM DIAG combat[used=%d sev=%d value=%d boss_not_engaged=%d unsafe=%d no_offense=%d doctrine=%d] celerity[used=%d sev=%d value=%d unsafe=%d no_offense=%d doctrine=%d] concentration[used=%d sev=%d value=%d unsafe=%d no_offense=%d doctrine=%d no_ability=%d ability_full=%d]",
            s.stimm_used_combat or 0,
            s.stimm_reject_combat_severity or 0, s.stimm_reject_combat_fight_value or 0,
            s.stimm_reject_combat_boss_not_engaged or 0,
            s.stimm_reject_combat_unsafe or 0, s.stimm_reject_combat_no_recent_offense or 0,
            s.stimm_reject_combat_doctrine_active or 0,
            s.stimm_used_celerity or 0,
            s.stimm_reject_celerity_severity or 0, s.stimm_reject_celerity_fight_value or 0,
            s.stimm_reject_celerity_unsafe or 0, s.stimm_reject_celerity_no_recent_offense or 0,
            s.stimm_reject_celerity_doctrine_active or 0,
            s.stimm_used_concentration or 0,
            s.stimm_reject_concentration_severity or 0, s.stimm_reject_concentration_fight_value or 0,
            s.stimm_reject_concentration_unsafe or 0, s.stimm_reject_concentration_no_recent_offense or 0,
            s.stimm_reject_concentration_doctrine_active or 0, s.stimm_reject_concentration_no_ability or 0,
            s.stimm_reject_concentration_ability_not_depleted or 0)

        -- Per-family diagnostics for the currently learned weapon/build profiles. This remains
        -- console-only through mod:info and never produces gameplay chat.
        local fps = family_profiles()
        local rows = {}
        local current_base = mod._sg_current_profile_key or mod._sg_last_learned_profile_key
        local prefix = current_base and (tostring(current_base) .. "|family=") or nil
        for key, p in pairs(fps) do
            local key_s = tostring(key)
            if type(p) == "table" and (tonumber(p.n) or 0) > 0
                and (not prefix or key_s:find(prefix, 1, true) == 1) then
                rows[#rows + 1] = {
                    key = key_s, family = tostring(p.family or "unknown"),
                    n = tonumber(p.n) or 0, blocked = tonumber(p.blocked) or 0,
                    failed = tonumber(p.failed) or 0, early = tonumber(p.early) or 0,
                    bias = clamp(p.bias or 0, CFG.FAMILY_BIAS_MIN, CFG.FAMILY_BIAS_MAX),
                }
            end
        end
        -- Report only the most evidence-rich profiles. The full persisted
        -- learning data is untouched; console summaries stay bounded.
        table.sort(rows, function(a, b)
            if a.n == b.n then return a.key < b.key end
            return a.n > b.n
        end)
        local max_rows = math.min(#rows, 8)
        if #rows > max_rows then
            mod:info("SMARTDEFENSE 4.4 FAMILY SUMMARY stored=%d shown=%d omitted=%d",
                #rows, max_rows, #rows - max_rows)
        end
        for i = 1, max_rows do
            local r = rows[i]
            mod:info("SMARTDEFENSE 4.4 FAMILY family=%s n=%d blocked=%d failed=%d early=%d bias_ms=%+.1f profile=%s",
                r.family, r.n, r.blocked, r.failed, r.early, r.bias * 1000, r.key)
        end
    end

    mod._v44_reset()
end

return parts
