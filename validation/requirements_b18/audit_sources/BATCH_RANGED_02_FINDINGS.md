# SMART FAMILY B18 - RANGED_02 focused static source audit

MODE=FOCUSED_STATIC_SOURCE_AUDIT; checkpoint=0412-02; branch=smartfamily-143-b18. Production modification and executable validation: NO.

## 1. Scope and provenance

Original CSV ranged positions 16-30, before any delta. All 15 identities verified in original order; original FINAL omission list has 0 assigned records because RANGED scope override includes already classified records. RANGED_01 identities excluded by actual identity set. Original 199 inventory positions, 50 groups, 65 ranged marks, 1,560 ranged matrix positions, 2,286 historical fire observations and 19 historical required offline gate definitions remain unchanged.

Archive SHA-256 `22a8dfc0f35ae99295d2bf9e3ca8f6f84207a9c8f2153ba16aeb09725739934e` independently verified. Canonical production SHA-256 `ef2ae1a193d43c48b8bbca940a179e027a05eb92ba25c9ccc00487b783785356` carried from FINAL, not recomputed. 79 cited files verified byte-for-byte against the ZIP. Actual source inspected as data only, no candidate module, compiler, harness, benchmark, profiling, determinism, native binary or game run.

Scope decisions: do not reopen the working Staff controllers or move the missile to ordinary secondary; use prior exact input/receipt/geometry owners. An assigned identity can need shared corrections even if its native cadence is already implemented. All source classifications below are production change required, not failures of every behavior.

## 2. Accounting

| Measure | Count |
|---|---:|
| assigned | 15 |
| inspected | 15 |
| resolved | 15 |
| unresolved | 0 |
| confirmed production change required | 15 |
| implemented awaiting validation | 0 |
| acceptance positions | 360 |
| original matrix mapped | 236 |
| original matrix blank | 124 |
| original registered field positions | 236 |
| new mappings to registered case | 3 |
| requires exact case registration | 42 |
| native absence positions | 55 |
| non secondary scope proof positions | 24 |
| historical fire observation positions | 398 |
| historical join groups | 171 |
| max historical group multiplicity | 20 |
| historical case registrations missing | 0 |
| new production units | 1 |
| existing production unit extensions | 10 |
| existing acceptance unit extensions | 3 |
| total units or extensions | 14 |

Matrix statuses are mapping/proof requirements, not observed PASS. Additional required cases may be unregistered or require new assertions; counts of field positions are not counts of distinct fixture IDs. Historical current-case registration does not prove receipt availability or cardinality. All actual acceptance is NOT_ATTEMPTED or NOT_VERIFIED.

| Ranged ordinal | Original CSV line | Identity | Original status | Closure | Matrix | Historical fire | Distinct keys |
|---:|---:|---|---|---|---:|---:|---:|
| 16 | 88 | `dual_autopistols_p1_m1` | IMPLEMENTED_AWAITING_VALIDATION | PRODUCTION_CHANGE_REQUIRED | 24 | 50 | 19 |
| 17 | 89 | `missile_launcher` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | PRODUCTION_CHANGE_REQUIRED | 24 | 0 | 0 |
| 18 | 90 | `dual_stubpistols_p1_m1` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | PRODUCTION_CHANGE_REQUIRED | 24 | 44 | 22 |
| 19 | 91 | `flamer_p1_m1` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | PRODUCTION_CHANGE_REQUIRED | 24 | 36 | 13 |
| 20 | 92 | `forcestaff_p1_m1` | IMPLEMENTED_AWAITING_VALIDATION | PRODUCTION_CHANGE_REQUIRED | 24 | 18 | 12 |
| 21 | 93 | `forcestaff_p2_m1` | IMPLEMENTED_AWAITING_VALIDATION | PRODUCTION_CHANGE_REQUIRED | 24 | 56 | 13 |
| 22 | 94 | `forcestaff_p3_m1` | IMPLEMENTED_AWAITING_VALIDATION | PRODUCTION_CHANGE_REQUIRED | 24 | 24 | 12 |
| 23 | 95 | `forcestaff_p4_m1` | IMPLEMENTED_AWAITING_VALIDATION | PRODUCTION_CHANGE_REQUIRED | 24 | 26 | 13 |
| 24 | 96 | `galvanic_rifle_p1_m1` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | PRODUCTION_CHANGE_REQUIRED | 24 | 28 | 13 |
| 25 | 97 | `ogryn_gauntlet_p1_m1` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | PRODUCTION_CHANGE_REQUIRED | 24 | 16 | 7 |
| 26 | 98 | `lasgun_p1_m1` | IMPLEMENTED_AWAITING_VALIDATION | PRODUCTION_CHANGE_REQUIRED | 24 | 28 | 13 |
| 27 | 99 | `lasgun_p1_m2` | IMPLEMENTED_AWAITING_VALIDATION | PRODUCTION_CHANGE_REQUIRED | 24 | 28 | 13 |
| 28 | 100 | `lasgun_p1_m3` | IMPLEMENTED_AWAITING_VALIDATION | PRODUCTION_CHANGE_REQUIRED | 24 | 28 | 13 |
| 29 | 101 | `lasgun_p2_m1` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | PRODUCTION_CHANGE_REQUIRED | 24 | 8 | 4 |
| 30 | 102 | `lasgun_p2_m2` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | PRODUCTION_CHANGE_REQUIRED | 24 | 8 | 4 |

## 3. Shared production and native ownership traced

Native generation: the per-template local action inputs and hierarchy are kept, with missing BaseTemplateSettings inputs added and generated wield chains inserted in native order. Native preparse/action metadata and tweak defaults do not replace the per-mark actual action class or conditional hierarchy. Do not flatten same-raw-input branches or treat generated table presence as admission. Each individual record below contains actual action spans and evidence for the particular native behavior. The JSON includes selected exact native fields and merge/generator call lines as supporting material, not proof by itself.

### 3.1 Native fire, damage and receipt contract

ActionShoot fixed_update chooses the current native config before preparation and dispatch, then advances native fire state/index and spends ammo. `_prepare_shooting` is not emission or successful resource mutation. `_handle_shot_concluded_stats` requires valid shot_result. Native ammo can be changed by critical/buff rules, and missile has its own ability charge pool. Do not equate an attack, bullet index, magazine unit, target hit, or burn tick. The Staff subclasses use native action-specific payment and effect, not a universal ActionShoot count. R01-NATIVE-RECEIPT remains the sole common typed observer/receipt contract; missile continues through its own F/G transaction.

Native identification -> current validated local owner/template -> SmartFireCycle resolve/live_description/active_configuration -> current _weapon_aim_profile and native damage profiles -> target/zone and geometry scoring -> _trigger49_profile and existing ResponsiveTrigger or SmartStaffController/NativeInput owner -> exact native admission and raw input -> native action start/context/used_input -> actual native emission/payment -> typed terminal and retirement. Manual LMB/RMB and native equip/defense take priority, never create competing writers. Native scope, not action names, determines which controller is legal.

Ordinary targets retain current armor/falloff, native weakspot/spread scoring and native hard-disabler priority. Native hitscan collision profile must be selected for actual mark/action/config and current context. Gas, projectile, explosion and native chain effect remain separate from hitscan weakspot prediction. Shared optional geometry/effect comparisons consume existing budget, safety and exact owner retirement never starved.

### 3.2 Source anchors

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/base_template_settings.lua:341-376` - Generated wield-chain order and per-weapon action input augmentation; do not flatten ordered competing native chains.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_templates.lua:609-748` - Native generation/preparse adds metadata, action information and inherited defaults; preserve native conditions and action order.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot.lua:233-354,481-565,1168-1229` - Native fixed update selects config before dispatch; _prepare_shooting is not dispatch; index advances; ammo debit can be zero or modified, and valid shot_result drives stats. Grenade ability uses distinct pool.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua:215-247,266-316` - Native action identity, used input, start and context; terminal and input admission distinct.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua` - native_state 126-154; resolve 156-264; active_configuration146 296-307; configuration_identity29 314-332; describe 333-375; live_description 452-581; resources 585-648; install 903-912.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingConfigurationAndContext.lua` - _capture_smart_targeting / _direct_local_context / _stock_targeting_context 316-376; _action_damage_profiles 638-650; _weapon_aim_profile 760-1000.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingDamageAndWeakspots.lua` - _estimate_noncrit_damage 242-371; _staff_effect_forecast28 376-424; _staff_damage_forecast28 428-469.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartWeaponProfiles.lua` - damage_profile 11-26; weapon scoring 84-167,210-239.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetEvaluation.lua` - target/zone and ray evaluation 931,1101.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetSelection.lua` - _choose_candidate 700-794,1348+.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingWeaponAndVisibility.lua` - _physics_world 522-538; _shot_first_hit 664-705.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTriggerAndLedger.lua` - _legacy_release_owned18 69-84; _direct_enemy19 265-354; _maybe_auto_fire 384+; _trigger49_profile 482; native responsive context 513-663; shot_observed 717-733; burst_observed 734-741; press/hold/release 742-780.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/ResponsiveTrigger.lua` - native lifecycle 221-312.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput.lua` - live_validator 354-401; fire_route 402-419; reload_route 420-445; charge_route 446-510; new_lifecycle 522-969.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua` - _reset_runtime 129-185; fixed update 205; orientation pre_update 471; special_value137 1114-1184; smartdefense_enemy_hint 1187-1206; update 1213; disable 1365-1387.
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua` - _ranged_special_timing25 1853-1958; _ranged_push_worthwhile 3411-3490; _request_ranged_push 3576+.
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua` - ranged_push_owned25 / _cancel_ranged_push25 / parse_input140 40-90,439-484,1113-1200.
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatPerformanceBudget.lua` - tick / begin_optional 56-108; teardown 138.

## 4. Individual source investigations

### 16. `dual_autopistols_p1_m1`

Original CSV record 88. Original `IMPLEMENTED_AWAITING_VALIDATION`; original units A02-FIRE, A05-MATRIX. Final `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/dual_autopistols/dual_autopistols_p1_m1.lua`. Inputs/hierarchy 32-200; wield 203-230; hip 231-308; ADS 309-391; aim/unzoom 392-426; reload 427-484; whip 485-580.

**Native firing and resources.** Both hip and ADS are sustained shoot_hit_scan with two alternating left/right configurations, one common ammo pool, one nominal ammo per emission, native shoot_release. Preserve actual index and native handling tweaks; ADS transition not a new fire request. Native reload total 3; hip/ADS continuation openings 2.55/2.65.

**Generated/conditional semantics and root cause.** The right/left entries share the gameplay damage type but have distinct attachments and native configuration identity. _next_fire_state advances after emission. The direct pistol whip is an independent damaging sweep (window .4-.533, total .85), not ammo or flashlight. A flashlight metadata field alone does not establish a legal toggle route. Exact hip spread/recoil default_dual_autopistol_assault versus ADS default_dual_autopistol_spraynpray (native 236-237,314-315); both actual entries use default_dual_autopistol_bullet. First entry left, second right. Native handling 686-699: immediate startup, .05 to .03 stat-interpolated auto interval, no max_shots. Damage profile default_dual_autopistol_assault: near/far ranges 13/16, super armor attack .01 both, attack power 90-140 before all native multipliers; preserve current weakspot/spread/armor ranking rather than assume this is a universal anti-armor route.

**Existing correct production path.** ResponsiveTrigger and SmartFireCycle already preserve auto cadence and selected legal hip/ADS route. Current normal profile is meaningful for either hand; actual native retarget/geometry and manual/ADS handoff remain required. Defense has sweep admission but no ordinary-vs-whip offensive comparison.

**Exact implementation delta.** Extend exact pre-advance emission identity and debit pairing for both alternating indices. Reuse R01-CONTACT for the admitted whip with exact native contact, cost and timing, not a second primary input owner. No finite burst or separate single mode is invented.

**Units:** R01-NATIVE-RECEIPT, R01-HITSCAN-GEOMETRY, R01-CONTACT, C01-HOLD, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX.

**Future independent evidence.** Live configuration, exact action and resource settlement, independent native hit/effect evidence where applicable; no prior result transfers.

Native and production contract references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/dual_autopistols/settings_templates/dual_autopistol_damage_profile_templates.lua:240+` - Native default_pistol_whip damage profile; direct sweep not a utility toggle..
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua:291-344,345-401,686-722,1025-1031` - Native actual handling definitions for gas burst/stream, dual auto/single/spin, Electrokinetic and Galvanic; effective weapon stats modify applicable parameters..
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/dual_autopistols/settings_templates/dual_autopistol_hitscan_templates.lua:10-27` - default_dual_autopistol_bullet, range 100, default_dual_autopistol_assault; inherited alternate profile exists but use actual current configuration..
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/dual_autopistols/settings_templates/dual_autopistol_damage_profile_templates.lua:22-108` - Base near/far armor, attack/impact and suppression profile..
- Shared ownership path and references in section 3 also apply, with the mark-specific controller/mode above. No second primary writer.

Exact matrix fields (original source row order; registered fixture does not establish exact assertion):

| CSV row | Field | Existing or proposed exact case | Source disposition |
|---:|---|---|---|
| 2208 | idle | `test_native_ranged143.lua :: dual_autopistols_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2209 | ready | `test_native_ranged143.lua :: dual_autopistols_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2210 | native_primary_start | `test_native_ranged143.lua :: dual_autopistols_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2211 | native_auto | `test_native_ranged143.lua :: dual_autopistols_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2212 | native_single | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2213 | native_burst | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2214 | charge_release | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2215 | ads | `test_native_ranged143.lua :: dual_autopistols_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2216 | mode_transition | `test_native_ranged143.lua :: dual_autopistols_p1_m1__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2217 | special | `test_native_ranged143.lua :: dual_autopistols_p1_m1__responsive_special_sweep` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2218 | resource_depletion | `test_native_ranged143.lua :: dual_autopistols_p1_m1__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2219 | reload | `test_native_ranged143.lua :: dual_autopistols_p1_m1__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2220 | vent | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2221 | routing | `test_native_ranged143.lua :: dual_autopistols_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2222 | existing_owner | `test_native_ranged143.lua :: dual_autopistols_p1_m1__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2223 | manual_lmb_priority | `test_native_ranged143.lua :: dual_autopistols_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2224 | hard_override | `test_native_ranged143.lua :: dual_autopistols_p1_m1__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2225 | target_switch | `test_production143.lua :: native_matrix_ranged_dual_autopistols_p1_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2226 | side_rear | `test_production143.lua :: native_matrix_ranged_dual_autopistols_p1_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2227 | native_ray_lost | `test_native_ranged143.lua :: dual_autopistols_p1_m1__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2228 | empty_ammo | `test_native_ranged143.lua :: dual_autopistols_p1_m1__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2229 | native_generation | `test_native_ranged143.lua :: dual_autopistols_p1_m1__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2230 | terminal | `test_native_ranged143.lua :: dual_autopistols_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2231 | trigger_disable | `test_native_ranged143.lua :: dual_autopistols_p1_m1__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |

Field-specific assertions and additional case registrations:
- 2208 `idle`: No pending synthetic request/owned active action while idle; manual input unchanged.
- 2209 `ready`: Current exact admitted native action, template, slot, selected configuration and valid resources; no synthetic admission on stale/blocked owner.
- 2210 `native_primary_start`: Matching native new start/used_input/context and owner, one intended trigger; ACK distinct from actual dispatch.
- 2211 `native_auto`: Native selected sustained mode continues with actual cadence and per-emission/config resource evidence until native stop; no synthetic repeated trigger. For typed channel use native continuation and actual terminal instead of per-bullet proof.
  - `test_native_ranged143.lua::dual_autopistols_p1_m1__responsive_alternating_hip` (registered=true): Both actual alternating indices, same pool, ordered distinct emissions and actual spend; selected native mode hip.
  - `test_native_ranged143.lua::dual_autopistols_p1_m1__responsive_alternating_ads` (registered=true): Both actual alternating indices, same pool, ordered distinct emissions and actual spend; selected native mode ads.
- 2212 `native_single`: Both current ordinary action configurations have continuous auto handling, not a separately admitted native single mode; one emission after a short hold is not a single action family.
- 2213 `native_burst`: No finite burst native ordinary route in either alternating auto action.
- 2214 `charge_release`: No ordinary native charge-to-fire route. Special windup, held push or brace is not a charged ordinary projectile. Exact current native graph proof required.
- 2215 `ads`: Native admitted alternate ADS/brace action and selected current fire configuration; generic hip root insufficient. Physical aim remains unchanged.
  - `test_native_ranged143.lua::dual_autopistols_p1_m1__responsive_alternating_hip` (registered=true): Both actual alternating indices, same pool, ordered distinct emissions and actual spend; selected native mode hip.
  - `test_native_ranged143.lua::dual_autopistols_p1_m1__responsive_alternating_ads` (registered=true): Both actual alternating indices, same pool, ordered distinct emissions and actual spend; selected native mode ads.
- 2216 `mode_transition`: Native legal transition with real previous/new action and config; old owner retired, new owner not inherited incorrectly.
  - `test_native_ranged143.lua::dual_autopistols_p1_m1__responsive_alternating_hip` (registered=true): Both actual alternating indices, same pool, ordered distinct emissions and actual spend; selected native mode hip.
  - `test_native_ranged143.lua::dual_autopistols_p1_m1__responsive_alternating_ads` (registered=true): Both actual alternating indices, same pool, ordered distinct emissions and actual spend; selected native mode ads.
- 2217 `special`: Exact native admitted special action (or utility toggle), actual matching effect/payment/terminal; no generic ordinary root substituted. Direct native pistol whip exact sweep; not ordinary shot/utility.
- 2218 `resource_depletion`: Observe actual current native resource pool and depletion or safe reserve/peril limit, no extra trigger after native admission fails.
- 2219 `reload`: Actual native reload action and legal chain, before/after clip/reserve/current owner, no invented magazine increase.
- 2220 `vent`: Native weapon has no warp-quelling action; actual reload/charge/special distinct. Exact current native graph and inherited input proof required.
- 2221 `routing`: Correct current existing controller and native action family; one writer, no ordinary secondary owner for F/G item.
- 2222 `existing_owner`: No steal from current native physical or synthetic owner, exact action identity/generation and physical priority.
- 2223 `manual_lmb_priority`: Deliver physical LMB unchanged, no duplicated synthetic trigger/release; exact matching owned retirement/handoff.
- 2224 `hard_override`: Physical reload/interact/wield/defense/manual takeover; existing exact hold/charge cancellation preserved through actual native interruption, no false release.
- 2225 `target_switch`: Old/new target and current owner/generation; no stale target/charge/receipt or unintended shot at replacement.
- 2226 `side_rear`: Native camera/geometry ownership and side/rear safety, no wrong-target synthetic shot or rotation.
- 2227 `native_ray_lost`: Loss of valid current geometry/owner stops optional offense without unsafe native false hold or fabricated shot.
- 2228 `empty_ammo`: Current actual native usable ammo unavailable; no synthetic shot/reload bypass or inferred depletion from stale state.
- 2229 `native_generation`: Replacement handler/slot/template/world/action/target context retires stale owner and receipts; no old reference call.
- 2230 `terminal`: Exact native terminal, distinct emitted event, actual matched resource and retirement; no action-start or generic PASS settlement.
  - `test_native_ranged143.lua::dual_autopistols_p1_m1__responsive_alternating_hip` (registered=true): Both actual alternating indices, same pool, ordered distinct emissions and actual spend; selected native mode hip.
  - `test_native_ranged143.lua::dual_autopistols_p1_m1__responsive_alternating_ads` (registered=true): Both actual alternating indices, same pool, ordered distinct emissions and actual spend; selected native mode ads.
- 2231 `trigger_disable`: Disable stops new synthetic input and retires only exact old owner/hold after valid native cancellation/terminal; physical input unchanged.

Historical fire: 50 positions in 19 exact keys. Original row ordinals and all reference fields are retained in INVENTORY_DELTA. Current case/ordinal evidence must be distinct; typed crosswalk where required.

- `dual_autopistols_p1_m1__responsive_active_pending_ray_lost` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/auto` / special `false`: 2 distinct required occurrences; original CSV rows 295, 1435.
- `dual_autopistols_p1_m1__responsive_active_pending_trigger_disable` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/auto` / special `false`: 2 distinct required occurrences; original CSV rows 296, 1436.
- `dual_autopistols_p1_m1__responsive_active_ray_lost` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/auto` / special `false`: 2 distinct required occurrences; original CSV rows 286, 1426.
- `dual_autopistols_p1_m1__responsive_active_trigger_disable` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/auto` / special `false`: 2 distinct required occurrences; original CSV rows 287, 1427.
- `dual_autopistols_p1_m1__responsive_ads_initial_conflict` / `action_shoot_zoomed` / index `1` / config `native-alternating-equivalent` / `hitscan/auto` / special `false`: 4 distinct required occurrences; original CSV rows 291, 293, 1431, 1433.
- `dual_autopistols_p1_m1__responsive_ads_initial_conflict` / `action_shoot_zoomed` / index `2` / config `native-alternating-equivalent` / `hitscan/auto` / special `false`: 2 distinct required occurrences; original CSV rows 292, 1432.
- `dual_autopistols_p1_m1__responsive_ads_root` / `action_shoot_zoomed` / index `1` / config `native-alternating-equivalent` / `hitscan/auto` / special `false`: 4 distinct required occurrences; original CSV rows 288, 290, 1428, 1430.
- `dual_autopistols_p1_m1__responsive_ads_root` / `action_shoot_zoomed` / index `2` / config `native-alternating-equivalent` / `hitscan/auto` / special `false`: 2 distinct required occurrences; original CSV rows 289, 1429.
- `dual_autopistols_p1_m1__responsive_alternating_ads` / `action_shoot_zoomed` / index `1` / config `native-alternating-equivalent` / `hitscan/auto` / special `false`: 4 distinct required occurrences; original CSV rows 930, 932, 2070, 2072.
- `dual_autopistols_p1_m1__responsive_alternating_ads` / `action_shoot_zoomed` / index `2` / config `native-alternating-equivalent` / `hitscan/auto` / special `false`: 2 distinct required occurrences; original CSV rows 931, 2071.
- `dual_autopistols_p1_m1__responsive_alternating_hip` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/auto` / special `false`: 4 distinct required occurrences; original CSV rows 927, 929, 2067, 2069.
- `dual_autopistols_p1_m1__responsive_alternating_hip` / `action_shoot_hip` / index `2` / config `native-alternating-equivalent` / `hitscan/auto` / special `false`: 2 distinct required occurrences; original CSV rows 928, 2068.
- `dual_autopistols_p1_m1__responsive_existing_owner` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/auto` / special `false`: 2 distinct required occurrences; original CSV rows 298, 1438.
- `dual_autopistols_p1_m1__responsive_hard_override` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/auto` / special `false`: 2 distinct required occurrences; original CSV rows 297, 1437.
- `dual_autopistols_p1_m1__responsive_initial_conflict` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/auto` / special `false`: 4 distinct required occurrences; original CSV rows 283, 285, 1423, 1425.
- `dual_autopistols_p1_m1__responsive_initial_conflict` / `action_shoot_hip` / index `2` / config `native-alternating-equivalent` / `hitscan/auto` / special `false`: 2 distinct required occurrences; original CSV rows 284, 1424.
- `dual_autopistols_p1_m1__responsive_resource_depletion` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/auto` / special `false`: 2 distinct required occurrences; original CSV rows 294, 1434.
- `dual_autopistols_p1_m1__responsive_root` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/auto` / special `false`: 4 distinct required occurrences; original CSV rows 280, 282, 1420, 1422.
- `dual_autopistols_p1_m1__responsive_root` / `action_shoot_hip` / index `2` / config `native-alternating-equivalent` / `hitscan/auto` / special `false`: 2 distinct required occurrences; original CSV rows 281, 1421.

### 17. `missile_launcher`

Original CSV record 89. Original `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`; original units F03-SETTLE, A02-FIRE, A05-MATRIX. Final `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/missile_launchers/missile_launcher.lua`. is_grenade_ability_weapon 30; inputs 31-178; wield 180-217; direct charge 218-281; brace charge 282-343; backblast 344-372; shoot 373-435.

**Native firing and resources.** Direct and braced native charge -> backblast (weapon_shout, reverse direction) -> projectile. Full charge .5 with native min fraction 1; backblast auto-chain .2; shoot consumes grenade ability charge, auto-unwield 1.45. No ordinary secondary mode. No ordinary magazine/reload. Actual grenade ability pool and native wield/return govern resource.

**Generated/conditional semantics and root cause.** Backblast is a native effect before launch, not proof of launch/debit. Native ActionShoot._current_ammo/_set_current_ammo use grenade ability resource when flagged. SmartAbilities missile_stage18 checks charge/blast/action count and fire_last_t; step can finish on blast + item_fire_observed without same-pool debit. Preserve the existing backblast and exact projectile evidence, do not divert it through SmartAiming or penance. Native backblast uses missile_launcher_knockback and shield_push (356-357); the projectile uses broker_missile (410). These are distinct native effects with distinct times; backblast control cannot satisfy projectile dispatch or same-pool spend.

**Existing correct production path.** Existing F/G item_missile selection, native charge/brace tracking, backblast input, actual projectile observation and equipment return. Ordinary-secondary exclusion is correct.

**Exact implementation delta.** F03-SETTLE: require current grenade_ability identity, paired spend (or specifically proven native no-spend mechanic), exact launch and terminal evidence, preserving native uninterruptible chain. Do not mark an aim/hold/backblast as payment, nor abort already committed backblast by inventing no-launch. A03-FG register the actual ability route; 24 ordinary matrix positions remain scoped non-secondary proof, not a substitute for F/G coverage.

**Units:** F03-SETTLE, C02-CONTEXT, A03-FG, A05-MATRIX.

**Future independent evidence.** Actual missile F/G native charge, blast, launch, matching grenade debit, interruption and return. Native hit/effect evidence separate. Non-secondary proof requires fresh authenticated native source identity.

Native and production contract references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua:255+` - broker_missile_launcher grenade ability definition and charge ownership..
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot_projectile.lua:28-75` - Projectile dispatch, not hit result..
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_weapon_shout.lua:46-97,121+` - Native backblast effect is its own action, not launch..
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua` - registry 184; item missile policy 1155+; step 2208-2223.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua` - resource_spent18 2847-2851; missile_stage18 3404-3428; observation 4398,4420-4454,4490-4515.
- Existing F/G policy/coordinator is the authoritative owner; ordinary Aiming path does not apply.

Exact matrix fields (original source row order; registered fixture does not establish exact assertion):

| CSV row | Field | Existing or proposed exact case | Source disposition |
|---:|---|---|---|
| 2232 | idle | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2233 | ready | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2234 | native_primary_start | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2235 | native_auto | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2236 | native_single | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2237 | native_burst | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2238 | charge_release | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2239 | ads | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2240 | mode_transition | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2241 | special | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2242 | resource_depletion | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2243 | reload | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2244 | vent | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2245 | routing | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2246 | existing_owner | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2247 | manual_lmb_priority | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2248 | hard_override | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2249 | target_switch | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2250 | side_rear | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2251 | native_ray_lost | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2252 | empty_ammo | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2253 | native_generation | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2254 | terminal | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |
| 2255 | trigger_disable | `Source proof` | NON_SECONDARY_SCOPE_PROOF_REQUIRED |

Field-specific assertions and additional case registrations:
- 2232 `idle`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2233 `ready`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2234 `native_primary_start`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2235 `native_auto`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2236 `native_single`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2237 `native_burst`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2238 `charge_release`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2239 `ads`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2240 `mode_transition`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2241 `special`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2242 `resource_depletion`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2243 `reload`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2244 `vent`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2245 `routing`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2246 `existing_owner`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2247 `manual_lmb_priority`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2248 `hard_override`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2249 `target_switch`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2250 `side_rear`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2251 `native_ray_lost`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2252 `empty_ammo`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2253 `native_generation`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2254 `terminal`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.
- 2255 `trigger_disable`: Ordinary secondary scope only: native template line 30 is_grenade_ability_weapon; native ActionShoot._current_ammo/_set_current_ammo uses grenade pool, not ordinary secondary. All 24 retained positions require fresh authenticated non-secondary proof. Actual F/G lifecycle remains a separate required case, not absent.
  - `test_fg16.lua::fg18_full_broker_grenade_ability_broker_missile_launcher` (registered=false): Separate required F/G route: direct/brace native charge, backblast, projectile dispatch, same grenade pool debit, cancellation, terminal/return. Not ordinary matrix proof.

Historical fire: 0 positions in 0 exact keys. Original row ordinals and all reference fields are retained in INVENTORY_DELTA. Current case/ordinal evidence must be distinct; typed crosswalk where required.


### 18. `dual_stubpistols_p1_m1`

Original CSV record 90. Original `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`; original units R01-CHEM, R01-CONTACT, A02-FIRE, A05-MATRIX. Final `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/dual_stub_pistols/dual_stubpistols_p1_m1.lua`. Inputs 195-321; hip 374-470; ADS 471-568; reload 613-644; twirl right 645-699, left 700-754; special right shot 755-830, left 831-906.

**Native firing and resources.** Ordinary two-entry alternating hitscan SINGLE actions (hip .35, ADS .31, native .18 self-chain); each one ammo. Twirl right/left enters distinct native special shot via shoot_pressed .75; each special has MultiFireModes.single with two same-hand entries and one ammo; explicit alternate twirl/return chain. Native reload 2.2; twirl allows native reload/aim at .6 and opposite twirl .9.

**Generated/conditional semantics and root cause.** Special is a twirl plus enhanced hitscan, not chemical profile, sweep or ordinary auto continuation. Native special hitscan radius .1 versus ordinary .055, separate damage/crit modifiers. Single-mode two entries still need exact observed selected index; no assumed alternation. Current resources rejects non-alternating multi-entry even when actual selected resource is known. Current resolver can observe manual legal twirl but ordinary shell-only special_value does not compare the two legal routes. Native handling 700-722: ordinary single has no automatic interval and crit modifier .01-.06; spin shot has .2 crit modifier. Base/special profiles share range interpolation min 10-20, max 20-30 and armor_modifiers.default, but special critical cleave attack 5-7 vs base 3-5. Do not equate special and base forecast. Compare exact current profile and native expected value without treating a potential crit as guaranteed. Ordinary braced recoil/spread and twirl spin spread are different (template 651,706,949-950).

**Existing correct production path.** Ordinary native single cadence and physical controls; existing responsive_dual_special fixture family; current manual native action resolution and same pool for ordinary.

**Exact implementation delta.** Extend R01-CHEM with a separately typed twirl-special branch (not chemical), use actual native hierarchy/current owner and one native writer. SmartFireCycle.resources should use exact selected validated config instead of nil for a supported same-pool multi-entry route. Extend sphere geometry and emission receipts for each hand/route; compare legal native twirl startup, damage, resource and re-entry delay against immediate shot, never change native index policy.

**Units:** R01-NATIVE-RECEIPT, R01-HITSCAN-GEOMETRY, R01-CHEM, C01-HOLD, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX.

**Future independent evidence.** Live configuration, exact action and resource settlement, independent native hit/effect evidence where applicable; no prior result transfers.

