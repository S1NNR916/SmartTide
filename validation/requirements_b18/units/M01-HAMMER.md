# M01-HAMMER

Class: PRODUCTION; priority: P1; batch: DEV_12

WeaponSpecialSelfDisorientation projected state does not follow native across-action transition; thunderhammer_2h_p1_m1, thunderhammer_2h_p1_m2

Requirements: 1, 2, 9, 10, 12.

Read `M01-HAMMER.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Project exact active deactivation on hit/abort and native recovery/disorientation cost; obey only_deactive_on_abort and actual hit classification. Do not price unconditional special hit or cancel ordinary recovery. Where hit outcome unknown keep separate conservative branches.

2. Seed live state in runtime_special_state/build_plan; update copied projected branch at the corresponding native event in Engine.choose. Preserve legal native graph and actual executor. Retire on real generation change, never target change.

3. Use existing planner and special semantics only; do not add a competing trigger.

## Provenance
- SMARTTIDE_B18_FINAL_IMPLEMENTATION_WORK_QUEUE.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.
