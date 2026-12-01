-- Local recoil camera offsets only; native recoil generation and shot direction stay intact.
local M = {}
local unpack_values=table.unpack or unpack
local function pack_values(...) return {n=select('#',...),...} end
local function valid_number(value)
    return type(value) == "number" and value == value
        and value > -math.huge and value < math.huge
end

function M.install(mod, state)
    local Recoil = require("scripts/utilities/recoil")
    assert(type(Recoil.first_person_offset) == "function", "Missing Recoil.first_person_offset")
    assert(type(Recoil.weapon_offset) == "function", "Missing Recoil.weapon_offset")
    local snap_context = nil

    -- Capture the read proxy after initialization and just before camera use.
    mod:hook_safe("PlayerUnitFirstPersonExtension", "init", function(self, context, unit)
        state:capture(self, unit)
    end)
    mod:hook("PlayerUnitFirstPersonExtension", "fixed_update",
        function(original, self, unit, ...)
            state:capture(self, unit)
            return original(self, unit, ...)
        end)
    mod:hook("PlayerUnitFirstPersonExtension", "_update_rotation",
        function(original, self, unit, ...)
            state:capture(self, unit)
            return original(self, unit, ...)
        end)
    mod:hook_safe("PlayerUnitFirstPersonExtension", "destroy", function(self)
        if self and self==state.owner.extension then
            state:reset()
        end
    end)

    -- Scale the native camera part of recoil before it reaches orientation code.
    mod:hook(Recoil, "first_person_offset",
        function(original, template, recoil, movement, locomotion, inair)
            local pitch, yaw = original(template, recoil, movement, locomotion, inair)
            state.statistics.ranged_calls = state.statistics.ranged_calls + 1
            if (pitch==0 and yaw==0) or not valid_number(pitch) or not valid_number(yaw) then
                return pitch,yaw
            end
            local strength = state:ranged_recoil_strength(recoil)
            if strength > 0 then
                state.statistics.ranged_attenuated = state.statistics.ranged_attenuated + 1
                local factor = 1 - strength
                return pitch * factor, yaw * factor
            end
            return pitch, yaw
        end)

    -- Only the native end-of-burst camera snap is filtered. Weapon-offset reads
    -- during shooting, hit prediction and spread evaluation remain unchanged.
    mod:hook(Recoil, "weapon_offset",
        function(original, template, recoil, movement, locomotion, inair)
            local pitch, yaw = original(template, recoil, movement, locomotion, inair)
            if snap_context and recoil == snap_context.recoil then
                state.statistics.snap_reads = state.statistics.snap_reads + 1
                if not valid_number(pitch) or not valid_number(yaw) or (pitch == 0 and yaw == 0) then
                    return pitch, yaw
                end
                state.statistics.snap_attenuated = state.statistics.snap_attenuated + 1
                local factor = 1 - snap_context.strength
                return pitch * factor, yaw * factor
            end
            return pitch, yaw
        end)

    mod:hook("PlayerUnitWeaponRecoilExtension", "_snap_camera",
        function(original, self, ...)
            state.statistics.snap_calls = state.statistics.snap_calls + 1
            if not self or self._is_local_unit~=true or self._player~=state.owner.player
                or not state.owner.extension or self._weapon_extension ~= state.owner.extension._weapon_extension
                or not self._recoil_component then return original(self, ...) end
            local strength=state:strength("ranged")
            if strength==0 or state:category()~="ranged" then return original(self, ...) end
            local previous = snap_context
            snap_context = {recoil = self._recoil_component, strength = strength}
            local result = pack_values(pcall(original, self, ...))
            snap_context = previous
            if not result[1] then error(result[2], 0) end
            return unpack_values(result,2,result.n)
        end)
end
return M
