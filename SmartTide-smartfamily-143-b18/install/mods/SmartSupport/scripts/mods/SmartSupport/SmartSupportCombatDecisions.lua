-- Generated physical feature source; original execution order is in SmartCombatCore.
local parts = {}
-- Original SmartMain pieces 202,203,204,205,206,207,208,209,210,211,212,213,214,215,216,217
parts[8] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function mod._auto_med_is_med_item(item_name)
        if item_name == nil then return false end
        local name = tostring(item_name)
        return name == CFG.MED_STIMM_ITEM
            or name == "syringe_corruption_pocketable"
            or name:find("syringe_corruption_pocketable", 1, true) ~= nil
    end

    function mod._auto_med_snapshot(t, ctx, forecast)
        if not ctx or not ctx.unit then return nil end
        local ude = _unit_data(ctx.unit)
        if not ude then return nil end

        local inventory = ude:read_component("inventory")
        local character_state = ude:read_component("character_state")
        if not inventory or not character_state then return nil end

        local health, max_health, permanent, wounds, max_wounds, toughness
        local api = mod.smart_api
        if api and api.forecast_health then
            health,max_health,permanent,wounds,max_wounds,toughness=api:forecast_health(ctx.unit,true,not forecast)
        else
            local he = ScriptUnit.has_extension(ctx.unit, "health_system")
            if not he then return nil end
            local ok_h, ok_m, ok_p, ok_w, ok_mw
            ok_h,health=pcall(he.current_health,he)
            ok_m,max_health=pcall(he.max_health,he)
            ok_p,permanent=pcall(he.permanent_damage_taken,he)
            ok_w,wounds=pcall(he.num_wounds,he)
            ok_mw,max_wounds=pcall(he.max_wounds,he)
            if not (ok_h and ok_m and ok_p and ok_w and ok_mw) then return nil end
            local te=ScriptUnit.has_extension(ctx.unit,"toughness_system")
            if te and te.current_toughness_percent then
                local ok,value=pcall(te.current_toughness_percent,te)
                if ok then toughness=value end
            end
        end
        if not health or not max_health or max_health <= 0 or permanent==nil
            or not wounds or not max_wounds or max_wounds <= 0 then return nil end
        permanent = math.max(0, tonumber(permanent) or 0)
        health = math.max(0, tonumber(health) or 0)
        max_health = math.max(1, tonumber(max_health) or 1)
        wounds = math.max(0, tonumber(wounds) or 0)
        max_wounds = math.max(1, tonumber(max_wounds) or 1)
        toughness=tonumber(toughness)
        if toughness and toughness==toughness and toughness>=0 and toughness<math.huge then
            toughness=math.clamp(toughness,0,1)
        else
            toughness=nil
        end

        if mod._med_prev_health ~= nil and health < mod._med_prev_health - 0.05 then
            mod._med_last_damage_t = t
        end
        if mod._med_prev_permanent ~= nil and permanent > mod._med_prev_permanent + 0.05 then
            mod._med_last_damage_t = t
        end
        if toughness ~= nil and mod._med_prev_toughness ~= nil and toughness < mod._med_prev_toughness - 0.02 then
            mod._med_last_damage_t = t
        end
        mod._med_prev_health = health
        mod._med_prev_permanent = permanent
        mod._med_prev_toughness = toughness

        local wielded_slot = inventory.wielded_slot
        if wielded_slot == "slot_primary" or wielded_slot == "slot_secondary" then
            mod._med_last_weapon_slot = wielded_slot
        end
        local reloading = wielded_slot == "slot_secondary" and mod.smart_api
            and mod.smart_api:reload_protection19(ctx.unit)==true or false

        local heal_capacity = math.max(max_health * 0.25, max_health / max_wounds)
        local missing_health = math.max(0, max_health - health)
        local hp_utilization = heal_capacity > 0 and math.clamp(missing_health / heal_capacity, 0, 1) or 0

        -- Predict wound recovery with the game's own segment formula. We intentionally use only
        -- the guaranteed Med Stimm budget (25% max HP or one health segment, whichever is larger),
        -- so the decision cannot spend a stimm on an optimistic/speculative corruption cleanse.
        local permanent_after = math.max(0, permanent - heal_capacity)
        local wounds_after = Health.calculate_num_segments(permanent_after, max_health, max_wounds)

        return {
            inventory = inventory,
            state_name = character_state.state_name,
            disabled = PlayerUnitStatus.is_disabled(character_state) == true,
            wielded_slot = wielded_slot,
            reloading = reloading,
            pocketable = inventory[CFG.MED_STIMM_SLOT],
            health = health,
            max_health = max_health,
            hp = math.clamp(health / max_health, 0, 1),
            permanent = permanent,
            corruption = math.clamp(permanent / max_health, 0, 1),
            wounds = wounds,
            max_wounds = max_wounds,
            wounds_after = wounds_after,
            wound_gain = math.max(0, wounds_after - wounds),
            heal_capacity = heal_capacity,
            missing_health = missing_health,
            hp_utilization = hp_utilization,
            toughness = toughness,
        }
    end

    function mod._auto_med_decision(s)
        if not s or not mod._auto_med_is_med_item(s.pocketable) then return false end
        if s.health <= 0 or s.wounds <= 0 then return false end

        -- Highest value: clearing enough corruption to return at least one wound means another
        -- legal down instead of death. This is never treated as "wasted HP" even if green HP is
        -- not at the ordinary critical threshold.
        if s.wound_gain >= 1 and s.wounds < s.max_wounds then
            return true, "restore-wound"
        end

        local last_wound = s.wounds <= 1
        if last_wound and s.hp <= CFG.MED_STIMM_LAST_WOUND_HP and s.hp_utilization >= 0.50 then
            return true, "last-wound-death-risk"
        end

        -- Ordinary HP-only use is intentionally strict: losing 25% HP is NOT sufficient.
        -- At <=25% HP we still require at least 75% of the guaranteed heal to be useful.
        if s.hp <= CFG.MED_STIMM_CRITICAL_HP and s.hp_utilization >= 0.75 then
            return true, "critical-hp"
        end

        -- Slightly earlier only when both HP and toughness have collapsed and essentially the
        -- full heal will be used. This protects a true combat spiral without becoming a sustain bot.
        if s.hp <= CFG.MED_STIMM_COLLAPSE_HP and s.toughness ~= nil
            and s.toughness <= CFG.MED_STIMM_LOW_TOUGHNESS
            and s.hp_utilization >= 0.90 then
            return true, "hp-toughness-collapse"
        end

        return false
    end

    function _auto_med_required_clear_time()
        local observed = tonumber(mod._med_observed_lockout) or 0
        local learned_safety = 0
        if mod.smart_learning then
            learned_safety = mod.smart_learning.extra_safe_margin('SmartSupport',
                {item='med'}, 'med_lockout_overrun', 0.30)
        end
        local impact17=mod.smart_learning and mod.smart_learning.impact
        if impact17 and learned_safety>0 then
            impact17.compare('SmartSupport','med-clear-time','base-margin','learned-margin',
                {applied=true,lead_ms=learned_safety*1000,comparable_pool='margin_evaluation_not_injection'})
        end
        return math.max(CFG.MED_STIMM_INITIAL_LOCKOUT, observed)
            + CFG.MED_STIMM_TTI_MARGIN + learned_safety
    end

    -- Once the injection transaction has started, ordinary locomotion remains native: Darktide
    -- may keep the syringe action alive while dodging/jumping/sliding. Any other character-state
    -- transition is treated as a native/forced interruption rather than as a player cancel.
    MED_STIMM_CONTINUE_STATES = {
        walking = true,
        sprinting = true,
        dodging = true,
        jumping = true,
        falling = true,
        sliding = true,
    }

    function _auto_med_forced_state(s)
        if not s then return true, "no-state" end
        if s.disabled then return true, "disabled:" .. tostring(s.state_name) end
        if not MED_STIMM_CONTINUE_STATES[s.state_name] then
            return true, "state:" .. tostring(s.state_name)
        end
        return false
    end

    function _auto_med_relative_closing_speed(ctx, rec)
        if not ctx or not ctx.unit or not rec or not rec.unit then
            return math.max(0, tonumber(rec and rec.closing_speed) or 0)
        end

        local ppos = _unit_position(ctx.unit)
        local epos = _unit_position(rec.unit)
        if not ppos or not epos then
            return math.max(0, tonumber(rec.closing_speed) or 0)
        end

        local to_enemy = _safe_normalize(_horizontal(epos - ppos))
        if not to_enemy then
            return math.max(0, tonumber(rec.closing_speed) or 0)
        end

        -- Locomotion velocity makes the check react immediately when the PLAYER starts running
        -- toward an enemy; the distance-derivative fallback also captures enemy motion and remote
        -- interpolation. This is intentionally relative to contact, not camera/aim direction.
        local pvel = _enemy_velocity(ctx.unit)
        local evel = _enemy_velocity(rec.unit)
        local kinematic = 0
        if pvel then kinematic = kinematic + Vector3.dot(_horizontal(pvel), to_enemy) end
        if evel then kinematic = kinematic - Vector3.dot(_horizontal(evel), to_enemy) end

        return math.max(0, tonumber(rec.closing_speed) or 0, kinematic)
    end

    function _auto_med_contact_radius(rec)
        if not rec then return 4.0 end
        if rec.family == "burster" or BURSTERS[rec.name] then return CFG.BURSTER_DANGER end
        if rec.tags and rec.tags.monster then return 8.0 end
        if OGRYN_MELEE[rec.name] or (rec.tags and (rec.tags.captain or rec.tags.cultist_captain)) then return 6.0 end
        if rec.family == "hound" or rec.family == "mutant" then return 5.0 end
        return 4.0
    end

    function _auto_med_contact_eta(ctx, rec)
        if not rec or not rec.distance then return nil end
        local contact_radius = _auto_med_contact_radius(rec)
        if rec.distance <= contact_radius then return 0 end
        local closing = _auto_med_relative_closing_speed(ctx, rec)
        if closing < CFG.MED_STIMM_APPROACH_MIN_SPEED then return nil end
        return math.max(0, (rec.distance - contact_radius) / closing), closing
    end

    function mod._auto_med_safe_window(t, s, fatal, allow_stimm, ctx)
        if not s then return false, "no-state" end
        if s.state_name ~= "walking" and s.state_name ~= "sprinting" then
            return false, "state:" .. tostring(s.state_name)
        end
        local on_weapon = s.wielded_slot == "slot_primary" or s.wielded_slot == "slot_secondary"
        local on_own_stimm = allow_stimm == true and s.wielded_slot == CFG.MED_STIMM_SLOT
        if not on_weapon and not on_own_stimm then
            return false, "not-on-weapon-or-med"
        end
        if s.reloading then
            return false, "reloading"
        end

        local input_manager = Managers.input
        if input_manager and input_manager.cursor_active and input_manager:cursor_active() then
            return false, "cursor"
        end

        local smartpet_busy = false
        if _opt("cooperate_with_smartpet", true) then
            local ok_smartpet, smartpet = pcall(get_mod, "SmartPetCommander")
            if ok_smartpet and smartpet and smartpet.smartdefense_skill_state then
                local ok_state, state = pcall(smartpet.smartdefense_skill_state)
                smartpet_busy = ok_state and state ~= nil and state ~= false
            end
        end

        if smartpet_busy
            or mod._pending_push
            or mod._auto_block_required
            or mod._auto_block_active
            or mod._parry_request
            or mod._dodge_request
            or mod._slide_request
            or mod._voltaic_request
            or mod._auto_push_request
            or mod._ranged_push_request
            or mod._shotgun_special_request then
            return false, "defense-owned"
        end

        -- Do not start while the player is actively attacking, blocking/ADS, reloading, using an
        -- ability/interact or dodging. This quiet-time gate removes the need for PanicStimm-style
        -- synthetic RMB releases and prevents the auto-heal from stealing an in-progress action.
        if t - (mod._med_last_action_input_t or -100) < CFG.MED_STIMM_INPUT_QUIET then
            return false, "active-player-input"
        end

        local grace = fatal and CFG.MED_STIMM_FATAL_DAMAGE_GRACE or CFG.MED_STIMM_DAMAGE_GRACE
        if t - (mod._med_last_damage_t or -100) < grace then
            return false, "recent-damage"
        end

        local required_clear_time = _auto_med_required_clear_time()

        -- Do not merely ask whether an attack is "soon". A committed impact must be LATER than
        -- the whole expected auto-stimm lockout (wield + inject + exact weapon restore) plus a
        -- safety margin. Fatal/last-wound state never shortens this rule: starting an injection
        -- that is predicted to be hit before completion is worse than keeping the weapon ready.
        for i = 1, #((mod.smart_api and mod.smart_api:threats()) or {}) do
            local rec = (mod.smart_api and mod.smart_api:threats())[i]
            if rec and rec.committed then
                if not rec.tti then
                    return false, "threat-unknown-tti:" .. tostring(rec.family)
                end
                if rec.tti <= required_clear_time then
                    return false, string.format("threat-tti:%s:%.2f<=%.2f", tostring(rec.family), rec.tti, required_clear_time)
                end
            end
        end

        -- Also predict time-to-CONTACT for enemies that have not started an attack yet. This is
        -- what prevents the bad case where the player is sprinting toward a melee target, intends
        -- to engage, and SmartGuard steals the weapon simply because the enemy has not committed
        -- a swing yet. Relative closing speed includes player movement as well as enemy movement.
        for unit, rec in pairs(mod._threat_cache or {}) do
            if HEALTH_ALIVE[unit] and rec and rec.distance then
                if rec.distance <= CFG.MED_STIMM_CLEAR_RADIUS then
                    return false, "enemy-near:" .. tostring(rec.name)
                end
                local eta, closing = _auto_med_contact_eta(ctx, rec)
                if eta and eta <= required_clear_time then
                    return false, string.format("contact-eta:%s:%.2f<=%.2f@%.1fmps",
                        tostring(rec.name), eta, required_clear_time, closing or 0)
                end
            end
        end

        return true
    end

    function mod._auto_med_begin(t, s, reason)
        local return_slot = s.wielded_slot
        if return_slot ~= "slot_primary" and return_slot ~= "slot_secondary" then
            return_slot = mod._med_last_weapon_slot
        end
        if return_slot ~= "slot_primary" and return_slot ~= "slot_secondary" then return false end

        mod._auto_med_clear_retry_marker()
        mod._med_tx = {
            stage = "wield",
            started_t = t,
            stage_t = t,
            return_slot = return_slot,
            reason = reason,
            pre_health = s.health,
            pre_permanent = s.permanent,
            pre_wounds = s.wounds,
            injection_committed = false,
            input_pulsed = false,
            post_edge_change_t = nil,
        }
        mod._med_next_attempt_t = t + CFG.MED_STIMM_ATTEMPT_COOLDOWN
        -- Do not call the later local _cancel_pending() from this earlier section: in Lua that
        -- would resolve as a global. The operation itself is intentionally just ownership release.
        mod._pending_push = nil
        _dbg("AutoUseHPStimm armed: %s hp=%.1f%% corruption=%.1f%% wounds=%d/%d -> %d",
            tostring(reason), s.hp * 100, s.corruption * 100, s.wounds, s.max_wounds, s.wounds_after)
        return true
    end

    function mod._auto_med_clear_retry_marker()
        mod._med_retry_kind = nil
        mod._med_retry_reason = nil
        mod._med_retry_not_before = 0
    end

    function mod._auto_med_defer_reload19(t,native_reload20)
        local tx=mod._med_tx
        if not tx then return end
        if tx.injection_committed then
            -- Preserve the existing effect/terminal observer. A genuine
            -- weapon reload retires any later synthetic restore ownership.
            if native_reload20 then tx.reload_retired20=true end
            return
        end
        -- Uncommitted candidate retirement only; no dose/failure receipt.
        mod._med_tx=nil
        mod._med_next_attempt_t=math.max(mod._med_next_attempt_t or 0,t+.10)
    end

    function mod._auto_med_forced_cancel(t, reason)
        local tx = mod._med_tx
        if not tx then return end
        if _opt("debug", false) then
            _dbg("AutoUseHPStimm forced/native cancel: %s stage=%s", tostring(reason), tostring(tx.stage))
        end
        -- Release input ownership immediately. We do NOT fight a disabled/stunned/forced state.
        -- The next attempt must re-pass the full decision + safe-window + TTI/contact gates.
        mod._med_tx = nil
        mod._med_retry_kind = "forced"
        mod._med_retry_reason = tostring(reason)
        mod._med_retry_not_before = t + CFG.MED_STIMM_FORCED_RETRY_MIN
        mod._med_next_attempt_t = mod._med_retry_not_before
    end

    function mod._auto_med_finish(t, result)
        local tx = mod._med_tx
        if tx and result == "used-restored" and tx.started_t then
            if mod.smart_api then
                mod.smart_api:publish('SmartSupport','support',
                    {item='med_stimm',result='used_restored',
                     total_duration=math.max(0,t-tx.started_t),verified=true},1,t)
            end
            local observed = math.max(0, t - tx.started_t)
            -- Session high-water mark: network/load spikes can only make future starts safer.
            mod._med_observed_lockout = math.max(tonumber(mod._med_observed_lockout) or 0, observed)
            if mod.smart_learning then
                local baseline = math.max(0.10, tonumber(CFG.MED_STIMM_INITIAL_LOCKOUT) or 1.0)
                -- A completed native transaction is a real duration sample;
                -- longer-than-expected timings increase future safety only.
                local overrun = math.max(0, observed - baseline)
                mod.smart_learning.observe('SmartSupport', {item='med'},
                    'med_lockout_overrun', math.min(1, overrun / 0.60),
                    'native_med_transaction_duration')
            end
        end
        if tx and _opt("debug", false) then
            _dbg("AutoUseHPStimm finish: %s return=%s lockout=%.2f clear=%.2f",
                tostring(result), tostring(tx.return_slot), tonumber(mod._med_observed_lockout) or 0, _auto_med_required_clear_time())
        end
        mod._med_tx = nil
        mod._auto_med_clear_retry_marker()
        mod._med_next_attempt_t = math.max(mod._med_next_attempt_t or 0, t + 0.35)
    end

    function mod._auto_med_user_cancel(t, reason)
        local tx = mod._med_tx
        if not tx then return end
        if _opt("debug", false) then
            _dbg("AutoUseHPStimm manual weapon override: %s stage=%s", tostring(reason), tostring(tx.stage))
        end
        -- This is the ONLY normal user interruption path once a transaction has started. Do not
        -- synthesize a return here: the real wield input that triggered this function must win.
        mod._med_tx = nil
        mod._med_retry_kind = "player"
        mod._med_retry_reason = tostring(reason)
        mod._med_retry_not_before = t + CFG.MED_STIMM_PLAYER_CANCEL_RETRY
        mod._med_next_attempt_t = math.max(mod._med_next_attempt_t or 0, mod._med_retry_not_before)
    end

    function mod._auto_med_update(t, ctx)
        local enabled = _opt("auto_med_stimm", true)
        local s = mod._auto_med_snapshot(t, ctx, mod._med_tx == nil)
        if not s then return end
        local tx = mod._med_tx

        -- V4.4 action arbiter: an already-started crate/rare-stimm transaction owns the
        -- pocketable slots. Med Stimm remains higher priority when no other transaction exists.
        if not tx and mod._v44_transaction_active and mod._v44_transaction_active() then return end

        -- The option gates NEW transactions only. Once armed, competing action inputs are protected;
        -- native locomotion remains live and Darktide may still force-cancel via its own state machine.
        -- Manual weapon selection is handled separately in _parse_input.
        if not enabled and not tx then return end

        if tx then
            local total_limit = CFG.MED_STIMM_WIELD_TIMEOUT
                + CFG.MED_STIMM_CONSUME_TIMEOUT
                + CFG.MED_STIMM_RETURN_TIMEOUT
                + 1.00

            local native_forced, native_reason = _auto_med_forced_state(s)
            if native_forced then
                if tx.stage == "return" and tx.consume_confirmed then
                    -- The stimm already succeeded. Let the forced game state own the player and
                    -- postpone our exact-weapon restore until normal locomotion returns.
                    tx.return_paused = true
                    tx.return_pause_t = tx.return_pause_t or t
                    return
                end
                mod._auto_med_forced_cancel(t, native_reason)
                return
            elseif tx.return_paused then
                -- Exclude time spent disabled/stunned from the bounded restore timeout.
                local paused_for = math.max(0, t - (tx.return_pause_t or t))
                tx.started_t = (tx.started_t or t) + paused_for
                tx.stage_t = (tx.stage_t or t) + paused_for
                tx.return_paused = nil
                tx.return_pause_t = nil
            end

            if t - (tx.started_t or t) > total_limit then
                if not tx.consume_confirmed then
                    mod._auto_med_forced_cancel(t, tx.abort_reason or "transaction-timeout-before-use")
                elseif s.wielded_slot ~= tx.return_slot then
                    tx.stage = "return"
                    tx.stage_t = t
                    tx.abort_reason = tx.abort_reason or "transaction-timeout-after-use"
                else
                    mod._auto_med_finish(t, "transaction-timeout-restored")
                end
                return
            end

            if tx.stage == "wield" then
                if not mod._auto_med_is_med_item(s.pocketable) then
                    if s.wielded_slot ~= tx.return_slot then
                        tx.stage = "return"
                        tx.stage_t = t
                        tx.abort_reason = "med-missing-before-use"
                    else
                        mod._auto_med_finish(t, "med-missing-before-use")
                    end
                    return
                end
                if s.wielded_slot == CFG.MED_STIMM_SLOT then
                    tx.stage = "inject"
                    tx.stage_t = t
                    tx.inject_not_before_t = t + CFG.MED_STIMM_EQUIP_SETTLE
                    tx.input_pulsed = false
                    return
                end
                if t - (tx.stage_t or t) > CFG.MED_STIMM_WIELD_TIMEOUT then
                    -- Native/technical rejection before the injection edge: release ownership and
                    -- retry only after the next full safe-window validation.
                    mod._auto_med_forced_cancel(t, "wield-timeout")
                end
                return
            end

            if tx.stage == "inject" then
                if not mod._auto_med_is_med_item(s.pocketable) then
                    tx.stage = "return"
                    tx.stage_t = t
                    tx.abort_reason = "med-disappeared-before-edge"
                    return
                end
                if s.wielded_slot ~= CFG.MED_STIMM_SLOT then
                    mod._auto_med_forced_cancel(t, "native-unwield-before-inject:" .. tostring(s.wielded_slot))
                    return
                end
                if t - (tx.stage_t or t) > CFG.MED_STIMM_WIELD_TIMEOUT then
                    mod._auto_med_forced_cancel(t, "inject-window-timeout")
                end
                return
            end

            if tx.stage == "wait-consume" then
                -- Do NOT use pocketable-slot disappearance/replacement as success by itself.
                -- The slot can become empty before the replicated health update, can be replaced by
                -- another stimm, or can already contain a freshly picked second Med Stimm. The only
                -- authoritative success signal we accept is an actual beneficial player-state delta
                -- after our single committed injection edge.
                local effect_epsilon = math.max(0.5, (s.max_health or 1) * CFG.MED_STIMM_EFFECT_EPSILON_FRAC)
                local healed = s.health >= (tx.pre_health or s.health) + effect_epsilon
                local cleansed = s.permanent <= (tx.pre_permanent or s.permanent) - effect_epsilon
                local wound_restored = s.wounds > (tx.pre_wounds or s.wounds)
                local effect_confirmed = healed or cleansed or wound_restored

                if effect_confirmed then
                    tx.stage = "return"
                    tx.stage_t = t
                    tx.consume_confirmed = true
                    tx.confirmed_heal = healed
                    tx.confirmed_cleanse = cleansed
                    if mod.smart_api then
                        mod.smart_api:publish('SmartSupport','outcomes',
                            {type='med_stimm',healed=healed==true,cleanse=cleansed==true,
                             verified=true},.90,t)
                    end
                    tx.confirmed_wound = wound_restored
                    if mod.smart_learning then
                        local recovered = math.max(0, (s.health or 0) - (tx.pre_health or s.health or 0))
                        local cleared = math.max(0, (tx.pre_permanent or s.permanent or 0) - (s.permanent or 0))
                        local benefit = math.max(recovered, cleared) / math.max(1, s.max_health or 1)
                        mod.smart_learning.observe('SmartSupport',
                            {item='med', health=mod.smart_learning.bucket(
                                (tx.pre_health or s.health)/math.max(1,s.max_health or 1),{0.25,0.45,0.7})},
                            'heal_self', math.min(1,0.35+benefit), 'server_med_benefit')
                    end
                    return
                end

                local pocketable_changed = not mod._auto_med_is_med_item(s.pocketable)
                local native_unwielded = s.wielded_slot ~= CFG.MED_STIMM_SLOT
                if pocketable_changed or native_unwielded then
                    tx.post_edge_change_t = tx.post_edge_change_t or t
                    if t - tx.post_edge_change_t >= CFG.MED_STIMM_POST_EDGE_ACK_GRACE then
                        -- No beneficial server acknowledgement followed the post-edge inventory/wield
                        -- transition. Classify it as a native/technical cancel; never inject again here.
                        local why = pocketable_changed and "post-edge-slot-change-no-effect"
                            or ("post-edge-unwield-no-effect:" .. tostring(s.wielded_slot))
                        mod._auto_med_forced_cancel(t, why)
                    end
                    return
                else
                    tx.post_edge_change_t = nil
                end

                if t - (tx.stage_t or t) > CFG.MED_STIMM_CONSUME_TIMEOUT then
                    -- One injection edge only. A timeout is treated as a native/technical cancel,
                    -- never as permission to spam a second edge immediately. Retry is re-armed
                    -- only after the settle period and a fresh safe-window validation.
                    mod._auto_med_forced_cancel(t, "consume-timeout-no-effect")
                end
                return
            end

            if tx.stage == "return" then
                if tx.reload_retired20 and s.wielded_slot ~= tx.return_slot then
                    mod._auto_med_finish(t,tx.consume_confirmed and "used-reload-retired20" or "reload-retired-unconfirmed20")
                    return
                end
                if s.wielded_slot == tx.return_slot then
                    mod._auto_med_finish(t, tx.consume_confirmed and "used-restored" or (tx.abort_reason or "restored"))
                    return
                end
                if t - (tx.stage_t or t) > CFG.MED_STIMM_RETURN_TIMEOUT then
                    -- If the dose was confirmed, fail-open rather than fighting a stubborn wield.
                    -- If it never consumed, classify it as a native/technical cancel and re-arm.
                    if tx.consume_confirmed then
                        mod._auto_med_finish(t, "return-timeout-after-use")
                    else
                        mod._auto_med_forced_cancel(t, tx.abort_reason or "return-timeout-before-use")
                    end
                end
                return
            end

            if s.wielded_slot ~= tx.return_slot then
                tx.stage = "return"
                tx.stage_t = t
                tx.abort_reason = "unknown-stage"
            else
                mod._auto_med_finish(t, "unknown-stage-restored")
            end
            return
        end

        if mod._sa_tx then return end
        if not enabled then return end
        if t < (mod._med_next_attempt_t or 0) then return end
        if t < (mod._med_retry_not_before or 0) then return end
        if not mod._auto_med_is_med_item(s.pocketable) then
            -- The retry target no longer exists (the dose may have completed late or been used
            -- manually), so there is nothing left for AutoUseHPStimm to retry.
            mod._auto_med_clear_retry_marker()
            return
        end

        local use, reason = mod._auto_med_decision(s)
        if not use then return end

        -- V4.5.18: never spend the carried Med Stimm while a positively charged Medicae
        -- station is available nearby. This uses the same read-only probe as Medical Crate
        -- deployment, so an empty/unknown station never blocks a life-saving syringe.
        if mod._v44_active_medicae_near then
            local ok_station, available, station, charge = pcall(mod._v44_active_medicae_near, ctx.unit)
            if ok_station and available == true then
                if t - (mod._med_last_medicae_veto_t or -100) >= 1.0 then
                    mod._med_last_medicae_veto_t = t
                    mod._sd_bump("med_stimm_medicae_veto")
                    _dbg("AutoUseHPStimm veto: charged Medicae nearby station=%s charge=%s", tostring(station), tostring(charge))
                end
                return
            end
        end

        local fatal = s.wounds <= 1 or s.hp <= 0.15
        local forced_retry = mod._med_retry_kind == "forced"
        local safe = mod._auto_med_safe_window(t, s, fatal, forced_retry, ctx)
        if not safe then return end
        if forced_retry then
            reason = tostring(reason) .. "/retry:" .. tostring(mod._med_retry_reason or "forced")
        elseif mod._med_retry_kind == "player" then
            reason = tostring(reason) .. "/retry:player>=30s"
        end
        mod._auto_med_begin(t, s, reason)
    end

    -- -------------------------------------------------------------------------
    -- Arbiter
    -- -------------------------------------------------------------------------
