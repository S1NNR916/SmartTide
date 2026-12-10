# MELEE01-SNAPSHOT OFFLINE-25 source closure

Original five canonical items unchanged. IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION. No executable validation. Each item is source-complete for supported pinned native paths, with explicit conservative UNKNOWN and independent runtime evidence pending; full ordered predicate/idle/frontier selection remains existing DEV24 scope.

## 1. Extend combo_edge_time18 to expose projected sweep start and intermediate windup request timestamps in addition to current return values; keep old callers and actual fixed clock identity. Do not derive start from clamped impact step. For these six marks select current sweep power from live slot at projected sweep start; same-generation live current sweep uses observed action.special_active_at_start when available. At exact ambiguous tick boundary use conservative outcome, final native receipt wins.

**Previous:** PARTIAL_SOURCE (OFFLINE-24 matrix, preserved).

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Source evidence:** Group 1 / ordinals 1,5: SmartMeleeActionTiming.sweep_sample143 and setup_sample25 verify registered native owner, slot, template, action, read/write component, context and start; build_plan additionally binds clock and simulation. The current committed_sweep23 stores scalar captured power, selected charge, native end, observed hit count/index, abort mask, and qualified current sticky victim/zone/start. Engine.committed_forecast25 values only remaining current contact/ticks using captured power (including later live expiry), uses the actual next native target index, excludes previously hit targets and suppresses invented collateral. Engine.committed_credit25 clips at departure, horizon and prior predicted death, and never credits past hits. Engine.choose and fallback search use the same conditional current residual; future sweeps sample live power at exact native start, not impact.

**Native authority:** ActionHandler.start_action; ActionSweep.start/_process_hit/_update_hit_stickyness; FixedFrame; current registered action identity.

**Boundary:** No observed future collision, native payment, runtime callback ordering or 1.14 equivalence asserted. Unsupported root/condition remains conservative UNKNOWN. Shared S03 parent deadline; final native admission/receipts unchanged. Formal acceptance NOT_ATTEMPTED.

## 2. Keep separate projected live slot active/count/expiry from captured sweep powered flag. Native refresh on live-hit callback when target_is_alive, and debit once on actual/projected exit with native predicate; for sticky exit this is sticky start, not last tick. If slot expired before exit, do not spend a fictitious live charge; if miss with no abort, keep current balance (subject to expiry). Keep existing conservative branch when collision outcome unknown; do not treat predicted contact as observed.

**Previous:** PARTIAL_SOURCE (OFFLINE-24 matrix, preserved).

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Source evidence:** Group 2 / ordinals 2,3: fixed_tick25 and contact_window25 use the actual pinned inclusive start/end, action offset, selected scale and verified fixed lattice. First strictly later tick is exit; native terminal is bounded by the selected action total. The pinned holder ordering runs character-state transitions and special fixed_update before weapon action fixed_update. Pending exit is clipped by actual/source-qualified departure or finish, never granted before a known window entry; a current immediate interruption uses observed hits and abort. Sticky exit occurs at initial sticky contact, not delayed ticks. contact_slot_hit24 refresh and exit_slot24 consume separately; unknown collision remains UNKNOWN, not a confirmed miss. Known empty/no-abort exit does not debit; positive character/abort predicates are class-specific. Repeated same-tick advance does not repeat expiry/recovery.

**Native authority:** ActionSweep._is_within_damage_window/_update_sweep/finish/_start_hit_stickyness; ExtensionSystemConfiguration and ExtensionSystemHolder ordered fixed updates.

**Boundary:** No observed future collision, native payment, runtime callback ordering or 1.14 equivalence asserted. Unsupported root/condition remains conservative UNKNOWN. Shared S03 parent deadline; final native admission/receipts unchanged. Formal acceptance NOT_ATTEMPTED.

## 3. Use projected native exit and refresh timestamps and known buff extra; never reset activation because target changed. Do not re-enable a live slot merely because captured current sweep remains powered. Update fallback search for the same forecast contract, avoid divergent expiry math.

