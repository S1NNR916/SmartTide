-- HOTFIX99: one captain void-shield explosion = one finite attack episode.
-- This is a pure timing helper. The native BT action (not the shield percent)
-- is the authority; a shield dropping alone never authorizes automatic dodge.
-- The server scratchpad attack_damage_t is exact when replicated. On remote
-- clients the first observed attack animation starts a bounded approximation.
local M = {}
local HIT_DELAY = 0.5523809523809524 -- renegade_captain_actions.force_shield_knockback
local EXPIRE_AFTER = 0.65

function M.evaluate(t, prior, exact_t, already_dealt)
    if type(t) ~= 'number' or t ~= t or t<0 or t==math.huge then
        return nil, 'clock-unavailable', prior
    end
    local state = prior
    if type(state) ~= 'table' or type(state.first_t) ~= 'number' or t < state.first_t then
        state = {first_t = t, finished = false}
    end
    local native_deadline=type(exact_t)=='number' and exact_t==exact_t
        and exact_t~=math.huge and exact_t~=-math.huge
    -- The scanner may miss the leaf between two explosions. A different live
    -- native deadline is an episode witness; the same leaf/remote hint is not.
    -- BtVoidShieldExplosionAction assigns this field only in _start_attack.
    if native_deadline and exact_t>t+0.01 and exact_t-t<=1.20
        and exact_t~=state.exact_t and (state.exact_t~=nil or state.finished) then
        state={first_t=t,finished=false}
    end
    if native_deadline then state.exact_t=exact_t end
    if already_dealt == true then
        state.finished = true
        return nil, 'native-captain-blast-finished', state
    end
    if state.finished then return nil, 'captain-blast-episode-expired', state end
    if native_deadline then
        if exact_t <= t + 0.01 then
            state.finished = true
            return nil, 'native-captain-blast-past', state
        end
        if exact_t - t <= 1.20 then
            return exact_t - t, 'scratchpad-shield-blast', state
        end
    end
    local elapsed = t - state.first_t
    if elapsed >= EXPIRE_AFTER then
        state.finished = true
        return nil, 'remote-captain-blast-expired', state
    end
    local left = HIT_DELAY - elapsed
    if left <= 0 then
        -- Do not fabricate 0.30s of future attack each scan indefinitely.
        state.finished = true
        return nil, 'remote-captain-blast-already-fired', state
    end
    return math.max(0.01, left), 'captain-blast-remote-edge99', state
end
return M
