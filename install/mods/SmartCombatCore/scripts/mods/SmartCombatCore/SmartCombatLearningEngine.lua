-- Smart Family 4.7.10.39: bounded, persistent online learning for all six modules.
-- Every outcome is labelled. An issued action is never automatically a hit or a success.
-- No additional native input hooks, file writes, or network calls.
local M = {}
local FEATURES = {"SmartDefense", "SmartMelee", "SmartAiming", "SmartAbilities", "SmartSupport", "SmartPetCommander", "SmartCombatCore"}
local MAX_CONTEXTS, MAX_ACTIONS, MAX_EVENTS = 240, 12, 4096
local STORE_INTERVAL = 20
local tactical_proofs={io_useful_native_melee44='SmartMelee',io_ack_owned_companion45='SmartPetCommander',
    native_block='SmartDefense',native_player_hurt='SmartDefense',server_med_benefit='SmartSupport',
    native_ability_specific_damage_report='SmartAbilities'}
local reliability_proofs={native_execution_only='SmartAbilities',native_resource_only='SmartAbilities',
    native_resource_veto='SmartAbilities',native_crate_placement='SmartSupport',native_stimm_accepted='SmartSupport'}
local function proof_scope(name,action,proof)
    if tactical_proofs[proof]==name then return 'tactical' end
    if reliability_proofs[proof]==name then return 'execution' end
    if name=='SmartSupport' and action=='med_lockout_overrun'
        and proof=='native_med_transaction_duration' then return 'timing' end
    if ((name=='SmartAiming' and action=='tracking_speed')
        or (name=='SmartMelee' and action=='melee_tracking_speed19'))
        and (proof=='angular_oscillation_proxy' or proof=='angular_undertracking_proxy') then return 'angular' end
    return nil
end
local function number(v, fallback)
    v = tonumber(v)
    if not v or v ~= v or v == math.huge or v == -math.huge then return fallback end
    return v
end
local function clamp(v, lo, hi)
    return math.max(lo, math.min(hi, number(v, lo)))
end
local function epoch()
    local m = rawget(_G, "Managers")
    local t = m and m.time
    if t and type(t.time) == "function" then
        local ok, value = pcall(t.time, t, "main")
        if ok and type(value) == "number" then return value end
    end
    return 0
end
local function safe(value, cap)
    local s = tostring(value or "unknown"):gsub("[^%w_%.%-%+]+", "_")
    return s:sub(1, cap or 36)
