-- HOTFIX80: one shared DMF aim/trigger profile with persistent Custom memory.
-- Pure controller: preset selection does not modify any gameplay state directly.
local M = {}

M.presets = {
    legit = { 1.6, 20, 360 },
    semi_rage = { 9.0, 65, 1080 },
    rage = { 18.0, 100, 1080 },
}

local SLIDERS = { 'enemy_fov', 'enemy_strength', 'enemy_max_speed' }
local CUSTOM = { '_smarta80_custom_fov', '_smarta80_custom_strength', '_smarta80_custom_speed' }
local MARKER = '_smarta80_profiles_initialized'
local function bounded(value, default, lo, hi)
    local n = tonumber(value)
    if not n or n ~= n or n == math.huge or n == -math.huge then n = default end
    return math.max(lo, math.min(hi, n))
end
local function sanitize(values)
    return {
        math.floor(bounded(values[1], 6, 0.1, 18) * 10 + 0.5) / 10,
        math.floor(bounded(values[2], 30, 0, 100) + 0.5),
        math.floor(bounded(values[3], 1080, 120, 3000) + 0.5),
    }
end
function M.new(api)
    assert(type(api) == 'table' and type(api.get) == 'function'
        and type(api.set) == 'function', 'Profiles80 requires settings access')
    local controller = { syncing = false }
    local function read_current()
        return sanitize({api.get(SLIDERS[1]), api.get(SLIDERS[2]), api.get(SLIDERS[3])})
    end
    local function write_custom(values)
        local v = sanitize(values)
        for i = 1, 3 do api.set(CUSTOM[i], v[i]) end
    end
    local function read_custom()
        if api.get(CUSTOM[1]) == nil or api.get(CUSTOM[2]) == nil
            or api.get(CUSTOM[3]) == nil then
            local values = read_current()
            write_custom(values)
            return values
        end
        return sanitize({api.get(CUSTOM[1]), api.get(CUSTOM[2]), api.get(CUSTOM[3])})
    end
    local function select_values(values, include_speed)
        local v = sanitize(values)
        controller.syncing = true
        -- HOTFIX146_11: normal speed is a separate, user-controlled slider.
        -- Choosing Rage/Semi/Legit changes FOV and strength only. It may NOT
        -- reset saved speed to 1080 or silently disable Rear360 on speed edit.
        for i = 1, include_speed and 3 or 2 do
            if tonumber(api.get(SLIDERS[i])) ~= v[i] then
                api.set(SLIDERS[i], v[i])
            end
        end
        controller.syncing = false
    end
    function controller:initialize()
        if api.get(MARKER) ~= true then
            -- HOTFIX146_14: fresh installs default RAGE, but an existing
            -- explicit saved profile/custom triple must never be overwritten.
            -- The dropdown default is Rage; no silent Semi Rage migration.
            local selection=api.get('aim_profile80')
            local current=read_current()
            write_custom(current)
            if selection~='custom' and not M.presets[selection] then
                selection='custom'
                api.set('aim_profile80',selection)
            end
            if M.presets[selection] then
                -- Never reset the configured angular rate to a preset value.
                select_values(M.presets[selection])
            end
            api.set(MARKER,true)
        else
            local selection = api.get('aim_profile80')
            if selection ~= 'custom' and not M.presets[selection] then
                selection = 'semi_rage'
                api.set('aim_profile80', selection)
            end
            if selection == 'custom' then
                -- An interrupted previous save is repaired from the sliders.
                local current = read_current()
                write_custom(current)
            else
                read_custom()
                select_values(M.presets[selection])
            end
        end
    end
    function controller:changed(id)
        if self.syncing then return false end
        if id == 'aim_profile80' then
            local choice = api.get(id)
            if choice == 'custom' then
                select_values(read_custom(), true)
            elseif M.presets[choice] then
                select_values(M.presets[choice])
            else
                api.set('aim_profile80', 'custom')
                select_values(read_custom(), true)
            end
            return true
        end
        for i = 1, #SLIDERS do
            if id == SLIDERS[i] then
                -- Speed must remain independent of the selected profile.
                -- A change to FOV/strength still selects Custom as before.
                -- Preserve the custom triple in both cases for an explicit
                -- later Custom selection and a safe interrupted-save recovery.
                write_custom(read_current())
                if id ~= 'enemy_max_speed' and api.get('aim_profile80') ~= 'custom' then
                    api.set('aim_profile80', 'custom')
                end
                return true
            end
        end
        return false
    end
    function controller:values()
        return read_current()
    end
    function controller:custom_values()
        return read_custom()
    end
    function controller:choice()
        return api.get('aim_profile80')
    end
    return controller
end
return M
