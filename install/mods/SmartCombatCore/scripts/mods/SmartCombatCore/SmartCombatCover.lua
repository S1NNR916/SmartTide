-- Read-only obstruction gate for direct melee and ranged threats.
-- A confirmation requires two physical static-ray obstructions across two samples.
-- Any uncertain result FAILS OPEN so urgent defense is not lost.
local M = {}
local MAX_PROBES_PER_SCAN = 4
local CACHE_TTL = 0.12
local CONFIRM_WINDOW = 0.65
local MAX_SHIFT_SQUARED = 0.45 * 0.45

local function finite(v)
    return type(v) == "number" and v == v and v > -math.huge and v < math.huge
end
local function shifted(a, b)
    if not a or not b then return true end
    if not finite(a.x) or not finite(a.y) or not finite(a.z)
        or not finite(b.x) or not finite(b.y) or not finite(b.z) then return true end
    local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
    return dx*dx + dy*dy + dz*dz > MAX_SHIFT_SQUARED
end
local function coords(p)
    return {x=p.x, y=p.y, z=p.z}
end
function M.eligible(family, distance)
    if not finite(distance) then return false end
    if family == "ranged" then return distance >= 4 and distance <= 55 end
    if family == "melee" then return distance >= 2.15 and distance <= 12 end
    return false
end
function M.new()
    local gate = {cache=setmetatable({}, {__mode="k"}), scan_at=nil, used=0,
        stats={probes=0, blocked_samples=0, suppressed=0, not_ready=0,
            unknown=0, budget=0, cache_hits=0}}
    function gate:reset()
        self.cache=setmetatable({}, {__mode="k"})
        self.scan_at=nil
        self.used=0
        self.stats={probes=0, blocked_samples=0, suppressed=0, not_ready=0,
            unknown=0, budget=0, cache_hits=0}
    end
    function gate:check(enemy, family, distance, now, enemy_pos, player_pos, trace)
        if enemy == nil or not M.eligible(family,distance) or not finite(now)
            or not enemy_pos or not player_pos or type(trace) ~= "function" then
            return false,"ineligible"
        end
        local prior=self.cache[enemy]
        local stable=prior and not shifted(enemy_pos, prior.enemy_pos)
            and not shifted(player_pos, prior.player_pos)
        local age=prior and now-prior.t or math.huge
        if stable and age >= 0 and age < CACHE_TTL then
            self.stats.cache_hits=self.stats.cache_hits+1
            if prior.confirmed then self.stats.suppressed=self.stats.suppressed+1 end
            return prior.confirmed == true,prior.confirmed and "confirmed-cover-cached" or "cached"
        end
        if self.scan_at ~= now then self.scan_at=now;self.used=0 end
        if self.used >= MAX_PROBES_PER_SCAN then
            self.stats.budget=self.stats.budget+1
            return false,"budget"
        end
        self.used=self.used+1
        local ok_head,head=pcall(trace,"head")
        local ok_body,body=pcall(trace,"chest")
        self.stats.probes=self.stats.probes+1
        if not ok_head or not ok_body or type(head)~="boolean" or type(body)~="boolean" then
            self.stats.unknown=self.stats.unknown+1
            self.cache[enemy]=nil
            return false,"unavailable"
        end
        local blocked=(not head and not body)
        if blocked then self.stats.blocked_samples=self.stats.blocked_samples+1 end
        local confirmed=blocked and stable==true and prior~=nil and prior.blocked==true
            and age >= CACHE_TTL and age <= CONFIRM_WINDOW or false
        if blocked and not confirmed then self.stats.not_ready=self.stats.not_ready+1 end
        self.cache[enemy]={t=now,enemy_pos=coords(enemy_pos),player_pos=coords(player_pos),
            blocked=blocked,confirmed=confirmed}
        if confirmed then self.stats.suppressed=self.stats.suppressed+1 end
        return confirmed,confirmed and "confirmed-static-cover" or (blocked and "needs-confirmation" or "open")
    end
    return gate
end
return M
