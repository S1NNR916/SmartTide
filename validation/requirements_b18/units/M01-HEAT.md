# M01-HEAT

Class: PRODUCTION; priority: P1; batch: DEV_09

WeaponSpecialCharging projected state does not follow native across-action transition; powersword_2h_p1_m1, powersword_2h_p1_m2, powersword_p2_m1, powersword_p2_m2

Requirements: 1, 2, 9, 10, 12.

Read `M01-HEAT.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Use observed inventory overheat_state, charge_level and current charge_template; project overtime only while active and immediate increase at sweep start using actual Overheat rules. Soft lockout keyword differs from hard lockout; do not model as contact debit. Deactivation changes charge_template_name to none. If native rate not resolved, disallow speculative later powered branch, not legal current action.

2. Seed live state in runtime_special_state/build_plan; update copied projected branch at the corresponding native event in Engine.choose. Preserve legal native graph and actual executor. Retire on real generation change, never target change.

3. Use existing planner and special semantics only; do not add a competing trigger.

## Provenance
- SMARTTIDE_B18_FINAL_IMPLEMENTATION_WORK_QUEUE.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.

## Additive gameplay follow-up - B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206

- C PARTIAL_SOURCE: Compare complete useful native legal special versus ordinary action including preparation, resource and timing cost. Modest repeatable gain can justify unmetered, cooldown-only or quickly recovered special. Distinguish persistent mode, hit/kill-earned, slowly recovering finite, passive-benefit, Peril and timed primer/conditional contact families. Never spend unknown or missing resource. Preserve Arc persistent mode, no unnecessary toggles; exact activation and commit balance. Preserve both Force Greatsword marks known-zero native low tier, evaluate single/multi-target value without highest-tier requirement. Preserve manual/defense and exact powered action/contact/settlement.

Full evidence, exact scope and implementation disposition: `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. All prior contracts remain binding.
