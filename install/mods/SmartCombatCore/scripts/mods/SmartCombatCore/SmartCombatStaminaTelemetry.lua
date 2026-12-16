-- Smart Family v4.7.10.47; original part 11, subpart 1 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    -- HOTFIX7 / Darktide 1.13.3: the native stamina component only exposes
    -- current_fraction, last_drain_time and regeneration_paused. Absolute
    -- current/max stamina must be calculated through the same Stamina utility
    -- used by the game's stamina HUD and stamina drain logic. Resolve lazily:
    -- this module is installed while the mod loader is still starting up.
    local native_stamina, native_stamina_checked
    local function native_stamina_utility()
        if native_stamina_checked then return native_stamina end
        native_stamina_checked = true
        local ok, value = pcall(require, "scripts/utilities/attack/stamina")
        if ok and type(value) == "table" and type(value.current_and_max_value) == "function" then
            native_stamina = value
        end
        return native_stamina
    end

    function mod._sd_read_stamina(unit, now)
        if not unit then return nil end
        local t = tonumber(now) or _now()
        if not t or t~=t or t==math.huge or t==-math.huge then return nil end
        local previous = mod._stamina_sample
        if previous and t<(previous.t or 0) then previous=nil;mod._stamina_sample=nil end
        if previous and previous.unit == unit and t - (previous.t or 0) <= CFG.STAMINA_SAMPLE_MAX_AGE then
            return previous
        end

        local current, maximum, source
        local ok_ext, ext = pcall(ScriptUnit.has_extension, unit, "stamina_system")
        if ok_ext and ext then
            local function call_number(name)
                local fn = ext[name]
                if type(fn) ~= "function" then return nil end
                local ok, value = pcall(fn, ext)
                value=ok and tonumber(value) or nil
                return value and value==value and value~=math.huge and value~=-math.huge and value or nil
            end
            current = call_number("current_stamina") or call_number("stamina") or call_number("current")
            maximum = call_number("max_stamina") or call_number("maximum_stamina") or call_number("maximum")
            if current ~= nil and maximum and maximum > 0 then source = "extension" end
        end

        if not source then
            local ude = _unit_data(unit)
            if ude then
                local ok_component, component = pcall(ude.read_component, ude, "stamina")
                local ok_archetype, archetype = pcall(ude.archetype, ude)
                local base_stamina = ok_archetype and archetype and archetype.stamina or nil
                local native = native_stamina_utility()
                if ok_component and component and base_stamina and native then
                    -- Native function: includes archetype base stamina, weapon
                    -- modifier and current stat-buff stamina modifier. Never
                    -- probe nonexistent fields such as component.current_stamina.
                    local ok_value, value, max_value = pcall(
                        native.current_and_max_value, unit, component, base_stamina)
                    value, max_value = tonumber(value), tonumber(max_value)
                    if ok_value and value and max_value and value == value and max_value == max_value
                        and value > -math.huge and value < math.huge
                        and max_value > 0 and max_value < math.huge then
                        current = math.max(0, math.min(value, max_value))
                        maximum = max_value
                        source = "unit-data:stamina-native"
                    end
                end
            end
        end
        if not source then return nil end

        current = math.max(0, math.min(current, maximum))
        local regen = previous and previous.unit == unit and tonumber(previous.regen_rate) or 0
        if previous and previous.unit == unit and t > (previous.t or 0) and current > (previous.value or current) then
            local instant = (current - (previous.value or current)) / math.max(0.001, t - previous.t)
            local a = CFG.STAMINA_REGEN_EMA_ALPHA
            regen = regen and regen > 0 and (regen * (1 - a) + instant * a) or instant
        end
        local sample = { unit = unit, value = current, max = maximum, fraction = current / maximum,
            regen_rate = math.max(0, regen or 0), t = t, source = source }
        mod._stamina_sample = sample
        if mod._stamina_source_logged ~= source then
            mod._stamina_source_logged = source
            mod:info("STAMINA RUNTIME source=%s current=%.3f max=%.3f", tostring(source), current, maximum)
        end
        return sample
    end

    -- Resolve the weapon's native stamina template without a weapon-name allowlist. If the live
    -- tweak API cannot be queried, return conservative one-segment fallbacks.
end
