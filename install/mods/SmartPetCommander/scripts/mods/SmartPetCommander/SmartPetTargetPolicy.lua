-- HOTFIX3: deterministic ordering for the two companions. No game side effects.
local M = {}

-- The final sorter must consume the same current threat evidence as scoring.
function M.owner_emergency(record, now)
    if type(record)~="table" or not record.committed or not record.target_me
        or not record.hard_disabler or record.alive==false
        or record.intersects==false or record.recovering then return 0 end
    local seen,tti=tonumber(record.last_seen_t),tonumber(record.tti)
    if type(now)~="number" or now~=now or now==math.huge or now<0
        or not seen or seen~=seen or seen<0 or seen==math.huge
        or not tti or tti~=tti or tti==math.huge then return 0 end
    local age=now-seen
    if age<0 or age>0.25 then return 0 end
    local remaining=tti-age
    return remaining>0 and remaining<=0.65 and 1 or 0
end

-- Hound attached to a teammate > enemy attacking a knocked-down teammate
-- > other disabler holding a teammate > ordinary targets.
function M.rescue_tier(info)
    if type(info) == "table" then
        local tier = tonumber(info.tier) or 0
        return math.max(0, math.min(3, tier))
    end
    return info == true and 1 or 0
end

function M.better(a, b)
    local at, bt = M.rescue_tier(a.rescue_info), M.rescue_tier(b.rescue_info)
    local ao,bo=tonumber(a.owner_emergency91) or 0,tonumber(b.owner_emergency91) or 0
    if ao~=bo then return ao>bo end
    if at ~= bt then return at > bt end
    if at > 0 then
        local ai = type(a.rescue_info)=="table" and a.rescue_info or nil
        local bi = type(b.rescue_info)=="table" and b.rescue_info or nil
        local ar = tonumber(ai and ai.protected_rank) or 1
        local br = tonumber(bi and bi.protected_rank) or 1
        if ar ~= br then return ar > br end
    end
    local ae,be=tonumber(a.emergency_tier) or 0,tonumber(b.emergency_tier) or 0
    if ae~=be then return ae>be end
    if a.score ~= b.score then return a.score > b.score end
    local ad, bd = tonumber(a.sort_d) or math.huge, tonumber(b.sort_d) or math.huge
    return ad < bd
end

function M.attack_action(action)
    if type(action) ~= "string" then return false end
    local name = string.lower(action)
    return string.find(name, "attack", 1, true) ~= nil
        or string.find(name, "shoot", 1, true) ~= nil
        or string.find(name, "fire", 1, true) ~= nil
        or string.find(name, "stab", 1, true) ~= nil
        or string.find(name, "swing", 1, true) ~= nil
        or string.find(name, "aim", 1, true) ~= nil
        or string.find(name, "charge", 1, true) ~= nil
end

-- A modest, *bounded* tie-break for actively engaged difficult enemies.
-- Never enables a zero-priority target, bypasses visibility/leash, or wins
-- over hound/downed-teammate rescue; native breed names are not UI labels.
function M.tactical_breed_bonus(name, engaged, distance)
    if engaged ~= true or type(name)~="string" or type(distance)~="number"
        or distance<0 or distance>25 then return 0 end
    name=string.lower(name)
    if name=="chaos_ogryn_executor" then return 18 end -- Crusher
    if name=="chaos_ogryn_gunner" then return 16 end  -- Reaper
    if name=="chaos_plague_ogryn" or name=="chaos_beast_of_nurgle"
        or name=="chaos_spawn" then return 14 end -- bosses with valid attack context
    if string.find(name,"captain",1,true) then return 12 end
    return 0
end

function M.normal_score(base, threat_bonus, distance_penalty, learning_factor)
    if type(base) ~= "number" or base <= 0 then return 0 end
    local factor = tonumber(learning_factor) or 1
    factor = math.max(0.95, math.min(1.05, factor))
    local value = (base + math.max(0, math.min(90, tonumber(threat_bonus) or 0))
        - math.max(0, math.min(16, tonumber(distance_penalty) or 0))) * factor
    return math.max(0.01, value)
end

function M.failure_skip_allowed(tier)
    return M.rescue_tier(tier) == 0
end

return M
