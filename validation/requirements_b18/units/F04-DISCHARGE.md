# F04-DISCHARGE

Class: PRODUCTION; priority: P0; batch: DEV_03

Both automatic discharge gates acknowledge any local ActionCrypticDischarge.start or charge decrease while pending; the observed input can belong to a different manual/generation route. In SmartPet final forecast base radius uses charges spent but native always-full keyword can change effect count independently of debit.

Requirements: 14, 16, 17, 20, 21, 24, 29, 45.

Read `F04-DISCHARGE.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Stamp actual emitted edge with current local player, current ability ID/template/pool, handler/component/context and native fixed clock, before balance. Do not ack from unrelated charge decrease or unrelated same-player start. Use exact fresh native action identity and actual cost from the native action; allow resource change to corroborate, not replace ownership.

2. On context/owner/manual generation change retire the ticket without suppressing real F or creating automatic retry; retain unresolved observation if native terminal absent. Native action is uninterruptible once started; no artificial cancellation.

3. Resolve actual effect charge count from current native talent keyword (always-full bonus) for forecast radius, independent of actual spend and reserve. Do not credit server-only arcs as hits.

4. Use current action finish/terminal where observable; separate accepted local start, same-pool debit, actual end and server effect. Preserve defense rescue priority.

5. Core parser and SmartPet fallback emit through their existing mutually exclusive owners; update both callers of gate:emitted/ack/observe consistently and existing hook callbacks.

## Provenance
- SMARTTIDE_B18_FINAL_IMPLEMENTATION_WORK_QUEUE.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.