**Previous:** PARTIAL_SOURCE (OFFLINE-24 matrix, preserved).

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Source evidence:** Group 3 / ordinal 3: contact_setup25 and contact_current_setup25 carry native activation/toggle trigger crossings, selected total/deactivation duration and supported non-sweep setup through the shared contact_slot_at24 recursion. Positive or source-qualified future zero-time triggers use fixed rounding; ambiguous current equal-tick activation is not granted. Pending setup is interrupted before trigger if the native route departs. SmartMeleeChainSearch.search carries the same scalar state, event timestamps, action scale and expanded memo identity; unsupported timing remains a conservative root-only option and does not buy future powered damage. Main Engine.choose rejects unsupported modeled future timing rather than falling back to fictitious future resource events.

**Native authority:** ActionActivateSpecial.fixed_update; ActionToggleWeaponSpecial.fixed_update; ActionUtility.is_within_trigger_time; native selected parser and action chain windows.

**Boundary:** No observed future collision, native payment, runtime callback ordering or 1.14 equivalence asserted. Unsupported root/condition remains conservative UNKNOWN. Shared S03 parent deadline; final native admission/receipts unchanged. Formal acceptance NOT_ATTEMPTED.

## 4. Separate slot flag, immutable committed sweep special_active_at_start, and per-class projected event state. For WarpChargedAttacks, qualifying pre-hit alive breed/hazard contact retires live mode at process_hit; initial sticky profile and sticky continuation remain snapshot-powered. For DeactivateAfterNumActivations M3, use native count plus extra stat, refresh at live hit and debit/refresh at damage-window exit if num_hit_enemies>0 or aborted while active. For Shovels, debit only exit with num_hit_enemies>0, no expiry invented, manual_toggle/max_activations only clear the custom flag; miss and equipment transitions preserve fold where native does. Ogryn impact cooldown clears on hit-containing exit/finish, native fixed_update skips expiry while count>0; projected class hit/extra flags reset on activation, not on target change. Evaluate expiry at action start, not only predicted impact. Preserve known original Arc, heat and other class semantics.

**Previous:** PARTIAL_SOURCE (OFFLINE-24 matrix, preserved).

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Source evidence:** Group 4 / ordinals 4,5: capture_contact_slot24/advance_slot25/activate_slot25/contact_slot_hit24/exit_slot24 use selected distinct native classes: Warp qualifying pre-hit alive breed/hazard contact retires live mode without altering captured damage; counted known base+extra-used refresh on pre-hit alive and debit once on active qualifying exit; all four native folding marks retain their custom manual_toggle/max_activations fold flag and have no invented expiry. Ogryn impact cooldown uses the existing owner-verified balance, max=1, debit, recovery and hit/extra flags in the same slot projection; activation resets hit/extra, sets recovery to trigger+cooldown+duration, hit count suppresses expiry, exit/finish retire only on selected native hit evidence. Existing ordinary impact, Arc, Crowbar, Saw, heat and Greatsword owners remain. activation_marginal uses the same Ogryn activation projection instead of independent debit. Native payment and receipt are not projected receipts.

**Native authority:** WeaponSpecialWarpChargedAttacks, WeaponSpecialDeactivateAfterNumActivations, WeaponSpecialShovels and both ExplodeOnImpact classes; PlayerUnitWeaponExtension.set_wielded_weapon_weapon_special_active; WeaponSpecial.update_active.

**Boundary:** No observed future collision, native payment, runtime callback ordering or 1.14 equivalence asserted. Unsupported root/condition remains conservative UNKNOWN. Shared S03 parent deadline; final native admission/receipts unchanged. Formal acceptance NOT_ATTEMPTED.

## 5. build_plan supplies exact current native state and per-class scalar contract; decision_plan forwards it unchanged; Engine.choose uses action-specific start/terminal timing, not a generic decrement at first impact. Preserve receipt and live executor gate in SpecialPostState.

