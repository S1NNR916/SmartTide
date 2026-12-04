# F02-ASSAIL

Class: PRODUCTION; priority: P2; batch: DEV_18

assail_secondary chooses nearest legal unit then tests only its LOS; blocked nearest hides visible alternatives. assail_followup computes reserve-adjusted available but calls M.assail without it, so completion and score can credit unaffordable shards.

Requirements: 15, 17, 18, 19, 20, 47.

Read `F02-ASSAIL.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Add a proposed optional final parameter max_available to M.assail (existing callers remain compatible). After assail_capacity and before any possible/completion/score calculation, clamp by finite nonnegative integer cap. Pass reserve-adjusted available from M.assail_followup into M.assail; propagate actual feasible detail.available into followup result where consumers use a firing budget.

2. Build bounded secondary shortlist from same live snapshot, same native eligibility, controlled exclusion, finite coordinates, radius, hit-mass/armor constraints. Try next eligible visible candidate after occluded nearest within existing cooperative cap; source-backed angle/distance only when available. Credit at most conservative one secondary, never claim actual server retarget.

3. Share neighbor enumeration for rapid and aimed only within same snapshot; retain distinct native damage, Peril, range, speed, cadence and LOS validity. S03 integrates the common budget.

4. Initial assail_live_target and rapid/aimed calls keep optional parameter absent. Followup passes its reduced capacity; coordinator revalidates exact camera, native paid shard and resource before release. Inspect every detail.available/needed consumer before edit.

## Provenance
- SMARTTIDE_B18_FINAL_IMPLEMENTATION_WORK_QUEUE.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.
