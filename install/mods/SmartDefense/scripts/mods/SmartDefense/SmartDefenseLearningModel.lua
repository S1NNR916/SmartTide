-- SmartDefenseLearningModel v1
-- Bounded, persistent, contextual online learner. No extra input/gameplay hooks.
-- Only confirmed blocked/hurt attack reports are valid supervised outcomes.
-- Unconfirmed dodges are explicitly NOT counted as successes.
local M = {}

local MODEL_KEY = "SmartDefense_LearningModel_Evidence45"
local VERSION = 1
local MAX_CONTEXTS = 256
local MAX_EVENTS = 4096
local PENDING_TTL = 1.15
local SAVE_INTERVAL = 12.0
local ACTIVE_MIN_SAMPLES = 12
local MAX_EXTRA_BLOCK_LEAD = 0.018
local MAX_EFFECTIVE_FAMILY_BIAS = 0.045

local function bound(x, lo, hi)
    x = tonumber(x) or lo
    if x < lo then return lo end
    if x > hi then return hi end
    return x
end

local function now()
    local managers = rawget(_G, "Managers")
    local t = managers and managers.time
    if t and type(t.time) == "function" then
        local ok, result = pcall(t.time, t, "main")
        if ok and type(result) == "number" then return result end
    end
    return 0
end

local function game_revision()
    return tostring(rawget(_G, "LOCAL_CONTENT_REVISION") or "Unknown")
end

local function short_string(value, max_length)
    local text = tostring(value or "unknown")
    text = text:gsub("[|\n\r]", "_")
    return text:sub(1, max_length or 64)
end

local function attack_family(rec)
    if type(rec) ~= "table" then return "unknown" end
    if rec.family ~= nil then return short_string(rec.family, 44) end
    if rec.action ~= nil then return short_string(rec.action, 44) end
    return short_string(rec.name, 44)
end

local function timing_bucket(rec)
    local source = type(rec) == "table" and tostring(rec.timing_source or rec.timing_confidence or "") or ""
    if source:find("scratchpad", 1, true) or source == "exact" then return "exact" end
    if source:find("kinematic", 1, true) or source == "predicted" then return "predicted" end
    return "heuristic"
end

local function distance_bucket(rec)
    local d = type(rec) == "table" and tonumber(rec.distance) or nil
    if not d or d < 0 then return "unknown" end
    if d < 2.5 then return "near" end
    if d < 6 then return "mid" end
    return "far"
end

local function outcome_kind(result)
    local s = tostring(result or "")
    if s == "blocked" then return "blocked" end
    if s == "damaged" or s == "toughness_absorbed"
        or s == "toughness_absorbed_melee" or s == "toughness_broken" then
        return "hurt"
    end
    return nil
end

local function is_dodge_request(decision)
    local s = tostring(decision or "")
    return s == "dodge-request" or s == "dodge-request-preempt"
        or s == "critical-retry" or s == "slide-fallback" or s == "rear-W-slide"
end

-- NEXT23: a request is not an observed defensive outcome. Both Defense
-- models share this attribution gate; it reads existing Core witnesses only.
local function finite(value)
    return type(value) == "number" and value == value and value >= 0 and value < math.huge
end

local function generation(core, method)
    local clock = core.smart_time
    local fn = clock and clock[method]
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, clock)
    return ok and finite(value) and value or nil
end

local function native_identity(core, rec)
    if type(rec) ~= "table" then return nil, nil end
    local started = rec.action_start_t or rec.started_t
    local action = rec.native_action_name or rec.action_name or rec.action
    if finite(started) and type(action) == "string" and action ~= "" then return action, started end
    -- The real Core scanner carries AiBrain's scratchpad, not the optional
    -- start aliases used by older observer clients. BtMeleeAttackAction gives
    -- every attack an absolute attack_duration; start_time exists only for
    -- multi-hit attacks. Copy its scalar deadline/event/subhit identity. This
    -- is a native identity token, not a reconstructed start timestamp.
    local sp = type(rec.scratchpad) == "table" and rec.scratchpad or nil
    local data = type(rec.action_data) == "table" and rec.action_data or nil
    local leaf = rec.action
    local known_leaf = leaf == "melee_attack" or (type(core._sd_native_melee_leaf23) == "function"
        and core._sd_native_melee_leaf23(leaf))
    if rec.action_known ~= true or not known_leaf or not sp or not data
        or type(sp.attack_event) ~= "string" or not finite(sp.attack_duration) then return nil, nil end
    local event = sp.attack_event
    local timings = data.attack_anim_damage_timings
    local sweeps = data.attack_sweep_damage_timings
    local entry = type(timings) == "table" and timings[event]
        or type(sweeps) == "table" and sweeps[event]
    local durations = data.attack_anim_durations
    if (type(entry) ~= "number" and type(entry) ~= "table")
        or type(durations) ~= "table" or not finite(durations[event]) then return nil, nil end
    local index = sp.multiple_attacks == true and sp.attack_index or 1
    if not finite(index) or index < 1 or index % 1 ~= 0
        or sp.multiple_attacks == true and (type(entry) ~= "table" or entry[index] == nil) then return nil, nil end
    return tostring(leaf) .. "|" .. event .. "|" .. tostring(index), sp.attack_duration
