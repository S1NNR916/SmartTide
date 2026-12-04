# F04-BASE-SKULL

Class: PRODUCTION; priority: P1; batch: DEV_15

Base skull _auto_base_skill_tick stages press; SmartPetViewAndTagging marks DELIVERED then clears stage immediately, so no current native activation/payment/terminal ticket exists for the one-frame order. Delivery is not native completion.

Requirements: 14, 17, 20, 29, 30.

Read `F04-BASE-SKULL.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- Internal cyclic dependency is implemented as a single coupled batch; use batch steps, not recursive unit scheduling.

## Consolidated change checklist

1. Preserve one emitted G edge after manual false input and native readiness; replace delivery-only terminal with separate pending native receipt bound to exact unit/ability/template/pool/generation.

2. Correlate actual companion start action and matching consumed charge/buff onset; observe terminal or cancellation. Keep native effect separate. Retire pending at manual/context/companion loss and prevent duplicate automatic request on unconfirmed edge. Use native cooldown pause/ready as authoritative.

3. Existing base skill and SmartDefense skill preempt/commit bridge. No new writer.

4. Keep original base one-edge native receipt and cooldown-pause behavior. Share only scalar owner/generation/debit/free/terminal observation helpers with FG01-SKULL-ORDER. Do not merge base and upgraded identities, do not make tag/companion finish a new SmartAbilities owner.

5. Existing SmartPet input and _think owners only.

6. Reuse exact FG01-SKULL-ORDER generation and receipt fields in base/upgrade common command paths. Hacking costs zero G per native settings; improved shooting can debit combat ability percentage, distinct from Medicae/Purgator G. Do not equate any current target or emitted tag with actual effect. Keep existing base and upgraded admission differences.

## Provenance
- SMARTTIDE_B18_FINAL_IMPLEMENTATION_WORK_QUEUE.json
- BATCH_FG_01_IMPLEMENTATION_UNITS.json
- BATCH_PENANCES_01_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.
