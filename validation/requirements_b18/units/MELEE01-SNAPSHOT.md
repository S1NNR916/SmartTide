# MELEE01-SNAPSHOT

Class: PRODUCTION; priority: P1; batch: DEV_23

Engine.choose:979-982 checks special_expiry at projected first impact; actual ActionHandler captures slot special_active at sweep start, ActionSweep uses special_active_at_start for damage/abort/sticky, while WeaponSpecialDeactivateAfterNumActivations debits live slot on damage-window exit (if num_hit_enemies>0 or aborted). An active sweep started just before expiry can still be powered at contact after expiry. Forecast also refreshes expiry and decrements at first impact rather than native window exit; active snapshot and live slot state are distinct. Target change is not a native reset.

Requirements: 1, 2, 5, 9, 10, 12, 21, 22, 23, 24, 44, 47.

Read `MELEE01-SNAPSHOT.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Extend combo_edge_time18 to expose projected sweep start and intermediate windup request timestamps in addition to current return values; keep old callers and actual fixed clock identity. Do not derive start from clamped impact step. For these six marks select current sweep power from live slot at projected sweep start; same-generation live current sweep uses observed action.special_active_at_start when available. At exact ambiguous tick boundary use conservative outcome, final native receipt wins.

2. Keep separate projected live slot active/count/expiry from captured sweep powered flag. Native refresh on live-hit callback when target_is_alive, and debit once on actual/projected exit with native predicate; for sticky exit this is sticky start, not last tick. If slot expired before exit, do not spend a fictitious live charge; if miss with no abort, keep current balance (subject to expiry). Keep existing conservative branch when collision outcome unknown; do not treat predicted contact as observed.

3. Use projected native exit and refresh timestamps and known buff extra; never reset activation because target changed. Do not re-enable a live slot merely because captured current sweep remains powered. Update fallback search for the same forecast contract, avoid divergent expiry math.

4. Separate slot flag, immutable committed sweep special_active_at_start, and per-class projected event state. For WarpChargedAttacks, qualifying pre-hit alive breed/hazard contact retires live mode at process_hit; initial sticky profile and sticky continuation remain snapshot-powered. For DeactivateAfterNumActivations M3, use native count plus extra stat, refresh at live hit and debit/refresh at damage-window exit if num_hit_enemies>0 or aborted while active. For Shovels, debit only exit with num_hit_enemies>0, no expiry invented, manual_toggle/max_activations only clear the custom flag; miss and equipment transitions preserve fold where native does. Ogryn impact cooldown clears on hit-containing exit/finish, native fixed_update skips expiry while count>0; projected class hit/extra flags reset on activation, not on target change. Evaluate expiry at action start, not only predicted impact. Preserve known original Arc, heat and other class semantics.

5. build_plan supplies exact current native state and per-class scalar contract; decision_plan forwards it unchanged; Engine.choose uses action-specific start/terminal timing, not a generic decrement at first impact. Preserve receipt and live executor gate in SpecialPostState.

## Provenance
- BATCH_MELEE_01_IMPLEMENTATION_UNITS.json
- BATCH_MELEE_02_IMPLEMENTATION_UNITS.json
- BATCH_MELEE_03_IMPLEMENTATION_UNITS.json
- BATCH_MELEE_04_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.