end

local function capture_pending(core, rec, t, action)
    local clock_generation = generation(core, "generation")
    local native_action, native_start = native_identity(core, rec)
    if not finite(t) or not clock_generation or not native_start or not rec.unit
        or rec.alive == false or rec.committed ~= true or rec.target_me ~= true
        or rec.clock_generation ~= nil and rec.clock_generation ~= clock_generation then return nil end
    return {t = t, unit = rec.unit, rec = rec, action = action,
        epoch = core._intent_epoch or 0, clock_generation = clock_generation,
        simulation_generation = generation(core, "simulation_generation"),
        native_action = native_action, native_start = native_start}
end

local function pending_valid(core, pending, attacker, t, outcome)
    if not pending or not finite(t) or t < pending.t or attacker ~= pending.unit
        or pending.epoch ~= (core._intent_epoch or 0)
        or pending.clock_generation ~= generation(core, "generation")
        or pending.simulation_generation ~= generation(core, "simulation_generation") then return false end
    local current = core._threat_cache and core._threat_cache[attacker] or pending.rec
    local action, started = native_identity(core, current)
    if action ~= pending.native_action or started ~= pending.native_start
        or current.alive == false or current.target_me == false then return false end
    if pending.action == "dodge" then
        -- Native state alone could belong to a physical dodge. Use the
        -- existing successful-write pulse counters, never missing damage.
        local requested = core._dodge_request_t
        return core._dodge_request_unit == attacker and finite(requested)
            and math.abs(requested - pending.t) <= 0.05
            and core._dodge_request_native_start146 == pending.native_start
            and ((tonumber(core._dodge_cache_pulses_request) or 0) > 0
                or (tonumber(core._dodge_get_pulses_request) or 0) > 0)
    end
    if core._physical_rmb_held == true then return false end
    local watch = core._sd_block_watch
    local committed = watch and watch.input_committed_at146
    if not watch or not watch.rec or watch.rec.unit ~= attacker
        or watch.owner_epoch146 ~= pending.epoch
        or not finite(watch.armed_t) or math.abs(watch.armed_t - pending.t) > 0.05
        or not finite(watch.request_id146) or not finite(committed)
        or committed < watch.armed_t or committed > t then return false end
    -- A matching hurt report after an actual attempted write can increase
    -- safety lead even if that block never started. A successful block also
    -- needs the existing Core-correlated native-start witness.
    return outcome == "hurt" or (watch.confirmed == true
        and watch.native_observed_after_request146 == true)
end

-- Conservative 95% Wilson lower confidence bound on failures (only confirmed observations).
local function failure_lower_bound(failed, n)
    if n < 1 then return 0 end
    local z = 1.96
    local p = failed / n
    local d = 1 + z*z/n
    return bound((p + z*z/(2*n) - z*math.sqrt((p*(1-p) + z*z/(4*n))/n)) / d, 0, 1)
end

local function context_key(core, rec)
    local profile = core._sg_current_profile_key or core._sg_last_learned_profile_key or "unmatched"
    local key = short_string(profile, 156) .. "|family=" .. attack_family(rec)
        .. "|timing=" .. timing_bucket(rec) .. "|distance=" .. distance_bucket(rec)
    return key:sub(1, 252)
end

