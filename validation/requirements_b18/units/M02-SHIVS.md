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
