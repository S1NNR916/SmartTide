# R01-HITSCAN-GEOMETRY

Class: PRODUCTION; priority: P1; batch: DEV_25

SmartAimingWeaponAndVisibility._shot_first_hit always invokes a generic HitScan.raycast both/filter at 674-675. Eight assigned templates use native separate statics ray + dynamics sphere queries. Native ActionShootHitScan._shoot merges/sorts configured collision results. A generic center ray can omit an earlier native sphere actor; direct targeting/weakspot/safety can disagree with native first surface. Default-ray seven assigned marks do not need a different geometry path.

Requirements: 3, 4, 6, 7, 8, 27, 44, 47.

Read `R01-HITSCAN-GEOMETRY.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Extend _shot_first_hit with optional exact current shot profile/config argument for weapon fire callers. If no collision_tests, keep native default both ray. If configured, validate finite range and exact supported test/against/filter/radius values; call read-only HitScan.raycast and HitScan.sphere_sweep exactly according to live config (local rewind=0); merge local result tuples and order by finite hit distance, fail closed on invalid/missing result. Handle named or tuple fields like native hit_scan.lua. Do not call process_hits or attack APIs, never cache native hits across callbacks.

2. Reuse existing actor/health/hostility/shield classification and first-surface acceptance after merging. Unknown/static blockers remain blockers. On equal distance prefer conservative blocker; do not claim exact server hit or bypass cover based on penetration forecast. Limit native calls to configured finite list (these eight have exactly two). Retire stale world via C02.

3. Propagate exact profile through ranged direct admission, ranged candidate ray/LOS, ranged spread adapter and current center check. Leave generic melee/manual mission-object/solid-wall ray behavior unchanged unless that caller explicitly asks for a real ranged fire configuration. Native reach clamp and primary target safety are mandatory; extra AoE work is optional.

4. Pass live profile at _direct_enemy19 line 299; _evaluate_enemy/forced-head candidate calls at 931,1101 and downstream LOS; spread guard at DamageAndWeakspots line736 and SpreadAdapter line160; current center and refresh callers retain same verified owner. Unknown active config fails closed for automated shooting. Corruptor/manual-object generic ray remains as its own existing path.

5. Extend parent exact native hitscan profile mapping to assigned marks, hip/ADS and twirl selected index. Dual Stub ordinary .055 vs special .1; preserve actual native profile for Lasguns/Galvanic and default ray where no radius is declared. Do not invent a radius from weapon name.

6. Use current validated native collision contract with native static vs dynamic geometry and appropriate filters; keep scalar estimates and exact target/zone evaluation separate.

7. Pass current mode-specific armor/spread/damage profile into _estimate_noncrit_damage and target comparison. No generic sphere replacement for gas, projectile, explosion, chain or manual surface path.

8. Current target evaluation, selected/urgent candidate refresh, trigger admission and manual/native current geometry read all call the existing corrected path.

9. Extend parent optional exact selected fire_config argument at all current fire callers (not melee/manual mission-object). For each of these seven marks use actual current config collision_tests, finite native range and configured static ray/dynamic sphere radius. P2 hip (all marks) retains native default combined ray; P2 M1 no penetration. Use existing native read-only ray/sphere APIs at local rewind0 with exact filters, merge/order by finite distance, conservatively block ties, preserve native shield/first surface/hostility safety and current world validity. No process_hits, no damage invocation, no cross-callback native hit storage.

10. In SmartAoEValue.native_profile and choose, extend existing native penetration branch only for resolved P2M2/M3 scan.damage.penetration and actual collision contract. Depth .75 applies to native ObjectPenetration exit, not an enemy count. For ADS use .05 width; hip default ray cannot be converted into a guessed sphere: any additional opportunity requires same verified scalar aligned native surfaces, otherwise keep first contact only. Use existing known armor stop/hitmass guards and native target_index_increase as forecast input, never as guaranteed contact. Compare bounded optional native direct/penetration effect with ordinary current best, not by P2 name.

11. For plasma retain existing native light/charged impact/armor-conditional geometry but distinguish selected action and actual current zone/arming/armor/exit. For Phosphor share geometry but effect contract belongs to R03-PHOSPHOR-VALUE. Preserve existing Bolt/Arc/R02 geometry work, optional S03 budget, no forced penetration through unverified static cover.

12. _weapon_aim_profile / SmartFireCycle.live_description supply current exact config; _fire_alignment and direct ordinary admission, ranged candidate ray/LOS, center/zone/spread callers pass explicit config; optional AoE group consumes only current-generation verified surfaces.

13. R03-PLASMA-PLAN and R03-PHOSPHOR-VALUE use shared forecast, no independent geometry cache.

14. ```json
{
  "function": "_shot_first_hit / _weapon_aim_profile",
  "edit": "Use parent selected native collision-test contract from exact active/prospective configuration. Preserve static ray separately from actual dynamic sphere; use native filters and tuple semantics, merge earliest admissible contact without assuming wide ray is same native result. M2 must change radius when actual mode changes. Do not cache native hit actor past context retirement."
}
```

15. ```json
{
  "function": "_select_live_damage_destination",
  "edit": "Consume only native-geometry-backed candidate validity and correct current armor/zone. If safe selected geometry cannot be established, leave uncertain; never widen target selection from weapon name."
}
```

16. Use parent geometry resolver in existing aim and fire readiness, not a new ray owner.

## Provenance
- BATCH_RANGED_01_IMPLEMENTATION_UNITS.json
- BATCH_RANGED_02_IMPLEMENTATION_UNITS.json
- BATCH_RANGED_03_IMPLEMENTATION_UNITS.json
- BATCH_RANGED_04_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.

## Additive gameplay follow-up - B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206

- E PENDING_SOURCE: Use actual selected native game attack eligibility and collision configuration for acquisition, planning and commit. Separate visual LOS, generic LOS, native contact, destructible/nonblocking geometry, blocking geometry, stale/unknown. Unknown and blocking remain veto; preserve range, shields, native ownership, world state. No generic through-wall override, collision mutation, door mutation or fabricated hit/damage. No confirmed reproducible door case in log.

Full evidence, exact scope and implementation disposition: `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. All prior contracts remain binding.


