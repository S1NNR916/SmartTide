# MELEE02-HIT-MASS

Class: PRODUCTION; priority: P2; batch: DEV_31

Native ActionSweep applies action_armor_hit_mass_mod per hit using resolved armor. Engine.measure_target scales secondary geometric probability by profile cleave only and Engine.project independently scores up to three victims; no action_armor_hit_mass_mod consumer exists in SmartMelee production. Thus two same-profile native actions with different armor mass modifiers are not compared on correct carry-through; a real remaining modeling gap, not evidence of actual extra hits.

Requirements: 1, 2, 5, 9, 10, 12, 21, 22, 23, 24, 44, 47.

Read `MELEE02-HIT-MASS.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Use existing native action damage/profile selection and source-backed scalar state; add per-action/target mass projection inside existing Engine.project via decision_plan API, not global cache. Native ActionSweep._calculate_max_hit_mass uses max(DamageProfile.max_hit_mass attack, impact), lerp, power, charge, buffs and crit/infinite-cleave gates; preserve semantics. Read actual target_hit_mass and resolved armor for same known zone and weakspot hypothesis; multiply by action.action_armor_hit_mass_mod[armor] or 1. Use only currently valid unit/extension snapshot and finite values; known native infinite cleave is distinct from missing.

2. For ordered/known possible contact sequence, accumulate consumed mass. Current hit remains included when threshold crossed; stop subsequent projected contacts when accumulated >= native max OR armor/breed abort applies, independent of mass. Apply native abort profile selection from existing contact-forecast correction if available. Preserve native damage target indices, distinct body/head hypotheses and conservative estimates where actual overlap order unknown. If order/zone/crit cannot be established, retain bounded uncertainty, no artificial extra hit or unconditional drop based on distance order. Do not confuse mass multiplier with damage multiplier.

3. For P2 M1 use actual action_left_light .25 armored/.1 super and action_right_light .5/.1; M2 action_right_light .5/.1, action_left_light_2 .25/.1; M3 action_right_light_2 .25/.1. All three special_2 .75 super only. Derive fields from action object, not weapon table of constants; no global armor override. Keep same native reach/LOS and existing duplicate-unit exclusion.

4. Ensure memo key includes selected action and resolved charge/zone/armor/buff snapshot; bounded optional budget, conservative existing fallback on absent mass evidence. Do not call native Attack.execute or retain live references across callbacks.

5. Existing per-target frontier calls shared native hit mass evaluator with exact selected action and armor, projected remaining mass in order; mode comparison uses same evaluator.

## Provenance
- BATCH_MELEE_02_IMPLEMENTATION_UNITS.json
- BATCH_MELEE_04_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.
