# R01-HITSCAN-GEOMETRY - OFFLINE-27 source progress

Original checklist unchanged. Formal acceptance NOT_ATTEMPTED. Pinned 1.13.4 source and current 1.14 runtime boundary remain distinct.

## 1. Extend _shot_first_hit with optional exact current shot profile/config argument for weapon fire callers. If no collision_tests, keep native default both ray. If configured, validate finite range and exact supported test/against/filter/radius values; call read-only HitScan.raycast and HitScan.sphere_sweep exactly according to live config (local rewind=0); merge local result tuples and order by finite hit distance, fail closed on invalid/missing result. Handle named or tuple fields like native hit_scan.lua. Do not call process_hits or attack APIs, never cache native hits across callbacks.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** _selected_collision28/collision_hits28/_shot_first_hit: exact current profile, selected native config, range clamp, default ray, configured static-ray/dynamic-sphere tuple merge. Native query failure/missing result UNKNOWN; no native attack or process_hits.

**Limits:** Existing final native admission, manual input, resource and receipt authority remain independent; no executable validation.

## 2. Reuse existing actor/health/hostility/shield classification and first-surface acceptance after merging. Unknown/static blockers remain blockers. On equal distance prefer conservative blocker; do not claim exact server hit or bypass cover based on penetration forecast. Limit native calls to configured finite list (these eight have exactly two). Retire stale world via C02.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** _shot_first_hit preserves actor/health/hostility/shield classification and conservative first-surface tie/unknown blocker; current world checked, no native hit retention.

**Limits:** Existing final native admission, manual input, resource and receipt authority remain independent; no executable validation.

## 3. Propagate exact profile through ranged direct admission, ranged candidate ray/LOS, ranged spread adapter and current center check. Leave generic melee/manual mission-object/solid-wall ray behavior unchanged unless that caller explicitly asks for a real ranged fire configuration. Native reach clamp and primary target safety are mandatory; extra AoE work is optional.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** _direct_enemy19, _fire_alignment, ranged candidate/ray/LOS, spread adapter and center paths transport current profile. Generic mission-object/melee/manual geometry remains separate.

**Limits:** Existing final native admission, manual input, resource and receipt authority remain independent; no executable validation.

## 4. Pass live profile at _direct_enemy19 line 299; _evaluate_enemy/forced-head candidate calls at 931,1101 and downstream LOS; spread guard at DamageAndWeakspots line736 and SpreadAdapter line160; current center and refresh callers retain same verified owner. Unknown active config fails closed for automated shooting. Corruptor/manual-object generic ray remains as its own existing path.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** TargetEvaluation._evaluate_enemy/_evaluate_forced_head, DamageAndWeakspots._v45_pellet_damage, SpreadAdapter, TargetSelection and native telemetry share selected config; no wrong positional config index.

**Limits:** Existing final native admission, manual input, resource and receipt authority remain independent; no executable validation.

## 5. Extend parent exact native hitscan profile mapping to assigned marks, hip/ADS and twirl selected index. Dual Stub ordinary .055 vs special .1; preserve actual native profile for Lasguns/Galvanic and default ray where no radius is declared. Do not invent a radius from weapon name.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** _weapon_aim_profile obtains selected native action and actual base/special/indexed configuration from registered owner. Selected config table supplies radius and range, not mark name. Recheck template/action/current index/special and context at query.

**Limits:** Existing final native admission, manual input, resource and receipt authority remain independent; no executable validation.

## 6. Use current validated native collision contract with native static vs dynamic geometry and appropriate filters; keep scalar estimates and exact target/zone evaluation separate.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Native static vs dynamic query and actual validated current zone distinct from forecast scalar. Actor-specific fallback uses live native actor-to-zone mapping, not reference shape data.

**Limits:** Existing final native admission, manual input, resource and receipt authority remain independent; no executable validation.

## 7. Pass current mode-specific armor/spread/damage profile into _estimate_noncrit_damage and target comparison. No generic sphere replacement for gas, projectile, explosion, chain or manual surface path.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Existing mode-specific damage, armor and spread remain in the common selected profile. Non-hitscan geometry owners retain generic or original specialized paths.

**Limits:** Existing final native admission, manual input, resource and receipt authority remain independent; no executable validation.

## 8. Current target evaluation, selected/urgent candidate refresh, trigger admission and manual/native current geometry read all call the existing corrected path.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Current target/refresh/trigger/spread/center readers use same resolver; explicit unknown selected geometry does not authorize a new automatic action.

**Limits:** Existing final native admission, manual input, resource and receipt authority remain independent; no executable validation.

## 9. Extend parent optional exact selected fire_config argument at all current fire callers (not melee/manual mission-object). For each of these seven marks use actual current config collision_tests, finite native range and configured static ray/dynamic sphere radius. P2 hip (all marks) retains native default combined ray; P2 M1 no penetration. Use existing native read-only ray/sphere APIs at local rewind0 with exact filters, merge/order by finite distance, conservatively block ties, preserve native shield/first surface/hostility safety and current world validity. No process_hits, no damage invocation, no cross-callback native hit storage.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** P2 default hip ray and actual ADS config handled by selected configuration contract, no mark-name radius or penetration admission.

**Limits:** Existing final native admission, manual input, resource and receipt authority remain independent; no executable validation.