Native and production contract references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/dual_stub_pistols/settings_templates/dual_stub_pistols_hitscan_templates.lua:8-59` - Ordinary .055 and special .1 native radius; exact selected configuration matters..
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/dual_stub_pistols/settings_templates/dual_stub_pistols_damage_profile_templates.lua:194+` - Distinct native special damage profile and ordinary values; do not replace with shell valuation..
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua:291-344,345-401,686-722,1025-1031` - Native actual handling definitions for gas burst/stream, dual auto/single/spin, Electrokinetic and Galvanic; effective weapon stats modify applicable parameters..
- Shared ownership path and references in section 3 also apply, with the mark-specific controller/mode above. No second primary writer.

Exact matrix fields (original source row order; registered fixture does not establish exact assertion):

| CSV row | Field | Existing or proposed exact case | Source disposition |
|---:|---|---|---|
| 2256 | idle | `test_native_ranged143.lua :: dual_stubpistols_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2257 | ready | `test_native_ranged143.lua :: dual_stubpistols_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2258 | native_primary_start | `test_native_ranged143.lua :: dual_stubpistols_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2259 | native_auto | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2260 | native_single | `test_native_ranged143.lua :: dual_stubpistols_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2261 | native_burst | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2262 | charge_release | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2263 | ads | `test_native_ranged143.lua :: dual_stubpistols_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2264 | mode_transition | `test_native_ranged143.lua :: dual_stubpistols_p1_m1__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2265 | special | `test_native_ranged143.lua :: dual_stubpistols_p1_m1__responsive_dual_special` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2266 | resource_depletion | `test_native_ranged143.lua :: dual_stubpistols_p1_m1__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2267 | reload | `test_native_ranged143.lua :: dual_stubpistols_p1_m1__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2268 | vent | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2269 | routing | `test_native_ranged143.lua :: dual_stubpistols_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2270 | existing_owner | `test_native_ranged143.lua :: dual_stubpistols_p1_m1__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2271 | manual_lmb_priority | `test_native_ranged143.lua :: dual_stubpistols_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2272 | hard_override | `test_native_ranged143.lua :: dual_stubpistols_p1_m1__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2273 | target_switch | `test_production143.lua :: native_matrix_ranged_dual_stubpistols_p1_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2274 | side_rear | `test_production143.lua :: native_matrix_ranged_dual_stubpistols_p1_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2275 | native_ray_lost | `test_native_ranged143.lua :: dual_stubpistols_p1_m1__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2276 | empty_ammo | `test_native_ranged143.lua :: dual_stubpistols_p1_m1__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2277 | native_generation | `test_native_ranged143.lua :: dual_stubpistols_p1_m1__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2278 | terminal | `test_native_ranged143.lua :: dual_stubpistols_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2279 | trigger_disable | `test_native_ranged143.lua :: dual_stubpistols_p1_m1__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |

Field-specific assertions and additional case registrations:
- 2256 `idle`: No pending synthetic request/owned active action while idle; manual input unchanged.
- 2257 `ready`: Current exact admitted native action, template, slot, selected configuration and valid resources; no synthetic admission on stale/blocked owner.
- 2258 `native_primary_start`: Matching native new start/used_input/context and owner, one intended trigger; ACK distinct from actual dispatch.
- 2259 `native_auto`: Both ordinary actions and both twirl shots are native single, not automatic. Native self-chain is a legal next trigger, not native sustained continuation.
- 2260 `native_single`: One intended native single emission, exact selected configuration and paired actual payment; no inferred extra shot from config array or ammo cost. Exact normal/right/left twirl action, native selected index, one attack and actual spend; no chemical or synthetic index.
- 2261 `native_burst`: No native finite multi-shot burst; config array does not itself specify burst.
- 2262 `charge_release`: No ordinary native charge-to-fire route. Special windup, held push or brace is not a charged ordinary projectile. Exact current native graph proof required.
- 2263 `ads`: Native admitted alternate ADS/brace action and selected current fire configuration; generic hip root insufficient. Physical aim remains unchanged.
- 2264 `mode_transition`: Native legal transition with real previous/new action and config; old owner retired, new owner not inherited incorrectly. Exact normal/right/left twirl action, native selected index, one attack and actual spend; no chemical or synthetic index.
  - `test_native_ranged143.lua::dual_stubpistols_p1_m1__responsive_dual_special` (registered=true): Right and left native twirl -> special shot, actual selected index per action, one debit, no inferred alternating index; compare ordinary and exact special.
- 2265 `special`: Exact native admitted special action (or utility toggle), actual matching effect/payment/terminal; no generic ordinary root substituted. Exact normal/right/left twirl action, native selected index, one attack and actual spend; no chemical or synthetic index.
  - `test_native_ranged143.lua::dual_stubpistols_p1_m1__responsive_dual_special` (registered=true): Right and left native twirl -> special shot, actual selected index per action, one debit, no inferred alternating index; compare ordinary and exact special.
- 2266 `resource_depletion`: Observe actual current native resource pool and depletion or safe reserve/peril limit, no extra trigger after native admission fails. Exact normal/right/left twirl action, native selected index, one attack and actual spend; no chemical or synthetic index.
  - `test_native_ranged143.lua::dual_stubpistols_p1_m1__responsive_dual_special` (registered=true): Right and left native twirl -> special shot, actual selected index per action, one debit, no inferred alternating index; compare ordinary and exact special.
- 2267 `reload`: Actual native reload action and legal chain, before/after clip/reserve/current owner, no invented magazine increase.
- 2268 `vent`: Native weapon has no warp-quelling action; actual reload/charge/special distinct. Exact current native graph and inherited input proof required.
- 2269 `routing`: Correct current existing controller and native action family; one writer, no ordinary secondary owner for F/G item.
- 2270 `existing_owner`: No steal from current native physical or synthetic owner, exact action identity/generation and physical priority.
- 2271 `manual_lmb_priority`: Deliver physical LMB unchanged, no duplicated synthetic trigger/release; exact matching owned retirement/handoff.
- 2272 `hard_override`: Physical reload/interact/wield/defense/manual takeover; existing exact hold/charge cancellation preserved through actual native interruption, no false release.
- 2273 `target_switch`: Old/new target and current owner/generation; no stale target/charge/receipt or unintended shot at replacement.
- 2274 `side_rear`: Native camera/geometry ownership and side/rear safety, no wrong-target synthetic shot or rotation.
- 2275 `native_ray_lost`: Loss of valid current geometry/owner stops optional offense without unsafe native false hold or fabricated shot.
- 2276 `empty_ammo`: Current actual native usable ammo unavailable; no synthetic shot/reload bypass or inferred depletion from stale state.
- 2277 `native_generation`: Replacement handler/slot/template/world/action/target context retires stale owner and receipts; no old reference call.
- 2278 `terminal`: Exact native terminal, distinct emitted event, actual matched resource and retirement; no action-start or generic PASS settlement. Exact normal/right/left twirl action, native selected index, one attack and actual spend; no chemical or synthetic index.
  - `test_native_ranged143.lua::dual_stubpistols_p1_m1__responsive_dual_special` (registered=true): Right and left native twirl -> special shot, actual selected index per action, one debit, no inferred alternating index; compare ordinary and exact special.
- 2279 `trigger_disable`: Disable stops new synthetic input and retires only exact old owner/hold after valid native cancellation/terminal; physical input unchanged.

Historical fire: 44 positions in 22 exact keys. Original row ordinals and all reference fields are retained in INVENTORY_DELTA. Current case/ordinal evidence must be distinct; typed crosswalk where required.

- `dual_stubpistols_p1_m1__responsive_active_pending_ray_lost` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 306, 1446.
- `dual_stubpistols_p1_m1__responsive_active_pending_trigger_disable` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 307, 1447.
- `dual_stubpistols_p1_m1__responsive_active_ray_lost` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 301, 1441.
- `dual_stubpistols_p1_m1__responsive_active_trigger_disable` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 302, 1442.
- `dual_stubpistols_p1_m1__responsive_ads_initial_conflict` / `action_shoot_zoomed` / index `1` / config `native-alternating-equivalent` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 304, 1444.
- `dual_stubpistols_p1_m1__responsive_ads_root` / `action_shoot_zoomed` / index `1` / config `native-alternating-equivalent` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 303, 1443.
- `dual_stubpistols_p1_m1__responsive_alternating_ads` / `action_shoot_zoomed` / index `1` / config `native-alternating-equivalent` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 935, 2075.
- `dual_stubpistols_p1_m1__responsive_alternating_ads` / `action_shoot_zoomed` / index `2` / config `native-alternating-equivalent` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 936, 2076.
- `dual_stubpistols_p1_m1__responsive_alternating_hip` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 933, 2073.
- `dual_stubpistols_p1_m1__responsive_alternating_hip` / `action_shoot_hip` / index `2` / config `native-alternating-equivalent` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 934, 2074.
- `dual_stubpistols_p1_m1__responsive_dual_special` / `action_special_shoot_left` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 919, 2059.
  - Explicit semantic crosswalk: Retain each historical index, action and original special=false slot flag. The historical flag represents native special_active, not the action-name identity. Require actual legal selected config in current scenario; if cannot reproduce, report NOT_VERIFIED with actual native evidence, never manufacture second-index fire.
- `dual_stubpistols_p1_m1__responsive_dual_special` / `action_special_shoot_left` / index `2` / config `2` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 920, 2060.
  - Explicit semantic crosswalk: Retain each historical index, action and original special=false slot flag. The historical flag represents native special_active, not the action-name identity. Require actual legal selected config in current scenario; if cannot reproduce, report NOT_VERIFIED with actual native evidence, never manufacture second-index fire.
- `dual_stubpistols_p1_m1__responsive_dual_special` / `action_special_shoot_right` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 917, 2057.
  - Explicit semantic crosswalk: Retain each historical index, action and original special=false slot flag. The historical flag represents native special_active, not the action-name identity. Require actual legal selected config in current scenario; if cannot reproduce, report NOT_VERIFIED with actual native evidence, never manufacture second-index fire.
- `dual_stubpistols_p1_m1__responsive_dual_special` / `action_special_shoot_right` / index `2` / config `2` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 918, 2058.
  - Explicit semantic crosswalk: Retain each historical index, action and original special=false slot flag. The historical flag represents native special_active, not the action-name identity. Require actual legal selected config in current scenario; if cannot reproduce, report NOT_VERIFIED with actual native evidence, never manufacture second-index fire.
- `dual_stubpistols_p1_m1__responsive_existing_owner` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 309, 1449.
- `dual_stubpistols_p1_m1__responsive_existing_owner` / `action_shoot_hip` / index `2` / config `native-alternating-equivalent` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 310, 1450.
- `dual_stubpistols_p1_m1__responsive_hard_override` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 308, 1448.
- `dual_stubpistols_p1_m1__responsive_initial_conflict` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 300, 1440.
- `dual_stubpistols_p1_m1__responsive_mode_transition` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 974, 2114.
- `dual_stubpistols_p1_m1__responsive_mode_transition` / `action_shoot_zoomed` / index `2` / config `native-alternating-equivalent` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 975, 2115.
- `dual_stubpistols_p1_m1__responsive_resource_depletion` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 305, 1445.
- `dual_stubpistols_p1_m1__responsive_root` / `action_shoot_hip` / index `1` / config `native-alternating-equivalent` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 299, 1439.

### 19. `flamer_p1_m1`

Original CSV record 91. Original `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`; original units R01-CONTACT, A02-FIRE, A05-MATRIX. Final `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/flamers/flamer_p1_m1.lua`. Inputs 31-192; hip 221-287; braced stream 288-365; brace/unbrace 366-414; reload 415-444; push 445-505.

**Native firing and resources.** Hip flamer_gas_burst one native pulse/one ammo (.75); braced flamer_gas repeated pulse/one ammo per native emission, infinite native stream with .4 minimum hold and shoot_braced_release. Pulse, contact and burn tick are different events. Brace 1.35, unbrace .5; reload 4. Native reserve and clip, not Peril.

**Generated/conditional semantics and root cause.** Native inner push profile and outer push profile are distinct. Inner may do damage (attack 30); outer attack 10 with armor-dependent limits. Native weak-push/stamina mechanics apply; not every push is offensive. Gas damage and burn are native cone contacts, not a hitscan weakspot prediction. Generic weapon profile lookup omits gas; main Action.damage_template already handles it, so do not claim no gas damage support. Generic zone score and AoE policy lack a gas-specific ordinary cone/pulse valuation. Native flamer_burst handling 291-297 has fire_time .1 and max_shots=1, flamer_auto 298-337 has .25 pulse interval with native ramp terms; these are native handling values, not measured output. Gas templates burst/auto use default_flamer_assault_burst/default_flamer_assault with flamer_assault DoT; native direct gas damage must be valued independently from burn and suppression. Current _weapon_aim_profile stream reach remains the correct input; do not use the hit-scan range or a headshot multiplier for a nil-zone cone contact.

**Existing correct production path.** ResponsiveTrigger has ordinary hip single and braced native auto continuation; _weapon_aim_profile already reads native stream range. Native gas damage helpers are available. Defense retains native push safety.

**Exact implementation delta.** New R02-FLAME-VALUE: route ordinary gas through native gas profile and conservative cone/target-index valuation, preserve actual range and optional budget; no invented stacks or hit counts. R01-CONTACT adds positive native damage/control push comparison only where legal; stamina/weak gate preserved. R01-NATIVE-RECEIPT uses pulse, actual ammo debit and stop, not target damage per pulse.

**Units:** R01-NATIVE-RECEIPT, R01-CONTACT, R02-FLAME-VALUE, C01-HOLD, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX.

**Future independent evidence.** Live configuration, exact action and resource settlement, independent native hit/effect evidence where applicable; no prior result transfers.

Native and production contract references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/flamer_gas_templates.lua:6-35` - Burst and auto gas templates; registered gas effects, size and burn contract..
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_flamer_gas_burst.lua:43-123,219-328,331+` - Immediate burst emission, cone contacts and damage; native charge template may represent warp payment only..
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_flamer_gas.lua:51-119,119-248,272-394,396-449` - Sustained gas pulse and separate damage update, ramps, contact threshold and server effect; no hit per ammo inference..
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_push.lua:52-115` - Native stamina/weak push and inner/outer contact; not a guaranteed damaging hit..
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua:291-344,345-401,686-722,1025-1031` - Native actual handling definitions for gas burst/stream, dual auto/single/spin, Electrokinetic and Galvanic; effective weapon stats modify applicable parameters..
- Shared ownership path and references in section 3 also apply, with the mark-specific controller/mode above. No second primary writer.

Exact matrix fields (original source row order; registered fixture does not establish exact assertion):

| CSV row | Field | Existing or proposed exact case | Source disposition |
|---:|---|---|---|
| 2280 | idle | `test_native_ranged143.lua :: flamer_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2281 | ready | `test_native_ranged143.lua :: flamer_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2282 | native_primary_start | `test_native_ranged143.lua :: flamer_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2283 | native_auto | `test_native_ranged143.lua :: flamer_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2284 | native_single | `test_native_ranged143.lua :: flamer_p1_m1__responsive_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2285 | native_burst | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2286 | charge_release | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2287 | ads | `test_native_ranged143.lua :: flamer_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2288 | mode_transition | `test_native_ranged143.lua :: flamer_p1_m1__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2289 | special | `test_native_ranged143.lua :: flamer_p1_m1__responsive_special_lifecycle` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2290 | resource_depletion | `test_native_ranged143.lua :: flamer_p1_m1__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2291 | reload | `test_native_ranged143.lua :: flamer_p1_m1__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2292 | vent | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2293 | routing | `test_native_ranged143.lua :: flamer_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2294 | existing_owner | `test_native_ranged143.lua :: flamer_p1_m1__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2295 | manual_lmb_priority | `test_native_ranged143.lua :: flamer_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2296 | hard_override | `test_native_ranged143.lua :: flamer_p1_m1__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2297 | target_switch | `test_production143.lua :: native_matrix_ranged_flamer_p1_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2298 | side_rear | `test_production143.lua :: native_matrix_ranged_flamer_p1_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2299 | native_ray_lost | `test_native_ranged143.lua :: flamer_p1_m1__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2300 | empty_ammo | `test_native_ranged143.lua :: flamer_p1_m1__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2301 | native_generation | `test_native_ranged143.lua :: flamer_p1_m1__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2302 | terminal | `test_native_ranged143.lua :: flamer_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2303 | trigger_disable | `test_native_ranged143.lua :: flamer_p1_m1__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |

Field-specific assertions and additional case registrations:
- 2280 `idle`: No pending synthetic request/owned active action while idle; manual input unchanged.
- 2281 `ready`: Current exact admitted native action, template, slot, selected configuration and valid resources; no synthetic admission on stale/blocked owner.
- 2282 `native_primary_start`: Matching native new start/used_input/context and owner, one intended trigger; ACK distinct from actual dispatch.
- 2283 `native_auto`: Native selected sustained mode continues with actual cadence and per-emission/config resource evidence until native stop; no synthetic repeated trigger. For typed channel use native continuation and actual terminal instead of per-bullet proof. One pulse versus actual native cone effects; actual ammo per pulse, no target-hit count as fire cardinality.
  - `test_native_ranged143.lua::flamer_p1_m1__responsive_mode_transition` (registered=true): Exact hip single pulse and braced stream transition, per-pulse ammo, separate cone effect and native stop.
- 2284 `native_single`: One intended native single emission, exact selected configuration and paired actual payment; no inferred extra shot from config array or ammo cost. One pulse versus actual native cone effects; actual ammo per pulse, no target-hit count as fire cardinality.
  - `test_native_ranged143.lua::flamer_p1_m1__responsive_mode_transition` (registered=true): Exact hip single pulse and braced stream transition, per-pulse ammo, separate cone effect and native stop.
- 2285 `native_burst`: Hip burst name denotes one native gas emission; braced stream is sustained. No finite multi-ammo burst action.
- 2286 `charge_release`: No ordinary native charge-to-fire route. Special windup, held push or brace is not a charged ordinary projectile. Exact current native graph proof required.
- 2287 `ads`: Native admitted alternate ADS/brace action and selected current fire configuration; generic hip root insufficient. Physical aim remains unchanged.
- 2288 `mode_transition`: Native legal transition with real previous/new action and config; old owner retired, new owner not inherited incorrectly.
- 2289 `special`: Exact native admitted special action (or utility toggle), actual matching effect/payment/terminal; no generic ordinary root substituted.
  - `test_native_ranged143.lua::flamer_p1_m1__responsive_special_lifecycle` (registered=false): Native inner/outer push, weak vs strong stamina, actual legal control/damage without treating gas pulse as special.
- 2290 `resource_depletion`: Observe actual current native resource pool and depletion or safe reserve/peril limit, no extra trigger after native admission fails. One pulse versus actual native cone effects; actual ammo per pulse, no target-hit count as fire cardinality.
  - `test_native_ranged143.lua::flamer_p1_m1__responsive_special_lifecycle` (registered=false): Native inner/outer push, weak vs strong stamina, actual legal control/damage without treating gas pulse as special.
- 2291 `reload`: Actual native reload action and legal chain, before/after clip/reserve/current owner, no invented magazine increase.
- 2292 `vent`: Native weapon has no warp-quelling action; actual reload/charge/special distinct. Exact current native graph and inherited input proof required.
- 2293 `routing`: Correct current existing controller and native action family; one writer, no ordinary secondary owner for F/G item.
- 2294 `existing_owner`: No steal from current native physical or synthetic owner, exact action identity/generation and physical priority.
- 2295 `manual_lmb_priority`: Deliver physical LMB unchanged, no duplicated synthetic trigger/release; exact matching owned retirement/handoff.
- 2296 `hard_override`: Physical reload/interact/wield/defense/manual takeover; existing exact hold/charge cancellation preserved through actual native interruption, no false release.
- 2297 `target_switch`: Old/new target and current owner/generation; no stale target/charge/receipt or unintended shot at replacement.
- 2298 `side_rear`: Native camera/geometry ownership and side/rear safety, no wrong-target synthetic shot or rotation.
- 2299 `native_ray_lost`: Loss of valid current geometry/owner stops optional offense without unsafe native false hold or fabricated shot.
- 2300 `empty_ammo`: Current actual native usable ammo unavailable; no synthetic shot/reload bypass or inferred depletion from stale state.
- 2301 `native_generation`: Replacement handler/slot/template/world/action/target context retires stale owner and receipts; no old reference call.
- 2302 `terminal`: Exact native terminal, distinct emitted event, actual matched resource and retirement; no action-start or generic PASS settlement. One pulse versus actual native cone effects; actual ammo per pulse, no target-hit count as fire cardinality.
  - `test_native_ranged143.lua::flamer_p1_m1__responsive_mode_transition` (registered=true): Exact hip single pulse and braced stream transition, per-pulse ammo, separate cone effect and native stop.
- 2303 `trigger_disable`: Disable stops new synthetic input and retires only exact old owner/hold after valid native cancellation/terminal; physical input unchanged.

Historical fire: 36 positions in 13 exact keys. Original row ordinals and all reference fields are retained in INVENTORY_DELTA. Current case/ordinal evidence must be distinct; typed crosswalk where required.

- `flamer_p1_m1__responsive_active_pending_ray_lost` / `action_shoot` / index `1` / config `1` / `stream/single` / special `false`: 2 distinct required occurrences; original CSV rows 322, 1462.
- `flamer_p1_m1__responsive_active_pending_trigger_disable` / `action_shoot` / index `1` / config `1` / `stream/single` / special `false`: 2 distinct required occurrences; original CSV rows 323, 1463.
- `flamer_p1_m1__responsive_active_ray_lost` / `action_shoot` / index `1` / config `1` / `stream/single` / special `false`: 2 distinct required occurrences; original CSV rows 313, 1453.
- `flamer_p1_m1__responsive_active_trigger_disable` / `action_shoot` / index `1` / config `1` / `stream/single` / special `false`: 2 distinct required occurrences; original CSV rows 314, 1454.
- `flamer_p1_m1__responsive_ads_initial_conflict` / `action_shoot_braced` / index `1` / config `1` / `stream/auto` / special `false`: 6 distinct required occurrences; original CSV rows 318, 319, 320, 1458, 1459, 1460.
- `flamer_p1_m1__responsive_ads_root` / `action_shoot_braced` / index `1` / config `1` / `stream/auto` / special `false`: 6 distinct required occurrences; original CSV rows 315, 316, 317, 1455, 1456, 1457.
- `flamer_p1_m1__responsive_existing_owner` / `action_shoot` / index `1` / config `1` / `stream/single` / special `false`: 2 distinct required occurrences; original CSV rows 325, 1465.
- `flamer_p1_m1__responsive_hard_override` / `action_shoot` / index `1` / config `1` / `stream/single` / special `false`: 2 distinct required occurrences; original CSV rows 324, 1464.
- `flamer_p1_m1__responsive_initial_conflict` / `action_shoot` / index `1` / config `1` / `stream/single` / special `false`: 2 distinct required occurrences; original CSV rows 312, 1452.
- `flamer_p1_m1__responsive_mode_transition` / `action_shoot` / index `1` / config `1` / `stream/single` / special `false`: 2 distinct required occurrences; original CSV rows 976, 2116.
- `flamer_p1_m1__responsive_mode_transition` / `action_shoot_braced` / index `1` / config `1` / `stream/auto` / special `false`: 4 distinct required occurrences; original CSV rows 977, 978, 2117, 2118.
- `flamer_p1_m1__responsive_resource_depletion` / `action_shoot` / index `1` / config `1` / `stream/single` / special `false`: 2 distinct required occurrences; original CSV rows 321, 1461.
- `flamer_p1_m1__responsive_root` / `action_shoot` / index `1` / config `1` / `stream/single` / special `false`: 2 distinct required occurrences; original CSV rows 311, 1451.

### 20. `forcestaff_p1_m1`

Original CSV record 92. Original `IMPLEMENTED_AWAITING_VALIDATION`; original units R02-STAFF, A02-FIRE, A05-MATRIX. Final `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_staffs/forcestaff_p1_m1.lua`. rapid_left 231-315; action_charge 316-406; action_trigger_explosion 407-462; special 463-942; vent 943-1012.

**Native firing and resources.** Primary spawn_projectile (force_staff_ball) native fire .1 and repeat condition. Secondary position-finder charge, min hold .3, chain .5, use_charge explosion at live marker. Cost/duration source .5-3, charge .15-.3/full .03-.06, release .03-.09, primary .025-.075; use actual stats. Native vent; no ammo reload.

**Generated/conditional semantics and root cause.** Voidblast must distinguish projectile primary from explosion secondary, even if both have charge_template for payment. Existing marker gate reads current position and checks gap, and ActionExplosion clears position on finish. Future marker availability when idle is not a guaranteed target. Native explosion pays and clears charge at start, server effect separate. The legal current floor can be <.35 (e.g. .5/3 at neutral durations); native_plan28 only samples .35/.65/1, and tick lower-goal gate uses .35. Exact secondary ExplosionTemplates.default_force_staff_demolition at 434, primary ProjectileTemplates.force_staff_ball at 307. The native position-finder is not a primary target hit and the native server explosion can affect a different set of targets. Shared Staff stab/swipe profile families force_staff_bash, force_staff_bash_stab_heavy and heavy_force_staff_bash are selected by actual admitted branch, not by Staff name.

**Existing correct production path.** Existing SmartStaffController.native_plan28, SmartStaffPolicy.plan_native28, actual native cost modifiers, committed charge, primary alternative and safe recovery; manual charge handoff is already present. Native vent/recovery and held special routes remain separate from normal firing. No ordinary ammo magazine or ADS (RMB charges). The blast marker gate and native damage forecast are real; do not replace them.

**Exact implementation delta.** Extend R02-STAFF exact class/mode description, include legal attainable low floor in bounded native comparison only with current valid marker/geometry and effect forecast. Keep marker reset and recheck at release. Typed primary dispatch and explosion payment receipts; extend existing held-special contact, no alternate writer.

**Units:** R01-NATIVE-RECEIPT, R02-STAFF, R01-CONTACT, C01-HOLD, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX.

**Future independent evidence.** Live configuration, exact action and resource settlement, independent native hit/effect evidence where applicable; no prior result transfers.

Native and production contract references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_charge_templates.lua:155-268` - Four distinct warp cost and charge ranges; actual buff-adjusted native duration and attack-specific cost are required..
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_spawn_projectile.lua:165-315,441-492+` - Native projectile dispatch and payment; native authoritative projectile/hit is distinct from a local action ACK..
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_trigger_explosion.lua:21-58` - ActionExplosion.start pays and clears charge, server _explode uses live position, finish clears position; no invented local damage receipt..
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffController.lua` - native_plan28 1107-1315; manual_charge_handoff 1321-1361; tick 1423-2437; primary root acknowledgment 1467-1522; lower goal 2105; marker read 1038-1106.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffPolicy.lua` - can_finish_now 543-545; runtime_budget 602-672; resource_admission 690-709; native_chain_time30 760-771; plan_native28 772-877.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAoEValue.lua` - staff_secondary_geometry 98-126; profile 127-151.
- Shared ownership path and references in section 3 also apply, with the mark-specific controller/mode above. No second primary writer.

Exact matrix fields (original source row order; registered fixture does not establish exact assertion):

| CSV row | Field | Existing or proposed exact case | Source disposition |
|---:|---|---|---|
| 2304 | idle | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p1_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2305 | ready | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p1_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2306 | native_primary_start | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p1_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2307 | native_auto | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2308 | native_single | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p1_m1__specialized_adaptive_primary_sufficient` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2309 | native_burst | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2310 | charge_release | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p1_m1__specialized_adaptive_full_charge_high_value` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2311 | ads | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2312 | mode_transition | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p1_m1__specialized_adaptive_mode_transition` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2313 | special | `test_native_ranged143.lua :: forcestaff_p1_m1__responsive_special_hold_sweep` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2314 | resource_depletion | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p1_m1__specialized_adaptive_resource_depletion` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2315 | reload | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2316 | vent | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p1_m1__specialized_vent_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2317 | routing | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p1_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2318 | existing_owner | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p1_m1__specialized_manual_existing` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2319 | manual_lmb_priority | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p1_m1__specialized_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2320 | hard_override | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p1_m1__specialized_adaptive_native_generation` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2321 | target_switch | `test_production143.lua :: native_matrix_ranged_forcestaff_p1_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2322 | side_rear | `test_production143.lua :: native_matrix_ranged_forcestaff_p1_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2323 | native_ray_lost | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p1_m1__specialized_adaptive_target_loss` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2324 | empty_ammo | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2325 | native_generation | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p1_m1__specialized_adaptive_native_generation` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2326 | terminal | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p1_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2327 | trigger_disable | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p1_m1__specialized_active_trigger_disable17` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |

Field-specific assertions and additional case registrations:
- 2304 `idle`: No pending synthetic request/owned active action while idle; manual input unchanged.
- 2305 `ready`: Current exact admitted native action, template, slot, selected configuration and valid resources; no synthetic admission on stale/blocked owner.
- 2306 `native_primary_start`: Matching native new start/used_input/context and owner, one intended trigger; ACK distinct from actual dispatch.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_primary_sufficient` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_full_charge_high_value` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_stronger_partial_charge` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_partial_low` (registered=true): Native low legal candidate versus full/primary, actual floor and safe resources. No universal fixed percentage.
- 2307 `native_auto`: Primary native single projectile, secondary charged position explosion; neither is native automatic bullet or stream.
- 2308 `native_single`: One intended native single emission, exact selected configuration and paired actual payment; no inferred extra shot from config array or ammo cost. Voidblast exact live position marker and explosion payment/effect; primary projectile distinct.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_primary_sufficient` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_full_charge_high_value` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_stronger_partial_charge` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_partial_low` (registered=true): Native low legal candidate versus full/primary, actual floor and safe resources. No universal fixed percentage.
- 2309 `native_burst`: No native finite multi-shot burst in primary or explosion.
- 2310 `charge_release`: Exact owned native charge action, actual legal measured release and typed dispatch/payment, no fake release on cancellation; native forced release distinct. Voidblast exact live position marker and explosion payment/effect; primary projectile distinct.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_primary_sufficient` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_full_charge_high_value` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_stronger_partial_charge` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_partial_low` (registered=true): Native low legal candidate versus full/primary, actual floor and safe resources. No universal fixed percentage.
- 2311 `ads`: Staff RMB is native charge, not ADS; no ordinary inventory magazine or reload/empty-ammo contract. Native Peril and vent/resource field remain applicable.
- 2312 `mode_transition`: Native legal transition with real previous/new action and config; old owner retired, new owner not inherited incorrectly. Voidblast exact live position marker and explosion payment/effect; primary projectile distinct.
- 2313 `special`: Exact native admitted special action (or utility toggle), actual matching effect/payment/terminal; no generic ordinary root substituted.
  - `test_native_ranged143.lua::forcestaff_p1_m1__responsive_special_hold_sweep` (registered=false): Exact held special light and heavy, native cancel and physical priority, independent of charge/vent.
- 2314 `resource_depletion`: Observe actual current native resource pool and depletion or safe reserve/peril limit, no extra trigger after native admission fails. Voidblast exact live position marker and explosion payment/effect; primary projectile distinct.
- 2315 `reload`: Staff RMB is native charge, not ADS; no ordinary inventory magazine or reload/empty-ammo contract. Native Peril and vent/resource field remain applicable.
- 2316 `vent`: Native legal warp vent and cost/recovery, actual native termination, manual/defense unchanged. Voidblast exact live position marker and explosion payment/effect; primary projectile distinct.
- 2317 `routing`: Correct current existing controller and native action family; one writer, no ordinary secondary owner for F/G item.
- 2318 `existing_owner`: No steal from current native physical or synthetic owner, exact action identity/generation and physical priority.
- 2319 `manual_lmb_priority`: Deliver physical LMB unchanged, no duplicated synthetic trigger/release; exact matching owned retirement/handoff.
- 2320 `hard_override`: Physical reload/interact/wield/defense/manual takeover; existing exact hold/charge cancellation preserved through actual native interruption, no false release.
  - `staff_override18.lua::forcestaff_p1_m1__specialized_adaptive_manual_override` (registered=true): Actual manual/equipment native handoff and valid current owner; do not substitute bare generation fixture.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_native_generation` (registered=false): Exact old/new native generation and stale owner/marker/receipt retirement.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_native_rejection` (registered=false): Native action rejection, pending/committed distinction, no synthetic success or extra release.
- 2321 `target_switch`: Old/new target and current owner/generation; no stale target/charge/receipt or unintended shot at replacement.
- 2322 `side_rear`: Native camera/geometry ownership and side/rear safety, no wrong-target synthetic shot or rotation.
- 2323 `native_ray_lost`: Loss of valid current geometry/owner stops optional offense without unsafe native false hold or fabricated shot.
  - `staff_override18.lua::forcestaff_p1_m1__specialized_adaptive_manual_override` (registered=true): Actual manual/equipment native handoff and valid current owner; do not substitute bare generation fixture.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_native_generation` (registered=false): Exact old/new native generation and stale owner/marker/receipt retirement.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_native_rejection` (registered=false): Native action rejection, pending/committed distinction, no synthetic success or extra release.
- 2324 `empty_ammo`: Staff RMB is native charge, not ADS; no ordinary inventory magazine or reload/empty-ammo contract. Native Peril and vent/resource field remain applicable.
- 2325 `native_generation`: Replacement handler/slot/template/world/action/target context retires stale owner and receipts; no old reference call.
  - `staff_override18.lua::forcestaff_p1_m1__specialized_adaptive_manual_override` (registered=true): Actual manual/equipment native handoff and valid current owner; do not substitute bare generation fixture.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_native_generation` (registered=false): Exact old/new native generation and stale owner/marker/receipt retirement.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_native_rejection` (registered=false): Native action rejection, pending/committed distinction, no synthetic success or extra release.
- 2326 `terminal`: Exact native terminal, distinct emitted event, actual matched resource and retirement; no action-start or generic PASS settlement. Voidblast exact live position marker and explosion payment/effect; primary projectile distinct.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_primary_sufficient` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_full_charge_high_value` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_stronger_partial_charge` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_partial_low` (registered=true): Native low legal candidate versus full/primary, actual floor and safe resources. No universal fixed percentage.
- 2327 `trigger_disable`: Disable stops new synthetic input and retires only exact old owner/hold after valid native cancellation/terminal; physical input unchanged.
  - `staff_override18.lua::forcestaff_p1_m1__specialized_adaptive_manual_override` (registered=true): Actual manual/equipment native handoff and valid current owner; do not substitute bare generation fixture.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_adaptive_native_generation` (registered=false): Exact old/new native generation and stale owner/marker/receipt retirement.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p1_m1__specialized_native_rejection` (registered=false): Native action rejection, pending/committed distinction, no synthetic success or extra release.

Historical fire: 18 positions in 12 exact keys. Original row ordinals and all reference fields are retained in INVENTORY_DELTA. Current case/ordinal evidence must be distinct; typed crosswalk where required.

- `forcestaff_p1_m1__specialized_adaptive_full_charge_high_value` / `action_trigger_explosion` / index `1` / config `1` / `area-explosion/charged` / special `false`: 1 distinct required occurrences; original CSV rows 2254.
- `forcestaff_p1_m1__specialized_adaptive_partial_low` / `action_trigger_explosion` / index `1` / config `1` / `area-explosion/charged` / special `false`: 1 distinct required occurrences; original CSV rows 2215.
- `forcestaff_p1_m1__specialized_adaptive_primary_sufficient` / `rapid_left` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1134, 2279.
- `forcestaff_p1_m1__specialized_adaptive_stronger_partial_charge` / `action_trigger_explosion` / index `1` / config `1` / `area-explosion/charged` / special `false`: 1 distinct required occurrences; original CSV rows 2280.
- `forcestaff_p1_m1__specialized_charged_physical_click` / `action_trigger_explosion` / index `1` / config `1` / `area-explosion/charged` / special `false`: 1 distinct required occurrences; original CSV rows 2252.
- `forcestaff_p1_m1__specialized_charged_physical_hold` / `action_trigger_explosion` / index `1` / config `1` / `area-explosion/charged` / special `false`: 1 distinct required occurrences; original CSV rows 2251.
- `forcestaff_p1_m1__specialized_charged_physical_release` / `action_trigger_explosion` / index `1` / config `1` / `area-explosion/charged` / special `false`: 1 distinct required occurrences; original CSV rows 2253.
- `forcestaff_p1_m1__specialized_initial_conflict` / `rapid_left` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1079, 2220.
- `forcestaff_p1_m1__specialized_manual_existing` / `rapid_left` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1082, 2223.
- `forcestaff_p1_m1__specialized_primary_hold_conflict` / `rapid_left` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1080, 2221.
- `forcestaff_p1_m1__specialized_primary_release_conflict` / `rapid_left` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1081, 2222.
- `forcestaff_p1_m1__specialized_root` / `rapid_left` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1078, 2219.

### 21. `forcestaff_p2_m1`

Original CSV record 93. Original `IMPLEMENTED_AWAITING_VALIDATION`; original units R02-STAFF, A02-FIRE, A05-MATRIX. Final `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_staffs/forcestaff_p2_m1.lua`. action_shoot_flame 268-372; action_charge_flame 373-446; action_shoot_charged_flame 447-519; special 520-995; vent 996-1062.

**Native firing and resources.** Primary flamer_gas_burst immediate one emission (native repeat .65), charge_template is Peril payment not a required charge input. Secondary charged gas stream, min hold .4, chain .5; native cancel_flame and conditional keep_charging, stored charge and per-pulse Peril. Charge duration 1.5-2; charge .15-.25/full .03-.05, primary .025-.075, stream .005-.02 per native pulse; current buffs control. Native vent, no reload/empty magazine.

**Generated/conditional semantics and root cause.** Inferno primary is wrongly labeled charged by SmartFireCycle.describe and native_state when charge_template alone drives classification. Primary and sustained secondary have distinct native contact and Peril cost. Existing native nil-zone warp_fire_auto target-index forecast and Inferno strategy already account for stream window and burn marginal; preserve them. .5/2 native floor .25 can be below sampled .35, but minimum usable stream/ramp and safe payment still constrain admission. Native warp_fire_burst and warp_fire_auto at 362/503; their native handling 338-401 distinguishes one burst emission (max_shots=1) and .25 stream pulse with ramp-up. Native primary repetition condition at 299 is an ordered legal new action, not sustained automatic primary. Preserve actual warp_fire native damage/DoT contract and the existing inferno target-index and stream effect model.

**Existing correct production path.** Existing SmartStaffController.native_plan28, SmartStaffPolicy.plan_native28, actual native cost modifiers, committed charge, primary alternative and safe recovery; manual charge handoff is already present. Native vent/recovery and held special routes remain separate from normal firing. No ordinary ammo magazine or ADS (RMB charges). Inferno native stream window, spread-next and extend-stream policy, native nil-zone damage and actual stack-aware policy are already implemented.

**Exact implementation delta.** Classify immediate gas burst as single; require actual native charge/release topology for charged classification. Preserve historical primary charged label via explicit A02 crosswalk, not changed historical denominator. Add legal low fraction only if native sustained window and forecast justify it. Distinguish pulse/debit, contact, and actual burn, retain native Peril stop/vent/manual handoff.

**Units:** R01-NATIVE-RECEIPT, R02-STAFF, R01-CONTACT, C01-HOLD, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX.

**Future independent evidence.** Live configuration, exact action and resource settlement, independent native hit/effect evidence where applicable; no prior result transfers.

Native and production contract references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_charge_templates.lua:155-268` - Four distinct warp cost and charge ranges; actual buff-adjusted native duration and attack-specific cost are required..
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/flamer_gas_templates.lua:6-35` - Burst and auto gas templates; registered gas effects, size and burn contract..
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_flamer_gas_burst.lua:43-123,219-328,331+` - Immediate burst emission, cone contacts and damage; native charge template may represent warp payment only..
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_flamer_gas.lua:51-119,119-248,272-394,396-449` - Sustained gas pulse and separate damage update, ramps, contact threshold and server effect; no hit per ammo inference..
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua:291-344,345-401,686-722,1025-1031` - Native actual handling definitions for gas burst/stream, dual auto/single/spin, Electrokinetic and Galvanic; effective weapon stats modify applicable parameters..
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffController.lua` - native_plan28 1107-1315; manual_charge_handoff 1321-1361; tick 1423-2437; primary root acknowledgment 1467-1522; lower goal 2105; marker read 1038-1106.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffPolicy.lua` - can_finish_now 543-545; runtime_budget 602-672; resource_admission 690-709; native_chain_time30 760-771; plan_native28 772-877.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAoEValue.lua` - staff_secondary_geometry 98-126; profile 127-151.
- Shared ownership path and references in section 3 also apply, with the mark-specific controller/mode above. No second primary writer.

Exact matrix fields (original source row order; registered fixture does not establish exact assertion):

| CSV row | Field | Existing or proposed exact case | Source disposition |
|---:|---|---|---|
| 2328 | idle | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p2_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2329 | ready | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p2_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2330 | native_primary_start | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p2_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2331 | native_auto | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p2_m1__specialized_adaptive_full_charge_high_value` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2332 | native_single | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p2_m1__specialized_adaptive_mode_transition` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2333 | native_burst | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2334 | charge_release | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p2_m1__specialized_charged_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2335 | ads | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2336 | mode_transition | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p2_m1__specialized_adaptive_mode_transition` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2337 | special | `test_native_ranged143.lua :: forcestaff_p2_m1__responsive_special_hold_sweep` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2338 | resource_depletion | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p2_m1__specialized_adaptive_resource_depletion` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2339 | reload | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2340 | vent | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p2_m1__specialized_vent_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2341 | routing | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p2_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2342 | existing_owner | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p2_m1__specialized_manual_existing` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2343 | manual_lmb_priority | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p2_m1__specialized_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2344 | hard_override | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p2_m1__specialized_adaptive_native_generation` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2345 | target_switch | `test_production143.lua :: native_matrix_ranged_forcestaff_p2_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2346 | side_rear | `test_production143.lua :: native_matrix_ranged_forcestaff_p2_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2347 | native_ray_lost | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p2_m1__specialized_adaptive_target_loss` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2348 | empty_ammo | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2349 | native_generation | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p2_m1__specialized_adaptive_native_generation` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2350 | terminal | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p2_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2351 | trigger_disable | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p2_m1__specialized_active_trigger_disable17` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |

Field-specific assertions and additional case registrations:
- 2328 `idle`: No pending synthetic request/owned active action while idle; manual input unchanged.
- 2329 `ready`: Current exact admitted native action, template, slot, selected configuration and valid resources; no synthetic admission on stale/blocked owner.
- 2330 `native_primary_start`: Matching native new start/used_input/context and owner, one intended trigger; ACK distinct from actual dispatch.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_primary_sufficient` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_full_charge_high_value` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_stronger_partial_charge` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_partial_low` (registered=true): Native low legal candidate versus full/primary, actual floor and safe resources. No universal fixed percentage.
- 2331 `native_auto`: Native selected sustained mode continues with actual cadence and per-emission/config resource evidence until native stop; no synthetic repeated trigger. For typed channel use native continuation and actual terminal instead of per-bullet proof. Inferno immediate gas burst vs charged continuous stream; actual Peril per emission, stored charge and native stop; burn separate.
- 2332 `native_single`: One intended native single emission, exact selected configuration and paired actual payment; no inferred extra shot from config array or ammo cost. Inferno immediate gas burst vs charged continuous stream; actual Peril per emission, stored charge and native stop; burn separate.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_primary_sufficient` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_full_charge_high_value` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_stronger_partial_charge` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_partial_low` (registered=true): Native low legal candidate versus full/primary, actual floor and safe resources. No universal fixed percentage.
- 2333 `native_burst`: Immediate primary one gas emission, secondary continuous stream; no finite multi-shot burst.
- 2334 `charge_release`: Exact owned native charge action, actual legal measured release and typed dispatch/payment, no fake release on cancellation; native forced release distinct. Inferno immediate gas burst vs charged continuous stream; actual Peril per emission, stored charge and native stop; burn separate.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_primary_sufficient` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_full_charge_high_value` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_stronger_partial_charge` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_partial_low` (registered=true): Native low legal candidate versus full/primary, actual floor and safe resources. No universal fixed percentage.
- 2335 `ads`: Staff RMB is native charge, not ADS; no ordinary inventory magazine or reload/empty-ammo contract. Native Peril and vent/resource field remain applicable.
- 2336 `mode_transition`: Native legal transition with real previous/new action and config; old owner retired, new owner not inherited incorrectly. Inferno immediate gas burst vs charged continuous stream; actual Peril per emission, stored charge and native stop; burn separate.
- 2337 `special`: Exact native admitted special action (or utility toggle), actual matching effect/payment/terminal; no generic ordinary root substituted.
  - `test_native_ranged143.lua::forcestaff_p2_m1__responsive_special_hold_sweep` (registered=false): Exact held special light and heavy, native cancel and physical priority, independent of charge/vent.
- 2338 `resource_depletion`: Observe actual current native resource pool and depletion or safe reserve/peril limit, no extra trigger after native admission fails. Inferno immediate gas burst vs charged continuous stream; actual Peril per emission, stored charge and native stop; burn separate.
- 2339 `reload`: Staff RMB is native charge, not ADS; no ordinary inventory magazine or reload/empty-ammo contract. Native Peril and vent/resource field remain applicable.
- 2340 `vent`: Native legal warp vent and cost/recovery, actual native termination, manual/defense unchanged. Inferno immediate gas burst vs charged continuous stream; actual Peril per emission, stored charge and native stop; burn separate.
- 2341 `routing`: Correct current existing controller and native action family; one writer, no ordinary secondary owner for F/G item.
- 2342 `existing_owner`: No steal from current native physical or synthetic owner, exact action identity/generation and physical priority.
- 2343 `manual_lmb_priority`: Deliver physical LMB unchanged, no duplicated synthetic trigger/release; exact matching owned retirement/handoff.
- 2344 `hard_override`: Physical reload/interact/wield/defense/manual takeover; existing exact hold/charge cancellation preserved through actual native interruption, no false release.
  - `staff_override18.lua::forcestaff_p2_m1__specialized_adaptive_manual_override` (registered=true): Actual manual/equipment native handoff and valid current owner; do not substitute bare generation fixture.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_native_generation` (registered=false): Exact old/new native generation and stale owner/marker/receipt retirement.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_native_rejection` (registered=false): Native action rejection, pending/committed distinction, no synthetic success or extra release.
- 2345 `target_switch`: Old/new target and current owner/generation; no stale target/charge/receipt or unintended shot at replacement.
- 2346 `side_rear`: Native camera/geometry ownership and side/rear safety, no wrong-target synthetic shot or rotation.
- 2347 `native_ray_lost`: Loss of valid current geometry/owner stops optional offense without unsafe native false hold or fabricated shot.
  - `staff_override18.lua::forcestaff_p2_m1__specialized_adaptive_manual_override` (registered=true): Actual manual/equipment native handoff and valid current owner; do not substitute bare generation fixture.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_native_generation` (registered=false): Exact old/new native generation and stale owner/marker/receipt retirement.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_native_rejection` (registered=false): Native action rejection, pending/committed distinction, no synthetic success or extra release.
- 2348 `empty_ammo`: Staff RMB is native charge, not ADS; no ordinary inventory magazine or reload/empty-ammo contract. Native Peril and vent/resource field remain applicable.
- 2349 `native_generation`: Replacement handler/slot/template/world/action/target context retires stale owner and receipts; no old reference call.
  - `staff_override18.lua::forcestaff_p2_m1__specialized_adaptive_manual_override` (registered=true): Actual manual/equipment native handoff and valid current owner; do not substitute bare generation fixture.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_native_generation` (registered=false): Exact old/new native generation and stale owner/marker/receipt retirement.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_native_rejection` (registered=false): Native action rejection, pending/committed distinction, no synthetic success or extra release.
- 2350 `terminal`: Exact native terminal, distinct emitted event, actual matched resource and retirement; no action-start or generic PASS settlement. Inferno immediate gas burst vs charged continuous stream; actual Peril per emission, stored charge and native stop; burn separate.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_primary_sufficient` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_full_charge_high_value` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_stronger_partial_charge` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_partial_low` (registered=true): Native low legal candidate versus full/primary, actual floor and safe resources. No universal fixed percentage.
- 2351 `trigger_disable`: Disable stops new synthetic input and retires only exact old owner/hold after valid native cancellation/terminal; physical input unchanged.
  - `staff_override18.lua::forcestaff_p2_m1__specialized_adaptive_manual_override` (registered=true): Actual manual/equipment native handoff and valid current owner; do not substitute bare generation fixture.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_adaptive_native_generation` (registered=false): Exact old/new native generation and stale owner/marker/receipt retirement.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p2_m1__specialized_native_rejection` (registered=false): Native action rejection, pending/committed distinction, no synthetic success or extra release.

Historical fire: 56 positions in 13 exact keys. Original row ordinals and all reference fields are retained in INVENTORY_DELTA. Current case/ordinal evidence must be distinct; typed crosswalk where required.

- `forcestaff_p2_m1__specialized_adaptive_full_charge_high_value` / `action_shoot_charged_flame` / index `1` / config `1` / `stream/auto` / special `false`: 20 distinct required occurrences; original CSV rows 1116, 1117, 1118, 1119, 1120, 1121, 1122, 1123, 1124, 1125, 2261, 2262, 2263, 2264, 2265, 2266, 2267, 2268, 2269, 2270.
- `forcestaff_p2_m1__specialized_adaptive_partial_low` / `action_shoot_charged_flame` / index `1` / config `1` / `stream/auto` / special `false`: 4 distinct required occurrences; original CSV rows 1075, 1076, 2216, 2217.
- `forcestaff_p2_m1__specialized_adaptive_primary_sufficient` / `action_shoot_flame` / index `1` / config `1` / `stream/charged` / special `false`: 2 distinct required occurrences; original CSV rows 1135, 2281.
  - Explicit semantic crosswalk: Retain original ordinal and historical key. A02 explicit native class-backed current typed single receipt in same scenario/action/actual config can consume this one historical position; no auto credit or rewriting denominator.
- `forcestaff_p2_m1__specialized_adaptive_stronger_partial_charge` / `action_shoot_charged_flame` / index `1` / config `1` / `stream/auto` / special `false`: 4 distinct required occurrences; original CSV rows 1136, 1137, 2282, 2283.
- `forcestaff_p2_m1__specialized_charged_lifecycle` / `action_shoot_charged_flame` / index `1` / config `1` / `stream/auto` / special `false`: 4 distinct required occurrences; original CSV rows 921, 922, 2061, 2062.
- `forcestaff_p2_m1__specialized_charged_physical_click` / `action_shoot_charged_flame` / index `1` / config `1` / `stream/auto` / special `false`: 4 distinct required occurrences; original CSV rows 1112, 1113, 2257, 2258.
- `forcestaff_p2_m1__specialized_charged_physical_hold` / `action_shoot_charged_flame` / index `1` / config `1` / `stream/auto` / special `false`: 4 distinct required occurrences; original CSV rows 1110, 1111, 2255, 2256.
- `forcestaff_p2_m1__specialized_charged_physical_release` / `action_shoot_charged_flame` / index `1` / config `1` / `stream/auto` / special `false`: 4 distinct required occurrences; original CSV rows 1114, 1115, 2259, 2260.
- `forcestaff_p2_m1__specialized_initial_conflict` / `action_shoot_flame` / index `1` / config `1` / `stream/charged` / special `false`: 2 distinct required occurrences; original CSV rows 1084, 2225.
  - Explicit semantic crosswalk: Retain original ordinal and historical key. A02 explicit native class-backed current typed single receipt in same scenario/action/actual config can consume this one historical position; no auto credit or rewriting denominator.
- `forcestaff_p2_m1__specialized_manual_existing` / `action_shoot_flame` / index `1` / config `1` / `stream/charged` / special `false`: 2 distinct required occurrences; original CSV rows 1087, 2228.
  - Explicit semantic crosswalk: Retain original ordinal and historical key. A02 explicit native class-backed current typed single receipt in same scenario/action/actual config can consume this one historical position; no auto credit or rewriting denominator.
- `forcestaff_p2_m1__specialized_primary_hold_conflict` / `action_shoot_flame` / index `1` / config `1` / `stream/charged` / special `false`: 2 distinct required occurrences; original CSV rows 1085, 2226.
  - Explicit semantic crosswalk: Retain original ordinal and historical key. A02 explicit native class-backed current typed single receipt in same scenario/action/actual config can consume this one historical position; no auto credit or rewriting denominator.
- `forcestaff_p2_m1__specialized_primary_release_conflict` / `action_shoot_flame` / index `1` / config `1` / `stream/charged` / special `false`: 2 distinct required occurrences; original CSV rows 1086, 2227.
  - Explicit semantic crosswalk: Retain original ordinal and historical key. A02 explicit native class-backed current typed single receipt in same scenario/action/actual config can consume this one historical position; no auto credit or rewriting denominator.
- `forcestaff_p2_m1__specialized_root` / `action_shoot_flame` / index `1` / config `1` / `stream/charged` / special `false`: 2 distinct required occurrences; original CSV rows 1083, 2224.
  - Explicit semantic crosswalk: Retain original ordinal and historical key. A02 explicit native class-backed current typed single receipt in same scenario/action/actual config can consume this one historical position; no auto credit or rewriting denominator.

### 22. `forcestaff_p3_m1`

Original CSV record 94. Original `IMPLEMENTED_AWAITING_VALIDATION`; original units R02-STAFF, A02-FIRE, A05-MATRIX. Final `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_staffs/forcestaff_p3_m1.lua`. rapid_left 278-362; charge 363-441; action_shoot_charged 442-536; special 537-1016; vent 1017-1086.

**Native firing and resources.** Primary native spawn_projectile; secondary native chain-lightning, .5 chain, native stop_time/crit .6 and explicit root/jump/finish. Native charge .7-1.4, cost .1-.2/full .03-.05, fire .075-.15, native stats vary. Native vent and safe interruption, no magazine.

**Generated/conditional semantics and root cause.** Electrokinetic has native chain root selection and bounded effect, not generic auto bullets. Existing SmartAoEValue.staff_secondary_geometry bounds one jump and current registered target. Native finish and authoritative damage matter; no inferred damage per hold frame. Native floor at neutral .5/1.4 is already above .35; only under actual faster native conditions could a legal lower floor be considered, not an unconditional new lower fraction. Native default_chain_lighting_attack (exact native spelling) and electrocution at 528-529, current handling forcestaff_p3_m1_chain_lightning 394-401 has crit modifier .05-.25. Native stop and actual root/jump are not a per-tick hitscan rate; existing chain value must not inherit generic beam damage or a guaranteed crit.

**Existing correct production path.** Existing SmartStaffController.native_plan28, SmartStaffPolicy.plan_native28, actual native cost modifiers, committed charge, primary alternative and safe recovery; manual charge handoff is already present. Native vent/recovery and held special routes remain separate from normal firing. No ordinary ammo magazine or ADS (RMB charges). Native chain cost, channel_valid, native_stream_window and one-jump bounded value exist.

**Exact implementation delta.** Correct charge vs primary projectile vs actual channel in shared mode description; use typed channel start/continue/end and Peril evidence, not _prepare_shooting count. R02-STAFF floor extension only when actual attainable floor differs and a native option is better. Preserve .6 stop and native root/finish. Extend existing held-special contact route.

**Units:** R01-NATIVE-RECEIPT, R02-STAFF, R01-CONTACT, C01-HOLD, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX.

**Future independent evidence.** Live configuration, exact action and resource settlement, independent native hit/effect evidence where applicable; no prior result transfers.

Native and production contract references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_charge_templates.lua:155-268` - Four distinct warp cost and charge ranges; actual buff-adjusted native duration and attack-specific cost are required..
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_spawn_projectile.lua:165-315,441-492+` - Native projectile dispatch and payment; native authoritative projectile/hit is distinct from a local action ACK..
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_chain_lightning.lua:103-132,203-259,320-348,390-431,494-538` - Native chain root and stop/finish; damage resolved on authoritative path, not one bullet per frame..
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua:291-344,345-401,686-722,1025-1031` - Native actual handling definitions for gas burst/stream, dual auto/single/spin, Electrokinetic and Galvanic; effective weapon stats modify applicable parameters..
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffController.lua` - native_plan28 1107-1315; manual_charge_handoff 1321-1361; tick 1423-2437; primary root acknowledgment 1467-1522; lower goal 2105; marker read 1038-1106.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffPolicy.lua` - can_finish_now 543-545; runtime_budget 602-672; resource_admission 690-709; native_chain_time30 760-771; plan_native28 772-877.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAoEValue.lua` - staff_secondary_geometry 98-126; profile 127-151.
- Shared ownership path and references in section 3 also apply, with the mark-specific controller/mode above. No second primary writer.

Exact matrix fields (original source row order; registered fixture does not establish exact assertion):

| CSV row | Field | Existing or proposed exact case | Source disposition |
|---:|---|---|---|
| 2352 | idle | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p3_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2353 | ready | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p3_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2354 | native_primary_start | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p3_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2355 | native_auto | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p3_m1__specialized_charged_lifecycle` | MAP_EXISTING_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2356 | native_single | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p3_m1__specialized_adaptive_primary_sufficient` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2357 | native_burst | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2358 | charge_release | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p3_m1__specialized_charged_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2359 | ads | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2360 | mode_transition | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p3_m1__specialized_adaptive_mode_transition` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2361 | special | `test_native_ranged143.lua :: forcestaff_p3_m1__responsive_special_hold_sweep` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2362 | resource_depletion | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p3_m1__specialized_adaptive_resource_depletion` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2363 | reload | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2364 | vent | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p3_m1__specialized_vent_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2365 | routing | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p3_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2366 | existing_owner | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p3_m1__specialized_manual_existing` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2367 | manual_lmb_priority | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p3_m1__specialized_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2368 | hard_override | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p3_m1__specialized_adaptive_native_generation` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2369 | target_switch | `test_production143.lua :: native_matrix_ranged_forcestaff_p3_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2370 | side_rear | `test_production143.lua :: native_matrix_ranged_forcestaff_p3_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2371 | native_ray_lost | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p3_m1__specialized_adaptive_target_loss` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2372 | empty_ammo | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2373 | native_generation | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p3_m1__specialized_adaptive_native_generation` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2374 | terminal | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p3_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2375 | trigger_disable | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p3_m1__specialized_active_trigger_disable17` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |

Field-specific assertions and additional case registrations:
- 2352 `idle`: No pending synthetic request/owned active action while idle; manual input unchanged.
- 2353 `ready`: Current exact admitted native action, template, slot, selected configuration and valid resources; no synthetic admission on stale/blocked owner.
- 2354 `native_primary_start`: Matching native new start/used_input/context and owner, one intended trigger; ACK distinct from actual dispatch.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_adaptive_primary_sufficient` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_adaptive_full_charge_high_value` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_adaptive_stronger_partial_charge` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
- 2355 `native_auto`: Native selected sustained mode continues with actual cadence and per-emission/config resource evidence until native stop; no synthetic repeated trigger. For typed channel use native continuation and actual terminal instead of per-bullet proof. Electrokinetic actual channel and .6 stop/finish; native root/jump and payment, no per-frame bullets.
- 2356 `native_single`: One intended native single emission, exact selected configuration and paired actual payment; no inferred extra shot from config array or ammo cost. Electrokinetic actual channel and .6 stop/finish; native root/jump and payment, no per-frame bullets.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_adaptive_primary_sufficient` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_adaptive_full_charge_high_value` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_adaptive_stronger_partial_charge` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
- 2357 `native_burst`: Primary one projectile, charged channel has native bounded root/jump and stop; not finite bullet burst.
- 2358 `charge_release`: Exact owned native charge action, actual legal measured release and typed dispatch/payment, no fake release on cancellation; native forced release distinct. Electrokinetic actual channel and .6 stop/finish; native root/jump and payment, no per-frame bullets.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_adaptive_primary_sufficient` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_adaptive_full_charge_high_value` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_adaptive_stronger_partial_charge` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
- 2359 `ads`: Staff RMB is native charge, not ADS; no ordinary inventory magazine or reload/empty-ammo contract. Native Peril and vent/resource field remain applicable.
- 2360 `mode_transition`: Native legal transition with real previous/new action and config; old owner retired, new owner not inherited incorrectly. Electrokinetic actual channel and .6 stop/finish; native root/jump and payment, no per-frame bullets.
- 2361 `special`: Exact native admitted special action (or utility toggle), actual matching effect/payment/terminal; no generic ordinary root substituted.
  - `test_native_ranged143.lua::forcestaff_p3_m1__responsive_special_hold_sweep` (registered=false): Exact held special light and heavy, native cancel and physical priority, independent of charge/vent.
- 2362 `resource_depletion`: Observe actual current native resource pool and depletion or safe reserve/peril limit, no extra trigger after native admission fails. Electrokinetic actual channel and .6 stop/finish; native root/jump and payment, no per-frame bullets.
- 2363 `reload`: Staff RMB is native charge, not ADS; no ordinary inventory magazine or reload/empty-ammo contract. Native Peril and vent/resource field remain applicable.
- 2364 `vent`: Native legal warp vent and cost/recovery, actual native termination, manual/defense unchanged. Electrokinetic actual channel and .6 stop/finish; native root/jump and payment, no per-frame bullets.
- 2365 `routing`: Correct current existing controller and native action family; one writer, no ordinary secondary owner for F/G item.
- 2366 `existing_owner`: No steal from current native physical or synthetic owner, exact action identity/generation and physical priority.
- 2367 `manual_lmb_priority`: Deliver physical LMB unchanged, no duplicated synthetic trigger/release; exact matching owned retirement/handoff.
- 2368 `hard_override`: Physical reload/interact/wield/defense/manual takeover; existing exact hold/charge cancellation preserved through actual native interruption, no false release.
  - `staff_override18.lua::forcestaff_p3_m1__specialized_adaptive_manual_override` (registered=true): Actual manual/equipment native handoff and valid current owner; do not substitute bare generation fixture.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_adaptive_native_generation` (registered=false): Exact old/new native generation and stale owner/marker/receipt retirement.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_native_rejection` (registered=false): Native action rejection, pending/committed distinction, no synthetic success or extra release.
- 2369 `target_switch`: Old/new target and current owner/generation; no stale target/charge/receipt or unintended shot at replacement.
- 2370 `side_rear`: Native camera/geometry ownership and side/rear safety, no wrong-target synthetic shot or rotation.
- 2371 `native_ray_lost`: Loss of valid current geometry/owner stops optional offense without unsafe native false hold or fabricated shot.
  - `staff_override18.lua::forcestaff_p3_m1__specialized_adaptive_manual_override` (registered=true): Actual manual/equipment native handoff and valid current owner; do not substitute bare generation fixture.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_adaptive_native_generation` (registered=false): Exact old/new native generation and stale owner/marker/receipt retirement.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_native_rejection` (registered=false): Native action rejection, pending/committed distinction, no synthetic success or extra release.
