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