## 10. In SmartAoEValue.native_profile and choose, extend existing native penetration branch only for resolved P2M2/M3 scan.damage.penetration and actual collision contract. Depth .75 applies to native ObjectPenetration exit, not an enemy count. For ADS use .05 width; hip default ray cannot be converted into a guessed sphere: any additional opportunity requires same verified scalar aligned native surfaces, otherwise keep first contact only. Use existing known armor stop/hitmass guards and native target_index_increase as forecast input, never as guaranteed contact. Compare bounded optional native direct/penetration effect with ordinary current best, not by P2 name.

**Current:** PARTIAL_SOURCE

**Actual source:** SmartAoEValue.native_profile and choose still lack P2M2/M3 conditional downstream native penetration value from same-ray aligned ordered surfaces, selected hitmass/armor stop and actual ObjectPenetration exit. Actual selected collision/first-contact transport is implemented. No unverified second contact credited by this new source. Required next change: extend the existing optional group evaluation with per-anchor decision-local current selected-ray contact evidence and native armor/hitmass/exit checks; keep first contact only when evidence unavailable.

**Limits:** Existing final native admission, manual input, resource and receipt authority remain independent; no executable validation.

## 11. For plasma retain existing native light/charged impact/armor-conditional geometry but distinguish selected action and actual current zone/arming/armor/exit. For Phosphor share geometry but effect contract belongs to R03-PHOSPHOR-VALUE. Preserve existing Bolt/Arc/R02 geometry work, optional S03 budget, no forced penetration through unverified static cover.

**Current:** PARTIAL_SOURCE

**Actual source:** Plasma existing selected light/charged profile and armor-conditional scoring preserved; corrected native first-contact geometry applies when exact current config exists. Existing SmartAoEValue plasma line forecast still uses geometric candidate alignment rather than exact same-ray ordered surface witnesses for downstream arming/exit; reconcile in same optional group owner. Full plasma and phosphor value belong to DEV38/37; do not claim a static exit.

**Limits:** Existing final native admission, manual input, resource and receipt authority remain independent; no executable validation.

## 12. _weapon_aim_profile / SmartFireCycle.live_description supply current exact config; _fire_alignment and direct ordinary admission, ranged candidate ray/LOS, center/zone/spread callers pass explicit config; optional AoE group consumes only current-generation verified surfaces.

**Current:** PARTIAL_SOURCE

**Actual source:** SmartFireCycle.live_description and _weapon_aim_profile provide exact selected config. Direct/current zone/center/spread paths transport it. Optional AoE group still requires exact per-anchor current-generation downstream contact evidence (ordinal 10/11), no persistent native hit cache.

**Limits:** Existing final native admission, manual input, resource and receipt authority remain independent; no executable validation.

## 13. R03-PLASMA-PLAN and R03-PHOSPHOR-VALUE use shared forecast, no independent geometry cache.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Existing shared geometry owner available for later R03-PLASMA-PLAN and R03-PHOSPHOR-VALUE; their complete value planning remains later existing units, not new dependencies.

**Limits:** Existing final native admission, manual input, resource and receipt authority remain independent; no executable validation.

## 14. {'function': '_shot_first_hit / _weapon_aim_profile', 'edit': 'Use parent selected native collision-test contract from exact active/prospective configuration. Preserve static ray separately from actual dynamic sphere; use native filters and tuple semantics, merge earliest admissible contact without assuming wide ray is same native result. M2 must change radius when actual mode changes. Do not cache native hit actor past context retirement.'}

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Explicit live config static ray/dynamic sphere uses actual native radius/filter; same selected base/special/index authority rechecked. Native hits local only.

**Limits:** Existing final native admission, manual input, resource and receipt authority remain independent; no executable validation.

## 15. {'function': '_select_live_damage_destination', 'edit': 'Consume only native-geometry-backed candidate validity and correct current armor/zone. If safe selected geometry cannot be established, leave uncertain; never widen target selection from weapon name.'}

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** _final_damage_candidates and _select_live_damage_destination consume first-contact validated current unit/zone/armor. Additional actor centers bounded under existing optional deadline; missing actor identity retires lock rather than asserting weakspot.

**Limits:** Existing final native admission, manual input, resource and receipt authority remain independent; no executable validation.

## 16. Use parent geometry resolver in existing aim and fire readiness, not a new ray owner.

**Current:** IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION

**Actual source:** Existing _shot_first_hit and _ray_first_hit are the sole corrected ray owner; no duplicate scanner, geometry cache or independent input owner.

**Limits:** Existing final native admission, manual input, resource and receipt authority remain independent; no executable validation.


## Exact remaining source

- Ordinal 10 - SmartAoEValue.native_profile and choose still lack P2M2/M3 conditional downstream native penetration value from same-ray aligned ordered surfaces, selected hitmass/armor stop and actual ObjectPenetration exit. Actual selected collision/first-contact transport is implemented. No unverified second contact credited by this new source. Required next change: extend the existing optional group evaluation with per-anchor decision-local current selected-ray contact evidence and native armor/hitmass/exit checks; keep first contact only when evidence unavailable.
- Ordinal 11 - Plasma existing selected light/charged profile and armor-conditional scoring preserved; corrected native first-contact geometry applies when exact current config exists. Existing SmartAoEValue plasma line forecast still uses geometric candidate alignment rather than exact same-ray ordered surface witnesses for downstream arming/exit; reconcile in same optional group owner. Full plasma and phosphor value belong to DEV38/37; do not claim a static exit.
- Ordinal 12 - SmartFireCycle.live_description and _weapon_aim_profile provide exact selected config. Direct/current zone/center/spread paths transport it. Optional AoE group still requires exact per-anchor current-generation downstream contact evidence (ordinal 10/11), no persistent native hit cache.
