-- SmartGore 2.1.0: balanced, cosmetic-only defaults by verified damage family.
-- Per family: intensity (1-5), base kill chance (%), critical bonus (%),
-- weakspot bonus (%), gib force multiplier, ragdoll force multiplier.
-- The base chance is adjusted by the named attack variant and damage kind.
local rows = {
    knife          = {1, 20,  8, 10, 1.00, 1.00},
    chain          = {3, 43, 12, 10, 1.20, 1.15},
    power_sword    = {3, 42, 12, 12, 1.20, 1.15},
    power_maul     = {2, 35, 10,  8, 1.25, 1.25},
    thunder_hammer = {4, 55, 12,  8, 1.60, 1.50},
    force_sword    = {3, 40, 10, 12, 1.20, 1.15},
    ogryn_melee    = {3, 46, 10,  8, 1.40, 1.35},
    sword          = {2, 27, 10, 10, 1.10, 1.05},
    axe            = {3, 36, 10, 10, 1.25, 1.15},
    blunt          = {1, 19,  8,  8, 1.15, 1.20},
    melee_other    = {1, 20,  8,  8, 1.00, 1.00},
    las            = {1, 16,  8, 10, 1.00, 1.00},
    auto           = {1, 18,  8, 10, 1.05, 1.00},
    stub           = {1, 21,  8, 10, 1.10, 1.05},
    shotgun        = {2, 37, 10, 10, 1.25, 1.20},
    bolter         = {4, 59, 12, 12, 1.45, 1.35},
    plasma         = {3, 49, 10, 10, 1.40, 1.30},
    melta          = {3, 46, 10, 10, 1.30, 1.20},
    flame          = {1, 14,  5,  5, 1.00, 1.00},
    arc            = {2, 25,  8,  8, 1.10, 1.05},
    ogryn_ranged   = {3, 40, 10, 10, 1.40, 1.35},
    ranged_other   = {1, 24,  8,  8, 1.00, 1.00},
    staff_voidblast= {3, 44, 10, 10, 1.35, 1.25},
    staff_inferno  = {1, 12,  5,  5, 1.00, 1.00},
    staff_electro  = {2, 23,  8,  8, 1.10, 1.05},
    staff_voidstrike={3, 45, 10, 12, 1.35, 1.25},
    psyker_assail  = {1, 24, 10, 10, 1.05, 1.00},
    psyker_smite   = {2, 20,  8,  8, 1.10, 1.05},
    psyker_brain   = {3, 48, 10, 12, 1.30, 1.20},
    psyker_other   = {1, 22,  8,  8, 1.00, 1.00},
    grenade_frag   = {3, 50, 10,  8, 1.45, 1.35},
    grenade_krak   = {4, 58, 10,  8, 1.55, 1.45},
    grenade_fire   = {1, 12,  5,  5, 1.00, 1.00},
    grenade_smoke  = {1, 10,  0,  0, 1.00, 1.00},
    grenade_ogryn  = {3, 54, 10,  8, 1.50, 1.40},
    grenade_other  = {2, 32,  8,  8, 1.20, 1.15},
    veteran        = {2, 27, 10, 10, 1.10, 1.10},
    zealot         = {2, 28, 10, 10, 1.15, 1.10},
    ogryn_ability  = {3, 35, 10,  8, 1.35, 1.30},
    skitarii       = {2, 28, 10, 10, 1.15, 1.10},
    arbites        = {2, 27, 10,  8, 1.15, 1.10},
    scum           = {2, 29, 10, 10, 1.15, 1.10},
    ability_other  = {1, 24,  8,  8, 1.00, 1.00},
}

local balanced = {}
for name, row in pairs(rows) do
    balanced[name] = {
        intensity = row[1],
        chance = row[2],
        critical_bonus = row[3],
        weakspot_bonus = row[4],
        gib_push = row[5],
        ragdoll_push = row[6],
    }
end
return balanced
