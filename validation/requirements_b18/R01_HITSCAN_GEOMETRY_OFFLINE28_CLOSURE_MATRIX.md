# R01-HITSCAN-GEOMETRY - OFFLINE-28 source closure

Original 16 obligations preserved; executable acceptance NOT_ATTEMPTED.

## 1. Extend _shot_first_hit with optional exact current shot profile/config argument for weapon fire callers. If no collision_tests, keep native default both ray. If configured, validate finite range and exact supported test/against/filter/radius values; call read-only HitScan.raycast and HitScan.sphere_sweep exactly according to live config (local rewind=0); merge local result tuples and order by finite hit distance, fail closed on invalid/missing result. Handle named or tuple fields like native hit_scan.lua. Do not call process_hits or attack APIs, never cache native hits across callbacks.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Preserved source-qualified OFFLINE27 implementation; see unchanged OFFLINE27 progress matrix.

## 2. Reuse existing actor/health/hostility/shield classification and first-surface acceptance after merging. Unknown/static blockers remain blockers. On equal distance prefer conservative blocker; do not claim exact server hit or bypass cover based on penetration forecast. Limit native calls to configured finite list (these eight have exactly two). Retire stale world via C02.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Preserved source-qualified OFFLINE27 implementation; see unchanged OFFLINE27 progress matrix.

## 3. Propagate exact profile through ranged direct admission, ranged candidate ray/LOS, ranged spread adapter and current center check. Leave generic melee/manual mission-object/solid-wall ray behavior unchanged unless that caller explicitly asks for a real ranged fire configuration. Native reach clamp and primary target safety are mandatory; extra AoE work is optional.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Preserved source-qualified OFFLINE27 implementation; see unchanged OFFLINE27 progress matrix.

## 4. Pass live profile at _direct_enemy19 line 299; _evaluate_enemy/forced-head candidate calls at 931,1101 and downstream LOS; spread guard at DamageAndWeakspots line736 and SpreadAdapter line160; current center and refresh callers retain same verified owner. Unknown active config fails closed for automated shooting. Corruptor/manual-object generic ray remains as its own existing path.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Preserved source-qualified OFFLINE27 implementation; see unchanged OFFLINE27 progress matrix.

## 5. Extend parent exact native hitscan profile mapping to assigned marks, hip/ADS and twirl selected index. Dual Stub ordinary .055 vs special .1; preserve actual native profile for Lasguns/Galvanic and default ray where no radius is declared. Do not invent a radius from weapon name.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Preserved source-qualified OFFLINE27 implementation; see unchanged OFFLINE27 progress matrix.

## 6. Use current validated native collision contract with native static vs dynamic geometry and appropriate filters; keep scalar estimates and exact target/zone evaluation separate.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Preserved source-qualified OFFLINE27 implementation; see unchanged OFFLINE27 progress matrix.

## 7. Pass current mode-specific armor/spread/damage profile into _estimate_noncrit_damage and target comparison. No generic sphere replacement for gas, projectile, explosion, chain or manual surface path.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Preserved source-qualified OFFLINE27 implementation; see unchanged OFFLINE27 progress matrix.

## 8. Current target evaluation, selected/urgent candidate refresh, trigger admission and manual/native current geometry read all call the existing corrected path.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Preserved source-qualified OFFLINE27 implementation; see unchanged OFFLINE27 progress matrix.

## 9. Extend parent optional exact selected fire_config argument at all current fire callers (not melee/manual mission-object). For each of these seven marks use actual current config collision_tests, finite native range and configured static ray/dynamic sphere radius. P2 hip (all marks) retains native default combined ray; P2 M1 no penetration. Use existing native read-only ray/sphere APIs at local rewind0 with exact filters, merge/order by finite distance, conservatively block ties, preserve native shield/first surface/hostility safety and current world validity. No process_hits, no damage invocation, no cross-callback native hit storage.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Preserved source-qualified OFFLINE27 implementation; see unchanged OFFLINE27 progress matrix.

## 10. In SmartAoEValue.native_profile and choose, extend existing native penetration branch only for resolved P2M2/M3 scan.damage.penetration and actual collision contract. Depth .75 applies to native ObjectPenetration exit, not an enemy count. For ADS use .05 width; hip default ray cannot be converted into a guessed sphere: any additional opportunity requires same verified scalar aligned native surfaces, otherwise keep first contact only. Use existing known armor stop/hitmass guards and native target_index_increase as forecast input, never as guaranteed contact. Compare bounded optional native direct/penetration effect with ordinary current best, not by P2 name.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** SmartAimingWeaponAndVisibility._native_contact_forecast29: decision-local exact selected collision query; ordered current actor contacts, native armor and hitmass, noncritical target-index progression, same-unit ObjectPenetration exit/thickness bound .75; SmartAoEValue.native_profile and choose_contacts29 compare actual ordinary winner on its own same query; no estimated aligned sphere or invented downstream hit.

## 11. For plasma retain existing native light/charged impact/armor-conditional geometry but distinguish selected action and actual current zone/arming/armor/exit. For Phosphor share geometry but effect contract belongs to R03-PHOSPHOR-VALUE. Preserve existing Bolt/Arc/R02 geometry work, optional S03 budget, no forced penetration through unverified static cover.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Same selected Plasma light/charged configuration and actual current zone/arming/armor/exit now flow through ordered contacts. Armor-conditioned estimated exit is separately identified using pinned native extent formula; actual static exit requires native same-unit witness. Conditional impact/exit geometry is kept separately from confirmed server effects; only qualified direct contacts enter optional comparison. Full splash/crit/kill-effect valuation remains in original DEV38; Phosphor geometry retained for DEV37.

## 12. _weapon_aim_profile / SmartFireCycle.live_description supply current exact config; _fire_alignment and direct ordinary admission, ranged candidate ray/LOS, center/zone/spread callers pass explicit config; optional AoE group consumes only current-generation verified surfaces.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** SmartAimingTargetEvaluation._evaluate_enemy transports the actual candidate and current ordinary winner into the existing shared optional deadline, then calls the existing geometry owner with per-anchor point and zone. SmartAoEValue.choose consumes only same-query selected configuration and valid native ordered contacts, stops on uncertainty, no cross-frame hit cache.

## 13. R03-PLASMA-PLAN and R03-PHOSPHOR-VALUE use shared forecast, no independent geometry cache.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Preserved source-qualified OFFLINE27 implementation; see unchanged OFFLINE27 progress matrix.

## 14. {'function': '_shot_first_hit / _weapon_aim_profile', 'edit': 'Use parent selected native collision-test contract from exact active/prospective configuration. Preserve static ray separately from actual dynamic sphere; use native filters and tuple semantics, merge earliest admissible contact without assuming wide ray is same native result. M2 must change radius when actual mode changes. Do not cache native hit actor past context retirement.'}

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Preserved source-qualified OFFLINE27 implementation; see unchanged OFFLINE27 progress matrix.

## 15. {'function': '_select_live_damage_destination', 'edit': 'Consume only native-geometry-backed candidate validity and correct current armor/zone. If safe selected geometry cannot be established, leave uncertain; never widen target selection from weapon name.'}

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Preserved source-qualified OFFLINE27 implementation; see unchanged OFFLINE27 progress matrix.

## 16. Use parent geometry resolver in existing aim and fire readiness, not a new ray owner.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Preserved source-qualified OFFLINE27 implementation; see unchanged OFFLINE27 progress matrix.

Conditional effects, actual 1.14 native surface ordering and server results remain independent runtime evidence. No new geometry owner, native modification, or guaranteed additional damage.
