-- v4.7.10.11: native collectible destructible state, distinct from minion HEALTH_ALIVE.
-- Only explicit collectible registrations / markers feed this lane. No target
-- is promoted without a native first-hit ray confirming that exact object.
local M = {}
function M.intact(unit, ext, alive_fn, health_ext)
    if not unit or type(alive_fn) ~= "function" then return false,"missing-unit" end
    -- Destructibles are NOT minions. Native Unit.alive is authoritative; the
    -- minion ALIVE lookup may be false for a perfectly intact stage prop.
    local ok,live=pcall(alive_fn,unit)
    if not ok or live~=true then return false,"unit-dead" end
    local stage=nil
    if ext and ext~=true then
        local info=ext._destruction_info
        stage=info and info.current_stage_index
        if type(stage)=="number" and stage<=0 then
            return false,"destructible-final-stage"
        end
        -- Do not treat depleted health on one destructible *stage* as final.
        if type(ext._timer_to_despawn)=="number" then
            return false,"destructible-despawning"
        end
        if info and type(stage)~="number" and type(info.health)=="number"
            and info.health<=0 then return false,"destructible-health-unknown-stage" end
    end
    if health_ext and type(health_ext.is_alive)=="function" then
        local valid,still_alive=pcall(health_ext.is_alive,health_ext)
        -- Some props have no living minion health while a collectible stage
        -- remains. A positive native stage supersedes generic health_system.
        if valid and still_alive==false and ext~=true
            and (type(stage)~="number" or stage<=0) then
            return false,"health-system-dead"
        end
    end
    return true,"intact"
end

return M
