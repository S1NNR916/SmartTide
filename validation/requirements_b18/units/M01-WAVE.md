# M01-WAVE

Class: PRODUCTION; priority: P1; batch: DEV_11

WeaponSpecialKillCountCharges projected state does not follow native across-action transition; forcesword_2h_p1_m1, forcesword_2h_p1_m2

Requirements: 1, 2, 9, 10, 12.

Read `M01-WAVE.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Native activation clears qualifying charges and opens timed wave window per exact mark; wave action/primer and deactivation consume only what the native graph says. Forecast killed-target value without crediting native charge until actual receipt. Do not force activation if native required count/Peril/admission unknown.

2. Seed live state in runtime_special_state/build_plan; update copied projected branch at the corresponding native event in Engine.choose. Preserve legal native graph and actual executor. Retire on real generation change, never target change.

3. Use existing planner and special semantics only; do not add a competing trigger.

## Provenance
- SMARTTIDE_B18_FINAL_IMPLEMENTATION_WORK_QUEUE.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.
