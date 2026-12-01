-- First-person animation camera stabilization and narrowly scoped melee impact FX.
local M = {}
local unpack_values=table.unpack or unpack
local function pack_values(...) return {n=select('#',...),...} end
local function finite(value)
    return type(value) == "number" and value == value
        and value > -math.huge and value < math.huge
end
local swing_events = {}
for _, direction in ipairs({"up", "down", "left", "right"}) do
    for _, kind in ipairs({"no_damage", "light", "medium", "heavy"}) do
        swing_events["swing_impact_" .. direction .. "_" .. kind] = true
    end
end

function M.install(mod, state)
    local BaseCamera = require("scripts/managers/camera/cameras/base_camera")
    assert(type(BaseCamera.update) == "function", "Missing BaseCamera.update")
    local source_events = setmetatable({}, {__mode = "k"})

    -- The native camera animation shader blends root rotation/translation with
    -- an animated first-person pose. Only reduce this cosmetic contribution.
    mod:hook("FirstPersonAnimationCamera", "update",
        function(original, self, dt, position, rotation, data)
            state.statistics.camera_calls = state.statistics.camera_calls + 1
            if not self then
                return original(self, dt, position, rotation, data)
            end
            local strength = state:camera_strength(self._root_unit)
            if strength <= 0 then
                return original(self, dt, position, rotation, data)
            end
            if strength == 1 then
                state.statistics.camera_attenuated = state.statistics.camera_attenuated + 1
                return BaseCamera.update(self, dt, position, rotation, data)
            end
            local ok, new_position, new_rotation = pcall(function()
                local natural = 1
                if Managers and Managers.save then
                    local account = Managers.save:account_data()
                    local interface = account and account.interface_settings
                    local value = interface and interface.camera_movement_offset_sway_intensity
                    if finite(value) then
                        natural = math.max(0, math.min(1, value / 100))
                    end
                end
                local intensity = natural * (1 - strength)
                if intensity <= 0 then return position, rotation end

                local rot_offset = Quaternion.identity()
                local pos_offset = Vector3.zero()
                local root = self._root_unit
                if ALIVE and ALIVE[root] then
                    local pose = Unit.local_pose(self._first_person_unit, self._animation_object_id)
                    pos_offset = Matrix4x4.translation(pose)
                    rot_offset = Matrix4x4.rotation(pose)
                end
                local raw_rotation = Quaternion.multiply(rotation, rot_offset)
                local raw_position = position + Quaternion.rotate(raw_rotation, pos_offset)
                return Vector3.lerp(position, raw_position, intensity),
                    Quaternion.lerp(rotation, raw_rotation, intensity)
            end)
            if not ok then
                state.statistics.errors = state.statistics.errors + 1
                return original(self, dt, position, rotation, data)
            end
            state.statistics.camera_attenuated = state.statistics.camera_attenuated + 1
            return BaseCamera.update(self, dt, new_position, new_rotation, data)
        end)

    -- The engine names melee impact shake events explicitly. Preserve all
    -- received-damage, pounce, stagger, environment and other warning shakes.
    mod:hook_safe("CameraShakeEvent", "init", function(self, event_name)
        if swing_events[event_name] == true then
            source_events[self] = event_name
        end
    end)
    mod:hook("CameraShakeEvent", "_apply_shake_event",
        function(original, self, dt, camera_data, camera_position)
            state.statistics.shake_calls = state.statistics.shake_calls + 1
            if not source_events[self] then
                return original(self, dt, camera_data, camera_position)
            end
            local strength = state:strength("melee")
            if strength <= 0 or state:category() ~= "melee" then
                return original(self, dt, camera_data, camera_position)
            end
            local before = self._sway_intensity
            local native_intensity = finite(before) and before or 1
            self._sway_intensity = native_intensity * (1 - strength)
            local result = pack_values(pcall(original, self, dt, camera_data, camera_position))
            self._sway_intensity = before
            if not result[1] then error(result[2], 0) end
            state.statistics.shake_attenuated = state.statistics.shake_attenuated + 1
            return unpack_values(result,2,result.n)
        end)
end
return M
