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

## Additive gameplay follow-up - B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206

- C PARTIAL_SOURCE: Compare complete useful native legal special versus ordinary action including preparation, resource and timing cost. Modest repeatable gain can justify unmetered, cooldown-only or quickly recovered special. Distinguish persistent mode, hit/kill-earned, slowly recovering finite, passive-benefit, Peril and timed primer/conditional contact families. Never spend unknown or missing resource. Preserve Arc persistent mode, no unnecessary toggles; exact activation and commit balance. Preserve both Force Greatsword marks known-zero native low tier, evaluate single/multi-target value without highest-tier requirement. Preserve manual/defense and exact powered action/contact/settlement.
- D PENDING_SOURCE: Both dual_shivs_p1_m1/m2 actual native ordered action graphs, first legal conditional branch, left/right and offhand sweep, native timing, multi-contact, armor/hit-zone, current resource, legal throw/special/push continuation and interruption. Compare complete useful bounded sequences, preserve useful existing legal chain, no fixed universal combo or unbounded search. Preserve DEV_13 throw-versus-melee. Exact native action/generation/contact learning attribution only; unmatched client reports remain unmatched. Shared 3 ms.

Full evidence, exact scope and implementation disposition: `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. All prior contracts remain binding.
