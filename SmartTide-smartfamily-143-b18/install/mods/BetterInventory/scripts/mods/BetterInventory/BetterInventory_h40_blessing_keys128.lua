-- HOTFIX128: language-independent blessing identity registry.
-- Source: original native localization keys labelled in the bundled
-- Enhanced_descriptions catalogue; each live entry must match EXACTLY.
-- English H40 profile labels below are CONFIGURATION keys, not a language dependency.
-- Every write still uses the native ID from the live sticker book.
local BY_PROFILE = {
    ["Adhesive Charge"] = {"loc_trait_bespoke_grenades_stick_to_monsters_and_damage", "loc_trait_bespoke_grenades_stick_to_monsters_and_damage_desc"},
    ["Agile"] = {"loc_trait_bespoke_dodge_count_reset_on_weakspot_hit", "loc_trait_bespoke_dodge_count_reset_on_weakspot_hit_and_weakspot_damage", "loc_trait_bespoke_dodge_count_reset_on_weakspot_hit_and_weakspot_damage_desc"},
    ["Armourbane"] = {"loc_trait_bespoke_rend_armor_on_charged_shots", "loc_trait_bespoke_rend_armor_on_charged_shots_desc"},
    ["Between the Eyes"] = {"loc_trait_bespoke_suppression_negation_on_weakspot", "loc_trait_bespoke_suppression_negation_on_weakspot_desc"},
    ["Bladed Momentum"] = {"loc_trait_bespoke_stacking_melee_rending_on_cleave", "loc_trait_bespoke_stacking_melee_rending_on_cleave_desc", "loc_trait_bespoke_stacking_rending_on_cleave"},
    ["Blaze Away"] = {"loc_trait_bespoke_power_bonus_on_continuous_fire", "loc_trait_bespoke_power_bonus_on_continuous_fire_alternative", "loc_trait_bespoke_power_bonus_on_continuous_fire_alternative_desc", "loc_trait_bespoke_power_bonus_on_continuous_fire_desc"},
    ["Blazing Spirit"] = {"loc_trait_bespoke_warp_burninating_on_crit", "loc_trait_bespoke_warpfire_burn_on_crit", "loc_trait_bespoke_warpfire_burn_on_crit_desc"},
    ["Bloodletter"] = {"loc_trait_bespoke_bleed_on_activated_hit", "loc_trait_bespoke_bleed_on_activated_hit_desc"},
    ["Bloodthirsty"] = {"loc_trait_bespoke_guaranteed_melee_crit_on_activated_kill", "loc_trait_bespoke_guaranteed_melee_crit_on_activated_kill_desc"},
    ["Both Barrels"] = {"loc_trait_bespoke_reload_speed_on_ranged_weapon_special_kill", "loc_trait_bespoke_reload_speed_on_ranged_weapon_special_kill_desc"},
    ["Brutal Momentum"] = {"loc_trait_bespoke_infinite_cleave_on_weakspot_kill", "loc_trait_bespoke_infinite_cleave_on_weakspot_kill_desc"},
    ["Can Opener"] = {"loc_trait_bespoke_armor_rending_bayonette", "loc_trait_bespoke_armor_rending_bayonette_crowbar", "loc_trait_bespoke_armor_rending_bayonette_crowbar_desc", "loc_trait_bespoke_armor_rending_bayonette_desc"},
    ["Cavalcade"] = {"loc_trait_bespoke_stacking_crit_bonus_on_continuous_fire", "loc_trait_bespoke_stacking_crit_bonus_on_continuous_fire_desc"},
    ["Ceaseless Barrage"] = {"loc_trait_bespoke_suppression_on_continuous_fire", "loc_trait_bespoke_suppression_on_continuous_fire_desc"},
    ["Chained Deathblow"] = {"loc_trait_bespoke_increased_crit_chance_on_weakspot_kill", "loc_trait_bespoke_increased_crit_chance_on_weakspot_kill_desc"},
    ["Charmed Reload"] = {"loc_trait_bespoke_ammo_refill_from_reserve_on_crit", "loc_trait_bespoke_ammo_refill_from_reserve_on_crit_desc"},
    ["Concentrated Fire"] = {"loc_trait_bespoke_crit_chance_on_chained_weakspot_hits", "loc_trait_bespoke_crit_chance_on_chained_weakspot_hits_desc"},
    ["Confident Strike"] = {"loc_trait_bespoke_toughness_recovery_on_chained_attacks", "loc_trait_bespoke_toughness_recovery_on_chained_attacks_desc"},
    ["Cranial Grounding"] = {"loc_chained_weakspot_hits_increase_finesse_and_reduce_overheat", "loc_chained_weakspot_hits_increase_finesse_and_reduce_overheat_desc"},
    ["Crucian Roulette"] = {"loc_trait_bespoke_crit_chance_based_on_ammo_left", "loc_trait_bespoke_crit_chance_based_on_ammo_left_desc"},
    ["Deadly Accurate"] = {"loc_trait_bespoke_crit_weakspot_finesse", "loc_trait_bespoke_crit_weakspot_finesse_desc"},
    ["Deathblow"] = {"loc_trait_bespoke_infinite_melee_cleave_on_weakspot_kill", "loc_trait_bespoke_infinite_melee_cleave_on_weakspot_kill_desc"},
    ["Deathspitter"] = {"loc_trait_bespoke_increase_power_on_close_kill", "loc_trait_bespoke_increase_power_on_close_kill_desc"},
    ["Decapitator"] = {"loc_trait_bespoke_stacking_rending_on_one_hit_kills", "loc_trait_bespoke_stacking_rending_on_one_hit_kills_desc"},
    ["Decimator"] = {"loc_trait_bespoke_chained_hits_increases_power", "loc_trait_bespoke_chained_hits_increases_power_desc"},
    ["Deflector"] = {"loc_trait_bespoke_can_block_ranged", "loc_trait_bespoke_can_block_ranged_desc"},
    ["Desperado"] = {"loc_talent_veteran_increased_melee_crit_chance_and_melee_finesse", "loc_trait_bespoke_crit_chance_on_successful_dodge", "loc_trait_bespoke_crit_chance_on_successful_dodge_desc"},
    ["Dumdum"] = {"loc_trait_bespoke_consecutive_hits_increases_close_damage", "loc_trait_bespoke_consecutive_hits_increases_close_damage_desc"},
    ["Efficiency"] = {"loc_trait_bespoke_first_shot_ammo_cost_reduction", "loc_trait_bespoke_first_shot_ammo_cost_reduction_desc"},
    ["Energy Leakage"] = {"loc_power_bonus_scaled_on_heat", "loc_power_bonus_scaled_on_heat_desc"},
    ["Enhanced Voltaic Arcs"] = {"loc_trait_bespoke_enhanced_arc_jumps_angle", "loc_trait_bespoke_enhanced_arc_jumps_angle_desc"},
    ["Execution"] = {"loc_trait_bespoke_damage_vs_stagger", "loc_trait_bespoke_damage_vs_stagger_desc"},
    ["Fire Frenzy"] = {"loc_trait_bespoke_increase_close_damage_on_close_kill", "loc_trait_bespoke_increase_close_damage_on_close_kill_desc"},
    ["Flechette"] = {"loc_trait_bespoke_bleed_on_crit_ranged", "loc_trait_bespoke_bleed_on_crit_ranged_desc"},
    ["Flesh Tearer"] = {"loc_trait_bespoke_bleed_on_crit_melee", "loc_trait_bespoke_bleed_on_crit_melee_desc"},
    ["Full Bore"] = {"loc_trait_bespoke_power_bonus_on_hitting_single_enemy_with_all", "loc_trait_bespoke_power_bonus_on_hitting_single_enemy_with_all_desc"},
    ["Gets Hot!"] = {"loc_trait_bespoke_crit_chance_scaled_on_heat", "loc_trait_bespoke_crit_chance_scaled_on_heat_desc"},
    ["Ghost"] = {"loc_trait_bespoke_count_as_dodge_vs_ranged_on_weakspot", "loc_trait_bespoke_count_as_dodge_vs_ranged_on_weakspot_desc"},
    ["Hammerblow"] = {"loc_trait_bespoke_stacking_increase_impact_on_hit", "loc_trait_bespoke_stacking_increase_impact_on_hit_desc"},
    ["Hand-Cannon"] = {"loc_trait_bespoke_rending_on_crit", "loc_trait_bespoke_rending_on_crit_desc"},
    ["Haymaker"] = {"loc_trait_bespoke_heavy_chained_hits_increases_killing_blow_chance", "loc_trait_bespoke_heavy_chained_hits_increases_killing_blow_chance_desc"},
    ["Headhunter"] = {"loc_trait_bespoke_weakspot_stacking_crit_chance", "loc_trait_bespoke_weakspot_stacking_crit_chance_desc"},
    ["Headtaker"] = {"loc_trait_bespoke_increase_power_on_hit", "loc_trait_bespoke_increase_power_on_hit_desc"},
    ["Heatsink"] = {"loc_reduce_fixed_overheat_amount", "loc_reduce_fixed_overheat_amount_desc"},
    ["High Voltage"] = {"loc_trait_bespoke_damage_bonus_vs_electrocuded", "loc_trait_bespoke_damage_bonus_vs_electrocuded_desc"},
    ["Hit & Run"] = {"loc_trait_bespoke_count_as_dodge_vs_ranged_on_close_kill", "loc_trait_bespoke_count_as_dodge_vs_ranged_on_close_kill_desc"},
    ["Infernus"] = {"loc_trait_bespoke_burninating_on_crit", "loc_trait_bespoke_burninating_on_crit_desc"},
    ["Inspiring Barrage"] = {"loc_trait_bespoke_toughness_on_continuous_fire", "loc_trait_bespoke_toughness_on_continuous_fire_alternative", "loc_trait_bespoke_toughness_on_continuous_fire_alternative_desc", "loc_trait_bespoke_toughness_on_continuous_fire_desc"},
    ["Lacerate"] = {"loc_trait_bespoke_bleed_on_non_weakspot_hit", "loc_trait_bespoke_bleed_on_non_weakspot_hit_desc"},
    ["Last Guard"] = {"loc_trait_block_break_pushes", "loc_trait_block_break_pushes_new", "loc_trait_block_break_pushes_new_desc"},
    ["Lethal Proximity"] = {"loc_trait_bespoke_close_explosion", "loc_trait_bespoke_close_explosion_desc"},
    ["Man-Stopper"] = {"loc_trait_bespoke_cleave_on_crit", "loc_trait_bespoke_cleave_on_crit_and_stagger", "loc_trait_bespoke_cleave_on_crit_and_stagger_desc"},
    ["Mercy Killer"] = {"loc_trait_bespoke_increased_weakspot_damage_on_bleeding", "loc_trait_bespoke_increased_weakspot_damage_on_bleeding_desc"},
    ["No Guts, No Glory"] = {"loc_trait_bespoke_toughness_regen_on_punching_elites", "loc_trait_bespoke_toughness_regen_on_punching_elites_desc"},
    ["No Respite"] = {"loc_trait_bespoke_stagger_count_bonus_damage", "loc_trait_bespoke_stagger_count_bonus_damage_desc"},
    ["Opening Salvo"] = {"loc_talent_veteran_bonus_crit_chance_on_ammo", "loc_trait_bespoke_power_bonus_on_first_shot", "loc_trait_bespoke_power_bonus_on_first_shot_desc"},
    ["Opportunist"] = {"loc_trait_bespoke_armor_penetration_against_staggered", "loc_trait_bespoke_melee_rending_vs_staggered", "loc_trait_bespoke_melee_rending_vs_staggered_desc"},
    ["Penetrating Flame"] = {"loc_trait_bespoke_armor_rending_from_dot_burning", "loc_trait_bespoke_armor_rending_from_dot_burning_desc"},
    ["Perfect Strike"] = {"loc_trait_bespoke_pass_past_armor_on_crit_new", "loc_trait_bespoke_pass_past_armor_on_crit_new_desc"},
    ["Pinning Fire"] = {"loc_trait_bespoke_stacking_power_bonus_on_staggering_enemies", "loc_trait_bespoke_stacking_power_bonus_on_staggering_enemies_desc"},
    ["Pinpointing target"] = {"loc_trait_bespoke_power_bonus_based_on_charge_time_ranged", "loc_trait_bespoke_power_bonus_based_on_charge_time_ranged_desc"},
    ["Point Blank"] = {"loc_trait_bespoke_crit_chance_bonus_on_melee_kills", "loc_trait_bespoke_crit_chance_bonus_on_melee_kills_desc"},
    ["Powderburn"] = {"loc_trait_bespoke_recoil_reduction_and_suppression_increase_on_close_kills", "loc_trait_bespoke_recoil_reduction_and_suppression_increase_on_close_kills_desc"},
    ["Power Cycler"] = {"loc_trait_bespoke_extended_activation_duration_and_stagger_on_chained_attacks", "loc_trait_bespoke_extended_activation_duration_and_stagger_on_chained_attacks_desc"},
    ["Power Surge"] = {"loc_trait_bespoke_explosion_on_activated_attacks_on_armor", "loc_trait_bespoke_explosion_on_activated_attacks_on_armor_new", "loc_trait_bespoke_explosion_on_activated_attacks_on_armor_new_desc"},
    ["Precognition"] = {"loc_ability_psyker_overcharge_weakspot", "loc_trait_bespoke_dodge_grants_finesse_bonus", "loc_trait_bespoke_dodge_grants_finesse_bonus_desc"},
    ["Puncture"] = {"loc_trait_bespoke_bleed_on_ranged", "loc_trait_bespoke_bleed_on_ranged_desc"},
    ["Rampage"] = {"loc_trait_bespoke_increased_melee_damage_on_multiple_hits", "loc_trait_bespoke_increased_melee_damage_on_multiple_hits_desc"},
    ["Relentless Strikes"] = {"loc_trait_bespoke_power_bonus_on_same_enemy_attacks", "loc_trait_bespoke_power_bonus_on_same_enemy_attacks_desc"},
    ["Rev it Up"] = {"loc_trait_bespoke_movement_speed_on_activation", "loc_trait_bespoke_movement_speed_on_activation_desc"},
    ["Riposte"] = {"loc_trait_bespoke_dodge_grants_crit_chance", "loc_trait_bespoke_dodge_grants_crit_chance_desc"},
    ["Rising Heat"] = {"loc_trait_bespoke_power_bonus_scaled_on_heat", "loc_trait_bespoke_power_bonus_scaled_on_heat_desc"},
    ["Roaring Advance"] = {"loc_trait_bespoke_movement_speed_on_continuous_fire", "loc_trait_bespoke_movement_speed_on_continuous_fire_desc"},
    ["Run 'n' Gun"] = {"loc_trait_bespoke_allow_hipfire_while_sprinting_and_bonus_stats", "loc_trait_bespoke_allow_hipfire_while_sprinting_and_bonus_stats_desc"},
    ["Savage Sweep"] = {"loc_trait_bespoke_increased_attack_cleave_on_multiple_hits", "loc_trait_bespoke_increased_attack_cleave_on_multiple_hits_desc"},
    ["Scattershot"] = {"loc_trait_bespoke_crit_chance_on_hitting_multiple_with_one_shot", "loc_trait_bespoke_crit_chance_on_hitting_multiple_with_one_shot_desc"},
    ["Shattering Impact"] = {"loc_trait_bespoke_armor_rend_on_projectile_hit", "loc_trait_bespoke_armor_rend_on_projectile_hit_desc"},
    ["Shock & Awe"] = {"loc_trait_bespoke_hit_mass_consumption_reduction_on_kill", "loc_trait_bespoke_hit_mass_consumption_reduction_on_kill_desc"},
    ["Shred"] = {"loc_trait_bespoke_chained_hits_increases_crit_chance", "loc_trait_bespoke_chained_hits_increases_crit_chance_desc"},
    ["Skullcrusher"] = {"loc_trait_bespoke_staggered_targets_receive_increased_damage_debuff", "loc_trait_bespoke_staggered_targets_receive_increased_damage_debuff_desc"},
    ["Slaughterer"] = {"loc_trait_bespoke_increase_power_on_kill", "loc_trait_bespoke_increase_power_on_kill_desc"},
    ["Speedload"] = {"loc_trait_bespoke_reload_speed_on_slide", "loc_trait_bespoke_reload_speed_on_slide_desc"},
    ["Stripped Down"] = {"loc_trait_bespoke_increased_sprint_speed", "loc_trait_bespoke_increased_sprint_speed_desc"},
    ["Sunder"] = {"loc_trait_bespoke_infinite_armor_cleave_on_activated_attacks", "loc_trait_bespoke_infinite_armor_cleave_on_activated_attacks_and_heavy_damage", "loc_trait_bespoke_infinite_armor_cleave_on_activated_attacks_and_heavy_damage_desc"},
    ["Superiority"] = {"loc_trait_bespoke_elite_kills_grants_stackable_melee_power", "loc_trait_bespoke_elite_kills_grants_stackable_melee_power_desc", "loc_trait_bespoke_elite_kills_grants_stackable_power", "loc_trait_bespoke_elite_kills_grants_stackable_power_desc"},
    ["Surge"] = {"loc_trait_bespoke_double_shot_on_crit", "loc_trait_bespoke_double_shot_on_crit_and_crit_chance", "loc_trait_bespoke_double_shot_on_crit_and_crit_chance_desc", "loc_trait_bespoke_double_shot_on_primary_crit_and_crit_chance", "loc_trait_bespoke_double_shot_on_primary_crit_and_crit_chance_desc"},
    ["Surgical"] = {"loc_trait_bespoke_crit_chance_based_on_aim_time", "loc_trait_bespoke_crit_chance_based_on_aim_time_desc"},
    ["Sustained Fire"] = {"loc_trait_bespoke_followup_shots_ranged_damage", "loc_trait_bespoke_followup_shots_ranged_damage_desc"},
    ["Tenderiser"] = {"loc_trait_bespoke_increased_power_on_weapon_special_follow_up_hits", "loc_trait_bespoke_increased_power_on_weapon_special_follow_up_hits_desc"},
    ["Terrifying Barrage"] = {"loc_trait_bespoke_suppression_on_close_kill", "loc_trait_bespoke_suppression_on_close_kill_desc"},
    ["Thrust"] = {"loc_trait_bespoke_power_bonus_based_on_charge_time", "loc_trait_bespoke_power_bonus_based_on_charge_time_desc"},
    ["Thunderous"] = {"loc_trait_bespoke_targets_receive_rending_debuff", "loc_trait_bespoke_targets_receive_rending_debuff_desc"},
    ["Trickshooter"] = {"loc_trait_bespoke_power_bonus_on_chained_weakspot_hits", "loc_trait_bespoke_power_bonus_on_chained_weakspot_hits_desc"},
    ["Uncanny Strike"] = {"loc_trait_bespoke_stacking_rending_debuff_on_weakspot", "loc_trait_bespoke_stacking_rending_debuff_on_weakspot_desc", "loc_trait_bespoke_stacking_rending_on_weakspot"},
    ["Unstable Power"] = {"loc_trait_bespoke_warp_charge_power_bonus", "loc_trait_bespoke_warp_charge_power_bonus_desc"},
    ["Unstoppable Force"] = {"loc_trait_bespoke_pass_past_armor_and_damage_on_heavy_attack", "loc_trait_bespoke_pass_past_armor_and_damage_on_heavy_attack_desc"},
    ["Warp Nexus"] = {"loc_trait_bespoke_increased_crit_chance_scaled_on_peril", "loc_trait_bespoke_increased_crit_chance_scaled_on_peril_desc"},
    ["Weight of Fire"] = {"loc_trait_bespoke_faster_charge_on_chained_attacks", "loc_trait_bespoke_faster_charge_on_chained_attacks_desc"},
    ["Wrath"] = {"loc_trait_bespoke_chained_hits_increases_cleave", "loc_trait_bespoke_chained_hits_increases_cleave_desc"},
}

