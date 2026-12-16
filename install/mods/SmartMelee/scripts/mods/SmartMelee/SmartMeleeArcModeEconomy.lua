-- NEXT19: native-source-bounded Arc Maul active-mode retention policy.
-- Pure read-only decision helper: never writes the weapon, input or action state.
-- Source: powermaul_p3_m1 / WeaponSpecialHitCharges, Darktide 1.13.4.
local M = {}
local function finite(v)
    v = tonumber(v)
    if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end
local function clamp(x, low, high)
    return math.max(low, math.min(high, x))
end
local function native_spec(ctx)
    local wt = type(ctx.weapon_template) == 'table' and ctx.weapon_template or nil
    local tweak = wt and wt.weapon_special_tweak_data or nil
    if wt and wt.weapon_special_class ~= 'WeaponSpecialHitCharges' then
        return nil, 'native-special-class-mismatch'
    end
    if type(tweak) ~= 'table' then return nil, 'native-tweak-unknown' end
    local max_charges = finite(tweak.max_charges)
    local cost = finite(tweak.num_charges_to_consume_on_sweep)
        or finite(tweak.num_charges_to_activate)
    local interval = finite(tweak.passive_charge_add_interval)
    local regen = finite(tweak.passive_num_charges_to_add)
    if not max_charges or not cost or not interval or not regen
        or max_charges <= 0 or cost <= 0 or cost > max_charges
        or interval <= 0 or regen <= 0 then
        return nil, 'native-resource-data-invalid'
    end
    return {capacity=max_charges, per_sweep=cost, regen_interval=interval,
        regen_charges=regen}, 'native-sourced'
end
M.native_spec = native_spec

-- Weapon does not turn toward this unit; this is a READ-ONLY future-contact sensor.
-- Only fresh records originating from our local player are considered.
function M.forecast(ctx, now, cache, player, sensor_now)
    if player==nil then return true, 'local-owner-unknown' end
    local s=type(ctx.scene)=='table' and ctx.scene or nil
    if not s then return true, 'scene-unknown' end
    if s.scan_truncated == true then return true, 'scene-truncated' end
    if (finite(s.count) or 0) > 0 or (finite(s.near_360) or 0) > 0
        or (finite(s.urgent_rear) or 0) > 0 then
        return true, 'close-combat-scene'
    end
    local status=type(ctx.status)=='table' and ctx.status or nil
    if status and status.unit ~= nil then
        local d=finite(status.distance)
        if not d or d <= 14 then return true, 'focus-possible-contact' end
    end
    local tti=finite(ctx.imminent_tti)
    if tti and tti >= 0 and tti <= 5 then return true, 'imminent-threat' end
    if type(cache)~='table' then return true, 'threat-sensor-unavailable' end
    sensor_now=finite(sensor_now)
    if not sensor_now then return true, 'threat-clock-unavailable' end
    local scanned=0
    for unit, rec in pairs(cache) do
        scanned=scanned+1
        -- A bounded per-decision scan; if we cannot examine all the data we cannot
        -- safely assert that the whole area is clear.
        if scanned>128 then return true, 'threat-scan-incomplete' end
        if type(rec)=='table' and (player==nil or rec.local_player14609==player) then
            local at=finite(rec.last_seen_t)
            local d=finite(rec.distance)
            local valid=at and sensor_now>=at and sensor_now-at<=0.65 and d and d>=0
            if valid then
                if d<=14 then return true, 'fresh-threat-14m' end
                local v=finite(rec.closing_speed)
                if v and v>0.5 and d<=28 and (d-5.6)/v<=5.0 then
                    return true, 'approaching-threat'
                end
            end
        end
    end
    return false, 'no-known-approaching-threat'
end

-- Returns: decision, reason, quiet-start, telemetry. Retention is intentionally
-- hysteretic: a single empty melee frame never causes OFF->ON oscillation.
function M.should_deactivate(ctx, now, cache, player, quiet_since, activated_at, sensor_now)
    if type(ctx)~='table' or ctx.runtime_special_active ~= true then
        return false,'not-powered',nil
    end
    now=finite(now)
    if not now then return false,'clock-unknown',nil end
    local spec,why=native_spec(ctx)
    if not spec then return false,why,nil end
    local charge=finite(ctx.special_charges)
    if not charge or charge<0 or charge>spec.capacity+0.01 then
        return false,'charge-unknown',nil
    end
    if charge < spec.per_sweep then
        -- The game owns forced OFF when a powered sweep exhausts charge.
        return false,'native-exhaustion-owns-off',nil
    end
    if charge >= spec.capacity-0.001 then return false,'already-full',nil end
    -- Native special_active_start_t is FIXED. The planner passes its age,
    -- calculated in that domain. A local injection observation is MAIN and
    -- may only be compared to now in the same control domain.
    local active_age=finite(ctx.runtime_special_active_age21)
    local active_since=finite(activated_at)
    if (active_age and active_age>=0 and active_age<2.6)
        or (active_since and now>=active_since and now-active_since<2.6) then
        return false,'native-toggle-still-recent',nil
    end
    local threatened,threat_why=M.forecast(ctx,now,cache,player,sensor_now)
    if threatened then return false,threat_why,nil end
    quiet_since=finite(quiet_since)
    if not quiet_since or quiet_since>now then
        return false,'observing-next-wave',now
    end
    local powered_swings=math.floor(charge/spec.per_sweep+1e-9)
    local missing=spec.capacity-charge
    local full_sweep_regen=spec.per_sweep/spec.regen_charges*spec.regen_interval
    -- If already nearly full, turning off just for a fractional recharge
    -- is unlikely to repay two native mode-transition animations.
    local quiet_needed=clamp(6.5+1.8*math.max(0,powered_swings-1)
        + (missing < spec.per_sweep and 7 or 0)
        + math.min(3.0,full_sweep_regen*0.12),8.0,26.0)
    -- Native p3 activation has a 1.3s action, deactivation another action.
    -- Leave at least the cost of those two transitions as a guaranteed gap.
    quiet_needed=math.max(quiet_needed,2.6+spec.regen_interval*2)
    local quiet_for=now-quiet_since
    if quiet_for<quiet_needed then
        return false,'retain-powered-for-next-fight',quiet_since,
            {quiet_for=quiet_for,needed=quiet_needed,swings=powered_swings}
    end
    return true,'quiet-long-enough-to-recharge',quiet_since,
        {quiet_for=quiet_for,needed=quiet_needed,swings=powered_swings,
         charge=charge,per_sweep=spec.per_sweep,regen_interval=spec.regen_interval}
end
return M
