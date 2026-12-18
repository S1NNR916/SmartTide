-- HOTFIX75: one-time override of OLD saved DMF options, not only default_value.
-- Leave unrelated user settings and per-character selections untouched.
local dmf = get_mod("DMF")
local M = {}
local KEY = "_modpack_hotfix75_settings_applied"
local FIXED = {
    SmartMelee = {
        smart_melee_trigger23 = true,
        smart_melee_lmb_combo = true,
        smart_melee_aggressive_v49 = true,
        smart_melee_aim19 = true,
        smart_melee_sweep_group43 = true,
        smart_melee_aim_lmb_only20 = false,
    },
    SmartDefense = {
        defense_counter_while_blocking = false,
        defense_auto_horde_push = false,
    },
    PenanceAdvisor = {
        smart_auto_penance_mode = true,
    },
}

local function apply_hotfix75()
    if dmf:get(KEY) == true then
        return true, "already_applied"
    end
    local changed = 0
    local required = {"SmartMelee", "SmartDefense", "PenanceAdvisor"}
    for _, name in ipairs(required) do
        local mod = type(get_mod) == "function" and get_mod(name) or nil
        if not mod or type(mod.get) ~= "function" or type(mod.set) ~= "function" then
            return false, "mod_unavailable_" .. name
        end
        for option, value in pairs(FIXED[name]) do
            local ok_get, old = pcall(mod.get, mod, option)
            if not ok_get then return false, "read_failed_" .. name .. "." .. option end
            if old ~= value then
                local ok_set = pcall(mod.set, mod, option, value, name == "PenanceAdvisor")
                if not ok_set then return false, "write_failed_" .. name .. "." .. option end
                changed = changed + 1
            end
            local ok_verify, actual = pcall(mod.get, mod, option)
            if not ok_verify or actual ~= value then
                return false, "verify_failed_" .. name .. "." .. option
            end
        end
    end
    dmf:set(KEY, true, false)
    if type(dmf.save_unsaved_settings_to_file) == "function" then
        dmf.save_unsaved_settings_to_file()
    end
    dmf:info("MODPACK HOTFIX75 DMF one-time-settings-override changed=%d keys=9 persisted=true", changed)
    return true, "applied", changed
end

-- R11 8 (user command "Wlacz oba"): one-time enable of the smart block counter and the
-- automatic horde push. Runs after HOTFIX75, so a fresh install also ends enabled.
-- Later user changes are kept: this marker is written once.
local KEY_R11 = "_modpack_r11_counter_push_applied"
local FIXED_R11 = {
    defense_counter_while_blocking = true,
    defense_auto_horde_push = true,
}

local function apply_r11()
    if dmf:get(KEY_R11) == true then
        return true, "already_applied"
    end
    local mod = type(get_mod) == "function" and get_mod("SmartDefense") or nil
    if not mod or type(mod.get) ~= "function" or type(mod.set) ~= "function" then
        return false, "mod_unavailable_SmartDefense"
    end
    local changed = 0
    for option, value in pairs(FIXED_R11) do
        local ok_get, old = pcall(mod.get, mod, option)
        if not ok_get then return false, "read_failed_SmartDefense." .. option end
        if old ~= value then
            local ok_set = pcall(mod.set, mod, option, value, false)
            if not ok_set then return false, "write_failed_SmartDefense." .. option end
            changed = changed + 1
        end
        local ok_verify, actual = pcall(mod.get, mod, option)
        if not ok_verify or actual ~= value then
            return false, "verify_failed_SmartDefense." .. option
        end
    end
    dmf:set(KEY_R11, true, false)
    if type(dmf.save_unsaved_settings_to_file) == "function" then
        dmf.save_unsaved_settings_to_file()
    end
    dmf:info("MODPACK R11 DMF one-time-settings-override changed=%d keys=2 persisted=true", changed)
    return true, "applied", changed
end

function M.apply()
    local ok75, reason75, changed75 = apply_hotfix75()
    local ok11, reason11, changed11 = apply_r11()
    if ok75 ~= true then return false, reason75 end
    if ok11 ~= true then return false, reason11 end
    return true, reason11, (tonumber(changed75) or 0) + (tonumber(changed11) or 0)
end

M.target_values = FIXED
M.marker = KEY
M.target_values_r11 = FIXED_R11
M.marker_r11 = KEY_R11
return M
