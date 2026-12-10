# M02-SHIVS

Class: PRODUCTION; priority: P1; batch: DEV_13

Dual Shivs yield_to_melee only recognizes reachable one-hit lethal Light/Heavy during physical primary. A timely high-value nonlethal sweep or legal continuation is not compared with throw cost.

Requirements: 2, 9, 13.

Read `M02-SHIVS.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Expose an existing-plan scalar for fresh native first contact timing, expected damage/control/cleave and next legal continuation; preserve exact lethal helper for existing users.

2. Compare the same target snapshot and time window against the native throw startup/flight and real cost. Nonlethal does not mean automatically better; prefer the native legal alternative only where its supported comparison wins.

3. Keep LOS, current charge, manual primary, action generation and post-commit recheck; no credit for unmatched client reports.

4. yield_to_melee consumes new scalar result from PlanLifecycle, not a new planner or input writer; retain other callers of reachable_melee_finish.

## Provenance
- SMARTTIDE_B18_FINAL_IMPLEMENTATION_WORK_QUEUE.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.

## Additive gameplay follow-up - B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206

- D PENDING_SOURCE: Both dual_shivs_p1_m1/m2 actual native ordered action graphs, first legal conditional branch, left/right and offhand sweep, native timing, multi-contact, armor/hit-zone, current resource, legal throw/special/push continuation and interruption. Compare complete useful bounded sequences, preserve useful existing legal chain, no fixed universal combo or unbounded search. Preserve DEV_13 throw-versus-melee. Exact native action/generation/contact learning attribution only; unmatched client reports remain unmatched. Shared 3 ms.

Full evidence, exact scope and implementation disposition: `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. All prior contracts remain binding.
