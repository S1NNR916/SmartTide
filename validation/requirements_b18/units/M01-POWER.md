# M01-POWER

Class: PRODUCTION; priority: P1; batch: DEV_07

Shared beam state lacks representation for class-specific resource transitions in the 11 powered marks identified; Dual Shivs remain separate M02. Existing Arc and other supported paths retained.

Requirements: 1, 2, 5, 9, 10, 11, 12, 21, 22, 23, 24, 44, 47.

Read `M01-POWER.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Extend current build_plan and Engine.choose projected state with only native-derived class-specific resource/expiry/transition fields; no invented native APIs. Keep separate projected versus actual spend, exact context invalidation and existing writer. Coordinate the following five independently completable class units. Do not reimplement a generic executor or add duplicate mark-specific logic.

2. Catalog -> legal geometry frontier -> PlanLifecycle -> build_plan -> Engine.choose -> existing charge/execution/parser. Feed selected native transition and current authoritative resource through existing admission and continuation; re-read actual balance before next input.

3. Register these source-proven additional class-specific gaps under the existing shared umbrella, implemented via MELEE01-SNAPSHOT, MELEE01-ORDERED-BRANCH, M01-COOLDOWN extension, MELEE03-IMPACT-EFFECT and MELEE03-UNMETERED-LANE. Do not add a competing generic resource planner. Retain the five original specialized units and their original 11 powered-mark applicability; these are additional verified contracts, not replacement of previously completed work.

4. Use shared changes in MELEE01-SNAPSHOT/ORDERED-BRANCH/CONTACT-FORECAST, MELEE03-IMPACT-EFFECT, M01-COOLDOWN, MELEE02-CROWBAR-MODE/HIT-MASS and MELEE04-SHOUT-PROJECTION.

## Provenance
- SMARTTIDE_B18_FINAL_IMPLEMENTATION_WORK_QUEUE.json
- BATCH_MELEE_03_IMPLEMENTATION_UNITS.json
- BATCH_MELEE_04_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.
