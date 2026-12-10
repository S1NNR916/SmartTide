# MELEE03-IMPACT-EFFECT

Class: PRODUCTION; priority: P2; batch: DEV_33

Native ExplodeOnImpactCooldown class triggers a conditional first-hit explosion (and optional one additional armored/super_armor explosion); existing action_features calls Action.explosion_template only on actions and never resolves class-level tweak, so native explosion value and its once-per-activation state are absent from actual special comparison.

Requirements: 1, 2, 5, 9, 10, 12, 21, 22, 23, 24, 44, 47.

Read `MELEE03-IMPACT-EFFECT.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Resolve actual class and action_settings.weapon_special_tweak_data or live weapon class tweak, use native explosion_template including item-resolved effective radii/close/outer profile and native static power. Do not mutate or call native Explosion.create_explosion. In action_features retain immutable action-only feature cache; do not cache target/buff-dependent explosion or infer a constant +AoE bonus.

2. In Engine.project and choose, use projected first qualifying living enemy contact and native count1; conditional additional armored/super_armor contact only with current exact keyword and unused extra flag. Keep bounded conservative source-backed exposure and use native scalar DamageCalculation for known eligible close/outer targets only; native hit location/obstruction and actual explosion receipt remain later evidence. Unknown target coverage = unknown, not guaranteed target damage. Do not award extra explosion for every armored contact or after first native activation ends.

3. Share activation/exit/expiry and recovery state with existing M01-COOLDOWN and MELEE01-SNAPSHOT; select actual activation node and combo root through MELEE01-ORDERED-BRANCH. In activation_marginal compare same target frontier and horizon including real activation cost .75/.85 chain and cooldown opportunity, not fixed generic bonus. Current actual admission remains charge gate; do not turn off current mode on target replacement or use Crusher/Thunderhammer-specific disorientation path.

4. Extend activation_marginal and Engine.project shared effect forecast; pass exact action/tweak and observed native slot/buff context, preserve executor and native class receipt.

## Provenance
- BATCH_MELEE_03_IMPLEMENTATION_UNITS.json
- BATCH_MELEE_04_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.

## Additive gameplay follow-up - B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206

- C PARTIAL_SOURCE: Compare complete useful native legal special versus ordinary action including preparation, resource and timing cost. Modest repeatable gain can justify unmetered, cooldown-only or quickly recovered special. Distinguish persistent mode, hit/kill-earned, slowly recovering finite, passive-benefit, Peril and timed primer/conditional contact families. Never spend unknown or missing resource. Preserve Arc persistent mode, no unnecessary toggles; exact activation and commit balance. Preserve both Force Greatsword marks known-zero native low tier, evaluate single/multi-target value without highest-tier requirement. Preserve manual/defense and exact powered action/contact/settlement.
- D PENDING_SOURCE: Both dual_shivs_p1_m1/m2 actual native ordered action graphs, first legal conditional branch, left/right and offhand sweep, native timing, multi-contact, armor/hit-zone, current resource, legal throw/special/push continuation and interruption. Compare complete useful bounded sequences, preserve useful existing legal chain, no fixed universal combo or unbounded search. Preserve DEV_13 throw-versus-melee. Exact native action/generation/contact learning attribution only; unmatched client reports remain unmatched. Shared 3 ms.

Full evidence, exact scope and implementation disposition: `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. All prior contracts remain binding.
