-- HOTFIX132: Brain Burst heavy-only; tactical dome from real team pressure.
-- SmartAbilities HOTFIX54 (v4.7.10.94): class-scoped F/G opportunities. Pure Lua 5.1 decisions.
-- No engine globals, game-state writes, resource grants, camera changes or direct casts.
local M = {}
local Resource142 = nil
function M.set_resource142(policy)
    if policy and type(policy.proactive)=="function"
        and type(policy.cap_pressure)=="function" then Resource142=policy end
end
-- HOTFIX54: Only these FIVE non-Psyker/non-Skitarii classes receive tactical
-- opportunity balancing. The native safety, input and resource gates stay put.
M.opportunity54_classes = {veteran=true, zealot=true, ogryn=true, adamant=true, broker=true}
local function opportunity54(def)
    return def and M.opportunity54_classes[def.class] == true
end

-- Shared value judgement BEFORE aiming and AFTER the genuine first-contact
-- projectile forecast. Pure: no spells, simulated hits, or game-state writes.
-- The LAST grenade remains protected by the separate native crisis gate.
function M.renewable_group(def,group)
    if not group or group.incomplete20 or (group.unstaggered or 0)<1 then return false end
    if def.kind=="frag" then return group.unstaggered>=3 end
    if def.kind=="mine" then return group.unstaggered>=2 and (group.high or 0)>=1 end
    if def.kind=="smoke" then return (group.shooters or 0)>=3 end
    return false
end
function M.impact_worthy54(def, s, group)
    if not opportunity54(def) or type(group)~="table" then return false end
    local k=def.kind
    local total=group.total or 0
    local unstaggered=group.unstaggered or 0
    local high=group.high or 0
    local allies=s and s.ally_danger==true
    if k=="stun" or k=="flash" or k=="quick_flash" then
        return unstaggered>=4 or (high>=1 and unstaggered>=2)
            or (allies and unstaggered>=2)
    elseif k=="frag" or k=="fire" or k=="tox" then
        return (total>=4 and unstaggered>=3)
            or (high>=1 and total>=2 and unstaggered>=2)
            or (allies and high>=1 and unstaggered>=1)
    elseif k=="big_frag" then
        return (total>=5 and unstaggered>=3)
            or (high>=1 and total>=3 and unstaggered>=2)
            or (allies and high>=1 and unstaggered>=2)
    elseif k=="mine" then
        return (high>=1 and total>=3 and unstaggered>=2)
            or (allies and high>=1 and unstaggered>=2)
    elseif k=="smoke" then
        return (group.shooters or 0)>=2 and
            (allies or (s and (s.toughness or 1)<=.75))
    elseif k=="rock" or k=="krak" then
        return (group.hard or 0)>=1 or (group.boss or 0)>=1
            or (k=="rock" and group.anchor_sniper==true and unstaggered>=1)
            or (high>=1 and total>=2 and unstaggered>=2)
            or (allies and high>=1 and unstaggered>=1)
    end
    return false
end
-- Finite chemical grenade: only known newly affected recipients justify
-- the less conservative final-charge exception. Unknown coverage is not fresh.
function M.tox_fresh_opportunity11(group,s)
    if type(group)~="table" then return false end
    local total,high,live=group.tox_new11 or 0,group.tox_new_high11 or 0,
        group.tox_new_uncontrolled11 or 0
    return (total>=4 and live>=3) or (high>=1 and total>=2 and live>=2)
        or (s and s.ally_danger==true and high>=1 and live>=1)
end
-- HF66: expensive single-boss grenades only when their KIND is appropriate.
-- This predicate runs both while choosing a target and on native impact.
local function boss_open(e)
    return e and (e.monster ~= true or (e.boss_shield_state ~= "shielded"
        and e.boss_shield_state ~= "invulnerable"
        and e.boss_shield_state ~= "unknown"))
end
M.boss_open = boss_open
function M.boss_grenade_worthy66(def,group,target,s)
    if not def or not def.throwable or type(group)~="table" or (group.boss or 0)<1
        or not target or target.visible ~= true or target.monster ~= true
        or target.alive ~= true or target.forbidden == true or not boss_open(target) then return false end
    local hp=tonumber(target.health_fraction)
    if hp and hp < .22 then return false end
    local kind=def.kind
    if kind=="krak" or kind=="rock" then return true end
    if kind=="arc" then
        return s and s.rules and s.rules.cryptic_arc_grenade_gives_brittleness == true
    end
    return false
end
-- HOTFIX146_14 continuation: a native Rock/Krak DIRECT collision on the
-- originally selected live enemy is not a boss-only event. The coordinator
-- must still prove exact Actor.unit(hit.actor)==selected unit, valid native
-- first contact, no forbidden-near zone and current target selection.
-- This is policy evidence, not a synthetic projectile or hit confirmation.
function M.direct_impact_worthy14614(def,group,target,s)
    if type(def)~="table" or def.throwable~=true
        or (def.kind~="rock" and def.kind~="krak")
        or type(target)~="table" or target.alive~=true
        or target.visible~=true or target.engaged~=true
        or target.forbidden==true or target.controlled==true
        or not boss_open(target) or type(group)~="table" then return false end
    local distance=tonumber(target.distance)
    if not distance or distance~=distance or distance<2 or distance>56 then
        return false
    end
    if M.boss_grenade_worthy66(def,group,target,s) then return true end
    -- Krak should not replace a cheap ordinary shot against a soft target.
    if def.kind=="krak" then
        return target.crusher==true or target.bulwark==true
            or target.hard==true or target.reaper==true
    end
    -- Rock has true direct-hit value on a single dangerous specialist.
    -- Allow exactly that native-selected victim, never an arbitrary wall/actor.
    return target.sniper==true or target.special==true
        or target.disabler==true or target.crusher==true
        or target.bulwark==true or target.reaper==true
        or target.hard==true
        or (target.elite==true and s and s.ally_danger==true)
end
-- Snapshot-only rescue arbitration. The runtime computes native impact without RNG.
function M.holy_worthy33(s,group)
    return type(group)=="table" and not group.incomplete20 and
        ((group.unstaggered or 0)>=4 or ((group.high or 0)>=1 and (group.unstaggered or 0)>=2)
        or s.ally_danger==true and (group.unstaggered or 0)>=2)
end
local function beast_rescue_candidate(s,id)
    local caps=s.beast_caps and s.beast_caps[id]
    if not caps then return nil end
    local best
    for _,e in ipairs(s.enemies or {}) do
        local c=caps[e.unit]
        if c and e.beast_rescue and e.alive and e.visible and not e.controlled and not e.forbidden
            and e.distance<=c.range and e.distance>=(c.min_distance or 0) and e.dot>=(c.dot or -1) then
            local value=(c.forced and 30 or 0)+(c.throwable and 0 or 40)-e.distance*.5
            if not best or value>best.value then
                best={unit=e.unit,enemy=e,value=value,beast_rescue=true}
            end
        end
    end
    return best
end

-- Exact PlayerAbilities identities, NOT localized talent names or fuzzy substrings.
M.registry = {
    dauntless_prayer = {class="dauntless",dynamic_slot=true,kind="dauntless_prayer",setting="smart_dauntless_prayer",gap=2,budget=1.0,weapon="dauntless_prayer",native_item="content/items/weapons/player/dauntless_beads"},
    dauntless_holy_grenade = {class="dauntless",dynamic_slot=true,kind="holy",setting="smart_dauntless_holy_grenade",gap=2,budget=2.0,throwable=true,weapon="holy_grenade",native_item="content/items/weapons/player/grenade_holy"},
    dauntless_whip = {class="dauntless",dynamic_slot=true,kind="dauntless_whip",setting="smart_dauntless_whip",gap=.75,budget=.55,faith_action="dauntless_whip",weapon="dauntless_whip",native_item="content/items/weapons/player/dauntless_whip"},
    dauntless_banner = {class="dauntless",dynamic_slot=true,kind="dauntless_banner",setting="smart_dauntless_banner",gap=2,budget=1.4,faith_action="place_predicted_unit",weapon="dauntless_banner",native_item="content/items/weapons/player/dauntless_banner"},
    dauntless_buff_drone = {class="dauntless",dynamic_slot=true,kind="dauntless_buff_drone",setting="smart_dauntless_buff_drone",gap=2,budget=.9,faith_action="place_predicted_unit",weapon="dauntless_area_buff_drone",native_item="content/items/weapons/player/dauntless_drone_area_buff"},
    dauntless_syringe = {class="dauntless",dynamic_slot=true,kind="dauntless_syringe",setting="smart_dauntless_syringe",gap=2,budget=.8,faith_action="use_syringe",weapon="dauntless_syringe",native_item="content/items/weapons/player/dauntless_syringe_p1_m1"},
    cryptic_chordclaw = { class = "cryptic", slot = "combat_ability", kind = "claw", setting = "smart_chordclaw", gap = 2.0, budget = 0.65 },
    cryptic_force_field = { class = "cryptic", slot = "grenade_ability", kind = "field", setting = "smart_force_field", gap = 6.0, budget = 0.38 },
    arc_grenade = { class = "cryptic", slot = "grenade_ability", kind = "arc", setting = "smart_arc_grenade", gap = 5.0, budget = 1.4, throwable = true, weapon = "arc_grenade" },
    adamant_shout = { class = "adamant", slot = "combat_ability", kind = "shout", setting = "smart_arbites_shout", gap = 2.0, budget = 0.35, hold_release = true },
    adamant_shout_improved = { class = "adamant", slot = "combat_ability", kind = "shout", setting = "smart_arbites_shout", gap = 2.0, budget = 0.35, hold_release = true },
    adamant_charge = { class = "adamant", slot = "combat_ability", kind = "charge", setting = "smart_arbites_charge", gap = 3.0, budget = 0.55 },
    adamant_stance = { class = "adamant", slot = "combat_ability", kind = "stance", setting = "smart_arbites_stance", gap = 3.0, budget = 0.4 },
    adamant_area_buff_drone = { class = "adamant", slot = "combat_ability", kind = "drone", setting = "smart_arbites_drone", gap = 6.0, budget = 1.0, weapon = "adamant_area_buff_drone" },
    adamant_grenade = { class = "adamant", slot = "grenade_ability", kind = "frag", setting = "smart_arbites_grenade", gap = 5.0, budget = 1.4, throwable = true, weapon = "adamant_grenade" },
    adamant_grenade_improved = { class = "adamant", slot = "grenade_ability", kind = "frag", setting = "smart_arbites_grenade", gap = 5.0, budget = 1.4, throwable = true, weapon = "adamant_grenade" },
    adamant_shock_mine = { class = "adamant", slot = "grenade_ability", kind = "mine", setting = "smart_arbites_mine", gap = 7.0, budget = 1.8, throwable = true, weapon = "shock_mine" },
    -- IDs are exact player_abilities identities (not talent or localization keys).
    -- Runtime adapter fails closed unless the native input/action profile exists.
    -- Existing Skitarii abilities are kept; Arbites shout uses corrected native hold/release.
    veteran_combat_ability_stance = { class="veteran",slot="combat_ability",kind="ranged_stance",setting="smart_veteran_f",gap=2,budget=.5 ,hold_release=true },
    veteran_combat_ability_stance_improved = { class="veteran",slot="combat_ability",kind="ranged_stance",setting="smart_veteran_f",gap=2,budget=.5 ,hold_release=true },
    veteran_combat_ability_shout = { class="veteran",slot="combat_ability",kind="team_shout",setting="smart_veteran_f",gap=3,budget=.7 ,hold_release=true },
    veteran_combat_ability_stealth = { class="veteran",slot="combat_ability",kind="stealth",setting="smart_veteran_f",gap=4,budget=.8 ,hold_release=true },
    zealot_targeted_dash = { class="zealot",slot="combat_ability",kind="target_dash",setting="smart_zealot_f",gap=3,budget=.8,lunge="zealot_dash" ,hold_release=true },
    zealot_targeted_dash_improved = { class="zealot",slot="combat_ability",kind="target_dash",setting="smart_zealot_f",gap=3,budget=.8,lunge="zealot_dash" ,hold_release=true },
    zealot_targeted_dash_improved_double = { class="zealot",slot="combat_ability",kind="target_dash",setting="smart_zealot_f",gap=3,budget=.8,lunge="zealot_dash" ,hold_release=true },
    zealot_invisibility = { class="zealot",slot="combat_ability",kind="stealth",setting="smart_zealot_f",gap=4,budget=.8 },
    zealot_invisibility_improved = { class="zealot",slot="combat_ability",kind="stealth",setting="smart_zealot_f",gap=4,budget=.8 },
    -- Item-based relic: registered for diagnostics but never miscast as a one-tap F.
    zealot_relic = { class="zealot",slot="combat_ability",kind="item_relic",setting="smart_zealot_f",gap=8,budget=.85,weapon="zealot_relic" },
    psyker_discharge_shout = { class="psyker",slot="combat_ability",kind="peril_shout",setting="smart_psyker_f",gap=3,budget=.6 ,hold_release=true },
    psyker_discharge_shout_improved = { class="psyker",slot="combat_ability",kind="peril_shout",setting="smart_psyker_f",gap=3,budget=.6 ,hold_release=true },
    psyker_overcharge_stance = { class="psyker",slot="combat_ability",kind="peril_stance",setting="smart_psyker_f",gap=5,budget=1 },
    psyker_force_field = { class="psyker",slot="combat_ability",kind="item_shield",setting="smart_psyker_f",gap=7,budget=2,weapon="psyker_force_field" },
    psyker_force_field_improved = { class="psyker",slot="combat_ability",kind="item_shield",setting="smart_psyker_f",gap=7,budget=2,weapon="psyker_force_field" },
    psyker_force_field_dome = { class="psyker",slot="combat_ability",kind="item_shield",setting="smart_psyker_f",gap=7,budget=2,weapon="psyker_force_field_dome" },
    ogryn_charge = { class="ogryn",slot="combat_ability",kind="ogryn_charge",setting="smart_ogryn_f",gap=4,budget=1,lunge="ogryn_charge" ,hold_release=true },
    ogryn_charge_increased_distance = { class="ogryn",slot="combat_ability",kind="ogryn_charge",setting="smart_ogryn_f",gap=4,budget=1,lunge="ogryn_charge_increased_distance",hold_release=true },
    ogryn_charge_cooldown_reduction = { class="ogryn",slot="combat_ability",kind="ogryn_charge",setting="smart_ogryn_f",gap=4,budget=1,lunge="ogryn_charge",hold_release=true },
    ogryn_charge_damage = { class="ogryn",slot="combat_ability",kind="ogryn_charge",setting="smart_ogryn_f",gap=4,budget=1,lunge="ogryn_charge_damage",hold_release=true },
    ogryn_charge_bleed = { class="ogryn",slot="combat_ability",kind="ogryn_charge",setting="smart_ogryn_f",gap=4,budget=1,lunge="ogryn_charge_bleed",hold_release=true },
    ogryn_taunt_shout = { class="ogryn",slot="combat_ability",kind="taunt",setting="smart_ogryn_f",gap=4,budget=.7 ,hold_release=true },
    ogryn_ranged_stance = { class="ogryn",slot="combat_ability",kind="ranged_stance",setting="smart_ogryn_f",gap=5,budget=.8 },
    broker_ability_focus = { class="broker",slot="combat_ability",kind="ranged_stance",setting="smart_broker_f",gap=4,budget=.7 },
    broker_ability_focus_improved = { class="broker",slot="combat_ability",kind="ranged_stance",setting="smart_broker_f",gap=4,budget=.7 },
    broker_ability_punk_rage = { class="broker",slot="combat_ability",kind="rage",setting="smart_broker_f",gap=4,budget=.7 },
    broker_ability_syringe = { class="broker",slot="pocketable_ability",kind="item_inject",setting="smart_broker_f",gap=9,budget=2,weapon="syringe_broker_pocketable",native_item="content/items/pocketable/syringe_broker_pocketable" },
    broker_ability_stimm_field = { class="broker",slot="combat_ability",kind="item_stimm",setting="smart_broker_f",gap=8,budget=2,weapon="broker_stimm_field" },
    -- Physical G uses first-contact ballistic checks. Item-based F/G uses verified
    -- native inventory and action graph profiles, and remains blocked otherwise.
    veteran_frag_grenade = { class="veteran",slot="grenade_ability",kind="frag",setting="smart_veteran_g",gap=6,budget=1.5,throwable=true,weapon="frag_grenade" },
    veteran_smoke_grenade = { class="veteran",slot="grenade_ability",kind="smoke",setting="smart_veteran_g",gap=9,budget=1.5,throwable=true,weapon="smoke_grenade" },
    veteran_krak_grenade = { class="veteran",slot="grenade_ability",kind="krak",setting="smart_veteran_g",gap=8,budget=1.5,throwable=true,weapon="krak_grenade" },
    zealot_shock_grenade = { class="zealot",slot="grenade_ability",kind="stun",setting="smart_zealot_g",gap=6,budget=1.5,throwable=true,weapon="shock_grenade" },
    zealot_fire_grenade = { class="zealot",slot="grenade_ability",kind="fire",setting="smart_zealot_g",gap=8,budget=1.5,throwable=true,weapon="fire_grenade" },
    zealot_throwing_knives = { class="zealot",slot="grenade_ability",kind="item_quick",setting="smart_zealot_g",gap=2,budget=.5,native_item="content/items/weapons/player/zealot_throwing_knives" },
    psyker_smite = { class="psyker",slot="grenade_ability",kind="item_brain",setting="smart_psyker_g",gap=4,budget=2,weapon="psyker_smite" },
    psyker_throwing_knives = { class="psyker",slot="grenade_ability",kind="item_assail",setting="smart_psyker_g",gap=2,budget=.5,weapon="psyker_throwing_knives" },
    psyker_chain_lightning = { class="psyker",slot="grenade_ability",kind="item_chain",setting="smart_psyker_g",gap=4,budget=2,weapon="psyker_chain_lightning" },
    ogryn_grenade_box = { class="ogryn",slot="grenade_ability",kind="rock",setting="smart_ogryn_g",gap=7,budget=1.5,throwable=true,weapon="ogryn_grenade_box" },
    ogryn_grenade_box_cluster = { class="ogryn",slot="grenade_ability",kind="rock",setting="smart_ogryn_g",gap=7,budget=1.5,throwable=true,weapon="ogryn_grenade_box_cluster" },
    ogryn_grenade_frag = { class="ogryn",slot="grenade_ability",kind="big_frag",setting="smart_ogryn_g",gap=12,budget=1.5,throwable=true,weapon="ogryn_grenade_frag" },
    ogryn_grenade_friend_rock = { class="ogryn",slot="grenade_ability",kind="rock",setting="smart_ogryn_g",gap=7,budget=1.5,throwable=true,weapon="ogryn_grenade_friend_rock" },
    broker_flash_grenade = { class="broker",slot="grenade_ability",kind="quick_flash",setting="smart_broker_g",gap=6,budget=1.5,quick=true,native_item="content/items/weapons/player/grenade_quick_flash" },
    broker_flash_grenade_improved = { class="broker",slot="grenade_ability",kind="quick_flash",setting="smart_broker_g",gap=6,budget=1.5,quick=true,native_item="content/items/weapons/player/grenade_quick_flash" },
    broker_tox_grenade = { class="broker",slot="grenade_ability",kind="tox",setting="smart_broker_g",gap=7,budget=1.5,throwable=true,weapon="tox_grenade" },
    broker_missile_launcher = { class="broker",slot="grenade_ability",kind="item_missile",setting="smart_broker_g",gap=5,budget=1,weapon="missile_launcher" },
}
M.legacy = {
    cryptic_discharge_base = "SmartDefense + SmartPetCommander",
    cryptic_discharge = "SmartDefense + SmartPetCommander",
    cryptic_precision_stance = "SmartPetCommander + SmartDefense",
    cryptic_servo_skull_order_base = "SmartPetCommander",
    cryptic_servo_skull_order = "SmartPetCommander",
    cryptic_servo_skull_order_base_inactive = "native inactive placeholder; do not cast",
    adamant_whistle = "SmartPetCommander",
}

-- Resolve the equipped slot without modifying the shared registry. The
-- coordinator supplies the actual native identity and pool; fixed slots retain
-- their original qualification.
function M.resolve_definition33(id, class, slot)
    local d=M.registry[id]
    if not d or d.class~=class then return nil end
    if not d.dynamic_slot then return d.slot==slot and d or nil end
    if slot~="combat_ability" and slot~="grenade_ability" then return nil end
    local resolved={}
    for k,v in pairs(d) do resolved[k]=v end
    resolved.slot=slot
    resolved.resolved_id33=id
    return resolved
end
function M.snapshot_definition33(s,id)
    local a=s and s.abilities and s.abilities[id]
    if not a then return nil end
    local d=M.registry[id]
    if not d or d.class~=s.class then return nil end
    if d.dynamic_slot then
        local resolved=a.resolved_definition33
        if not resolved or resolved.resolved_id33~=id or resolved.slot~=a.slot or resolved.class~=s.class
            or resolved.kind~=d.kind or a.pool~="combat_ability"
            or a.resource_kind33~="resource" or a.native_item_ok~=true then return nil end
        return resolved
    end
    return d.slot==a.slot and d or nil
end

