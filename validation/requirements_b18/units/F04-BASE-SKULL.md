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


## Additive gameplay requirement J - OFFLINE-19

Protect native manual and automatic reload commitments and their qualified start/continuation boundaries. Automatic injections (including personal/deployed Stimm preparation), incompatible abilities, firing, switches, maintenance, interactions and other optional input must defer. No automatic Desperado during reload or protected R intent; useful pre-reload only if non-delaying, then fresh post-terminal reevaluation. Preserve physical manual input and native reload continuation; genuine mandatory native defense with current proof may interrupt, including dodge. No generic emergency injection bypass. Do not equate non-none reload_state or ammo transfer with active or completed reload. Keep exact owned committed settlement and current owner/world/equipment/action/time; retire stale evidence. No new writer, scheduler, reload controller, native mutation or acceptance claim.

Disposition PARTIAL_SOURCE; canonical state unchanged. J supersedes conflicting automatic Desperado-during-reload expectation in G, not the historical identity or other obligations. See `validation/requirements_b18/incidents/B18-OFFLINE19-RELOAD-PROTECTION-20261207/INCIDENT_RECORD.json` and `validation/requirements_b18/incidents/B18-OFFLINE19-RELOAD-PROTECTION-20261207/RELOAD_PROTECTION_ACCEPTANCE_CASES.json`. All 44 cases NOT_ATTEMPTED.
