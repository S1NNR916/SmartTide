# S02-MATERIAL-CACHE

Class: PRODUCTION; priority: P2; batch: DEV_20

Bounded _bi_material_targets47 stores exact service/account identities and compact target rows across disable; runtime shutdown clears view/item caches but no explicit reset of this root. Even bounded retention of service graph after disable is unnecessary; no evidence it causes historical 1 GiB exhaustion.

Requirements: 45, 46.

Read `S02-MATERIAL-CACHE.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. After existing lane/controller cancellation at disable/unload, invalidate old material cache serial and detach mod._bi_material_targets47. Existing async current()/account/cache identity fence then rejects old completions. Preserve account mutation settlement and do not clear active mutation state.

2. Keep static Profiles.by_class root only if it does not retain account/native service; no need to clear immutable native-independent profile definitions. Do not change cap/TTL without evidence.

3. Use current runtime.shutdown and existing cache serial guard; no global GC.

## Provenance
- SMARTTIDE_B18_FINAL_IMPLEMENTATION_WORK_QUEUE.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.

## Additive gameplay follow-up - B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206

- RUNTIME PENDING_RECONCILIATION: New 713.2 MiB sampled max and 590.8 PAUSED at displayed 640 resume threshold: reconcile transition/publication order without assuming a defect; bounded resource ownership and active operations.

Full evidence, exact scope and implementation disposition: `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. All prior contracts remain binding.