## OFFLINE-22 additive current feedback (not a new canonical checklist or dependency)

- K CLOSE_RANGE_360_THREAT_PRIORITY: PARTIAL_SOURCE. See `validation/requirements_b18/incidents/B18-OFFLINE22-LOCAL-THREATS-ALLY-PROTECTION-TRUSTED-RESCUE-20261207/INCIDENT_RECORD.json` and `validation/requirements_b18/incidents/B18-OFFLINE22-LOCAL-THREATS-ALLY-PROTECTION-TRUSTED-RESCUE-20261207/PROTECTION_RESCUE_ACCEPTANCE_CASES.json`. Existing shared S03 deadline, native owner and independent future acceptance remain binding.
- L INCAPACITATED_ALLY_PROTECTION: PARTIAL_SOURCE. See `validation/requirements_b18/incidents/B18-OFFLINE22-LOCAL-THREATS-ALLY-PROTECTION-TRUSTED-RESCUE-20261207/INCIDENT_RECORD.json` and `validation/requirements_b18/incidents/B18-OFFLINE22-LOCAL-THREATS-ALLY-PROTECTION-TRUSTED-RESCUE-20261207/PROTECTION_RESCUE_ACCEPTANCE_CASES.json`. Existing shared S03 deadline, native owner and independent future acceptance remain binding.
- M PREEMPTIVE_STANDING_ALLY_PROTECTION: PARTIAL_SOURCE. See `validation/requirements_b18/incidents/B18-OFFLINE22-LOCAL-THREATS-ALLY-PROTECTION-TRUSTED-RESCUE-20261207/INCIDENT_RECORD.json` and `validation/requirements_b18/incidents/B18-OFFLINE22-LOCAL-THREATS-ALLY-PROTECTION-TRUSTED-RESCUE-20261207/PROTECTION_RESCUE_ACCEPTANCE_CASES.json`. Existing shared S03 deadline, native owner and independent future acceptance remain binding.


## OFFLINE-27 source progress

IN_PROGRESS. See `validation/requirements_b18/R01_HITSCAN_GEOMETRY_OFFLINE27_PROGRESS_MATRIX.md`. Exact selected config geometry, owner and actor-zone transport implemented. Remaining ordinals 10, 11, 12.


## OFFLINE-28 current-source closure

IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION (16/16 original source obligations). See `validation/requirements_b18/R01_HITSCAN_GEOMETRY_OFFLINE28_CLOSURE_MATRIX.md`. Conditional outcome/value and runtime acceptance are distinct.