local function sanitize_stored(value, revision)
    local db = { version = VERSION, revision = revision, sequence = 0, contexts = {}, summary = {} }
    if type(value) ~= "table" or tonumber(value.version) ~= VERSION
        or tostring(value.revision) ~= revision then return db end
    db.sequence = bound(value.sequence, 0, 1000000000)
    if type(value.summary) == "table" then
        for _, name in ipairs({"block_requests", "confirmed_blocks", "confirmed_hurts", "dodge_requests", "dodge_hurts", "unknown_results"}) do
            db.summary[name] = bound(value.summary[name], 0, 1000000000)
        end
    end
    if type(value.contexts) ~= "table" then return db end
    local count = 0
    for key, context in pairs(value.contexts) do
        if count >= MAX_CONTEXTS then break end
        if type(key) == "string" and #key <= 252 and type(context) == "table" then
            local n = bound(context.n, 0, MAX_EVENTS)
            local b = bound(context.blocked, 0, n)
            local h = bound(context.hurt, 0, n)
            if b + h > n then h = n - b end
            db.contexts[key] = {
                n = n, blocked = b, hurt = h,
                dodge_requests = bound(context.dodge_requests, 0, 1000000),
                dodge_hurts = bound(context.dodge_hurts, 0, 1000000),
                last_sequence = bound(context.last_sequence, 0, 1000000000),
                last_outcome = short_string(context.last_outcome, 32),
            }
            count = count + 1
        end
    end
    return db
end