- 2372 `empty_ammo`: Staff RMB is native charge, not ADS; no ordinary inventory magazine or reload/empty-ammo contract. Native Peril and vent/resource field remain applicable.
- 2373 `native_generation`: Replacement handler/slot/template/world/action/target context retires stale owner and receipts; no old reference call.
  - `staff_override18.lua::forcestaff_p3_m1__specialized_adaptive_manual_override` (registered=true): Actual manual/equipment native handoff and valid current owner; do not substitute bare generation fixture.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_adaptive_native_generation` (registered=false): Exact old/new native generation and stale owner/marker/receipt retirement.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_native_rejection` (registered=false): Native action rejection, pending/committed distinction, no synthetic success or extra release.
- 2374 `terminal`: Exact native terminal, distinct emitted event, actual matched resource and retirement; no action-start or generic PASS settlement. Electrokinetic actual channel and .6 stop/finish; native root/jump and payment, no per-frame bullets.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_adaptive_primary_sufficient` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_adaptive_full_charge_high_value` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_adaptive_stronger_partial_charge` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
- 2375 `trigger_disable`: Disable stops new synthetic input and retires only exact old owner/hold after valid native cancellation/terminal; physical input unchanged.
  - `staff_override18.lua::forcestaff_p3_m1__specialized_adaptive_manual_override` (registered=true): Actual manual/equipment native handoff and valid current owner; do not substitute bare generation fixture.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_adaptive_native_generation` (registered=false): Exact old/new native generation and stale owner/marker/receipt retirement.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p3_m1__specialized_native_rejection` (registered=false): Native action rejection, pending/committed distinction, no synthetic success or extra release.

Historical fire: 24 positions in 12 exact keys. Original row ordinals and all reference fields are retained in INVENTORY_DELTA. Current case/ordinal evidence must be distinct; typed crosswalk where required.

- `forcestaff_p3_m1__specialized_adaptive_full_charge_high_value` / `action_shoot_charged` / index `UNKNOWN` / config `1` / `chain-lightning/auto` / special `false`: 2 distinct required occurrences; original CSV rows 1129, 2274.
  - Explicit semantic crosswalk: Retain exact historical index including UNKNOWN if recorded; one authentic matching current channel observation per required historical occurrence; never fabricate bullet/index or count one channel as multiple unrelated observations.
- `forcestaff_p3_m1__specialized_adaptive_primary_sufficient` / `rapid_left` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1138, 2284.
- `forcestaff_p3_m1__specialized_adaptive_stronger_partial_charge` / `action_shoot_charged` / index `UNKNOWN` / config `1` / `chain-lightning/auto` / special `false`: 2 distinct required occurrences; original CSV rows 1139, 2285.
  - Explicit semantic crosswalk: Retain exact historical index including UNKNOWN if recorded; one authentic matching current channel observation per required historical occurrence; never fabricate bullet/index or count one channel as multiple unrelated observations.
- `forcestaff_p3_m1__specialized_charged_lifecycle` / `action_shoot_charged` / index `UNKNOWN` / config `1` / `chain-lightning/auto` / special `false`: 2 distinct required occurrences; original CSV rows 923, 2063.
  - Explicit semantic crosswalk: Retain exact historical index including UNKNOWN if recorded; one authentic matching current channel observation per required historical occurrence; never fabricate bullet/index or count one channel as multiple unrelated observations.
- `forcestaff_p3_m1__specialized_charged_physical_click` / `action_shoot_charged` / index `UNKNOWN` / config `1` / `chain-lightning/auto` / special `false`: 2 distinct required occurrences; original CSV rows 1127, 2272.
  - Explicit semantic crosswalk: Retain exact historical index including UNKNOWN if recorded; one authentic matching current channel observation per required historical occurrence; never fabricate bullet/index or count one channel as multiple unrelated observations.
- `forcestaff_p3_m1__specialized_charged_physical_hold` / `action_shoot_charged` / index `UNKNOWN` / config `1` / `chain-lightning/auto` / special `false`: 2 distinct required occurrences; original CSV rows 1126, 2271.
  - Explicit semantic crosswalk: Retain exact historical index including UNKNOWN if recorded; one authentic matching current channel observation per required historical occurrence; never fabricate bullet/index or count one channel as multiple unrelated observations.
- `forcestaff_p3_m1__specialized_charged_physical_release` / `action_shoot_charged` / index `UNKNOWN` / config `1` / `chain-lightning/auto` / special `false`: 2 distinct required occurrences; original CSV rows 1128, 2273.
  - Explicit semantic crosswalk: Retain exact historical index including UNKNOWN if recorded; one authentic matching current channel observation per required historical occurrence; never fabricate bullet/index or count one channel as multiple unrelated observations.
- `forcestaff_p3_m1__specialized_initial_conflict` / `rapid_left` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1089, 2230.
- `forcestaff_p3_m1__specialized_manual_existing` / `rapid_left` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1092, 2233.
- `forcestaff_p3_m1__specialized_primary_hold_conflict` / `rapid_left` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1090, 2231.
- `forcestaff_p3_m1__specialized_primary_release_conflict` / `rapid_left` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1091, 2232.
- `forcestaff_p3_m1__specialized_root` / `rapid_left` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1088, 2229.

### 23. `forcestaff_p4_m1`

Original CSV record 95. Original `IMPLEMENTED_AWAITING_VALIDATION`; original units R02-STAFF, A02-FIRE, A05-MATRIX. Final `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_staffs/forcestaff_p4_m1.lua`. rapid_left 231-314; charge 315-403; charged projectile 404-467; special 468-947; vent 948+.

**Native firing and resources.** Primary native spawn_projectile; secondary charge then use_charge spawn_projectile, release delay .2. No chain_time on native charge transition; existing native_chain_time30 correctly defaults to 0. Charge duration 1.5-2, charge .1-.2/full .03-.05, release .05-.12, primary .025-.075. Native vent; no magazine.

**Generated/conditional semantics and root cause.** Voidstrike native effect is charge-dependent projectile impact, not known hit on charge release. Production tactical minimum .18 is not a universal native fraction; with valid native duration 1.5-2 attainable floor .09-.12. Existing candidate .35/.65/1 can omit legal earlier alternative. Do not change absent-chain-time default (already correct). Native projectile payment and server dispatch have different provenance. Primary force_staff_ball (306) and secondary force_staff_ball_heavy (455) are exact different projectile templates. Charge-dependent impact and flight/first-contact forecasting must use the latter only on current legal secondary; do not carry its profile over to primary. Existing native projectile forecast is retained.

**Existing correct production path.** Existing SmartStaffController.native_plan28, SmartStaffPolicy.plan_native28, actual native cost modifiers, committed charge, primary alternative and safe recovery; manual charge handoff is already present. Native vent/recovery and held special routes remain separate from normal firing. No ordinary ammo magazine or ADS (RMB charges). Native projectile damage forecast and legal release handling exist; preserve tactical and safety floor.

**Exact implementation delta.** Include attainable floor and current measured fraction in bounded comparison; retain high charge value and legal timing. Distinguish primary immediate, charge and charged spawn action even with common charge_template. Use typed actual projectile/payment observation; no synthetic hit. Extend existing held-special contact comparison.

**Units:** R01-NATIVE-RECEIPT, R02-STAFF, R01-CONTACT, C01-HOLD, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX.

**Future independent evidence.** Live configuration, exact action and resource settlement, independent native hit/effect evidence where applicable; no prior result transfers.

Native and production contract references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_charge_templates.lua:155-268` - Four distinct warp cost and charge ranges; actual buff-adjusted native duration and attack-specific cost are required..
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_spawn_projectile.lua:165-315,441-492+` - Native projectile dispatch and payment; native authoritative projectile/hit is distinct from a local action ACK..
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffController.lua` - native_plan28 1107-1315; manual_charge_handoff 1321-1361; tick 1423-2437; primary root acknowledgment 1467-1522; lower goal 2105; marker read 1038-1106.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffPolicy.lua` - can_finish_now 543-545; runtime_budget 602-672; resource_admission 690-709; native_chain_time30 760-771; plan_native28 772-877.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAoEValue.lua` - staff_secondary_geometry 98-126; profile 127-151.
- Shared ownership path and references in section 3 also apply, with the mark-specific controller/mode above. No second primary writer.

Exact matrix fields (original source row order; registered fixture does not establish exact assertion):

| CSV row | Field | Existing or proposed exact case | Source disposition |
|---:|---|---|---|
| 2376 | idle | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p4_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2377 | ready | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p4_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2378 | native_primary_start | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p4_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2379 | native_auto | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2380 | native_single | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p4_m1__specialized_adaptive_primary_sufficient` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2381 | native_burst | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2382 | charge_release | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p4_m1__specialized_charged_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2383 | ads | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2384 | mode_transition | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p4_m1__specialized_adaptive_mode_transition` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2385 | special | `test_native_ranged143.lua :: forcestaff_p4_m1__responsive_special_hold_sweep` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2386 | resource_depletion | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p4_m1__specialized_adaptive_resource_depletion` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2387 | reload | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2388 | vent | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p4_m1__specialized_vent_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2389 | routing | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p4_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2390 | existing_owner | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p4_m1__specialized_manual_existing` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2391 | manual_lmb_priority | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p4_m1__specialized_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2392 | hard_override | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p4_m1__specialized_adaptive_native_generation` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2393 | target_switch | `test_production143.lua :: native_matrix_ranged_forcestaff_p4_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2394 | side_rear | `test_production143.lua :: native_matrix_ranged_forcestaff_p4_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2395 | native_ray_lost | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p4_m1__specialized_adaptive_target_loss` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2396 | empty_ammo | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2397 | native_generation | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p4_m1__specialized_adaptive_native_generation` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2398 | terminal | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p4_m1__specialized_primary_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2399 | trigger_disable | `native_projection/specialized/test_native_ranged143.lua :: forcestaff_p4_m1__specialized_active_trigger_disable17` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |

Field-specific assertions and additional case registrations:
- 2376 `idle`: No pending synthetic request/owned active action while idle; manual input unchanged.
- 2377 `ready`: Current exact admitted native action, template, slot, selected configuration and valid resources; no synthetic admission on stale/blocked owner.
- 2378 `native_primary_start`: Matching native new start/used_input/context and owner, one intended trigger; ACK distinct from actual dispatch.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_primary_sufficient` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_full_charge_high_value` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_stronger_partial_charge` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_partial_low` (registered=true): Native low legal candidate versus full/primary, actual floor and safe resources. No universal fixed percentage.
- 2379 `native_auto`: Primary and charged release are native single projectile dispatch; no native sustained auto action.
- 2380 `native_single`: One intended native single emission, exact selected configuration and paired actual payment; no inferred extra shot from config array or ammo cost. Voidstrike native charge -> delayed projectile; actual current legal fraction and payment, no hit from start.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_primary_sufficient` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_full_charge_high_value` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_stronger_partial_charge` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_partial_low` (registered=true): Native low legal candidate versus full/primary, actual floor and safe resources. No universal fixed percentage.
- 2381 `native_burst`: No finite multi-shot burst native branch.
- 2382 `charge_release`: Exact owned native charge action, actual legal measured release and typed dispatch/payment, no fake release on cancellation; native forced release distinct. Voidstrike native charge -> delayed projectile; actual current legal fraction and payment, no hit from start.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_primary_sufficient` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_full_charge_high_value` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_stronger_partial_charge` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_partial_low` (registered=true): Native low legal candidate versus full/primary, actual floor and safe resources. No universal fixed percentage.
- 2383 `ads`: Staff RMB is native charge, not ADS; no ordinary inventory magazine or reload/empty-ammo contract. Native Peril and vent/resource field remain applicable.
- 2384 `mode_transition`: Native legal transition with real previous/new action and config; old owner retired, new owner not inherited incorrectly. Voidstrike native charge -> delayed projectile; actual current legal fraction and payment, no hit from start.
- 2385 `special`: Exact native admitted special action (or utility toggle), actual matching effect/payment/terminal; no generic ordinary root substituted.
  - `test_native_ranged143.lua::forcestaff_p4_m1__responsive_special_hold_sweep` (registered=false): Exact held special light and heavy, native cancel and physical priority, independent of charge/vent.
- 2386 `resource_depletion`: Observe actual current native resource pool and depletion or safe reserve/peril limit, no extra trigger after native admission fails. Voidstrike native charge -> delayed projectile; actual current legal fraction and payment, no hit from start.
- 2387 `reload`: Staff RMB is native charge, not ADS; no ordinary inventory magazine or reload/empty-ammo contract. Native Peril and vent/resource field remain applicable.
- 2388 `vent`: Native legal warp vent and cost/recovery, actual native termination, manual/defense unchanged. Voidstrike native charge -> delayed projectile; actual current legal fraction and payment, no hit from start.
- 2389 `routing`: Correct current existing controller and native action family; one writer, no ordinary secondary owner for F/G item.
- 2390 `existing_owner`: No steal from current native physical or synthetic owner, exact action identity/generation and physical priority.
- 2391 `manual_lmb_priority`: Deliver physical LMB unchanged, no duplicated synthetic trigger/release; exact matching owned retirement/handoff.
- 2392 `hard_override`: Physical reload/interact/wield/defense/manual takeover; existing exact hold/charge cancellation preserved through actual native interruption, no false release.
  - `staff_override18.lua::forcestaff_p4_m1__specialized_adaptive_manual_override` (registered=true): Actual manual/equipment native handoff and valid current owner; do not substitute bare generation fixture.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_native_generation` (registered=false): Exact old/new native generation and stale owner/marker/receipt retirement.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_native_rejection` (registered=false): Native action rejection, pending/committed distinction, no synthetic success or extra release.
- 2393 `target_switch`: Old/new target and current owner/generation; no stale target/charge/receipt or unintended shot at replacement.
- 2394 `side_rear`: Native camera/geometry ownership and side/rear safety, no wrong-target synthetic shot or rotation.
- 2395 `native_ray_lost`: Loss of valid current geometry/owner stops optional offense without unsafe native false hold or fabricated shot.
  - `staff_override18.lua::forcestaff_p4_m1__specialized_adaptive_manual_override` (registered=true): Actual manual/equipment native handoff and valid current owner; do not substitute bare generation fixture.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_native_generation` (registered=false): Exact old/new native generation and stale owner/marker/receipt retirement.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_native_rejection` (registered=false): Native action rejection, pending/committed distinction, no synthetic success or extra release.
- 2396 `empty_ammo`: Staff RMB is native charge, not ADS; no ordinary inventory magazine or reload/empty-ammo contract. Native Peril and vent/resource field remain applicable.
- 2397 `native_generation`: Replacement handler/slot/template/world/action/target context retires stale owner and receipts; no old reference call.
  - `staff_override18.lua::forcestaff_p4_m1__specialized_adaptive_manual_override` (registered=true): Actual manual/equipment native handoff and valid current owner; do not substitute bare generation fixture.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_native_generation` (registered=false): Exact old/new native generation and stale owner/marker/receipt retirement.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_native_rejection` (registered=false): Native action rejection, pending/committed distinction, no synthetic success or extra release.
- 2398 `terminal`: Exact native terminal, distinct emitted event, actual matched resource and retirement; no action-start or generic PASS settlement. Voidstrike native charge -> delayed projectile; actual current legal fraction and payment, no hit from start.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_primary_sufficient` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_full_charge_high_value` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_stronger_partial_charge` (registered=true): Typed primary/secondary, native legal fraction, exact cost, release and terminal; no action-start used as shot.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_partial_low` (registered=true): Native low legal candidate versus full/primary, actual floor and safe resources. No universal fixed percentage.
- 2399 `trigger_disable`: Disable stops new synthetic input and retires only exact old owner/hold after valid native cancellation/terminal; physical input unchanged.
  - `staff_override18.lua::forcestaff_p4_m1__specialized_adaptive_manual_override` (registered=true): Actual manual/equipment native handoff and valid current owner; do not substitute bare generation fixture.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_adaptive_native_generation` (registered=false): Exact old/new native generation and stale owner/marker/receipt retirement.
  - `native_projection/specialized/test_native_ranged143.lua::forcestaff_p4_m1__specialized_native_rejection` (registered=false): Native action rejection, pending/committed distinction, no synthetic success or extra release.

Historical fire: 26 positions in 13 exact keys. Original row ordinals and all reference fields are retained in INVENTORY_DELTA. Current case/ordinal evidence must be distinct; typed crosswalk where required.

- `forcestaff_p4_m1__specialized_adaptive_full_charge_high_value` / `action_shoot_charged` / index `1` / config `1` / `projectile/charged` / special `false`: 2 distinct required occurrences; original CSV rows 1133, 2278.
- `forcestaff_p4_m1__specialized_adaptive_partial_low` / `action_shoot_charged` / index `1` / config `1` / `projectile/charged` / special `false`: 2 distinct required occurrences; original CSV rows 1077, 2218.
- `forcestaff_p4_m1__specialized_adaptive_primary_sufficient` / `rapid_left` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1140, 2286.
- `forcestaff_p4_m1__specialized_adaptive_stronger_partial_charge` / `action_shoot_charged` / index `1` / config `1` / `projectile/charged` / special `false`: 2 distinct required occurrences; original CSV rows 1141, 2287.
- `forcestaff_p4_m1__specialized_charged_lifecycle` / `action_shoot_charged` / index `1` / config `1` / `projectile/charged` / special `false`: 2 distinct required occurrences; original CSV rows 924, 2064.
- `forcestaff_p4_m1__specialized_charged_physical_click` / `action_shoot_charged` / index `1` / config `1` / `projectile/charged` / special `false`: 2 distinct required occurrences; original CSV rows 1131, 2276.
- `forcestaff_p4_m1__specialized_charged_physical_hold` / `action_shoot_charged` / index `1` / config `1` / `projectile/charged` / special `false`: 2 distinct required occurrences; original CSV rows 1130, 2275.
- `forcestaff_p4_m1__specialized_charged_physical_release` / `action_shoot_charged` / index `1` / config `1` / `projectile/charged` / special `false`: 2 distinct required occurrences; original CSV rows 1132, 2277.
- `forcestaff_p4_m1__specialized_initial_conflict` / `rapid_left` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1094, 2235.
- `forcestaff_p4_m1__specialized_manual_existing` / `rapid_left` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1097, 2238.
- `forcestaff_p4_m1__specialized_primary_hold_conflict` / `rapid_left` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1095, 2236.
- `forcestaff_p4_m1__specialized_primary_release_conflict` / `rapid_left` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1096, 2237.
- `forcestaff_p4_m1__specialized_root` / `rapid_left` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1093, 2234.

### 24. `galvanic_rifle_p1_m1`

Original CSV record 96. Original `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`; original units R01-CONTACT, A02-FIRE, A05-MATRIX. Final `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/galvanic_rifle/galvanic_rifle_p1_m1.lua`. Inputs 115-181; hip 263-345; ADS 346-410; aim/unzoom 411-449; reload 450-511; flashlight 512-546; bash 547-640.

**Native firing and resources.** Native single hip/ADS uses galvanic_rifle_p1_m1 handling (fire_time 0, max_shots 1, no auto interval); action total .65/.655 with minimum_hold .25. Native one ammo. Special bash is a sweep (window .1667-.2333, range_mod 1.15, total 1.1); utility flashlight and contact share raw extra input in different legal contexts. Native reload and legal chain times; no charge or vent.

**Generated/conditional semantics and root cause.** Bash is a real damage/control profile, is_push does not imply zero damage. Native `galvanic_rifle_weapon_special_push` has attack distribution and armor-dependent modifiers. Resolve actual native hierarchy/conditions for flashlight versus bash, do not toggle flashlight when intending contact. Ordinary galvanic_rifle_p1_m1_bullet references actual galvanic_rifle_p1_m1 profile, dynamic sphere .02, static ray, range 100. Native damage falloff min 10-20/max 25-40, super armor attack near .2/far .1, attack power 540-750 before native modifiers; preserve exact weakspot and armor calculations, do not treat range 100 as no falloff. ADS spread/recoil actual template 713-714.

**Existing correct production path.** Current ordinary hip/ADS single, actual native profile, target and weakspot scoring, reload/physical arbitration. Existing defense sweep timing, shell-specific offensive comparison does not cover this.

**Exact implementation delta.** Extend R01-CONTACT using exact admitted bash and damage/control outcome; preserve utility toggle and manual ownership. R01-HITSCAN-GEOMETRY uses actual native radius for hip and zoom, R01-NATIVE-RECEIPT verifies one dispatch and debit, no fake burst.

**Units:** R01-NATIVE-RECEIPT, R01-HITSCAN-GEOMETRY, R01-CONTACT, C01-HOLD, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX.

**Future independent evidence.** Live configuration, exact action and resource settlement, independent native hit/effect evidence where applicable; no prior result transfers.

Native and production contract references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/galvanic_rifle/settings_templates/galvanic_rifle_damage_profile_templates.lua:197-241` - Native weapon special push attack distribution and armor scaling..
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/galvanic_rifle/settings_templates/galvanic_rifle_hitscan_templates.lua:1-end` - Native exact hitscan profile, including collision radius..
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua:291-344,345-401,686-722,1025-1031` - Native actual handling definitions for gas burst/stream, dual auto/single/spin, Electrokinetic and Galvanic; effective weapon stats modify applicable parameters..
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/galvanic_rifle/settings_templates/galvanic_rifle_damage_profile_templates.lua:48-131` - Ordinary galvanic profile sticky stagger, double cleave, near/far attack and impact; native current scaling required..
- Shared ownership path and references in section 3 also apply, with the mark-specific controller/mode above. No second primary writer.

Exact matrix fields (original source row order; registered fixture does not establish exact assertion):

| CSV row | Field | Existing or proposed exact case | Source disposition |
|---:|---|---|---|
| 2400 | idle | `test_native_ranged143.lua :: galvanic_rifle_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2401 | ready | `test_native_ranged143.lua :: galvanic_rifle_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2402 | native_primary_start | `test_native_ranged143.lua :: galvanic_rifle_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2403 | native_auto | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2404 | native_single | `test_native_ranged143.lua :: galvanic_rifle_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2405 | native_burst | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2406 | charge_release | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2407 | ads | `test_native_ranged143.lua :: galvanic_rifle_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2408 | mode_transition | `test_native_ranged143.lua :: galvanic_rifle_p1_m1__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2409 | special | `test_native_ranged143.lua :: galvanic_rifle_p1_m1__responsive_special_sweep` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2410 | resource_depletion | `test_native_ranged143.lua :: galvanic_rifle_p1_m1__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2411 | reload | `test_native_ranged143.lua :: galvanic_rifle_p1_m1__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2412 | vent | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2413 | routing | `test_native_ranged143.lua :: galvanic_rifle_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2414 | existing_owner | `test_native_ranged143.lua :: galvanic_rifle_p1_m1__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2415 | manual_lmb_priority | `test_native_ranged143.lua :: galvanic_rifle_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2416 | hard_override | `test_native_ranged143.lua :: galvanic_rifle_p1_m1__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2417 | target_switch | `test_production143.lua :: native_matrix_ranged_galvanic_rifle_p1_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2418 | side_rear | `test_production143.lua :: native_matrix_ranged_galvanic_rifle_p1_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2419 | native_ray_lost | `test_native_ranged143.lua :: galvanic_rifle_p1_m1__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2420 | empty_ammo | `test_native_ranged143.lua :: galvanic_rifle_p1_m1__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2421 | native_generation | `test_native_ranged143.lua :: galvanic_rifle_p1_m1__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2422 | terminal | `test_native_ranged143.lua :: galvanic_rifle_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2423 | trigger_disable | `test_native_ranged143.lua :: galvanic_rifle_p1_m1__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |

Field-specific assertions and additional case registrations:
- 2400 `idle`: No pending synthetic request/owned active action while idle; manual input unchanged.
- 2401 `ready`: Current exact admitted native action, template, slot, selected configuration and valid resources; no synthetic admission on stale/blocked owner.
- 2402 `native_primary_start`: Matching native new start/used_input/context and owner, one intended trigger; ACK distinct from actual dispatch.
- 2403 `native_auto`: Native ordinary current configurations are single or charge-to-single; no corresponding sustained automatic/finite burst native route. Exact current native graph and handling proof required.
- 2404 `native_single`: One intended native single emission, exact selected configuration and paired actual payment; no inferred extra shot from config array or ammo cost.
- 2405 `native_burst`: Native ordinary current configurations are single or charge-to-single; no corresponding sustained automatic/finite burst native route. Exact current native graph and handling proof required.
- 2406 `charge_release`: No ordinary native charge-to-fire route. Special windup, held push or brace is not a charged ordinary projectile. Exact current native graph proof required.
- 2407 `ads`: Native admitted alternate ADS/brace action and selected current fire configuration; generic hip root insufficient. Physical aim remains unchanged.
- 2408 `mode_transition`: Native legal transition with real previous/new action and config; old owner retired, new owner not inherited incorrectly.
- 2409 `special`: Exact native admitted special action (or utility toggle), actual matching effect/payment/terminal; no generic ordinary root substituted. Native bash versus flashlight utility; current legal branch and actual contact profile.
  - `test_native_ranged143.lua::galvanic_rifle_p1_m1__responsive_special_sweep` (registered=false): Distinguish native bash and flashlight legal branches, not name-only push.
- 2410 `resource_depletion`: Observe actual current native resource pool and depletion or safe reserve/peril limit, no extra trigger after native admission fails.
- 2411 `reload`: Actual native reload action and legal chain, before/after clip/reserve/current owner, no invented magazine increase.
- 2412 `vent`: Native weapon has no warp-quelling action; actual reload/charge/special distinct. Exact current native graph and inherited input proof required.
- 2413 `routing`: Correct current existing controller and native action family; one writer, no ordinary secondary owner for F/G item.
- 2414 `existing_owner`: No steal from current native physical or synthetic owner, exact action identity/generation and physical priority.
- 2415 `manual_lmb_priority`: Deliver physical LMB unchanged, no duplicated synthetic trigger/release; exact matching owned retirement/handoff.
- 2416 `hard_override`: Physical reload/interact/wield/defense/manual takeover; existing exact hold/charge cancellation preserved through actual native interruption, no false release.
- 2417 `target_switch`: Old/new target and current owner/generation; no stale target/charge/receipt or unintended shot at replacement.
- 2418 `side_rear`: Native camera/geometry ownership and side/rear safety, no wrong-target synthetic shot or rotation.
- 2419 `native_ray_lost`: Loss of valid current geometry/owner stops optional offense without unsafe native false hold or fabricated shot.
- 2420 `empty_ammo`: Current actual native usable ammo unavailable; no synthetic shot/reload bypass or inferred depletion from stale state.
- 2421 `native_generation`: Replacement handler/slot/template/world/action/target context retires stale owner and receipts; no old reference call.
- 2422 `terminal`: Exact native terminal, distinct emitted event, actual matched resource and retirement; no action-start or generic PASS settlement.
- 2423 `trigger_disable`: Disable stops new synthetic input and retires only exact old owner/hold after valid native cancellation/terminal; physical input unchanged.

Historical fire: 28 positions in 13 exact keys. Original row ordinals and all reference fields are retained in INVENTORY_DELTA. Current case/ordinal evidence must be distinct; typed crosswalk where required.

- `galvanic_rifle_p1_m1__responsive_active_pending_ray_lost` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 333, 1473.
- `galvanic_rifle_p1_m1__responsive_active_pending_trigger_disable` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 334, 1474.
- `galvanic_rifle_p1_m1__responsive_active_ray_lost` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 328, 1468.
- `galvanic_rifle_p1_m1__responsive_active_trigger_disable` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 329, 1469.
- `galvanic_rifle_p1_m1__responsive_ads_initial_conflict` / `action_shoot_zoomed` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 331, 1471.
- `galvanic_rifle_p1_m1__responsive_ads_root` / `action_shoot_zoomed` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 330, 1470.
- `galvanic_rifle_p1_m1__responsive_existing_owner` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 4 distinct required occurrences; original CSV rows 336, 337, 1476, 1477.
- `galvanic_rifle_p1_m1__responsive_hard_override` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 335, 1475.
- `galvanic_rifle_p1_m1__responsive_initial_conflict` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 327, 1467.
- `galvanic_rifle_p1_m1__responsive_mode_transition` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 979, 2119.
- `galvanic_rifle_p1_m1__responsive_mode_transition` / `action_shoot_zoomed` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 980, 2120.
- `galvanic_rifle_p1_m1__responsive_resource_depletion` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 332, 1472.
- `galvanic_rifle_p1_m1__responsive_root` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 326, 1466.

### 25. `ogryn_gauntlet_p1_m1`

Original CSV record 97. Original `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`; original units R01-CONTACT, A02-FIRE, A05-MATRIX. Final `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenadier_gauntlets/ogryn_gauntlet_p1_m1.lua`. Inputs 32-242; aim 274-312; ADS projectile 313-364; reload 365-424; hip melee windups 425-595 and six sweeps 596-1100; special start 1101-1148, execute 1149-1239.

**Native firing and resources.** Native ordinary projectile ADS only, one ammo, 1.25 self-chain. Hip LMB native melee. Extra pressed starts special; actual weapon_extra_hold true -> false auto-complete within 2.8, legal chain .5. Execute is melee_explosive, sweep .2-.3, delayed explosion .3, allowed empty. Native reload 365-424; native melee can remain available without ammo; not a reason to fabricate projectile or explosion.

**Generated/conditional semantics and root cause.** ActionMeleeExplosive._process_hit schedules explosion only on qualifying abort contact with ammo. _explode debits then performs native explosion; finish clears pending explosion on interruption. Empty or nonqualifying sweep may still be legal but cannot promise explosive effect. Current SmartAimingNativeInput.native_special_routes25 excludes melee_explosive and defense sweep/push timing excludes it. Existing special_lifecycle fixture proves conditional native behavior when later run, not proactive production selection. SmartMelee excludes secondary. Native actual ProjectileTemplates.ogryn_gauntlet_grenade (346) differs from ExplosionTemplates.special_gauntlet_grenade (1237); special contact profile special_grenadier_gauntlet_smiter (1235) is separate. Hip normal sweep family alternates tank/smiter actual native profiles. No automatic secondary melee route added; actual special contact and conditional native explosion can differ in armor/target effect.

**Existing correct production path.** Existing native ADS fire, manual hip melee, reload and existing defensive ownership. Existing ordinary projectile AoE proxy is already present; do not conflate with contact explosion.

**Exact implementation delta.** Extend R01-CONTACT in existing Core/Defense admitted special owner, distinct two-step Extra/hold release, no primary writer. Compare legal current ordinary ADS projectile vs reachable contact/conditional explosion, only when actual ammo and contact forecast support it. Record actual sweep, scheduled and executed explosion, debit, cancellation independently; preserve manual hip melee and all hard defense.

**Units:** R01-NATIVE-RECEIPT, R01-CONTACT, C01-HOLD, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX.

**Future independent evidence.** Live configuration, exact action and resource settlement, independent native hit/effect evidence where applicable; no prior result transfers.

Native and production contract references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_melee_explosive.lua:35-59,61-103` - Conditional qualifying contact, delayed explosion/payment, interruption clears schedule; legal empty sweep..
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot_projectile.lua:28-75` - Ordinary projectile dispatch independent of special contact..
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua` - secondary exclusion 393.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAoEValue.lua` - profile 147-148.
- Shared ownership path and references in section 3 also apply, with the mark-specific controller/mode above. No second primary writer.

Exact matrix fields (original source row order; registered fixture does not establish exact assertion):

| CSV row | Field | Existing or proposed exact case | Source disposition |
|---:|---|---|---|
| 2424 | idle | `test_native_ranged143.lua :: ogryn_gauntlet_p1_m1__responsive_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2425 | ready | `test_native_ranged143.lua :: ogryn_gauntlet_p1_m1__responsive_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2426 | native_primary_start | `test_native_ranged143.lua :: ogryn_gauntlet_p1_m1__responsive_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2427 | native_auto | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2428 | native_single | `test_native_ranged143.lua :: ogryn_gauntlet_p1_m1__responsive_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2429 | native_burst | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2430 | charge_release | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2431 | ads | `test_native_ranged143.lua :: ogryn_gauntlet_p1_m1__responsive_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2432 | mode_transition | `test_native_ranged143.lua :: ogryn_gauntlet_p1_m1__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2433 | special | `test_native_ranged143.lua :: ogryn_gauntlet_p1_m1__responsive_special_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2434 | resource_depletion | `test_native_ranged143.lua :: ogryn_gauntlet_p1_m1__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2435 | reload | `test_native_ranged143.lua :: ogryn_gauntlet_p1_m1__responsive_reload_lifecycle` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2436 | vent | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2437 | routing | `test_native_ranged143.lua :: ogryn_gauntlet_p1_m1__responsive_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2438 | existing_owner | `test_native_ranged143.lua :: ogryn_gauntlet_p1_m1__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2439 | manual_lmb_priority | `test_native_ranged143.lua :: ogryn_gauntlet_p1_m1__responsive_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2440 | hard_override | `test_native_ranged143.lua :: ogryn_gauntlet_p1_m1__responsive_hard_override` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2441 | target_switch | `test_production143.lua :: native_matrix_ranged_ogryn_gauntlet_p1_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2442 | side_rear | `test_production143.lua :: native_matrix_ranged_ogryn_gauntlet_p1_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2443 | native_ray_lost | `test_native_ranged143.lua :: ogryn_gauntlet_p1_m1__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2444 | empty_ammo | `test_native_ranged143.lua :: ogryn_gauntlet_p1_m1__responsive_empty_ammo` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2445 | native_generation | `test_native_ranged143.lua :: ogryn_gauntlet_p1_m1__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2446 | terminal | `test_native_ranged143.lua :: ogryn_gauntlet_p1_m1__responsive_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2447 | trigger_disable | `test_native_ranged143.lua :: ogryn_gauntlet_p1_m1__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |

