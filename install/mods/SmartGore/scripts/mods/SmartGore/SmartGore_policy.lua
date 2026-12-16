-- SmartGore 2.1.0: deterministic, kill-report-only cosmetic policy.
local Policy = {}
local valid_categories = {melee=true, ranged=true, grenade=true, psyker=true, ability=true}
local variants = {primary=true, light=true, heavy=true, special=true, charged=true, unknown=true}
local types = {direct=true, area=true, dot=true, chain=true}
local variant_chance = {primary=1, light=0.80, heavy=1.25, special=0.90, charged=1.30, unknown=0.65}
local kind_chance = {direct=1, area=0.85, chain=0.70, dot=0.45}

local function number(value, default, minimum, maximum)
    if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
        value = default
    end
    if value < minimum then return minimum end
    if value > maximum then return maximum end
    return value
end
Policy.number = number

local function identifier(name)
    return type(name) == "string" and #name > 0 and #name <= 160 and
        string.match(name, "^[%w_]+$") ~= nil
end

function Policy.resolve(profile, attack_type, sources)
    if type(profile) ~= "table" or not identifier(profile.name) then
        return nil, "missing_profile_id"
    end
    if not sources or type(sources.profiles) ~= "table" then
        return nil, "missing_source_catalog"
    end
    local source = sources.profiles[profile.name]
    if type(source) ~= "table" or not valid_categories[source.category] or
       not variants[source.variant] or not types[source.kind] or
       type(sources.families) ~= "table" or not sources.families[source.family] then
        return nil, "unverified_profile"
    end
    if source.kind == "direct" then
        if source.category == "melee" and attack_type == "ranged" then
            return nil, "conflicting_attack_type"
        end
        if source.category == "ranged" and attack_type == "melee" and
           source.variant ~= "special" then
            return nil, "conflicting_attack_type"
        end
    end
    return source, "exact_damage_profile"
end

function Policy.select(settings, source, is_critical, is_weakspot, family_defaults)
    if type(settings) ~= "table" or type(source) ~= "table" then
        return nil, "invalid_context"
    end
    if settings.gore_enabled_v215 == false then return nil, "disabled" end
    local category = source.category
    if not valid_categories[category] then return nil, "invalid_category" end
    if settings["category_" .. category .. "_enabled_v215"] == false then
        return nil, "category_off"
    end
    local root = "family_" .. tostring(source.family)
    if settings[root .. "_enabled_v215"] == false then
        return nil, "family_off"
    end
    local variant = source.variant
    if not variants[variant] then return nil, "invalid_variant" end
    if variant ~= "primary" then
        local setting = settings[root .. "_" .. variant .. "_enabled_v215"]
        local fallback = variant ~= "unknown" and
            (variant ~= "special" or category == "melee")
        if setting == nil then setting = fallback end
        if setting ~= true then return nil, "variant_off" end
    end
    if source.kind == "dot" and
       not (settings.allow_dot_gore == true and settings[root .. "_allow_dot"] == true) then
        return nil, "dot_disabled"
    end
    if (source.kind == "area" or source.kind == "chain") and
       (settings.allow_area_gore_v215 == false or settings[root .. "_allow_area_v215"] == false) then
        return nil, "area_or_chain_disabled"
    end
    local defaults = type(family_defaults) == "table" and family_defaults or {}
    local base_chance = number(settings[root .. "_chance_v215"], defaults.chance or 25, 0, 100)
    if base_chance <= 0 then return nil, "chance_zero" end
    local extra_critical = is_critical and
        number(settings[root .. "_critical_bonus_v215"], defaults.critical_bonus or 10, 0, 50) or 0
    local extra_weakspot = is_weakspot and
        number(settings[root .. "_weakspot_bonus_v215"], defaults.weakspot_bonus or 10, 0, 50) or 0
    -- 4.7.26: blood is a per-kill roll. Gib is exactly the requested
    -- fraction of that probability for EACH verified weapon/damage profile.
    local blood_probability
    local style = settings.gore_style_v217
    local style_factor = style == "classic" and 0.72 or style == "vivid" and 0.86 or 1.0
    local blood_base = number(settings.blood_chance_v225, 35, 0, 100)
    local family_weight = base_chance / 35
    blood_probability = number(blood_base * family_weight *
        variant_chance[variant] * kind_chance[source.kind] * style_factor
        + extra_critical * 0.30 + extra_weakspot * 0.30, 0, 0, 100)
    local probability = number(blood_probability *
        number(settings.gib_relative_to_blood_v225, 50, 0, 100) / 100, 0, 0, 100)
    -- A zero probability remains a valid profile: do not activate extra effects.
    return {
        intensity = number(settings[root .. "_intensity_v215"], defaults.intensity or 1, 1, 5),
        chance = probability,
        blood_chance = blood_probability,
        enable_force_gibbing = true,
        override_gibbing_type = settings[root .. "_gib_type"] or "off",
        override_hit_zone = "off",
        multiplier_gib_push_force = number(settings[root .. "_gib_push_v215"], defaults.gib_push or 1, 1, 3),
        multiplier_ragdoll_push_force = number(settings[root .. "_ragdoll_push_v215"], defaults.ragdoll_push or 1, 1, 3),
        add_extra_vfx = settings[root .. "_vfx"] or "off",
        enable_sfx = settings[root .. "_sfx"] == true,
        enable_for_special_attack = false,
    }, "on"
