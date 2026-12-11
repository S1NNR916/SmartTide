-- Explicitly requested counters only. No per-frame logging, file I/O or account writes.
local M = {}
local function show(mod, message)
    if type(mod.info) == "function" then mod:info("%s", message) end
    if type(mod.echo) == "function" then mod:echo("%s", message) end
end
function M.install(mod, state)
    if type(mod.command) ~= "function" then return end
    mod:command("smartrecoil_status", "Read-only SmartRecoil status and counters", function()
        local stats = state.statistics
        local current = state:category() or "unknown"
        local active = state:active()
        show(mod, string.format(
            "SMARTRECOIL status active=%s local=%s weapon=%s ranged=%d%% melee=%d%% " ..
            "camera=%d/%d ranged_offset=%d/%d snap=%d/%d snap_scoped_reads=%d melee_shake=%d/%d " ..
            "captures=%d resets=%d unknown_weapon=%d errors=%d legacy73=%s",
            tostring(active), tostring(state:is_owner_unit(state.owner.unit)), current,
            math.floor(state:strength("ranged") * 100 + 0.5),
            math.floor(state:strength("melee") * 100 + 0.5),
            stats.camera_attenuated, stats.camera_calls,
            stats.ranged_attenuated, stats.ranged_calls,
            stats.snap_attenuated, stats.snap_calls, stats.snap_reads,
            stats.shake_attenuated, stats.shake_calls,
            stats.captures, stats.resets, stats.unknown_weapon, stats.errors,
            (current == "ranged" and state:strength("ranged") > 0) and "owner" or "available"))
    end)
end
return M