Field-specific assertions and additional case registrations:
- 2424 `idle`: No pending synthetic request/owned active action while idle; manual input unchanged.
- 2425 `ready`: Current exact admitted native action, template, slot, selected configuration and valid resources; no synthetic admission on stale/blocked owner.
- 2426 `native_primary_start`: Matching native new start/used_input/context and owner, one intended trigger; ACK distinct from actual dispatch.
- 2427 `native_auto`: Ordinary native ADS projectile single; hip contact and conditional special explosion not sustained automatic fire.
- 2428 `native_single`: One intended native single emission, exact selected configuration and paired actual payment; no inferred extra shot from config array or ammo cost.
- 2429 `native_burst`: No finite native burst; delayed special explosion is not a second ordinary projectile shot.
- 2430 `charge_release`: No ordinary native charge-to-fire route. Special windup, held push or brace is not a charged ordinary projectile. Exact current native graph proof required.
- 2431 `ads`: Native admitted alternate ADS/brace action and selected current fire configuration; generic hip root insufficient. Physical aim remains unchanged.
  - `test_native_ranged143.lua::ogryn_gauntlet_p1_m1__responsive_initial_conflict` (registered=true): Require actual native ADS and matching current projectile, not merely generic native root.
- 2432 `mode_transition`: Native legal transition with real previous/new action and config; old owner retired, new owner not inherited incorrectly.
- 2433 `special`: Exact native admitted special action (or utility toggle), actual matching effect/payment/terminal; no generic ordinary root substituted. Gauntlet qualifying sweep and conditional explosion/actual debit distinct; empty sweep is not explosive proof.
  - `test_native_ranged143.lua::ogryn_gauntlet_p1_m1__responsive_special_lifecycle` (registered=true): Exact Extra hold-release, qualifying/nonqualifying and empty sweep, pending delayed explosion canceled vs actual explosion and debit.
- 2434 `resource_depletion`: Observe actual current native resource pool and depletion or safe reserve/peril limit, no extra trigger after native admission fails. Gauntlet qualifying sweep and conditional explosion/actual debit distinct; empty sweep is not explosive proof.
  - `test_native_ranged143.lua::ogryn_gauntlet_p1_m1__responsive_special_lifecycle` (registered=true): Exact Extra hold-release, qualifying/nonqualifying and empty sweep, pending delayed explosion canceled vs actual explosion and debit.
- 2435 `reload`: Actual native reload action and legal chain, before/after clip/reserve/current owner, no invented magazine increase.
- 2436 `vent`: Native weapon has no warp-quelling action; actual reload/charge/special distinct. Exact current native graph and inherited input proof required.
- 2437 `routing`: Correct current existing controller and native action family; one writer, no ordinary secondary owner for F/G item.
- 2438 `existing_owner`: No steal from current native physical or synthetic owner, exact action identity/generation and physical priority.
- 2439 `manual_lmb_priority`: Deliver physical LMB unchanged, no duplicated synthetic trigger/release; exact matching owned retirement/handoff.
- 2440 `hard_override`: Physical reload/interact/wield/defense/manual takeover; existing exact hold/charge cancellation preserved through actual native interruption, no false release.
  - `test_native_ranged143.lua::ogryn_gauntlet_p1_m1__responsive_special_lifecycle` (registered=true): Exact Extra hold-release, qualifying/nonqualifying and empty sweep, pending delayed explosion canceled vs actual explosion and debit.
- 2441 `target_switch`: Old/new target and current owner/generation; no stale target/charge/receipt or unintended shot at replacement.
- 2442 `side_rear`: Native camera/geometry ownership and side/rear safety, no wrong-target synthetic shot or rotation.
- 2443 `native_ray_lost`: Loss of valid current geometry/owner stops optional offense without unsafe native false hold or fabricated shot.
- 2444 `empty_ammo`: Current actual native usable ammo unavailable; no synthetic shot/reload bypass or inferred depletion from stale state. Gauntlet qualifying sweep and conditional explosion/actual debit distinct; empty sweep is not explosive proof.
  - `test_native_ranged143.lua::ogryn_gauntlet_p1_m1__responsive_special_lifecycle` (registered=true): Exact Extra hold-release, qualifying/nonqualifying and empty sweep, pending delayed explosion canceled vs actual explosion and debit.
- 2445 `native_generation`: Replacement handler/slot/template/world/action/target context retires stale owner and receipts; no old reference call.
- 2446 `terminal`: Exact native terminal, distinct emitted event, actual matched resource and retirement; no action-start or generic PASS settlement. Gauntlet qualifying sweep and conditional explosion/actual debit distinct; empty sweep is not explosive proof.
  - `test_native_ranged143.lua::ogryn_gauntlet_p1_m1__responsive_special_lifecycle` (registered=true): Exact Extra hold-release, qualifying/nonqualifying and empty sweep, pending delayed explosion canceled vs actual explosion and debit.
- 2447 `trigger_disable`: Disable stops new synthetic input and retires only exact old owner/hold after valid native cancellation/terminal; physical input unchanged.

Historical fire: 16 positions in 7 exact keys. Original row ordinals and all reference fields are retained in INVENTORY_DELTA. Current case/ordinal evidence must be distinct; typed crosswalk where required.

- `ogryn_gauntlet_p1_m1__responsive_active_pending_ray_lost` / `action_shoot_zoomed` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1009, 2149.
- `ogryn_gauntlet_p1_m1__responsive_active_pending_trigger_disable` / `action_shoot_zoomed` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 1010, 2150.
- `ogryn_gauntlet_p1_m1__responsive_active_ray_lost` / `action_shoot_zoomed` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 340, 1480.
- `ogryn_gauntlet_p1_m1__responsive_active_trigger_disable` / `action_shoot_zoomed` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 341, 1481.
- `ogryn_gauntlet_p1_m1__responsive_existing_owner` / `action_shoot_zoomed` / index `1` / config `1` / `projectile/single` / special `false`: 4 distinct required occurrences; original CSV rows 913, 914, 2053, 2054.
- `ogryn_gauntlet_p1_m1__responsive_initial_conflict` / `action_shoot_zoomed` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 339, 1479.
- `ogryn_gauntlet_p1_m1__responsive_root` / `action_shoot_zoomed` / index `1` / config `1` / `projectile/single` / special `false`: 2 distinct required occurrences; original CSV rows 338, 1478.

### 26. `lasgun_p1_m1`

Original CSV record 98. Original `IMPLEMENTED_AWAITING_VALIDATION`; original units A02-FIRE, A05-MATRIX. Final `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/lasgun_p1_m1.lua`. Inputs 35-176 (M1; local M2/M3 input blocks precede action table); hip 205-279; ADS 280-350; aim/unzoom 351-386; reload 387-448; flashlight 449-484.

**Native firing and resources.** Both modes immediate single; native total time hip/ADS .5/.4; nominal ammo 3 per native single shot; native current stats and self-chain govern cadence. Distinct per-mark hitscan/damage profile. Native reload total 3 and own chain; actual reserve/clip.

**Generated/conditional semantics and root cause.** Native utility flashlight toggle, not contact or charged attack. Native one concluded shot can consume multiple ammo units; ActionShoot stats and actual resource are not identical cardinalities. Existing Veteran primary_offer refuses non-one-ammo even when exact single configuration is available; settle_shot assumes spent==rounds. Native same-configuration single route allows separate counted attack and actual debit if exact current receipts agree. Mark-specific beam collision and effective armor/weakspot data must be used. Exact native lasgun_p1_m1_beam, range 100, static ray/dynamic sphere .03, profile lasgun_p1_m1_killshot inherits default_lasgun_killshot (165-222) with overrides 302-336. Attack power 150-300, impact 4-10, resistant near/far .75/.8 (native coefficients, not observed health damage), inherited headshot/finesse and range 7/15; actual spread default_lasgun_killshot. Preserve exact current native mark profile; no need to change existing legal single-shot cadence.

**Existing correct production path.** Existing ordinary single hip/ADS and native profile, manual LMB priority, correct reload/transition; no reason for new cadence controller or special offensive toggle.

**Exact implementation delta.** Extend R01-NATIVE-RECEIPT for native one emission vs modified actual debit; R01-HITSCAN-GEOMETRY exact per-mark collision profile; N02-ACCURACY only explicit opt-in exact native single, preserve whole mission/native stat, zero ammo/success and worst-case margin, no second trigger before settlement. Do not automatically admit no-ammo crit or unknown payment configuration.

**Units:** R01-NATIVE-RECEIPT, R01-HITSCAN-GEOMETRY, N02-ACCURACY, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX.

**Future independent evidence.** Live configuration, exact action and resource settlement, independent native hit/effect evidence where applicable; no prior result transfers.

Native and production contract references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/settings_templates/lasgun_hitscan_templates.lua:17-79` - Per-mark native beam hit geometry and profiles..
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:302-324,4412-4433` - Native ranged shot/stat accounting and whole-mission Make Every Shot Count contract..
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/settings_templates/lasgun_damage_profile_templates.lua:165-301,302-336,337-378,379-436,437-474,475+` - P1 inherited killshot and P2 charged parent with per-mark native overrides; not a single generic damage profile..
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/veteran_accuracy_finish.lua` - projection 150-161; settle_shot 282-313; API.primary_offer 324-371.
- Shared ownership path and references in section 3 also apply, with the mark-specific controller/mode above. No second primary writer.

Exact matrix fields (original source row order; registered fixture does not establish exact assertion):

| CSV row | Field | Existing or proposed exact case | Source disposition |
|---:|---|---|---|
| 2448 | idle | `test_native_ranged143.lua :: lasgun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2449 | ready | `test_native_ranged143.lua :: lasgun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2450 | native_primary_start | `test_native_ranged143.lua :: lasgun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2451 | native_auto | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2452 | native_single | `test_native_ranged143.lua :: lasgun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2453 | native_burst | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2454 | charge_release | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2455 | ads | `test_native_ranged143.lua :: lasgun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2456 | mode_transition | `test_native_ranged143.lua :: lasgun_p1_m1__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2457 | special | `test_native_ranged143.lua :: lasgun_p1_m1__responsive_special_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2458 | resource_depletion | `test_native_ranged143.lua :: lasgun_p1_m1__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2459 | reload | `test_native_ranged143.lua :: lasgun_p1_m1__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2460 | vent | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2461 | routing | `test_native_ranged143.lua :: lasgun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2462 | existing_owner | `test_native_ranged143.lua :: lasgun_p1_m1__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2463 | manual_lmb_priority | `test_native_ranged143.lua :: lasgun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2464 | hard_override | `test_native_ranged143.lua :: lasgun_p1_m1__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2465 | target_switch | `test_production143.lua :: native_matrix_ranged_lasgun_p1_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2466 | side_rear | `test_production143.lua :: native_matrix_ranged_lasgun_p1_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2467 | native_ray_lost | `test_native_ranged143.lua :: lasgun_p1_m1__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2468 | empty_ammo | `test_native_ranged143.lua :: lasgun_p1_m1__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2469 | native_generation | `test_native_ranged143.lua :: lasgun_p1_m1__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2470 | terminal | `test_native_ranged143.lua :: lasgun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2471 | trigger_disable | `test_native_ranged143.lua :: lasgun_p1_m1__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |

Field-specific assertions and additional case registrations:
- 2448 `idle`: No pending synthetic request/owned active action while idle; manual input unchanged.
- 2449 `ready`: Current exact admitted native action, template, slot, selected configuration and valid resources; no synthetic admission on stale/blocked owner.
- 2450 `native_primary_start`: Matching native new start/used_input/context and owner, one intended trigger; ACK distinct from actual dispatch.
- 2451 `native_auto`: Native ordinary current configurations are single or charge-to-single; no corresponding sustained automatic/finite burst native route. Exact current native graph and handling proof required.
- 2452 `native_single`: One intended native single emission, exact selected configuration and paired actual payment; no inferred extra shot from config array or ammo cost.
  - `test_native_ranged143.lua::lasgun_p1_m1__responsive_root` (registered=true): One emission with actual native 2/3 nominal-ammo mark cost and any supported modifier, clip delta separate from stats.
- 2453 `native_burst`: Native ordinary current configurations are single or charge-to-single; no corresponding sustained automatic/finite burst native route. Exact current native graph and handling proof required.
- 2454 `charge_release`: No ordinary native charge-to-fire route. Special windup, held push or brace is not a charged ordinary projectile. Exact current native graph proof required.
- 2455 `ads`: Native admitted alternate ADS/brace action and selected current fire configuration; generic hip root insufficient. Physical aim remains unchanged.
- 2456 `mode_transition`: Native legal transition with real previous/new action and config; old owner retired, new owner not inherited incorrectly.
- 2457 `special`: Exact native admitted special action (or utility toggle), actual matching effect/payment/terminal; no generic ordinary root substituted. Utility flashlight toggle only; do not invent offensive special.
- 2458 `resource_depletion`: Observe actual current native resource pool and depletion or safe reserve/peril limit, no extra trigger after native admission fails.
  - `test_native_ranged143.lua::lasgun_p1_m1__responsive_root` (registered=true): One emission with actual native 2/3 nominal-ammo mark cost and any supported modifier, clip delta separate from stats.
- 2459 `reload`: Actual native reload action and legal chain, before/after clip/reserve/current owner, no invented magazine increase.
  - `test_native_ranged143.lua::lasgun_p1_m1__responsive_root` (registered=true): One emission with actual native 2/3 nominal-ammo mark cost and any supported modifier, clip delta separate from stats.
- 2460 `vent`: Native weapon has no warp-quelling action; actual reload/charge/special distinct. Exact current native graph and inherited input proof required.
- 2461 `routing`: Correct current existing controller and native action family; one writer, no ordinary secondary owner for F/G item.
- 2462 `existing_owner`: No steal from current native physical or synthetic owner, exact action identity/generation and physical priority.
- 2463 `manual_lmb_priority`: Deliver physical LMB unchanged, no duplicated synthetic trigger/release; exact matching owned retirement/handoff.
- 2464 `hard_override`: Physical reload/interact/wield/defense/manual takeover; existing exact hold/charge cancellation preserved through actual native interruption, no false release.
- 2465 `target_switch`: Old/new target and current owner/generation; no stale target/charge/receipt or unintended shot at replacement.
- 2466 `side_rear`: Native camera/geometry ownership and side/rear safety, no wrong-target synthetic shot or rotation.
- 2467 `native_ray_lost`: Loss of valid current geometry/owner stops optional offense without unsafe native false hold or fabricated shot.
- 2468 `empty_ammo`: Current actual native usable ammo unavailable; no synthetic shot/reload bypass or inferred depletion from stale state.
- 2469 `native_generation`: Replacement handler/slot/template/world/action/target context retires stale owner and receipts; no old reference call.
- 2470 `terminal`: Exact native terminal, distinct emitted event, actual matched resource and retirement; no action-start or generic PASS settlement.
  - `test_native_ranged143.lua::lasgun_p1_m1__responsive_root` (registered=true): One emission with actual native 2/3 nominal-ammo mark cost and any supported modifier, clip delta separate from stats.
- 2471 `trigger_disable`: Disable stops new synthetic input and retires only exact old owner/hold after valid native cancellation/terminal; physical input unchanged.

Historical fire: 28 positions in 13 exact keys. Original row ordinals and all reference fields are retained in INVENTORY_DELTA. Current case/ordinal evidence must be distinct; typed crosswalk where required.

- `lasgun_p1_m1__responsive_active_pending_ray_lost` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 349, 1489.
- `lasgun_p1_m1__responsive_active_pending_trigger_disable` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 350, 1490.
- `lasgun_p1_m1__responsive_active_ray_lost` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 344, 1484.
- `lasgun_p1_m1__responsive_active_trigger_disable` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 345, 1485.
- `lasgun_p1_m1__responsive_ads_initial_conflict` / `action_shoot_zoomed` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 347, 1487.
- `lasgun_p1_m1__responsive_ads_root` / `action_shoot_zoomed` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 346, 1486.
- `lasgun_p1_m1__responsive_existing_owner` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 4 distinct required occurrences; original CSV rows 352, 353, 1492, 1493.
- `lasgun_p1_m1__responsive_hard_override` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 351, 1491.
- `lasgun_p1_m1__responsive_initial_conflict` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 343, 1483.
- `lasgun_p1_m1__responsive_mode_transition` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 981, 2121.
- `lasgun_p1_m1__responsive_mode_transition` / `action_shoot_zoomed` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 982, 2122.
- `lasgun_p1_m1__responsive_resource_depletion` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 348, 1488.
- `lasgun_p1_m1__responsive_root` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 342, 1482.

### 27. `lasgun_p1_m2`

Original CSV record 99. Original `IMPLEMENTED_AWAITING_VALIDATION`; original units A02-FIRE, A05-MATRIX. Final `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/lasgun_p1_m2.lua`. Inputs 35-176 (M1; local M2/M3 input blocks precede action table); hip 202-276; ADS 277-347; aim/unzoom 348-383; reload 384-445; flashlight 446-481.

**Native firing and resources.** Both modes immediate single; native total time hip/ADS .5/.5; nominal ammo 2 per native single shot; native current stats and self-chain govern cadence. Distinct per-mark hitscan/damage profile. Native reload total 3.4 and own chain; actual reserve/clip.

**Generated/conditional semantics and root cause.** Native utility flashlight toggle, not contact or charged attack. Native one concluded shot can consume multiple ammo units; ActionShoot stats and actual resource are not identical cardinalities. Existing Veteran primary_offer refuses non-one-ammo even when exact single configuration is available; settle_shot assumes spent==rounds. Native same-configuration single route allows separate counted attack and actual debit if exact current receipts agree. Mark-specific beam collision and effective armor/weakspot data must be used. Exact native lasgun_p1_m2_lasgun_beam, range 100, static ray/dynamic sphere .03, profile lasgun_p1_m2_killshot inherits default_lasgun_killshot (165-222) with overrides 337-378. Attack power 100-200, impact 3-6, resistant near/far .75/.8 (native coefficients, not observed health damage), inherited headshot/finesse and range 7/15; actual spread default_lasgun_killshot. Preserve exact current native mark profile; no need to change existing legal single-shot cadence.

**Existing correct production path.** Existing ordinary single hip/ADS and native profile, manual LMB priority, correct reload/transition; no reason for new cadence controller or special offensive toggle.

**Exact implementation delta.** Extend R01-NATIVE-RECEIPT for native one emission vs modified actual debit; R01-HITSCAN-GEOMETRY exact per-mark collision profile; N02-ACCURACY only explicit opt-in exact native single, preserve whole mission/native stat, zero ammo/success and worst-case margin, no second trigger before settlement. Do not automatically admit no-ammo crit or unknown payment configuration.

**Units:** R01-NATIVE-RECEIPT, R01-HITSCAN-GEOMETRY, N02-ACCURACY, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX.

**Future independent evidence.** Live configuration, exact action and resource settlement, independent native hit/effect evidence where applicable; no prior result transfers.

Native and production contract references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/settings_templates/lasgun_hitscan_templates.lua:17-79` - Per-mark native beam hit geometry and profiles..
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:302-324,4412-4433` - Native ranged shot/stat accounting and whole-mission Make Every Shot Count contract..
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/settings_templates/lasgun_damage_profile_templates.lua:165-301,302-336,337-378,379-436,437-474,475+` - P1 inherited killshot and P2 charged parent with per-mark native overrides; not a single generic damage profile..
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/veteran_accuracy_finish.lua` - projection 150-161; settle_shot 282-313; API.primary_offer 324-371.
- Shared ownership path and references in section 3 also apply, with the mark-specific controller/mode above. No second primary writer.

Exact matrix fields (original source row order; registered fixture does not establish exact assertion):

| CSV row | Field | Existing or proposed exact case | Source disposition |
|---:|---|---|---|
| 2472 | idle | `test_native_ranged143.lua :: lasgun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2473 | ready | `test_native_ranged143.lua :: lasgun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2474 | native_primary_start | `test_native_ranged143.lua :: lasgun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2475 | native_auto | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2476 | native_single | `test_native_ranged143.lua :: lasgun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2477 | native_burst | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2478 | charge_release | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2479 | ads | `test_native_ranged143.lua :: lasgun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2480 | mode_transition | `test_native_ranged143.lua :: lasgun_p1_m2__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2481 | special | `test_native_ranged143.lua :: lasgun_p1_m2__responsive_special_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2482 | resource_depletion | `test_native_ranged143.lua :: lasgun_p1_m2__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2483 | reload | `test_native_ranged143.lua :: lasgun_p1_m2__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2484 | vent | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2485 | routing | `test_native_ranged143.lua :: lasgun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2486 | existing_owner | `test_native_ranged143.lua :: lasgun_p1_m2__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2487 | manual_lmb_priority | `test_native_ranged143.lua :: lasgun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2488 | hard_override | `test_native_ranged143.lua :: lasgun_p1_m2__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2489 | target_switch | `test_production143.lua :: native_matrix_ranged_lasgun_p1_m2_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2490 | side_rear | `test_production143.lua :: native_matrix_ranged_lasgun_p1_m2_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2491 | native_ray_lost | `test_native_ranged143.lua :: lasgun_p1_m2__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2492 | empty_ammo | `test_native_ranged143.lua :: lasgun_p1_m2__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2493 | native_generation | `test_native_ranged143.lua :: lasgun_p1_m2__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2494 | terminal | `test_native_ranged143.lua :: lasgun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2495 | trigger_disable | `test_native_ranged143.lua :: lasgun_p1_m2__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |

Field-specific assertions and additional case registrations:
- 2472 `idle`: No pending synthetic request/owned active action while idle; manual input unchanged.
- 2473 `ready`: Current exact admitted native action, template, slot, selected configuration and valid resources; no synthetic admission on stale/blocked owner.
- 2474 `native_primary_start`: Matching native new start/used_input/context and owner, one intended trigger; ACK distinct from actual dispatch.
- 2475 `native_auto`: Native ordinary current configurations are single or charge-to-single; no corresponding sustained automatic/finite burst native route. Exact current native graph and handling proof required.
- 2476 `native_single`: One intended native single emission, exact selected configuration and paired actual payment; no inferred extra shot from config array or ammo cost.
  - `test_native_ranged143.lua::lasgun_p1_m2__responsive_root` (registered=true): One emission with actual native 2/3 nominal-ammo mark cost and any supported modifier, clip delta separate from stats.
- 2477 `native_burst`: Native ordinary current configurations are single or charge-to-single; no corresponding sustained automatic/finite burst native route. Exact current native graph and handling proof required.
- 2478 `charge_release`: No ordinary native charge-to-fire route. Special windup, held push or brace is not a charged ordinary projectile. Exact current native graph proof required.
- 2479 `ads`: Native admitted alternate ADS/brace action and selected current fire configuration; generic hip root insufficient. Physical aim remains unchanged.
- 2480 `mode_transition`: Native legal transition with real previous/new action and config; old owner retired, new owner not inherited incorrectly.
- 2481 `special`: Exact native admitted special action (or utility toggle), actual matching effect/payment/terminal; no generic ordinary root substituted. Utility flashlight toggle only; do not invent offensive special.
- 2482 `resource_depletion`: Observe actual current native resource pool and depletion or safe reserve/peril limit, no extra trigger after native admission fails.
  - `test_native_ranged143.lua::lasgun_p1_m2__responsive_root` (registered=true): One emission with actual native 2/3 nominal-ammo mark cost and any supported modifier, clip delta separate from stats.
- 2483 `reload`: Actual native reload action and legal chain, before/after clip/reserve/current owner, no invented magazine increase.
  - `test_native_ranged143.lua::lasgun_p1_m2__responsive_root` (registered=true): One emission with actual native 2/3 nominal-ammo mark cost and any supported modifier, clip delta separate from stats.
- 2484 `vent`: Native weapon has no warp-quelling action; actual reload/charge/special distinct. Exact current native graph and inherited input proof required.
- 2485 `routing`: Correct current existing controller and native action family; one writer, no ordinary secondary owner for F/G item.
- 2486 `existing_owner`: No steal from current native physical or synthetic owner, exact action identity/generation and physical priority.
- 2487 `manual_lmb_priority`: Deliver physical LMB unchanged, no duplicated synthetic trigger/release; exact matching owned retirement/handoff.
- 2488 `hard_override`: Physical reload/interact/wield/defense/manual takeover; existing exact hold/charge cancellation preserved through actual native interruption, no false release.
- 2489 `target_switch`: Old/new target and current owner/generation; no stale target/charge/receipt or unintended shot at replacement.
- 2490 `side_rear`: Native camera/geometry ownership and side/rear safety, no wrong-target synthetic shot or rotation.
- 2491 `native_ray_lost`: Loss of valid current geometry/owner stops optional offense without unsafe native false hold or fabricated shot.
- 2492 `empty_ammo`: Current actual native usable ammo unavailable; no synthetic shot/reload bypass or inferred depletion from stale state.
- 2493 `native_generation`: Replacement handler/slot/template/world/action/target context retires stale owner and receipts; no old reference call.
- 2494 `terminal`: Exact native terminal, distinct emitted event, actual matched resource and retirement; no action-start or generic PASS settlement.
  - `test_native_ranged143.lua::lasgun_p1_m2__responsive_root` (registered=true): One emission with actual native 2/3 nominal-ammo mark cost and any supported modifier, clip delta separate from stats.
- 2495 `trigger_disable`: Disable stops new synthetic input and retires only exact old owner/hold after valid native cancellation/terminal; physical input unchanged.

Historical fire: 28 positions in 13 exact keys. Original row ordinals and all reference fields are retained in INVENTORY_DELTA. Current case/ordinal evidence must be distinct; typed crosswalk where required.

- `lasgun_p1_m2__responsive_active_pending_ray_lost` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 361, 1501.
- `lasgun_p1_m2__responsive_active_pending_trigger_disable` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 362, 1502.
- `lasgun_p1_m2__responsive_active_ray_lost` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 356, 1496.
- `lasgun_p1_m2__responsive_active_trigger_disable` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 357, 1497.
- `lasgun_p1_m2__responsive_ads_initial_conflict` / `action_shoot_zoomed` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 359, 1499.
- `lasgun_p1_m2__responsive_ads_root` / `action_shoot_zoomed` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 358, 1498.
- `lasgun_p1_m2__responsive_existing_owner` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 4 distinct required occurrences; original CSV rows 364, 365, 1504, 1505.
- `lasgun_p1_m2__responsive_hard_override` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 363, 1503.
- `lasgun_p1_m2__responsive_initial_conflict` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 355, 1495.
- `lasgun_p1_m2__responsive_mode_transition` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 983, 2123.
- `lasgun_p1_m2__responsive_mode_transition` / `action_shoot_zoomed` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 984, 2124.
- `lasgun_p1_m2__responsive_resource_depletion` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 360, 1500.
- `lasgun_p1_m2__responsive_root` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 354, 1494.

### 28. `lasgun_p1_m3`

Original CSV record 100. Original `IMPLEMENTED_AWAITING_VALIDATION`; original units A02-FIRE, A05-MATRIX. Final `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/lasgun_p1_m3.lua`. Inputs 35-176 (M1; local M2/M3 input blocks precede action table); hip 202-277; ADS 278-348; aim/unzoom 349-384; reload 385-446; flashlight 447-482.

**Native firing and resources.** Both modes immediate single; native total time hip/ADS .7/.7; nominal ammo 3 per native single shot; native current stats and self-chain govern cadence. Distinct per-mark hitscan/damage profile. Native reload total 3 and own chain; actual reserve/clip.

**Generated/conditional semantics and root cause.** Native utility flashlight toggle, not contact or charged attack. Native one concluded shot can consume multiple ammo units; ActionShoot stats and actual resource are not identical cardinalities. Existing Veteran primary_offer refuses non-one-ammo even when exact single configuration is available; settle_shot assumes spent==rounds. Native same-configuration single route allows separate counted attack and actual debit if exact current receipts agree. Mark-specific beam collision and effective armor/weakspot data must be used. Exact native lasgun_p1_m3_lasgun_beam, range 100, static ray/dynamic sphere .03, profile lasgun_p1_m3_killshot inherits default_lasgun_killshot (165-222) with overrides 379-436. Attack power 175-350, impact 6-14, resistant near/far .8/1 (native coefficients, not observed health damage), inherited headshot/finesse and range 7/15; actual spread lasgun_heavy_killshot. M3 additionally overrides finesse multiplier 1.704-3.096 and suppression 2.5-5, so it must not reuse M1/M2 evaluated damage.

**Existing correct production path.** Existing ordinary single hip/ADS and native profile, manual LMB priority, correct reload/transition; no reason for new cadence controller or special offensive toggle.

**Exact implementation delta.** Extend R01-NATIVE-RECEIPT for native one emission vs modified actual debit; R01-HITSCAN-GEOMETRY exact per-mark collision profile; N02-ACCURACY only explicit opt-in exact native single, preserve whole mission/native stat, zero ammo/success and worst-case margin, no second trigger before settlement. Do not automatically admit no-ammo crit or unknown payment configuration.

**Units:** R01-NATIVE-RECEIPT, R01-HITSCAN-GEOMETRY, N02-ACCURACY, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX.

**Future independent evidence.** Live configuration, exact action and resource settlement, independent native hit/effect evidence where applicable; no prior result transfers.

Native and production contract references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/settings_templates/lasgun_hitscan_templates.lua:17-79` - Per-mark native beam hit geometry and profiles..
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:302-324,4412-4433` - Native ranged shot/stat accounting and whole-mission Make Every Shot Count contract..
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/settings_templates/lasgun_damage_profile_templates.lua:165-301,302-336,337-378,379-436,437-474,475+` - P1 inherited killshot and P2 charged parent with per-mark native overrides; not a single generic damage profile..
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/veteran_accuracy_finish.lua` - projection 150-161; settle_shot 282-313; API.primary_offer 324-371.
- Shared ownership path and references in section 3 also apply, with the mark-specific controller/mode above. No second primary writer.

