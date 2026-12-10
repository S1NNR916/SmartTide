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

## Additive gameplay follow-up - B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206

- C PARTIAL_SOURCE: Compare complete useful native legal special versus ordinary action including preparation, resource and timing cost. Modest repeatable gain can justify unmetered, cooldown-only or quickly recovered special. Distinguish persistent mode, hit/kill-earned, slowly recovering finite, passive-benefit, Peril and timed primer/conditional contact families. Never spend unknown or missing resource. Preserve Arc persistent mode, no unnecessary toggles; exact activation and commit balance. Preserve both Force Greatsword marks known-zero native low tier, evaluate single/multi-target value without highest-tier requirement. Preserve manual/defense and exact powered action/contact/settlement.
- D PENDING_SOURCE: Both dual_shivs_p1_m1/m2 actual native ordered action graphs, first legal conditional branch, left/right and offhand sweep, native timing, multi-contact, armor/hit-zone, current resource, legal throw/special/push continuation and interruption. Compare complete useful bounded sequences, preserve useful existing legal chain, no fixed universal combo or unbounded search. Preserve DEV_13 throw-versus-melee. Exact native action/generation/contact learning attribution only; unmatched client reports remain unmatched. Shared 3 ms.

Full evidence, exact scope and implementation disposition: `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. All prior contracts remain binding.


## Additive gameplay requirement I - OFFLINE-18

Prefer useful native-legal offensive openings and continuation, without generic RMB preparation solely for proximity or graph availability; compare complete equivalent route timelines including native guard entry/hold/release, push, special activation, windup, sticky timing and recovery. No global block ban, fixed light/heavy rule, new writer, scheduler or TTK engine. Preserve physical manual input, mandatory defense, native guard-associated offensive routes, actual current safety, current committed actions and exact receipts; retire only stale owned automatic guard. Forecast is not observed TTK. Use existing 3 ms shared optional budget.

Disposition PARTIAL_SOURCE; canonical unit state unchanged. See `validation/requirements_b18/incidents/B18-OFFLINE18-MELEE-OFFENSIVE-FIRST-20261207/INCIDENT_RECORD.json` and `validation/requirements_b18/incidents/B18-OFFLINE18-MELEE-OFFENSIVE-FIRST-20261207/OFFENSIVE_FIRST_ACCEPTANCE_CASES.json`. All 36 supplemental cases NOT_ATTEMPTED.


## OFFLINE-23 current-source reconciliation

Actual current source increment: Checklist 1: combo_edge_time18 now returns projected sweep start and intermediate windup request without changing first two return values. Existing post-sticky route returns distinct interruption and next sweep start. Engine.choose records captured projected power and uses exact start for expiry when available; legacy unverified start remains conservative at projected contact. At exact expiry boundary do not assume power. Checklist 1/5: SmartMeleeActionTiming.sweep_sample143 returns native component.special_active_at_start only after its existing exact current read/write component, owner, slot, template, action name, context and start verification. build_plan records a bounded committed_sweep23 scalar separate from the current live slot flag. No native writes or new ownership. Checklist 2/4: Engine.choose retains the captured sweep power for its phase prediction when a supported projected sweep begins before expiry and reaches contact afterward; prevents fictitious live charge debit/refresh after expiry and does not keep a noncooldown expired live slot active. This does not yet settle every class at native exit.

Remaining:
- Checklist 1/5: SmartMeleeDecisionEngine.Engine.choose and SmartMeleeCombatPlanner.build_plan: complete use of the owner-verified committed_sweep23 sample in any same-generation live current sweep forecast and propagate exact sweep-start timing through all supported fallback roots; current engine uses exact start where native combo/post-sticky time returns it, legacy fallback stays conservative. Keep native receipt authoritative.
- Checklist 2/3: SmartMeleeDecisionEngine.Engine.choose: existing generic powered contacts decrement and refresh still occur at predicted first impact when live slot remains active. Replace with separate projected live-hit refresh and one selected native damage-window exit transaction, including sticky exit at start, ordinary exit or earlier native finish, conditional miss/no abort, and expiry before exit. Preserve known buff extra and no reactivation after expiry.
- Checklist 3: SmartMeleeChainSearch.search: fallback still has old consumed_special inference; use same native projected slot/snapshot/event contract rather than divergent expiry math. Unsupported exact collision remains conservative conditional, preserve valid native admitted continuation.
- Checklist 4/5: SmartMeleeSpecialSemantics.native_contact_activations/runtime_special_state, SmartMeleeCombatPlanner.build_plan and Engine.choose: class-specific live state and native event predicates for WarpChargedAttacks, DeactivateAfterNumActivations (including M3), Shovels and Ogryn ExplodeOnImpactCooldown. Need qualifying pre-hit alive breed/hazard contact retirement, known exit count/abort, miss retention, cooldown hit/extra flags and expiry skip while hit count>0, actual activation/equipment/finish identities. Crowbar/Saw persistent toggle and Arc/heat owners unchanged. Do not debit per delayed tick.


## OFFLINE-24 current-source reconciliation

- Preserved OFFLINE-23 timing and phased contact source. sweep_sample143 additionally reads exact owner-bound native abort evidence. build_plan records bounded current committed_sweep23 identity and capture_contact_slot24 provides separate scalar live flag, count, known extra, expiry, hit/extra flags and pending exit. No native handle in projected slot state.
- Engine.choose and SmartMeleeChainSearch.search use common contact_slot_at24/contact_slot_hit24/contact_slot_power24 for modeled classes. Exact sweep-start source and intermediate request when supported; actual root elapsed uses typed native clock, not inferred clamped contact. Unknown live power cannot authorize a powered projection.
- Projected qualifying live-hit refresh separated from selected exit debit; existing known-abort predicate and sticky-start exit handled once, no delayed tick debit, no expired-slot reactivation. Conditional unsupported contact stays uncertain. Warp pre-hit breed/hazard and counted/fold/impact predicates separate. Fold no invented duration. Impact positive hit count suppresses expiry, departure handles observed hit-containing finish. Native receipts and executor admission untouched.
- Fallback recursion now carries the same scalar state and timing, rather than consuming a generic special at each modeled sweep. Unsupported non-sweep activation timing remains a root-only candidate; no invented powered successor.

Remaining:
- Ordinal 1 and 5 - SmartMeleeDecisionEngine.Engine.choose / SmartMeleeCombatPlanner.build_plan / SmartMeleeNativeActionGraph.combo_edge_time18: the verified committed root capture is recorded and used for slot exit/timing, but not yet used to value every same-generation in-flight sweep contact as snapshot-powered. Carry captured power into current sweep damage forecast independently of live slot; qualify all supported fallback roots with exact native chain/parser/fixed-time windows rather than approximate prep_time/hold.
- Ordinal 2 - SmartMeleeSpecialSemantics.exit_slot24/contact_slot_hit24/contact_slot_at24: separate refresh and exit implemented. Exact first fixed exit tick (ordinary window), selected earlier native finish/interruption and native miss/abort branch evidence across all supported routes still require reconciliation. Current window-end-plus-step is a conservative boundary, not a fully proven native exit time. No generic first-impact debit for modeled classes.
- Ordinal 3 - SmartMeleeChainSearch.search: shared state replaces modeled generic consumption for supported sweep routes. Need propagate known scalar activation/setup and non-sweep transitions through fallback with native timing; preserve valid admitted continuation without assuming power, and shared exact miss/exit branch forecast. Unsupported setup currently remains a root-only candidate.
- Ordinal 4 and 5 - SmartMeleeSpecialSemantics.capture_contact_slot24/contact_slot_hit24/contact_slot_at24, SmartMeleeDecisionEngine.Engine.choose and SmartMeleeCombatPlanner.decision_plan: exact class activation event timing and reset of Ogryn impact cooldown hit/extra flags plus native cooldown resource balance/recovery still not integrated into a single projected event state. Complete class-specific fold max/manual custom flag and equipment transitions, exact qualifying live hit/abort/extra predicates for supported routes, and state-aware use of committed power through all applicable phases. Existing native receipts and Crowbar/Saw/Arc/heat owners unchanged.


## OFFLINE-25 current-source reconciliation

IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

- Group 1 / ordinals 1,5: SmartMeleeActionTiming.sweep_sample143 and setup_sample25 verify registered native owner, slot, template, action, read/write component, context and start; build_plan additionally binds clock and simulation. The current committed_sweep23 stores scalar captured power, selected charge, native end, observed hit count/index, abort mask, and qualified current sticky victim/zone/start. Engine.committed_forecast25 values only remaining current contact/ticks using captured power (including later live expiry), uses the actual next native target index, excludes previously hit targets and suppresses invented collateral. Engine.committed_credit25 clips at departure, horizon and prior predicted death, and never credits past hits. Engine.choose and fallback search use the same conditional current residual; future sweeps sample live power at exact native start, not impact.
- Group 2 / ordinals 2,3: fixed_tick25 and contact_window25 use the actual pinned inclusive start/end, action offset, selected scale and verified fixed lattice. First strictly later tick is exit; native terminal is bounded by the selected action total. The pinned holder ordering runs character-state transitions and special fixed_update before weapon action fixed_update. Pending exit is clipped by actual/source-qualified departure or finish, never granted before a known window entry; a current immediate interruption uses observed hits and abort. Sticky exit occurs at initial sticky contact, not delayed ticks. contact_slot_hit24 refresh and exit_slot24 consume separately; unknown collision remains UNKNOWN, not a confirmed miss. Known empty/no-abort exit does not debit; positive character/abort predicates are class-specific. Repeated same-tick advance does not repeat expiry/recovery.
- Group 3 / ordinal 3: contact_setup25 and contact_current_setup25 carry native activation/toggle trigger crossings, selected total/deactivation duration and supported non-sweep setup through the shared contact_slot_at24 recursion. Positive or source-qualified future zero-time triggers use fixed rounding; ambiguous current equal-tick activation is not granted. Pending setup is interrupted before trigger if the native route departs. SmartMeleeChainSearch.search carries the same scalar state, event timestamps, action scale and expanded memo identity; unsupported timing remains a conservative root-only option and does not buy future powered damage. Main Engine.choose rejects unsupported modeled future timing rather than falling back to fictitious future resource events.
- Group 4 / ordinals 4,5: capture_contact_slot24/advance_slot25/activate_slot25/contact_slot_hit24/exit_slot24 use selected distinct native classes: Warp qualifying pre-hit alive breed/hazard contact retires live mode without altering captured damage; counted known base+extra-used refresh on pre-hit alive and debit once on active qualifying exit; all four native folding marks retain their custom manual_toggle/max_activations fold flag and have no invented expiry. Ogryn impact cooldown uses the existing owner-verified balance, max=1, debit, recovery and hit/extra flags in the same slot projection; activation resets hit/extra, sets recovery to trigger+cooldown+duration, hit count suppresses expiry, exit/finish retire only on selected native hit evidence. Existing ordinary impact, Arc, Crowbar, Saw, heat and Greatsword owners remain. activation_marginal uses the same Ogryn activation projection instead of independent debit. Native payment and receipt are not projected receipts.

Remaining:

