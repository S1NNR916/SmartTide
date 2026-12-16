-- Shared Darktide Modpack Curved Total XP curve.
-- One source of truth for True Level and Mission Rewards' HUD XP bar.
-- Vanilla XP thresholds below/at the cap are still read from the backend.
-- No backend XP, XP awards, or game progression is modified here.
--
-- Post-cap XP curve
--
-- The original True Level uses a flat copy of the final vanilla step (11,100 XP)
-- for every level above 30.  This local profile continues the fitted vanilla curve
-- instead, anchored exactly at the real final vanilla step.
--
-- Fitted continuation before anchoring:
--   XP(level) ~= 9.56 * level^2 + 49.74 * level + constant
--
-- Anchored integer form used here for level > cap:
--   XP(level) = anchor_cost
--             + round((level-cap) * (956*(level+cap) + 4974) / 100)
--
-- Every threshold is an integer.  No fractional XP participates in comparisons.
local _curve = {
    anchor_level = nil,
    anchor_cost = nil,
    max_generated_level = nil,
    cumulative = {}, -- cumulative XP above cap required to REACH [level]
}

local function _reset_curve(anchor_level, anchor_cost)
    _curve.anchor_level = anchor_level
    _curve.anchor_cost = anchor_cost
    _curve.max_generated_level = anchor_level
    table.clear(_curve.cumulative)
    _curve.cumulative[anchor_level] = 0
end

local function _curved_xp_cost(level, anchor_level, anchor_cost)
    if level <= anchor_level then
        return anchor_cost
    end

    local delta = level - anchor_level
    local numerator = delta * (956 * (level + anchor_level) + 4974)

    -- Integer round-to-nearest.  numerator is non-negative here.
    return anchor_cost + math.floor((numerator + 50) / 100)
end

local function _ensure_curve_covers(anchor_level, anchor_cost, xp_over_cap)
    if _curve.anchor_level ~= anchor_level or _curve.anchor_cost ~= anchor_cost then
        _reset_curve(anchor_level, anchor_cost)
    end

    local level = _curve.max_generated_level
    local cumulative = _curve.cumulative[level]

    -- Generate one threshold beyond current XP so next-level cost/progress is known.
    while cumulative <= xp_over_cap do
        local next_level = level + 1
        local next_cost = _curved_xp_cost(next_level, anchor_level, anchor_cost)

        cumulative = cumulative + next_cost
        _curve.cumulative[next_level] = cumulative
        level = next_level

        -- Defensive guard against corrupt/unbounded progression payloads.
        if level - anchor_level > 100000 then
            break
        end
    end

    _curve.max_generated_level = level
end

local function _curved_level_from_xp(xp_over_cap, anchor_level, anchor_cost)
    xp_over_cap = math.max(0, math.floor(tonumber(xp_over_cap) or 0))

    _ensure_curve_covers(anchor_level, anchor_cost, xp_over_cap)

    -- Highest level whose cumulative integer threshold is <= earned post-cap XP.
    local low = anchor_level
    local high = _curve.max_generated_level
    local result = anchor_level

    while low <= high do
        local mid = math.floor((low + high) / 2)
        local threshold = _curve.cumulative[mid]

        if threshold and threshold <= xp_over_cap then
            result = mid
            low = mid + 1
        else
            high = mid - 1
        end
    end

    local spent_xp = _curve.cumulative[result] or 0
    local progress_xp = xp_over_cap - spent_xp
    local next_cost = _curved_xp_cost(result + 1, anchor_level, anchor_cost)

    return result, progress_xp, next_cost
end

return {
    level_from_xp = _curved_level_from_xp,
    cost_for_level = _curved_xp_cost,
}
