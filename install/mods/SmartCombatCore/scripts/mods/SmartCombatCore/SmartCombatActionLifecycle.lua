-- SmartCombatCore: read-only, bounded local-player melee-action lifecycle.
-- Only native ActionSweep hooks (installed once by Core) provide confirmation.
-- Damage window closing does NOT mean the next action is native-legal.
local M = {}
function M.new()
    local last = nil
    local last_defense_handoff = nil
    local counts = {opened=0, ended=0, aborted=0, defense_handoffs=0, aim_waits=0, ability_waits=0}
    local api = {}
    local function finite(x)
        x = tonumber(x)
        return x and x == x and x ~= math.huge and x ~= -math.huge and x or nil
    end
    function api:begin(owner, intent, now)
        now = finite(now)
        if not owner or type(intent) ~= 'table' or type(intent.action) ~= 'string' or not now then return false end
        local started = finite(intent.start)
        if not started or now < started - 0.08 or now - started > 2.25 then return false end
        last = {owner=owner, action=intent.action, intent_start=started,
            t=now, phase='impact_window', ended_at=nil}
        counts.opened=counts.opened+1
        return true
    end
    function api:finish(owner, action, now, hits, aborted)
        now=finite(now)
        if not last or not now or last.owner~=owner or last.action~=action
            or last.phase~='impact_window' or now<last.t or now-last.t>2.5 then
            return false
        end
        last.phase='damage_window_ended'
        last.ended_at=now
        last.hits=finite(hits)
        last.aborted=(aborted==true)
        counts.ended=counts.ended+1
        if aborted==true then counts.aborted=counts.aborted+1 end
        return true
    end
    function api:observe(now, owner)
        now=finite(now)
        if not now or not owner or not last or owner~=last.owner then return nil end
        if now<last.t or (last.ended_at and now<last.ended_at) or now-last.t>2.50 then return nil end
        if last.phase=='impact_window' and now-last.t>0.36 then return nil end
        if last.phase=='damage_window_ended' and now-(last.ended_at or last.t)>0.50 then return nil end
        return {phase=last.phase, action=last.action, age=now-last.t,
            since_end=last.ended_at and now-last.ended_at or nil,
            aborted=last.aborted, hits=last.hits}
    end
    -- Suppress only optional synthetic input for a very short VERIFIED damage window.
    -- Never veto player input, block/dodge, emergency F or ongoing transactions.
    -- Unknown/unobserved native state => existing action/DMF logic is authoritative.
    function api:defer_optional(now, owner, consumer, emergency)
        if emergency==true then return false end
        local state=self:observe(now,owner)
        if not state or state.phase~='impact_window' or state.age>0.18 then return false end
        if consumer=='SmartAiming' then counts.aim_waits=counts.aim_waits+1 end
        if consumer=='SmartAbilities' then counts.ability_waits=counts.ability_waits+1 end
        return true
    end
    function api:note_defense(now,owner)
        local observed=self:observe(now,owner)
        if not observed then return false end
        local ticket = tostring(observed.action) .. '/' .. tostring(last and last.t or 0)
        if last_defense_handoff ~= ticket then
            counts.defense_handoffs=counts.defense_handoffs+1
            last_defense_handoff=ticket
        end
        return true
    end
    function api:summary()
        return {opened=counts.opened,ended=counts.ended,aborted=counts.aborted,
            defense_handoffs=counts.defense_handoffs,aim_waits=counts.aim_waits,
            ability_waits=counts.ability_waits}
    end
    function api:reset() last=nil; last_defense_handoff=nil end
    return api
end
return M
