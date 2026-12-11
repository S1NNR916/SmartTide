-- HOTFIX41: source-identified weapon roles for the INACTIVE Pokuty preset.
-- Darktide 1.13.4 canonical weapon_template IDs + qualitative transcript priors.
-- NOT measured DPS and NOT server gameplay hooks. If weapon identity is unknown,
-- return no prior rather than guessing from localized item display names.
local mod = get_mod("PenanceAdvisor")
mod.penance_weapon_meta = mod.penance_weapon_meta or {}
local API = mod.penance_weapon_meta
API.version = "1.13.4-HF41"
API.evidence = "game_template_id+transcript_qualitative; NOT measured DPS"

-- Values are deliberately bounded comparative priors for preliminary candidates,
-- NEVER penance counts. 'offense' approximates useful uptime, ammo, AoE and armor
-- performance, not raw damage; 'survival' is an off-tank tie-break only.
-- Every pattern corresponds to a directory/file prefix in 1.13.4 source.
-- Do not infer uncertain marketing Mk names from internal _m suffixes.
local PROFILES = {
    {"arc_rifle_p1_", 112, 17, {ranged=true, energy=true, electric_source=true, status_multi=true, proc_fast=true, anti_armor=true}, "cryptic"},
    {"galvanic_rifle_p1_", 43, 5, {ranged=true, energy=true, precision=true, weakspot=true}, "cryptic"},
    {"phosphor_pistol_p1_", 71, 8, {ranged=true, burn=true, sidearm=true, debuff=true}, "cryptic"},
    {"transonic_sword_transonic_knife_p1_", 63, 14, {melee=true, crit=true, light_melee=true}, "cryptic"},
    {"transonic_knife_p1_", 57, 18, {melee=true, crit=true, mobility=true}, "cryptic"},
    {"transonic_sword_p1_", 63, 10, {melee=true, crit=true, anti_armor=true}, "cryptic"},
    {"powermaul_p3_", 109, 42, {melee=true, heavy=true, electric_source=true, stagger=true, control=true, anti_armor=true}, "cryptic"},
    {"lasgun_p2_", 69, 3, {ranged=true, las_weapon=true, weakspot=true, precision=true, charge_attack=true}, "veteran"}, -- Hellbore charged
    {"lasgun_p3_", 112, 9, {ranged=true, las_weapon=true, proc_fast=true, ammo_efficient=true, crit=true}, "veteran"}, -- Recon full-auto
    {"lasgun_p3_", 73, 7, {ranged=true, las_weapon=true, proc_fast=true, ammo_efficient=true}, nil}, -- class-neutral Recon fallback
    {"lasgun_p1_", 48, 4, {ranged=true, las_weapon=true, weakspot=true}, nil},
    {"powersword_p1_", 91, 25, {melee=true, energized=true, anti_armor=true, cleave=true}, "veteran"},
    {"powersword_p2_", 85, 20, {melee=true, energized=true, anti_armor=true, cleave=true}, "veteran"},
    {"forcestaff_p1_", 103, 49, {ranged=true, warp=true, peril=true, stagger=true, control=true, aoe=true, blast=true}, "psyker"}, -- Voidblast/Trauma, area explosion
    {"forcestaff_p2_", 118, 29, {ranged=true, warp=true, peril=true, burn=true, aoe=true, control=true}, "psyker"}, -- Inferno/Purgatus, flame
    {"forcestaff_p3_", 115, 38, {ranged=true, warp=true, peril=true, electric_source=true, control=true, status_multi=true}, "psyker"}, -- Electrokinetic/Surge
    {"forcestaff_p4_", 54, 6, {ranged=true, warp=true, peril=true, weakspot=true, precision=true}, "psyker"}, -- Voidstrike
    {"forcesword_2h_p1_", 103, 24, {melee=true, warp=true, crit=true, aoe=true, cleave=true}, "psyker"},
    {"forcesword_p1_", 67, 30, {melee=true, warp=true, anti_armor=true, block=true}, "psyker"},
    {"ogryn_powermaul_p1_", 116, 56, {melee=true, heavy=true, stagger=true, control=true, blast=true, anti_armor=true}, "ogryn"},
    {"ogryn_powermaul_slabshield_p1_", 73, 74, {melee=true, heavy=true, stagger=true, block=true, shield=true, control=true}, "ogryn"},
    {"ogryn_thumper_p1_", 109, 34, {ranged=true, blast=true, aoe=true, stagger=true, control=true}, "ogryn"},
    {"ogryn_gauntlet_p1_", 78, 17, {ranged=true, blast=true, stagger=true}, "ogryn"},
    {"ogryn_heavystubber_p1_", 74, 12, {ranged=true, proc_fast=true, ammo_heavy=true, suppression=true}, "ogryn"},
    {"ogryn_heavystubber_p2_", 73, 12, {ranged=true, ammo_heavy=true, suppression=true}, "ogryn"},
    {"powermaul_2h_p1_", 104, 52, {melee=true, heavy=true, blast=true, stagger=true, control=true, anti_armor=true}, "zealot"},
    {"thunderhammer_2h_p1_", 106, 22, {melee=true, heavy=true, anti_armor=true, boss_burst=true, stagger=true}, "zealot"},
    {"powersword_2h_p1_", 91, 20, {melee=true, energized=true, cleave=true, crit=true}, "zealot"},
    {"flamer_p1_", 117, 22, {ranged=true, burn=true, aoe=true, control=true, ammo_heavy=true}, "zealot"},
    {"shotpistol_shield_p1_", 86, 76, {ranged=true, shield=true, block=true, stagger=true, sidearm=true}, "adamant"},
    {"powermaul_shield_p1_", 70, 73, {melee=true, shield=true, block=true, stagger=true, control=true}, "adamant"},
    {"dual_shivs_p1_", 97, 46, {melee=true, crit=true, bleed=true, mobility=true, light_melee=true}, "broker"},
    {"needlepistol_p1_", 114, 30, {ranged=true, toxin=true, debuff=true, sidearm=true, status_multi=true}, "broker"},
    {"saw_p1_", 76, 31, {melee=true, toxin=true, stagger=true}, "broker"},
    {"autopistol_p1_", 76, 11, {ranged=true, suppression=true, proc_fast=true}, nil},
    {"dual_autopistols_p1_", 49, 5, {ranged=true, ammo_heavy=true, proc_fast=true}, "broker"},
    {"dual_stubpistols_p1_", 45, 7, {ranged=true, sidearm=true}, "broker"},
    {"combatknife_p1_", 99, 73, {melee=true, mobility=true, crit=true, bleed=true, weakspot=true, light_melee=true}, nil},
    {"combataxe_p3_", 90, 25, {melee=true, crit=true, anti_armor=true, stagger=true}, nil},
    {"combataxe_p1_", 80, 19, {melee=true, crit=true, anti_armor=true}, nil},
    {"combatsword_p1_", 70, 40, {melee=true, parry=true, block=true, control=true}, nil},
    {"combatsword_p2_", 65, 22, {melee=true, cleave=true}, nil},
    {"boltpistol_p1_", 83, 16, {ranged=true, sidearm=true, stagger=true, blast=true}, nil},
    {"bolter_p1_", 72, 16, {ranged=true, anti_armor=true, stagger=true, ammo_heavy=true}, nil},
    {"plasmagun_p1_", 110, 11, {ranged=true, energy=true, anti_armor=true, cleave=true, boss_burst=true}, nil},
    {"shotgun_p1_", 72, 7, {ranged=true, sidearm=true, stagger=true, close=true}, nil},
    {"shotgun_p2_", 74, 7, {ranged=true, sidearm=true, stagger=true, close=true}, nil},
    {"shotgun_p3_", 74, 7, {ranged=true, sidearm=true, stagger=true, close=true}, nil},
    {"shotgun_p4_", 79, 8, {ranged=true, stagger=true, close=true}, nil},
    {"laspistol_p1_", 78, 28, {ranged=true, las_weapon=true, mobility=true, crit=true, sidearm=true}, nil},
    {"stubrevolver_p1_", 59, 9, {ranged=true, sidearm=true, weakspot=true, ammo_heavy=true}, nil},
    {"autogun_p1_", 43, 6, {ranged=true, ammo_heavy=true}, nil},
    {"autogun_p2_", 41, 5, {ranged=true, ammo_heavy=true}, nil},
    {"autogun_p3_", 36, 4, {ranged=true, ammo_heavy=true}, nil},
    {"ogryn_rippergun_p1_", 38, 9, {ranged=true, close=true, ammo_heavy=true}, "ogryn"},
}
local function starts(s, prefix)
    return s:sub(1, #prefix) == prefix
end
local function is_template_id(value)
    return type(value) == "string" and value:match("([%w_]+_p%d+_m%d+)") or nil
end
function API.identity(item)
    if type(item) ~= "table" then return nil end
    for _, name in ipairs({"weapon_template", "parent_pattern", "name"}) do
        local value = item[name]
        local id = is_template_id(value)
        if id then return id:lower() end
    end
    return nil
end
function API.profile(item, archetype)
    local id = API.identity(item)
    if not id then return nil end
    archetype = tostring(archetype or "")
    for _, p in ipairs(PROFILES) do
        if starts(id, p[1]) and (p[5] == nil or p[5] == archetype) then
            local tags = {}
            for k,v in pairs(p[4]) do tags[k] = v end
            return {id=id, family=p[1], offense=p[2], survival=p[3], tags=tags,
                confidence="qualitative_prior", source="game_1.13.4_weapon_id+MisterE_transcripts"}
        end
    end
    return nil
end
function API.tags(item, archetype)
    local p = API.profile(item, archetype)
    return p and p.tags or nil
end

-- Exact, game-sourced talent IDs. Synergies only apply when the equipment has
-- the required capabilities and the LEGAL optimizer actually selects the node.
local TALENT_SYNERGIES = {
    cryptic = {
        cryptic_electrocution_applies_brittleness={tag="electric_source",bonus=34},
        cryptic_damage_vs_electrocuted_scaling_on_charge={tag="electric_source",bonus=25},
        cryptic_electrocution_toughness={tag="electric_source",bonus=10},
        cryptic_melee_crits_electrocute_first={tag="light_melee",bonus=29},
        cryptic_crits_grant_power={tag="crit",bonus=13},
        cryptic_electrocution_push={tag="electric_source",bonus=14},
    },
    veteran = {
        veteran_no_ammo_consumption_on_lasweapon_crit={tag="las_weapon",bonus=27},
        veteran_continous_hits_apply_rending={tag="proc_fast",bonus=31},
        veteran_crits_apply_rending={tag="crit",bonus=15},
        veteran_bonus_crit_chance_on_ammo={tag="proc_fast",bonus=12},
    },
    psyker = {
        psyker_spread_warpfire_on_kill={tag="burn",bonus=28},
        psyker_killing_enemy_with_warpfire_boosts={tag="burn",bonus=28},
        psyker_warpfire_generate_souls={tag="burn",bonus=21},
        psyker_warp_attacks_rending={tag="warp",bonus=13},
    },
    ogryn = {
        ogryn_explosions_burn={tag="blast",bonus=25},
        ogryn_staggering_increases_damage={tag="stagger",bonus=19},
        ogryn_melee_stagger={tag="heavy",bonus=15},
        ogryn_ranged_stance_toughness_regen={tag="ranged",bonus=7},
    },
    zealot = {
        zealot_crits_apply_bleed={tag="crit",bonus=19},
        zealot_crits_grant_cd={tag="crit",bonus=18},
        zealot_backstab_damage={tag="mobility",bonus=12},
    },
    adamant = {
        adamant_staggering_enemies_take_more_damage={tag="stagger",bonus=26},
        adamant_damage_vs_staggered_aura={tag="stagger",bonus=19},
        adamant_staggers_replenish_toughness={tag="stagger",bonus=10},
        adamant_perfect_block_damage_boost={tag="block",bonus=21},
    },
    broker = {
        broker_passive_toxin_infected_enemies_take_increased_damage={tag="toxin",bonus=28},
        broker_passive_toxin_spread_on_kills={tag="toxin",bonus=25},
        broker_passive_damage_after_toxined_enemies={tag="toxin",bonus=18},
        broker_passive_melee_crit_instakill={tag="crit",bonus=18},
        broker_passive_stimm_cd_on_kill={tag="toxin",bonus=12},
    },
}
function API.talent_synergy(archetype, talent_id, tags)
    local rules = TALENT_SYNERGIES[tostring(archetype or "")]
    local rule = rules and rules[tostring(talent_id or "")]
    return rule and tags and tags[rule.tag] and rule.bonus or 0
end
local function equipment_stats(equipment, archetype)
    local profiles, tags = {}, {}
    local damage, survival = 0, 0
    for _, slot in ipairs({"slot_primary", "slot_secondary"}) do
        local p = API.profile(equipment and equipment[slot], archetype)
        if p then
            profiles[slot] = p
            damage = damage + p.offense
            survival = survival + p.survival
            for k,v in pairs(p.tags) do if v then tags[k] = true end end
        end
    end
    -- Complementary coverage; not a blanket bonus for simply owning two guns.
    local first, second = profiles.slot_primary, profiles.slot_secondary
    if first and second then
        if first.tags.control and second.tags.anti_armor then damage = damage + 14 end
        if first.tags.mobility and (second.tags.aoe or second.tags.status_multi) then damage = damage + 15 end
        if first.tags.stagger and second.tags.stagger then survival = survival + 12 end
        if first.tags.toxin and second.tags.toxin then damage = damage + 12 end
        if first.tags.electric_source and second.tags.electric_source then damage = damage + 12 end
    end
    return {offense=damage,survival=survival,profiles=profiles,tags=tags,
        confidence="qualitative_static",measured_dps=false}
end
API.equipment_score = equipment_stats
return API
