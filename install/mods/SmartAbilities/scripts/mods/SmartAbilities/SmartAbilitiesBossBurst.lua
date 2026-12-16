-- HOTFIX86: bounded, native-confirmed Chordclaw burst pacing for an engaged boss.
-- No ability API mutation, fabricated hits, repeated F in one transaction or
-- assumption that a successful F activation necessarily dealt damage.
local M = {}
local function finite(n)
    return type(n) == 'number' and n == n and n > -math.huge and n < math.huge
end

-- The native 1.13.4 consecutive_bonus has three stacks, 20% damage each,
-- and a five-second duration. The actual action graph and server charge pool
-- decide how soon the next F can happen; this merely removes an artificial
-- TWO-SECOND software delay AFTER an acknowledged boss ability transaction.
M.native_stack_window = 5.0
M.native_max_stacks = 3
M.boss_confirmed_gap = 0.08

function M.retry_gap(tx, out)
    local configured = tx and tx.def and tx.def.gap
    configured = finite(configured) and math.max(0, configured) or 2.0
    if type(tx) ~= 'table' or type(out) ~= 'table'
        or tx.id ~= 'cryptic_chordclaw'
        or tx.boss_burst86 ~= true
        or tx._sa_input_issued ~= true
        or out.why ~= 'native-observed'
        or (tx.action_observed ~= true and tx.resource_observed ~= true) then
        return configured
    end
    return M.boss_confirmed_gap
end

-- Faster tactical checks only while a *currently visible* boss is in actual
-- Claw range and the NATIVE ability is ready. No extra scans at a distant boss,
-- in the hub, with a different ability or with F on cooldown.
function M.fast_scan(s, opts)
    if type(s) ~= 'table' or type(opts) ~= 'table' or
        opts.smart_claw_boss_dps == false or
        opts.smart_chordclaw == false or
        s.class ~= 'cryptic' or s.valid ~= true or
        s.normal_state ~= true or s.ui == true or s.manual == true or
        s.busy == true or s.defense == true or s.reloading == true or
        s.block_hold == true or s.boss_seen ~= true then return false end
    if not finite(s.tti) or s.tti <= 0.83 then return false end
    if s.weapon_busy == true and not
        (s.ability_parallel and s.ability_parallel.cryptic_chordclaw == true) then
        return false
    end
    local ability = s.abilities and s.abilities.cryptic_chordclaw
    if not ability or ability.ready ~= true or ability.active ~= false or
        not finite(ability.charges) or ability.charges < 1 then return false end
    for _, enemy in ipairs(s.enemies or {}) do
        if enemy and enemy.monster == true and enemy.alive == true and
            enemy.visible == true and enemy.engaged == true and
            not enemy.forbidden and not enemy.controlled and
            (enemy.boss_shield_state == "none" or enemy.boss_shield_state == "exposed"
                or enemy.boss_shield_state == nil) and
            finite(enemy.distance) and enemy.distance >= 0.15 and
            enemy.distance <= 3.4 and finite(enemy.dot) and
            enemy.dot >= -0.55 then return true end
    end
    return false
end

return M
