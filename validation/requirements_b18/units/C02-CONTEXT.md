# C02-CONTEXT

Class: PRODUCTION; priority: P0; batch: DEV_01

Aiming cache checks cached extension._unit against cached unit, not current registration or world. Camera, target, ADS and ray readers cross callbacks. Gameplay exit clears roots but disable/unload/general reset do not.

Requirements: 27, 44, 45, 46.

Read `C02-CONTEXT.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Make _direct_local_context and _stock_targeting_context share a current-owner check: actual current local player/unit, current smart_targeting_system registration, live world/generation, and the same native extension. Obtain native PhysicsWorld only from a currently registered world/extension.

2. Do not prefer a self-consistent stale cache before current registration in _hook_context, _hook_camera or _physics_world. Recheck all raw cached extension consumers before native access; fail closed if owner cannot be established.

3. Keep the valid stock fixed-update fallback in Psykhanium when global ALIVE is late: prove the hook/registration and current world, not a blanket ALIVE veto.

4. Centralize retirement of all three cached ownership roots on owner loss, disable, unload, reset, reconnect and relevant world replacement. Exact release/settlement may run before teardown only while its owner is current. Do not touch retired handles during cleanup.

5. Aiming camera/input/ADS/Staff/Plasma/manual-object consumers and Melee surface bridge call the same verified current context; no cross-world cached native userdata use. Native hook data valid only in its current callback unless reacquired.

6. Keep static immutable template metadata cache separate from live snapshot. If _trigger49_profile remains cached, only reuse within a proven same owner/action generation/slot/world/fixed-step and selected native config; never treat prior resource, native due or actual aim state as current. Clear this root in existing reset, owner invalidation, weapon switch, disable/unload. Reuse the fresh profile produced by responsive context for same-step routing rather than obtaining a second stale route hint.

7. Before any _physics_world or native vector/actor use, enforce C02 authoritative current unit/targeting registration and world identity; acquire for that callback and discard. Keep Psykhanium valid fallback.

8. _trigger64_mode/_trigger49_selected and _inject_fire must not make a competing route from a stale cached snapshot; consume same current mode where feasible. R01-HITSCAN-GEOMETRY reads exact current profile only.

9. Re-use parent authoritative current registration and retirement. Extend validated profile identity to both dual config indexes, native Staff primary/secondary, gas and charged ammo. No cached profile survives owner/equipment action generation change.

10. Staff marker read must be current live position-finder context, clear on native finish/owner retirement; gas cone/target scalar cache tied to same current snapshot. Missile uses existing coordinator same-pool native context; not ordinary Aiming cache.

11. Invalidate together across world replacement, disable/unload and equipment/manual transition. Keep stock valid Psykhanium fallback; pcall is not lifetime proof.

12. Current _trigger49_profile and geometry/target evaluators, staff native_plan28 and typed observers consume only validated current snapshots. F03 reads current coordinator resource/ability identity.

13. Apply existing parent current owner/world generation validation before all assigned mode camera/geometry/charge callbacks (including Plasma target_context). Do not carry retired ext/slot/action references from target snapshots into a new callback. Clear together on disable/unload/reset, owner/world replacement, reconnect. Keep native valid fallback for current valid registration and fail closed otherwise.

14. Any new group/effect/penetration or receipt uses only bounded scalar current snapshot and exact live generation, not new retained native Unit/Actor/World objects. Clear added records at existing retirement; preserve existing scratch release and existing dot guard reset. Do not attribute historical heap failure to this path.

15. Same parent _capture_smart_targeting/_direct_local_context/_stock_targeting_context/_physics_world and camera helpers; existing reset/disable lifecycle and Plasma controller reset.

16. ```json
{
  "function": "existing C02 context capture and reset",
  "edit": "Apply exact current registration/world identity checks before selected shell/chemical/projectile geometry and before reuse of any cached target/value. Clear existing cached shot-value entry and specialized snapshot on retirement/disable/unload or mode/slot invalidation; no strong reference to retired native context. Keep current valid Psykhanium fallback."
}
```

17. Reuse current Core lifecycle and Aiming reset paths.

18. Use current extension registration and unit/context generation for buff/field/skull reads; keep scalar stable native identity, timestamps and boxed positions only. Revalidate before access; clear on reset/disable/unload/owner/clock/world replacement. Do not use pcall as native lifetime proof. Preserve prior C02 corrections.

19. Coordinator _sa_reset and existing Pet lifecycle, current Core owner.

20. Retain only bounded scalar native observation identity and effect readback scoped to current owner; use existing context reset/disable/unload cleanup and immediate world acquisition. No cross-callback Actor/World/extension retention. Retire on death/respawn, owner/item/world replacement.

21. F03 observation and F01 optional scalar profiles use existing lifecycle boundaries.

22. Use existing context retirement path before early return and on death/respawn, clock or session change, disable/unload. Clear cached targeting reference, pending/force/restore/feedback, debug await and per-context fences together after lawful owned cancel while valid. Invoke invalidate_decoder_scan to invalidate private local deadline, not just mirror field. Reacquire current registered targeting extension before temporary data mutation and restoration; no stale extension or dead-unit native call. Late retired responses are no-op.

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

## Additive gameplay follow-up - B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206

- E PENDING_SOURCE: Use actual selected native game attack eligibility and collision configuration for acquisition, planning and commit. Separate visual LOS, generic LOS, native contact, destructible/nonblocking geometry, blocking geometry, stale/unknown. Unknown and blocking remain veto; preserve range, shields, native ownership, world state. No generic through-wall override, collision mutation, door mutation or fabricated hit/damage. No confirmed reproducible door case in log.

Full evidence, exact scope and implementation disposition: `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. All prior contracts remain binding.

