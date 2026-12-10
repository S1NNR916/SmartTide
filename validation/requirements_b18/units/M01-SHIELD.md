# M01-SHIELD

Class: PRODUCTION; priority: P1; batch: DEV_08

WeaponSpecialBlockCharges projected state does not follow native across-action transition; powermaul_shield_p1_m1, powermaul_shield_p1_m2

Requirements: 1, 2, 9, 10, 12.

Read `M01-SHIELD.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Native shout debit in action_weapon_shout.lua:139-157. Maintain projected available native block charges and active/expiry across selected actions. Only actual native block/passive read grants usable charge; no debit on ordinary sweep. For powered shout apply the action cost/ignore_activation_charges, then active depletion/retirement as native class dictates.

2. Seed live state in runtime_special_state/build_plan; update copied projected branch at the corresponding native event in Engine.choose. Preserve legal native graph and actual executor. Retire on real generation change, never target change.

3. Use existing planner and special semantics only; do not add a competing trigger.

## Provenance
- SMARTTIDE_B18_FINAL_IMPLEMENTATION_WORK_QUEUE.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.

## Additive gameplay follow-up - B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206

- C PARTIAL_SOURCE: Compare complete useful native legal special versus ordinary action including preparation, resource and timing cost. Modest repeatable gain can justify unmetered, cooldown-only or quickly recovered special. Distinguish persistent mode, hit/kill-earned, slowly recovering finite, passive-benefit, Peril and timed primer/conditional contact families. Never spend unknown or missing resource. Preserve Arc persistent mode, no unnecessary toggles; exact activation and commit balance. Preserve both Force Greatsword marks known-zero native low tier, evaluate single/multi-target value without highest-tier requirement. Preserve manual/defense and exact powered action/contact/settlement.

Full evidence, exact scope and implementation disposition: `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. All prior contracts remain binding.
