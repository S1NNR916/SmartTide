-- Mission-local F/G reliability governor. Input decisions remain entirely
-- in SmartAbilitiesPolicy; this module only delays unconfirmed retries.
local M = {}
local function finite(v)
    return type(v) == "number" and v == v and v > -math.huge and v < math.huge
end
local interruptions = {
    ["manual-takeover"] = true, ["preempted"] = true,
    ["setting-off"] = true, ["context-or-build-changed"] = true,
    ["physical-look-takeover"] = true,
    ["smart-penance-disabled-or-completed"] = true,
    ["assail-aim-user-takeover"] = true,
    ["penance-view-preempted"] = true,
    ["claw38-native-aim-preempted"] = true,
}
local delays = {3, 6, 12, 18}
function M.new()
    local history = {}
    local totals = {confirmed = 0, unconfirmed = 0, interrupted = 0, no_input = 0}
    local api = {}
    function api:finish(id, now, gap, issued, confirmed, why)
        if type(id) ~= "string" or not finite(now) then return nil, 0 end
        gap = finite(gap) and math.max(0, math.min(gap, 60)) or 0
        local record = history[id]
        if not record then
            record = {misses = 0, last_reason = "none", retry_after = 0}
            history[id] = record
        end
        record.last_reason = tostring(why or "unknown")
        if confirmed == true then
            record.misses = 0
            record.retry_after = now + gap
            totals.confirmed = totals.confirmed + 1
        elseif issued ~= true then
            record.retry_after = math.max(record.retry_after, now + gap)
            totals.no_input = totals.no_input + 1
        elseif interruptions[why] == true then
            record.retry_after = math.max(record.retry_after, now + gap)
            totals.interrupted = totals.interrupted + 1
        else
            record.misses = math.min(#delays, record.misses + 1)
            record.retry_after = now + gap + delays[record.misses]
            totals.unconfirmed = totals.unconfirmed + 1
        end
        return record.retry_after, record.misses
    end
    function api:rearm_native44(id,now)
        if type(id)~="string" or not finite(now) then return false end
        local r=history[id]
        if not r then return false end
        r.misses=0;r.retry_after=now;r.last_reason="native-paid-return44"
        return true
    end
    function api:summary()
        local highest = 0
        local unreliable = 0
        for _, record in pairs(history) do
            if record.misses > 0 then
                unreliable = unreliable + 1
                highest = math.max(highest, record.misses)
            end
        end
        return {
            confirmed = totals.confirmed, unconfirmed = totals.unconfirmed,
            interrupted = totals.interrupted, no_input = totals.no_input,
            unreliable_abilities = unreliable, max_misses = highest,
        }
    end
    function api:status(id)
        local r = history[id]
        if not r then return nil end
        return {misses = r.misses, retry_after = r.retry_after, last_reason = r.last_reason}
    end
    return api
end
return M
