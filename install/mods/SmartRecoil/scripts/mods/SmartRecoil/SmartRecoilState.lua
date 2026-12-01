-- Central owner, configuration and safe weapon classification.
local M = {}
local function finite(value)
    return type(value) == "number" and value == value
        and value > -math.huge and value < math.huge
end
local function clamp01(value)
    return math.max(0, math.min(1, value))
end

function M.new(mod)
    local WeaponTemplate
    local ok, result = pcall(require, "scripts/utilities/weapon/weapon_template")
    if ok and type(result) == "table" then WeaponTemplate = result end

    local state = {
        mod = mod,
        owner = {unit = nil, recoil = nil, player = nil},
        cache = {unit = nil, template = nil, category = nil},
        statistics = {
            ranged_calls = 0,
            ranged_attenuated = 0,
            snap_calls = 0,
            snap_reads = 0,
            snap_attenuated = 0,
            camera_calls = 0,
            camera_attenuated = 0,
            shake_calls = 0,
            shake_attenuated = 0,
            captures = 0,
            resets = 0,
            unknown_weapon = 0,
            errors = 0,
        },
    }

    local defaults = {
        rcs_enabled = true,
        rcs_ranged_enabled = true,
        rcs_melee_enabled = true,
        rcs_ranged_strength = 100,
        rcs_melee_strength = 100,
    }

    function state:get(key)
        local value = defaults[key]
        if type(mod.get) == "function" then
            local worked, saved = pcall(mod.get, mod, key)
            if worked and saved ~= nil then value = saved end
        end
        return value
    end

    function state:active()
        return mod._rcs_ready == true and mod._rcs_live ~= false
            and self:get("rcs_enabled") == true
    end

    function state:configured_strength(category)
        if category ~= "melee" and category ~= "ranged" then return 0 end
        if self:get("rcs_" .. category .. "_enabled") ~= true then return 0 end
        local amount = tonumber(self:get("rcs_" .. category .. "_strength"))
        if not finite(amount) then return 0 end
        return clamp01(amount / 100)
    end

    function state:strength(category)
        if not self:active() then return 0 end
        return self:configured_strength(category)
    end

    function state:reset()
        self.owner.unit = nil
        self.owner.recoil = nil
        self.owner.player = nil
        self.owner.extension = nil
        self.cache.unit = nil
        self.cache.extension = nil
        self.cache.action = nil
        self.cache.template = nil
        self.cache.category = nil
        self.statistics.resets = self.statistics.resets + 1
    end

    -- Read component proxies are stable per unit in PlayerUnitDataExtension.
    function state:capture(extension, unit)
        if mod._rcs_live==false or not extension or extension._is_local_unit~=true then return false end
        if not unit or not extension._recoil_component or not extension._player then
            return false
        end
        if self.owner.unit~=unit or self.owner.recoil~=extension._recoil_component
            or self.owner.player~=extension._player or self.owner.extension~=extension then
            self.cache.action = nil
            self.cache.extension = nil
            self.cache.unit = nil
            self.cache.template = nil
            self.cache.category = nil
            self.statistics.captures = self.statistics.captures + 1
        end
        self.owner.unit = unit
        self.owner.recoil = extension._recoil_component
        self.owner.player = extension._player
        self.owner.extension = extension
        return true
    end

    function state:is_owner_unit(unit)
        if not unit or self.owner.unit ~= unit then return false end
        local pm=Managers and Managers.player
        if pm and type(pm.local_player_safe)=="function" then
            local core=type(get_mod)=="function" and get_mod("SmartCombatCore")
            local shared=core and (not core.is_enabled or core:is_enabled()) and core.smart_api
            local player
            if shared and shared.forecast_local_player then
                player=shared:forecast_local_player()
            else
                local ok,value=pcall(pm.local_player_safe,pm,1)
                if ok then player=value end
            end
            if not player or player~=self.owner.player or player.player_unit~=unit then return false end
        end
        if Unit and type(Unit.alive) == "function" then
            local worked, alive = pcall(Unit.alive, unit)
            if not worked or alive ~= true then return false end
        end
        return true
    end

    local function current_category(self, unit)
        local data = ScriptUnit.has_extension(unit, "unit_data_system")
        local cache = self.cache
        if data ~= cache.extension or unit ~= cache.unit then
            cache.unit, cache.extension, cache.action = unit, data, nil
            cache.template, cache.category = nil, nil
        end
        if not data then return nil end
        -- The native read proxy lives with the unit-data extension. The equipped
        -- Mark inside it can change between any two consumers.
        local action = cache.action
        if not action then
            action = data:read_component("weapon_action")
            cache.action = action
        end
        local name = action and action.template_name
        if name and name == cache.template and cache.category then return cache.category end
        cache.template, cache.category = nil, nil
        if not name or name == "none" then return nil end
        local template = WeaponTemplate.current_weapon_template(action)
        if not template then return nil end
        if WeaponTemplate.is_melee(template) then
            cache.category = "melee"
        elseif WeaponTemplate.is_ranged(template) then
            cache.category = "ranged"
        end
        cache.template = name
        return cache.category
    end

    function state:category()
        local unit = self.owner.unit
        if not self:is_owner_unit(unit) or not WeaponTemplate or not ScriptUnit then return nil end
        local ok, category = pcall(current_category, self, unit)
        if not ok then
            self.cache.action, self.cache.category, self.cache.template = nil, nil, nil
            self.statistics.errors = self.statistics.errors + 1
            return nil
        end
        if not category then self.statistics.unknown_weapon = self.statistics.unknown_weapon + 1 end
        return category
    end

    function state:camera_strength(unit)
        if not unit or unit ~= self.owner.unit or not self:active() then return 0 end
        return self:configured_strength(self:category())
    end

    function state:ranged_recoil_strength(recoil)
        if not recoil or recoil~=self.owner.recoil then return 0 end
        local strength=self:strength("ranged")
        return strength>0 and self:category()=="ranged" and strength or 0
    end

    return state
end
return M