function M.new(core, defense, settings)
    assert(type(core) == "table", "SmartDefenseLearningModel needs core")
    assert(type(defense) == "table", "SmartDefenseLearningModel needs SmartDefense")
    settings = settings or {}
    local base_key = settings.model_key or MODEL_KEY
    local revision = settings.revision or game_revision()
    local key = base_key
    local ok_base, base = pcall(defense.get, defense, base_key)
    -- Previously an update of LOCAL_CONTENT_REVISION caused a fresh model
    -- to overwrite the existing revision's learned table on the next flush.
    -- Keep the previous schema/key untouched and isolate new game revisions.
    if ok_base and type(base) == 'table' and base.version == VERSION
        and tostring(base.revision) ~= tostring(revision) then
        local rev_tag = short_string(revision, 60):gsub('[^%w_%-]+', '_')
        key = base_key .. '_Revision_' .. rev_tag
    end
    local ok, stored = pcall(defense.get, defense, key)
    local db = sanitize_stored(ok and stored or nil, revision)
    local dirty = false
    local last_save = -SAVE_INTERVAL
    local block_pending = setmetatable({}, {__mode = "k"})
    local dodge_pending = setmetatable({}, {__mode = "k"})
    local counts = 0
    for _ in pairs(db.contexts) do counts = counts + 1 end
    local observed = { confirmed = 0, invalid = 0 }
    local learner = {}

    local function mode()
        if settings.mode == nil and type(defense.is_enabled) == "function" then
            local ok_enabled, enabled = pcall(defense.is_enabled, defense)
            if ok_enabled and enabled == false then return "off" end
        end
        local selected = settings.mode
        if type(selected) == "function" then
            local okmode, value = pcall(selected)
            selected = okmode and value or "observe"
        end
        if selected == nil then
            local okmode, value = pcall(defense.get, defense, "defense_learning_mode")
            selected = okmode and value or nil
        end
        if selected == "off" or selected == "observe" or selected == "adaptive" then return selected end
        -- Match the actual DMF dropdown default, including on first startup
        -- before DMF has persisted the selected value to user_settings.config.
        return "adaptive"
    end

    local function ensure_context(k)
        local p = db.contexts[k]
        if not p then
            if counts >= MAX_CONTEXTS then
                local oldest_key, oldest_seq = nil, math.huge
                for candidate, entry in pairs(db.contexts) do
                    local seq = tonumber(entry.last_sequence) or 0
                    if seq < oldest_seq then oldest_key, oldest_seq = candidate, seq end
                end
                if oldest_key then db.contexts[oldest_key] = nil; counts = counts - 1 end
            end
            p = { n = 0, blocked = 0, hurt = 0, dodge_requests = 0, dodge_hurts = 0,
                last_sequence = 0, last_outcome = "unknown" }
            db.contexts[k] = p
            counts = counts + 1
        end
        db.sequence = db.sequence + 1
        p.last_sequence = db.sequence
        return p
    end

    local function bump(name)
        db.summary[name] = (tonumber(db.summary[name]) or 0) + 1
        dirty = true
    end

    function learner.note_block(rec, t)
        if mode() == "off" or type(rec) ~= "table" or not rec.unit then return end
        local ct = tonumber(t) or now()
        local pending = capture_pending(core, rec, ct, "block")
        if not pending then return end
        pending.key = context_key(core, rec)
        block_pending[rec.unit] = pending
        bump("block_requests")
    end

    function learner.note_dodge(rec, decision, t)
        if mode() == "off" or not is_dodge_request(decision)
            or type(rec) ~= "table" or not rec.unit then return end
        local ct = tonumber(t) or now()
        local pending = capture_pending(core, rec, ct, "dodge")
        if not pending then return end
        local k = context_key(core, rec)
        pending.key = k
        dodge_pending[rec.unit] = pending
        local p = ensure_context(k)
        p.dodge_requests = p.dodge_requests + 1
        bump("dodge_requests")
    end

    function learner.observe_attack(attacker, result, t)
        if mode() == "off" or attacker == nil then return false end
        local outcome = outcome_kind(result)
        if not outcome then
            observed.invalid = observed.invalid + 1
            return false
        end
        local ct = tonumber(t) or now()
        local accepted = false
        local pending = block_pending[attacker]
        if pending then
            block_pending[attacker] = nil
            if ct >= pending.t and ct - pending.t <= PENDING_TTL
                and pending_valid(core, pending, attacker, ct, outcome) then
                local p = ensure_context(pending.key)
                if p.n >= MAX_EVENTS then
                    p.n = math.floor(p.n / 2)
                    p.blocked = math.floor(p.blocked / 2)
                    p.hurt = math.floor(p.hurt / 2)
                end
                p.n = p.n + 1
                p.last_outcome = outcome
                if outcome == "blocked" then
                    p.blocked = p.blocked + 1
                    bump("confirmed_blocks")
                else
                    p.hurt = p.hurt + 1
                    bump("confirmed_hurts")
                end
                observed.confirmed = observed.confirmed + 1
                dirty = true
                accepted = true
                if type(core._sd_trace23) == "function" then
                    pcall(core._sd_trace23, outcome == "blocked" and "BLOCK_CONFIRMED" or "UNKNOWN",
                        pending.rec, "block", outcome == "blocked" and "matching-native-block-report" or "native-player-hurt",
                        {request_id = core._sd_block_watch and core._sd_block_watch.request_id146,
                         native_result = tostring(result), input_committed = true,
                         native_block_started = core._sd_block_watch and core._sd_block_watch.native_observed_after_request146 == true,
                         damage_observed = outcome == "hurt", damage_avoided = "UNKNOWN",
                         perfect_parry = "UNKNOWN", riposte_target = "UNKNOWN"})
                end
            end
        end
        local pending_dodge = dodge_pending[attacker]
        if pending_dodge then
            dodge_pending[attacker] = nil
            if outcome == "hurt" and ct >= pending_dodge.t and ct - pending_dodge.t <= PENDING_TTL
                and pending_valid(core, pending_dodge, attacker, ct, outcome) then
                local p = ensure_context(pending_dodge.key)
                p.dodge_hurts = p.dodge_hurts + 1
                bump("dodge_hurts")
                accepted = true
            end
            -- IMPORTANT: blocked/no-damage never proves a successful dodge.
        end
        return accepted
    end

    -- New model may ONLY add a bounded safety lead. It cannot override a
    -- manual input, the native safety veto or an unobserved attack family.
    function learner.extra_block_lead(rec)
        if mode() ~= "adaptive" or type(rec) ~= "table" then return 0 end
        local p = db.contexts[context_key(core, rec)]
        if not p or p.n < ACTIVE_MIN_SAMPLES or p.hurt < 2 then return 0 end
        local confident_failure_rate = failure_lower_bound(p.hurt, p.n)
        if confident_failure_rate <= 0.08 then return 0 end
        return bound((confident_failure_rate - 0.08) * 0.050, 0, MAX_EXTRA_BLOCK_LEAD)
    end

    function learner.flush(force, t)
        if not dirty then return false end
        local ct = tonumber(t) or now()
        if not force and ct - last_save < SAVE_INTERVAL then return false end
        local okset, err = pcall(defense.set, defense, key, db)
        if not okset then
            if type(core.warning) == "function" then
                core:warning("SmartDefenseLearningModel save error: %s", tostring(err))
            end
            return false
        end
        last_save = ct
        dirty = false
        return true
    end

    function learner.reset_pending()
        block_pending = setmetatable({}, {__mode = "k"})
        dodge_pending = setmetatable({}, {__mode = "k"})
    end

    function learner.summary()
        return {
            schema = VERSION, revision = revision, mode = mode(),
            contexts = counts, events = observed.confirmed, unknown = observed.invalid,
            saved = not dirty,
            confirmed_blocks = tonumber(db.summary.confirmed_blocks) or 0,
            confirmed_hurts = tonumber(db.summary.confirmed_hurts) or 0,
            dodge_requests = tonumber(db.summary.dodge_requests) or 0,
            dodge_hurts = tonumber(db.summary.dodge_hurts) or 0,
        }
    end

    function learner.export_table()
        -- Returns copyable pure Lua primitives/tables (no engine userdata).
        -- Caller should serialize with an approved external interface if needed.
        local out = sanitize_stored(db, revision)
        out.schema_name = MODEL_KEY
        return out
    end

    return learner
