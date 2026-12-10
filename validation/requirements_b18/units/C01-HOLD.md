# C01-HOLD

Class: PRODUCTION; priority: P0; batch: DEV_02

Physical hard override advances the offensive intent epoch and deletes a committed ranged-special request; the next hard-override timeout return also bypasses the existing cancel hold. False weapon_extra_hold is a legal offensive release of the native shield-pistol windup.

Requirements: 21, 22, 23, 24, 26, 27, 29, 30, 44, 45.

Read `C01-HOLD.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Before changing epoch, capture whether ranged_push_owned25 proves the active exact windup. Distinguish an uncommitted request from an owned native hold.

2. Retire uncommitted request immediately; for committed cancellation preserve only its exact cancel-stage ownership across the intent-epoch change. The old epoch is not valid by itself: rebind the same checked native generation to the new epoch or use the existing cancel-state predicate with a separately verified cancellation generation.

3. Apply the already-owned true HOLD on the physical early-return branch AND subsequent hard-override-window early return when native windup is still the exact owner and physical special has not taken ownership. Do not replay/consume reload, interact, ability, movement or real physical special. Do not inject a competing automatic wield on the manual branch.

4. Retire immediately on actual action/context/start/slot/handler/world replacement, native cancellation/terminal, or real physical special takeover. Maintain native-admitted cancellation/wield only on existing automatic cancellation path.

5. Use the existing Core parser writer in parse_input140; callers of _cancel_ranged_push25 remain on the existing transaction. Do not create another input owner; keep Defense and Aiming reading current cancellation state.

6. Retain the exact already-admitted native windup cancellation obligation through hard physical override before intent epoch invalidation. Do not retain an unadmitted request or arm another contact. On Arc, preserve HOLD while exact original native windup remains and relinquish only at legitimate native interruption or physical special takeover. On P3, preserve cancellation even after light expires and before/after heavy duration becomes legal. Do not emit a false HOLD to cancel.

7. Reuse existing native wield/dodge/physical interruption and native currentness checks. Require real observation that the old owner is gone; if same handler action but context/start changed, retire without writing. Never preserve synthetic hold into a different generation.

8. Extend the existing hard override path and cancel branch only; R01-CONTACT shares this exact owner. Preserve physical reload/interact/F/G/wield and special inputs.

9. Apply parent cancellation obligation to exact native owned LMB charge generation within existing NativeInput controller: preserve pending/drain cancellation identity after sending nonfiring reload/physical input; keep only owed existing hold while same native charge still owns parser. Do not fabricate extra physical command or replay.

10. Retire obligation when matching real native interruption/equipment generation loss/actual physical takeover or real committed release occurs, not merely when reload input was emitted. If native preflight fails, follow existing fail-closed recovery; no universal indefinite hold or artificial release.

11. Preserve intentional partial magazine + real reserve + legal immediate reload admission at 888-902. Never remove this safety gate to make auto full-clip charge possible.

12. Classify forced native stun/action_end/full-charge timeout separately from planned release; do not mark as successful cancellation or unconditionally suppress native forced action.

13. For held special contact/twirl/Gauntlet use existing Core parent exact hold obligation; Staff current manual charge/recovery remains separate valid owner.

14. NativeInput.manual_handoff, drain_tick, cancel_charge and tick retirement share same exact native charge obligation; Core arbiter does not create second LMB owner. ResponsiveTrigger honors physical input and valid owner; native receipt records real terminal.

15. Extend existing exact receipt admission at brace write: capture handler/component/unit/slot/template/fixed/current context and current target generation, requested raw action_two_hold, native expected action_charge. Hold only while exact pending request can still be resolved; on observed native start bind context/start/used_input, never claim a physical brace or replaced generation. Keep existing boolean only as derived state. Rejection/timeout/invalid generation retires pending; physical RMB remains unchanged, manual assist separate. On LMB admitted record exact current brace->action_shoot_charged context; actual shot/payment/terminal via R01-NATIVE-RECEIPT.

16. P2M3 charge root release is native false LMB; ADS fully_charged and action_end/stun may fire without synthetic release. Extend parent exact cancellation-hold/drain to actual native allowed interruptions and terminal, no new hold after invalidation. P2M3 Extra windup action_end also chains slash: distinguish a native forced contact after owned interruption from actual cancel; preserve physical command and never replay it.

17. Keep existing physical hard override, manual LMB/RMB cooperation, guard/dodge, equipment/disable invalidation and native uninterruptible time. Plasma RMB false is brace cancel, not a shot; do not apply shield-pistol false-hold semantics universally. Direct quick LMB root can native chain automatically/stun; retire exact owner, do not issue extra press.

18. Existing Core parser and Aiming specialized controller remain sole writers; use parent native receipt object and existing native live_validator; no duplicate native hooks.

19. ```json
{
  "function": "parse_input140 hard_override and hard_override_until branches",
  "edit": "Capture existing exact owned windup before incrementing epoch or clearing requests. Keep only the existing cancellation-hold identity while native action/handler/template/slot/context/clock and simulation are still the same; return actual hard physical input untouched. Uncommitted request retires immediately. In the followup hard window do not bypass the hold-retirement writer."
}
```

20. ```json
{
  "function": "ranged_push_owned25 / _cancel_ranged_push25 and manual_handoff25 branch",
  "edit": "Differentiate physical Extra ownership from unrelated LMB/RMB/reload/interact/ability/dodge. Preserve exact cancel HOLD until genuine native interruption, native wield, verified block/shoot transition, physical Extra takeover, or actual context invalidation. Do not replay physical input and do not manufacture a release in replacement generation. Native allowed shoot/block transitions remain available."
}
```

21. Use original Core cache writer and existing Defense request; Shield block and P2 special release routes recheck exact native branch.

22. Extend existing C01-HOLD invariant to exact owned Psyker aim release and SmartPet G aim; retain grenade_cancel25 and OrderReliability existing native RMB cancellation. Do not remove live hold until native cancel/wield/manual own takeover or invalid generation. Uncommitted request retires without hold; post-release observer must never sustain hold. Do not infer an additional distinct hard-override defect from this shared requirement.

23. Core current writer and existing SmartPet wrapper only.

24. Capture the exact currently owned native aim generation before advancing intent/epoch or clearing tx; retain only the necessary existing synthetic overhand cancellation hold through same-generation native stop/retirement. Reuse grenade_cancel25, not a separate writer.

25. In grenade_cancel25 apply the existing pending generation equality guard to all ordinary throwables too, not only shield/physical cases. Fail closed if exact native owner no longer matches. Distinguish underhand RMB stop from overhand false HOLD release.

26. In _sa_parse_input and Policy.step route live owned overhand cancellation before generic done/clearing in defense/manual/UI/physical takeover branches where still valid; deliver actual physical commands unchanged, do not block genuine player release or native interruption. For manual_wielded require explicit current-owner adoption before using automatic release predicate.

27. Retire uncommitted request immediately if no matching live owned aim. Cancel pending on actual generation/slot/context replacement; do not extend stale hold or restore wrong previous owner.

28. Existing Core integration and coordinator -> InputRuntime; P.step must not unconditionally drop live owned hold before native cancel arbitration.

29. Sample all physical LMB/RMB/F/G/wield before existing cache edits; carry real input untouched to native owner. Reuse order cancellation hold/abort functions and parent C01 invariants. Bind restore to exact admitted old equip/command generation, current physical ownership and actual native interruption; no synthetic restore if manual/native transition won. Same-frame physical input aborts local auto intent without stealing held native cancel route. Puzzle manual cancellation affects only matching serial.

## Provenance
- SMARTTIDE_B18_FINAL_IMPLEMENTATION_WORK_QUEUE.json
- BATCH_RANGED_01_IMPLEMENTATION_UNITS.json
- BATCH_RANGED_02_IMPLEMENTATION_UNITS.json
- BATCH_RANGED_03_IMPLEMENTATION_UNITS.json
- BATCH_RANGED_04_IMPLEMENTATION_UNITS.json
- BATCH_FG_01_IMPLEMENTATION_UNITS.json
- BATCH_FG_02_IMPLEMENTATION_UNITS.json
- BATCH_PENANCES_01_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.

## OFFLINE-12 additive gameplay H

Automation-only native selected ordinary weapon-slot affinity: require the currently registered matching slot for native ordinary auto-wield; use selected tweak override and concrete action behavior, not ability name. No ordinary switch plan. Preserve native dedicated item transitions, no-switch actions, qualified temporary lunge return, and exact active Precision Stance stop. Unknown classifications do not authorize automatic initiation. Apply to default, capped/proactive, survival and Penance candidates, delegated starts, pending timing and exact fresh pre-input commit. Retire on changed registered owner/equipment/context; never constrain physical F/G or retroactively cancel valid admitted successors. Use bounded selected configuration cache and current native legality, no extra scanner/writer.

Source: Shared SmartCombatAbilityCompatibility metadata and automation_slot12 policy; exact selected native configuration, template and registered read/write owner, current wielded weapon, context/start stamp. Candidate and merged-begin gate; fresh initial commit gate before Penance baseline. Desperado deferral requires compatible current ranged slot. Delegated Precision Stance start uses shared gate; active stop branch is separate. Dedicated grenade, pocketable syringe, Blitz, Relic, shield item, Drone and Claw equipment paths remain distinct; no-switch actions and native temporary unarmed lunge return preserved. Unknown unqualified transition fails closed. Native can_start and physical inputs unchanged.

Remaining: Reconcile any remaining unclassified supported concrete action variants against selected native source rather than assume exemption; A03-FG must extend existing fixture inputs and run 30 additive cases externally when authorized. Runtime/manual/return coverage and stale candidate timing remain unmeasured.

See `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. Acceptance NOT_ATTEMPTED.


