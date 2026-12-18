-- HOTFIX96: pure boss shield exposure policy. No writes to game state.
local M = {}
local function finite(v)
    return type(v)=="number" and v==v and v~=math.huge and v~=-math.huge
end
local exact_shield_templates = {
    renegade_captain=true, cultist_captain=true,
    twin_captain_one=true, twin_captain_two=true,
    spillway_wizard=true,
}
function M.classify(template, toughness_percent, invulnerable, native_name)
    if invulnerable == true then return "invulnerable" end
    local linked = type(template)=="table" and type(template.linked_actor)=="string"
        and template.linked_actor ~= ""
    local name = type(template)=="string" and template or native_name
    local known = linked or (type(name)=="string" and exact_shield_templates[name]==true)
    if not known then return "none" end
    if not finite(toughness_percent) then return "unknown" end
    if toughness_percent > 0.005 then return "shielded" end
    return "exposed"
end
function M.blocked(state)
    return state == "shielded" or state == "invulnerable" or state == "unknown"
end
-- R16: a native void shield clamps every hit to max * max_hit_percent and
-- drops the overflow (_calculate_toughness_damage_minion), and it is stagger
-- immune; big single hits and stagger tools stay reserved for the exposed
-- window. Liquid fire ticks (flame_grenade_liquid_area_fire_burning:
-- void_shield 1, power 50) stay far below the cap and each hit restarts the
-- 6 s shield regeneration delay, so the fire grenade keeps value on a shield.
local shield_efficient = { fire = true }
function M.shield_efficient(def)
    return type(def) == "table" and shield_efficient[def.kind] == true
end
function M.emergency_claw(talent, toughness, pressure, charges, boss_engaged, health, tti)
    if talent ~= true or not finite(toughness) or toughness > 0.24
        or not finite(charges) or charges < 1 or boss_engaged == true then return false end
    if type(pressure)~="table" then return false end
    local nearby = tonumber(pressure.total) or 0
    local unstaggered = tonumber(pressure.unstaggered) or 0
    local high = tonumber(pressure.high) or 0
    if charges >= 2 then
        -- Spend one in a genuine fight but keep another for the next elite/boss.
        return unstaggered >= 2 and (high >= 1 or nearby >= 4)
    end
    -- With the FINAL charge, require an exceptional, observable survival crisis.
    -- The caller additionally requires a real, visible and strikeable target;
    -- the ability is never cast into empty space for a free toughness refresh.
    return toughness <= 0.12 and finite(health) and health <= 0.25
        and (unstaggered >= 3 and high >= 1 or unstaggered >= 5)
        and (not finite(tti) or tti <= 1.1)
end
return M
