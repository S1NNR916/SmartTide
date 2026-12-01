-- The only optional VFX accepted are those referenced by the current game's
-- ExplosionTemplates; no arbitrary user-entered resource path is trusted.
local loaded, explosions = pcall(require, "scripts/settings/damage/explosion_templates")
if not loaded or type(explosions) ~= "table" then explosions = {} end
local catalog = {}
local excluded = {
    corruptor_core_erupt = true,
    power_maul_push_shockwave = true,
    stumm_grenade = true,
    smoke_grenade_initial_blast = true,
}

local function collect(list, sfx, scale)
    if type(list) ~= "table" then return end
    for _, resource in ipairs(list) do
        if type(resource) == "string" and string.find(resource, "/", 1, true) then
            local label = string.match(resource, "([^/]+)$")
            if label and not excluded[label] then
                local current = catalog[resource]
                if not current then
                    current = {name = label, vfx = resource, sfx = {}, radius = nil}
                    catalog[resource] = current
                end
                if type(sfx) == "table" and #sfx > 0 then current.sfx = sfx end
                if type(scale) == "table" then
                    current.radius_variable_name = scale.radius_variable_name
                    current.radius = math.max(1, tonumber(scale.min_radius) or 1)
                end
            end
        end
    end
end

for _, entry in pairs(explosions) do
    if type(entry) == "table" then
        collect(entry.vfx, entry.sfx)
        for _, scale in ipairs(entry.scalable_vfx or {}) do
            collect(scale.effects, entry.sfx, scale)
        end
    end
end

return catalog