-- Verified identifiers from class-specific native achievements / the supplied PenanceAdvisor mapping.
-- Other penances continue through normal smart combat; no fuzzy name matching.
-- A link is a preference for an already-safe, valuable action, NOT an assurance of success.
-- "unsupported" entries document requirements we intentionally do NOT auto-perform.
M.penance_links = {
    dauntless_holy_grenade_extinguish_fire={class="dauntless",abilities={"dauntless_holy_grenade"},bonus=18,strategy="holy_fire33",readback_only=true},
    dauntless_prayer_protect_allies={class="dauntless",abilities={"dauntless_prayer"},bonus=0,readback_only=true},
    -- These confirmed objectives attach readback to an independently useful
    -- existing route. No additional cast, camera range, or reserve override.
    veteran_krak_grenade_kills = {class="veteran",abilities={"veteran_krak_grenade"},bonus=0,readback_only=true},
    veteran_smoke_grenade_engulfed = {class="veteran",abilities={"veteran_smoke_grenade"},bonus=0,readback_only=true},
    zealot_elite_or_special_kills_with_shroudfield = {class="zealot",abilities={"zealot_invisibility","zealot_invisibility_improved"},bonus=0,readback_only=true},
    zealot_kills_with_fire_grenade = {class="zealot",abilities={"zealot_fire_grenade"},bonus=0,readback_only=true},
    adamant_time_enemies_electrocuted_by_shockmine = {class="adamant",abilities={"adamant_shock_mine"},bonus=0,readback_only=true},
    ogryn_2_killed_corruptor_with_grenade_impact = {class="ogryn",abilities={"ogryn_grenade_box","ogryn_grenade_box_cluster"},bonus=0,readback_only=true},
    broker_enemies_affected_by_chem_bomb_1 = {class="broker",abilities={"broker_tox_grenade"},bonus=0,readback_only=true},
    broker_enemies_affected_by_chem_bomb_2 = {class="broker",abilities={"broker_tox_grenade"},bonus=0,readback_only=true},
    cryptic_enemies_electrocuted = {class="cryptic",abilities={"arc_grenade"},bonus=0,readback_only=true},
    cryptic_arc_jumps = {class="cryptic",abilities={"arc_grenade"},bonus=0,readback_only=true},
    veteran_voice_of_command_toughness_given = {class="veteran", abilities={"veteran_combat_ability_shout"}, bonus=38, minimum_allies=1},
    veteran_2_weakspot_hits_during_volley_fire_alternate_fire = {class="veteran", abilities={"veteran_combat_ability_stance", "veteran_combat_ability_stance_improved"}, bonus=27},
    veteran_2_elite_weakspot_kills_during_volley_fire_alternate_fire = {class="veteran", abilities={"veteran_combat_ability_stance", "veteran_combat_ability_stance_improved"}, bonus=30},
    veteran_infiltrate_supress = {class="veteran", abilities={"veteran_combat_ability_stealth"}, bonus=23},
    zealot_team_toughness_restored_with_chorus = {class="zealot", abilities={"zealot_relic"}, bonus=48, minimum_allies=1},
    psyker_damage_blocked_with_shield = {class="psyker", abilities={"psyker_force_field", "psyker_force_field_dome"}, bonus=43},
    psyker_kills_during_overcharge_stance = {class="psyker", abilities={"psyker_overcharge_stance"}, bonus=24},
    psyker_elite_or_special_kills_with_assail = {class="psyker", abilities={"psyker_throwing_knives"}, bonus=24, priority_target=true},
    psyker_threshold_kills_reached_with_grenade_chain = {class="psyker", abilities={"psyker_chain_lightning"}, bonus=27},
    ogryn_2_bull_rushed_100_enemies = {class="ogryn", abilities={"ogryn_charge", "ogryn_charge_increased_distance", "ogryn_charge_cooldown_reduction", "ogryn_charge_damage", "ogryn_charge_bleed"}, bonus=25},
    ogryn_2_bull_rushed_70_within_25_seconds = {class="ogryn", abilities={"ogryn_charge", "ogryn_charge_increased_distance", "ogryn_charge_cooldown_reduction", "ogryn_charge_damage", "ogryn_charge_bleed"}, bonus=34, minimum_anchor_distance=8},
    ogryn_2_bull_rushed_4_ogryns = {class="ogryn", abilities={"ogryn_charge", "ogryn_charge_increased_distance", "ogryn_charge_cooldown_reduction", "ogryn_charge_damage", "ogryn_charge_bleed"}, bonus=31, minimum_ogryns=4},
    ogryn_taunt_shout_hit = {class="ogryn", abilities={"ogryn_taunt_shout"}, bonus=33},
    ogryn_kills_during_barrage_threshold = {class="ogryn", abilities={"ogryn_ranged_stance"}, bonus=28},
    ogryn_grenade_frag_group_of_enemies = {class="ogryn", abilities={"ogryn_grenade_frag"}, bonus=35, minimum_cluster=7},
    ogryn_grenade_rock_elites_or_specialists = {class="ogryn", abilities={"ogryn_grenade_friend_rock"}, bonus=32},
    adamant_cluster_of_enemies_killed_with_grenade = {class="adamant", abilities={"adamant_grenade", "adamant_grenade_improved"}, bonus=110, minimum_cluster=3, confirmable=true},
    adamant_enemies_killed_during_stance = {class="adamant", abilities={"adamant_stance"}, bonus=30},
    adamant_enemies_staggered_during_charge = {class="adamant", abilities={"adamant_charge"}, bonus=31, minimum_priority_targets=1},
    broker_enemies_killed_with_focus_mode = {class="broker", abilities={"broker_ability_focus", "broker_ability_focus_improved"}, bonus=31},
    broker_attacks_dodged_in_focus_mode = {class="broker", abilities={"broker_ability_focus", "broker_ability_focus_improved"}, bonus=25},
    broker_enemies_hit_by_flash_grenade_1 = {class="broker", abilities={"broker_flash_grenade", "broker_flash_grenade_improved"}, bonus=43, minimum_cluster=5},
    broker_enemies_hit_by_flash_grenade_2 = {class="broker", abilities={"broker_flash_grenade", "broker_flash_grenade_improved"}, bonus=44, minimum_cluster=7},
    broker_deal_damage_in_punk_rage = {class="broker", abilities={"broker_ability_punk_rage"}, bonus=30},
    broker_stay_in_punk_rage = {class="broker", abilities={"broker_ability_punk_rage"}, bonus=28},
    broker_deploy_stimm_field = {class="broker", abilities={"broker_ability_stimm_field"}, bonus=25},
    broker_buff_allies_chem_field = {class="broker", abilities={"broker_ability_stimm_field"}, bonus=29, minimum_allies=1},
    broker_enemies_killed_by_missile_launcher_1 = {class="broker", abilities={"broker_missile_launcher"}, bonus=30, priority_target=true, allows_boss=true},
    broker_enemies_killed_by_missile_launcher_2 = {class="broker", abilities={"broker_missile_launcher"}, bonus=30, priority_target=true, allows_boss=true},
    cryptic_chordclaw_kills_combo = {class="cryptic", abilities={"cryptic_chordclaw"}, bonus=115, minimum_elites=1, confirmable=true},
    cryptic_force_field_ranged_attacks_protection = {class="cryptic", abilities={"cryptic_force_field"}, bonus=38, minimum_shooters=2},
    cryptic_weapon_malfunction_on_elite_ranged = {class="cryptic", abilities={"arc_grenade"}, bonus=95, minimum_ranged_elites=1, native_rule="arc_malfunction19", confirmable=true},
    -- Special geometry/relative timing cannot be inferred from cluster count alone:
    veteran_2_unbounced_grenade_kills = {class="veteran", abilities={"veteran_frag_grenade"}, bonus=150, minimum_cluster=5, strategy="airburst", confirmable=true},
    zealot_2_stagger_sniper_with_grenade_distance = {class="zealot", abilities={"zealot_shock_grenade"}, bonus=145, strategy="sniper_40m", confirmable=true},
    psyker_2_smite_hound_mid_leap = {class="psyker", abilities={"psyker_smite"}, bonus=150, strategy="hound_pounce", confirmable=true, unsupported=true}, -- HOTFIX132: Brain Burst heavy-only overrides this optional penance
}
M.penance_link_count = 0
for _ in pairs(M.penance_links) do M.penance_link_count = M.penance_link_count + 1 end

local function penance_candidate(s, id, def, opts, target)
    local active = opts and opts.penance_ids or {}
    local best, bonus, confirmable = nil, 0, false
    for penance_id, rule in pairs(M.penance_links) do
        if active[penance_id] == true and rule.class == def.class and not rule.unsupported then
            local matching = false
            for i=1,#rule.abilities do if rule.abilities[i] == id then matching=true; break end end
            if matching then
                local group = target and target.group
                local enemy = target and target.enemy
                local pass = (not rule.native_rule or s.rules and s.rules[rule.native_rule]==true)
                    and (not rule.strategy or (target and target.strategy == rule.strategy))
                    and (not rule.minimum_allies or (s.allies_near or 0)>=rule.minimum_allies)
                    and (not rule.minimum_priority_targets or (group and group.high-group.boss>=rule.minimum_priority_targets))
                    and (not rule.priority_target or (enemy and (enemy.elite or enemy.special or rule.allows_boss and enemy.monster)))
                    and (not rule.minimum_cluster or (group and group.total >= rule.minimum_cluster))
                    and (not rule.minimum_ranged_elites or (group and group.ranged_elites >= rule.minimum_ranged_elites))
                    and (not rule.minimum_elites or (group and group.elite >= rule.minimum_elites))
                    and (not rule.minimum_shooters or (group and group.shooters >= rule.minimum_shooters)
                        or ((M.count(s,22,-1).shooters or 0) >= rule.minimum_shooters))
                    and (not rule.minimum_anchor_distance
                        or (target and target.enemy and target.enemy.distance>=rule.minimum_anchor_distance))
                    and (not rule.minimum_ogryns or (target and target.group and target.group.ogryns >= rule.minimum_ogryns))
                if pass and (not best or rule.bonus>bonus or rule.bonus==bonus and penance_id<best) then
                    best,bonus,confirmable=penance_id,rule.bonus,rule.confirmable==true
                end
            end
        end
    end
    return best,bonus,confirmable
end

local function finite(n)
    return type(n) == "number" and n == n and n > -math.huge and n < math.huge
