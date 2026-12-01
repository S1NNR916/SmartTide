-- Shared, pure and bounded effectiveness math for Smart Family 4.7.10.45.
-- All estimates are conditional expectations, not measured damage or guaranteed kills.
local M = { VERSION = '1.1.0' }
local min, max, ceil = math.min, math.max, math.ceil
local function finite(x, default)
    x = tonumber(x)
    if not x or x ~= x or x == math.huge or x == -math.huge then return default end
    return x
end
function M.clamp(x, lo, hi) return max(lo, min(hi, finite(x, lo))) end
function M.dps(damage, duration, probability)
    local d, t = finite(damage, nil), finite(duration, nil)
    if not d or d < 0 or not t or t <= 0 then return nil end
    return d * M.clamp(probability or 1, 0, 1) / t
end
-- P(N_k > n), where N_k counts trials required for k independent hits.
local function shot_tail(n, k, p)
    if n<k then return 1 end
    if p>=1 then return 0 end
    local term=(1-p)^n
    local tail=term
    for hits=1,k-1 do
        term=term*(n-hits+1)/hits*p/(1-p)
        tail=tail+term
    end
    return max(0,min(1,tail))
end
local function expected_boundaries(first,step,k,p,available,failure,success)
    local sum=0
    if p>=1 then return k<=first and 0 or ceil((k-first)/step) end
    for j=0,255 do
        local n=first+j*step
        if available and n>=available then break end
        local tail=max(0,(shot_tail(n,k,p)-failure)/success)
        sum=sum+tail
        if tail<1e-9 then return sum end
        if j==255 then return nil end
    end
    return sum
end
-- A fixed-damage, Bernoulli-shot estimate; unlike HP/DPS, it preserves integer
-- hits-to-kill, time-to-first-shot, cadence and a bounded reload cost.
-- Varying recoil/spread is represented by the caller's conservative shot p.
function M.ranged_ttk(x)
    if type(x) ~= 'table' then return nil end
    local hp, hit_damage = finite(x.hp, nil), finite(x.damage, nil)
    local p = finite(x.hit_chance, nil)
    if not hp or hp <= 0 or not hit_damage or hit_damage <= 0 or not p or p <= 0 then return nil end
    p = M.clamp(p, 0.02, 1)
    local cadence = M.clamp(x.cadence or 0.16, 0.035, 4)
    local startup = M.clamp(x.startup or 0, 0, 3)
    local shots_to_hit = max(1, ceil(hp / hit_damage - 1e-9))
    if shots_to_hit > 40 then return nil end
    local expected_shots = shots_to_hit / p
    local available=finite(x.total_shots,nil)
    if available then available=max(0,math.floor(available)) end
    local failure=available and shot_tail(available,shots_to_hit,p) or 0
    local success=1-failure
    if success<1e-8 then
        return {ttk=120,shots_to_kill=shots_to_hit,expected_shots=available or 0,
            expected_reloads=0,expected_dps=0,hit_chance=p,kill_probability=0,
            ammo_exhausted=true,method='insufficient-finite-ammunition'}
    end
    if available then
        -- E[N_k | N_k<=m] = (k/p) P(N_(k+1)<=m+1) / P(N_k<=m).
        expected_shots=expected_shots*(1-shot_tail(available+1,shots_to_hit+1,p))/success
    end
    local count = finite(x.magazine, nil)
    local reload_time = M.clamp(x.reload_time or 0, 0, 8)
    local reloads=0
    local capacity=finite(x.magazine_capacity,count)
    if count and count>=0 and capacity and capacity>=1 and reload_time>0 then
        count=math.floor(count);capacity=math.floor(capacity)
        reloads=expected_boundaries(count,capacity,shots_to_hit,p,available,failure,success)
        if not reloads then return nil end
    end
    local burst_size=finite(x.burst_size,nil)
    local burst_extra=M.clamp(x.burst_extra or 0,0,4)
    local restarts=0
    if burst_size and burst_size>=2 and burst_extra>0 then
        burst_size=math.floor(burst_size)
        restarts=expected_boundaries(burst_size,burst_size,shots_to_hit,p,available,failure,success)
        if not restarts then return nil end
    end
    local t = startup + max(0, expected_shots - 1) * cadence + reloads * reload_time
        +restarts*burst_extra
    if count and reloads>0 then
        local initial_reload=finite(x.first_reload_time,nil)
        if initial_reload and initial_reload>=0 then
            local first_probability=max(0,(shot_tail(count,shots_to_hit,p)-failure)/success)
            t=t+first_probability*(min(8,initial_reload)-reload_time)
        end
    end
    local result={ttk = M.clamp(t, 0.01, 120), shots_to_kill = shots_to_hit,
        expected_shots = expected_shots, expected_reloads=reloads,
        expected_dps = hit_damage * p / (cadence+(burst_size and burst_extra/burst_size or 0)),
        hit_chance = p,
        method = available and 'finite-ammo-conditional-bernoulli' or 'bounded-bernoulli-shot-estimate'}
    if available then result.kill_probability=success end
    if restarts>0 then result.expected_burst_restarts=restarts end
    return result
end
-- One shared objective for melee path evaluation. Existing native damage
-- projection and legal-chain / safety checks remain authoritative.
function M.melee_objective(state, ctx, dps, control_score)
    if type(state) ~= 'table' or type(ctx) ~= 'table' then return nil end
    local hp = finite(ctx.target_health, nil)
    local elapsed = finite(state.elapsed, nil)
    local primary = max(0, finite(state.primary_damage, 0))
    if not hp or hp <= 0 or not elapsed or elapsed <= 0 or primary <= 0 then return nil end
    local lethal_t = finite(state.first_lethal_t, nil)
    -- Horde paths prioritize multi-target DPS; isolated elites prioritize TTK.
    local important = ctx.monster or ctx.captain_like or ctx.high or ctx.hard_armor or ctx.disabler
    local crowded = ctx.dense or ctx.incoming_horde
    local weight = important and 0.28 or (crowded and 0.055 or 0.16)
    local effective = min(primary, hp)
    local solo_dps = effective / max(0.15, elapsed)
    local score = finite(dps, 0) + finite(control_score, 0) + weight * solo_dps
    if lethal_t then
        -- The solver's lethal time is based on EXPECTED contact damage, not a
        -- proven kill. This objective never labels it as server-observed.
        score = score + weight * hp / max(0.15, lethal_t)
    end
    local projected = lethal_t or (hp / max(solo_dps, 0.001))
    return {score = score, projected_ttk = M.clamp(projected, elapsed, 120),
        objective = 'shared-melee-expected-ttk+dps', estimated_lethal = lethal_t ~= nil,
        primary_dps = solo_dps}
end
return M
