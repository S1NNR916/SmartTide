-- HOTFIX142: native-action-driven Chordclaw tracking policy, pure Lua 5.1.
-- No game-world writes; only the existing orientation owner consumes this state.
local M = {}
local abs, max, min, pi = math.abs, math.max, math.min, math.pi
local function finite(v)
    return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end
M.finite = finite
local phases = {
    action_instant_use="startup", action_lunge_aim="startup",
    action_lunge_aim_transition_from_instant="startup",
    action_lunge_aim_transition_from_charge="startup",
    action_lunge_start_from_instant="lunge",
    action_lunge_start_from_charge="lunge",
    action_lunge_attack_start_from_instant="lunge",
    action_lunge_attack_start_from_charge="lunge",
    action_heavy_sticky_attack_1="heavy",
    action_horizontal_attack_1="sweep",
    action_stab_1="stab1", action_stab_2="stab2", action_stab_3="stab3",
}
M.phases = phases
-- NEXT27: Chordclaw consumes its cost in the wielded weapon activation,
-- not through consume_ability_usage_cost on the ability action template.
-- This is fresh native-start evidence only; it says nothing about contact.
function M.activation_observed27(tx, ctx, ws, fixed_now, snapshot)
    local before = tx and tx._sa_native_stamp24
    if not tx or tx.id ~= "cryptic_chordclaw" or not tx.def or tx.def.kind ~= "claw"
        or tx._sa_input_issued ~= true or tx._claw_edge_issued ~= true
        or not before or before.claw27 ~= true or before.unit ~= tx.unit
        or not ctx or ctx.unit ~= tx.unit or not snapshot or snapshot.unit ~= tx.unit
        or snapshot.signature ~= tx.signature or snapshot.manual or snapshot.block_hold
        or snapshot.attack_hold or not snapshot.valid
        or tx.input_epoch24 ~= snapshot.input_epoch
        or tx.clock_generation24 ~= snapshot.clock_generation
        or tx.simulation_generation24 ~= snapshot.simulation_generation
        or not ws or ws.slot ~= "slot_combat_ability" or not ws.template
        or ws.template.name ~= "cryptic_transonic_claw"
        or ws.clock_generation ~= snapshot.clock_generation
        or ws.action_simulation_generation ~= snapshot.simulation_generation
        or ws.action_time_domain ~= nil and ws.action_time_domain ~= "fixed"
        or not finite(before.fixed_t) or not finite(fixed_now) or fixed_now < before.fixed_t
        or not finite(ws.action_start_t) or ws.action_start_t < before.fixed_t - .000001
        or ws.action_start_t > fixed_now + .000001 then return false end
    local name = ws.action_name
    if name ~= "action_lunge_aim_transition_from_instant"
        and name ~= "action_lunge_aim_transition_from_charge" then return false end
    local action = ws.template.actions and ws.template.actions[name]
    if not action or action.kind ~= "cryptic_chordclaw_activation" then return false end
    if before.template == ws.template.name then
        if finite(before.context) and finite(ws.action_context_id146) then
            if before.context == ws.action_context_id146 then return false end
        elseif not finite(before.start_t) or ws.action_start_t <= before.start_t then
            return false
        end
    end
    return true
end
function M.owned(v)
    return type(v) == "table" and v.issued_at ~= nil
        and (v.stage == "strike" or v.stage == "native")