end
M.finite = finite
-- Game 1.13.3: Crusher/Reaper names do not contain the displayed labels.
-- Verify these identities against scripts/settings/breed/breeds/chaos/*.lua.
function M.ogryn_role(breed_name)
    local name=type(breed_name)=="string" and string.lower(breed_name) or ""
    if name=="chaos_ogryn_executor" or name=="crusher" then return "crusher" end
    if name=="chaos_ogryn_gunner" or name=="reaper" then return "reaper" end
    return nil
end
local function num(n, fallback) return finite(n) and n or fallback end
local function d2(a, b)
    return (a.x - b.x)^2 + (a.y - b.y)^2 + (a.z - b.z)^2
end
M.distance_squared = d2
local function usable(e)
    return e and e.alive == true and e.visible == true and e.engaged == true
        and not e.forbidden and finite(e.distance) and finite(e.dot)
end
M.usable = usable
-- HOTFIX94: a visible boss across the map is NOT a Chordclaw target.
-- Reserve the last charges only for an engaged boss near melee approach range.
-- Actual F still needs its original <=3.4m range, native readiness and LOS.
function M.claw_boss_in_engagement(s, approach_range)
    local range = num(approach_range, 6.0)
    for _, e in ipairs(s and s.enemies or {}) do
        if usable(e) and e.monster == true and boss_open(e) and not e.controlled
            and e.distance >= .15 and e.distance <= range then
            return true
        end
    end
    return false
end
-- Chordclaw is a short-range native HEAVY MELEE attack, not a lunge.
-- A pure, reusable bound on target distance and facing is shared with the
-- runtime static LOS check. This does not grant a hit or force any game action.
function M.claw_reach_ok(e, camera_dot, swipe)
    return usable(e) and e.distance >= 0.15 and e.distance <= 3.4
        and finite(camera_dot) and camera_dot >= (swipe and 0.72 or 0.88)
end
local function high(e) return e.elite or e.special or e.monster end
-- HOTFIX146_14: Combat Stance is a shot opportunity, not an enemy counter.
-- Production scanner already supplies LOS, FOV/dot and living target evidence.
-- Weapon native state comes from the existing Core weapon snapshot, never a
-- second scanner, guessed ammo count or a speculative damage prediction.
function M.veteran_stance_window14614(s,charge_pressure)
    if type(s)~="table" or s.weapon_slot~="slot_secondary" then
        return nil,"stance-not-ranged-weapon"
    end
    if s.reloading==true or s.weapon_busy==true then
        return nil,"stance-weapon-action-busy"
    end
    if s.ranged_clip_known~=true or not finite(s.ranged_clip)
        or s.ranged_clip<=0 and s.veteran_native_reload_available~=true then return nil,"stance-no-verified-ammo" end
    local count_high,count_total,score=0,0,0
    local sniper_targeted=false
    -- Match the REAL producer bound: the coordinator can supply up to 36
    -- ordered, native-LOS-verified enemies from at most 40 candidates.
    -- No independent sensor query and no scan beyond this producer contract.
    for i=1,math.min(#(s.enemies or {}),36) do
        local e=s.enemies[i]
        if usable(e) and e.distance<=36 and e.dot>=.86
            and not e.controlled and boss_open(e) then
            count_total=count_total+1
            if high(e) or e.reaper or e.sniper then
                count_high=count_high+1
                score=score+(e.sniper and 5 or e.reaper and 4 or 3)
                if e.sniper and e.native_sample_t14614
                    and finite(s.now) and s.now>=e.native_sample_t14614
                    and s.now-e.native_sample_t14614<=0.25
                    and (e.native_sniper_phase14613=='AIMING_CONFIRMED'
                        or e.native_sniper_phase14613=='FIRING_CONFIRMED')
                    and (e.native_target_role14613=='LOCAL_CONFIRMED'
                        or e.native_target_role14613=='ALLY_CONFIRMED') then
                    sniper_targeted=true
                end
            end
        end
        if count_high>=3 and count_total>=5 then break end
    end
    -- A single weak elite + low Toughness never licenses early activation.
    local useful=(count_high>=2 and count_total>=2)
        or (count_high>=1 and count_total>=5)
        or (sniper_targeted and count_high>=1)
        or (charge_pressure and (count_high>=1 or count_total>=3))
    if not useful then return nil,"stance-no-shooting-window" end
    return {reason="stance-verified-fire-window14614",score=76+score,
        high=count_high,total=count_total,first_effect="NATIVE_SHOT_UNPROVEN"}
end

-- HOTFIX146_14 full-class continuation: Ogryn Gunlugger and Hive Scum Focus
-- had the pre-14614 Veteran defect: a single nearby elite could spend F
-- regardless of magazine/LOS. Their native PlayerAbilities specify
-- required_weapon_type="ranged" (1.13.4). The runtime must still verify
-- the equipped id and can_use_ability; this is *opportunity* only.
-- Reuse 36 already native-LOS-tested Core candidates, no extra scanner.
function M.nonveteran_stance_window14614(def,s,charge_pressure)
    if type(def)~="table" or type(s)~="table" or
        not (def.class=="ogryn" and def.kind=="ranged_stance"
            or def.class=="broker" and def.kind=="ranged_stance") then
        return nil,"stance-not-supported-family"
    end
    if s.weapon_slot~="slot_secondary" then
        return nil,"stance-not-ranged-weapon"
    end
    local focus_id=def==M.registry.broker_ability_focus and "broker_ability_focus"
        or def==M.registry.broker_ability_focus_improved and "broker_ability_focus_improved"
    local focus=focus_id and s.abilities and s.abilities[focus_id]
    local refill=focus and focus.focus_refill11==true and s.focus_ammo_known11==true
    -- Requirement J supersedes the former automatic reload/refill exception.
    if s.reloading==true or s.reload_protected19==true or s.weapon_busy==true then
        return nil,"stance-weapon-action-busy"
    end
    if s.ranged_clip_known~=true or not finite(s.ranged_clip) or s.ranged_clip<0
        or (s.ranged_clip<1 and not refill) then
        return nil,"stance-no-verified-ammo"
    end
    local high_count,total,unstaggered,score=0,0,0,0
    local targeted_sniper=false
    local range=def.class=="ogryn" and 24 or 36
    local front_dot=def.class=="ogryn" and .75 or .86
    for i=1,math.min(#(s.enemies or {}),36) do
        local e=s.enemies[i]
        if usable(e) and e.distance<=range and e.dot>=front_dot
            and not e.controlled and boss_open(e) then
            total=total+1
            unstaggered=unstaggered+1
            if high(e) or e.reaper or e.hard then
                high_count=high_count+1
                score=score+(e.sniper and 5 or e.reaper and 4 or 3)
                if e.sniper and finite(e.native_sample_t14614)
                    and finite(s.now) and s.now>=e.native_sample_t14614
                    and s.now-e.native_sample_t14614<=.25
                    and (e.native_sniper_phase14613=="AIMING_CONFIRMED"
                        or e.native_sniper_phase14613=="FIRING_CONFIRMED")
                    and (e.native_target_role14613=="LOCAL_CONFIRMED"
                        or e.native_target_role14613=="ALLY_CONFIRMED") then
                    targeted_sniper=true
                end
            end
        end
    end
    local useful
    if def.class=="ogryn" then
        -- Gunlugger needs sustained fire or a genuine threatening group,
        -- not one distant trash enemy with F off cooldown.
        useful=(high_count>=2 and total>=3)
            or (total>=6 and unstaggered>=5)
            or (s.ally_danger==true and high_count>=1 and total>=3)
            or (charge_pressure and s.ranged_clip>=2 and (total>=4 or high_count>=1 and total>=2))
    else
        -- Focus benefits from precise fast elimination, including a fresh
        -- confirmed sniper on the team; never infer a target from presence.
        useful=high_count>=2 or (high_count>=1 and total>=4)
            or targeted_sniper
            or (charge_pressure and (high_count>=1 or total>=4))
    end
    if not useful then return nil,"stance-no-valued-fire-window" end
    return {reason=def.class=="ogryn" and "gunlugger-real-fire-window14614"
        or "broker-focus-real-fire-window14614",
        score=72+score+math.min(6,total),high=high_count,total=total,
        first_effect="NATIVE_SHOT_UNPROVEN"}
end

-- Respect last-charge reserves, but a currently aimed native sniper about to
-- shoot the local player or a teammate is a verified single-target Rock crisis.
-- This function only changes resource valuation BEFORE native first-contact
-- trajectory/LOS/owner checks. It does not send G or assert a hit.
local function urgent_sniper(e,s)
    if type(e)~="table" or type(s)~="table" or
        e.sniper~=true or not usable(e) or e.controlled==true or
        e.distance<3 or e.distance>45 or
        not finite(s.now) or not finite(e.native_sample_t14614) or
        e.native_sample_t14614>s.now or
        s.now-e.native_sample_t14614>.25 then return false end
    return (e.native_sniper_phase14613=="AIMING_CONFIRMED"
            or e.native_sniper_phase14613=="FIRING_CONFIRMED")
        and (e.native_target_role14613=="LOCAL_CONFIRMED"
            or e.native_target_role14613=="ALLY_CONFIRMED")
end

function M.urgent_last_rock14614(def,e,s)
    return type(def)=="table" and def.kind=="rock" and urgent_sniper(e,s)
end

function M.replenishing_rock_target(def,e,ability)
    return def.kind=="rock" and usable(e) and not e.controlled and e.distance>=3 and e.distance<=45
        and (e.sniper or e.disabler or e.reaper)
        and Resource142 and Resource142.replenishes_after_use(ability,8)
end

local function spend_final_precision(def,e,group,s)
    if urgent_sniper(e,s) or e.special and s.ally_danger and (group and group.high>=2) then return true end
    return def.kind=="item_missile" and (e.monster and boss_open(e)
        or group and group.high>=2 and group.unstaggered>=3 and (group.hard>=1 or s.ally_danger))
end

-- HOTFIX146_14 cross-class native G: both Hive Scum quick Flash and
-- Zealot throwing knives are instantaneous actions on the CURRENT weapon.
-- Reject stale or off-cone targets at actual handoff; never derive a hit from
-- an input, change the camera, or bypass the active weapon action graph.
function M.quick_blitz_target14614(def,s,unit)
    if type(def)~="table" or type(s)~="table" or not unit
        or (def.kind~="quick_flash" and def.kind~="item_quick") then
        return false
    end
    if finite(s.now) and finite(s.sample_t) and
        (s.sample_t>s.now+.05 or s.now-s.sample_t>.25) then
        return false
    end
    local min_dot=def.kind=="quick_flash" and .978 or
        math.max(.987,finite(s.smart_g_fov_dot) and s.smart_g_fov_dot or .987)
    local max_range=def.kind=="quick_flash" and 14 or 22
    for i=1,math.min(#(s.enemies or {}),36) do
        local e=s.enemies[i]
        if e.unit==unit then
            return usable(e) and not e.controlled and boss_open(e)
                and e.distance>=3 and e.distance<=max_range and e.dot>=min_dot
        end
    end
    return false
end

-- psyker_smite is Brain Burst/Rupture, NOT chain lightning. Use it only
-- for large/hard targets whose long channel is worth the time and Peril.
-- No penance override against hounds or ordinary elites/specials.
function M.brain_heavy_target(e)
    return e and (e.crusher==true or e.bulwark==true or e.mauler==true
        or e.reaper==true or e.monster==true)
end
-- HOTFIX135: native smite targeting permits 100m in the supplied 1.13.4
-- source, but the player's running 1.13.0 was not equivalent. Cap AUTO
-- selection to 48m and ALWAYS honor current visible LOS and manual FOV.
-- Preserve the user's configured SmartAiming FOV; a separate hitbox
-- approximation must NOT secretly tighten that FOV at longer range.
-- This is NOT permission to steer the camera or hit behind a wall.
local BRAIN_AUTO_CAP135 = 48
function M.brain_live_eligible135(e,s)
    if s and s.psyker and M.psyker_planner then
        return M.psyker_planner.brain_eligible(s,e)
    end
    if not usable(e) or not M.brain_heavy_target(e) or e.controlled
        or e.distance < 3 or e.distance > BRAIN_AUTO_CAP135
        or (e.monster and not boss_open(e)) then return false end
    local fov_dot=tonumber(s and s.smart_g_fov_dot)
    if not finite(fov_dot) or fov_dot < -1 or fov_dot > 1 then fov_dot=.996 end
    return e.dot >= fov_dot
end
function M.brain_score135(e)
    return (e.monster and 45 or 0)+(e.crusher and 34 or 0)
        +(e.bulwark and 30 or 0)+(e.mauler and 23 or 0)
        +(e.reaper and 23 or 0)-e.distance*.13
end
function M.brain_live_target135(s,previous)
    if s and s.psyker and M.psyker_planner then return M.psyker_planner.brain(s,previous) end
    local best,score
    for _,e in ipairs(s and s.enemies or {}) do
        if M.brain_live_eligible135(e,s) then
            -- Never switch an in-progress G selection if it is still valid.
            if previous~=nil and e.unit==previous then return e end
            local priority=M.brain_score135(e)
            if not best or priority>score then best,score=e,priority end
        end
    end
    return best
end
local function count(s, range, dot)
    local r = { total = 0, high = 0, elite = 0, hard = 0, boss = 0, shooters = 0, unstaggered = 0 }
    for i = 1, #(s.enemies or {}) do
        local e = s.enemies[i]
        if usable(e) and e.distance <= range and e.dot >= dot then
            r.total = r.total + 1
            r.high = r.high + (high(e) and 1 or 0)
            r.elite = r.elite + (e.elite and 1 or 0)
            r.hard = r.hard + (e.hard and 1 or 0)
            r.boss = r.boss + (e.monster and 1 or 0)
            r.shooters = r.shooters + (e.ranged and 1 or 0)
            r.unstaggered = r.unstaggered + (not e.controlled and 1 or 0)
        end
    end
    return r
end
M.count = count

-- Assail is a short-window tool, not an alternative to the player's melee weapon.
-- Never auto-target crushers, bulwarks, monsters, maulers, hard targets or
-- dormant Daemonhosts. No autonomous camera steering or off-screen lock-on.
local function assail_soft(e)
    if not usable(e) or e.monster or e.crusher or e.ogryn
        or e.mauler or e.bulwark or e.daemonhost_active then return false end
    return true
end
function M.assail_live_target(s, strategy, preferred_unit, assist, last_shard, following, max_available)
    if s and s.psyker and M.psyker_planner then
        return M.psyker_planner.assail(s,strategy,preferred_unit,last_shard,following,max_available)
    end
    if not s or type(s.tti) ~= "number" or s.tti ~= s.tti or s.tti < .75 then return nil end
    local aimed = strategy == "assail_aimed"
    -- When bounded camera steering is enabled, targets may begin slightly off-centre;
    -- the native camera must converge BEFORE any LMB is sent.
    local min_dot = math.max(assist and .974 or (aimed and .995 or .965),
        tonumber(s.smart_g_fov_dot) or -1)
    local min_range, max_range = aimed and 16 or 2.8, aimed and 40 or 22
    local best, priority
    for i=1,#(s.enemies or {}) do
        local e=s.enemies[i]
        if assail_soft(e) and not e.controlled and e.dot >= min_dot
            and e.distance>=min_range and e.distance<=max_range
            and (not aimed or e.sniper or e.special or e.elite) then
            local cluster = M.cluster(s,e,3.5)
            -- Aimed attacks must retain their original designated enemy.
            -- Rapid mode can re-acquire a visible, safe member of the same cone.
            local preferred=preferred_unit~=nil and e.unit==preferred_unit
            if preferred_unit == nil or preferred or (not assist and not aimed) then
                local worthy=(e.special or e.elite) or (cluster.soft>=3 and cluster.crusher==0 and cluster.boss==0)
                if worthy and (not aimed or e.distance>=18) then
                    local score=(e.hard and 65 or e.sniper and 55 or e.special and 37 or e.elite and 20 or 0)
                        + math.min(cluster.soft,7)*3 - e.distance*.18
                        + (preferred and 7 or 0)
                    if not priority or score>priority then
                        best,priority=e,score
                    end
                end
            end
        end
    end
    return best, priority
end

function M.assail_renewable_last(pool)
    return pool and finite(pool.cooldown) and pool.cooldown>0 and Resource142
        and Resource142.replenishes_after_use(pool,pool.cooldown)
end

-- This radius is an intentionally SMALL value-assessment zone, not a replacement
-- for the native explosion radius, damage or stun calculations.
function M.cluster(s, anchor, radius, contact_filter, stop20, memo21)
    local r = { total = 0, high = 0, boss = 0, unstaggered = 0,
        shooters = 0, ranged_elites = 0, elite = 0, ogryns = 0,
        crusher = 0, reaper = 0, hard = 0, soft = 0, weakened = 0, daemonhost = 0,
        tox_known11=0, tox_new11=0, tox_new_high11=0, tox_new_uncontrolled11=0 }
    if not anchor or not finite(anchor.x) or not finite(anchor.y) or not finite(anchor.z) then return r end
    local rr = num(radius, 3.0)^2
    -- Memo belongs to ONE selected candidate and its immutable current
    -- sensor rows; filtered native trajectory values are never memoized.
    local by_anchor=not contact_filter and memo21 and memo21[anchor]
    local previous=by_anchor and by_anchor[rr]
    if previous then
        local copy={};for k,v in pairs(previous) do copy[k]=v end
        return copy
    end
    for i = 1, #(s.enemies or {}) do
        if stop20 and stop20() then r.incomplete20=true;return r end
        local e = s.enemies[i]
        if usable(e) and finite(e.x) and finite(e.y) and finite(e.z) and d2(e, anchor) <= rr
            and (not contact_filter or contact_filter(e,anchor,rr)) then
            r.total = r.total + 1
            if type(e.tox_covered11)=="boolean" then
                r.tox_known11=r.tox_known11+1
                if not e.tox_covered11 then
                    r.tox_new11=r.tox_new11+1
                    r.tox_new_high11=r.tox_new_high11+(high(e) and 1 or 0)
                    r.tox_new_uncontrolled11=r.tox_new_uncontrolled11+(not e.controlled and 1 or 0)
                end
            end
            r.high = r.high + (high(e) and 1 or 0)
            r.boss = r.boss + (e.monster and 1 or 0)
            r.daemonhost = r.daemonhost + (e.daemonhost_active and 1 or 0)
            r.unstaggered = r.unstaggered + (not e.controlled and 1 or 0)
            r.shooters = r.shooters + (e.ranged and 1 or 0)
            r.ranged_elites = r.ranged_elites + ((e.ranged and e.elite) and 1 or 0)
            r.elite = r.elite + (e.elite and 1 or 0)
            r.ogryns = r.ogryns + (e.ogryn and 1 or 0)
            r.crusher = r.crusher + (e.crusher and 1 or 0)
            r.reaper = r.reaper + (e.reaper and 1 or 0)
            r.hard = r.hard + (e.hard and 1 or 0)
            r.soft = r.soft + (not e.monster and not e.ogryn and not e.hard and 1 or 0)
            r.weakened = r.weakened + (finite(e.health_fraction) and e.health_fraction <= 0.45 and 1 or 0)
        end
    end
    if memo21 and not contact_filter and not (stop20 and stop20()) then
        local copy={};for k,v in pairs(r) do copy[k]=v end
        by_anchor=by_anchor or {};memo21[anchor]=by_anchor;by_anchor[rr]=copy
    end
    return r
end

-- Direct rescue first, then urgent elites/ogryns/bosses. These are
-- tactical weights, not fictitious damage/TTK predictions. Native trajectories
-- and per-weapon validators must still permit the action.
function M.rescue_pressure(s, anchor, effect_radius, stop21)
    local best = 0
    if not anchor then return best end
    for i=1,#(s.downed_allies or {}) do
        if stop21 and stop21() then return 0 end
        local ally=s.downed_allies[i]
        if finite(ally.x) and finite(ally.y) and finite(ally.z)
            and d2(anchor,ally) <= (num(effect_radius,3.5)+3.2)^2 then
            local n=0
            for j=1,#(s.enemies or {}) do
                if stop21 and stop21() then return 0 end
                local e=s.enemies[j]
                if usable(e) and finite(e.x) and finite(e.y) and finite(e.z)
                    and d2(e,ally)<=5.2^2 and not e.controlled then n=n+1 end
            end
            if n>best then best=n end
        end
    end
    return best
end
function M.tactical_cluster_bonus(group, rescue)
    local g=group or {}
    local bonus=0
    if (rescue or 0)>=2 then bonus=bonus+260+math.min(35,rescue*8) end
    if (g.crusher or 0)>=2 then bonus=bonus+38+math.min(3,g.crusher)*4 end
    if (g.reaper or 0)>=2 then bonus=bonus+34+math.min(3,g.reaper)*3 end
    if (g.boss or 0)>=1 then bonus=bonus+26 end
    if (g.daemonhost or 0)>=1 then bonus=bonus+165 end
    if (g.high or 0)>=3 then bonus=bonus+15 end
    return bonus
end

-- Only a confirmed, active penance may expand the native forward targeting cone.
-- This does not authorize a cast or camera snap: runtime geometry must still pass.
-- Penance priority is independent of optional camera ownership. Only a live
-- unfinished and class-matching achievement from PenanceAdvisor can enable it.
local function penance_focus_wanted(def, id, opts)
    if not opts or type(opts.penance_ids) ~= "table" then return false end
    for penance_id, rule in pairs(M.penance_links) do
        if opts.penance_ids[penance_id] == true and rule.class == def.class and not rule.unsupported
            and not rule.readback_only and not rule.native_rule then
            for i = 1, #rule.abilities do
                if rule.abilities[i] == id then return true end
            end
        end
    end
    return false
end
M.penance_focus_wanted = penance_focus_wanted

local function penance_camera_wanted(def, id, opts)
    if not opts or opts.smart_penance_camera_aim ~= true then return false end
    for penance_id, rule in pairs(M.penance_links) do
        if opts.penance_ids and opts.penance_ids[penance_id] == true and rule.class == def.class
            and not rule.unsupported and not rule.readback_only and not rule.native_rule
            and type(rule.abilities) == "table" then
            for i=1,#rule.abilities do
                if rule.abilities[i] == id then return true end
            end
        end
    end
    return false
end

-- HOTFIX135: the dome can take time to equip. Before actual native F
-- placement, check that the threat still exists; otherwise do not spend F.
function M.dome_live_opportunity135(s)
    if not s or s.valid~=true then return false end
    local near=count(s,8,-1)
    local mid=count(s,22,-1)
    local tough=num(s.toughness,1)
    local em=s.emergency58
    local panic=em and em.valid and em.rank==2
    local allies=num(s.allies_near,0)
    local ranged=(mid.shooters>=3 and mid.unstaggered>=3) or (panic and em.shooters>=2)
        or (mid.shooters>=2 and (allies>=1 or tough<.90))
        or (s.ally_danger and mid.shooters>=1 and mid.total>=2)
        or (tough<.55 and mid.shooters>=1 and mid.total>=2)
    local melee=(near.high>=2 and near.unstaggered>=2)
        or (near.total>=5 and near.unstaggered>=3)
        or (near.boss>=1 and near.total>=2)
    local rescue=s.ally_danger and allies>=1 and near.total>=2
        and (near.high>=1 or near.unstaggered>=2)
    return ranged or (melee and (panic or tough<.82 or allies>=1 or s.ally_danger)) or rescue or false
end

function M.wall_opportunity(s, capped, placement, normal)
    if not s or s.valid~=true then return nil end
    local side
    if placement then
        local origin=s.self_pos
        if not origin or not finite(normal and normal.x) or not finite(normal.y) then return nil end
        side=(origin.x-placement.x)*normal.x+(origin.y-placement.y)*normal.y
        if not finite(side) or side==0 then return nil end
    end
    local shooters, hostile=0,0
    for _,enemy in ipairs(s.enemies or {}) do
        if usable(enemy) and not enemy.controlled and enemy.distance<=22 and enemy.dot>=.78
            and (not side or finite(enemy.x) and finite(enemy.y)
                and side*((enemy.x-placement.x)*normal.x+(enemy.y-placement.y)*normal.y)<0) then
            hostile=hostile+1
            if enemy.ranged then shooters=shooters+1 end
        end
    end
    local tough=num(s.toughness,1)
    local allies=num(s.allies_near,0)
    if shooters>=2 and (capped or allies>=1 or tough<.90)
        or shooters>=1 and hostile>=2 and (s.ally_danger or tough<.55) then
        return "psyker-wall-forward-pressure",94+shooters
    end
end

-- Automation-only, shared by every ordinary, survival, resource and Penance
-- candidate and the final transaction constructor. Physical G handoff has
-- already executed its native equip and is not another activation request.
function M.slot_affinity12(s,id,def)
    if def and def.slot=="grenade_ability" and s and s.manual_assist_id==id then return true end
    local r=s and s.automation_slot12 and s.automation_slot12[id]
    if not r then return false,"native-slot-transition-unknown12" end
    return r.allowed==true,r.reason or "native-slot-transition-unknown12",r.stamp
end
-- Both deployables start through the equipped slot and follow the
-- native action_end -> place_aim_start -> released slot hold route.
function M.faith_graph143(def,w)
    local a=w and w.actions
    local i=w and w.action_inputs
    local wield=a and a.action_wield
    local ending=wield and wield.conditional_state_to_action_input
    local start=ending and ending.action_end and ending.action_end.input_name
    local link=start and wield.allowed_chain_actions and wield.allowed_chain_actions[start]
    if not link or not i or not a[link.action_name] then return false end
    if def.faith_action=="use_syringe" then
        local function leads(name,key,dest)
            local action=a[name]
            local route=action and action.allowed_chain_actions and action.allowed_chain_actions[key]
            return route and (route.action_name==dest or route[1] and route[1].action_name==dest)
        end
        local choose="action_select_lunge_or_use"
        local use=a.action_use_syringe
        local select=i.select_lunge_or_use
        local first=select and select.input_sequence and select.input_sequence[1]
        return start=="select_aim" and link.action_name=="action_select_aim"
            and leads(link.action_name,"aim_start_close","action_aim_close")
            and leads(link.action_name,"aim_start_lunge","action_aim_lunge")
            and leads("action_aim_close","select_lunge_or_use",choose)
            and leads("action_aim_lunge","select_lunge_or_use",choose)
            and a.action_aim_close.kind=="target_ally" and a.action_aim_lunge.kind=="target_ally"
            and first and first.input=="action_one_pressed" and first.value==true
            and leads(choose,"lunge_start","action_lunge_start")
            and leads(choose,"use_close","action_use_syringe")
            and leads("action_lunge_start","use_close","action_use_syringe")
            and use and use.kind=="use_syringe" and use.consume_ability_usage_cost==true
            and use.use_lunge_target==true and use.self_use_if_no_target==false
            and use.exit_without_target==true or false
    end
    if def.faith_action=="dauntless_whip" then
        local aim=a.action_aim_left
        local auto=aim and aim.conditional_state_to_action_input and aim.conditional_state_to_action_input.auto_chain
        local chain=aim and aim.allowed_chain_actions and aim.allowed_chain_actions.ability_pressed
        local hit=a.action_whip_left
        return start=="ability_pressed" and link.action_name=="action_aim_left"
            and auto and auto.input_name==start and chain and chain[1] and chain[1].action_name=="action_whip_left"
            and finite(chain[1].chain_time) and hit and hit.kind==def.kind and hit.target_enemies==true
            and hit.consume_ability_usage_cost==true and hit.consume_usage_cost_at_start==true
            and hit.conditional_state_to_action_input.action_end.input_name=="unwield_to_previous" or false
    end
    if def.faith_action=="place_predicted_unit" then
        local aim=a.action_place_aim
        local release=aim and aim.allowed_chain_actions and aim.allowed_chain_actions.place_aim_end
        local seq=i.place_aim_end and i.place_aim_end.input_sequence
        local place=a.action_place
        return start=="place_aim_start" and link.action_name=="action_place_aim"
            and release and release.action_name=="action_place" and seq and seq[1]
            and seq[1].input_alias=="wielded_input_hold" and seq[1].value==false
            and place and place.kind==def.faith_action and place.unit_template_name==def.kind
            and place.consume_ability_usage_cost==true and finite(place.spawn_at_time)
            and finite(place.total_time) and place.spawn_at_time<=place.total_time or false
    end
    return false
end

function M.faith_opportunity143(s,def,a,near,mid)
    if not a or not finite(a.resource_payment) or not finite(a.resource)
        or a.resource<a.resource_payment then return end
    local allies=s.allies_near or 0
    if def.kind=="dauntless_syringe" then
        -- R5: native Syringe (75 Faith) grants the ally 100 golden health
        -- (talent_settings dauntless.abilities.syringe) plus a 25% self heal.
        -- It was held back until the ally fell under 65% hp WITH extra
        -- pressure; a missing half, a real fight, or Faith at the cap (regen
        -- wasted) are each a native-useful moment.
        -- R7: the ally under the crosshair first, then the best visible
        -- wounded / downed ally the camera can turn onto (gather).
        local capped=finite(a.max_resource) and a.resource>=a.max_resource-.5
        for pass=1,2 do
            local ally=pass==1 and s.syringe_ally143 or s.syringe_turn_r7
            local turn=pass==2 and "-turn-r7" or ""
            if ally and ally.unit and ally.unit~=s.unit then
                if ally.down then return "syringe-revive"..turn,135-(pass==2 and 3 or 0),ally end
                if finite(ally.hp) and (ally.hp<.5
                    or ally.hp<.8 and (mid.high>0 or near.unstaggered>=2 or s.ally_danger)
                    or capped and ally.hp<.95) then
                    return "syringe-support"..turn,86+(1-ally.hp)*10-(pass==2 and 3 or 0),ally
                end
            end
        end
    elseif def.kind=="dauntless_whip" then
        if not finite(a.whip_range143) or not finite(a.whip_dot143) then return end
        -- ActionDauntlessWhip queries a sphere half a range ahead and then
        -- counts only strict flat-cone hits, even inside CLOSE_RANGE.
        -- R5 (user: no artificial blocker, price it from the game): the Whip
        -- is a cheap (20 Faith, 1 Faith/s regen) stagger + 2 s electrocution
        -- in a cone. Native damage profile ignores stagger reduction and
        -- lengthens stagger x1.5; power falls with distance as
        -- lerp(1/4, 1, easeInCubic) beyond 15% of the range. The
        -- electrocution buff has max_stacks_cap 1 without refresh, so an
        -- enemy that is still electrocuted gains only the stagger again.
        -- Value of every enemy the swing reaches is weighed against Faith:
        -- no per-target timer and no fixed "group only" rule.
        local range=a.whip_range143
        local min_range=.15*range
        local value,hits,priority=0,0,0
        for _,e in ipairs(s.enemies or {}) do
            local dot=e.whip_dot or e.dot
            local along=e.whip_forward or (finite(dot) and finite(e.distance) and dot*e.distance)
            if usable(e) and finite(along) and finite(dot) and dot>a.whip_dot143
                and e.distance>=0 and e.distance<=range
                and e.distance*e.distance<=range*along and not e.controlled then
                local sf=range>min_range and 1-(math.max(e.distance,min_range)-min_range)/(range-min_range) or 1
                local power=.25+.75*sf*sf*sf
                local w=e.monster and 1.5 or high(e) and 2.5 or 1
                if e.target_me or e.committed or e.pouncing or e.preparing_pounce or e.hard then w=w+1 end
                if e.electrocuted==true then w=w*.35 end
                value=value+w*(.5+.5*power)
                hits=hits+1
                if high(e) then priority=priority+1 end
            end
        end
        if hits==0 then return end
        -- Faith at the cap is regeneration being wasted; danger lowers the
        -- bar. Otherwise the swing must buy about three close enemies or one
        -- threatening elite/special.
        local danger=s.ally_danger or (s.toughness or 1)<.5
        local capped=finite(a.max_resource) and a.resource>=a.max_resource-.5
        local need=danger and 1.4 or capped and 1.5 or 2.6
        -- Faith is shared with the 75-Faith Syringe: when a hurt or downed
        -- ally could use it and this swing would leave too little, only a
        -- clearly valuable swing goes first (no reserve when in danger).
        local ally=s.syringe_ally143 or s.syringe_turn_r7
        if not danger and ally and (ally.down or finite(ally.hp) and ally.hp<.8)
            and s.abilities and s.abilities.dauntless_syringe
            and a.resource-a.resource_payment<75 then need=need+1.5 end
        if value>=need then
            return priority>0 and "whip-priority-r5" or "whip-group-r5",60+math.min(30,value*6)
        end
    elseif def.kind=="dauntless_banner" then
        if a.banner_active143~=false then return end
        if allies>0 and (near.unstaggered>=4 or mid.boss>0 or mid.high>=2
            or s.ally_danger and near.unstaggered>=2) then
            return "banner-team-pressure",82+near.high+allies
        end
        -- REV2 11.7: native DauntlessBannerSystem buffs every allied player in
        -- the banner's line of sight, the owner included, so a heavy local
        -- fight justifies it even with no ally near. Not a reserve rule.
        if near.unstaggered>=5 or mid.boss>0 or near.high>=2
            or (s.toughness or 1)<.5 and (near.unstaggered>=3 or near.high>=1) then
            return "banner-self-pressure-rev2",78+near.high
        end
    elseif def.kind=="dauntless_buff_drone" then
        local group=count(s,a.drone_radius143 or 0,-1)
        -- R5 audit: ProximityDauntlessAreaBuffDrone buffs every allied
        -- player in range (owner included) and burns / embrittles enemies,
        -- so an elite in range is worth it without an ally near.
        if group.boss>0 or group.unstaggered>=3 or group.high>0 then
            return "drone-pulse-group",71+group.high+allies
        end
    end
end

local function candidate(s, id, a, def, opts, stop20, urgent_only21)
    local memo21={}
    -- R8 audit: a physically held sprint defers only an activation that
    -- natively ends the sprint (abort_sprint / lunge); see sprint_conflict_r8.
    if s.sprint_intent_r8==true and (type(a)~="table" or a.sprint_conflict_r8~=false) then
        return nil,"PHYSICAL_SPRINT_OWNER"
    end
    if def.dynamic_slot then
        if a.resource_kind33~="resource" or a.pool~="combat_ability"
            or not finite(a.resource) or not finite(a.max_resource) or a.max_resource<=0
            or not finite(a.resource_payment) or a.resource_payment<0
            or a.resource<a.resource_payment then return nil,"native-faith-affordability33" end
        if s.block_hold or s.attack_hold and not s.smart_melee_lmb then return nil,"MANUAL_OWNER" end
    end
    local penance_focus = penance_focus_wanted(def, id, opts)
    local turn_for_penance = penance_camera_wanted(def, id, opts)
    local manual_g65 = def.slot == "grenade_ability" and s.manual_assist_id == id
    -- HF14621: a native-throwable grenade with enabled self-aim may select
    -- a verified visible hostile from ANY direction. Selection is not an
    -- execution permission: coordinator must rotate, prove native ballistic
    -- first contact, respect allies, resource, state and current weapon.
    local grenade_self_aim360 = def.throwable==true and not manual_g65
        and opts.smart_grenade_smart_aim == true
    if not manual_g65 and a.ready ~= true then return nil, "native-not-ready" end
    local slot_ok12,slot_why12=M.slot_affinity12(s,id,def)
    if not slot_ok12 then return nil,slot_why12 end
    if not manual_g65 and s.native_start_allowed and s.native_start_allowed[id]==false then
        return nil,"native-action-window-closed145"
    end
    local finite_pool=not def.dynamic_slot and a.resource_kind38~="resource"
        and (def.throwable or def.kind=='item_assail' or finite(a.max_charges) and a.max_charges>0)
    if a.resource_kind38=="resource" and not manual_g65 and
        (not finite(a.resource) or a.resource<0 or not finite(a.resource_payment)
            or a.resource_payment<0 or a.resource<a.resource_payment) then return nil,"native-resource-affordability38" end
    if finite_pool and not finite(a.charges) then return nil, "native-grenade-charges-unknown" end
    if finite_pool and a.charges<1 then return nil,"no-native-charges" end
    if manual_g65 and finite_pool
        and finite(a.charges) and a.charges < 1 then return nil, "no-native-charges" end
    -- The native ability may show active/not-ready WHILE its G weapon is equipped.
    -- It is not a second can_use_ability gate for an already-wielded item.
    if not manual_g65 and a.active ~= false then return nil, "active-or-unknown" end
    if a.native_item_ok == false or def.dynamic_slot and a.native_item_ok~=true then return nil, "native-item-mismatch" end
    if opts[def.setting] == false then return nil, "setting-off" end
    -- Ranged stance F can share native alternate fire when the current F
    -- route explicitly admits it. Unknown RMB roles retain manual priority.
    local aimed_stance=def.kind=="ranged_stance" and s.ranged_aim_held==true
        and s.native_start_allowed and s.native_start_allowed[id]==true
    local syringe_ads65=def.kind=="item_inject" and s.syringe_ads65==true
        and s.native_start_allowed and s.native_start_allowed[id]==true
    if opportunity54(def) and s.block_hold and not aimed_stance and not syringe_ads65 then return nil, "manual-block-held" end
    if (s.backoff and s.backoff[id] or 0) > s.now then return nil, "backoff" end
    local em=opts.smart_emergency_defense~=false and s.emergency58 or nil
    local rescue=em and em.valid and em.rank>=1
    local panic=rescue and em.rank==2
    local tti = num(s.tti, math.huge)
    -- Smite heavy needs a real channel setup; a 0.2s imminent hit still belongs
    -- to SmartDefense and never gets interrupted by an attempted cast.
    local action_budget=(def.kind=="item_chain" and panic) and 1.50 or def.budget
    if def.kind=="item_chain" and s.psyker and s.psyker.smite_light then
        action_budget=s.psyker.smite_light.duration+.35
    end
    if def.kind=="item_brain" and s.psyker and s.psyker.brain then
        action_budget=(s.psyker.brain.remaining or s.psyker.brain.duration)+s.psyker.brain.startup
    end
    if tti <= action_budget + 0.18 and not def.dynamic_slot then return nil, "defense-window" end
    -- Native in-progress attacks and reloads still own the weapon. Waiting for
    -- an actual safe idle frame is preferable to inventing an animation cancel.
    if (s.reloading or s.reload_protected19) or (s.weapon_busy and not manual_g65 and not
        (s.ability_parallel and s.ability_parallel[id] == true)) then
        return nil, "weapon-action-busy"
    end
    local quiet = num(s.quiet, 0)
    if quiet < (manual_g65 and 0.12 or penance_focus and 0.08 or 0.10) then
        return nil, "recent-manual-edge" end
    -- SmartMelee's deliberate held LMB is delegated offense, not a fresh
    -- manual attack edge. Allow ONLY Chordclaw to be considered in an actual
    -- idle melee gap; weapon_busy, manual takeover, RMB and defense still veto.
    local melee_lunge_gap54 = opportunity54(def) and def.slot=="combat_ability"
        and (def.kind=="charge" or def.kind=="target_dash" or def.kind=="ogryn_charge")
        and s.smart_melee_lmb==true and s.weapon_slot=="slot_primary"
        and (s.weapon_busy~=true or s.ability_parallel and s.ability_parallel[id]==true) and s.block_hold~=true
        and quiet>=.20
    local delegated_native = def.slot=="combat_ability" and s.smart_melee_lmb==true
        and ((s.native_start_allowed and s.native_start_allowed[id]==true)
            or (s.ability_parallel and s.ability_parallel[id]==true)) and not s.block_hold
    local smart_melee_gap = delegated_native or (def.kind == "claw" and s.smart_melee_lmb == true
        and (s.weapon_busy ~= true or s.ability_parallel and s.ability_parallel[id]==true)) or melee_lunge_gap54
    if (def.throwable or def.kind == "claw" or def.kind == "charge" or def.kind == "target_dash" or def.kind == "ogryn_charge" or def.kind == "drone"
        or (opportunity54(def) and (def.quick or def.kind=="item_quick" or def.kind=="item_missile")))
        and (((s.attack_hold and not smart_melee_gap) or s.block_hold) and not manual_g65
            -- A SmartMelee-controlled idle LMB gap is not a fresh player edge.
            -- The separate real attack/reload/defense gates still apply.
            or quiet < (manual_g65 and 0.12 or
                (def.kind == "claw" and s.smart_melee_lmb == true) and 0.12
                or penance_focus and 0.12 or 0.18)) then
        return nil, "manual-weapon-intent"
    end
    local near = count(s, 8, -1)
    local mid = count(s, 22, -1)
    -- NEXT24: readiness credit ranks opportunities inside the same native
    -- directional policy; it cannot recreate an opportunity that its own
    -- fire-window or cone selector rejected. Reuse these bounded counts.
    local economic_near, economic_mid = near, mid
    local capped_window = not urgent_only21 and def.slot=="combat_ability" and opts.smart_ability_proactive142~=false
        and Resource142 and Resource142.capped_combat_window and Resource142.capped_combat_window(a,s,id)
    local hp, tough = num(s.health, 1), num(s.toughness, 1)
    local rules = s.rules or {}
    local reason, score, target
    if def.faith_action then
        reason,score,target=M.faith_opportunity143(s,def,a,near,mid)
    elseif def.kind=="dauntless_prayer" then
        -- Protection is a native self buff plus a forward ally cone. The
        -- existing sensor provides live pressure, not simulated damage.
        if a.prayer_active_known33~=true or not finite(a.range) then return nil,"UNKNOWN_NATIVE_EVIDENCE:prayer33" end
        local local_pressure=count(s,a.range,-1)
        if a.prayer_healing_opportunity38=="REVIVE_WINDOW" then
            reason,score="prayer-native-revive-window38",96
        elseif a.prayer_healing_opportunity38=="RECENT_HEALABLE_DAMAGE" then
            reason,score="prayer-native-healing-opportunity38",83
        elseif local_pressure.unstaggered>=3 or local_pressure.high>=1 and local_pressure.unstaggered>=1
            or a.prayer_ally_pressure33==true then
            reason,score="prayer-current-protection33",82+local_pressure.high*4+local_pressure.unstaggered
        end
    elseif def.kind == "field" then
        -- Skitarii G protects BEFORE toughness is depleted. Count only nearby,
        -- visible combatants from the runtime, never hidden or imaginary units.
        -- The native ability readiness and real charge pool remain authoritative.
        if (panic and (em.shooters>=2 or em.close>=4))
            or (mid.shooters >= 2 and (tough <= 0.95 or near.total >= 1 or s.ally_danger))
            or (mid.shooters >= 1 and (tough <= 0.72 or hp <= 0.70 or s.ally_danger))
            or (near.unstaggered >= 4 and (tough <= 0.75 or near.high >= 1))
            or (near.high >= 2 and tough <= 0.65)
            or (penance_focus and mid.shooters >= 1 and mid.total >= 2) then
            reason, score = penance_focus and "penance-shield-ranged-pressure"
                or "shield-early-protection", 110 + mid.shooters * 4 + near.high * 2
        elseif rules.cryptic_force_field_generates_capacitance_based_on_hits_blocked
            and num(s.capacitance_fraction, 1) <= 0.5 and mid.shooters >= 2 and tough < 0.85 then
            reason, score = "shield-capacitance-under-fire", 92 + mid.shooters
        end
        -- A native alternative resource pool is allowed only if can_use_ability says
        -- yes; do not invent a force-field fallback by writing combat charges.
    elseif def.kind == "shout" then
        local cone = count(s, math.min(num(a.range, 8), 20), 0.78)
        economic_near = cone
        if cone.unstaggered >= 3 or (cone.high >= 1 and cone.unstaggered > 0)
            or (cone.hard >= 1 and cone.unstaggered > 0)
            or (cone.total >= 2 and tough <= 0.65)
            -- HOTFIX94 Arbites: react to nearby ally pressure and to elite
            -- pressure on a wounded/shield-depleted player, not only a crowd.
            or (def.class == "adamant" and s.ally_danger and cone.unstaggered >= 1)
            or (def.class == "adamant" and cone.high >= 1 and tough <= 0.85)
            or (s.ally_danger and cone.total >= 2)
            or (opportunity54(def) and cone.total>=2 and cone.unstaggered>=2
                and tough<=.90) then
            reason, score = "shout-visible-forward-pressure", 85 + cone.high
        end
    elseif def.kind == "stance" then
        if near.boss > 0 or near.high >= 2 or near.total >= 5
            or (opportunity54(def) and near.high>=1 and near.unstaggered>=1)
            or (opportunity54(def) and near.total>=4 and near.unstaggered>=3)
            or (near.high >= 1 and near.total >= 2)
            or (near.total >= 3 and tough <= 0.65)
            or (rules.adamant_stance_elite_kills_stack_damage and near.high >= 1) then
            reason, score = "stance-sustained-fight", 64 + near.high
        end
    elseif def.kind == "drone" then
        -- NEXT26: the native aura also helps its owner. A sustained local fight
        -- can justify the regenerating F before toughness is critically low.
        -- Require the sampled native aura radius for this additional route;
        -- no target/turn is invented and all earlier native/manual gates apply.
        local sustained = false
        if opts.smart_ability_proactive142 ~= false and finite(a.range) and a.range > 0 then
            local needed = (tough < .95 or num(s.allies_near,0) >= 1) and 2 or 3
            local inside, radius = 0, math.min(a.range, 8)
            for i=1,#(s.enemies or {}) do
                if stop20 and stop20() then return nil,"optional-budget20" end
                local e=s.enemies[i]
                if usable(e) and not e.controlled and e.distance<=radius then
                    inside=inside+1
                    if inside>=needed then sustained=true;break end
                end
            end
        end
        if sustained then
            reason, score = "nuncio-proactive-local-fight26", 72 + near.high
        elseif (panic and em.close>=4) or ((num(s.allies_near, 0) >= 1 and (mid.total >= 5 or near.high >= 1 or near.boss > 0))
            or (opportunity54(def) and num(s.allies_near,0)>=1 and mid.total>=4 and mid.high>=1)
            or (s.ally_danger and near.total >= 2)
            or (opportunity54(def) and s.ally_danger and near.high>=1)
            -- HOTFIX94 Arbites: team buff is worthwhile under severe local
            -- pressure even if ally-distance sampling temporarily returns 0.
            or (def.class == "adamant" and near.high >= 2 and near.total >= 3)
            or (def.class == "adamant" and near.total >= 5 and tough <= .70)
            or (near.total >= 7 and tough <= 0.55)) then
            reason, score = "nuncio-team-pressure", 72 + near.high
        end
    elseif def.kind == "claw" then
        local swipe = rules.cryptic_chordclaw_do_horizontal_swipe == true
        local penance_requested = opts.penance_chordclaw == true or
            (opts.penance_ids and opts.penance_ids.cryptic_chordclaw_kills_combo == true)
        -- HOTFIX38: allow an exact, bounded weakspot camera turn. Without the
        -- feature the original facing gates remain exactly as before.
        local claw_focus = opts.smart_claw_weakspot_lock ~= false
        -- HOTFIX104: reserve Chordclaw for an actually reachable boss, not
        -- a boss still approaching at 5-6m while an elite is in striking range.
        local boss_reserved = opts.smart_claw_boss_reserve ~= false
            and M.claw_boss_in_engagement(s, 3.5)
        local normal_dot = claw_focus and (boss_reserved and -.55 or .30)
            or (swipe and .75 or .96)
        local penance_dot = turn_for_penance and -1 or (swipe and .75 or .90)
        -- Five kills in ten seconds, NOT five elites in one swipe. Start when
        -- there is a real local elite chain, and keep trying for 10 seconds
        -- after a native action. No attempts are mistaken for confirmed kills.
        local elite_near = count(s, 8, -1).elite
        local chain_open = finite(s.penance_claw_chain_deadline)
            and s.penance_claw_chain_deadline > s.now
        local penance_ready = not boss_reserved and penance_requested
            and (elite_near >= 2 or chain_open)
        local cone = count(s, 3.4, penance_ready and penance_dot or normal_dot)
        -- Only the exact active passive grants the team 20% toughness on F.
        -- The trigger consumes at most one charge and preserves the last charge.
        local survival = opts.shield96 and opts.shield96.emergency_claw(
            rules.cryptic_coherency_toughness_on_ability == true,
            s.toughness, cone, num(a.charges,0), boss_reserved,
            s.health, s.tti) or false
        for i = 1, #(s.enemies or {}) do
            if stop20 and stop20() then return nil,"optional-budget20" end
            local e = s.enemies[i]
            if usable(e) and boss_open(e) and e.distance >= 0.15 and e.distance <= 3.4
                and not e.controlled and (not boss_reserved or e.monster) then
                local group = M.cluster(s,e,3.4,nil,stop20,memo21)
                local combo = penance_ready and e.elite and not e.monster
                local dot_gate = combo and penance_dot or normal_dot
                -- HOTFIX136: spending a spare charge on real nearby pressure is
                -- preferable to camping at the charge cap. At 1 charge the old
                -- reserve logic remains untouched. Never cast at an empty cone.
                -- HOTFIX138: at 4+ actual charges, spend one on a valid
                -- reachable threat rather than idling indefinitely at 5.
                -- No invented charges, forced angle, unsafe camera or melee cancel.
                local abundant_charge138 = num(a.charges, 0) >= 4
                    and e.distance <= 2.8 and cone.total >= 1
                local cap_pressure142=Resource142 and Resource142.cap_pressure(a,
                    s.ready_in_combat and s.ready_in_combat[id])
                    and e.distance<=2.8 and cone.total>=2
                local spare_charge136 = num(a.charges, 0) >= 2
                    and e.distance <= 2.8
                    and (cone.total >= 3 or (cone.total >= 2 and tough <= .78))
                local ordinary = high(e) or (swipe and cone.total >= 3)
                    or cone.total >= 6 or spare_charge136 or abundant_charge138
                    or cap_pressure142
                local emergency = survival and not e.monster and
                    (e.elite or e.special or cone.total >= 4) and e.dot >= dot_gate
                -- Counterfactual low-value guard never affects emergency/penance,
                -- multiple targets or elites; no extra scan or synthetic input.
                local core141=get_mod and get_mod('SmartCombatCore') or nil
                local tactics141=core141 and core141.smart_tactics141
                local redundant141=tactics141 and tactics141.claw_redundant(
                    s,e,cone,a.charges,combo,emergency) or false
                if redundant141 and core141 and core141._elite141_stats then
                    core141._elite141_stats.claw_low_value_skips=(core141._elite141_stats.claw_low_value_skips or 0)+1
                end
                if e.dot >= dot_gate and not redundant141
                    and (combo or ordinary or emergency) and (not urgent_only21 or emergency) then
                    local v = (e.monster and 18 or e.elite and 12 or e.special and 10 or 1) - e.distance
                        + (combo and 60 or 0)
                        -- Finish wounded elites first to maximize true kills
                        -- within the server's ten-second penance window.
                        + (combo and finite(e.health_fraction) and
                            (1-math.max(0,math.min(1,e.health_fraction)))*45 or 0)
                        -- Emergency toughness regeneration must still HURT a real
                        -- enemy. Prefer a wounded high-value target likely to die;
                        -- no eligible target -> no automatic F transaction.
                        + (emergency and finite(e.health_fraction) and
                            (1-math.max(0,math.min(1,e.health_fraction)))*28 or 0)
                        + M.tactical_cluster_bonus(group, M.rescue_pressure(s,e,3.4,stop20))*.4
                        + (e.monster and 220 or 0) -- absolute boss priority, including penance
                    if not target or v > target.value then
                        target = { unit = e.unit, value = v, enemy = e,
                            group = group, penance_combo = combo,
                            survival96 = emergency == true and not ordinary }
                    end
                end
            end
        end
        if target then
            if not target.penance_combo and not target.survival96
                and num(a.charges, 0) <= 1 and not high(target.enemy) and cone.total < 6 then
                return nil, "save-last-capacitance"
            end
            if target.penance_combo then
                reason = "penance-chordclaw-10sec-elite-chain"
                score = 205 + target.group.elite * 5 + (chain_open and 30 or 0)
            elseif target.survival96 then
                reason, score = "claw96-emergency-toughness-restore", 120 + target.group.high * 9
            else
                reason = target.enemy.monster and "claw38-boss-weakspot-priority"
                    or (num(a.charges, 0) >= 2 and target.group.total >= 2
                        and not high(target.enemy) and "claw136-spare-charge-pressure")
                    or (swipe and "chordclaw-sweep-value" or (rules.cryptic_chordclaw_do_quick_stab_combo
                    and "chordclaw-stab-priority" or "chordclaw-priority-target"))
                score = (target.enemy.monster and 450 or 61) + target.value
            end
        elseif boss_reserved then
            return nil, "claw38-reserved-for-boss"
        end
    elseif def.kind == "charge" then
        -- The native charge is directional and the coordinator verifies its FULL
        -- safe lunge corridor. Physical W is not a requirement to press F.
        if not opportunity54(def) and num(s.forward_move, 0)<0.35 then
            return nil, "charge-needs-forward-intent" end
        if hp <= 0.25 and not rules.adamant_charge_toughness then return nil, "charge-low-health" end
        local range = math.min(num(a.range, 0), 18)
        for i = 1, #(s.enemies or {}) do
            if stop20 and stop20() then return nil,"optional-budget20" end
            local e = s.enemies[i]
            if usable(e) and e.distance >= 2 and e.distance <= range
                -- HOTFIX94 Arbites: still forward-facing and native corridor
                -- checked, but do not require near-perfect 13-degree alignment.
                and e.dot >= (turn_for_penance and .45 or (def.class=="adamant" and .94
                    or (opportunity54(def) and .974 or .985)))
                and not e.controlled then
                local group = M.cluster(s,e,3.2,nil,stop20,memo21)
                if group.high >= 1 or group.total >= 4
                    or (opportunity54(def) and group.total>=3 and group.unstaggered>=2)
                    or (capped_window and group.total>=2 and group.unstaggered>=2)
                    or (high(e) and rules.adamant_charge_toughness and tough <= 0.75)
                    or (high(e) and s.ally_danger) then
                    local v = group.high * 4 + group.total - e.distance * 0.1
                    if not target or v > target.value then target = { unit = e.unit, value = v, enemy = e, group = M.cluster(s,e,3.4,nil,stop20,memo21) } end
                end
            end
        end
        if target then reason, score = "charge-forward-group", 68 + target.value end
    elseif def.kind == "item_relic" then
        -- An active native Until Death may already cover an isolated self-rescue.
        -- Keep emergency/team relic casts and never depend on a guessed cooldown.
        local ud = s.until_death
        local ud_decision = M.until_death24 and M.until_death24.relic_decision(s, near)
        if ud_decision == "defer_self" then return nil, "until-death-active-self-protected" end
        -- The relic auto-channels via its native action_wield -> action_zealot_channel.
        if (panic and near.total>=3)
            or (panic and em.close>=2 and near.unstaggered>=2
                and (hp<=.35 or tough<=.25))
            or (s.ally_danger and num(s.allies_near,0) >= 1 and near.total >= 1)
            or (near.high >= 1 and near.total >= 3 and tough < .80)
            or (near.total >= 6 and tough < .65)
            or (opportunity54(def) and near.high>=1 and near.total>=2 and tough<.88)
            or (opportunity54(def) and near.total>=5 and tough<.72)
            or (penance_focus and num(s.allies_near,0) >= 1 and near.total >= 2) then
            reason, score = "relic-team-rescue", 113 + near.high * 2
            -- A genuine emergency during passive cooldown deserves priority,
            -- but only AFTER the original native safety and opportunity gates.
            if ud and ud.status == "cooldown" and panic
                and hp <= .38 and tough <= .35 then score = score + 16 end
        end
    elseif def.kind == "item_shield" and def.weapon == "psyker_force_field" then
        reason,score=M.wall_opportunity(s,capped_window)
    elseif def.kind == "item_shield" then
        -- Use the team dome for verified pressure, not just distant shooters:
        -- close crushers/bosses or a collapsing team also justify it. Avoid
        -- wasting F into empty space or on one ordinary melee enemy.
        local ranged_pressure=(panic and em.shooters>=2)
            or (mid.shooters>=2 and (num(s.allies_near,0)>=1 or tough<.90))
            or (s.ally_danger and mid.shooters>=1 and mid.total>=2)
            or (tough<.55 and mid.shooters>=1 and mid.total>=2)
        local melee_pressure=(near.high>=2 and near.unstaggered>=2)
            or (near.total>=5 and near.unstaggered>=3)
            or (near.boss>=1 and near.total>=2)
        local rescue_pressure=s.ally_danger and num(s.allies_near,0)>=1
            and near.total>=2 and (near.high>=1 or near.unstaggered>=2)
        if ranged_pressure or melee_pressure and (panic or tough<.82
                or num(s.allies_near,0)>=1 or s.ally_danger)
            or rescue_pressure then
            reason,score="psyker-dome-team-pressure",94+mid.shooters
                +math.min(near.high or 0,4)*3
                +(rescue_pressure and 20 or 0)
        end
    elseif def.kind == "item_inject" then
        -- Emergency/tactical enhancement, never blindly spend the sole charge.
        if (hp <= .55 and (near.high >= 2 or near.boss > 0))
            or (opportunity54(def) and hp<=.55 and near.high>=1 and near.total>=2)
            or (s.ally_danger and near.high >= 2 and near.total >= 4)
            or (near.boss > 0 and near.high >= 1 and tough <= .55) then
            reason, score = "syringe-danger-window", 101 + near.high
        elseif s.syringe_offense18 and (near.boss>0 or near.high>=1
            or near.unstaggered>=2 or s.weapon_slot=="slot_secondary" and mid.shooters>=2) then
            reason, score = "syringe-renewable-combat-effect", 72 + math.min(near.high,4)
        end
    elseif def.kind == "item_stimm" then
        -- R5 audit: ProximityBrokerStimmField buffs every allied player in
        -- the field, the owner included; an ally near was an artificial
        -- requirement. Team pressure keeps its earlier, lower bars.
        local allies_near=num(s.allies_near,0)
        if (s.ally_danger and allies_near >= 1 and near.high >= 1)
            or (allies_near >= 1 and near.total >= 6 and near.high >= 2)
            or (opportunity54(def) and allies_near>=1 and near.total>=5 and near.high>=1)
            or (near.high >= 1 and near.total >= 3)
            or (near.total >= 6)
            or (tough <= .6 and near.total >= 2) then
            reason, score = "stimm-team-pressure", 102 + near.high
        end
    elseif def.kind == "item_assail" then
        -- Charge regenerates; do not wait for a rare isolated elite while at 10/10.
        -- SmartOverloads is a separate emergency safety net, not an excuse
        -- to spend shards during unsafe Peril or an incoming melee hit.
        if not finite(a.charges) or a.charges < 1 then return nil, "assail-no-native-charge" end
        local reserve = opts.smart_ability_reserve_last ~= false
        local last_shard = reserve and a.charges<=1
        local emergency_last = last_shard and panic and tti>=1.30 and hp<=.35
        if last_shard and not emergency_last and (not s.psyker or not M.assail_renewable_last(a)) then
            return nil,"assail-save-last-charge"
        end
        if not finite(s.peril) or (not s.psyker and s.peril > .78) then return nil, "assail-peril-unsafe" end
        if type(s.tti) ~= "number" or s.tti ~= s.tti or s.tti < .75
            or s.block_hold or s.attack_hold then
            return nil, "assail-no-safe-window"
        end
        -- HOTFIX65: hand-held Assail uses physical crosshair/FOV, never
        -- the previous camera steering lease that lost native focus 52 times.
        local assisted=s.psyker~=nil
        local require_last_value=last_shard and not emergency_last
        local rapid,rv,rapid_detail=M.assail_live_target(s,"assail_rapid",nil,assisted,require_last_value)
        local aimed,av,aimed_detail=M.assail_live_target(s,"assail_aimed",nil,assisted,require_last_value)
        -- ADS is only preferred for a distant high-priority target while the
        -- melee slot is active. A wielded gun is usually a better sniper.
        local prefer_aim=aimed and ((s.psyker and (not rapid or av>rv)) or
            (s.weapon_slot=="slot_primary" or manual_g65) and aimed.distance>=24
            and (aimed.sniper or aimed.special) and (not rapid or av>rv+15))
        local chosen, strategy, value
        if prefer_aim then chosen,strategy,value=aimed,"assail_aimed",av
        elseif rapid then chosen,strategy,value=rapid,"assail_rapid",rv
        elseif aimed and (s.weapon_slot=="slot_primary" or manual_g65 or s.psyker) then
            chosen,strategy,value=aimed,"assail_aimed",av end
        if chosen then
            local group=M.cluster(s,chosen,3.5,nil,stop20,memo21)
            local burst=1
            if not s.psyker and strategy=="assail_rapid" and group.crusher==0 and group.boss==0
                and s.tti>=1.7 and s.peril<=.55 then
                if group.soft>=6 and a.charges>=7 then burst=3
                elseif group.soft>=3 and a.charges>=5 then burst=2 end
            end
            local detail=strategy=='assail_rapid' and rapid_detail or aimed_detail
            if s.psyker and detail then
                local usable=math.floor(a.charges)-(reserve and not last_shard and 1 or 0)
                -- Aimed follow-through is owned by the native zoom transaction.
                -- Rapid can re-evaluate a live target after a paid shard.
                local desired=strategy=='assail_rapid' and math.max(detail.shards,detail.additional_value>0 and 2 or 1) or 1
                burst=math.max(1,math.min(desired,usable,detail.available))
            end
            target={unit=chosen.unit,enemy=chosen,value=value,group=group,
                strategy=strategy,burst=burst,assail_autotarget=assisted,
                assail_reserve=reserve and not last_shard,assail_last_value=require_last_value}
            reason=strategy=="assail_aimed" and "assail-aimed-opportunity"
                or chosen.special and "assail-special-rapid" or "assail-rapid-opportunity"
            score=80+value+math.min(2,burst)*2
        end
    elseif def.kind == "item_brain" or def.kind == "item_quick" or
        def.kind == "item_chain" or def.kind == "item_missile" then
        local peril = num(s.peril, 0)
        local warp = def.kind == "item_brain" or def.kind == "item_chain"
        if warp and (not finite(s.peril) or (not s.psyker and peril > (def.kind == "item_brain" and .48 or .55))) then
            return nil, "unsafe-or-unknown-peril"
        end
        if def.kind == "item_chain" then
            if s.psyker and M.psyker_planner then
                local e,v,mode,n=M.psyker_planner.smite(s)
                if e then
                    target={unit=e.unit,enemy=e,value=v,strategy=mode}
                    reason,score="smite-native-control",99+v
                end
            else
            local pack = count(s, 16, panic and .50 or (turn_for_penance and .18 or .85))
            if (pack.unstaggered >= (penance_focus and 3 or 4)
                and (pack.high >= 1 or s.ally_danger or pack.total >= 7))
                or (rescue and pack.unstaggered>=2 and (pack.high>=1 or pack.total>=3)) then
                for i=1,#(s.enemies or {}) do
                    if stop20 and stop20() then return nil,"optional-budget20" end
                    local e=s.enemies[i]
                    if usable(e) and e.distance <= 16
                        and e.dot >= math.max(panic and .90 or turn_for_penance and .18 or .985,
                            tonumber(s.smart_g_fov_dot) or -1)
                        and not e.controlled then
                        local v=(e.special and 36 or 0)+(e.elite and 22 or 0)
                            +(e.hard and 25 or 0)+(e.ranged and 12 or 0)
                            +(e.distance<=7 and 10 or 0) + (pack.high or 0)*3-e.distance*.16
                        if not target or v>target.value then
                            target={unit=e.unit,enemy=e,value=v}
                            reason,score=rescue and "smite-emergency-control" or "smite-protect-team",
                                (rescue and 190 or 99) + pack.high+v
                        end
                    end
                end
            end
            end
        else
            -- Brain Burst (native psyker_smite) is reserved for genuine
            -- Crushers, Bulwarks, Maulers, Reapers and bosses. The chain
            -- lightning kind has independent mass-control policy above.
            if def.kind=="item_brain" then
                local e=M.brain_live_target135(s,nil)
                if e then
                    target={unit=e.unit,enemy=e,value=M.brain_score135(e)}
                end
            else
                local reserve=opts.smart_ability_reserve_last~=false
                if reserve and not finite(a.charges) then return nil,"single-target-ammo-unknown" end
                local last=reserve and a.charges<=1
                for i=1,#(s.enemies or {}) do
                    if stop20 and stop20() then return nil,"optional-budget20" end
                    local e=s.enemies[i]
                    if usable(e) and e.dot>=math.max((turn_for_penance and .18 or .987),
                        tonumber(s.smart_g_fov_dot) or -1)
                        and e.distance>=3 and e.distance<=22 and not e.controlled
                        and (high(e) or e.hard) then
                        local priority=(e.crusher and 34 or 0)+(e.bulwark and 30 or 0)
                            +(e.mauler and 23 or 0)+(e.reaper and 23 or 0)
                            +(e.monster and 45 or 0)+(e.special and 20 or 0)
                            +(e.elite and 12 or 0)-e.distance*.13
                        local g=i<=24 and (def.kind=="item_missile" or last and s.ally_danger)
                            and M.cluster(s,e,3.2,nil,stop20,memo21)
                        if def.kind=="item_missile" and g then
                            priority=priority+math.min(35,(g.high or 0)*5+
                                (g.crusher or 0)*4+(g.total or 0)*1.4)
                        end
                        if (not last or spend_final_precision(def,e,g,s)) and (not target or priority>target.value) then
                            target={unit=e.unit,enemy=e,value=priority}
                        end
                    end
                end
            end
            if target and not reason then
                reason = "safe-precision-blitz"
                score = 74 + target.value
            end
        end
    elseif def.kind == "ranged_stance" then
        if def.class=="veteran" then
            local shooting=M.veteran_stance_window14614(s,capped_window)
            if shooting then reason,score=shooting.reason,shooting.score end
        elseif def.class=="ogryn" or def.class=="broker" then
            local shooting=M.nonveteran_stance_window14614(def,s,capped_window)
            if shooting then reason,score=shooting.reason,shooting.score end
        end
    elseif def.kind == "stealth" then
        if (panic and (em.close>=2 or em.shooters>=3))
            or (tough <= .50 and (near.total >= 2 or mid.shooters >= 2))
            or (hp <= .50 and near.high >= 1)
            or (s.ally_danger and near.total >= 3)
            or (opportunity54(def) and tough<=.65 and (near.total>=2 or mid.shooters>=2))
            or (opportunity54(def) and hp<=.60 and near.high>=1)
            or (opportunity54(def) and s.ally_danger and near.high>=1)
            or (penance_focus and near.high >= 1 and tough <= .75) then
            reason, score = "stealth-rescue", 110 + near.high
        end
    elseif def.kind == "team_shout" then
        if (panic and near.unstaggered>=2)
            or (near.unstaggered >= 3 and (tough <= .95 or near.high >= 1))
            or (opportunity54(def) and near.unstaggered>=2 and
                (tough<=.88 or near.high>=1))
            or (tough <= .60 and near.total >= 2)
            or (s.ally_danger and near.total >= 1)
            or (penance_focus and near.total >= 2 and num(s.allies_near,0) >= 1) then
            reason, score = "team-shout-pressure", 106 + near.high
        end
    elseif def.kind == "peril_shout" then
        if not finite(s.peril) then return nil, "psyker-peril-unknown" end
        -- Venting Shriek is useful as a stagger, debuff, soulblaze and vent;
        -- SmartOverloads retains exclusive ownership of lethal emergencies.
        -- Use F against real, visible combat pressure BEFORE the guard trips.
        local peril = s.peril
        local front = count(s, 20, .70)
        local close = count(s, 8, .45)
        economic_near = front
        local rescue = s.ally_danger and (front.high >= 1 or close.unstaggered >= 2)
        local overwhelmed = close.unstaggered >= 3
            and (tough <= .82 or close.high >= 1 or peril >= .35)
        local stagger = (front.high >= 2 and front.unstaggered >= 2 and (tough<=.90 or peril>=.30))
            or (front.unstaggered >= 6)
        local useful_vent = (peril >= (s.psyker_shriek_improved and .42 or .50)
            and (front.high>=1 or front.total>=2))
            or (peril >= .75 and close.unstaggered>=1)
        -- Actual talent loadout, not a guessed build: enable damage/debuff F
        -- before an elite/soft crowd or live boss when the native cone is valid.
        local soulblaze = s.psyker_shriek_soulblaze and front.total>=4
            and (front.shooters>=2 or front.high>=1)
        local debuff = s.psyker_shriek_debuff and front.boss>=1
            and front.unstaggered>=1 and peril>=.12
        if (panic and front.unstaggered>=2) or rescue or overwhelmed or stagger or useful_vent or soulblaze or debuff then
            reason = rescue and "psyker-shriek-ally-rescue"
                or overwhelmed and "psyker-shriek-melee-break"
                or debuff and "psyker-shriek-boss-debuff"
                or soulblaze and "psyker-shriek-soulblaze-crowd"
                or stagger and "psyker-shriek-forward-stagger"
                or "psyker-shriek-combat-vent"
            score = 102 + front.high*4 + close.unstaggered*2
                + (rescue and 35 or 0) + (tough<.55 and 12 or 0)
                + (soulblaze and 9 or 0) + (debuff and 12 or 0)
                + math.floor(peril*22)
        end
    elseif def.kind == "peril_stance" then
        if not finite(s.peril) then return nil, "psyker-peril-unknown" end
        -- Native ActionStanceChange vents on the server when this exact
        -- ability and its special rule are equipped. Use the resulting
        -- headroom for scheduling, without counting it as an observed effect.
        local peril = Resource142 and Resource142.scrier_start_peril(a,s.peril) or s.peril
        local front = count(s, 22, .65)
        economic_mid = front
        if peril <= .58 and (front.high >= 1 or front.boss >= 1 or front.total >= 5)
            and tough >= .25 then
            reason, score = "scriers-safe-pressure", 65 + front.high
        end
    elseif def.kind == "taunt" then
        if (panic and near.unstaggered>=3)
            or (near.total >= 4 and (tough <= .95 or near.high >= 1))
            or (opportunity54(def) and near.total>=3 and near.unstaggered>=2 and
                (tough<=.90 or near.high>=1))
            or (s.ally_danger and near.total >= 2)
            or (opportunity54(def) and s.ally_danger and near.high>=1) then
            reason, score = "taunt-protect-allies", 93 + near.high
        end
    elseif def.kind == "rage" then
        if (near.high >= 1 or near.total >= 5 or near.boss > 0
            or (opportunity54(def) and near.total>=4 and near.unstaggered>=3))
            and tough >= .2 then
            reason, score = "rage-sustained-melee", 69 + near.high
        end
    elseif def.kind == "target_dash" or def.kind == "ogryn_charge" then
        if def.kind=="target_dash" and s.live_dash_speed_commitment18 and not rescue and not s.ally_danger then
            return nil,"current-melee-commitment-uses-native-dash-effect"
        end
        -- The FULL native NavMesh lunge corridor is still checked immediately
        -- before input. Holding W is not necessary for a directional native F.
        if (not opportunity54(def) and num(s.forward_move,0)<.4) or tough<.15 then
            return nil, "dash-requires-forward-safe-intent"
        end
        local min_high = def.kind == "ogryn_charge" and 2 or 1
        local max_range = def.kind == "ogryn_charge" and 12 or 7
        if opportunity54(def) and def.kind=="target_dash" then max_range=9 end
        for i = 1, #(s.enemies or {}) do
            if stop20 and stop20() then return nil,"optional-budget20" end
            local e = s.enemies[i]
            if usable(e) and e.distance >= 2.5 and e.distance <= max_range
                and e.dot >= (turn_for_penance and .45 or (def.kind=="ogryn_charge" and .94
                    or opportunity54(def) and .975 or .99))
                and not e.controlled then
                local group = M.cluster(s,e,3.0,nil,stop20,memo21)
                if group.high >= (penance_focus and 1 or min_high)
                    or group.total >= (def.kind == "ogryn_charge" and (penance_focus and 4 or 5) or 3)
                    or (opportunity54(def) and group.high>=1 and group.unstaggered>=1
                        and def.kind=="target_dash")
                    or (opportunity54(def) and group.high>=1 and group.unstaggered>=2
                        and def.kind=="ogryn_charge")
                    -- One elite in a meaningful crowded lane can justify
                    -- stagger, but a single ordinary enemy never can.
                    or (def.kind=="ogryn_charge" and group.high>=1 and group.total>=3
                        and group.unstaggered>=2)
                    or (opportunity54(def) and group.total>=4 and group.unstaggered>=3
                        and def.kind=="ogryn_charge")
                    or (capped_window and def.kind=="ogryn_charge"
                        and group.total>=3 and group.unstaggered>=3)
                    or (s.ally_danger and high(e)) then
                    local value = group.high * 4 + group.total
                    if not target or value > target.value then
                        target = { unit = e.unit, enemy = e, value = value, group = group }
                    end
                end
            end
        end
        if target then reason, score = "safe-forward-dash", 70 + target.value end
    elseif def.throwable or def.quick then
        local radius = math.min(num(a.assessment_radius, 3.0), 3.5)
        for i = 1, #(s.enemies or {}) do
            if stop20 and stop20() then return nil,"optional-budget20" end
            local e = s.enemies[i]
            if usable(e) and boss_open(e) and e.distance >= (rescue and .85 or 2) and e.distance <= 56 and
                (grenade_self_aim360 or e.dot >=
                (manual_g65 and (tonumber(s.grenade_manual_dot) or tonumber(s.smart_g_fov_dot) or .997)
                    or (def.throwable and not turn_for_penance and
                        math.max(tonumber(s.grenade_auto_dot) or .97,
                            math.cos(math.rad(math.min(25,math.max(3,
                                tonumber(s.grenade_auto_fov14614) or 14))))))
                    -- HOTFIX104: autogrenade penance cannot silently rotate the
                    -- camera by ~180 degrees. Preserve manual-G intent and
                    -- broad native validation only for safe forward candidates.
                    or (def.throwable and turn_for_penance and .92)
                    -- Quick Flash does not own the camera. The native geometry
                    -- requires >=.978; accepting an off-axis .5 candidate here
                    -- created impossible G transactions before first input.
                    or (def.kind=="quick_flash" and .978)
                    or (turn_for_penance and .18 or 0.5))) then
                local group = M.cluster(s,e,radius,nil,stop20,memo21)
                local long_bomb = def.class == "veteran" and id == "veteran_frag_grenade"
                    and opts.penance_ids and opts.penance_ids.veteran_2_unbounced_grenade_kills
                    and e.distance >= 8 and e.distance <= 40 and e.dot >= (turn_for_penance and .18 or .90)
                    and group.total >= 5 and group.unstaggered >= 5
                local long_sniper = def.class == "zealot" and id == "zealot_shock_grenade"
                    and opts.penance_ids and opts.penance_ids.zealot_2_stagger_sniper_with_grenade_distance
                    and e.sniper == true and e.distance >= 41 and e.distance <= 56
                    and e.dot >= (turn_for_penance and .18 or .985) and not e.controlled
                -- Spend non-final grenades on a defensible *measured* advantage,
                -- not merely a nearby enemy. Native trajectory, facing, LOS,
                -- readiness, resource and manual-control checks remain intact.
                local rescue = M.rescue_pressure(s,e,radius,stop20)
                local rescue_crisis = rescue >= 3 and group.total >= 2
                    and group.unstaggered >= 2
                local elite_pack = group.crusher >= 2 or group.reaper >= 2
                local boss_pack = group.boss >= 1 and group.total >= 2
                local direct_daemon_burn = e.daemonhost_active == true
                    and (def.kind == "krak" or def.kind == "rock")
                local worthy = direct_daemon_burn or group.high >= 2 or group.total >= 6
                    or (group.high >= 1 and group.total >= 4)
                    or (s.ally_danger and group.high >= 1 and group.unstaggered >= 2)
                    or rescue_crisis or elite_pack or boss_pack
                -- Two high-confidence, penance-specific opportunities.
                -- Efficient Demolition: 3 actual kills with ONE grenade. Do not
                -- claim success from a mere group count; prefer soft and
                -- already wounded visible targets as a real kill opportunity.
                local penance_frag = def.kind == "frag" and def.class == "adamant"
                    and opts.penance_ids and opts.penance_ids.adamant_cluster_of_enemies_killed_with_grenade
                    and group.total >= 3 and group.unstaggered >= 3
                    and (group.soft >= 3 or group.weakened >= 3 or
                        (group.total >= 4 and group.soft >= 2))
                local penance_arc = def.kind == "arc" and opts.penance_ids
                    and opts.penance_ids.cryptic_weapon_malfunction_on_elite_ranged
                    and rules.arc_malfunction19==true
                    and group.ranged_elites >= 1 and group.unstaggered >= 1
                local holy_fire33=def.kind=="holy" and e.holy_fire33==true and opts.penance_ids
                    and opts.penance_ids.dauntless_holy_grenade_extinguish_fire==true
                local penance_flash = def.kind == "quick_flash" and opts.penance_ids
                    and (opts.penance_ids.broker_enemies_hit_by_flash_grenade_1
                        or opts.penance_ids.broker_enemies_hit_by_flash_grenade_2)
                    and group.total >= 5 and group.unstaggered >= 4
                worthy = worthy or penance_frag or penance_arc or penance_flash
                    or long_bomb or long_sniper
                if def.kind == "arc" and rules.cryptic_arc_grenade_gives_brittleness then
                    worthy = worthy or (group.boss > 0 and group.total >= 3)
                end
                if def.kind == "mine" then
                    worthy = group.high >= 2 or group.total >= 6 or (s.ally_danger and group.high >= 1) or rescue_crisis or elite_pack or boss_pack
                end
                if def.kind == "krak" or def.kind == "rock" then
                    worthy = e.monster or direct_daemon_burn or (e.hard and not e.controlled)
                        or (e.elite and (group.high >= 2 or group.total >= 3 or s.ally_danger))
                        or rescue_crisis or elite_pack or boss_pack
                elseif def.kind == "smoke" then
                    worthy = (group.shooters >= 3 and (s.ally_danger or tough < .65)) or (rescue_crisis and group.shooters >= 2)
                elseif def.kind == "stun" or def.kind == "flash" or def.kind == "quick_flash" then
                    worthy = long_sniper or penance_flash
                        or (group.high >= 1 and group.unstaggered >= 3)
                        or (group.high >= 2 and group.unstaggered >= 2)
                        or (s.ally_danger and group.unstaggered >= 3) or rescue_crisis or elite_pack
                elseif def.kind == "tox" then
                    worthy = M.tox_fresh_opportunity11(group,s)
                elseif def.kind == "fire" then
                    worthy = group.total >= 6 or group.high >= 2
                        or (s.ally_danger and group.high >= 1 and group.total >= 3) or rescue_crisis or elite_pack or boss_pack
                elseif def.kind=="holy" then
                    worthy=M.holy_worthy33(s,group) or (e.holy_fire33==true
                        and opts.penance_ids and opts.penance_ids.dauntless_holy_grenade_extinguish_fire==true)
                elseif def.kind == "big_frag" then
                    worthy = group.total >= 7 or group.high >= 2
                        or (group.boss >= 1 and group.total >= 2) or rescue_crisis or elite_pack
                end
                -- Same pure assessment is checked again at native first ground
                -- contact by the coordinator. Never relax Skitarii or Psyker.
                if def.kind=="rock" and e.sniper==true and e.visible==true
                    and e.distance>=3 and e.distance<=45 and not e.controlled then
                    group.anchor_sniper=true
                    worthy=true
                end
                worthy = worthy or M.impact_worthy54(def, s, group)
                    or M.boss_grenade_worthy66(def,group,e,s)
                local emergency_worthy=rescue and M.emergency58_policy
                    and M.emergency58_policy.worthy_impact(def.kind,em,group,e.distance)
                local last=not def.dynamic_slot and num(a.charges,0)<=1
                local replaceable_rock=last and opts.smart_ability_reserve_last~=false
                    and M.replenishing_rock_target(def,e,a)
                local renewal=not worthy and not emergency_worthy and not last and not manual_g65
                    and not urgent_only21 and opts.smart_ability_proactive142~=false
                    and Resource142 and Resource142.cap_pressure(a) and M.renewable_group(def,group)
                worthy=worthy or emergency_worthy or replaceable_rock or renewal
                local tox_fresh=def.kind=="tox" and M.tox_fresh_opportunity11(group,s)
                -- Exact native liquid coverage on every recipient is a
                -- redundancy veto for ordinary use, not proof of damage.
                if def.kind=="tox" and group.total>0 and group.tox_known11==group.total
                    and group.tox_new11==0 then worthy=false end
                local urgent_group21=emergency_worthy or rescue_crisis
                    or (s.ally_danger and group.high>=1 and group.unstaggered>=2)
                    or M.urgent_last_rock14614(def,e,s)
                if (not urgent_only21 or urgent_group21)
                    and (worthy or long_bomb) and (group.unstaggered >= 1 or long_sniper or holy_fire33) then
                    -- Last charge still has a cost; use it for a verified crisis,
                    -- including a boss with additional live combatants.
                    local crisis = M.boss_grenade_worthy66(def,group,e,s)
                        or group.high >= 3 or group.total >= 9
                        or (group.high >= 2 and group.total >= 5)
                        or (group.boss >= 1 and group.total >= 2) or (s.ally_danger and group.high >= 1)
                        or rescue_crisis or elite_pack or boss_pack or direct_daemon_burn
                        or (hp <= 0.4 and group.high >= 2)
                        or (panic and emergency_worthy)
                        -- Single confirmed native sniper threat is worth the
                        -- last Rock; unknown/passive/stale snipers are not.
                        or M.urgent_last_rock14614(def,e,s)
                    -- A final charge normally needs a crisis or an exact
                    -- penance opportunity. A nearly replenished Rock is a
                    -- bounded exception for direct contact with a specialist.
                    local penance_opportunity = penance_focus and
                        (penance_frag or penance_arc or penance_flash or long_bomb or long_sniper)
                    if not (opts.smart_ability_reserve_last ~= false and last and not crisis
                        and not penance_opportunity and not replaceable_rock and not tox_fresh) then
                        -- The pending penance wins over marginal ordinary
                        -- area damage, but a confirmed crisis still wins too.
                        local bonus = (penance_frag and 80 or 0) +
                            (penance_arc and 95 or 0) + (penance_flash and 45 or 0)
                            + (long_bomb and 155 or 0) + (long_sniper and 155 or 0)
                            + (holy_fire33 and 18 or 0)
                        local v = group.high * 4 + group.total +
                            (crisis and 10 or 0) + bonus - e.distance * 0.1
                            + (emergency_worthy and (panic and 245 or 100) or 0)
                            + M.tactical_cluster_bonus(group,rescue)
                            + (penance_frag and (group.soft*3+group.weakened*4) or 0)
                        if not target or v > target.value then
                            target = {unit = e.unit, value = v, enemy = e,
                                group = group, penance_frag = penance_frag,
                                tox_fresh_last11=last and opts.smart_ability_reserve_last~=false
                                    and not crisis and not penance_opportunity and tox_fresh==true,
                                penance_arc = penance_arc, penance_flash = penance_flash,
                                emergency58=emergency_worthy==true,
                                strategy = holy_fire33 and "holy_fire33" or long_bomb and "airburst" or long_sniper and "sniper_40m"
                                    or replaceable_rock and not crisis and not penance_opportunity and "replenishing_rock"
                                    or emergency_worthy and "emergency_near" or renewal and "renewable_group" or nil}
                        end
                    end
                end
            end
        end
        if def.kind=="holy" and not urgent_only21 and not target and not manual_g65
            and s.holy_area49 and finite(s.holy_area49.distance) then
            -- Typed location-only opportunity, with no synthetic enemy row.
            target={area_anchor=s.holy_area49,area_recipient49=s.holy_area49.recipient,value=12,strategy="holy_area_fire49"}
        end
        if target then
            reason, score = target.emergency58 and ("emergency58-"..def.kind)
                or def.kind .. "-valuable-cluster", 55 + target.value
        end
    end
    local rescue_target=beast_rescue_candidate(s,id)
    if rescue_target then
        target=rescue_target;reason="beast-rescue";score=2000+rescue_target.value
    end
    if reason and def.dynamic_slot and tti<=action_budget+.18 and not (def.kind=="dauntless_prayer"
        or def.kind=="dauntless_whip" or reason=="syringe-revive") then score=score-10 end
    if not reason and not def.faith_action and not urgent_only21 and Resource142 and opts.smart_ability_proactive142~=false
        and def.kind~="ranged_stance" and def.weapon~="psyker_force_field" then
        reason,score=Resource142.proactive(def,a,s,economic_near,economic_mid,id)
    end
    if not reason then return nil, "no-useful-opportunity" end
    -- P1 REV2 9 HORDE_CONTEXT_ONLY: a confirmed or arriving horde only breaks
    -- ties between options that already have a current reason. It never
    -- creates a reason, delays an emergency or vetoes anything.
    if (s.horde_rev2=="approaching" or s.horde_rev2=="present") and (def.kind=="shout"
        or def.kind=="stance" or def.kind=="drone" or def.kind=="field" or def.kind=="dauntless_whip"
        or def.kind=="dauntless_banner" or def.kind=="dauntless_buff_drone" or def.kind=="dauntless_prayer"
        or def.kind=="holy") then score=score+3 end
    local focus_id, focus_bonus, confirmable = penance_candidate(s, id, def, opts, target)
    -- The 10-second Chordclaw window requires an identified elite target;
    -- ordinary auto-Claw attempts must not be reported as penance evidence.
    if def.kind == "claw" and not (target and target.penance_combo) then
        focus_id, focus_bonus, confirmable = nil, 0, false
    end
    -- Never spend a target-bound offensive charge on an active boss shield.
    if target and target.enemy and target.enemy.monster == true and not boss_open(target.enemy)
        and (def.throwable or def.quick or def.kind=="claw"
            or def.kind=="target_dash" or def.kind=="item_brain"
            or def.kind=="item_missile") then
        return nil, "boss-shield-reserved96"
    end
    -- The penance objective is an extra priority, never permission to use an unsafe ability.
    -- A verified unfinished penance wins over a merely marginal cooldown
    -- opportunity. The native geometry / readiness / user-control gates stay.
    if target and target.beast_rescue then focus_id,focus_bonus,confirmable=nil,0,false end
    score = score + focus_bonus * (focus_id and 2.0 or 1.0)
    if panic and (def.kind=="team_shout" or def.kind=="stealth"
        or def.kind=="field" or def.kind=="item_shield"
        or def.kind=="item_relic" or def.kind=="peril_shout"
        or def.kind=="item_chain") then
        score=score+140
        reason="emergency58-"..tostring(reason)
    end
    if target and target.enemy and target.enemy.daemonhost_active
        and (def.throwable or def.quick or def.kind=="item_brain" or def.kind=="item_assail") then
        score=score+95 -- only after native geometry/resource/defense validation
    end
    return {
        id = id, def = def, slot = def.slot, kind = def.kind, score = score, reason = reason,
        target = target and target.unit or nil,
        syringe_turn_r7 = target and target.turn_r7==true or nil,
        area_recipient49=target and target.area_recipient49 or nil,
        tox_fresh_last11=target and target.tox_fresh_last11==true or false,
        anchor = target and (target.area_anchor and {x=target.area_anchor.x,y=target.area_anchor.y,z=target.area_anchor.z}
            or target.enemy and {x=target.enemy.x,y=target.enemy.y,z=target.enemy.z}) or nil,
        economy = not urgent_only21 and Resource142 and Resource142.assess and Resource142.assess(def,a,s,economic_near,economic_mid,id) or nil,
        charges_before = a.charges, resource_before = a.resource,
        boss_burst86 = def.kind == "claw" and target ~= nil
            and target.enemy ~= nil and target.enemy.monster == true
            and opts.smart_claw_boss_dps ~= false,
        pool = a.pool, created = s.now, signature = s.signature,
        capped_stance = def.kind=="ranged_stance" and capped_window==true,
        capped_shield = def.kind=="item_shield" and capped_window==true,
        penance_id = focus_id, penance_confirmable = confirmable,
        penance_readback_only19=focus_id and M.penance_links[focus_id].readback_only==true,
        beast_rescue = target and target.beast_rescue or false,
        survival_claw96 = target and target.survival96 == true or false,
        emergency58 = (target and target.emergency58 == true) or
            (panic and (def.kind=="item_chain" or def.kind=="team_shout"
                or def.kind=="peril_shout" or def.kind=="stealth"
                or def.kind=="item_shield" or def.kind=="item_relic")) or false,
        assail_burst = target and target.burst or 1,
        assail_reserve = target and target.assail_reserve,
        assail_last_value = target and target.assail_last_value,
        assail_autotarget = (target and target.assail_autotarget == true) or
            (s.psyker~=nil and target~=nil and (def.kind=="item_brain" or def.kind=="item_chain")) or false,
        strategy = target and target.strategy or nil,
        manual_wielded = manual_g65,
        -- Preserve the throw technique already chosen by the player while G
        -- is manually equipped. Only choose overhand from distance if not
        -- currently aiming in a different native grenade graph.
        throw_mode = (manual_g65 and def.throwable and
            s.weapon_action_name == "action_aim_underhand") and "underhand"
            or (manual_g65 and def.throwable and
                s.weapon_action_name == "action_aim") and "overhand"
            or (target and (target.strategy == "airburst" or
                target.strategy == "sniper_40m" or (def.throwable and target.enemy
                    and finite(target.enemy.distance) and target.enemy.distance >= 12
                    and target.enemy.distance <= 35))) and "overhand" or "underhand",
    }
end

-- Native-safe survival ordering: ONLY score existing fully validated candidates.
-- This cannot create an F/G, bypass readiness, cast while manual input owns a
-- frame, or claim any network/native stagger outcome.
local protective_14608={team_shout=true,shout=true,peril_shout=true,
    stun=true,flash=true,quick_flash=true,taunt=true,item_chain=true,
    item_shield=true,item_relic=true,stealth=true,field=true}
function M.prioritize_survival14608(plans,s)
    if type(plans)~='table' or type(s)~='table' or s.valid~=true
        or s.manual or s.ui or s.busy or s.defense then return 0 end
    local threat=s.native_survival_threat14608
    local confirmed=type(threat)=='table' and threat.evidence=='FRESH_SHARED_CORE_SCANNER'
        and finite(threat.tti) and threat.tti>0 and threat.tti<=1.30
    local lead=s.survival_windup14609
    if not confirmed and (not finite(lead) or lead<=0 or lead>1.30) then return 0 end
    local boosted=0
    for i=1,math.min(#plans,64) do
        local plan=plans[i]
        if type(plan)=='table' and type(plan.score)=='number' and finite(plan.score)
            and protective_14608[plan.kind]==true and plan.def and plan.def.kind==plan.kind then
            local budget=plan.def.budget
            local fits=finite(budget) and budget>=0 and finite(lead) and budget+0.18<lead
            if confirmed or fits then
                local value=confirmed and (threat.tti<=0.5 and 48 or 20) or (s.special_waves14609 and 12 or 8)
                plan.score=plan.score+value
                plan.survival_priority14608=confirmed and 'NATIVE_CONFIRMED_FRESH_DISABLER' or 'TARGETED_WINDUP'
                boosted=boosted+1
            end
        end
    end
    table.sort(plans,function(a,b) return a.score==b.score and a.id<b.id or a.score>b.score end)
    return boosted
end
-- Existing urgent native lanes are selected before ordinary optional work.
-- An ally in danger does not turn every equipped ability into an urgent one.
function M.urgent_candidate21(s,id,def)
    if s.manual_assist_id then return s.manual_assist_id==id end
    if s.beast_caps and s.beast_caps[id] and next(s.beast_caps[id]) then return true end
    local threat=s.native_survival_threat14608
    local native=type(threat)=='table' and threat.evidence=='FRESH_SHARED_CORE_SCANNER'
        and finite(threat.tti) and threat.tti>0 and threat.tti<=1.30
    local lead=s.survival_windup14609
    native=native or (finite(lead) and lead>0 and lead<=1.30)
    local pressure=s.emergency58 and s.emergency58.valid and s.emergency58.rank>=1
    if (native or pressure or s.ally_danger) and protective_14608[def.kind] then return true end
    if (pressure or s.ally_danger) and (def.throwable or def.quick or def.kind=='claw') then return true end
    -- Exact downed-ally and selected sniper protection is already supported
    -- by the native candidate and geometry contracts.
    return def.kind=='rock' and s.ally_danger==true
end
function M.candidates(s, opts, stop19, filter21, urgent_only21)
    opts = opts or {}
    local result, rejected = {}, {}
    if not s or s.valid ~= true or not finite(s.now) or not finite(s.sample_t)
        or s.now - s.sample_t > 0.18 or s.now < s.sample_t then return result, { global = "invalid-or-stale-context" } end
    if opts.smart_abilities_enabled == false then return result, { global = "setting-off" } end
    if s.reloading or s.reload_protected19 then return result,{global="reload-protected19"} end
    if s.busy or s.defense or s.manual or s.ui or s.normal_state ~= true then
        return result, { global = "control-owned-or-unsafe-state" }
    end
    local physical_g = s.weapon_slot == "slot_grenade_ability"
    if physical_g then
        if not s.manual_assist_id then
            return result, { global = "manual-g-native-weapon-unverified" }
        end
    elseif s.weapon_slot ~= "slot_primary" and s.weapon_slot ~= "slot_secondary" then
        return result, { global = "not-on-normal-weapon" }
    end
    for id, a in pairs(s.abilities or {}) do
        if stop19 and stop19() then return {},{global="optional-budget19"} end
        local def = M.snapshot_definition33(s,id)
        if def
            and (not filter21 or filter21(id,def)) then
            if def.class == "psyker" and def.slot == "grenade_ability"
                and opts.smart_psyker_g_auto_v225 == false
                and s.manual_assist_id ~= id then
                rejected[id] = "psyker-auto-G-disabled"
            elseif physical_g and id ~= s.manual_assist_id then
                rejected[id] = "only-current-manual-G-assisted"
            elseif a.ready==true and a.active==false and not M.slot_affinity12(s,id,def) then
                local _,why=M.slot_affinity12(s,id,def)
                rejected[id]=why
            elseif s.weapon_busy == true and s.manual_assist_id ~= id
                and (type(s.ability_parallel)~='table'
                    or s.ability_parallel[id]~=true) then
                -- HOTFIX144: another F's parallel permission never licenses
                -- THIS ability to interrupt the current native weapon action.
                rejected[id] = "ability-weapon-action-incompatible144"
                -- R9: still price it. If this scan would use it now, the
                -- coordinator asks SmartMelee for the next native chain window
                -- instead of losing the ability to a continuous melee chain.
                if not physical_g then
                    local plan = candidate(s, id, a, def, opts,stop19,urgent_only21 and s.manual_assist_id~=id)
                    if plan and finite(plan.score) and (not s.weapon_window_r9 or plan.score>s.weapon_window_r9.score) then
                        s.weapon_window_r9={id=id,score=plan.score}
                    end
                end
            else
                local plan, why = candidate(s, id, a, def, opts,stop19,urgent_only21 and s.manual_assist_id~=id)
                if plan then result[#result + 1] = plan else rejected[id] = why end
            end
        end
    end
    if stop19 and stop19() then return {},{global="optional-budget19"} end
    table.sort(result, function(a, b) return a.score == b.score and a.id < b.id or a.score > b.score end)
    return result, rejected
end

-- HOTFIX10: high-confidence unfinished short-window penances may take the
-- next tactical F/G slot WHEN no ally is in immediate danger. All candidates
-- remain subject to the EXACT SAME native schema, geometry, manual, defense
-- and resource gates in the coordinator. Other penances retain default-first.
function M.merge_default_with_penances(default_plans, penance_plans, open_ids, ally_emergency, stop20)
    local result, defaults, urgent = {}, {}, {}
    local ordinary={}
    for i,plan in ipairs(default_plans or {}) do
        if stop20 and stop20() then return nil end
        local copy={}
        for k,v in pairs(plan) do copy[k]=v end
        ordinary[i]=copy
    end
    default_plans=ordinary
    local matched=false
    for _,plan in ipairs(default_plans or {}) do defaults[plan.id]=plan end
    for _,plan in ipairs(penance_plans or {}) do
        if stop20 and stop20() then return nil end
        if type(plan.penance_id)=="string"
            and type(open_ids)=="table" and open_ids[plan.penance_id]==true
            and plan.def then
            local default=defaults[plan.id]
            if default and default.target==plan.target and default.strategy==plan.strategy then
                default.penance_progress_id=plan.penance_id
                default.penance_readback_only19=plan.penance_readback_only19
                matched=matched or not plan.penance_readback_only19
            elseif plan.penance_confirmable and plan.target then
                local short_window = not ally_emergency and
                    (plan.penance_id=="cryptic_chordclaw_kills_combo"
                        or plan.penance_id=="adamant_cluster_of_enemies_killed_with_grenade")
                if short_window then urgent[#urgent+1]=plan
                else result[#result+1]=plan end
            end
        end
    end
    if stop20 and stop20() then return nil end
    table.sort(urgent, function(a,b) return a.score==b.score and a.id<b.id or a.score>b.score end)
    if stop20 and stop20() then return nil end
    if matched and not ally_emergency then
        table.sort(default_plans,function(a,b)
            local av=(a._learning_rank or a.score)+(a.penance_progress_id and not a.penance_readback_only19 and 12 or 0)
            local bv=(b._learning_rank or b.score)+(b.penance_progress_id and not b.penance_readback_only19 and 12 or 0)
            return av==bv and a.id<b.id or av>bv
        end)
    end
    local final={}
    for _,plan in ipairs(urgent) do final[#final+1]=plan end
    for _,plan in ipairs(default_plans or {}) do final[#final+1]=plan end
    for _,plan in ipairs(result) do final[#final+1]=plan end
    if stop20 and stop20() then return nil end
    return final
end

-- Emergency arbitration applies ONLY to verified tactical candidates already
-- accepted by the normal policy. It never makes an unsafe ability legal.
local emergency_f71 = {
    team_shout = true, stealth = true, item_relic = true,
    peril_shout = true, item_shield = true,
}
function M.prioritize_emergency71(plans, s, opts)
    if type(plans) ~= "table" or #plans < 2 or type(s) ~= "table"
        or type(s.emergency58) ~= "table" or s.emergency58.valid ~= true
        or s.emergency58.rank ~= 2
        or (opts and opts.smart_emergency_defense == false) then
        return plans
    end
    local emergency, other = {}, {}
    for i = 1, #plans do
        local plan = plans[i]
        if plan and plan.emergency58 == true and plan.def
            and plan.def.slot == "combat_ability"
            and emergency_f71[plan.def.kind] == true then
            emergency[#emergency + 1] = plan
        else
            other[#other + 1] = plan
        end
    end
    if #emergency == 0 then return plans end
    for i = 1, #other do emergency[#emergency + 1] = other[i] end
    return emergency
end

-- Finite-state transaction. All outputs describe ordinary input edges; the runtime
-- adapter applies them to the existing HumanInputHandler cache. No looping F/G presses.
function M.activation_input24(def, ability)
    if not def then return nil end
    if def.dynamic_slot then
        local resolved=ability and ability.resolved_definition33
        if not resolved or not def.resolved_id33 or resolved.resolved_id33~=def.resolved_id33
            or resolved.class~=def.class or resolved.slot~=def.slot or resolved.kind~=def.kind
            or resolved.weapon~=def.weapon or resolved.native_item~=def.native_item
            or ability.slot~=def.slot or ability.native_slot24~="slot_"..def.slot
            or ability.native_item_ok~=true or ability.pool~="combat_ability"
            or ability.resource_kind33~="resource" then return nil end
    end
    if def.slot == "pocketable_ability" then
        -- The native slot association is read by the coordinator, not guessed
        -- from a non-existent pocketable_ability_pressed input.
        return ability and ability.native_slot24 == "slot_pocketable_small"
            and ability.native_input_key24 == "wield_4" and "wield_4" or nil
    end
    if def.slot == "combat_ability" or def.slot == "grenade_ability" then
        return def.slot .. "_pressed"
    end
    return nil
end
function M.begin(plan, s)
    if not plan or not plan.def or not s then return nil end
    if plan.def.dynamic_slot then
        local d=M.snapshot_definition33(s,plan.id)
        local a=s.abilities and s.abilities[plan.id]
        if not d or d~=plan.def or not a or a.ready~=true or a.active~=false
            or a.pool~=plan.pool or not finite(a.resource) or not finite(a.resource_payment)
            or a.resource<a.resource_payment then return nil end
    end
    local slot_ok12,_,stamp12=M.slot_affinity12(s,plan.id,plan.def)
    if not slot_ok12 then return nil end
    local tx = {
        _slot_affinity12=stamp12,
        id = plan.id, def = plan.def, target = plan.target, anchor = plan.anchor,
        syringe_turn_r7 = plan.syringe_turn_r7 == true and {} or nil,
        area_recipient49=plan.area_recipient49,
        native_input_key24 = M.activation_input24(plan.def, s.abilities and s.abilities[plan.id]),
        native_slot24 = s.abilities and s.abilities[plan.id] and s.abilities[plan.id].native_slot24,
        strategy = plan.strategy, throw_mode = plan.throw_mode or "underhand",
        tox_fresh_last11=plan.tox_fresh_last11==true,
        signature = s.signature, unit = s.unit,
        input_epoch24 = s.input_epoch, clock_generation24 = s.clock_generation,
        simulation_generation24 = s.simulation_generation,
        previous = (not plan.manual_wielded) and s.weapon_slot or nil,
        manual_wielded = plan.manual_wielded == true,
        phase = plan.manual_wielded and
            (plan.def.throwable and ((s.weapon_action_name or ""):find("aim",1,true)
                and "aim" or "wield") or "item-wield") or "press",
        started = s.now, phase_t = s.now,
        deadline = s.now + (plan.def.kind=="dauntless_banner" and 8 or plan.def.kind == "item_brain" and 10.0 or plan.def.kind == "item_chain" and 10.0 or
            plan.def.kind == "item_missile" and 9.0 or plan.def.kind == "item_relic" and 9.0 or
            plan.def.kind == "item_shield" and 5.5 or
            (plan.def.throwable or plan.def.quick or plan.def.kind == "item_assail" or plan.def.kind == "item_brain"
                or plan.def.kind == "item_chain" or plan.def.kind == "item_missile" or plan.def.kind == "item_inject") and 6.0 or 3.5),
        charges_before = plan.charges_before, resource_before = plan.resource_before,
        pool = plan.pool, reason = plan.reason, penance_id = plan.penance_id,
        capped_stance = plan.capped_stance,
        capped_shield = plan.capped_shield,
        penance_progress_id = plan.penance_progress_id,
        beast_rescue = plan.beast_rescue == true,
        boss_burst86 = plan.boss_burst86 == true,
        survival_claw96 = plan.survival_claw96 == true,
        emergency58=plan.emergency58 == true,
        assail_burst = plan.assail_burst or 1, assail_shots = 0,
        assail_reserve = plan.assail_reserve,
        assail_last_value = plan.assail_last_value,
        native_psyker = s.psyker~=nil,
        assail_autotarget = plan.assail_autotarget == true,
        penance_confirmable = plan.penance_confirmable == true,
        action_observed = false, resource_observed = false,
    }
    -- Hand-equipped Psyker actions may already be charging/channeling. Adopt
    -- that native phase; do not issue G or restart a different charge mode.
    if tx.manual_wielded and s.psyker then
        local name=s.weapon_action_name
        if tx.def.kind=='item_brain' and (name=='action_charge_target_sticky'
            or name=='action_charge_target_lock_on') then
            tx.phase='item-channel'
        elseif tx.def.kind=='item_chain' then
            if name=='action_spread' or name=='action_spread_charged' then
                tx.strategy=name=='action_spread' and 'smite_light' or 'smite_heavy'
                tx.phase='item-channel-release'
                tx.adopted_native_action=true
                tx.adopted_native_start_t=s.weapon_native_start_t
                tx.adopted_native_context_id=s.weapon_native_context_id
                tx.adopted_clock_generation=s.weapon_clock_generation
            elseif name=='action_charge' then
                tx.strategy='smite_heavy';tx.phase='item-charge'
            end
        end
    end
    return tx
end

-- Native identity only: a main-clock offset does not create a new Smite action.
function M.same_adopted_native_next21(tx,ws)
    if not tx or not ws then return false end
    if tx.adopted_clock_generation~=nil and ws.clock_generation~=nil
        and tx.adopted_clock_generation~=ws.clock_generation then return false end
    local previous,current=tx.adopted_native_context_id,ws.action_context_id146
    if finite(previous) and finite(current) then return previous==current end
    previous,current=tx.adopted_native_start_t,ws.action_start_t
    if finite(previous) and finite(current) then return previous==current end
    -- Missing native identity cannot corroborate a NEW owned channel.
    return true
end

local successful = {
    ["native-observed"]=true,["native-auto-use"]=true,["assail-rapid-confirmed"]=true,
    ["native-brain-fired"]=true,["smite-native-channel-completed"]=true,
    ["launcher-native-projectile-confirmed"]=true,["throw-action-observed"]=true,
}
-- NEXT24: a shot starts on FixedFrame, while retry/watchdog durations use MAIN.
-- Compare native identities around the emitted LMB; an older/manual rapid
-- animation, a corrected simulation or spent ammunition alone is not a new shot.
function M.assail_native_shot24(tx, o)
    if not tx or not o or o.action_observed ~= true then return false end
    local sent, started, current = tx.assail_fixed_shot_t24, o.assail_action_t, o.native_fixed_t
    if not finite(sent) or not finite(started) or not finite(current)
        or started < sent - .000001 or started > current + .000001 then return false end
    if tx.assail_clock_generation24 ~= nil
        and tx.assail_clock_generation24 ~= o.clock_generation then return false end
    if tx.assail_simulation_generation24 ~= nil
        and tx.assail_simulation_generation24 ~= o.simulation_generation then return false end
    local before, after = tx.assail_native_context24, o.native_action_context_id
    local old_start = tx.assail_native_start24
    if finite(old_start) and started < old_start then return false end
    if finite(before) and finite(after) then return before ~= after end
    return finite(old_start) and started > old_start + .000001
end
local function done(tx, why, restore)
    tx._before_done_phase = tx.phase
    tx.phase = "done"
    local complete=successful[why]==true and tx.action_observed==true
    return { done = true, why = why, restore = restore == true, completed=complete, inputs = {} }
end

local function exact_item_receipt19(tx)
    local kind=tx.def.kind
    return tx.def.faith_action~=nil or tx.def.throwable or kind=="item_shield" or kind=="item_chain" or kind=="item_brain"
        or kind=="item_relic" or kind=="claw" or kind=="item_quick" or kind=="quick_flash"
        or kind=="drone" or kind=="item_stimm" or kind=="item_inject" or kind=="dauntless_prayer"
        or not tx.def.weapon
end
local function owned_observation18(tx,o)
    return tx.phase~="press" and tx._sa_input_issued==true and o.valid
        and o.unit==tx.unit and o.signature==tx.signature
        and finite(o.now) and o.now>=tx.started and o.now>=(tx.last_observation_t24 or tx.started)
        and tx.input_epoch24==o.input_epoch and tx.clock_generation24==o.clock_generation
        and tx.simulation_generation24==o.simulation_generation
end

function M.settle_native_activation18(tx,o)
    if not owned_observation18(tx,o) then return end
    -- Keep the dedicated missile release/terminal route authoritative.
    if tx.def.kind=="item_missile" then return end
    if exact_item_receipt19(tx) then
        local r=o.native_receipt19
        if not r then return end
        if r.completed~=true then
            if r.precast_cancel38==true then return done(tx,tx.id=="dauntless_holy_grenade"
                and "native-holy-pre-emission-cancel38" or "native-prayer-precast-cancel38",false) end
            if r.lifecycle_settled38==true then
                -- Native action and return are witnessed. A missing effect or
                -- unqualified debit is not a successful activation/attempt.
                tx.action_observed=true
                tx.payment_observed19=r.ability_paid==true
                tx.resource_observed=tx.resource_observed or finite(r.payment_resource_debit) and r.payment_resource_debit>0
                return done(tx,"native-lifecycle-effect-unverified38",false)
            end
            return
        end
        tx.action_observed=true
        tx.payment_observed19=true
        tx.resource_observed=tx.resource_observed or r.warp_paid==true and r.warp_free~=true or r.missile_paid==true
            or r.ability_paid==true and r.ability_free~=true
        local channel=tx.def.kind=="item_brain" or tx.def.kind=="item_chain"
        local restore=channel and o.own_weapon and not o.manual and not o.ui and not o.defense and not o.external_busy
        return done(tx,tx.def.kind=="item_brain" and "native-brain-fired"
            or tx.def.kind=="item_chain" and "smite-native-channel-completed"
            or tx.def.throwable and "throw-action-observed"
            or tx.def.kind=="item_inject" and "native-auto-use" or "native-observed",restore)
    end
    if not o.confirmed_activation18 or not (o.resource_spent or tx.resource_observed) then return end
    tx.action_observed,tx.resource_observed=true,true
    return done(tx,tx.def.throwable and "throw-action-observed"
        or tx.def.kind=="item_inject" and "native-auto-use" or "native-observed",false)
end

local function step(tx, o)
    local out = { inputs = {}, owns = false }
    if not tx or tx.phase == "done" then return { done = true, why = "no-transaction", inputs = {} } end
    local settled=M.settle_native_activation18(tx,o)
    if settled then return settled end
    -- Quick Flash has already entered an uninterruptible native projectile
    -- action. Ordinary weapon clicks may pass through while we observe it.
    -- Equipment requests and defensive takeovers keep their own priority.
    if o.manual and not o.structural_manual18 and not o.ui and not o.defense
        and o.quick_flash_running18 and owned_observation18(tx,o) and o.now<=tx.deadline then
        tx.action_observed=true
        local receipt=o.native_receipt19
        if receipt and receipt.ability_paid then
            tx.payment_observed19=true
            tx.resource_observed=tx.resource_observed or receipt.ability_free~=true
        end
        tx.last_observation_t24=o.now
        return out
    end
    if o.manual then
        -- Manual priority is unchanged. Retain only a prior, independently
        -- correlated ordinary native activation, never a broad resource edge.
        if tx.phase~="press" and tx._sa_input_issued==true and o.owned_native_action24==true
            and o.action_observed==true and finite(o.now) and o.now>=tx.started
            and (not tx.last_observation_t24 or o.now>=tx.last_observation_t24)
            and (tx.input_epoch24==nil or tx.input_epoch24==o.input_epoch)
            and (tx.clock_generation24==nil or tx.clock_generation24==o.clock_generation)
            and (tx.simulation_generation24==nil or tx.simulation_generation24==o.simulation_generation)
            and o.valid and o.unit==tx.unit and o.signature==tx.signature then
            tx.action_observed=true
        end
        return done(tx, "manual-takeover", false)
    end
    if not finite(o.now) or o.now < tx.started
        or (tx.last_observation_t24 and o.now < tx.last_observation_t24) then
        return done(tx, "clock-context-changed24", false)
    end
    tx.last_observation_t24 = o.now
    if (tx.input_epoch24 ~= nil and tx.input_epoch24 ~= o.input_epoch)
        or (tx.clock_generation24 ~= nil and tx.clock_generation24 ~= o.clock_generation)
        or (tx.simulation_generation24 ~= nil and tx.simulation_generation24 ~= o.simulation_generation) then
        return done(tx, "transaction-generation-changed24", false)
    end
    if not o.valid or o.unit ~= tx.unit or o.signature ~= tx.signature then
        return done(tx, "context-or-build-changed", false)
    end
    -- The coordinator has already correlated these observations to the
    -- emitted edge. A defense takeover blocks further inputs, but the
    -- previously observed native transition still belongs to this cast.
    if tx.phase ~= "press" then
        local exact_payment19=exact_item_receipt19(tx) or tx.def.kind=="item_missile"
        if exact_payment19 then
            if o.resource_spent then tx.resource_readback19=true end
            local receipt=o.native_receipt19
            if receipt and (receipt.warp_paid or receipt.ability_paid or receipt.missile_paid) then
                tx.payment_observed19=true
                if receipt.warp_paid and not receipt.warp_free
                    or receipt.missile_paid and not receipt.missile_free
                    or receipt.ability_paid and not receipt.ability_free then tx.resource_observed=true end
            end
        elseif o.resource_spent then tx.resource_observed=true end
        if o.action_observed and (tx.def.kind ~= "item_assail"
            or tx.phase ~= "assail-rapid-verify" or M.assail_native_shot24(tx,o)) then
            tx.action_observed = true
        end
    end
    local after_release48=tx.def.throwable and (tx.phase=="wait-throw" or tx.phase=="return-native")
    if o.ui or o.external_busy or o.defense then
        return done(tx, "preempted", tx.def.throwable and not o.ui and not after_release48)
    end
    local exact_receipt=o.native_receipt19
    local native_terminal_wait=tx.phase=="observe" and exact_receipt and exact_receipt.activation19
        and exact_receipt.native_running==true and finite(exact_receipt.native_end_fixed)
        and finite(o.native_fixed_t) and o.native_fixed_t<=exact_receipt.native_end_fixed
    -- No extra input ownership while a finite, exactly owned native action
    -- is still running beyond the generic polling interval.
    if o.now > tx.deadline and not native_terminal_wait then
        return done(tx,after_release48 and "native-throw-settlement-timeout48" or "watchdog",
            tx.def.throwable and not after_release48)
    end
    if not o.schema_ok then return done(tx, "input-schema-missing", tx.def.throwable and tx.phase ~= "press" and not after_release48) end
    if tx.phase == "press" then
        if not o.ready or o.native_start_allowed==false or not o.opportunity or o.geometry_ok ~= true then return done(tx, "preflight-veto", false) end
        local activation24 = tx.native_input_key24 or M.activation_input24(tx.def)
        if not activation24 then return done(tx, "native-input-unresolved24", false) end
        out.inputs[activation24] = true
        -- A native tap leaves the alias released while the wield animation
        -- chains into aim. No second F/G, simulated placement or LMB.
        if tx.def.faith_action=="place_predicted_unit" then
            out.inputs[tx.def.slot.."_hold"]=false
        end
        if tx.def.hold_release or tx.def.kind == "item_shield" then
            out.inputs[tx.def.slot .. "_hold"] = true
        end
        out.owns = true
        -- Native quick Flash and Zealot knives fire from the CURRENT weapon
        -- on a single G edge. They never equip a grenade-slot weapon.
        tx.phase = tx.def.kind=="dauntless_syringe" and "item-wield" or tx.def.throwable and "wield" or
            ((tx.def.quick and tx.def.kind ~= "quick_flash") or tx.def.kind == "item_inject") and "item-wield" or
            tx.def.kind == "item_shield" and "item-wield" or
            (tx.def.kind == "item_assail" or tx.def.kind == "item_brain"
                or tx.def.kind == "item_chain" or tx.def.kind == "item_missile") and "item-wield" or
            tx.def.hold_release and "release" or "observe"
        tx.phase_t = o.now
        return out
    end
    -- Item abilities are actual weapon actions. Only the checked source-game
    -- item templates are allowed. No camera turn and no unverified action graph.
    if tx.phase=="item-wield" and tx.def.kind=="dauntless_syringe" then
        local r=o.native_receipt19
        -- R7: a camera turn onto the chosen ally needs a little longer.
        local turning=type(tx.syringe_turn_r7)=="table" and not tx.syringe_turn_r7.released
        if o.now-tx.phase_t>(tx.syringe_turn_r7 and 1.8 or 1.2) then
            return done(tx,"ally-aim-timeout",o.own_weapon==true)
        end
        if not o.own_weapon or not r or not r.native_running
            or (r.last_name~="action_aim_close" and r.last_name~="action_aim_lunge") then return out end
        if not o.syringe_target143 then return out end
        -- Another ally crossing the ray during the turn is not a refusal.
        if turning and o.syringe_target143~=tx.target then return out end
        if not o.ready or not tx.target or o.syringe_target143~=tx.target then
            return done(tx,"ally-no-longer-eligible",true)
        end
        tx.phase="observe";tx.phase_t=o.now
        out.inputs.action_one_pressed=true;out.owns=true
        return out
    end
    if tx.phase == "item-wield" then
        if not o.own_weapon then
            if o.now - tx.phase_t > 1.2 then return done(tx, "item-equip-unconfirmed", false) end
            if tx.def.kind == "item_shield" then
                out.inputs[tx.def.slot .. "_hold"] = true
                out.owns = true
            end
            return out
        end
        if not o.wield_ready then
            if tx.def.kind == "item_shield" then
                out.inputs[tx.def.slot .. "_hold"] = true
                out.owns = true
            end
            return out
        end
        if tx.def.quick then
            if not o.quick_ready or not o.opportunity or not o.geometry_ok then
                if o.now - tx.phase_t >= 1.7 then return done(tx, "quick-action-not-verified", false) end
                return out
            end
            out.inputs.action_one_pressed = true
            out.owns = true
            tx.phase, tx.phase_t = "observe", o.now
            return out
        elseif tx.def.kind == "item_inject" then
            -- Native broker syringe has auto_use=true, so use_self is triggered
            -- by the FALSE action_one_pressed state on wield. Do not click LMB.
            if not o.inject_ready then
                if o.now - tx.phase_t >= 1.7 then return done(tx, "inject-graph-not-verified", false) end
                return out
            end
            tx.phase, tx.phase_t = "observe", o.now
            return out
        elseif tx.def.kind == "item_shield" then
            if o.opportunity == false and o.now-tx.phase_t >= .25 then
                -- A temporary native wield never licenses an obsolete placement.
                -- Restore only a mod-owned slot; no physical input is stolen.
                return done(tx, "shield-no-longer-useful135", true)
            end
            if not o.opportunity or not o.item_aim_ready or not o.release_safe or not o.geometry_ok then
                if o.now - tx.phase_t > 1.7 then return done(tx, "shield-placement-unsafe", false) end
                out.inputs[tx.def.slot .. "_hold"] = true
                out.owns = true
                return out
            end
            out.inputs[tx.def.slot .. "_hold"] = false
            out.owns = true
        elseif tx.def.kind == "item_assail" then
            -- can_use_ability() may become FALSE after G equipped the weapon:
            -- it is only a pre-equip gate, never a second post-equip requirement.
            -- Check actual native charge pool and current geometry instead.
            if not o.opportunity or not o.geometry_ok or not o.assail_safe
                or not finite(o.assail_charges) or o.assail_charges<(tx.assail_reserve==true and 2 or 1) then
                return done(tx, "assail-wield-target-or-charge-lost", true)
            end
            -- Hold a short, bounded native aim correction BEFORE either input
            -- mode. Without this gate a correct target selection could still
            -- launch a shard into the wrong direction.
            if o.assail_aim_ready == false then
                if o.now-tx.phase_t>.85 then
                    return done(tx,"assail-native-aim-timeout",true)
                end
                return out
            end
            if tx.strategy == "assail_aimed" then
                out.inputs.action_two_pressed = true
                out.inputs.action_two_hold = true
                tx.phase,tx.phase_t = "assail-aim",o.now
                out.owns = true
                return out
            end
            out.inputs.action_one_pressed = true
            out.owns = true
            tx.assail_shots=1
            tx.assail_previous_charges=o.assail_charges
            tx.assail_last_shot=o.now
            tx.phase,tx.phase_t="assail-rapid-verify",o.now
            return out
        elseif tx.def.kind == "item_brain" then
            if o.psyker_aim_ready==false then return out end
            if not o.opportunity or not o.geometry_ok or not o.safe_peril then
                return done(tx, "brain-target-or-peril-lost", true)
            end
            out.inputs.action_one_hold = true
            if o.brain_precharging then out.inputs.action_two_hold=true end
            tx.phase, tx.phase_t = "item-channel", o.now
            out.owns = true
            return out
        elseif tx.def.kind == "item_chain" then
            if o.psyker_aim_ready==false then return out end
            -- HOTFIX58: same native post-equip rule as the working Assail path:
            -- can_use_ability can be false AFTER G was accepted and weapon equipped.
            -- Recheck actual wield, visible target, current Peril and geometry.
            if not o.opportunity or not o.geometry_ok or not o.safe_peril then
                return done(tx, "smite-target-or-peril-lost", true)
            end
            if tx.strategy=="smite_light" then
                out.inputs.action_one_pressed=true
                out.inputs.action_one_hold=true
                tx.phase,tx.phase_t="item-channel-release",o.now
            else
                out.inputs.action_two_hold = true
                tx.phase, tx.phase_t = "item-charge", o.now
            end
            out.owns = true
            return out
        elseif tx.def.kind == "item_missile" then
            -- Native shoot_charge starts on action_one_pressed, NOT on hold.
            -- can_use_ability() may return false once G has equipped the item.
            if not o.opportunity or not o.geometry_ok or not o.release_safe then
                return done(tx, "launcher-target-or-safety-lost", true)
            end
            out.inputs.action_one_pressed = true
            out.inputs.action_one_hold = true
            tx.phase, tx.phase_t = "item-charge", o.now
            out.owns = true
            return out
        else
            return done(tx, "unknown-item-mode", false)
        end
        tx.phase, tx.phase_t = "observe", o.now
        return out
    end
    if tx.phase == "assail-aim" then
        if not o.own_weapon or not o.opportunity or not o.geometry_ok or not o.assail_safe
            or not finite(o.assail_charges) or o.assail_charges<(tx.assail_reserve==true and 2 or 1) then
            return done(tx, "assail-aim-aborted", o.own_weapon)
        end
        if o.now - tx.phase_t > (o.assail_zoom_timeout or .9) then return done(tx,"assail-zoom-not-confirmed",true) end
        out.inputs.action_two_hold = true
        out.owns = true
        -- Wait for the game to enter the native zoom state before LMB.
        if o.assail_zoom_ready and o.assail_aim_ready ~= false and o.now - tx.phase_t >= .09 then
            out.inputs.action_one_pressed = true
            if tx.native_psyker then
                tx.assail_shots=1;tx.assail_previous_charges=o.assail_charges
                tx.assail_last_shot=o.now
                tx.phase,tx.phase_t='assail-rapid-verify',o.now
            else
                tx.phase,tx.phase_t = "observe",o.now
            end
        end
        return out
    end
    if tx.phase == "assail-rapid-verify" then
        if not o.own_weapon then return done(tx,"assail-weapon-switched",false) end
        if tx.native_psyker and tx.strategy=='assail_aimed' then
            out.inputs.action_two_hold=true;out.owns=true
        end
        local spent = finite(o.assail_charges) and finite(tx.assail_previous_charges)
            and o.assail_charges < tx.assail_previous_charges
        local action = M.assail_native_shot24(tx,o)
        if action then tx.assail_shot_confirmed145=true end
        if spent then tx.assail_shot_cost_observed=true end
        -- Keep the per-shot fire acknowledgement across the native idle gap.
        -- action_rapid_left chains at .9 although its total_time is .8; checking
        -- only the currently visible action loses the acknowledgement at idle.
        if tx.assail_shot_confirmed145 and tx.assail_shot_cost_observed then
            tx.action_observed=true
            tx.resource_observed=true
            local repeat_safe = o.opportunity and o.geometry_ok and o.assail_safe
                and o.assail_aim_ready ~= false
                and o.release_safe and o.now - tx.assail_last_shot >= .20
                and finite(o.assail_charges) and o.assail_charges >= (tx.assail_reserve==false and 1 or 2)
                and tx.assail_shots < tx.assail_burst
            if repeat_safe then
                -- Never force a repeat while the native action is still busy.
                if o.assail_repeat_ready then
                    out.inputs.action_one_pressed=true
                    out.owns=true
                    tx.assail_shots=tx.assail_shots+1
                    tx.assail_previous_charges=o.assail_charges
                    tx.assail_last_shot=o.now
                    tx.assail_shot_confirmed145=false
                    tx.assail_shot_cost_observed=false
                    tx.phase_t=o.now
                end
                if o.now-tx.assail_last_shot > (o.assail_repeat_timeout or 1.5) then
                    return done(tx,"assail-native-repeat-timeout",true)
                end
                return out
            end
            if tx.assail_shots >= tx.assail_burst or not o.opportunity or not o.geometry_ok
                or not o.assail_safe or not o.release_safe or not finite(o.assail_charges)
                or o.assail_charges<(tx.assail_reserve==false and 1 or 2) then
                return done(tx,"assail-rapid-confirmed",true)
            end
            if o.now - tx.assail_last_shot > (o.assail_repeat_timeout or 1.5) then
                return done(tx,"assail-native-repeat-timeout",true)
            end
            return out
        end
        if o.now - tx.assail_last_shot > (o.assail_fire_timeout or .9) then
            return done(tx,"assail-rapid-unconfirmed",true)
        end
        return out
    end
    if tx.phase == "item-channel-terminal19" then
        -- Release only our own synthetic holds; never replay a channel or
        -- restore a weapon before its native terminal. Missing evidence is UNKNOWN.
        if o.native_receipt19 and o.native_receipt19.terminal then
            return done(tx,"channel-terminal-unqualified19",o.own_weapon)
        end
        if not o.own_weapon then return done(tx,"channel-owner-retired19",false) end
        if o.now-tx.phase_t>(o.channel_timeout or 6.0) then
            return done(tx,"channel-terminal-unconfirmed19",false)
        end
        return out
    end
    if tx.phase == "item-channel" then
        if o.item_fire_observed or o.native_receipt19 and o.native_receipt19.started then
            tx.phase,tx.phase_t="item-channel-terminal19",o.now
            for key in pairs(tx.held_inputs145 or {}) do out.inputs[key]=false end
            return out
        end
        if not o.own_weapon or not o.opportunity or not o.safe_peril or not o.geometry_ok
            or o.now - tx.phase_t >= (o.channel_timeout or 6.0) then
            return done(tx, "brain-channel-stopped", o.own_weapon)
        end
        out.inputs.action_one_hold = true
        if o.brain_precharging then out.inputs.action_two_hold=true end
        out.owns = true
        return out
    end
    if tx.phase == "item-charge" then
        if not o.own_weapon or not o.opportunity or not o.safe_peril or not o.geometry_ok
            or o.now - tx.phase_t >= (o.charge_timeout or 5.0) then
            return done(tx, tx.def.kind == "item_missile" and "launcher-charge-unconfirmed"
                or "channel-stopped", o.own_weapon)
        end
        out.owns = true
        if tx.def.kind == "item_chain" then
            out.inputs.action_two_hold = true
            if o.item_charge_ready then
                out.inputs.action_one_pressed = true
                out.inputs.action_one_hold = true
                tx.phase, tx.phase_t = "item-channel-release", o.now
            end
        elseif tx.def.kind == "item_missile" then
            -- Release the owned hold once the native backblast starts.
            -- Its automatic chain owns the actual projectile action.
            if o.item_blast_ready then
                tx.missile_blast_seen = true
                out.inputs.action_one_hold = false
                tx.phase, tx.phase_t = "item-channel-release", o.now
            else
                out.inputs.action_one_hold = true
            end
        else
            return done(tx, "unsupported-item-charge", o.own_weapon)
        end
        return out
    end
    if tx.phase == "item-channel-release" then
        if tx.def.kind=="item_chain" then
            -- The native action_spread_charged is a CONTINUOUS Smite stream.
            -- Merely observing the first firing action is NOT the end of the cast.
            -- Keep physical LMB+RMB holds only while peril and the real target
            -- remain safe. Never modify warp charge or override manual input.
            if o.item_fire_observed then tx.chain_fire_confirmed=true end
            if o.channel_continuation_observed then tx.chain_continuation_confirmed=true end
            local age=o.now-tx.phase_t
            local minimum=tx.chain_fire_confirmed and .60 or 0
            if not o.own_weapon or not o.safe_peril or not o.geometry_ok
                or (not o.opportunity and age>=minimum)
                or (o.smite_native_model and not o.smite_continue)
                or age >= (o.smite_native_model and 6 or (tx.emergency58 and 2.20 or 1.40)) then
                if tx.chain_fire_confirmed or tx.chain_continuation_confirmed
                    or o.native_receipt19 and o.native_receipt19.started then
                    tx.phase,tx.phase_t="item-channel-terminal19",o.now
                    for key in pairs(tx.held_inputs145 or {}) do out.inputs[key]=false end
                    return out
                end
                return done(tx,"smite-channel-unconfirmed",o.own_weapon)
            end
            out.inputs.action_one_hold=true
            if tx.strategy~="smite_light" then out.inputs.action_two_hold=true end
            out.owns=true
            return out
        end
        if tx.def.kind == "item_missile" then
            -- Charging and resource changes are NOT proof of a projectile.
            -- A confirmed shot requires the exact native shoot_projectile action.
            local receipt=o.native_receipt19
            if tx.missile_blast_seen and receipt and receipt.missile_dispatch then
                tx.missile_emission19=true;tx.action_observed=true
                if receipt.missile_paid then
                    tx.payment_observed19=true
                    if not receipt.missile_free then
                        tx.missile_resource_change_seen=true;tx.resource_observed=true
                    end
                end
            end
            if receipt and receipt.terminal then
                return done(tx,receipt.completed and "launcher-native-projectile-confirmed"
                    or "launcher-terminal-payment-unknown19",false)
            end
            -- Once released, do not replay LMB or cancel on a lost aim target.
            -- The native 1.45 s unwield chain can outlast the old 1.1 s shot
            -- observation window. The existing overall transaction watchdog
            -- bounds the passive terminal wait; no additional input is issued.
            if tx.missile_blast_seen and o.item_fire_observed then tx.missile_local_poll19=true end
            if tx.missile_emission19 or tx.missile_local_poll19 then
                -- A polled successor only keeps the passive wait alive; it
                -- cannot certify callback debit or terminal settlement.
                if not o.own_weapon and not receipt then
                    return done(tx,"launcher-terminal-receipt-unknown19",false)
                end
                return out
            end
            if o.resource_spent then tx.missile_resource_edge19=true end
            if not o.own_weapon or o.now - tx.phase_t >= 1.1 then
                return done(tx, tx.missile_resource_edge19
                    and "launcher-resource-changed-shot-unverified"
                    or "launcher-projectile-unconfirmed", o.own_weapon)
            end
            -- The release edge was committed on the owned backblast frame.
            -- Observe subsequent native work without replaying that edge.
            return out
        end
        if not o.own_weapon or not o.safe_peril or o.item_fire_observed
            or o.now - tx.phase_t >= .85 then
            return done(tx, "native-channel-stop", o.own_weapon)
        end
        out.owns = true
        return out
    end
    -- Native aim/release graph: F goes down once, is held at least 0.08s,
    -- then receives a single release edge. Never synthesize RMB cancel.
    if tx.phase == "release" then
        out.owns = true
        if o.now - tx.phase_t < 0.10 then
            out.inputs[tx.def.slot .. "_hold"] = true
        else
            out.inputs[tx.def.slot .. "_hold"] = false
            tx.phase, tx.phase_t = "observe", o.now
        end
        return out
    end
    -- Once a quick-tap is committed, do not force an RMB cancel or wield change:
    -- observe native acknowledgement only and keep manual/defensive inputs untouched.
    if tx.phase == "observe" then
        if o.sequence_interrupted then return done(tx,"native-sequence-interrupted145",false) end
        local settling = tx.def.kind == "field" and 0.5 or tx.def.kind == "shout" and 0.7
            or tx.def.kind == "stance" and 1.05 or tx.def.kind == "drone" and 1.25 or 0.9
        local native_settled=o.owned_native_terminal18==true and tx.resource_observed==true
        local stamped=tx._sa_native_stamp24
        local needs_receipt=tx.def.kind=="quick_flash" or tx.def.kind=="item_inject"
            or tx.def.kind=="drone" or tx.def.kind=="item_stimm"
            or exact_item_receipt19(tx)
            or stamped and stamped.ordinary==true
        if not needs_receipt and tx.action_observed and not o.native_busy
            and (native_settled or o.now - tx.phase_t >= settling) then
            return done(tx, "native-observed", o.own_weapon and
                (tx.def.quick or tx.def.kind == "item_inject" or tx.def.kind == "item_assail" or tx.def.kind == "item_brain"
                    or tx.def.kind == "item_chain" or tx.def.kind == "item_missile"))
        end
        -- Relic's native wield + 3.666s channel exceeds the ordinary poll
        -- deadline. Retain the existing transaction watchdog, not a guessed
        -- success or artificial 2.8s channel cancellation.
        if tx.def.kind~="item_relic" and not native_terminal_wait
            and o.now - tx.phase_t > 2.8 and (not tx.action_observed or needs_receipt) then
            return done(tx, "unconfirmed", o.own_weapon and (tx.def.kind=="dauntless_syringe" or (tx.def.quick and tx.def.kind~="quick_flash")
                or tx.def.kind == "item_inject" or tx.def.kind == "item_assail"
                or tx.def.kind == "item_brain" or tx.def.kind == "item_chain"))
        end
        return out
    end
    if tx.phase == "wield" then
        if o.own_weapon then
            if o.wield_ready then
                tx.phase, tx.phase_t = "aim", o.now
                if tx.throw_mode == "overhand" then
                    out.inputs.action_one_pressed = true
                    out.inputs.action_one_hold = true
                else
                    out.inputs.action_two_pressed = true
                    out.inputs.action_two_hold = true
                end
                out.owns = true
            end
            if o.now-tx.phase_t>1.5 then return done(tx,"native-wield-readiness-timeout48",true) end
        elseif o.now - tx.phase_t > 1.5 then return done(tx, "equip-unconfirmed", false) end
        return out
    end
    if tx.phase == "aim" then
        if not o.own_weapon then return done(tx, "weapon-changed", false) end
        if not o.opportunity then return done(tx, "opportunity-gone", true) end
        if o.now - tx.phase_t > 2.0 then return done(tx, "aim-timeout", true) end
        if tx.throw_mode == "overhand" then
            out.inputs.action_one_hold = true
        else
            out.inputs.action_two_hold = true
        end
        out.owns = true
        if o.aim_ready then
            if not o.release_safe then return done(tx, "release-defense-window47", true) end
            -- The geometry can change while ActionHandler is still preparing.
            -- Keep the current hold until the native chain can consume the release.
            if o.throw_release_legal ~= true then return out end
            if not o.geometry_ok then return done(tx, "release-native-geometry47", true) end
            -- A real native aim may already reserve a charge. Do not require a second
            -- independent charge for that same transaction; native action validation wins.
            -- G can be reported 'not ready' once the native grenade is reserved
            -- for throw; do not recheck pre-equip can_use_ability() here.
            -- Native can_use_ability may turn false as soon as G equips/reserves
            -- the physical grenade, even for an AUTO throw. Native action,
            -- charge pool and ballistic geometry are the authoritative gates.
            if not o.own_weapon and not o.ready and not tx.resource_observed then
                return done(tx, "resource-unavailable", true) end
            if tx.throw_mode == "overhand" then
                out.inputs.action_one_hold = false
            else
                out.inputs.action_one_pressed = true
            end
            tx.throw_release_t=o.now
            -- Capture the same native weapon_action clock/context which the
            -- later observed action must demonstrably change. Neither value
            -- is compared to Lua wall/gameplay time.
            tx.throw_release_native_start_t=o.native_action_start_t
            tx.throw_release_native_context_id=o.native_action_context_id
            tx.phase, tx.phase_t = "wait-throw", o.now
        end
        return out
    end
    if tx.phase == "wait-throw" then
        local receipt=o.native_receipt19
        if o.throw_observed or receipt and receipt.kind=="throw_grenade" and receipt.started then
            tx.action_observed=true
            tx.phase,tx.phase_t="return-native",o.now
            -- The release edge has been consumed. Do not retain an input
            -- after native action ownership has moved on.
            if tx.throw_mode~="overhand" then out.inputs.action_two_hold=false end
        elseif o.now-tx.phase_t>0.6 then
            -- No observed throw: only the existing exact native aim-cancel
            -- route may recover the item. Never repeat the release edge.
            return done(tx,"throw-start-unconfirmed48",o.own_weapon==true)
        elseif not o.own_weapon then
            return done(tx,"throw-owner-changed48",false)
        elseif tx.throw_mode~="overhand" then
            out.inputs.action_two_hold=true
            out.owns=true
        end
        return out
    end
    if tx.phase == "return-native" then
        -- Native dispatch/payment and exact previous-weapon return are
        -- separately witnessed by settlement19, including on the next frame.
        -- No speculative re-equip after dispatch; the watchdog bounds waiting.
        local receipt=o.native_receipt19
        if receipt and receipt.rejected then return done(tx,"native-throw-receipt-rejected48",false) end
        return out
    end
    return done(tx, "unknown-phase", false)
end
function M.step(tx,o)
    local out=step(tx,o)
    if not tx then return out end
    if not out.done and tx.def.kind == "item_assail"
        and tx.phase == "assail-rapid-verify" and out.inputs.action_one_pressed == true then
        tx.assail_fixed_shot_t24 = o.native_fixed_t
        tx.assail_native_start24 = o.native_action_start_t
        tx.assail_native_context24 = o.native_action_context_id
        tx.assail_clock_generation24 = o.clock_generation
        tx.assail_simulation_generation24 = o.simulation_generation
    end
    tx.held_inputs145=tx.held_inputs145 or {}
    if out.done then
        for key in pairs(tx.held_inputs145) do
            local aim=key=="action_one_hold" and tx.def.throwable and tx.throw_mode=="overhand"
                and tx.throw_release_fixed25==nil and tx._sa_grenade_aim18
            local shield=key=="combat_ability_hold" and tx.def.kind=="item_shield"
                and tx._sa_shield_release18==nil and tx._sa_shield_aim18
            local context=aim and aim.aim_context or shield and shield.context
            local start=aim and aim.aim_start or shield and shield.start
            if context~=nil and context==o.native_action_context_id and start==o.native_action_start_t then
                -- The existing native cancel writer alone can settle a
                -- same-generation positive HOLD that would otherwise fire.
                out.inputs[key]=nil
            else
                out.inputs[key]=false
            end
        end
        tx.held_inputs145={}
    else
        for key,value in pairs(out.inputs or {}) do
            if key:sub(-5)=="_hold" then tx.held_inputs145[key]=value==true or nil end
        end
    end
    return out
end
return M