## Additive gameplay requirement J - OFFLINE-19

Protect native manual and automatic reload commitments and their qualified start/continuation boundaries. Automatic injections (including personal/deployed Stimm preparation), incompatible abilities, firing, switches, maintenance, interactions and other optional input must defer. No automatic Desperado during reload or protected R intent; useful pre-reload only if non-delaying, then fresh post-terminal reevaluation. Preserve physical manual input and native reload continuation; genuine mandatory native defense with current proof may interrupt, including dodge. No generic emergency injection bypass. Do not equate non-none reload_state or ammo transfer with active or completed reload. Keep exact owned committed settlement and current owner/world/equipment/action/time; retire stale evidence. No new writer, scheduler, reload controller, native mutation or acceptance claim.

Disposition PARTIAL_SOURCE; canonical state unchanged. J supersedes conflicting automatic Desperado-during-reload expectation in G, not the historical identity or other obligations. See `validation/requirements_b18/incidents/B18-OFFLINE19-RELOAD-PROTECTION-20261207/INCIDENT_RECORD.json` and `validation/requirements_b18/incidents/B18-OFFLINE19-RELOAD-PROTECTION-20261207/RELOAD_PROTECTION_ACCEPTANCE_CASES.json`. All 44 cases NOT_ATTEMPTED.