local Registry = {}
local function valid_string(value)
    return type(value)=="string" and value~=""
end
local function match(entry, candidates)
    if type(entry)~="table" or not valid_string(entry.id) then return false end
    for _, key in ipairs(candidates) do
        if entry.id==key or entry.display_name_key==key
           or entry.description_key==key then return true end
    end
    return false
end

-- Targets are selected by exact, unique native code, never by the UI language.
function Registry.resolve(labels, catalogue)
    if type(labels)~="table" or type(catalogue)~="table" then
        return nil, "invalid_profile_or_catalogue"
    end
    local targets, used, skipped = {}, {}, {}
    for slot, name in ipairs(labels) do
        local keys = BY_PROFILE[name]
        if not keys and type(name)=="string" and name:match("^loc_[%w_]+$") then
            keys={name}
        end
        if not keys then
            skipped[#skipped+1]="unknown_profile_label_slot_"..tostring(slot)
        else
            local found, duplicate = nil, false
            for _, entry in ipairs(catalogue) do
                if match(entry,keys) then
                    if found and found.id~=entry.id then duplicate=true;break end
                    found=entry
                end
            end
            if duplicate then
                skipped[#skipped+1]="ambiguous_native_id_slot_"..tostring(slot)
            elseif not found then
                skipped[#skipped+1]="absent_from_native_book_slot_"..tostring(slot)
            elseif used[found.id] then
                skipped[#skipped+1]="duplicate_native_id_slot_"..tostring(slot)
            else
                local rank
                for _, tier in ipairs(found.tiers or {}) do
                    local value=tonumber(tier.tier)
                    if value and value>0 and value==math.floor(value) then
                        rank=math.max(rank or 0,value)
                    end
                end
                if not rank then
                    skipped[#skipped+1]="missing_native_tiers_slot_"..tostring(slot)
                else
                    used[found.id]=true
                    targets[#targets+1]={id=found.id,rarity=rank,label=name}
                end
            end
        end
    end
    -- Caller may prioritize verified subset; unresolvable profile labels
    -- must not prohibit the separate completion phase.
    local reason=#skipped>0 and table.concat(skipped, ",") or nil
    return targets,reason
end
function Registry.has_label(name) return BY_PROFILE[name]~=nil end
Registry._test={keys=BY_PROFILE,match=match}
return Registry