end

-- Original SmartMain pieces 489,490,491,492,493,494,495
parts[18] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    MED_MANUAL_WEAPON_INPUTS = {
        -- Physical slot choice always wins over an ongoing auto-stimm dose.
        -- Previously wield_3/4/5 were expressly suppressed, blocking the
        -- player's real inventory/ability/device selection until dose end.
        "quick_wield", "wield_scroll_down", "wield_scroll_up",
        "wield_previous", "wield_next", "wield_1", "wield_2",
        "wield_3", "wield_3_gamepad", "wield_4", "wield_5",
    }

    MED_ACTIVITY_INPUTS = {
        "action_one_pressed", "action_one_hold", "action_two_pressed", "action_two_hold",
        "weapon_extra_pressed", "weapon_reload_pressed", "combat_ability_pressed",
        "grenade_ability_pressed", "pocketable_ability_pressed", "interact", "dodge",
    }

    MED_SUPPRESS_INPUTS = {
        -- Protect only inputs that can compete with/replace the syringe weapon action. Native
        -- locomotion (dodge/jump/crouch/sprint) is deliberately NOT suppressed; if Darktide itself
        -- cancels the syringe because of a native state transition, that becomes a forced retry.
        "action_one_pressed", "action_one_hold", "action_one_release", "action_one_released",
        "action_two_pressed", "action_two_hold", "action_two_release", "action_two_released",
        "weapon_extra_pressed", "weapon_extra_hold", "weapon_extra_release",
        "weapon_reload_pressed", "combat_ability_pressed", "combat_ability_release",
        "grenade_ability_pressed", "grenade_ability_hold", "grenade_ability_release",
        "pocketable_ability_pressed", "pocketable_ability_release",
        "interact", "interact_pressed", "interact_hold", "interact_release",
        -- NEVER suppress a human wield_* / quick-wield / wheel selection.
        -- An auto-stimm-owned wield_4 is emitted only after the manual-cancel
        -- predicate has rejected all physical slot requests in this frame.
    }

    function _auto_med_manual_weapon_override(cache, lookup, index)
        for i = 1, #MED_MANUAL_WEAPON_INPUTS do
            local name = MED_MANUAL_WEAPON_INPUTS[i]
            if _cache_get(cache, lookup, name, index) then return true, name end
        end
        return false
    end

    function _auto_med_note_player_activity(cache, lookup, index, now)
        for i = 1, #MED_ACTIVITY_INPUTS do
            if _cache_get(cache, lookup, MED_ACTIVITY_INPUTS[i], index) then
                mod._med_last_action_input_t = now
                return
            end
        end
    end

    function _auto_med_suppress_competing_inputs(cache, lookup, index)
        for i = 1, #MED_SUPPRESS_INPUTS do
            local name = MED_SUPPRESS_INPUTS[i]
            if lookup[name] then _cache_set(cache, lookup, name, index, false) end
        end
    end

    function mod._auto_med_apply_input(cache, lookup, index, now, ctx)
        local tx = mod._med_tx
        if not tx then return false end
        local protected,why=true,"reload-owner-unavailable20"
        if mod.smart_api then protected,why=mod.smart_api:reload_protection19(ctx.unit,cache,lookup,index) end
        if protected then
            mod._auto_med_defer_reload19(now,why=="reload_state" or why=="reload_shotgun")
            return false
        end
        if tx.reload_retired20 then return false end

        if tx.stage == "wield" then
            if lookup.wield_4 and _cache_set(cache, lookup, "wield_4", index, true) then
                return true
            end
            return false
        end

        if tx.stage == "inject" and not tx.input_pulsed then
            if now < (tx.inject_not_before_t or tx.stage_t or now) then return true end
            if lookup.action_one_pressed and _cache_set(cache, lookup, "action_one_pressed", index, true) then
                tx.input_pulsed = true
                tx.injection_committed = true
                tx.stage = "wait-consume"
                tx.stage_t = now
                if not tx.logged_use then
                    tx.logged_use = true
                    mod:info("AutoUseHPStimm injection edge committed")
                end
                return true
            end
            return false
        end

        if tx.stage == "return" then
            local input_name = tx.return_slot == "slot_secondary" and "wield_2" or "wield_1"
            if lookup[input_name] then
                _cache_set(cache, lookup, input_name, index, true)
                return true
            end
        end

        -- During wait-consume the important action is to suppress competing/cancel inputs.
        return true
    end


end

return parts