Exact matrix fields (original source row order; registered fixture does not establish exact assertion):

| CSV row | Field | Existing or proposed exact case | Source disposition |
|---:|---|---|---|
| 2496 | idle | `test_native_ranged143.lua :: lasgun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2497 | ready | `test_native_ranged143.lua :: lasgun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2498 | native_primary_start | `test_native_ranged143.lua :: lasgun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2499 | native_auto | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2500 | native_single | `test_native_ranged143.lua :: lasgun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2501 | native_burst | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2502 | charge_release | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2503 | ads | `test_native_ranged143.lua :: lasgun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2504 | mode_transition | `test_native_ranged143.lua :: lasgun_p1_m3__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2505 | special | `test_native_ranged143.lua :: lasgun_p1_m3__responsive_special_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2506 | resource_depletion | `test_native_ranged143.lua :: lasgun_p1_m3__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2507 | reload | `test_native_ranged143.lua :: lasgun_p1_m3__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2508 | vent | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2509 | routing | `test_native_ranged143.lua :: lasgun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2510 | existing_owner | `test_native_ranged143.lua :: lasgun_p1_m3__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2511 | manual_lmb_priority | `test_native_ranged143.lua :: lasgun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2512 | hard_override | `test_native_ranged143.lua :: lasgun_p1_m3__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2513 | target_switch | `test_production143.lua :: native_matrix_ranged_lasgun_p1_m3_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2514 | side_rear | `test_production143.lua :: native_matrix_ranged_lasgun_p1_m3_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2515 | native_ray_lost | `test_native_ranged143.lua :: lasgun_p1_m3__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2516 | empty_ammo | `test_native_ranged143.lua :: lasgun_p1_m3__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2517 | native_generation | `test_native_ranged143.lua :: lasgun_p1_m3__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2518 | terminal | `test_native_ranged143.lua :: lasgun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2519 | trigger_disable | `test_native_ranged143.lua :: lasgun_p1_m3__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |

Field-specific assertions and additional case registrations:
- 2496 `idle`: No pending synthetic request/owned active action while idle; manual input unchanged.
- 2497 `ready`: Current exact admitted native action, template, slot, selected configuration and valid resources; no synthetic admission on stale/blocked owner.
- 2498 `native_primary_start`: Matching native new start/used_input/context and owner, one intended trigger; ACK distinct from actual dispatch.
- 2499 `native_auto`: Native ordinary current configurations are single or charge-to-single; no corresponding sustained automatic/finite burst native route. Exact current native graph and handling proof required.
- 2500 `native_single`: One intended native single emission, exact selected configuration and paired actual payment; no inferred extra shot from config array or ammo cost.
  - `test_native_ranged143.lua::lasgun_p1_m3__responsive_root` (registered=true): One emission with actual native 2/3 nominal-ammo mark cost and any supported modifier, clip delta separate from stats.
- 2501 `native_burst`: Native ordinary current configurations are single or charge-to-single; no corresponding sustained automatic/finite burst native route. Exact current native graph and handling proof required.
- 2502 `charge_release`: No ordinary native charge-to-fire route. Special windup, held push or brace is not a charged ordinary projectile. Exact current native graph proof required.
- 2503 `ads`: Native admitted alternate ADS/brace action and selected current fire configuration; generic hip root insufficient. Physical aim remains unchanged.
- 2504 `mode_transition`: Native legal transition with real previous/new action and config; old owner retired, new owner not inherited incorrectly.
- 2505 `special`: Exact native admitted special action (or utility toggle), actual matching effect/payment/terminal; no generic ordinary root substituted. Utility flashlight toggle only; do not invent offensive special.
- 2506 `resource_depletion`: Observe actual current native resource pool and depletion or safe reserve/peril limit, no extra trigger after native admission fails.
  - `test_native_ranged143.lua::lasgun_p1_m3__responsive_root` (registered=true): One emission with actual native 2/3 nominal-ammo mark cost and any supported modifier, clip delta separate from stats.
- 2507 `reload`: Actual native reload action and legal chain, before/after clip/reserve/current owner, no invented magazine increase.
  - `test_native_ranged143.lua::lasgun_p1_m3__responsive_root` (registered=true): One emission with actual native 2/3 nominal-ammo mark cost and any supported modifier, clip delta separate from stats.
- 2508 `vent`: Native weapon has no warp-quelling action; actual reload/charge/special distinct. Exact current native graph and inherited input proof required.
- 2509 `routing`: Correct current existing controller and native action family; one writer, no ordinary secondary owner for F/G item.
- 2510 `existing_owner`: No steal from current native physical or synthetic owner, exact action identity/generation and physical priority.
- 2511 `manual_lmb_priority`: Deliver physical LMB unchanged, no duplicated synthetic trigger/release; exact matching owned retirement/handoff.
- 2512 `hard_override`: Physical reload/interact/wield/defense/manual takeover; existing exact hold/charge cancellation preserved through actual native interruption, no false release.
- 2513 `target_switch`: Old/new target and current owner/generation; no stale target/charge/receipt or unintended shot at replacement.
- 2514 `side_rear`: Native camera/geometry ownership and side/rear safety, no wrong-target synthetic shot or rotation.
- 2515 `native_ray_lost`: Loss of valid current geometry/owner stops optional offense without unsafe native false hold or fabricated shot.
- 2516 `empty_ammo`: Current actual native usable ammo unavailable; no synthetic shot/reload bypass or inferred depletion from stale state.
- 2517 `native_generation`: Replacement handler/slot/template/world/action/target context retires stale owner and receipts; no old reference call.
- 2518 `terminal`: Exact native terminal, distinct emitted event, actual matched resource and retirement; no action-start or generic PASS settlement.
  - `test_native_ranged143.lua::lasgun_p1_m3__responsive_root` (registered=true): One emission with actual native 2/3 nominal-ammo mark cost and any supported modifier, clip delta separate from stats.
- 2519 `trigger_disable`: Disable stops new synthetic input and retires only exact old owner/hold after valid native cancellation/terminal; physical input unchanged.

Historical fire: 28 positions in 13 exact keys. Original row ordinals and all reference fields are retained in INVENTORY_DELTA. Current case/ordinal evidence must be distinct; typed crosswalk where required.

- `lasgun_p1_m3__responsive_active_pending_ray_lost` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 373, 1513.
- `lasgun_p1_m3__responsive_active_pending_trigger_disable` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 374, 1514.
- `lasgun_p1_m3__responsive_active_ray_lost` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 368, 1508.
- `lasgun_p1_m3__responsive_active_trigger_disable` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 369, 1509.
- `lasgun_p1_m3__responsive_ads_initial_conflict` / `action_shoot_zoomed` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 371, 1511.
- `lasgun_p1_m3__responsive_ads_root` / `action_shoot_zoomed` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 370, 1510.
- `lasgun_p1_m3__responsive_existing_owner` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 4 distinct required occurrences; original CSV rows 376, 377, 1516, 1517.
- `lasgun_p1_m3__responsive_hard_override` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 375, 1515.
- `lasgun_p1_m3__responsive_initial_conflict` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 367, 1507.
- `lasgun_p1_m3__responsive_mode_transition` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 985, 2125.
- `lasgun_p1_m3__responsive_mode_transition` / `action_shoot_zoomed` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 986, 2126.
- `lasgun_p1_m3__responsive_resource_depletion` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 372, 1512.
- `lasgun_p1_m3__responsive_root` / `action_shoot_hip` / index `1` / config `1` / `hitscan/single` / special `false`: 2 distinct required occurrences; original CSV rows 366, 1506.

### 29. `lasgun_p2_m1`

Original CSV record 101. Original `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`; original units R01-CONTACT, A02-FIRE, A05-MATRIX. Final `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/lasgun_p2_m1.lua`. Inputs 32-311; hip charge 346-403; hip shot 404-543; ADS charge 544-599; ADS shot 600-735; reload 781-847; stab start 848-903, light 904-996, heavy 997-1092.

**Native firing and resources.** Native charge_ammo then one hitscan release, min nominal 2 max 6, duration .4-.8; ADS keep_charge, full-charge timeout +2.5 and stun/action_end native fire routes; damage-type fraction thresholds 0,.2,.9. Reload can be legal nonfiring cancellation; actual native rounded resource debit is not one round. Native reload total 3, mark-specific time scaling; partial magazine and actual reserve currently required for auto-admitted cancellation route.

**Generated/conditional semantics and root cause.** Current SmartAimingNativeInput charge controller correctly requires exact charge owner, legal nonfiring reload and reserve; do not remove gate. manual_handoff and cancel_charge can write a final true hold plus physical/reload and drop pending/drain before actual native interruption. Next parser can expose false hold to still-owned native charge. Native forced stun/action_end shot is independent from user/synthetic release. Current fire_started acknowledgment is action start not actual dispatch/debit. Held bayonet has native light/heavy branches. Exact native lasgun_p2_m1_beam_charged, range 100, static ray/dynamic sphere .05. Charge profile lasgun_p2_m1_charge_killshot inherits lasgun_p2_charge_killshot with separate low-charged and charged armor tables, double cleave and range 10/25. M1 attack 250-500, impact 12.5-25, charge scaler starts .4; native reload time_scale_1. These native coefficients and actual buff-scaled fraction determine forecast, not universal charge threshold or one nominal round. Preserve distinct profile and correct current charge action.

**Existing correct production path.** Existing specialist charge route, native charge admission, exact owner, ADS and physical handoff, current safe cancel preflight, actual native timing, weakspot/armor profile and current adaptive charge policy. Preserve native forced action and normal manual use.

**Exact implementation delta.** C01-HOLD extend exact obligation in existing charge controller/drain: keep only old exact LMB hold until native interruption/real physical takeover/release commitment, no duplicated writer or unbounded hold. R01-NATIVE-RECEIPT separate start ACK, actual selected damage/configuration emission, rounded debit and terminal; R01-CONTACT exact bayonet branches; N02 charged penance remains fail-closed until existing charge owner can settle a single opt-in token with exact variable cost, no fabricated count.

**Units:** R01-NATIVE-RECEIPT, R01-HITSCAN-GEOMETRY, R01-CONTACT, C01-HOLD, C02-CONTEXT, N02-ACCURACY, S03-BUDGET, A02-FIRE, A05-MATRIX.

**Future independent evidence.** Live configuration, exact action and resource settlement, independent native hit/effect evidence where applicable; no prior result transfers.

Native and production contract references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_charge_templates.lua:4-23` - Native charging Lasgun M1/M2 distinct times and cost range..
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_charge_ammo.lua:8-48` - Native charge ammo action, max ammo availability and actual charge state..
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/settings_templates/lasgun_hitscan_templates.lua:1-end` - Use actual per-mark collision profile and current damage configuration..
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:302-324,4412-4433` - Native stat conditions independent from charge input..
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/settings_templates/lasgun_damage_profile_templates.lua:165-301,302-336,337-378,379-436,437-474,475+` - P1 inherited killshot and P2 charged parent with per-mark native overrides; not a single generic damage profile..
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput.lua` - charge_route 446-510; same_charge143 514-521; drain_tick 552-609; manual_handoff 618-644; tick 694-709,733-738,781-823,888-902.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/veteran_accuracy_finish.lua` - projection 150-161; settle_shot 282-313; API.primary_offer 324-371.
- Shared ownership path and references in section 3 also apply, with the mark-specific controller/mode above. No second primary writer.

Exact matrix fields (original source row order; registered fixture does not establish exact assertion):

| CSV row | Field | Existing or proposed exact case | Source disposition |
|---:|---|---|---|
| 2520 | idle | `test_native_ranged143.lua :: lasgun_p2_m1__charge_ads_root` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2521 | ready | `test_native_ranged143.lua :: lasgun_p2_m1__charge_ads_root` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2522 | native_primary_start | `test_native_ranged143.lua :: lasgun_p2_m1__charge_ads_root` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2523 | native_auto | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2524 | native_single | `test_native_ranged143.lua :: lasgun_p2_m1__charge_root` | MAP_EXISTING_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2525 | native_burst | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2526 | charge_release | `test_native_ranged143.lua :: lasgun_p2_m1__charge_ads_root` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2527 | ads | `test_native_ranged143.lua :: lasgun_p2_m1__charge_ads_root` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2528 | mode_transition | `test_native_ranged143.lua :: lasgun_p2_m1__charge_mode_transition` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2529 | special | `test_native_ranged143.lua :: lasgun_p2_m1__responsive_special_hold_sweep` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2530 | resource_depletion | `test_native_ranged143.lua :: lasgun_p2_m1__charge_resource_depletion` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2531 | reload | `test_native_ranged143.lua :: lasgun_p2_m1__responsive_reload_lifecycle` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2532 | vent | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2533 | routing | `test_native_ranged143.lua :: lasgun_p2_m1__charge_ads_root` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2534 | existing_owner | `test_native_ranged143.lua :: lasgun_p2_m1__charge_manual_existing` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2535 | manual_lmb_priority | `test_native_ranged143.lua :: lasgun_p2_m1__charge_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2536 | hard_override | `test_native_ranged143.lua :: lasgun_p2_m1__charge_hard_override` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2537 | target_switch | `test_production143.lua :: native_matrix_ranged_lasgun_p2_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2538 | side_rear | `test_production143.lua :: native_matrix_ranged_lasgun_p2_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2539 | native_ray_lost | `test_native_ranged143.lua :: lasgun_p2_m1__charge_active_ray_lost` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2540 | empty_ammo | `test_native_ranged143.lua :: lasgun_p2_m1__charge_empty_ammo` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2541 | native_generation | `test_native_ranged143.lua :: lasgun_p2_m1__charge_existing_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2542 | terminal | `test_native_ranged143.lua :: lasgun_p2_m1__charge_ads_root` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2543 | trigger_disable | `test_native_ranged143.lua :: lasgun_p2_m1__charge_active_trigger_disable` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |

Field-specific assertions and additional case registrations:
- 2520 `idle`: No pending synthetic request/owned active action while idle; manual input unchanged.
- 2521 `ready`: Current exact admitted native action, template, slot, selected configuration and valid resources; no synthetic admission on stale/blocked owner.
- 2522 `native_primary_start`: Matching native new start/used_input/context and owner, one intended trigger; ACK distinct from actual dispatch.
- 2523 `native_auto`: Native ordinary current configurations are single or charge-to-single; no corresponding sustained automatic/finite burst native route. Exact current native graph and handling proof required.
- 2524 `native_single`: One intended native single emission, exact selected configuration and paired actual payment; no inferred extra shot from config array or ammo cost. Charge-ammo native cost is variable, actual spend and one emission separate. Native reload preflight and rejected/forced transitions required.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_ads_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
- 2525 `native_burst`: Native ordinary current configurations are single or charge-to-single; no corresponding sustained automatic/finite burst native route. Exact current native graph and handling proof required.
- 2526 `charge_release`: Exact owned native charge action, actual legal measured release and typed dispatch/payment, no fake release on cancellation; native forced release distinct. Charge-ammo native cost is variable, actual spend and one emission separate. Native reload preflight and rejected/forced transitions required.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_ads_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
- 2527 `ads`: Native admitted alternate ADS/brace action and selected current fire configuration; generic hip root insufficient. Physical aim remains unchanged.
- 2528 `mode_transition`: Native legal transition with real previous/new action and config; old owner retired, new owner not inherited incorrectly.
- 2529 `special`: Exact native admitted special action (or utility toggle), actual matching effect/payment/terminal; no generic ordinary root substituted.
- 2530 `resource_depletion`: Observe actual current native resource pool and depletion or safe reserve/peril limit, no extra trigger after native admission fails. Charge-ammo native cost is variable, actual spend and one emission separate. Native reload preflight and rejected/forced transitions required.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_ads_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
- 2531 `reload`: Actual native reload action and legal chain, before/after clip/reserve/current owner, no invented magazine increase.
- 2532 `vent`: Native weapon has no warp-quelling action; actual reload/charge/special distinct. Exact current native graph and inherited input proof required.
- 2533 `routing`: Correct current existing controller and native action family; one writer, no ordinary secondary owner for F/G item.
- 2534 `existing_owner`: No steal from current native physical or synthetic owner, exact action identity/generation and physical priority.
- 2535 `manual_lmb_priority`: Deliver physical LMB unchanged, no duplicated synthetic trigger/release; exact matching owned retirement/handoff.
- 2536 `hard_override`: Physical reload/interact/wield/defense/manual takeover; existing exact hold/charge cancellation preserved through actual native interruption, no false release. Charge-ammo native cost is variable, actual spend and one emission separate. Native reload preflight and rejected/forced transitions required.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_ads_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_hard_override` (registered=false): Native actual cancellation rejected/accepted, keep owned hold only until observed terminal; distinguish native forced release.
- 2537 `target_switch`: Old/new target and current owner/generation; no stale target/charge/receipt or unintended shot at replacement.
- 2538 `side_rear`: Native camera/geometry ownership and side/rear safety, no wrong-target synthetic shot or rotation.
- 2539 `native_ray_lost`: Loss of valid current geometry/owner stops optional offense without unsafe native false hold or fabricated shot. Charge-ammo native cost is variable, actual spend and one emission separate. Native reload preflight and rejected/forced transitions required.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_ads_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_hard_override` (registered=false): Native actual cancellation rejected/accepted, keep owned hold only until observed terminal; distinguish native forced release.
- 2540 `empty_ammo`: Current actual native usable ammo unavailable; no synthetic shot/reload bypass or inferred depletion from stale state. Charge-ammo native cost is variable, actual spend and one emission separate. Native reload preflight and rejected/forced transitions required.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_ads_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
- 2541 `native_generation`: Replacement handler/slot/template/world/action/target context retires stale owner and receipts; no old reference call.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_ads_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_hard_override` (registered=false): Native actual cancellation rejected/accepted, keep owned hold only until observed terminal; distinguish native forced release.
- 2542 `terminal`: Exact native terminal, distinct emitted event, actual matched resource and retirement; no action-start or generic PASS settlement. Charge-ammo native cost is variable, actual spend and one emission separate. Native reload preflight and rejected/forced transitions required.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_ads_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
- 2543 `trigger_disable`: Disable stops new synthetic input and retires only exact old owner/hold after valid native cancellation/terminal; physical input unchanged. Charge-ammo native cost is variable, actual spend and one emission separate. Native reload preflight and rejected/forced transitions required.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_ads_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m1__charge_hard_override` (registered=false): Native actual cancellation rejected/accepted, keep owned hold only until observed terminal; distinguish native forced release.

Historical fire: 8 positions in 4 exact keys. Original row ordinals and all reference fields are retained in INVENTORY_DELTA. Current case/ordinal evidence must be distinct; typed crosswalk where required.

- `lasgun_p2_m1__charge_ads_root` / `action_zoom_shoot_charged` / index `1` / config `1` / `hitscan/charged` / special `false`: 2 distinct required occurrences; original CSV rows 381, 1521.
- `lasgun_p2_m1__charge_initial_conflict` / `action_shoot_hip_charged` / index `1` / config `1` / `hitscan/charged` / special `false`: 2 distinct required occurrences; original CSV rows 378, 1518.
- `lasgun_p2_m1__charge_release_conflict` / `action_shoot_hip_charged` / index `1` / config `1` / `hitscan/charged` / special `false`: 2 distinct required occurrences; original CSV rows 379, 1519.
- `lasgun_p2_m1__charge_root` / `action_shoot_hip_charged` / index `1` / config `1` / `hitscan/charged` / special `false`: 2 distinct required occurrences; original CSV rows 380, 1520.

### 30. `lasgun_p2_m2`

Original CSV record 102. Original `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`; original units R01-CONTACT, A02-FIRE, A05-MATRIX. Final `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/lasgun_p2_m2.lua`. Inputs 32-311; hip charge 346-403; hip shot 404-543; ADS charge 544-599; ADS shot 600-735; reload 781-847; stab start 848-903, light 904-996, heavy 997-1092.

**Native firing and resources.** Native charge_ammo then one hitscan release, min nominal 2 max 4, duration .25-.65; ADS keep_charge, full-charge timeout +2.5 and stun/action_end native fire routes; damage-type fraction thresholds 0,.2,.9. Reload can be legal nonfiring cancellation; actual native rounded resource debit is not one round. Native reload total 3, mark-specific time scaling; partial magazine and actual reserve currently required for auto-admitted cancellation route.

**Generated/conditional semantics and root cause.** Current SmartAimingNativeInput charge controller correctly requires exact charge owner, legal nonfiring reload and reserve; do not remove gate. manual_handoff and cancel_charge can write a final true hold plus physical/reload and drop pending/drain before actual native interruption. Next parser can expose false hold to still-owned native charge. Native forced stun/action_end shot is independent from user/synthetic release. Current fire_started acknowledgment is action start not actual dispatch/debit. Held bayonet has native light/heavy branches. Exact native lasgun_p2_m2_beam_charged, range 100, static ray/dynamic sphere .05. Charge profile lasgun_p2_m2_charge_killshot inherits lasgun_p2_charge_killshot with separate low-charged and charged armor tables, double cleave and range 10/25. M2 attack 200-400, impact 10-20, charge scaler starts .5 and overrides charged parent armor modifier entries; native reload increased_reload_speed. These native coefficients and actual buff-scaled fraction determine forecast, not universal charge threshold or one nominal round. Preserve distinct profile and correct current charge action.

**Existing correct production path.** Existing specialist charge route, native charge admission, exact owner, ADS and physical handoff, current safe cancel preflight, actual native timing, weakspot/armor profile and current adaptive charge policy. Preserve native forced action and normal manual use.

**Exact implementation delta.** C01-HOLD extend exact obligation in existing charge controller/drain: keep only old exact LMB hold until native interruption/real physical takeover/release commitment, no duplicated writer or unbounded hold. R01-NATIVE-RECEIPT separate start ACK, actual selected damage/configuration emission, rounded debit and terminal; R01-CONTACT exact bayonet branches; N02 charged penance remains fail-closed until existing charge owner can settle a single opt-in token with exact variable cost, no fabricated count.

**Units:** R01-NATIVE-RECEIPT, R01-HITSCAN-GEOMETRY, R01-CONTACT, C01-HOLD, C02-CONTEXT, N02-ACCURACY, S03-BUDGET, A02-FIRE, A05-MATRIX.

**Future independent evidence.** Live configuration, exact action and resource settlement, independent native hit/effect evidence where applicable; no prior result transfers.

Native and production contract references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_charge_templates.lua:4-23` - Native charging Lasgun M1/M2 distinct times and cost range..
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_charge_ammo.lua:8-48` - Native charge ammo action, max ammo availability and actual charge state..
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/settings_templates/lasgun_hitscan_templates.lua:1-end` - Use actual per-mark collision profile and current damage configuration..
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:302-324,4412-4433` - Native stat conditions independent from charge input..
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/settings_templates/lasgun_damage_profile_templates.lua:165-301,302-336,337-378,379-436,437-474,475+` - P1 inherited killshot and P2 charged parent with per-mark native overrides; not a single generic damage profile..
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput.lua` - charge_route 446-510; same_charge143 514-521; drain_tick 552-609; manual_handoff 618-644; tick 694-709,733-738,781-823,888-902.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/veteran_accuracy_finish.lua` - projection 150-161; settle_shot 282-313; API.primary_offer 324-371.
- Shared ownership path and references in section 3 also apply, with the mark-specific controller/mode above. No second primary writer.

Exact matrix fields (original source row order; registered fixture does not establish exact assertion):

| CSV row | Field | Existing or proposed exact case | Source disposition |
|---:|---|---|---|
| 2544 | idle | `test_native_ranged143.lua :: lasgun_p2_m2__charge_ads_root` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2545 | ready | `test_native_ranged143.lua :: lasgun_p2_m2__charge_ads_root` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2546 | native_primary_start | `test_native_ranged143.lua :: lasgun_p2_m2__charge_ads_root` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2547 | native_auto | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2548 | native_single | `test_native_ranged143.lua :: lasgun_p2_m2__charge_root` | MAP_EXISTING_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2549 | native_burst | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2550 | charge_release | `test_native_ranged143.lua :: lasgun_p2_m2__charge_ads_root` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2551 | ads | `test_native_ranged143.lua :: lasgun_p2_m2__charge_ads_root` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2552 | mode_transition | `test_native_ranged143.lua :: lasgun_p2_m2__charge_mode_transition` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2553 | special | `test_native_ranged143.lua :: lasgun_p2_m2__responsive_special_hold_sweep` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2554 | resource_depletion | `test_native_ranged143.lua :: lasgun_p2_m2__charge_resource_depletion` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2555 | reload | `test_native_ranged143.lua :: lasgun_p2_m2__responsive_reload_lifecycle` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2556 | vent | `Source proof` | NATIVE_ABSENCE_PROOF_REQUIRED |
| 2557 | routing | `test_native_ranged143.lua :: lasgun_p2_m2__charge_ads_root` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2558 | existing_owner | `test_native_ranged143.lua :: lasgun_p2_m2__charge_manual_existing` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2559 | manual_lmb_priority | `test_native_ranged143.lua :: lasgun_p2_m2__charge_release_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2560 | hard_override | `test_native_ranged143.lua :: lasgun_p2_m2__charge_hard_override` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2561 | target_switch | `test_production143.lua :: native_matrix_ranged_lasgun_p2_m2_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2562 | side_rear | `test_production143.lua :: native_matrix_ranged_lasgun_p2_m2_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2563 | native_ray_lost | `test_native_ranged143.lua :: lasgun_p2_m2__charge_active_ray_lost` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2564 | empty_ammo | `test_native_ranged143.lua :: lasgun_p2_m2__charge_empty_ammo` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |
| 2565 | native_generation | `test_native_ranged143.lua :: lasgun_p2_m2__charge_existing_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2566 | terminal | `test_native_ranged143.lua :: lasgun_p2_m2__charge_ads_root` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2567 | trigger_disable | `test_native_ranged143.lua :: lasgun_p2_m2__charge_active_trigger_disable` | REGISTER_EXACT_CASE_IN_EXISTING_FIXTURE_FAMILY |

Field-specific assertions and additional case registrations:
- 2544 `idle`: No pending synthetic request/owned active action while idle; manual input unchanged.
- 2545 `ready`: Current exact admitted native action, template, slot, selected configuration and valid resources; no synthetic admission on stale/blocked owner.
- 2546 `native_primary_start`: Matching native new start/used_input/context and owner, one intended trigger; ACK distinct from actual dispatch.
- 2547 `native_auto`: Native ordinary current configurations are single or charge-to-single; no corresponding sustained automatic/finite burst native route. Exact current native graph and handling proof required.
- 2548 `native_single`: One intended native single emission, exact selected configuration and paired actual payment; no inferred extra shot from config array or ammo cost. Charge-ammo native cost is variable, actual spend and one emission separate. Native reload preflight and rejected/forced transitions required.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_ads_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
- 2549 `native_burst`: Native ordinary current configurations are single or charge-to-single; no corresponding sustained automatic/finite burst native route. Exact current native graph and handling proof required.
- 2550 `charge_release`: Exact owned native charge action, actual legal measured release and typed dispatch/payment, no fake release on cancellation; native forced release distinct. Charge-ammo native cost is variable, actual spend and one emission separate. Native reload preflight and rejected/forced transitions required.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_ads_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
- 2551 `ads`: Native admitted alternate ADS/brace action and selected current fire configuration; generic hip root insufficient. Physical aim remains unchanged.
- 2552 `mode_transition`: Native legal transition with real previous/new action and config; old owner retired, new owner not inherited incorrectly.
- 2553 `special`: Exact native admitted special action (or utility toggle), actual matching effect/payment/terminal; no generic ordinary root substituted.
- 2554 `resource_depletion`: Observe actual current native resource pool and depletion or safe reserve/peril limit, no extra trigger after native admission fails. Charge-ammo native cost is variable, actual spend and one emission separate. Native reload preflight and rejected/forced transitions required.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_ads_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
- 2555 `reload`: Actual native reload action and legal chain, before/after clip/reserve/current owner, no invented magazine increase.
- 2556 `vent`: Native weapon has no warp-quelling action; actual reload/charge/special distinct. Exact current native graph and inherited input proof required.
- 2557 `routing`: Correct current existing controller and native action family; one writer, no ordinary secondary owner for F/G item.
- 2558 `existing_owner`: No steal from current native physical or synthetic owner, exact action identity/generation and physical priority.
- 2559 `manual_lmb_priority`: Deliver physical LMB unchanged, no duplicated synthetic trigger/release; exact matching owned retirement/handoff.
- 2560 `hard_override`: Physical reload/interact/wield/defense/manual takeover; existing exact hold/charge cancellation preserved through actual native interruption, no false release. Charge-ammo native cost is variable, actual spend and one emission separate. Native reload preflight and rejected/forced transitions required.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_ads_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_hard_override` (registered=false): Native actual cancellation rejected/accepted, keep owned hold only until observed terminal; distinguish native forced release.
- 2561 `target_switch`: Old/new target and current owner/generation; no stale target/charge/receipt or unintended shot at replacement.
- 2562 `side_rear`: Native camera/geometry ownership and side/rear safety, no wrong-target synthetic shot or rotation.
- 2563 `native_ray_lost`: Loss of valid current geometry/owner stops optional offense without unsafe native false hold or fabricated shot. Charge-ammo native cost is variable, actual spend and one emission separate. Native reload preflight and rejected/forced transitions required.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_ads_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_hard_override` (registered=false): Native actual cancellation rejected/accepted, keep owned hold only until observed terminal; distinguish native forced release.
- 2564 `empty_ammo`: Current actual native usable ammo unavailable; no synthetic shot/reload bypass or inferred depletion from stale state. Charge-ammo native cost is variable, actual spend and one emission separate. Native reload preflight and rejected/forced transitions required.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_ads_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
- 2565 `native_generation`: Replacement handler/slot/template/world/action/target context retires stale owner and receipts; no old reference call.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_ads_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_hard_override` (registered=false): Native actual cancellation rejected/accepted, keep owned hold only until observed terminal; distinguish native forced release.
- 2566 `terminal`: Exact native terminal, distinct emitted event, actual matched resource and retirement; no action-start or generic PASS settlement. Charge-ammo native cost is variable, actual spend and one emission separate. Native reload preflight and rejected/forced transitions required.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_ads_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
- 2567 `trigger_disable`: Disable stops new synthetic input and retires only exact old owner/hold after valid native cancellation/terminal; physical input unchanged. Charge-ammo native cost is variable, actual spend and one emission separate. Native reload preflight and rejected/forced transitions required.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_ads_root` (registered=true): Exact hip/ADS legal charge, selected native release fraction/config, actual rounded cost, one dispatch and terminal.
  - `test_native_ranged143.lua::lasgun_p2_m2__charge_hard_override` (registered=false): Native actual cancellation rejected/accepted, keep owned hold only until observed terminal; distinguish native forced release.

Historical fire: 8 positions in 4 exact keys. Original row ordinals and all reference fields are retained in INVENTORY_DELTA. Current case/ordinal evidence must be distinct; typed crosswalk where required.

- `lasgun_p2_m2__charge_ads_root` / `action_zoom_shoot_charged` / index `1` / config `1` / `hitscan/charged` / special `false`: 2 distinct required occurrences; original CSV rows 385, 1525.
- `lasgun_p2_m2__charge_initial_conflict` / `action_shoot_hip_charged` / index `1` / config `1` / `hitscan/charged` / special `false`: 2 distinct required occurrences; original CSV rows 382, 1522.
- `lasgun_p2_m2__charge_release_conflict` / `action_shoot_hip_charged` / index `1` / config `1` / `hitscan/charged` / special `false`: 2 distinct required occurrences; original CSV rows 383, 1523.
- `lasgun_p2_m2__charge_root` / `action_shoot_hip_charged` / index `1` / config `1` / `hitscan/charged` / special `false`: 2 distinct required occurrences; original CSV rows 384, 1524.

