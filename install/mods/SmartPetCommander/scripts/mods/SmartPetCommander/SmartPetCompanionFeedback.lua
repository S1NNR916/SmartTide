-- HOTFIX9: bounded, native-observation-based feedback for auto companion orders.
-- Sent != accepted; replicated target acquired != damaged enemy. Unknown outcomes
-- never count as a failure. Rescue tier remains an inviolable skip exception.
local M = {}

local function finite_time(t)
    return type(t)=="number" and t==t and t>=0 and t<math.huge
end

local function acquired(native_target, expected)
    return native_target ~= nil and expected ~= nil and native_target == expected
end
M.acquired = acquired

function M.install(mod, deps)
    local HISTORY_LIMIT = 24
    local ACQUIRE_TIMEOUT = 2.60
    local HIT_TIMEOUT_AFTER_ACK = 3.50
    local MAX_ORDER_AGE = 6.20
    local Response73=type(mod.io_dofile)=='function'
        and mod:io_dofile('SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetResponse') or nil
    -- Strict DMF runtimes have io_dofile; lean offline stubs don't. Keep the
    -- old fixed timeout and counters in the latter, without modifying gameplay.
    mod._pet_response73=Response73 and Response73.new() or {
        ack=function() end, hit=function() end, unknown=function() end,
        ack_timeout=function() return 2.60 end,
        summary=function() return {acked=0,hits=0,slow=0,unverified=0,max_p90=0,hit_p90=0} end,
        reset=function() end,
    }

    local function learning()
        local ok, core = pcall(get_mod, "SmartCombatCore")
        local api = ok and core and core.smart_api
        if not api or type(api.learning) ~= "function" then return nil end
        local ok_l, result = pcall(api.learning, api)
        return ok_l and result or nil
    end

    local function note(label)
        local l = learning()
        if l and type(l.note) == "function" then
            pcall(l.note, "SmartPetCommander", label)
        end
    end

    local function count(key)
        mod._pet_feedback_counters = mod._pet_feedback_counters or {}
        mod._pet_feedback_counters[key] = (mod._pet_feedback_counters[key] or 0) + 1
    end

    local function remember(sample, result, t)
        local hist = mod._pet_order_history or {}
        mod._pet_order_history = hist
        hist[#hist + 1] = {
            id=sample.id, kind=sample.kind, breed=sample.name,
            target_id=sample.target_id, rescue_tier=sample.rescue_tier,
            sent_t=sample.sent_t, acquired_t=sample.acquired_t,
            whistle_t=sample.whistle_t, native_ack_source=sample.native_ack_source,
            report_id=sample.report_id44,useful=sample.useful44,overkill=sample.overkill44,
            time_domain="main", clock_generation=sample.clock_generation,
            repeats=sample.retransmissions, finished_t=t, result=result,
        }
        if #hist > HISTORY_LIMIT then table.remove(hist, 1) end
        count(result)
    end

    local function finish(sample, result, t)
        if not sample then return end
        local l=learning();local impact=l and l.impact
        if impact and sample.impact17 then
            local label=result=='context_clock_invalid' and 'unknown'
                or (result=='ack_and_target_damaged' or result=='target_damaged_no_ack') and result
                or sample.acquired_t and 'native_ack_no_attributable_damage' or 'unknown'
            impact.resolve(sample.impact17,label,'native-companion-observation',{damage=sample.damage17})
        end
        if result=='target_unverified_timeout' or result=='whistle_only_timeout' then
            mod._pet_response73:unknown()
        end
        remember(sample, result, t)
        if mod._pet_order_sample == sample then mod._pet_order_sample = nil end
    end

    function mod._pet_native_order_sent(pending, ctx)
        if not pending or pending.source ~= "auto" or not ctx or not ctx.companion
            or not ALIVE[ctx.companion] then return end
        local t=deps.now()
        if not finite_time(t) then count("clock_unavailable");return end
        mod._pet61_kind=ctx.kind
        local previous=mod._pet_order_sample
        -- Reissued commands for the same in-flight target are NOT separate
        -- independent samples. Avoid repeatedly counting them as successes.
        if previous and previous.target == pending.unit and
            previous.companion == ctx.companion and previous.kind == ctx.kind and
            t < previous.deadline then
            local native_still_on_target=true
            if previous.acquired_t then
                local ok,native_id=pcall(deps.companion_target_id,ctx.companion)
                native_still_on_target=ok and acquired(native_id,previous.target_id)
            end
            if native_still_on_target then
                previous.retransmissions=(previous.retransmissions or 0)+1
                count("repeat_same_target")
                return
            end
            -- Pet changed native target after a previous ACK: a reissue is
            -- a NEW attempt, not an indefinitely merged duplicate.
        end
        if previous then
            -- Explicit supersession, not an inferred missed attack.
            finish(previous, "superseded", t)
        end
        local target_id
        local ok_id, id=pcall(deps.unit_id, pending.unit)
        if ok_id then target_id=id end
        mod._pet_order_serial=(mod._pet_order_serial or 0)+1
        mod._pet_order_sample={
            id=mod._pet_order_serial, target=pending.unit,
            target_id=target_id, name=pending.name, dist=pending.dist,
            kind=ctx.kind, companion=ctx.companion,
            rescue_tier=pending.rescue_tier or 0,
            sent_t=t, deadline=t+math.max(ACQUIRE_TIMEOUT,mod._pet_response73:ack_timeout(ctx.kind)),
            clock_generation=mod._pet_clock_generation_next21,
            state="sent", acquired_t=nil, whistle_t=nil, native_ack_source=nil,
            score=tonumber(pending.score) or 0, retransmissions=0,
        }
        local choice=mod._impact_pet_choice17;local l=learning();local impact=l and l.impact
        if impact and choice and choice.unit==pending.unit and t-choice.t>=0 and t-choice.t<=1.1 then
            local m=choice.meta
            mod._pet_order_sample.impact17=impact.compare('SmartPetCommander',pending.unit,m.before,m.after,
                {native=true,applied=m.applied,await_outcome=true,ttl=7,comparable_pool='native_auto_order'})
        elseif impact then impact.note('SmartPetCommander','order_without_comparison') end
        count("orders_sent")
        note("auto_pet_order_sent")
    end

    -- The actual client-observable whistle is only evidence that the command
    -- target reached the dog tag manager; it is NOT proof of movement or damage.
    function mod._pet_order_hold96(next_target,next_score,urgent,decoy,now)
        local sample=mod._pet_order_sample
        if not sample or sample.kind ~= "dog" or sample.companion == nil
            or now < sample.sent_t or now >= sample.deadline then return false end
        if urgent == true or decoy == true then return false end
        local age=now-sample.sent_t
        if sample.target == next_target then
            -- A native dog whistle can take time to turn into actual movement.
            -- Let the first command settle without interrupting the dog's AI.
            return sample.acquired_t ~= nil or
                age < (sample.whistle_t and 2.40 or 1.80)
        end
        if age < 1.10 and (tonumber(next_score) or 0) < sample.score+18 then
            -- Do not replace a valuable in-flight order with a trivial target hop.
            return true
        end
        return false
    end

    -- Called only from independently verified companion damage reports.
    -- A matching damage report is OBSERVED, not proof the order caused it.
    function mod._pet_observed_companion_hit(attacked_unit, damage, evidence)
        local sample=mod._pet_order_sample
        if not sample or not attacked_unit or sample.target ~= attacked_unit then return end
        local current_id_ok,current_id=pcall(deps.unit_id,attacked_unit)
        if not current_id_ok or current_id==nil or current_id~=sample.target_id then return end
        if evidence and (evidence.attacker~=sample.companion or evidence.victim~=attacked_unit) then return end
        local t=deps.now()
        -- A shared-clock read may revoke this captured ticket on an epoch reset.
        if mod._pet_order_sample~=sample then count("stale_observation");return end
        if not finite_time(t) or t<sample.sent_t or (sample.acquired_t and t<sample.acquired_t)
            or (sample.clock_generation~=nil and mod._pet_clock_generation_next21~=nil
                and sample.clock_generation~=mod._pet_clock_generation_next21) then
            finish(sample,"context_clock_invalid",nil);return
        end
        local observed_at = t
        if evidence then observed_at = evidence.t end
        if not finite_time(observed_at) or observed_at<sample.sent_t
            or observed_at>t or observed_at-sample.sent_t>MAX_ORDER_AGE
            or t>=sample.deadline then return end
        local d=tonumber(damage)
        if d and d==d and d > 0 and d<math.huge then
            -- Reports received before ACK must never become new post-ACK
            -- observations on replay. Bound storage per physical order.
            if evidence and finite_time(evidence.id) then
                sample.seen_reports48=sample.seen_reports48 or {}
                if sample.seen_reports48[evidence.id] then return end
                if (sample.report_count48 or 0)>=32 then return end
                sample.seen_reports48[evidence.id]=true
                sample.report_count48=(sample.report_count48 or 0)+1
            end
            sample.damage17=d
            if evidence then sample.report_id44=evidence.id;sample.useful44=evidence.useful;sample.overkill44=evidence.overkill end
            if sample.acquired_t and observed_at>=sample.acquired_t then
                mod._pet_response73:hit(sample.kind,observed_at-sample.acquired_t,d)
                count("native_ack_then_hit")
                note("pet_native_order_target_damaged")
                -- The hit closes the observed response window. Native target
                -- ACK does not identify the attack that produced the report,
                -- so this cannot train the automatic-order choice policy.
                finish(sample,"ack_and_target_damaged",t)
                return true
            else
                -- Exact pet damage without replicated target acknowledgement;
                -- record it separately rather than fabricating native ACK.
                note("pet_target_damage_without_ack")
                -- Keep the original bounded ACK deadline; a pre-ACK hit may
                -- belong to the previous autonomous order. Do not reward it
                -- after a late ACK, nor discard the pending command yet.
                sample.pre_ack_damage48=d
                sample.damage17=nil;sample.report_id44=nil;sample.useful44=nil;sample.overkill44=nil
            end
        end
    end

    function mod._pet_native_feedback_tick(t, ctx)
        local sample=mod._pet_order_sample
        if not sample then return end
        if not finite_time(t) or t<sample.sent_t
            or (sample.clock_generation~=nil and mod._pet_clock_generation_next21~=nil
                and sample.clock_generation~=mod._pet_clock_generation_next21) then
            finish(sample,"context_clock_invalid",nil);return
        end
        if not ctx or ctx.companion ~= sample.companion or ctx.kind ~= sample.kind
            or not ALIVE[sample.companion] or not HEALTH_ALIVE[sample.target] then
            finish(sample, sample.acquired_t and "ended_after_native_ack" or "context_changed_unverified", t)
            return
        end
        -- Check the original deadline before inspecting a late replicated ID.
        -- A late observation cannot reopen and extend an expired transaction.
        if not sample.acquired_t and t>=sample.deadline then
            note("pet_target_not_verified")
            count("target_not_verified")
            finish(sample,sample.whistle_t and "whistle_only_timeout" or "target_unverified_timeout",t)
            return
        end
        -- A confirmed physical identity change after ACK ends attribution.
        -- A missing replicated target is still UNKNOWN, never a failed attack.
        if sample.acquired_t then
            local ok_e,id=pcall(deps.unit_id,sample.target)
            if ok_e and id~=nil and id~=sample.target_id then
                finish(sample,"target_identity_changed_after_ack",t);return
            end
            local ok_n,native_id=pcall(deps.companion_target_id,sample.companion)
            if ok_n and native_id~=nil and native_id~=0 and native_id~=sample.target_id then
                local pinned=false
                if sample.kind=='dog' and deps.pin_owner then
                    local ok_p,owner=pcall(deps.pin_owner,sample.target)
                    pinned=ok_p and owner==sample.companion
                end
                if not pinned then finish(sample,"retargeted_after_ack",t);return end
            end
        end
        if not sample.acquired_t then
            if sample.kind == "dog" and not sample.whistle_t and deps.whistle_target then
                local ok_w,whistle=pcall(deps.whistle_target,sample.companion)
                if ok_w and whistle == sample.target and not sample.whistle_t then
                    -- One observed order whistle, not a new ACK on every
                    -- simulation tick. Repeated counting inflated diagnostics.
                    sample.whistle_t=t
                    count("whistle_target_seen")
                    note("dog_whistle_target_seen_not_attack_ack")
                end
            end
            local ok,native_id=pcall(deps.companion_target_id,sample.companion)
            local ok_e,expected_id=pcall(deps.unit_id,sample.target)
            if not ok_e or expected_id==nil or expected_id~=sample.target_id then
                finish(sample,"target_identity_changed",t);return
            end
            local pin=false
            if sample.kind == "dog" and deps.pin_owner then
                local ok_p,owner=pcall(deps.pin_owner,sample.target)
                pin=ok_p and owner == sample.companion
            end
            if (ok and ok_e and acquired(native_id,expected_id)) or pin then
                sample.acquired_t=t
                sample.native_ack_source=pin and "dog-pin-token" or "replicated-target-id"
                if pin then count("native_pin_ack") end
                mod._pet_response73:ack(sample.kind,t-sample.sent_t)
                sample.deadline=math.min(sample.sent_t+MAX_ORDER_AGE,t+HIT_TIMEOUT_AFTER_ACK)
                note("native_pet_target_acquired")
                count("native_ack")
                -- ACK is not a tactical reward. The exact IO hit path owns learning.
                note("native_pet_ack_only45")
                if mod._pet_failed_targets then
                    mod._pet_failed_targets[sample.target]=nil
                end
            end
        end
        if t >= sample.deadline then
            if sample.acquired_t then
                -- Proven native lock but no attributable damage seen yet.
                finish(sample,"ack_without_observed_damage",t)
            else
                -- Delayed native replication != verified miss.
                note("pet_target_not_verified")
                count("target_not_verified")
                -- Lack of replicated ACK is UNKNOWN, not evidence that this
                -- target is unpathable. Never blacklist it from future native
                -- selection solely because packet/state replication was late.
                -- The existing order-rate/hold gates still prevent spam.
                finish(sample,sample.whistle_t and "whistle_only_timeout" or "target_unverified_timeout",t)
            end
        end
    end

    function mod._pet_target_temporarily_skipped(unit,rescue_info)
        if not M.failure_skip_allowed(rescue_info) then return false end
        local until_t=mod._pet_failed_targets and mod._pet_failed_targets[unit]
        if not finite_time(until_t) then return false end
        local t=deps.now()
        return finite_time(t) and until_t > t
    end

    function mod._pet_order_feedback_status()
        local c=mod._pet_feedback_counters or {}
        local reaction=mod._pet_response73:summary()
        return string.format(
            "SMARTPET ORDER FEEDBACK sent=%d native_ack=%d hit_after_ack=%d hit_without_ack=%d "..
            "unknown_timeout=%d whistle_only_timeout=%d whistle_seen=%d pin_ack=%d "..
            "superseded=%d repeats=%d history=%d active=%s ack_p90_max=%.2f hit_p90_max=%.2f slow_ack=%d",
            c.orders_sent or 0,c.native_ack or 0,c.ack_and_target_damaged or 0,
            c.target_damaged_no_ack or 0,c.target_unverified_timeout or 0,
            c.whistle_only_timeout or 0,c.whistle_target_seen or 0,c.native_pin_ack or 0,
            c.superseded or 0,c.repeat_same_target or 0,
            #(mod._pet_order_history or {}),tostring(mod._pet_order_sample~=nil),
            reaction.max_p90,reaction.hit_p90,reaction.slow)
    end
end

function M.failure_skip_allowed(tier)
    if type(tier)=="table" then tier=tier.tier end
    return (tonumber(tier) or 0) <= 0
end

return M
