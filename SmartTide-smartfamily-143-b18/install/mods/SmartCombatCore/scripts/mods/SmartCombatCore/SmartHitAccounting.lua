-- HOTFIX50: conservative, client-side hit accounting.
-- There is NO authoritative pre-hit HP in AttackReportManager's network payload.
-- A change of replicated HP can only support an ESTIMATE, never an exact value.
local M = { VERSION = '50.1' }
local function valid(x)
    return type(x) == 'number' and x == x and x ~= math.huge and x ~= -math.huge and x >= 0
end
local function observed(x)
    return valid(x) and x or nil
end
function M.new()
    local self = { states = setmetatable({}, {__mode = 'k'}), count = 0 }
    function self:reset()
        self.states = setmetatable({}, {__mode = 'k'})
        self.count = 0
    end
    function self:seed(unit, hp)
        if not unit or not valid(hp) then return end
        self.states[unit] = { hp = hp, dirty = false }
    end
    -- local_hit=false is a TEAM report: refresh baseline only, never attribute damage.
    -- result is one of 'damaged' and 'died'; other reports do not produce HP metrics.
    function self:observe(unit, reported, result, hp_after, local_hit)
        local raw = valid(reported) and reported or 0
        local out = { raw = raw, quality = 'unknown', reason = 'no_confirmed_pre_post_hp',
                      effective = nil, overkill = nil }
        if not unit or (result ~= 'damaged' and result ~= 'died') or raw <= 0 then
            out.reason = 'not_positive_damage'
            return out
        end
        local st = self.states[unit]
        local before = st and observed(st.hp)
        local after = observed(hp_after)
        local dirty = st and st.dirty
        if local_hit and not dirty and before and after then
            local diff = before - after
            if result == 'died' and after > 0.01 then
                out.reason = 'death_hp_not_replicated'
            elseif result == 'damaged' and after <= 0.01 then
                out.reason = 'damage_result_hp_mismatch'
            elseif diff < -0.01 then
                out.reason = 'healing_or_out_of_order'
            elseif diff <= 0.01 then
                out.reason = 'stale_or_unsynchronized_hp'
            elseif diff > raw + math.max(0.1, raw * 0.002) then
                out.reason = 'interleaved_damage_or_snapshot'
            else
                out.effective = math.max(0, math.min(raw, diff))
                out.overkill = math.max(0, raw - out.effective)
                out.quality = 'estimated'
                out.reason = 'replicated_hp_delta'
            end
        elseif dirty then out.reason = 'stale_previous_event'
        elseif not before then out.reason = 'missing_hp_baseline'
        elseif not after then out.reason = 'missing_hp_snapshot' end
        if result == 'died' then
            self.states[unit] = nil
        elseif after then
            -- When the observed HP has not progressed, the next report must not
            -- use this stale baseline as if it were a confirmed pre-hit snapshot.
            -- A changed snapshot following an uncertain event re-establishes a
            -- baseline, but the event that caused it still remains UNVERIFIED.
            local progressed = before and after < before - 0.01
            self.states[unit] = { hp = after, dirty = not (out.quality == 'estimated' or progressed) }
        elseif st then
            st.dirty = true
        end
        return out
    end
    return self
end
return M