end

local function shallow_copy(value)
    local copy = {}
    for key, v in pairs(value) do copy[key] = v end
    return copy
end

local function allowed(lookup, name)
    if type(lookup) ~= "table" then return false end
    if lookup[name] == name or lookup[name] == true then return true end
    for _, value in pairs(lookup) do if value == name then return true end end
    return false
end

local function scale_force(value, factor)
    if factor <= 1 then return value end
    if type(value) == "number" then return number(value * factor, value, -500, 500) end
    if type(value) == "table" then
        local copy = shallow_copy(value)
        for i = 1, #copy do
            if type(copy[i]) == "number" then
                copy[i] = number(copy[i] * factor, copy[i], -500, 500)
            end
        end
        return copy
    end
    return value
end

function Policy.modified_profile(profile, hit_zone, settings, is_critical, allowed_types, allowed_zones)
    if type(profile) ~= "table" or type(settings) ~= "table" then
        return nil, hit_zone, "invalid_profile"
    end
    if profile.skip_gibbing or (profile.only_allow_gibbing_on_critical_strike and not is_critical) then
        return nil, hit_zone, "native_veto"
    end
    local copy = shallow_copy(profile)
    local strength = 35 + 15 * number(settings.intensity, 1, 1, 5)
    if settings.enable_force_gibbing then
        copy.gibbing_power = math.max(number(copy.gibbing_power, 0, 0, 300), strength)
        if is_critical and type(copy.critical_strike) == "table" then
            copy.critical_strike = shallow_copy(copy.critical_strike)
            copy.critical_strike.gibbing_power = math.max(
                number(copy.critical_strike.gibbing_power, 0, 0, 300), strength
            )
        end
    end
    local gib_type = settings.override_gibbing_type
    if gib_type and gib_type ~= "off" and allowed(allowed_types, gib_type) then
        copy.gibbing_type = gib_type
        if is_critical and type(copy.critical_strike) == "table" then
            if copy.critical_strike == profile.critical_strike then
                copy.critical_strike = shallow_copy(copy.critical_strike)
            end
            copy.critical_strike.gibbing_type = gib_type
        end
    end
    local override_zone = settings.override_hit_zone
    if override_zone and override_zone ~= "off" and allowed(allowed_zones, override_zone) then
        hit_zone = override_zone
    end
    copy.gib_push_force = scale_force(copy.gib_push_force, settings.multiplier_gib_push_force or 1)
    copy.ragdoll_push_force = scale_force(copy.ragdoll_push_force, settings.multiplier_ragdoll_push_force or 1)
    return copy, hit_zone
end

return Policy