**Previous:** PARTIAL_SOURCE (OFFLINE-24 matrix, preserved).

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Source evidence:** Group 1 / ordinals 1,5: SmartMeleeActionTiming.sweep_sample143 and setup_sample25 verify registered native owner, slot, template, action, read/write component, context and start; build_plan additionally binds clock and simulation. The current committed_sweep23 stores scalar captured power, selected charge, native end, observed hit count/index, abort mask, and qualified current sticky victim/zone/start. Engine.committed_forecast25 values only remaining current contact/ticks using captured power (including later live expiry), uses the actual next native target index, excludes previously hit targets and suppresses invented collateral. Engine.committed_credit25 clips at departure, horizon and prior predicted death, and never credits past hits. Engine.choose and fallback search use the same conditional current residual; future sweeps sample live power at exact native start, not impact.

Group 4 / ordinals 4,5: capture_contact_slot24/advance_slot25/activate_slot25/contact_slot_hit24/exit_slot24 use selected distinct native classes: Warp qualifying pre-hit alive breed/hazard contact retires live mode without altering captured damage; counted known base+extra-used refresh on pre-hit alive and debit once on active qualifying exit; all four native folding marks retain their custom manual_toggle/max_activations fold flag and have no invented expiry. Ogryn impact cooldown uses the existing owner-verified balance, max=1, debit, recovery and hit/extra flags in the same slot projection; activation resets hit/extra, sets recovery to trigger+cooldown+duration, hit count suppresses expiry, exit/finish retire only on selected native hit evidence. Existing ordinary impact, Arc, Crowbar, Saw, heat and Greatsword owners remain. activation_marginal uses the same Ogryn activation projection instead of independent debit. Native payment and receipt are not projected receipts.

**Native authority:** Actual current weapon/action component, selected native class, typed fixed clock and same decision-local scalar events.

**Boundary:** No observed future collision, native payment, runtime callback ordering or 1.14 equivalence asserted. Unsupported root/condition remains conservative UNKNOWN. Shared S03 parent deadline; final native admission/receipts unchanged. Formal acceptance NOT_ATTEMPTED.

## Later existing scope, not a DEV23 acceptance claim

- Ordinal 1,2,3,6 - SmartMeleeNativeActionGraph.projected_chain_first26/contact_route_time25 now evaluate first-valid native link order, inclusive windows and the exact slot predicates for Chainaxe M1 and four folding marks. Earlier unknown conditions fail closed. SmartMeleeSpecialSemantics.contact_slot_before_request26 supplies pre-request scalar state before source action exit. Remaining: extend to post-sticky route owner post_sticky_edge_time22 and SmartMeleeNativeChainRouting.native_route_search146 visited identity, supported running-action-state predicates and native projected idle priority. Keep first live admission and do not infer future raw input/locomotion. Current same-tick native sample remains authoritative.
- Ordinal 4 - SmartMeleeActivationPolicy.activation_marginal/activation_breakpoint_probe and SmartMeleeNativeActionGraph.entries_frontier_snapshot/frontier_snapshot: implement actual state-aware before/after frontiers from activated action, or qualified native post-terminal idle, with selected native activation cost and shared contact state. Current Ogryn activation event preview is shared; not yet complete frontier selection for every selected mark. Do not equate abstract profiles or inactive roots with reachable powered routes.
- Ordinal 5 - SmartMeleeNativeActionGraph.decision_edges/reachable_frontier_snapshot/Engine.choose: add exact Force Sword .6 first-windup last_sweep_action_t start-write semantics, proven current slide roots (Force Sword/Pickaxe), selected Powermaul left/right activation plus .75/.85 timings, hammer chain-only second windup; complete folding native normal/active-first ordered transitions in all frontier/native route consumers. Preserve explicit UNKNOWN for unsupported predicates, native guard-associated routes and final admission.
