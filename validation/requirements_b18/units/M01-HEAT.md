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
