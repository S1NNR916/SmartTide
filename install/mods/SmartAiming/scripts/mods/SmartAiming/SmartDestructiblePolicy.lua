-- HOTFIX88. Pure read-only policy for native ranged-damageable mission props.
-- A multiplier such as 0.05 is NOT health or invulnerability: it scales ranged damage.
local M = {}

M.PROPS = {
    filtration_tank = { setting='dt88_filtration', multiplier=0.25, objective=true, liquid=true, rank=1 },
    druglab_tank = { setting='dt88_druglab', multiplier=0.50, objective=true, liquid=true, rank=1 },
    druglab_tank_shield = { setting='dt88_tank_shields', multiplier=nil, objective=true, shield=true, rank=2 },
    electrical_fusebox_01 = { setting='dt88_fuseboxes', multiplier=0.50, objective=true, rank=1 },
    train_cogitator = { setting='dt88_train_cogitators', multiplier=0.50, objective=true, rank=1 },
    heresy_altar = { setting='dt88_heresy_altars', multiplier=0.50, objective=true, rank=1 },
    ice_chunk = { setting='dt88_ice_chunks', multiplier=0.15, objective=true, low_ranged=true, rank=3 },
    -- Event totems can be destroyed, but 0.05 ranged multiplier makes melee
    -- substantially more economical unless actual damage proves otherwise.
    nurgle_totem = { setting='dt88_nurgle_totems', multiplier=0.05, objective=false, low_ranged=true, rank=4 },
    -- Non-mission hanging props. They can fall on allies; no automatic detonation
    -- without proven contextual safety even when enabled manually.
    icicle = { setting='dt88_environmental_hazards', multiplier=0.50, hazard=true, rank=5 },
    hazard_prop = { setting='dt88_environmental_hazards', hazard=true, rank=5 },
    hazard_sphere = { setting='dt88_environmental_hazards', hazard=true, rank=5 },
    explosive_barrel = { setting='dt88_barrels', hazard=true, explosive=true, radius=6, rank=5 },
    fire_barrel = { setting='dt88_barrels', hazard=true, explosive=true, radius=5, rank=5 },
}

M.DEFAULTS = {
    dt88_enabled=true, dt88_filtration=true, dt88_druglab=true,
    dt88_tank_shields=true, dt88_fuseboxes=true, dt88_train_cogitators=true,
    dt88_heresy_altars=true, dt88_ice_chunks=true,
    dt88_nurgle_totems=false, dt88_barrels=false,
    dt88_environmental_hazards=false, dt88_ammo_saving=true,
}

M.MISSION_OBJECTIVES = {
    cm_raid = {
        filtration_tank = {
            objective_cm_raid_destroy_filtration_tanks=true,
            objective_cm_raid_filtration_tank_final_destruction=true,
        },
        druglab_tank = {
            objective_cm_raid_destroy_filtration_tanks=true,
            objective_cm_raid_filtration_tank_final_destruction=true,
        },
        druglab_tank_shield = {
            objective_cm_raid_decode_refraction_field=true,
            objective_cm_raid_filtration_tank_final_destruction=true,
        },
    },
    core_research = {
        ice_chunk = {
            objective_core_research_break_ice=true,
            objective_core_research_heatshields_ice=true,
        },
    },
    psykhanium = {
        ice_chunk = {objective_psykhanium_machine_destroy_ice=true},
    },
}

function M.spec(name)
    return type(name)=='string' and M.PROPS[name] or nil
end

function M.enabled(name, settings)
    local p = M.spec(name)
    if not p then return false end
    if settings.dt88_enabled == false or settings[p.setting] == false then return false end
    if settings[p.setting] == nil and M.DEFAULTS[p.setting] == false then return false end
    return true
end

-- Boolean-only admission; the adapter MUST validate native health, objective
-- phase, attack collider, camera first shooting hit and team geometry separately.
function M.admit(c)
    if not c or not M.enabled(c.name, c.settings or {}) then return false,'disabled_or_unknown' end
    local spec=M.spec(c.name)
    if c.alive ~= true or c.damageable ~= true or c.line_of_sight ~= true then
        return false,'not_damageable_or_visible'
    end
    if spec.objective and c.active_objective ~= true then return false,'objective_inactive' end
    if spec.hazard then
        if c.hazard_safe ~= true then return false,'hazard_unverified' end
        if c.beneficial ~= true then return false,'hazard_no_confirmed_benefit' end
    elseif spec.liquid and c.ally_safe ~= true then
        return false,'toxic_liquid_near_team'
    end
    if (c.settings or {}).dt88_ammo_saving ~= false then
        local ammo=c.ammo
        if not ammo or ammo.known ~= true then return false,'ammo_unknown' end
        local ratio=tonumber(ammo.ratio)
        local magazines=tonumber(ammo.magazines)
        if not ratio or not magazines or magazines<1 then return false,'no_effective_ammo' end
        local mult=spec.multiplier
        if mult and mult<=0.05 then
            if ratio<0.80 or magazines<3 then return false,'totem_melee_preferred' end
        elseif mult and mult<=0.15 then
            if ratio<0.55 or magazines<2 then return false,'low_multiplier_ammo' end
        elseif mult and mult<=0.25 then
            if ratio<0.30 or magazines<1.25 then return false,'medium_multiplier_ammo' end
        elseif ratio<0.13 then
            return false,'reserve_critical'
        end
    end
    return true,'valid'
end

function M.prefer(new_target, enemy)
    if not new_target then return enemy end
    if not enemy then return new_target end
    if new_target.prophet_orb87 and new_target.urgent_orb87 then return new_target end
    if enemy.rescue_focus or enemy.daemon_focus or enemy.disabler or enemy.special then return enemy end
    -- A boss in active combat is worth more than a passive stage prop.
    if enemy.monster or enemy.captain then return enemy end
    -- A mission objective wins only if its native attack point is substantially
    -- closer to the reticle; never blanket steal targets from live enemies.
    if new_target.destructible88 then
        return new_target.score + 0.08 < enemy.score and new_target or enemy
    end
    return new_target.score <= enemy.score + 0.35 and new_target or enemy
end

return M