## OFFLINE-12 additive gameplay H

Automation-only native selected ordinary weapon-slot affinity: require the currently registered matching slot for native ordinary auto-wield; use selected tweak override and concrete action behavior, not ability name. No ordinary switch plan. Preserve native dedicated item transitions, no-switch actions, qualified temporary lunge return, and exact active Precision Stance stop. Unknown classifications do not authorize automatic initiation. Apply to default, capped/proactive, survival and Penance candidates, delegated starts, pending timing and exact fresh pre-input commit. Retire on changed registered owner/equipment/context; never constrain physical F/G or retroactively cancel valid admitted successors. Use bounded selected configuration cache and current native legality, no extra scanner/writer.

Source: Shared SmartCombatAbilityCompatibility metadata and automation_slot12 policy; exact selected native configuration, template and registered read/write owner, current wielded weapon, context/start stamp. Candidate and merged-begin gate; fresh initial commit gate before Penance baseline. Desperado deferral requires compatible current ranged slot. Delegated Precision Stance start uses shared gate; active stop branch is separate. Dedicated grenade, pocketable syringe, Blitz, Relic, shield item, Drone and Claw equipment paths remain distinct; no-switch actions and native temporary unarmed lunge return preserved. Unknown unqualified transition fails closed. Native can_start and physical inputs unchanged.

Remaining: Reconcile any remaining unclassified supported concrete action variants against selected native source rather than assume exemption; A03-FG must extend existing fixture inputs and run 30 additive cases externally when authorized. Runtime/manual/return coverage and stale candidate timing remain unmeasured.

See `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. Acceptance NOT_ATTEMPTED.


## Additive gameplay requirement J - OFFLINE-19

Protect native manual and automatic reload commitments and their qualified start/continuation boundaries. Automatic injections (including personal/deployed Stimm preparation), incompatible abilities, firing, switches, maintenance, interactions and other optional input must defer. No automatic Desperado during reload or protected R intent; useful pre-reload only if non-delaying, then fresh post-terminal reevaluation. Preserve physical manual input and native reload continuation; genuine mandatory native defense with current proof may interrupt, including dodge. No generic emergency injection bypass. Do not equate non-none reload_state or ammo transfer with active or completed reload. Keep exact owned committed settlement and current owner/world/equipment/action/time; retire stale evidence. No new writer, scheduler, reload controller, native mutation or acceptance claim.

Disposition PARTIAL_SOURCE; canonical state unchanged. J supersedes conflicting automatic Desperado-during-reload expectation in G, not the historical identity or other obligations. See `validation/requirements_b18/incidents/B18-OFFLINE19-RELOAD-PROTECTION-20261207/INCIDENT_RECORD.json` and `validation/requirements_b18/incidents/B18-OFFLINE19-RELOAD-PROTECTION-20261207/RELOAD_PROTECTION_ACCEPTANCE_CASES.json`. All 44 cases NOT_ATTEMPTED.


## OFFLINE-22 additive current feedback (not a new canonical checklist or dependency)

- K CLOSE_RANGE_360_THREAT_PRIORITY: PARTIAL_SOURCE. See `validation/requirements_b18/incidents/B18-OFFLINE22-LOCAL-THREATS-ALLY-PROTECTION-TRUSTED-RESCUE-20261207/INCIDENT_RECORD.json` and `validation/requirements_b18/incidents/B18-OFFLINE22-LOCAL-THREATS-ALLY-PROTECTION-TRUSTED-RESCUE-20261207/PROTECTION_RESCUE_ACCEPTANCE_CASES.json`. Existing shared S03 deadline, native owner and independent future acceptance remain binding.
- L INCAPACITATED_ALLY_PROTECTION: PARTIAL_SOURCE. See `validation/requirements_b18/incidents/B18-OFFLINE22-LOCAL-THREATS-ALLY-PROTECTION-TRUSTED-RESCUE-20261207/INCIDENT_RECORD.json` and `validation/requirements_b18/incidents/B18-OFFLINE22-LOCAL-THREATS-ALLY-PROTECTION-TRUSTED-RESCUE-20261207/PROTECTION_RESCUE_ACCEPTANCE_CASES.json`. Existing shared S03 deadline, native owner and independent future acceptance remain binding.
- M PREEMPTIVE_STANDING_ALLY_PROTECTION: PARTIAL_SOURCE. See `validation/requirements_b18/incidents/B18-OFFLINE22-LOCAL-THREATS-ALLY-PROTECTION-TRUSTED-RESCUE-20261207/INCIDENT_RECORD.json` and `validation/requirements_b18/incidents/B18-OFFLINE22-LOCAL-THREATS-ALLY-PROTECTION-TRUSTED-RESCUE-20261207/PROTECTION_RESCUE_ACCEPTANCE_CASES.json`. Existing shared S03 deadline, native owner and independent future acceptance remain binding.
- N TRUSTED_RESCUE_VISUAL_ENHANCEMENT: IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION. See `validation/requirements_b18/incidents/B18-OFFLINE22-LOCAL-THREATS-ALLY-PROTECTION-TRUSTED-RESCUE-20261207/INCIDENT_RECORD.json` and `validation/requirements_b18/incidents/B18-OFFLINE22-LOCAL-THREATS-ALLY-PROTECTION-TRUSTED-RESCUE-20261207/PROTECTION_RESCUE_ACCEPTANCE_CASES.json`. Existing shared S03 deadline, native owner and independent future acceptance remain binding.