end

function M.install(core)
    assert(type(core) == "table", "SmartCombatCore unavailable")
    local defense = get_mod("SmartDefense")
    assert(defense, "SmartDefense required for learning model")
    local learner = M.new(core, defense)
    core._defense_learning = learner
    core._sd_learning_capture_next23 = function(rec, t, action)
        return capture_pending(core, rec, t, action)
    end
    core._sd_learning_valid_next23 = function(pending, attacker, t, outcome)
        return pending_valid(core, pending, attacker, t, outcome)
    end
    -- Existing feature adapter is installed before all-mods-loaded/M.install.
    -- No input hook, epoch change or cancellation of another feature's lease.
    local prior_disabled = core._smart_feature_disabled
    if type(prior_disabled) == "function" then
        core._smart_feature_disabled = function(name, ...)
            if name == "SmartDefense" then
                learner.reset_pending()
                core._v44_block_attempts = setmetatable({}, {__mode = "k"})
                core._sd_block_watch = nil
                core._sg_block_pending = nil
                core._sms_native_block_witness146 = nil
                core._sms_native_block_plan146 = nil
                core._sms_rear_counter14616 = nil
                core._pending_block_unit = nil
                core._pending_block_owner18 = nil
                core._pending_block_until = 0
                core._block_rearm_after = 0
                core._block_hold_reason = nil
                core._block_reason = nil
                core._block_pulse_was_active = false
                -- The existing disabler ownership recheck recomputes the
                -- aggregate veto from these Defense-owned deadlines. Clear
                -- their sources as well as the aggregate on feature disable.
                core._v47_hard_veto_deadlines = {}
                core._v47_hard_veto_until = 0
                core._v47_other_veto_until = 0
                core._v47_block_veto134=0;core._v47_pending_veto134=0;core._v47_independent_veto134=0
                core._v47_last_ownership_check_t = nil
            end
            return prior_disabled(name, ...)
        end
    end
    defense.defense_learning_summary = learner.summary
    defense.defense_learning_export = learner.export_table

    local prior_request = core._v44_note_block_request
    if type(prior_request) == "function" then
        core._v44_note_block_request = function(rec)
            local result = prior_request(rec)
            local ok, err = pcall(learner.note_block, rec)
            if not ok and type(core.warning) == "function" then
                core:warning("SmartDefense learning observation skipped: %s", tostring(err))
            end
            return result
        end
    end

    local prior_dodge = core._sd_note_dodge_decision
    if type(prior_dodge) == "function" then
        core._sd_note_dodge_decision = function(rec, decision, t)
            local result = prior_dodge(rec, decision, t)
            pcall(learner.note_dodge, rec, decision, t)
            return result
        end
    end

    core._defense_learning_observe_result = function(attacker, result)
        local ok, accepted = pcall(learner.observe_attack, attacker, result)
        if not ok and type(core.warning) == "function" then
            core:warning("SmartDefense learning outcome skipped: %s", tostring(accepted))
        end
        return ok and accepted == true
    end

    local prior_bias = core._v44_family_bias
    if type(prior_bias) == "function" then
        core._v44_family_bias = function(rec)
            local original = prior_bias(rec)
            local ok, extra = pcall(learner.extra_block_lead, rec)
            if not ok then return original end
            return bound((tonumber(original) or 0) + extra, -0.025, MAX_EFFECTIVE_FAMILY_BIAS)
        end
    end

    local prior_flush = core._sg_flush_profiles
    if type(prior_flush) == "function" then
        core._sg_flush_profiles = function(force)
            local result = prior_flush(force)
            learner.flush(force == true)
            if force == true then learner.reset_pending() end
            return result
        end
    end

    if type(core.info) == "function" then
        core:info("SmartDefenseLearningModel v1 ready: online contextual outcomes, bounded and persistent")
    end
    return learner
end

return M