## 5. Implementation-ready unit changes

All existing units extend their exact prior ID. Dependencies on existing parent units remain; this delta does not replace earlier implementation guidance. Apply only still-missing source changes in latest repository. The detailed JSON includes state, caller, risks and future acceptance. No runtime execution authorized.

### C01-HOLD - EXTEND_EXISTING / P0

Parent exact ranged-special cancellation obligation also applies to charging Lasgun LMB. SmartAimingNativeInput.manual_handoff 618-644 and cancel_charge 781-795 can write a last true hold and retire pending before native nonfiring interruption is observed. drain_tick 552-609 has an early retirement boundary. Native false hold can legally release still-owned charge. Native forced stun/action_end fire is a distinct event.

Affected identities: dual_autopistols_p1_m1, flamer_p1_m1, forcestaff_p1_m1, forcestaff_p2_m1, forcestaff_p3_m1, forcestaff_p4_m1, galvanic_rifle_p1_m1, ogryn_gauntlet_p1_m1, lasgun_p2_m1, lasgun_p2_m2, dual_stubpistols_p1_m1. Original requirements: 21, 22, 23, 24, 26, 27, 44, 45. Dependencies: C02-CONTEXT.

Source files and functions:
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua`: ranged_push_owned25 / _cancel_ranged_push25 / parse_input140 40-90,439-484,1113-1200.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput.lua`: live_validator 354-401; fire_route 402-419; reload_route 420-445; charge_route 446-510; new_lifecycle 522-969.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput.lua`: charge_route 446-510; same_charge143 514-521; drain_tick 552-609; manual_handoff 618-644; tick 694-709,733-738,781-823,888-902.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffController.lua`: native_plan28 1107-1315; manual_charge_handoff 1321-1361; tick 1423-2437; primary root acknowledgment 1467-1522; lower goal 2105; marker read 1038-1106.

**Existing state**
- Core existing exact special hold cancellation, NativeInput.new_lifecycle pending/drain/charge and actual raw physical input, native action generation and preflight reload.

**Required changes**
- Apply parent cancellation obligation to exact native owned LMB charge generation within existing NativeInput controller: preserve pending/drain cancellation identity after sending nonfiring reload/physical input; keep only owed existing hold while same native charge still owns parser. Do not fabricate extra physical command or replay.
- Retire obligation when matching real native interruption/equipment generation loss/actual physical takeover or real committed release occurs, not merely when reload input was emitted. If native preflight fails, follow existing fail-closed recovery; no universal indefinite hold or artificial release.
- Preserve intentional partial magazine + real reserve + legal immediate reload admission at 888-902. Never remove this safety gate to make auto full-clip charge possible.
- Classify forced native stun/action_end/full-charge timeout separately from planned release; do not mark as successful cancellation or unconditionally suppress native forced action.
- For held special contact/twirl/Gauntlet use existing Core parent exact hold obligation; Staff current manual charge/recovery remains separate valid owner.

**Caller changes**
- NativeInput.manual_handoff, drain_tick, cancel_charge and tick retirement share same exact native charge obligation; Core arbiter does not create second LMB owner. ResponsiveTrigger honors physical input and valid owner; native receipt records real terminal.

**State invariants**
- One exact old generation only; no indefinite cross-generation hold; manual LMB/RMB/reload/wield unchanged; no release to a different weapon; safety/defense never delayed by optional work.

**Preserve**
- Current cancellation preflight, current Staff and ordinary release, manual input, native forced actions, physical special and emergency protection.

**Regression risks**
- LMB false release after rejected reload; holding through legitimate physical takeover; swallowing actual forced native fire; competing owners.

**Development completion**
- No premature drop of owned charge during cancellation, no extra synthetic release and correct distinct native forced-fire classification.

**Future acceptance**
- Later rejection/accepted reload same frame, manual LMB/RMB/wield and dodge, stale action, forced stun/timeout native fire, partial/empty/full mag, same generation only, held light/heavy cancel.

### C02-CONTEXT - EXTEND_EXISTING / P0

Parent stale targeting/world ownership gap remains relevant to exact configuration, live Staff marker, gas shape and delegated missile action. Cache identity alone cannot validate a current native world or extension.

Affected identities: dual_autopistols_p1_m1, missile_launcher, dual_stubpistols_p1_m1, flamer_p1_m1, forcestaff_p1_m1, forcestaff_p2_m1, forcestaff_p3_m1, forcestaff_p4_m1, galvanic_rifle_p1_m1, ogryn_gauntlet_p1_m1, lasgun_p1_m1, lasgun_p1_m2, lasgun_p1_m3, lasgun_p2_m1, lasgun_p2_m2. Original requirements: 27, 44, 45, 46. Dependencies: none added.

Source files and functions:
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingConfigurationAndContext.lua`: _capture_smart_targeting / _direct_local_context / _stock_targeting_context 316-376; _action_damage_profiles 638-650; _weapon_aim_profile 760-1000.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingWeaponAndVisibility.lua`: _physics_world 522-538; _shot_first_hit 664-705.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTriggerAndLedger.lua`: _legacy_release_owned18 69-84; _direct_enemy19 265-354; _maybe_auto_fire 384+; _trigger49_profile 482; native responsive context 513-663; shot_observed 717-733; burst_observed 734-741; press/hold/release 742-780.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua`: _reset_runtime 129-185; fixed update 205; orientation pre_update 471; special_value137 1114-1184; smartdefense_enemy_hint 1187-1206; update 1213; disable 1365-1387.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffController.lua`: native_plan28 1107-1315; manual_charge_handoff 1321-1361; tick 1423-2437; primary root acknowledgment 1467-1522; lower goal 2105; marker read 1038-1106.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua`: missile_stage18 3404-3428; observation 4398,4420-4454,4490-4515.

**Existing state**
- Parent exact gameplay/local owner/world generation; current action/slot/handler/template/config fixed snapshot; current native marker and ability context.

**Required changes**
- Re-use parent authoritative current registration and retirement. Extend validated profile identity to both dual config indexes, native Staff primary/secondary, gas and charged ammo. No cached profile survives owner/equipment action generation change.
- Staff marker read must be current live position-finder context, clear on native finish/owner retirement; gas cone/target scalar cache tied to same current snapshot. Missile uses existing coordinator same-pool native context; not ordinary Aiming cache.
- Invalidate together across world replacement, disable/unload and equipment/manual transition. Keep stock valid Psykhanium fallback; pcall is not lifetime proof.

**Caller changes**
- Current _trigger49_profile and geometry/target evaluators, staff native_plan28 and typed observers consume only validated current snapshots. F03 reads current coordinator resource/ability identity.

**State invariants**
- No use of retired world, actor, extension or action profile; no cross-world receipts; no new speculative cache.

**Preserve**
- Parent context fix and legitimate native callbacks, current marker/geometry and manual mission surface.

**Regression risks**
- Valid action cache cleared too early, stale config carried into new action, losing valid Psykhanium, pooling missile resource with secondary.

**Development completion**
- All affected new consumers use one validated current context or fail closed; cleanup follows parent.

**Future acceptance**
- Later world/owner replacement, disable/unload, ADS/dual hand change, staff marker loss and F/G return. No claim about historical shutdown root cause.

### R01-NATIVE-RECEIPT - EXTEND_EXISTING / P1

RANGED_01 already isolated pre-dispatch/after-index mismatch. In this batch alternating dual configurations, single multi-entry twirl, charged ammo, flame pulses and Staff actions show why one generic shot counter cannot settle every route. SmartFireCycle.install _prepare_shooting is before _shoot and spend; Staff primary ACK and charge-controller action-start acknowledgment are not emissions.

Affected identities: dual_autopistols_p1_m1, dual_stubpistols_p1_m1, flamer_p1_m1, forcestaff_p1_m1, forcestaff_p2_m1, forcestaff_p3_m1, forcestaff_p4_m1, galvanic_rifle_p1_m1, ogryn_gauntlet_p1_m1, lasgun_p1_m1, lasgun_p1_m2, lasgun_p1_m3, lasgun_p2_m1, lasgun_p2_m2. Original requirements: 3, 7, 23, 24, 26, 27, 31, 44, 50. Dependencies: C02-CONTEXT, C01-HOLD.

Source files and functions:
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua`: native_state 126-154; resolve 156-264; active_configuration146 296-307; configuration_identity29 314-332; describe 333-375; live_description 452-581; resources 585-648; install 903-912.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTriggerAndLedger.lua`: _legacy_release_owned18 69-84; _direct_enemy19 265-354; _maybe_auto_fire 384+; _trigger49_profile 482; native responsive context 513-663; shot_observed 717-733; burst_observed 734-741; press/hold/release 742-780.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/ResponsiveTrigger.lua`: native lifecycle 221-312.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput.lua`: live_validator 354-401; fire_route 402-419; reload_route 420-445; charge_route 446-510; new_lifecycle 522-969.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffController.lua`: native_plan28 1107-1315; manual_charge_handoff 1321-1361; tick 1423-2437; primary root acknowledgment 1467-1522; lower goal 2105; marker read 1038-1106.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput.lua`: charge fire start 798-807; released pending 813-823.

**Existing state**
- Existing exact owned request and action context, pending/active/released token, native action generation, configuration index, fixed clock; parent bounded receipt ledger.
- ActionShoot chooses configuration before preparation; stats and actual resource delta separate. Spawn, explosion, chain, gas differ.

**Required changes**
- Extend the SAME observer from RANGED_01 at the existing ActionShoot observation points. Capture pre-advance fire configuration identity and generation immediately before actual native emission, complete after spend for that emission. Do not rely on post-advance index or count increment alone. Retain one per-generation emission sequence and bounded history.
- For dual auto/stub store actual selected hand/config identity even if damage and resource pool are the same. Never infer index 2 from index 1 or from prior action.
- For conventional and warp flame gas distinguish actual emitted pulse from contacts and later burn ticks. Store native actual resource mutation (ammo or warp) from the matched pulse; no receipt per target contact.
- For Staff projectile use existing native dispatch/payment boundary (ActionSpawnProjectile._pay_for_projectile, actual projectile emission provenance). For Voidblast use native ActionExplosion.start charge/payment and distinct server effect evidence. For Electrokinetic use start, ongoing owned channel, stop/finish and actual warp payment, not a fictitious bullet sequence.
- Keep Staff primary root ACK and charge-controller fire-start ACK as admission only. Advance actual fired/spread/settlement evidence only when typed emission/terminal is observed. Preserve meaningful admission-only counters if explicitly named and not reused as hit/payment proof.
- For P1 and P2 Lasguns pair actual debit of multiple ammo units with a single native emission, preserve zero-debit or buff-modified native outcome rather than force nominal cost. Unknown/missing debit stays unresolved, not PASS.

**Caller changes**
- SmartAimingTriggerAndLedger responsive shot_observed and burst_observed consume bounded same-generation receipt; ResponsiveTrigger uses correct family-specific continuation/terminal, existing writer only.
- SmartStaffController.tick and SmartAimingNativeInput.new_lifecycle consume typed proof; action acceptance, actual emitted event, paid cost and terminal remain separate.
- N02 opt-in consumer receives exact native stat and resource proof only; missile remains F03 owner and not routed through ordinary secondary.

**State invariants**
- Native action/generation/handler/slot/template/config identity must match. One actual event may be consumed only once for a current observation.
- No synthetic local server hits or native effects. Physical input delivered unchanged. Stop and retire on owner/generation/world loss; never reuse stale receipt.

**Preserve**
- All valid native auto/burst/single cadence, current charge state machine, native weapon switches, alternate-shell valuation, no duplicate observers or writers.

**Regression risks**
- Index captured after native advance; double-count on resimulation; count before dispatch; pulse multiplied by hit count; assuming debit==1; changing primary ACK semantics incorrectly.

**Development completion**
- One parent receipt owner, bounded lifetime and exact typed emission/pay/terminal; no action-start or synthetic counter accepted as shot.
- Separate receipt types for same native contracts; 14 assigned ordinary weapon marks accounted, delegated missile unchanged.

**Future acceptance**
- Later independent current fixture: reject preparation-only, wrong config/generation, repeated receipt, resimulation, no emission, missing debit; verify both dual indices, special twirl indices, modified ammo, flame hip/stream, each of four Staff types and charged release. Live actual native damage/effect evidence remains separate.

### R01-HITSCAN-GEOMETRY - EXTEND_EXISTING / P1

Existing _shot_first_hit uses generic ray path while native mark-specific hitscan profiles include different sphere radii/configurations; RANGED_01 fixes this same owner. Here Dual Stubpistol special/ordinary differ and Lasgun/Galvanic templates must resolve current native collision settings, not a family-wide constant.

Affected identities: dual_autopistols_p1_m1, dual_stubpistols_p1_m1, galvanic_rifle_p1_m1, lasgun_p1_m1, lasgun_p1_m2, lasgun_p1_m3, lasgun_p2_m1, lasgun_p2_m2. Original requirements: 3, 4, 6, 7, 8, 27, 44, 47. Dependencies: C02-CONTEXT, S03-BUDGET.

Source files and functions:
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua`: native_state 126-154; resolve 156-264; active_configuration146 296-307; configuration_identity29 314-332; describe 333-375; live_description 452-581; resources 585-648; install 903-912.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingConfigurationAndContext.lua`: _capture_smart_targeting / _direct_local_context / _stock_targeting_context 316-376; _action_damage_profiles 638-650; _weapon_aim_profile 760-1000.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetEvaluation.lua`: target/zone and ray evaluation 931,1101.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetSelection.lua`: _choose_candidate 700-794,1348+.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingWeaponAndVisibility.lua`: _physics_world 522-538; _shot_first_hit 664-705.

**Existing state**
- Current validated fire configuration, exact profile, target zone, physics world and actor-to-unit mapping. Existing RANGED_01 geometry adapter and C02 retirement.

**Required changes**
- Extend parent exact native hitscan profile mapping to assigned marks, hip/ADS and twirl selected index. Dual Stub ordinary .055 vs special .1; preserve actual native profile for Lasguns/Galvanic and default ray where no radius is declared. Do not invent a radius from weapon name.
- Use current validated native collision contract with native static vs dynamic geometry and appropriate filters; keep scalar estimates and exact target/zone evaluation separate.
- Pass current mode-specific armor/spread/damage profile into _estimate_noncrit_damage and target comparison. No generic sphere replacement for gas, projectile, explosion, chain or manual surface path.

**Caller changes**
- Current target evaluation, selected/urgent candidate refresh, trigger admission and manual/native current geometry read all call the existing corrected path.

**State invariants**
- Current local world/handler/profile generation proven; unknown/malformed native config fails closed for automated firing, no invalid actor use.
- Weakspot selection never claims actual hit; blocked/uncertain geometry stays conservative.

**Preserve**
- RANGED_01 geometry implementation, existing native weakspot/spread logic, native manual mission objects, normal auto continuation.

**Regression risks**
- Using ordinary radius for twirl, static ray replaced indiscriminately, duplicate expensive geometry, stale profile after ADS/equipment change.

**Development completion**
- Current native collision contract selected for each supported hitscan mark and exact mode. No unsupported generalization.

**Future acceptance**
- Exact fixtures and live independent geometry evidence for near grazing obstruction, armor/zone, ADS config, both hands, twirl ordinary/special radius and current owner invalidation.

### R01-CONTACT - EXTEND_EXISTING / P2

Existing offensive special_value137 is shell-specific, and Defense _ranged_special_timing25 accepts sweep/push only. Native direct whip, Galvanic bash, flamer push, held Staff/bayonet and Gauntlet melee_explosive are different legal contact routes; none should be promoted to offense from action name alone.

Affected identities: dual_autopistols_p1_m1, flamer_p1_m1, forcestaff_p1_m1, forcestaff_p2_m1, forcestaff_p3_m1, forcestaff_p4_m1, galvanic_rifle_p1_m1, ogryn_gauntlet_p1_m1, lasgun_p2_m1, lasgun_p2_m2. Original requirements: 3, 4, 8, 21, 22, 23, 24, 26, 27, 50. Dependencies: C01-HOLD, C02-CONTEXT, R01-CHEM, R01-NATIVE-RECEIPT, S03-BUDGET.

Source files and functions:
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua`: _reset_runtime 129-185; fixed update 205; orientation pre_update 471; special_value137 1114-1184; smartdefense_enemy_hint 1187-1206; update 1213; disable 1365-1387.
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua`: _ranged_special_timing25 1853-1958; _ranged_push_worthwhile 3411-3490; _request_ranged_push 3576+.
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua`: ranged_push_owned25 / _cancel_ranged_push25 / parse_input140 40-90,439-484,1113-1200.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua`: native_state 126-154; resolve 156-264; active_configuration146 296-307; configuration_identity29 314-332; describe 333-375; live_description 452-581; resources 585-648; install 903-912.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput.lua`: native_special_routes25 241-309.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua`: secondary exclusion 393.

**Existing state**
- Existing parent scalar offensive offer through smartdefense_enemy_hint, Defense _request_ranged_push, Core existing exact writer, native contact/hold/route/physical context.

**Required changes**
- Extend native_special_routes25 descriptor by actual legal kind and ordered native action chains, not weapon-name heuristics. Direct dual-auto whip and Galvanic bash: exact admitted direct sweep and current attack profile, start/contact/recovery cost. Galvanic flashlight is utility, not interchangeable with bash.
- Flamer: keep weak push/stamina and inner/outer effect separate; only price real positive expected damage/control under actual native admission. Never turn every defensive push into a repeatable offensive attack.
- All four Staffs and P2 Lasguns: exact native held start then light/heavy legal false-hold/chain timing and current contact, preserve normal charge/vent owner, no release of a different generation.
- Gauntlet: add exact melee_explosive special descriptor to existing special owner. weapon_extra_pressed -> native start, true hold -> native release with correct chain timing .5 and 2.8 window. Do not use primary LMB as special execute. Compare actual legal ADS projectile/available ordinary context against contact with conditional explosion (only qualifying contact and ammo can schedule it).
- For Gauntlet preserve native valid empty sweep as manual/defensive behavior; do not score explosion when empty or contact cannot schedule. Track sweep/actual scheduled explosion/executed debit/terminal separately. No emergency effect assumption from delayed explosion.
- Use exact native current route/profile/target and contact timing; call parent scalar optional comparison and existing Defense/Core writer. Do not enable all secondary hip melee in SmartMelee or create a second writer.

**Caller changes**
- SmartAimingRuntimeAndLifecycle.smartdefense_enemy_hint extends existing typed scalar offer. SmartDefenseCombatDecisions._ranged_special_timing25/_ranged_push_worthwhile/_request_ranged_push select same exact contract and current protection. Core existing ranged special cancel path consumes same route metadata.
- R01-NATIVE-RECEIPT provides exact emission/payment or conditional native effect; C01 holds until real interruption.

**State invariants**
- Only current legal ordered native chain, actual current resource and geometry; no physical input consumption.
- Offensive opportunity never preempts real protection or user. Once native commitment exists preserve exact terminal; no false hold dropping.
- No guaranteed projectile/explosion from action start or projected contact.

**Preserve**
- Current defensive push, light/heavy holds, manual equipment, native shield and shell handling, Staff planner and Gauntlet manual hip melee.

**Regression risks**
- Wrong flashlight route; weak push valued as damage; unobserved explosion or debit; held native release on cancellation; adding secondary melee automation globally.

**Development completion**
- All listed contact types have exact legality and conservative native outcome comparison in one existing owner. Conditional Gauntlet explosion never credited without qualification and actual resource.

**Future acceptance**
- Later test direct whip/bash, alternative utility toggle, inner/outer flamer weak/strong push, Staff and bayonet light/heavy with real cancel/manual, Gauntlet qualifying/nonqualifying/empty/interrupted contact and matched debit. Existing gauntlet responsive_special_lifecycle is an adapter not a generic proof.

### R01-CHEM - EXTEND_EXISTING / P2

Dual Stubpistol twirl is not chemical toggling: shell-only valuation and SmartFireCycle.resources non-alternating multi-entry fallback omit a usable exact ordinary-versus-twirl comparison. Two same-hand fire configs under MultiFireModes.single do not authorize fabricating alternation.

Affected identities: dual_stubpistols_p1_m1. Original requirements: 3, 4, 7, 8, 24, 27. Dependencies: C01-HOLD, C02-CONTEXT, R01-NATIVE-RECEIPT, R01-HITSCAN-GEOMETRY.

Source files and functions:
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua`: native_state 126-154; resolve 156-264; active_configuration146 296-307; configuration_identity29 314-332; describe 333-375; live_description 452-581; resources 585-648; install 903-912.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua`: _reset_runtime 129-185; fixed update 205; orientation pre_update 471; special_value137 1114-1184; smartdefense_enemy_hint 1187-1206; update 1213; disable 1365-1387.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput.lua`: live_validator 354-401; fire_route 402-419; reload_route 420-445; charge_route 446-510; new_lifecycle 522-969.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/ResponsiveTrigger.lua`: native lifecycle 221-312.

**Existing state**
- Parent native alternate-mode valuation, exact selected config, native twirl right/left actions, native special and ordinary single routes, one shared ammo pool.

**Required changes**
- Extend existing alternate native-special comparison with distinct twirl route type; do not reuse chemical effect or shell load fields. Use actual native state/ordered hierarchy, twirl .75 -> exact right/left special shot, re-entry and reload/aim chain.
- In SmartFireCycle.resources 585-648 allow known current same-pool native configuration when exact action/index and resource fields prove it; ambiguous or differing pools remain fail-closed. Do not collapse distinct indices.
- Compare admitted current special route versus normal immediate shot using native startup, profile/damage/crit/geometry and actual ammo opportunity cost. Preserve native conditional route and actual selected hand.
- In current fire_route and ResponsiveTrigger keep one existing primary writer; a twirl is not an implicit shot, wait exact native special action; manual twirl remains valid.

**Caller changes**
- special_value137 calls existing expanded native mode comparator, not shell-only fallback. NativeInput.fire_route / ResponsiveTrigger use exact legal action from same owner and emit no extra trigger. Geometry and receipt adapters use selected special config.

**State invariants**
- Native twirl/action/hand identity exact; no generic inferred alternating special; no arbitrary set of native action variables; no forced special on manual conflict.

**Preserve**
- Needle chemical unit unchanged, existing ordinary/special native manual route, normal alternating dual single cadence and reload.

**Regression risks**
- Chemical/twirl conflation, assuming second config from first, repeatedly twirling with no real shooting opportunity, stealing physical extra.

**Development completion**
- Exact current twirl route compared and admitted by existing native owner, resources selected only with current validated config.

**Future acceptance**
- Later native right/left twirl action, normal vs special comparison, reload/aim/physical interruption, actual selected config/debit and terminal; historical special index 1/2 proof distinct, no invented observation.

### R02-STAFF - EXTEND_EXISTING / P2

The existing four native adaptive planners are real. SmartFireCycle.describe/native_state use charge_template as a charge-family signal, misclassifying immediate Inferno primary (and obscuring projectile/explosion/channel distinction). SmartStaffController.native_plan28 computes legal minimum then samples .35/.65/1 only; tick lower-goal .35 blocks some lower legal candidates. This is a narrow source omission, not absence of adaptive Staff support.

Affected identities: forcestaff_p1_m1, forcestaff_p2_m1, forcestaff_p3_m1, forcestaff_p4_m1. Original requirements: 3, 4, 7, 8, 23, 24, 26, 27, 44, 47, 50. Dependencies: C02-CONTEXT, R01-NATIVE-RECEIPT, C01-HOLD, S03-BUDGET.

Source files and functions:
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua`: native_state 126-154; resolve 156-264; active_configuration146 296-307; configuration_identity29 314-332; describe 333-375; live_description 452-581; resources 585-648; install 903-912.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffController.lua`: native_plan28 1107-1315; manual_charge_handoff 1321-1361; tick 1423-2437; primary root acknowledgment 1467-1522; lower goal 2105; marker read 1038-1106.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffPolicy.lua`: can_finish_now 543-545; runtime_budget 602-672; resource_admission 690-709; native_chain_time30 760-771; plan_native28 772-877.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAoEValue.lua`: staff_secondary_geometry 98-126; profile 127-151.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingDamageAndWeakspots.lua`: _estimate_noncrit_damage 242-371; _staff_effect_forecast28 376-424; _staff_damage_forecast28 428-469.

**Existing state**
- native_plan28 native duration/chain/hold floor, actual measured fraction and committed goal, native damage and resource forecast, policy plan_native28 bounded options, live marker and stream/channel model.

**Required changes**
- In SmartFireCycle.native_state/describe separate immediate primary with charge_template used solely for Peril from actual charge action, charged release action and native channel. Preserve native current graph and current charged projectile/explosion distinction. Inferno immediate primary is one native gas burst, not charge input.
- In native_plan28 1211-1216 and 1263-1307 use the already calculated attainable legal minimum (and current measured fraction) as candidate when meaningful and below current sample .35. Bound options with existing plan_native28 772-877 (currently compares first three); if necessary replace redundant middle sample or explicitly share optional budget, do not append an unreachable fourth candidate. No universal new fraction.
- Change tick lower-goal eligibility at 2105 to same legal/native forecast floor, not hardcoded .35, only when current legal timing, committed goal and native cost/effect forecast allow. Preserve can_finish_now and actual min hold.
- P1 Voidblast: use actual live marker and current valid geometry, preserve position-finder gate. P2 Inferno: evaluate lower charge only if native sustained window and per-pulse Peril/ramp/actual effect justify it. P3 Electrokinetic: native .6 stop/one-jump model, below .35 only if actual native time/scale allows. P4 Voidstrike: preserve correctly defaulted missing chain_time (zero), native projectile fire delay and current safety/tactical minimum.
- Keep cost guard and native quelling/manual charge recovery unchanged. R01-NATIVE-RECEIPT consumes typed release/payment/effect; no start-ACK treated as attack landed.

**Caller changes**
- SmartStaffPolicy.plan_native28 sees bounded legal candidate set, SmartStaffController.tick preserves exact current owner and release gate, _weapon_aim_profile and _staff_damage_forecast28 use current native mode; existing specialized fixture adapter exercises actual options.

**State invariants**
- No weakening native Peril safety, no fixed global charge threshold, no fabricated marker or effect. Native min hold, current observed fraction and current owner always win over forecast.
- No starvation of safety/manual/critical work from optional extra option; after release actual terminal not assumed from decision.

**Preserve**
- All existing adaptive/primary/secondary comparison, native cost/buff modifiers, manual charge handoff, vent/recovery, actual native marker, native Inferno stack and chain jump models.

**Regression risks**
- Replacing the working planner, universal low threshold, too-short Inferno channel, stale position-finder, treating channel as auto bullets, introducing fourth ignored option.

**Development completion**
- Each of four marks retains its correct native specialist path. Immediate mode and charged release accurately distinguished. Legal useful lower candidate considered within budget and exact safe current native conditions.

**Future acceptance**
- Later current tests for low/full/primary choices, Inferno burst vs stream, Voidblast missing/live marker and explosion, Electrokinetic actual channel and stop, Voidstrike legal early release with live cost. Manual/defense/equipment/Peril recovery and no false effect.

### R02-FLAME-VALUE - ADD / P2

Ordinary flamer has a native hip gas burst and sustained braced gas. SmartWeaponProfiles.damage_profile excludes gas and ordinary AoE profile has no flamer cone; generic weakspot target scoring does not reproduce native nil-zone/target-index gas semantics. Existing main Action.damage_template and current stream reach are valid and must be retained.

Affected identities: flamer_p1_m1. Original requirements: 3, 4, 6, 7, 23, 44, 47, 50. Dependencies: C02-CONTEXT, R01-NATIVE-RECEIPT, S03-BUDGET.

Source files and functions:
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartWeaponProfiles.lua`: damage_profile 11-26; weapon scoring 84-167,210-239.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingDamageAndWeakspots.lua`: _estimate_noncrit_damage 242-371; _staff_effect_forecast28 376-424; _staff_damage_forecast28 428-469.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingConfigurationAndContext.lua`: _capture_smart_targeting / _direct_local_context / _stock_targeting_context 316-376; _action_damage_profiles 638-650; _weapon_aim_profile 760-1000.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetEvaluation.lua`: target/zone and ray evaluation 931,1101.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetSelection.lua`: _choose_candidate 700-794,1348+.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAoEValue.lua`: profile 127-151.

**Existing state**
- Native current gas template and actual size/range, target-index and nil-zone native gas damage, existing conservative native effect forecast and optional target frontier.

**Required changes**
- Extend SmartWeaponProfiles.damage_profile to use native registered gas damage template for exact gas action, without overriding _action_damage_profiles or assuming hitscan profile. Select current burst vs continuous profile.
- In _estimate_noncrit_damage and current target evaluation pass native appropriate gas contact context (nil-zone, actual target-index assumptions conservatively bounded), not guaranteed headshot from aim direction. Use existing native damage helper and actual armor.
- Add ordinary flamer conservative cone opportunity to existing SmartAoEValue/profile and target comparison using native current gas size and reach already read in _weapon_aim_profile. Separate direct pulse forecast from conditional burn; reuse native-supported Inferno geometry pieces only when their contract truly matches. Do not invent stacks, all-target hits or server damage.
- Keep current braced pulse continuity; native shot/debit observation remains R01-NATIVE-RECEIPT, no new controller. Optional enumeration under S03-BUDGET.

**Caller changes**
- SmartAimingTargetEvaluation and TargetSelection use same current native gas snapshot and bounded cone estimate; ResponsiveTrigger existing admission/continuation unchanged.

**State invariants**
- Current native gas template and range required; unknown burn/target index conservative. No geometry cache crosses world/generation. No claimed actual hit from forecast.

**Preserve**
- Native hip single and braced auto, existing stream range, manual controls, specialist Inferno logic and correct native profile fallback for other weapons.

**Regression risks**
- Counting each pulse as multiple damage receipts, applying Inferno Peril or stack model to ammo flamer, universal weakspot bonus, excessive neighborhood scans.

**Development completion**
- Ordinary flamer direct/stream target value based on current native gas geometry, armor and supported effects; no other weapon profile regressions.

**Future acceptance**
- Later exact burst and stream field proof, one vs several targets, native armor/blocked/near/far cone, pulse ammo vs separate damage, brace/unbrace manual and stop, effect evidence from actual native server.

### N02-ACCURACY - EXTEND_EXISTING / P3

Veteran primary_offer 324-371 excludes native ammunition_usage !=1; settle_shot 282-313 equates spent and rounds. P1 Lasguns are native single emissions with nominal 2/3 ammo units, and charge Lasgun native costs are variable. This is an exact-cardinality omission, not permission for broad automatic firing.

Affected identities: lasgun_p1_m1, lasgun_p1_m2, lasgun_p1_m3, lasgun_p2_m1, lasgun_p2_m2. Original requirements: 31. Dependencies: R01-CHEM, F03-SETTLE, R01-BOLT-VALUE, R01-NATIVE-RECEIPT, C01-HOLD, C02-CONTEXT.

