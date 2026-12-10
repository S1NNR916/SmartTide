# S02-CATALOG-IMPORT

Class: PRODUCTION; priority: P1; batch: DEV_16

Games Lantern async catalog producer keeps identity/jobs, catalogs and completion callback in nested closures; cancellation only nulls host generation. discover_weapon_catalog already accepts admit, but import omits it, so cancelled old generation can launch mastery/sticker reads and retain old request payload until chain settles.

Requirements: 44, 45, 46, 47.

Read `S02-CATALOG-IMPORT.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Move request-owned mutable payload into the existing request table; nested callbacks capture only request and scalar job identity, not old job list or callback independently. Check exact active request object, not just recycled serial.

2. Pass the existing discover_weapon_catalog(offer,on_stage,admit) admission callback from games_lantern_fetch_catalogs; enforce active exact generation and existing optional memory admission at every native read stage, including initial and final summarization. Do not launch raw next stage after cancel.

3. On finish, cancel, replacement and shutdown invalidate request first, detach jobs/catalogs/complete (retain result only while invoking current completion); old callbacks observe invalid request and return without starting further reads. Pending native shared reads may settle without mutating active state.

4. Handle optional_read_deferred57 with existing import failure/defer route; no automatic retry storm, forced collection or heap limit change.

5. Use existing import controller fetch_catalogs/cancel_catalogs callbacks, current backend admit parameter, existing Memory57 guard and existing shutdown; no competing scheduler.

## Provenance
- SMARTTIDE_B18_FINAL_IMPLEMENTATION_WORK_QUEUE.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.

## Additive gameplay follow-up - B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206

- RUNTIME PENDING_RECONCILIATION: Preserve previous exhaustion and separate 737.9 and 713.2 MiB global sampled maxima; no forced GC or threshold increase.

Full evidence, exact scope and implementation disposition: `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. All prior contracts remain binding.