end
-- Stable, non-cryptographic pseudonym for gear/build identity. Raw IDs never
-- enter exportable contexts; no user or account information is collected.
local function signature(value)
    local h = 5381
    local s = tostring(value or "unknown")
    for i = 1, math.min(#s, 512) do h = (h * 33 + string.byte(s, i)) % 2147483647 end
    return tostring(h)
end
local function bucket(value, thresholds)
    value = tonumber(value)
    if not value then return "unknown" end
    for i = 1, #thresholds do
        if value < thresholds[i] then return tostring(i) end
    end
    return tostring(#thresholds + 1)
end
local function revision()
    return safe(rawget(_G, "LOCAL_CONTENT_REVISION") or "unknown", 40)
end
local function context(parts)
    if type(parts) ~= "table" then return safe(parts, 154) end
    local keys, out = {}, {}
    for k in pairs(parts) do
        if type(k) == "string" then keys[#keys + 1] = k end
    end
    table.sort(keys)
    for _, k in ipairs(keys) do
        out[#out + 1] = safe(k, 18) .. "=" .. safe(parts[k], 42)
    end
    return table.concat(out, "|"):sub(1, 174)
end
local function blank()
    return { schema = 1, serial = 0, observations = 0, unknown = 0,
        revision_last = revision(), contexts = {}, metrics = {} }
end
local function validate(raw)
    local clean = blank()
    if type(raw) ~= "table" or raw.schema ~= 1 then return clean end
    clean.serial = clamp(raw.serial, 0, 1000000000)
    clean.observations = clamp(raw.observations, 0, 1000000000)
    clean.unknown = clamp(raw.unknown, 0, 1000000000)
    clean.revision_last = safe(raw.revision_last, 40)
    if type(raw.metrics) == "table" then
        for k, v in pairs(raw.metrics) do
            if type(k) == "string" and #k <= 64 then
                clean.metrics[k] = clamp(v, 0, 1000000000)
            end
        end
    end
    local nctx = 0
    if type(raw.contexts) == "table" then
        for k, v in pairs(raw.contexts) do
            if nctx >= MAX_CONTEXTS then break end
            if type(k) == "string" and #k <= 220 and type(v) == "table"
                and type(v.actions) == "table" then
                local c = {last = clamp(v.last, 0, 1000000000), actions = {}}
                local nacts = 0
                for action, a in pairs(v.actions) do
                    if nacts >= MAX_ACTIONS then break end
                    if type(action) == "string" and #action <= 68 and type(a) == "table" then
                        local n = clamp(a.n, 0, MAX_EVENTS)
                        c.actions[action] = { n = n,
                            sum = clamp(a.sum, -MAX_EVENTS, MAX_EVENTS),
                            success = clamp(a.success, 0, MAX_EVENTS),
                            failure = clamp(a.failure, 0, MAX_EVENTS),
                            bad_streak = clamp(a.bad_streak, 0, 1000000),
                            pause_until = clamp(a.pause_until, 0, 1000000),
                            verified_n146=clamp(a.verified_n146,0,MAX_EVENTS),
                            verified_sum146=clamp(number(a.verified_sum146,0),-MAX_EVENTS,MAX_EVENTS),
                            verified_bad146=clamp(a.verified_bad146,0,1000000),
                            verified_pause146=clamp(a.verified_pause146,0,1000000),
                            last = clamp(a.last, 0, 1000000000) }
                        nacts = nacts + 1
                    end
                end
                clean.contexts[k] = c
                nctx = nctx + 1
            end
        end
    end
    return clean
end

function M.new(core, settings)
    settings = settings or {}
    local rev = settings.revision or revision()
    local clock = settings.now or epoch
    local models, state = {}, {}
    for _, name in ipairs(FEATURES) do
        local owner = (settings.owners and settings.owners[name]) or get_mod(name)
        assert(owner and type(owner.get) == "function" and type(owner.set) == "function",
            "SmartLearning missing DMF storage for " .. name)
        local key = name .. "_AdaptiveExperience_Evidence45"
        local ok, loaded = pcall(owner.get, owner, key)
        models[name] = { owner = owner, key = key, db = validate(ok and loaded or nil),
            dirty = false, last_save = -STORE_INTERVAL, contexts_count = 0 }
        for _ in pairs(models[name].db.contexts) do
            models[name].contexts_count = models[name].contexts_count + 1
        end
    end
    local pending = { melee = nil, shot = nil, pet = nil, defense = setmetatable({}, {__mode='k'}) }
    local api = {}
    api.features = FEATURES
    api.bucket = bucket
    api.context = context
    api.signature = signature

    local function exists(name)
        return models[name]
    end
    local function key_with_revision(ctx)
        return "rev=" .. safe(rev, 40) .. "|" .. context(ctx)
    end
    local function evict_one(m)
        local oldest, sequence
        for key, value in pairs(m.db.contexts) do
            if not sequence or value.last < sequence then oldest, sequence = key, value.last end
        end
        if oldest then m.db.contexts[oldest] = nil; m.contexts_count = m.contexts_count - 1 end
    end
    local function entry(m, ctx, action)
        local k = key_with_revision(ctx)
        local c = m.db.contexts[k]
        if not c then
            if m.contexts_count >= MAX_CONTEXTS then evict_one(m) end
            c = { last = 0, actions = {} }
            m.db.contexts[k] = c
            m.contexts_count = m.contexts_count + 1
        end
        action = safe(action, 68)
        local a = c.actions[action]
        if not a then
            local n = 0
            for _ in pairs(c.actions) do n = n + 1 end
            if n >= MAX_ACTIONS then
                local oldest, seq
                for id, v in pairs(c.actions) do
                    if not seq or v.last < seq then oldest, seq = id, v.last end
                end
                if oldest then c.actions[oldest] = nil end
            end
            a = { n = 0, sum = 0, success = 0, failure = 0,
                bad_streak = 0, pause_until = 0, last = 0 }
            c.actions[action] = a
        end
        m.db.serial = m.db.serial + 1
        c.last, a.last = m.db.serial, m.db.serial
        return a
    end
    local function metric(m, name)
        m.db.metrics[name] = (m.db.metrics[name] or 0) + 1
        m.dirty = true
    end
    function api.note(name, label)
        local m = exists(name)
        if m then metric(m, safe(label, 64)) end
    end
    function api.observe(name, ctx, action, reward, proof)
        local m = exists(name)
        if not m then return false end
        -- proof must be a named native observation, never a missing-damage guess.
        local scope=type(proof)=='string' and proof_scope(name,action,proof) or nil
        if not scope then
            m.db.unknown = m.db.unknown + 1
            m.dirty = true
            return false
        end
        reward = number(reward, nil)
        if not reward then
            m.db.unknown = m.db.unknown + 1
            m.dirty = true
            return false
        end
        if scope=='execution' then
            metric(m,'execution_'..safe(proof,48))
            return true -- observed reliability; no tactical reward or Core success
        end
        local a = entry(m, ctx, action)
        local vn=number(a.verified_n146,0);local vs=number(a.verified_sum146,0)
        if vn>=MAX_EVENTS then vn=math.floor(vn/2);vs=vs/2 end
        local valid_reward=clamp(reward,-1,1)
        a.verified_n146=vn+1;a.verified_sum146=vs+valid_reward
        if valid_reward<0 then
            a.verified_bad146=(a.verified_bad146 or 0)+1
            if a.verified_bad146>=3 then a.verified_pause146=a.verified_n146+8 end
        elseif valid_reward>0 then a.verified_bad146=0 end
        if a.n >= MAX_EVENTS then
            a.n = math.floor(a.n / 2)
            a.sum = a.sum / 2
            a.success = math.floor(a.success / 2)
            a.failure = math.floor(a.failure / 2)
        end
        reward = clamp(reward, -1, 1)
        a.n = a.n + 1
        a.sum = clamp(a.sum + reward, -MAX_EVENTS, MAX_EVENTS)
        if reward > 0 then
            a.success = a.success + 1
            a.bad_streak = 0
        elseif reward < 0 then
            a.failure = a.failure + 1
            a.bad_streak = (a.bad_streak or 0) + 1
            if a.bad_streak >= 3 then
                -- Per-context automatic rollback: use original deterministic
                -- algorithm until eight fresh, confirmed trials accumulate.
                a.pause_until = a.n + 8
                metric(m, 'adaptive_rollback')
            end
        end
        m.db.observations = m.db.observations + 1
        metric(m, "proof_" .. safe(proof, 48))
        -- Core learns from the same confirmed, labelled results. Its separate
        -- model can evaluate how feature-level scheduling performs, but never
        -- overrides manual input or hard defensive priority to explore.
        if scope=='tactical' and name ~= 'SmartCombatCore' then
            local coordinator = exists('SmartCombatCore')
            if coordinator then
                local ar = entry(coordinator, {feature = name, action = action}, 'confirmed_outcome')
                if ar.n >= MAX_EVENTS then
                    ar.n = math.floor(ar.n / 2)
                    ar.sum = ar.sum / 2
                    ar.success = math.floor(ar.success / 2)
                    ar.failure = math.floor(ar.failure / 2)
                end
                local vn=number(ar.verified_n146,0);local vs=number(ar.verified_sum146,0)
                if vn>=MAX_EVENTS then vn=math.floor(vn/2);vs=vs/2 end
                ar.verified_n146=vn+1;ar.verified_sum146=vs+reward
                ar.n = ar.n + 1
                ar.sum = clamp(ar.sum + reward, -MAX_EVENTS, MAX_EVENTS)
                if reward > 0 then ar.success = ar.success + 1
                elseif reward < 0 then ar.failure = ar.failure + 1 end
                coordinator.db.observations = coordinator.db.observations + 1
                metric(coordinator, 'proof_' .. safe(proof, 48))
            end
        end
        return true
    end
    local last_core_claim = {}
    function api.core_owner_claim(owner)
        -- Bound observation frequency on held inputs to avoid per-frame writes.
        -- Ownership is execution evidence, not proof of tactical success.
        local name = safe(owner, 36)
        local t = clock()
        if t - (last_core_claim[name] or -100) < 0.5 then return end
        last_core_claim[name] = t
        api.note('SmartCombatCore', 'owner_' .. name)
    end
    function api.extra_safe_margin(name, ctx, action, maximum)
        local opinion = api.expected(name, ctx, action)
        -- Only increase safety margins on confirmed overruns. Never shorten
        -- defensive or healing windows using sparse observations.
        return clamp(maximum or 0.30, 0, 0.35) * math.max(0, opinion)
    end
    function api.expected(name, ctx, action)
        local m = exists(name)
        if not m then return 0, 0 end
        local c = m.db.contexts[key_with_revision(ctx)]
        local a = c and c.actions[safe(action, 68)]
        local fresh=a and number(a.verified_n146,0) or 0
        if not a or fresh<1 then return 0,0 end
        if (name=="SmartMelee" or name=="SmartAiming" or name=="SmartPetCommander" or name=="SmartAbilities") and fresh<8 then return 0,fresh end
        if fresh<(a.verified_pause146 or 0) then return 0,fresh end
        -- Bayesian prior at zero, no fictitious unobserved successes.
        local value = clamp(number(a.verified_sum146,0) / (fresh + 8), -1, 1)
        return value, fresh
    end
    function api.defensive_block_lead_opinion(ctx)
        -- Protective exception to generic rollback. A run of failed native
        -- blocks must NOT make protection less responsive; this API returns
        -- only the negative evidence used to increase a safety margin.
        local m = exists('SmartDefense')
        local c = m and m.db.contexts[key_with_revision(ctx)]
        local a = c and c.actions.block
        local fresh=a and number(a.verified_n146,0) or 0
        local sum=a and number(a.verified_sum146,0) or 0
        if fresh<3 or sum>=0 then return 0,fresh end
        return math.max(-1,sum/(fresh+8)),fresh
    end
    function api.adjust(name, ctx, action, baseline, max_fraction)
        local value = number(baseline, nil)
        if not value then return baseline end
        local opinion = api.expected(name, ctx, action)
        local fraction = clamp(max_fraction or 0.08, 0, 0.10)
        return value * (1 + fraction * opinion)
    end
    function api.rank(name, ctx, action, baseline, max_delta)
        local value = number(baseline, nil)
        if not value then return baseline end
        local opinion = api.expected(name, ctx, action)
        return value + clamp(max_delta or 3, 0, 5) * opinion
    end
    function api.flush(force)
        local t = clock()
        local any = false
        for _, name in ipairs(FEATURES) do
            local m = models[name]
            if m.dirty and (force or t - m.last_save >= STORE_INTERVAL) then
                m.db.revision_last = rev
                local ok, err = pcall(m.owner.set, m.owner, m.key, m.db, false)
                if ok and err~=false then m.last_save = t; m.dirty = false; any = true
                elseif core and type(core.warning) == "function" then
                    core:warning("SmartLearning save failed for %s: %s", name, tostring(err))
                end
            end
        end
        return any
    end
    function api.summary()
        local out = {}
        for _, name in ipairs(FEATURES) do
            local m = models[name]
            out[name] = { observations = m.db.observations, unknown = m.db.unknown,
                contexts = m.contexts_count, revision = rev, dirty = m.dirty,
                metrics = m.db.metrics }
        end
        return out
    end
    function api.export_data()
        local out = { format = "SmartCombatLearning", schema = 1, game_revision = rev,
            modpack = "NEXT45", evidence_epoch = "Evidence45", models = {} }
        for _, name in ipairs(FEATURES) do
            -- Only serializable values. No user identifiers, player names or engine objects.
            out.models[name] = models[name].db
        end
        return out
    end
    function api.cancel_pending146()
        pending = { melee = nil, shot = nil, pet = nil, defense = setmetatable({}, {__mode='k'}) }
    end

    function api.reset_pending() api.cancel_pending146() end

    -- Player melee: proposed combo is NOT evidence. Wait for actual native action
    -- and a matching server attack report. Unknown outcomes are never losses.
    function api.melee_proposed(ctx, choice)
        if type(choice) ~= "table" or type(choice.first) ~= "table" then return end
        local t = clock()
        if pending.melee and pending.melee.started and t <= pending.melee.expires then return end
        local target = ctx.targets and ctx.targets[1]
        local first = choice.first_prediction or {}
        pending.melee = { ctx = { weapon = ctx.template_name, armor = ctx.armor_type,
            distance = bucket(ctx.target_distance or (target and target.distance), {2, 3, 5, 8}),
            shape = first.shape }, action = choice.first.action_name,
            target = target and target.unit, created = t, expires = t + 1.7,
            expected_damage = number(first.expected, 0), started = false,impact_meta17=choice._impact17 }
        api.note("SmartMelee", "plans")
    end
    function api.melee_started(action)
        local p = pending.melee
        if p and clock()>=p.created and clock() <= p.expires and safe(action, 68) == safe(p.action, 68) then
            if not p.started and p.impact_meta17 and api.impact then
                local m=p.impact_meta17
                p.impact17=api.impact.compare('SmartMelee',p.target,m.before,m.after,{native=true,applied=m.applied,
                    before_ttk=m.before_ttk,after_ttk=m.after_ttk,comparable_pool='first_action_of_sampled_plan',await_outcome=true,ttl=1.5})
            end
            p.started = true
            p.expires = clock() + 1.25
            api.note("SmartMelee", "native_action_started")
        end
    end
    function api.aim_shot(unit, weapon, distance, zone)
        -- Confirmed ammo/shot timestamp, not yet a hit or a miss.
        pending.shot = { target = unit, weapon = weapon,
            ctx = { weapon = weapon, distance = bucket(distance, {6, 14, 28, 45}),
                zone = zone }, created=clock(), expires = clock() + 0.85 }
        api.note("SmartAiming", "native_shots")
    end
    function api.pet_order(unit, target_name, distance)
        pending.pet = { target = unit, ctx = { breed = target_name,
            distance = bucket(distance, {4, 10, 20, 35}) }, created=clock(), expires = clock() + 10 }
        api.note("SmartPetCommander", "native_order_requests")
    end
    function api.pet_hit(target, damage, source_confirmed)
        local p = pending.pet
        if not p or clock()<p.created or clock() > p.expires or target ~= p.target or source_confirmed ~= true then return end
        if number(damage, 0) > 0 then
            api.note("SmartPetCommander", "legacy_pet_damage_without_ack_certificate")
            pending.pet = nil
        end
    end
    function api.attack_report(victim, attacker, weakspot, damage, result, attack_type, own_unit, evidence)
        if not own_unit or attacker~=own_unit or not evidence or evidence.origin~='AUTO_NATIVE_SWEEP_CORRELATED'
            or not evidence.primary or evidence.positive~=true or evidence.enemy~=true then return end
        local intent=evidence.intent
        if type(intent)~='table' or intent.event_id~=evidence.action_id or intent.target~=victim
            or intent.action~=evidence.action_name or intent.learned44 or not intent.learning44 then return end
        -- When the build-specific OutcomeBridge owns this forecast, only its
        -- closed native sweep may train the damage correction for that action.
        local p=pending.melee
        local pending_matches=p and p.target==victim and p.action==intent.action and p.ctx.weapon==intent.template
        if intent.outcome22 then
            if pending_matches then pending.melee=nil end
            return
        end
        local useful=number(evidence.useful,nil);local expected=number(intent.learning44.expected,nil)
        -- Compare a PRIMARY observation with the primary forecast, not group cleave.
        -- IO health is an estimate; cap the forecast only on a valid known HP witness.
        local hp=number(evidence.health_before,nil)
        if expected and hp and hp>0 then expected=math.min(expected,hp) end
        if not useful or useful<0 or not expected or expected<=0 then return end
        intent.learned44=true
        local ctx={weapon=intent.template,armor=intent.armor,
            distance=bucket(intent.distance,{2,3,5,8}),shape=intent.learning44.shape or intent.shape}
        local ratio=clamp(useful/expected,0,3)
        api.observe('SmartMelee',ctx,intent.action,clamp(0.50*(ratio-1),-0.5,0.5),'io_useful_native_melee44')
        if pending_matches then pending.melee=nil end
    end
    function api.defense_request(rec, action)
        if type(rec) ~= "table" or not rec.unit then return end
        pending.defense[rec.unit] = {
            ctx = { family = rec.family or rec.action or rec.name,
                distance = bucket(rec.distance, {2.5, 6}),
                profile_sig = signature(core._sg_current_profile_key) },
            action = action, created=clock(), expires = clock() + 1.15 }
        if api.impact and action=='block' and type(rec._learning_lead17)=='number' then
            local lead=rec._learning_lead17
            pending.defense[rec.unit].impact17=api.impact.compare('SmartDefense',tostring(rec.unit)..'|'..tostring(rec.family or rec.action),
                'lead_0.00000',string.format('lead_%.5f',lead),{applied=math.abs(lead)>1e-7,lead_ms=lead*1000,
                    comparable_pool='block_timing_request',await_outcome=true,ttl=1.3})
        elseif api.impact then api.impact.note('SmartDefense','request_without_timing_comparison') end
    end
    function api.defense_result(attacker, result)
        local p = pending.defense[attacker]
        if not p or clock()<p.created or clock() > p.expires then return end
        if result == "blocked" then
            if p.action == "block" then
                api.observe("SmartDefense", p.ctx, p.action, 0.65, "native_block")
                if api.impact and p.impact17 then api.impact.resolve(p.impact17,'blocked','native-player-block') end
                pending.defense[attacker] = nil
            end
        elseif result == "damaged" or result == "toughness_absorbed"
            or result == "toughness_absorbed_melee" or result == "toughness_broken" then
            api.observe("SmartDefense", p.ctx, p.action, -0.8, "native_player_hurt")
            if api.impact and p.impact17 then api.impact.resolve(p.impact17,'hurt','native-player-damage') end
            pending.defense[attacker] = nil
        end
        -- No "successful dodge" inference from missing damage.
    end
    return api
end
return M
