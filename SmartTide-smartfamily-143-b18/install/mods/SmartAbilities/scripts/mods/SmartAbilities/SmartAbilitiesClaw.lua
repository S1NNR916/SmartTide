-- HOTFIX38: pure, bounded Chordclaw target/weakspot selection and READ-ONLY telemetry.
-- No game-state changes, no client/server hit or damage modification, Lua 5.1.
local M = {}
local function finite(n)
    return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end
M.finite = finite

function M.weakspot_zones(breed)
    local result, declared = {}, breed and breed.hit_zone_weakspot_types
    if type(declared) ~= "table" then return result end
    for zone, typ in pairs(declared) do
        if type(zone) == "string" and typ ~= nil and typ ~= false and typ ~= "shield" then
            result[#result + 1] = zone
        end
    end
    table.sort(result, function(a, b)
        if a == "head" then return true end
        if b == "head" then return false end
        return a < b
    end)
    return result
end

-- Every position must originate from the native HitZone (or a verified head node),
-- and must have real LOS. No synthetic head offsets / fabricated weakspots.
function M.select_weakspot(breed, point_for_zone, visible)
    if type(point_for_zone) ~= "function" or type(visible) ~= "function" then return nil end
    for _, zone in ipairs(M.weakspot_zones(breed)) do
        local ok, point = pcall(point_for_zone, zone)
        if ok and point then
            local ok_vis, can_see = pcall(visible, point)
            if ok_vis and can_see == true then return {zone = zone, point = point} end
        end
    end
    return nil
end

function M.boss_reserved(boss_seen, enabled)
    return enabled ~= false and boss_seen == true
end
function M.allowed_claw_target(enemy, boss_seen, reserve)
    return enemy ~= nil and (not M.boss_reserved(boss_seen, reserve) or enemy.monster == true)
end
function M.turn_limit(enemy)
    return enemy and enemy.monster and 2.90 or 1.20
end
function M.lock_expired(now, lock, valid, ui, danger, smartpet_busy)
    if not lock then return true end
    if valid ~= true or ui or danger or smartpet_busy then return true end
    return not finite(now) or now > (lock.until_t or lock.deadline or -1)
end

local Recorder = {}
Recorder.__index = Recorder
local function clean(v)
    return tostring(v or "-"):gsub("[^%w_%-.]", "_"):sub(1, 72)
end
local function table_join(tbl, max)
    local out = {}
    for i = 1, math.min(#tbl, max or 14) do out[#out + 1] = clean(tbl[i]) end
    return table.concat(out, ">")
end
function M.new_recorder(logfn)
    return setmetatable({log = logfn, active = nil, last = {}, seq = 0,
        total = 0, manual = 0, automatic = 0, reports = 0, bosses = 0}, Recorder)
end
function Recorder:flush(now, why)
    local a = self.active
    if not a then return end
    local held = a.hold_end_t and a.hold_start_t and (a.hold_end_t - a.hold_start_t) or nil
    if not held and a.hold_start_t and a.hold_last_t then
        held = a.hold_last_t - a.hold_start_t
    end
    local message = string.format(
        "CLAW38 TRACE seq=%d source=%s reason=%s boss=%s target=%s zone=%s hold_s=%s " ..
        "actions=%s lunge=%s hits=%d weakspot=%d crit=%d damage=%.1f profiles=%s native=%s",
        a.seq, a.source, clean(why), tostring(a.boss), clean(a.target_name), clean(a.zone),
        held and string.format("%.3f", math.max(0, held)) or "unknown",
        table_join(a.actions, 18), tostring(a.lunge), a.hits, a.weakspot, a.critical, a.damage,
        table_join(a.profiles, 9), tostring(a.native))
    self.last[#self.last + 1] = message
    if #self.last > 20 then table.remove(self.last, 1) end
    if type(self.log) == "function" then self.log(message) end
    self.active = nil
    return message
end
function Recorder:start(now, source, target, boss, zone)
    if not finite(now) then return end
    self:flush(now, "next-activation")
    self.seq = self.seq + 1
    self.total = self.total + 1
    if source == "auto" then self.automatic = self.automatic + 1 else self.manual = self.manual + 1 end
    if boss then self.bosses = self.bosses + 1 end
    self.active = {
        seq=self.seq, source=source == "auto" and "auto" or "manual",
        target=target, target_name="native-target-unconfirmed", boss=boss==true,
        zone=zone, started=now, expires=now+3.75, actions={}, profiles={},
        last_action=nil, hits=0, weakspot=0, critical=0, damage=0, native=false, lunge=false,
        hold_start_t=nil,hold_last_t=nil,hold_end_t=nil,
    }
end
function Recorder:describe(name)
    if self.active then self.active.target_name = name end
end
function Recorder:hold(now, is_down)
    local a=self.active
    if not a or not finite(now) or a.source~="manual" then return end
    if is_down then
        if not a.hold_start_t then a.hold_start_t=now end
        a.hold_last_t=now
    elseif a.hold_start_t and not a.hold_end_t then a.hold_end_t=now end
end
function Recorder:action(now, action)
    local a=self.active
    if not a or not finite(now) or type(action)~="string" then return end
    if now > a.expires then self:flush(now,"expired");return end
    if a.last_action == action then return end
    -- Exact actions from the native 1.13.4 Chordclaw template; no generic
    -- stabs from another weapon may be mistaken for Chordclaw actions.
    local claw = action == "action_instant_use"
        or action == "action_lunge_aim"
        or action == "action_lunge_aim_transition_from_instant"
        or action == "action_lunge_aim_transition_from_charge"
        or action == "action_lunge_start_from_instant"
        or action == "action_lunge_start_from_charge"
        or action == "action_lunge_attack_start_from_instant"
        or action == "action_lunge_attack_start_from_charge"
        or action == "action_heavy_sticky_attack_1"
        or action == "action_horizontal_attack_1"
        or action == "action_stab_1" or action == "action_stab_2"
        or action == "action_stab_3"
    if claw then
        a.native=true
        a.last_action=action
        if #a.actions < 24 then a.actions[#a.actions+1]=action end
        if action:find("lunge_start",1,true) then a.lunge=true end
    elseif a.last_action and a.last_action ~= "__closed__" then
        a.last_action="__closed__"
        -- Finish after any late sticky/rip reports from the native attack.
        a.expires=math.min(a.expires,now+0.65)
    end
end
function Recorder:hit(now, victim, profile, damage, weakspot, critical)
    local a=self.active
    if not a or not finite(now) or now > a.expires or type(profile)~="string" then return end
    if profile:sub(1,10)~="chordclaw_" then return end
    if a.target and victim and a.target~=victim then return end
    if not finite(damage) or damage<=0 then return end
    a.hits=a.hits+1
    a.damage=a.damage+damage
    a.weakspot=a.weakspot+(weakspot==true and 1 or 0)
    a.critical=a.critical+(critical==true and 1 or 0)
    if #a.profiles<18 then a.profiles[#a.profiles+1]=profile end
    self.reports=self.reports+1
end
function Recorder:tick(now)
    if self.active and finite(now) and now>self.active.expires then self:flush(now,"window-end") end
end
function Recorder:status()
    return {total=self.total,manual=self.manual,automatic=self.automatic,
        reported_hits=self.reports,boss_activations=self.bosses,
        active=self.active and self.active.source or nil,last=self.last[#self.last]}
end
return M