Source files and functions:
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/veteran_accuracy_finish.lua`: projection 150-161; settle_shot 282-313; API.primary_offer 324-371.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTriggerAndLedger.lua`: _legacy_release_owned18 69-84; _direct_enemy19 265-354; _maybe_auto_fire 384+; _trigger49_profile 482; native responsive context 513-663; shot_observed 717-733; burst_observed 734-741; press/hold/release 742-780.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/ResponsiveTrigger.lua`: native lifecycle 221-312.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput.lua`: charge_route 446-510; same_charge143 514-521; drain_tick 552-609; manual_handoff 618-644; tick 694-709,733-738,781-823,888-902.

**Existing state**
- Existing explicit opt-in, whole mission native stat and remaining ammo, one pending primary request, current exact supported native configuration, projection and settlement.

**Required changes**
- Represent expected native attack cardinality separately from actual ammo units spent. For exact eligible P1 Lasgun single native action one concluded attack can cost two/three units; read actual matched emission/debit/native fired/missed observation before retiring same token. Retain conservative upper bound for future misses and zero-ammo requirement.
- Do not admit unsupported zero-debit, unknown modifier or uncertain accuracy outcomes merely because nominal cost is positive; stop on disagreement without inventing hit. Preserve existing one-shot admission for ordinary supported single.
- For P2 charged Lasgun use existing charge owner only after exact opt-in token, legal charge/cancel, actual selected release/configuration and rounded native debit can settle one native attack. Until that exact source and current evidence contract is implemented, keep conservative exclusion rather than launching a second controller. No blanket opt-in for other classes or delegated missile.

**Caller changes**
- Existing ResponsiveTrigger and native input receipt owner provide one matched event, not per-pellet or per-ammo count. Veteran settle_shot consumes actual native stats and resource deltas; no next intended trigger until settlement.

**State invariants**
- Explicit opt-in, whole mission won/native difficulty/accuracy/remaining secondary zero, one intended trigger, no fabricated hit or miss; unknown resource/cardinality fail closed.

**Preserve**
- Existing supported single/burst/auto bounded cases, manual priority, native mission completion, conservative admission and native stats as authority.

**Regression risks**
- Treating 3 ammo as 3 attacks, projection too optimistic with zero cost, second trigger before settlement, charged cost prediction presented as actual.

**Development completion**
- Exact positive-debit supported single mode can be settled independent of ammo unit count; charged remains excluded unless same existing owner and actual proof contract satisfied.

**Future acceptance**
- Later native P1 mark debit vs 1 accuracy observation, modifier/crit/zero spend, exact single outcome, charged variable cost and stop/terminal if enabled, opt-out/manual/late join/failed mission, whole-mission native result.

### F03-SETTLE - EXTEND_EXISTING / P2

SmartAbilitiesPolicy.step 2208-2223 completes missile item route using missile_blast_seen and item_fire_observed before requiring same-pool resource_spent. Native backblast is not launch and exact launch is not necessarily same-pool debit/terminal.

Affected identities: missile_launcher. Original requirements: 14, 19, 20, 24, 27, 29, 50. Dependencies: C01-HOLD, C02-CONTEXT, F02-ASSAIL.

Source files and functions:
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua`: item missile policy 1155+; step 2208-2223.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua`: resource_spent18 2847-2851; missile_stage18 3404-3428; observation 4398,4420-4454,4490-4515.

**Existing state**
- Existing item_missile transaction, selected ability/slot/pool, charge/blast stage, item_fire_observed and resource_spent18, cancellation and return.

**Required changes**
- Retain exact native missile_stage18 charge -> backblast -> actual projectile action observation. Bind all stages and observed grenade_ability debit to same transaction and native action generation. Require actual payment before successful paid completion unless exact native no-spend mechanic is independently supported.
- In Policy.step missile branch do not finish from blast+fire alone; keep native terminal and return separately observed. Treat charge abort, committed blast, native launch, spend and native unwield/return as different phases. On disagreement hold unresolved rather than replaying or claiming cancellation.
- Use existing F/G writer and exact cancellation; no new SmartAiming secondary handler. Preserve native uninterruptible blast/launch and physical takeover.

**Caller changes**
- Coordinator observations and resource_spent18 supply same-pool proof to existing Policy.step. A03-FG adds exact full missile route and cancellation/payment assertions.

**State invariants**
- Correct ability identity and same grenade pool, exact owned action/context; no duplicate cast or payment; backblast not launch, launch not hit, return not spend.

**Preserve**
- Existing item missile target, charge/brace, native backblast/launch detection, safety and equipment return.

**Regression risks**
- False success before debit, double spend/trigger, treating backblast as cancelable before native chain when committed, ordinary secondary pool confusion.

**Development completion**
- Exact missile F/G native activation, charge/blast/launch and same-pool payment, native terminal/return; no action-only success.

**Future acceptance**
- Later exact direct/brace, abort before commitment, actual committed blast/launch, missing/wrong pool debit, native interruption and return, current exact ability full route.

### S03-BUDGET - EXTEND_EXISTING / P3

Additional optional per-config geometry, contact/twirl comparison, flame cone and Staff low candidate could compound existing independent budget. Parent shared cooperative deadline is not measured compliance.

Affected identities: dual_autopistols_p1_m1, dual_stubpistols_p1_m1, flamer_p1_m1, forcestaff_p1_m1, forcestaff_p2_m1, forcestaff_p3_m1, forcestaff_p4_m1, galvanic_rifle_p1_m1, ogryn_gauntlet_p1_m1, lasgun_p1_m1, lasgun_p1_m2, lasgun_p1_m3, lasgun_p2_m1, lasgun_p2_m2. Original requirements: 2, 4, 17, 26, 47. Dependencies: C02-CONTEXT, M01-POWER, F02-ASSAIL.

Source files and functions:
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatPerformanceBudget.lua`: tick / begin_optional 56-108; teardown 138.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetEvaluation.lua`: target/zone and ray evaluation 931,1101.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetSelection.lua`: _choose_candidate 700-794,1348+.
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua`: _ranged_special_timing25 1853-1958; _ranged_push_worthwhile 3411-3490; _request_ranged_push 3576+.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffController.lua`: native_plan28 1107-1315; manual_charge_handoff 1321-1361; tick 1423-2437; primary root acknowledgment 1467-1522; lower goal 2105; marker read 1038-1106.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffPolicy.lua`: can_finish_now 543-545; runtime_budget 602-672; resource_admission 690-709; native_chain_time30 760-771; plan_native28 772-877.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAoEValue.lua`: profile 127-151.

**Existing state**
- Core SmartCombatPerformanceBudget existing optional admission/deadline and current per-decision snapshots.

**Required changes**
- Route extra optional gas cone, contact/twirl and lower Staff candidate through parent remaining shared deadline. Reuse bounded scalar same-snapshot frontier only if generation/geometry/profile contract matches. Do not reuse damage across differing hand/special/charge modes.
- When optional budget exhausted retain existing valid ordinary decision or safe conservative fallback; never starve actual native receipt, manual input, protection, release/cancellation or required current context checks.

**Caller changes**
- Existing Aiming target selection/Staff planner and Defense optional value helpers consult parent budget, not new independent scheduler.

**State invariants**
- Same frame/generation only; no stale native object cache; critical work never throttled.

**Preserve**
- Parent shared 3 ms objective and current fallback, all safety/manual.

**Regression risks**
- More optional work increases starvation, stale cache, silently skipped required native release.

**Development completion**
- New optional work shares one existing budget and preserves current critical work and fallback.

**Future acceptance**
- Later equal-work/current benchmark and profiling/determinism acceptance under existing gates. No measured claim.

### A02-FIRE - EXTEND_EXISTING / P0-ACCEPTANCE

398 historical positions in this batch have 171 distinct selected join keys. Parent report accepts any matching current controlled PASS and can reuse one marker. Native classifications in Inferno primary and Electrokinetic channel also require explicit typed crosswalk, not arbitrary generic marker reuse.

Affected identities: dual_autopistols_p1_m1, dual_stubpistols_p1_m1, flamer_p1_m1, forcestaff_p1_m1, forcestaff_p2_m1, forcestaff_p3_m1, forcestaff_p4_m1, galvanic_rifle_p1_m1, ogryn_gauntlet_p1_m1, lasgun_p1_m1, lasgun_p1_m2, lasgun_p1_m3, lasgun_p2_m1, lasgun_p2_m2. Original requirements: 3, 7, 50. Dependencies: R01-NATIVE-RECEIPT, A04-JIT.

Source files and functions:
- `validation/current_acceptance18.py`: main 265-337; report 456-498,552,573-612.
- `validation/harness/ranged_scope18.py`: execution_case 19-73; run 75-103,117-138.
- `validation/harness/direct.py`: inventory 41-72.
- `validation/harness/test_native_ranged143.lua`: push_scope 354; native Gauntlet special_lifecycle 1394-1474; existing responsive, charge and special adapters.
- `validation/harness/native_projection/specialized/test_native_ranged143.lua`: existing specialized Staff adapter and native observation cases.
- `validation/harness/staff_override18.lua`: existing manual/native equipment guard adapter.

**Existing state**
- Original fire CSV and raw current case receipt, selected key, normalized parent distinct occurrence accounting.

**Required changes**
- Extend existing A02 occurrence consumer to all exact 398 historical positions and 171 groups in inventory delta. Preserve original ordinal and every row field. Track current distinct event identity and consume once per required occurrence. No reuse across cases, configs, actions, or unrelated fields.
- Use typed native current evidence from R01-NATIVE-RECEIPT (pulse/projectile/explosion/channel/ordinary hitscan) and current exact source/harness/run metadata. Current start/context values identify current generation; do not equal historical timestamps.
- Explicit crosswalk for Inferno immediate primary historical charged tag and Electrokinetic historical auto channel. Preserve historical keys/cardinality and document actual native current family. No fake configuration index, repeated event or server hit.
- Dual Stub special indices: preserve historical observations; if actual native selection cannot reproduce a recorded index, keep the position NOT_VERIFIED with exact current evidence, never fabricate index or infer it from config count.

**Caller changes**
- Current report uses normalized raw evidence consumer; existing responsive/specialized fixtures add exact typed raw observations and sufficient distinct occurrences. Missing registration added only in existing harness.

**State invariants**
- Original 2286 historical positions immutable, current distinct evidence identity, exact ordinal and scenario/action/config; current native semantics crosswalk explicit and auditable.
- No historical PASS transfer, no generic action-start receipt as emission.

**Preserve**
- Parent A02 and all old definitions, raw logs, current-only workflow, exact gate accounting.

**Regression risks**
- Counting one observation repeatedly, removing old mislabeled rows, treating channel duration as shot count, fake special index.

**Development completion**
- All 398 positions map to precise current case and distinct evidence requirement; every missing/failed position remains individually truthful.

**Future acceptance**
- Later authorized current run with repeated keys, one-vs-many count rejection, wrong mode/ordinal and special configuration, typed native fire observations and exact candidate receipts.

### A03-FG - EXTEND_EXISTING / P4

Missile full-route is absent from direct.inventory registrations; ordinary matrix non-secondary exclusion is correct but not native F/G coverage.

Affected identities: missile_launcher. Original requirements: 14, 19, 20, 29, 50. Dependencies: F03-SETTLE, N01-PENANCE, A02-FIRE, A04-JIT, F04-DISCHARGE, F04-DOCTRINE, F04-WHISTLE, F04-BASE-SKULL.

Source files and functions:
- `validation/current_acceptance18.py`: main 265-337; report 456-498,552,573-612.
- `validation/harness/ranged_scope18.py`: execution_case 19-73; run 75-103,117-138.
- `validation/harness/direct.py`: inventory 41-72.
- `validation/harness/test_native_ranged143.lua`: push_scope 354; native Gauntlet special_lifecycle 1394-1474; existing responsive, charge and special adapters.
- `validation/harness/native_projection/specialized/test_native_ranged143.lua`: existing specialized Staff adapter and native observation cases.
- `validation/harness/staff_override18.lua`: existing manual/native equipment guard adapter.
- `validation/harness/test_fg16.lua`: existing F/G native item adapters and full-route registry; extend exact missile case.

**Existing state**
- Original 56 F/G historical identities and existing exact case registry; native missile stage/payment and return.

**Required changes**
- Register exact fg18_full_broker_grenade_ability_broker_missile_launcher in existing F/G harness and direct.inventory. Use current coordinator/policy fixture with actual native stage and resource semantics.
- Assert direct and brace charge admission, pre-commit abort, committed blast, matching actual projectile, same grenade ability pool spend, native terminal and return; reject wrong phase/pool, manual takeover and fabricated launch from blast.
- Keep 24 ordinary missile matrix rows under separate authenticated non-secondary proof. F/G case does not silently replace ordinary matrix field.

**Caller changes**
- Existing current_acceptance18 report full-route registry and direct.inventory pick exact named case, same raw receipt model as existing F/G.

**State invariants**
- 56 historic full routes and extra delegated/inactive scope unchanged; no second framework or input owner.

**Preserve**
- Current F/G cases, existing private packaging and current-only raw evidence.

**Regression risks**
- Generic action-only case promoted to full route; confusing grenade pool and magazine; dropping 24 historical positions.

**Development completion**
- Exact registered native missile full route with typed assertions and no synthetic PASS.

**Future acceptance**
- Later authorized exact current case, raw native effect/payment and live evidence as required.

### A05-MATRIX - EXTEND_EXISTING / P4

360 exact matrix fields include native absence/scope proof, existing registered and unregistered mappings. Current report can prioritize generic direct PASS or omit current authenticated absence proof. Existing specialized and responsive adapters must supply field-specific assertions.

Affected identities: dual_autopistols_p1_m1, missile_launcher, dual_stubpistols_p1_m1, flamer_p1_m1, forcestaff_p1_m1, forcestaff_p2_m1, forcestaff_p3_m1, forcestaff_p4_m1, galvanic_rifle_p1_m1, ogryn_gauntlet_p1_m1, lasgun_p1_m1, lasgun_p1_m2, lasgun_p1_m3, lasgun_p2_m1, lasgun_p2_m2. Original requirements: 3, 8, 12, 42, 44, 46, 47, 50. Dependencies: A02-FIRE, A04-JIT, A03-FG, R01-CONTACT, R01-NATIVE-RECEIPT, R01-HITSCAN-GEOMETRY, R02-STAFF.

Source files and functions:
- `validation/current_acceptance18.py`: main 265-337; report 456-498,552,573-612.
- `validation/harness/ranged_scope18.py`: execution_case 19-73; run 75-103,117-138.
- `validation/harness/direct.py`: inventory 41-72.
- `validation/harness/test_native_ranged143.lua`: push_scope 354; native Gauntlet special_lifecycle 1394-1474; existing responsive, charge and special adapters.
- `validation/harness/native_projection/specialized/test_native_ranged143.lua`: existing specialized Staff adapter and native observation cases.
- `validation/harness/staff_override18.lua`: existing manual/native equipment guard adapter.

**Existing state**
- Original CURRENT_MATRIX_CASES_143.csv and existing direct/ranged current-only normalization, native proof/witness ingestion.

**Required changes**
- Use inventory delta exact 360 original ordinals and fields. Existing mapped cases still require field-specific proof; add exact proposed case/registration where missing, no inferred PASS from current registration.
- For absent native modes require current authenticated native graph/handling proof per position. Dual Autopistols native finite single/burst absent; Dual Stub and Gauntlet no auto/burst; flamer gas burst is one emission; Staff P1/P4 auto absent and all Staff finite burst absent, while P3 native_auto maps to typed channel and P2 native_single maps actual primary. Native Peril, ADS, reload and utility semantics retained.
- All 24 missile ordinary positions require scoped native non-secondary proof based on exact current source. Preserve actual ability lifecycle NOT_VERIFIED until A03/F03 evidence. Do not assert no missile native action.
- Use existing specialized Staff fixture for adaptive/vent/typed charge, manual override adapter, native generation/rejection; special held sweep existing responsive family. Charged Lasguns use existing charge routes, legal reload and actual native release. Extend normal responsive Gauntlet reload/hard override/empty fields, actual ADS proof, Flamer/Galvanic special.
- Add specific assertions from each field record, including additional_required_cases, not arbitrary renamed generic fixture. Normalize both direct and resumed receipts through same exact field proof evaluator. A02 uses separate raw distinct event accounting.

**Caller changes**
- current_acceptance18 report and ranged_scope18 execution_case use exact mapping, direct.inventory registers missing case in existing suites. Preserve field-level result and authenticated absence provenance.

**State invariants**
- 1560 ranged/1846 melee positions unchanged; no native absence from missing registration; no generic PASS; exact source and current evidence identity.

**Preserve**
- All 19 historical required offline gate definitions, current-only no-baseline and exact current raw logs, original matrix definitions.

**Regression risks**
- False PASS from root for ADS/special/charge, ordinary secondary excluded rows deleted, fixture aliases without exact assertions.

**Development completion**
- All assigned matrix fields have original ordinal, explicit source-backed mapping or proof plan and independently auditable expected assertions. Actual status remains NOT_ATTEMPTED/NOT_VERIFIED.

**Future acceptance**
- Later authorized exact native/controlled and live proof, missing or malformed proof rejected, exact gate report preserves all denominators and outcomes.

## 6. Acceptance accounting and limits

Parent A02 and A05 remain exact-current-only. Original gate definitions are retained; A04 actual LuaJIT prerequisite still mandatory in later authorized acceptance. No fixture execution is part of this batch. Matrix field proof uses shared normalized direct/resumed receipts with authenticated native absence where applicable. Native source absence does not mean accepted current proof. Missile non-secondary proof preserves ordinary scope and requires independent exact F/G route.

Original registrations read as static JSON + direct.inventory source only. All 398 historical reference rows preserved by original CSV line/data ordinal and key multiplicity; no historical proof transferred. Where native class correction changes family/cadence label, use an explicit audited crosswalk preserving original key and one distinct current occurrence.

Audit limitations:
- Static source dispositions concern assigned current native/production contracts only. Actual runtime behavior, hit/effect outcomes, accuracy, exact compiled LuaJIT limits, timing and memory are not proven. No current controlled/live receipt executed.
- Canonical production hash is carried from the original FINAL queue; it was not recomputed. Cited source file bytes independently compared against original ZIP. Native pin used as supplied; no independent external backend/native provenance asserted.
- Matrix absence and non-secondary scope are source-supported proposed proof dispositions, not accepted evidence. Existing registration does not prove fixture assertions; proposed exact cases and additions remain implementation work.
- Historical Inferno and Electrokinetic semantic crosswalks are explicit proposals requiring current independent typed receipts. Native Dual Stub special index selection must actually be observed; historical position cannot be treated as reproduced merely because a config array contains it.
- N02 charged Lasgun expansion remains conditional on same-owner exact single native attack, actual rounded payment and actual stat cardinality; exclusion is preserved until source implementation and independent evidence satisfy this, no claim of currently complete charged penance.
- No general re-audit of other identities or all engine branches. Original unresolved historical memory/mission/backend and native shutdown attribution remain unchanged. No general new weapon behavior inferred from this batch.

## 7. Handoff and workflow

No general re-audit; 15 assigned, 15 inspected, 15 source dispositions resolved, 0 remaining assigned source-investigation omissions. Runtime/independent evidence remains unexecuted. Use latest actual branch/local work. P0 corrections first, preserve prior MELEE and RANGED_01 work. After every coherent production change update CURRENT_SCOPE_143.json and WORK_STATE.md, commit and immediately push to smartfamily-143-b18, then next change; preserve in AGENTS.md. Separate acceptance infrastructure commits. No validation execution before or after commit/push. Keep authorized final private complete packaging exception only. No B19, no historical baseline, no release approval.

### Cited source verification manifest

| Path | SHA-256 (exact ZIP bytes) |
|---|---|
| `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/veteran_accuracy_finish.lua` | `f0ceab9daa685976d8334c0e9b0ae701d86792dbc73f12a2f5c895332ba95860` |
| `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua` | `5ed4c9e5dec238d19b7c449006ff3987609f897a3fa592364be2ce4e29411517` |
| `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua` | `a9cb61bf5adf3101edbe489b4f91af518cfc051d392ea00be1cd6b7213f88b61` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/ResponsiveTrigger.lua` | `0e40e13f1f89db711f5df51054453fcb7ad90aa9c66656d4b2833961905eaa3d` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingConfigurationAndContext.lua` | `d419034bae07c6e8b727e978c734e856b5479a3a3af7c621cc124d62ffadb66c` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingDamageAndWeakspots.lua` | `040a511822e19ba8501fa82e9d2d56e7259f57ebabe022c9a699c9e575c2aeb6` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput.lua` | `b6f96d9a2d0e57c5bd887efd9e15e514db9878b33d75b5de94d44ea974a7a22c` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua` | `e989114d1ab0ee62eff1bc2e26cae87b3a951f887985d6b0e2e8809a51ea722c` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetEvaluation.lua` | `5b66a6487c57506057dfb8e45630cfd7018283e939b3c446abdf6c3deb4844e1` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetSelection.lua` | `d47d837648a77ca1a52fd3b477c2b3b22f061fa41cd2b91ec0d801ab045f7154` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTriggerAndLedger.lua` | `8e7f5c8566f7a2186810bb32672aeda95b423277ef33e9f38ae57f6c13a13c55` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingWeaponAndVisibility.lua` | `3fa897c8987d2f37eac30daee54a5f71ecd0bf6f6d1886d3a4e06735d7e4c856` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAoEValue.lua` | `7ec72a6df0c4b7ceb2d0e81f484f84f33876c343969f16100c7fedaf4128569c` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua` | `3f4fbf9473f02c8c6babf0ac23bef5d13f2420417d0e3d43522e7fdaa1b36da1` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffController.lua` | `397e53cdb2833085d2cf0dd176099039b4b731b485de7b6cdeb12867e3beded8` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffPolicy.lua` | `42fd741dc143635bc21b815e04c87343e45a902da9a4c1f77295cc5a924de095` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartWeaponProfiles.lua` | `83dfb992c3337031602e444861567590fe56f3f7349f5ea4b1645769a2c3541a` |
| `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua` | `c3acef350cf1fbb6df39b943f8499209b31e585620a937e13c0ea3b801e06d8d` |
| `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatPerformanceBudget.lua` | `1fc26803815eb840113bfbf125bd78044b309e800dca0743c82ee96c1a916fc4` |
| `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua` | `7d1e496720ca4879024ffbe6c423a08abf4b48b7b4ee249b77150942676720ed` |
| `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua` | `17aeef64efb4b2a1304c7c24f2712fce9a636d6490d7c762ec01273edb76fc19` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/smart_targeting/player_unit_smart_targeting_extension.lua` | `1622d16ac477aeb3358a0907d33ff770259cbb0938fb1937a51e62b761db4258` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_chain_lightning.lua` | `8311e5aae9cf6d247d696275bd309f0ad9754904473e6f1bce3b5a87aa9f0077` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_charge_ammo.lua` | `cfd4c18be5c6afa9b7179096a597b35fa038839ab935517c22644e6323a17206` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_flamer_gas.lua` | `5dbd07c407f7922a7d2e480c86b2df3806969c3086b72607853778645da560e0` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_flamer_gas_burst.lua` | `7488f699ed2d68070503376f2ed224a9562e41cac951ae25a45afaab41772dca` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_melee_explosive.lua` | `7c4764f2cc137654b4630d1a782fdd1d24b43ab8900d47eab8076da0151d9046` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_push.lua` | `14b9f03555b2718ee22ee4f1f7d490c529413beca128709bbf7cd4e8958b0513` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot.lua` | `079465269ad3014b8fb25174b0c3b75de52523a17c08ed302fdccfb66206b4f7` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot_projectile.lua` | `34cc4485e869485eb11d169f45525cb2ef03f440963baa7eb15d84308a8d7df2` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_spawn_projectile.lua` | `45b7d7a96f20db0c58cb6fb570a8bd70b83b1d6592886a24225e36eeb27943b1` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_trigger_explosion.lua` | `265daad6623603268beaf014c960ca4f96edd67d3552d6b9ef6f0abdaa5437e7` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_weapon_shout.lua` | `8e04a295a8811145696389142a96eb1526b6d48942c49a04c112ceac5c0de117` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/foundation/managers/world/world_manager.lua` | `0bc687cee7966b43e950959c18f6f8bd8fa88d9f0ba3042c707e9c2f0b43c93a` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua` | `ad839224bf8b7c946f6647a9a2d0927e39daf388ced8ea9f0601c70205d1b50b` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua` | `c8141bd2ab9ee7589e48d5118d5993f2c5845a732477e1236e633fab0a0204af` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_charge_templates.lua` | `781af55855ec0b9e0483dd2bee266c3c03856c9708daac3067835db5b9c57055` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` | `fb765b8205548fd7f5ea793e44b2e094e822e8ffa68e301c669f3d4c1b0de48f` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/base_template_settings.lua` | `971db808135ac83fd81e36f5c7f91dd4f04215404343b40b1dd0ab05d8caf89f` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/dual_autopistols/dual_autopistols_p1_m1.lua` | `ba8c40838b67e6ac8e62583aa0ca6cdf8897be9b63e06024f89a899f03d02ad8` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/dual_autopistols/settings_templates/dual_autopistol_damage_profile_templates.lua` | `9f2a1d3d7abe95ab1f0fb08cccba4b86d2d67b6bc1d2291dff51b27fc4a6d2f5` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/dual_autopistols/settings_templates/dual_autopistol_hitscan_templates.lua` | `29025fea1bd8ae5c7e631a9fe798c6a47fbaff437a33abade9aee880554f792b` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/dual_stub_pistols/dual_stubpistols_p1_m1.lua` | `4d60d32e0abe30b766040e4d19abf21cb0caf4c4eb2cade20a152de9068aeef5` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/dual_stub_pistols/settings_templates/dual_stub_pistols_damage_profile_templates.lua` | `64d489a05aaaf402ccf2ec7803eb1b92e72753cd413cd0c2ae119a4a2d494548` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/dual_stub_pistols/settings_templates/dual_stub_pistols_hitscan_templates.lua` | `1a5efe301b28425e93598fe487b42e3a12a82bec3ba73bfda1da4cdc7ff949a0` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/flamers/flamer_p1_m1.lua` | `48dcfd2a0619aab9d0ca2b0fcd148b33991b86abb0fa13704b96fe4776d3a58d` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_staffs/forcestaff_p1_m1.lua` | `900e15f99ffbb9af2213d13897d7644381eb2f10820ba69344079f5656e89bb9` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_staffs/forcestaff_p2_m1.lua` | `4b43568b5ccc15e7b4dd84571cb81a3e8b9d9465ee9faa281e804f8286312af2` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_staffs/forcestaff_p3_m1.lua` | `f9c086594d6f86db779c999384bbe23632d04d9f5b2f745b3868d43d8d30812e` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_staffs/forcestaff_p4_m1.lua` | `8d878ceece82ecc03ad8a09d4b6f239f6fc19ec54aaa242148a7e5758ced3781` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/galvanic_rifle/galvanic_rifle_p1_m1.lua` | `1b1dd8cf8b0498f87524be6dc8b7faf300be51ac0db362504507f2d784116094` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/galvanic_rifle/settings_templates/galvanic_rifle_damage_profile_templates.lua` | `a669087302c213badc9825264fceea33d72e140adf5abe4970497a1dbe7afd17` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/galvanic_rifle/settings_templates/galvanic_rifle_hitscan_templates.lua` | `99902cae63076121b281a589dccac729158539e10064c360b0a91ce02f2e1634` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenadier_gauntlets/ogryn_gauntlet_p1_m1.lua` | `3ea449a17e2c30abe1d2ec4ea6df944ba51eae14f6b313e7b649cae455a05121` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/lasgun_p1_m1.lua` | `098e420d50dd66f2d776592550841b403226a6d504aeeda5160b0b1f8e1688a8` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/lasgun_p1_m2.lua` | `9da106d208b0663961a0f3865c9de4faa42f7ad2ee63cfe13912073b9949e0ef` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/lasgun_p1_m3.lua` | `a183682475263bd8fd590b3ddcff88c43cdd4031fd2640ad3bfee5f4eadbb623` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/lasgun_p2_m1.lua` | `238e74eb1e2383da6a1e075e3d8a95653c0a00be1197dbadb4f3a003a700eeea` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/lasgun_p2_m2.lua` | `bf0d1fa730fe6d8de1b10d71cdcddc6d124faa0185d794324a688b63fa507bd6` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/settings_templates/lasgun_damage_profile_templates.lua` | `aeca0495d84f0148a6453008812b4c94e54c998b57fbdd24f311fb471c303d9b` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/settings_templates/lasgun_hitscan_templates.lua` | `76a3cb52136c6bb92cdf128d70e2c31bc0b62f1d3c16a46aeb00ad7228a982c5` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/missile_launchers/missile_launcher.lua` | `2b7bd3cabbf850be6399f9cb2459c78cef10b14784c2557e97899b71138c1e9d` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_templates.lua` | `5694a180ae752a777368cbed441a1dd76fc457a4bfbe8cc1c0e3a760d08f0feb` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/flamer_gas_templates.lua` | `945229fe2c2f0ab64d47822620d77afac246b9ec65575d2399cd9cb69cfb8aa9` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` | `8ecb2ff88c784e4988f08b5a85bfb9b818b5b1dd92cf64b0a0c869340f033813` |
| `validation/CURRENT_MATRIX_CASES_143.csv` | `3a8878c5d183789f4f0675acbc79ee6291e3795edc5412253ac9e8f42a0a3f23` |
| `validation/NATIVE_FIRE_MODE_MATRIX_143.csv` | `7bd76d9c8b02946bc1c9ac41d1570ce5816c763717e4f9956e9829c0448d03e2` |
| `validation/NON_SECONDARY_SLOT_PROOF_143.json` | `3708fa09c7f567a178743e41ad48975196ffbfb43231825478a170f90dbd5996` |
| `validation/RELEASE_GATE_143.csv` | `38f204c55dc891eb25a41c3cde5592a4f8ad32eea519452e2e8d0a63fb744629` |
| `validation/current_acceptance18.py` | `580f3822dd382a4a2b2bf1e4893853e558118402b7943bdfd673571c781ed191` |
| `validation/evidence_b18/EXTRA_INVENTORY_143.json` | `efebe5318389a96beb4acbb1d741e313a6e6453fe4ba8d1de133206a1e1c1906` |
| `validation/evidence_b18/PENDING_SCOPE_143.json` | `f17fdbc6bd252b1ce5bf100d9dba334829e15e6a34b111e7b07cd5a4ebc6a941` |
| `validation/harness/B16_EXPECTED_CASES_143.json` | `615a82f9d61b45ecf5797e1a1cd52b9f185aa9223fce33c9f169a43f674f5f4c` |
| `validation/harness/direct.py` | `5d1ac16612ee213d7ccfe783d5e441c34471bcf21e309edcef2524faed64d979` |
| `validation/harness/native_projection/specialized/test_native_ranged143.lua` | `dadb364742da6e9c70fbe218993a4a6425b9dcde16e933c41c995b2f9054c317` |
| `validation/harness/ranged_scope18.py` | `c16e8c056fc530068a8881f767f9b27622b8a74aabbb78b0f1e47ee6853e662d` |
| `validation/harness/staff_override18.lua` | `160adc663801d6d7ea5672808e5d7df17f0c39aab5d6f83709e32d2cc9aaafc1` |
| `validation/harness/test_fg16.lua` | `6fda874645aeba0d5c9ce8c162b45fd09af2898c3363454ca2aedf0087b5c812` |
| `validation/harness/test_native_ranged143.lua` | `43b12c52758c3f813683412b1cab01bacd5ff7c39526b0a945c7669d94e5b907` |