end
function M.observe(v, now, ws, fixed_now)
    if not M.owned(v) then return false, "not-issued" end
    if not finite(now) or not finite(v.issued_at) or now<v.issued_at then return false, "invalid-clock" end
    -- Watchdog is a FAIL-SAFE, not the normal source of combo completion.
    -- Native action_lunge_aim / lunge_start can legitimately have total_time
    -- math.huge and wait for the user's state/input; do not use an ordinary
    -- fixed 2-5s timeout for a confirmed native sequence. Fail safely if the
    -- local native state never terminates (12s absolute watchdog).
    if now - v.issued_at > (v.native_confirmed and 12.0 or 4.8) then
        return false, "watchdog"
    end
    local slot = ws and ws.slot
    local template = ws and ws.template and ws.template.name
    local action = ws and ws.action_name
    if slot == "slot_combat_ability" and template == "cryptic_transonic_claw" then
        if action == "action_unwield_to_previous" or action == "action_lunge_aim_cancel" then
            return false, "native-finished"
        end
        local phase = phases[action]
        if phase then
            -- HOTFIX144: use the actual replicated weapon_action.start_t and
            -- time_scale, not the first Lua frame that happened to observe it.
            -- The latter may arrive AFTER the native damage window at low FPS.
            local started = ws.action_start_t
            local scale = ws.time_scale
            fixed_now=fixed_now or (ws.action_time_domain=='fixed' and ws.action_now_t)
            local native_clock = finite(started) and finite(fixed_now) and started<=fixed_now
                and fixed_now-started<=2.0 and finite(scale) and scale>0 and scale<=8
            if v.native_clock_generation~=nil and ws.clock_generation~=nil
                and v.native_clock_generation~=ws.clock_generation then return false,'native-generation-changed' end
            v.native_fixed_t=native_clock and fixed_now or nil
            v.native_sample_main_t=now
            v.native_time_domain=native_clock and 'fixed' or 'unknown'
            v.native_clock_generation=ws.clock_generation
            local fresh_transition = v.last_native_action ~= action
                or (native_clock and finite(v.native_action_start_t)
                    and abs(started-v.native_action_start_t)>.003)
            if fresh_transition then
                v.last_native_action=action
                v.native_phase=phase
                v.native_phase_t=now -- observation time, never fabricated as native start
                v.native_action_start_t=native_clock and started or nil
                v.native_time_scale=native_clock and scale or nil
                local settings=ws.template and ws.template.actions
                    and ws.template.actions[action]
                local damage_start=settings and settings.damage_window_start
                v.native_hit_start=finite(damage_start) and damage_start>0
                    and damage_start<=.5 and damage_start or nil
                v.native_seen_delay=native_clock and fixed_now-started or nil
                v.native_transitions=(v.native_transitions or 0)+1
                if phase=="stab1" or phase=="stab2" or phase=="stab3" then
                    v.seen_stabs=v.seen_stabs or {}
                    v.seen_stabs[phase]=true
                end
            end
            v.native_confirmed=true
            v.stage="native"
            v.last_native_t=now
            return true, "native-" .. phase
        end
        if v.native_confirmed and finite(v.last_native_t)
            and now-v.last_native_t>.35 then
            return false, "native-unknown-action"
        end
    elseif v.native_confirmed and slot
        and (slot=="slot_primary" or slot=="slot_secondary" or slot=="slot_grenade_ability")
        and now-(v.last_native_t or now)>.12 then
        return false, "native-returned-weapon"
    end
    if not v.native_confirmed and now-v.issued_at>.90 then
        return false, "native-start-not-observed"
    end
    return true, v.native_confirmed and "native-continuing" or "await-native"
end
local function angle_delta(a, b)
    return (b-a+pi)%(2*pi)-pi
end
-- Steering is based on the last owned orientation, not on transient mouse deltas.
-- This ensures physical mouse movement cannot steal the same target mid-combo.
-- Turning remains bounded per frame; no teleport to distant targets.
function M.steer(v, yaw, pitch, target_yaw, target_pitch, dt)
    if not (finite(yaw) and finite(pitch) and finite(target_yaw)
        and finite(target_pitch)) then return nil, "invalid-bearing" end
    dt=finite(dt) and max(.008,min(.055,dt)) or .016
    local from_yaw=finite(v.last_out_yaw) and v.last_out_yaw or yaw
    local from_pitch=finite(v.last_out_pitch) and v.last_out_pitch or pitch
    local delta=angle_delta(from_yaw,target_yaw)
    local pitch_delta=target_pitch-from_pitch
    if abs(delta)>2.3 or abs(pitch_delta)>1.3 then return nil, "target-turn-too-far" end
    local step=4.8*dt
    local out_yaw=from_yaw+max(-step,min(step,delta))
    local out_pitch=from_pitch+max(-step,min(step,pitch_delta))
    v.last_out_yaw,v.last_out_pitch=out_yaw,out_pitch
    return out_yaw,out_pitch
end
-- Never count native activation or an aim correction as a hit.
-- A damage report must name the SAME target and a real native stab phase.
function M.hit_phase(v, victim, damage)
    if not M.owned(v) or not v.native_confirmed or victim~=v.unit
        or not finite(damage) or damage<=0 then return nil end
    local p=v.native_phase
    if p~="stab1" and p~="stab2" and p~="stab3" then return nil end
    v.hit_phases=v.hit_phases or {}
    if v.hit_phases[p] then return nil end
    v.hit_phases[p]=true
    return p
end
return M
