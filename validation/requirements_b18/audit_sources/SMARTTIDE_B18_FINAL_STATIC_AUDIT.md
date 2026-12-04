# SMART FAMILY 1.4.3 B18 - FINAL STATIC AUDIT CLOSURE

MODE=FINAL_STATIC_AUDIT_CLOSURE | PRODUCTION_MODIFICATION_AUTHORIZED=NO | EXECUTABLE_VALIDATION_AUTHORIZED=NO | HISTORICAL_BASELINE_REQUIRED=NO | GITHUB_ACCESS_REQUIRED=NO | RELEASE_APPROVED=NO

Checkpoint 0412-02, branch smartfamily-143-b18, build R9_SMM_143_FIX_B18. This is a consolidated handoff, not a reset target. The companion FINAL inventory and FINAL work queue are normative for record dispositions and exact proposed edits. The retained checkpoint evidence below is included to avoid requiring earlier reports. **Closure is not exhaustive.** Explicit source omissions remain; none are represented as external blockers or implementation-complete. No candidate code, native DLL, tests, harness, compilation or validation executed; no production changes. All source reads and report generation were independent text/data operations.

## A. Closure accounting and authoritative dispositions


| Category | Prior disposition | Count |
|---|---|---:|
| MELEE | SHARED_PATH_PRESENT_NO_NEW_MARK_DEFECT_ESTABLISHED | 58 |
| MELEE | PARTIAL_SPECIALIST_MODEL | 13 |
| RANGED | FAMILY_REVIEW_CANDIDATE_NO_SPECIFIC_MARK_DEFECT_ESTABLISHED | 29 |
| RANGED | SHARED_PATH_PRESENT_NO_NEW_MARK_DEFECT_ESTABLISHED | 29 |
| RANGED | PARTIAL_SPECIALIST_MODEL | 7 |
| FG_HISTORICAL | PARTIAL_OR_FAMILY_REVIEW | 35 |
| FG_HISTORICAL | SHARED_SETTLEMENT_PRESENT_NO_SPECIFIC_PRODUCTION_DEFECT_ISOLATED | 21 |
| FG_DELEGATED | DELEGATED_OWNER_PRESENT_ROUTE_REVIEW_INCOMPLETE | 6 |
| FG_INACTIVE | INACTIVE_NATIVE_PLACEHOLDER | 1 |

| Category | Closure disposition | Count |
|---|---|---:|
| MELEE | SOURCE_INVESTIGATION_INCOMPLETE | 58 |
| MELEE | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | 13 |
| RANGED | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | 33 |
| RANGED | IMPLEMENTED_AWAITING_VALIDATION | 29 |
| RANGED | REVIEWED_NO_CHANGE | 2 |
| RANGED | EXTERNALLY_BLOCKED | 1 |
| FG_HISTORICAL | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | 6 |
| FG_HISTORICAL | SOURCE_INVESTIGATION_INCOMPLETE | 28 |
| FG_HISTORICAL | ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED | 20 |
| FG_HISTORICAL | IMPLEMENTED_AWAITING_VALIDATION | 2 |
| FG_DELEGATED | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | 5 |
| FG_DELEGATED | SOURCE_INVESTIGATION_INCOMPLETE | 1 |
| FG_INACTIVE | REVIEWED_NO_CHANGE | 1 |

Preserved 199 positions. 87 records have an explicit uninspected-source note, including records with a separately verified supported subpath or settlement. The CSV verified_subpath_disposition preserves that narrower finding, while closure_status remains incomplete. 29 contact candidates inspected against their actual contact declarations and common admission/value implementation. 110 unmapped matrix positions accounted individually as proposed fixture/absence dispositions, not executed or registered. 54 missing exact full-route registrations mapped to existing fixture families with proposed additional assertions. 12/12 additional lexical candidates confirmed; 32 total queue units including review/evidence-only units. See JSON for exact source paths, unit dependencies, and separate omissions. A field-level fixture disposition is not actual acceptance. A confirmed production change does not establish that all other branches of that mark are complete.

## B. Retained independently verified checkpoint findings and original requirement accounting

The following retained material preserves the earlier source findings and all 50 original requirements. Historical labels in this section are translated to the mandatory closure vocabulary; where the prior classification described only a broad suspicion, the final inventory/queue and explicit omission register take precedence. No requirement is promoted solely because an owner or fixture exists.

## 1. Identity, evidence and coverage
The supplied ZIP was extracted into an isolated workspace. Independent data-reading scripts hashed exact bytes, read the ledger and fixture inventories, extracted literal native tables, and inspected source paths. Candidate Lua/Python, LuaJIT, syntax checks, harness, profiling, benchmarks, determinism, native DLLs and game were not executed. No candidate file was edited. No historical baseline was reconstructed, no GitHub access used. No release approval.
| Identity | Independently observed | Tracked/expected |
|---|---|---|
| Archive SHA-256 | 22a8dfc0f35ae99295d2bf9e3ca8f6f84207a9c8f2153ba16aeb09725739934e | Expected 22a8dfc0f35ae99295d2bf9e3ca8f6f84207a9c8f2153ba16aeb09725739934e - match |
| ZIP entries | 27947 files, 2180 directory entries | ZIP comment f4d835a691fd1af0cab84dc1f881fe127236c8c5; ancestry not established |
| Canonical production | ef2ae1a193d43c48b8bbca940a179e027a05eb92ba25c9ccc00487b783785356 | f90f2e94201f51a15bdd39747b62a0f5b490bff35f156aaeb857b3eae334705b - stale |
| Harness | 107c2950e6be607f44795a1c557b543c2236d98e95521d50f77fc8d01d84a5ea | db46a37b83eb699a3a2842e31e62dc1f0fcd3c298e9f5a6f534dc82679214dac - stale |
| Raw install | ac645129a31e7e4148c6cd97cd0e98228a1d0be4a01eae5106f59c1772eacf2d | 694ac712fea25b79386077fcbce47cc71901d27bad6fa54079ccc60fe80d3647 - stale |
| Native manifest | 9099a94a27b56a348fbac4c7e70ed88d83edda6f1743e1ea1d630819a5b05855 | 10556 declared, 10556 actual; exact match=True |
| Simple Assets | 40 files, 19 Lua, DLL 6537976 bytes | All dependency path/hash pairs match=True; immediately before Information Overload |
| Install manifest | 11 changed file hashes | Tracked manifest is stale, not dependency corruption |

Canonical source identity was recomputed using the existing documented ordered path/hash scheme, including the line-2 BetterInventory marker exclusion. Hash agreement authenticates the supplied bytes against the supplied manifest, not independently the original upstream native or Simple Assets archive. Current tracked identity commit is not independently checked. Correct packaging after implementation, not a source revert. Actual manifest differences:
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua`
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTriggerAndLedger.lua`
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingWeaponSwitch.lua`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_01.lua`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_03.lua`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatThreatConfig_02.lua`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatThreatEvidence_02.lua`
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseBursterWindow27.lua`
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua`

### 1.1 Coverage accounting and confidence
| Area | Count / scope | Evidence boundary |
|---|---|---|
| Original requirement ledger | 50 groups | Every original requirement disposition below; no runtime result |
| Weapon positions | 71 melee + 65 ranged = 136 | Per-mark literal native action/condition/input/chain/resource inventory, production path, field fixture map |
| Native weapon files indexed | 392 | 392 paths indexed; direct extraction for 136 inventory templates, not every native template analyzed behaviorally |
| Direct action declarations | 1901 | Literal table blocks; native dynamic clones/generator conditions not executed |
| Literal chain edges | 5945 | Text inventory only; conditional/dynamic edges and native admission require actual contract |
| F/G | 56 historical + 6 delegated + 1 inactive = 63 | Individual native definition/action/generator and production family record; quick actions use current weapon base action |
| All CSV positions | 199 | No collapsed marks; no invented backend aliases |
| Acceptance matrices | 1846 melee / 1560 ranged | 1808/1210 mapped; 38/240 native absence; 110 ranged unmapped |
| Fire reference | 2286 rows / 804 semantic keys | Maximum required multiplicity 20; distinct current observations not run |
| Full route F/G | 2/56 exact registered | 54 unregistered; four historical contract rows separate |
| Lexical scan | 623 project-owned Lua and 26 harness Lua/Python files; 5832 local function declarations | Raw identifier scan plus focused lexical review; dynamic reachability not decided by name count |
| Change units | 21 (prior queue) | Confirmed gaps, conditional review units, separate validation/packaging; not 21 mandatory production edits |

CSV columns are intentionally verbose: literal branches/edges and their line positions, condition source, resource/effect symbols, native references, current production path, source-specific omission or review boundary, acceptance fields and exact fixture IDs. A native declaration is not proof of actual availability; an unresolved or candidate family is not a confirmed defect. The CSV is UTF-8 with BOM for practical opening and quoted multiline-safe records. For generated templates the base generator is cited and overrides retained; quick knife/flash have injected native actions rather than a standalone weapon template. `native_literal_edges` lists literal source edges only, not a runtime legality proof.

## 2. Independent reconciliation of C01-C03 through A01-A05
| Finding | Retained second-pass classification | Verified correction / extension |
|---|---|---|
| C01 | CONFIRMED_WITH_ADDITIONAL_DETAILS | Physical early return plus the subsequent hard override deadline both bypass the existing cancellation writer. Merely keeping old request fails because the epoch is advanced. C01-HOLD. |
| C02 | CONFIRMED_WITH_ADDITIONAL_DETAILS | All raw targeting-extension consumers need current registration/world proof, not only _physics_world; camera and ADS/stock target readers also cross callbacks. Reset/disable/unload gap real. C02-CONTEXT. |
| C03 | REQUIRES_EXTERNAL_EVIDENCE | RuntimeFix2 log and dump not part of supplied inputs. First report describes separate shutdown access violation; cannot independently authenticate this historical log or infer a module/heap cause. No production change from attribution. |
| M01 | CONFIRMED_WITH_ADDITIONAL_DETAILS | Native explicit classes and action-specific transitions narrow and broaden work: four charging marks, three explicit explosive classes, cooldown class, abort and disorientation semantics; Arc and Transonic already modeled. M01-POWER. |
| M02 | CONFIRMED | Both Shivs use exact one-contact lethal alternative only. Native nonlethal opportunity not compared; client RPC attribution boundary retained. M02-SHIVS. |
| R01 | CONFIRMED_WITH_ADDITIONAL_DETAILS | Shell-specific comparison; Gauntlet, Needle chemical toggle and exact Dual Stubpistol selected configuration are concrete separate native cases. Utility toggles not offensive gaps. R01-CHEM / R01-CONTACT. |
| R02 | ALREADY_IMPLEMENTED | Four Staff native action graphs and adaptive controller/policy already present. No additional universal or variant-specific threshold defect proven. Review only with demonstrated missing native option. R02-STAFF. |
| F01 | PARTIALLY_SUPPORTED | Current regenerating/finite/talent and stance paths are substantive; family-specific missing effect-window comparison can be addressed, but source cannot establish overconservation rate or all family deficiencies. F01-ECONOMY. |
| F02 | CONFIRMED_WITH_ADDITIONAL_DETAILS | Nearest-only LOS and unpropagated reserve cap directly visible; compare possible/needed and downstream detail budget. Retarget remains estimate. F02-ASSAIL. |
| F03 | CONFIRMED_WITH_ADDITIONAL_DETAILS | Name+delay generic observe and weaker channel/missile completion; dedicated shield/throw/deployment/syringe/quick paths must not be mislabeled uniformly broken. F03-SETTLE. |
| N01 | CONFIRMED_WITH_ADDITIONAL_DETAILS | Actual companion controller owners identified. Correction: flame native stat name says kills but hook counts unique hits, verified in native BT node. N01-PENANCE. |
| N02 | CONFIRMED | Supported exact routes already admitted; additional pellet burst/selected config conditional on native correlation, not unconditional scope completion. N02-ACCURACY. |
| S01 | REQUIRES_EXTERNAL_EVIDENCE | Static partition and loader/splash corrections present; exact LuaJIT headroom and native loader compatibility unprovable without authorized external execution. S01-COMPILER and A04-JIT. |
| S02 | CONFIRMED_WITH_ADDITIONAL_DETAILS | Bounded targeting owner retention confirmed; other inspected caches and queues have different lifetimes; no source proof that any explains 1 GiB historical incident. C02-CONTEXT, memory boundary below. |
| S03 | CONFIRMED_WITH_ADDITIONAL_DETAILS | Core optional 1 ms frame scope and independent melee 3 ms; Assail repeated mode traversals. Reuse existing shared owner, not another scheduler. S03-BUDGET. |
| S04 | CONFIRMED | Confirmed lexical removals only; systematic name-count candidates are not automatic deletions. S04-PROD/VALID. |
| A01 | CONFIRMED | Archive and canonical source independently match requested bytes; three declared fingerprints stale and 11 manifest entries differ. Native and SA inventories match. A01-IDENTITY. |
| A02 | CONFIRMED_WITH_ADDITIONAL_DETAILS | 2286 historical positions / 804 keys; max multiplicity 20. Require distinct raw marker occurrence and logical native receipt identity, dedup resumed/direct same output. A02-FIRE. |
| A03 | CONFIRMED | 56 expected exact keys and two registered, 54 missing; preserve four contract rows and separate six delegated and inactive. A03-FG. |
| A04 | CONFIRMED | Dependent stages use syntax_ok without required actual LuaJIT PASS; report-only remains independent. A04-JIT. |
| A05 | CONFIRMED_WITH_ADDITIONAL_DETAILS | Exact field bypass and absent proof ingestion confirmed. Explicit historical key set, separate benchmark cardinalities and authenticated witness disposition also need correction. A05-MATRIX. |

## 3. Complete original requirement accounting
Requirement-level closure dispositions: 29 CONFIRMED_PRODUCTION_CHANGE_REQUIRED; 14 IMPLEMENTED_AWAITING_VALIDATION; 1 SOURCE_INVESTIGATION_INCOMPLETE; 3 EXTERNALLY_BLOCKED; 1 REVIEWED_NO_CHANGE; 2 ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED. Shared dependencies do not automatically change an otherwise supported requirement. The CSV carries narrower mark and route omissions; the JSON original_requirements section links all 50 original ledger groups to concrete units and explicit remaining source boundaries. Every current acceptance remains unexecuted.

### 01. Complete native melee profiles - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartMeleeWeaponCatalog.lua and the pinned weapons registry`.
- Actual production entry and ownership chain: Catalog legal_root_probe_next22 -> TargetGeometry -> PlanLifecycle -> CombatPlanner -> DecisionEngine -> native execution.
- Verified native contract or evidence boundary: Pinned 71 mark templates, direct native action graphs, native special classes in CSV.
- Remaining production: Class-specific projection gaps, not missing mark catalog; exact shield/kill/charging/abort/debit transitions.
- Acceptance infrastructure/evidence: 1846 exact positions including 38 native absence dispositions; all native branch and class-specific comparisons. No current executable receipt.
- External limitation: Actual current native action/slot/conditions and effect.
- Implementation unit: M01-POWER; A05-MATRIX. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 02. Complete melee combo quality - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartMeleeChainSearch.lua and SmartMeleeCombatPlanner.lua:build_plan`.
- Actual production entry and ownership chain: ChainSearch and bounded build_plan -> Engine.choose -> existing charge and owned parser.
- Verified native contract or evidence boundary: Native allowed_chain_actions and sweep overlap; class resources, native projectile Shivs.
- Remaining production: Missing class-specific transitions and nonlethal Shivs comparison; optional shared work.
- Acceptance infrastructure/evidence: 71 individual route comparisons, replay native L/H, special and exact continuation. No current executable receipt.
- External limitation: Actual sweep/contact and action receipt.
- Implementation unit: M01-POWER; M02-SHIVS; S03-BUDGET. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 03. Complete native ranged profiles - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartFireCycle.lua and NON_SECONDARY_SLOT_PROOF_143.json`.
- Actual production entry and ownership chain: SmartFireCycle.effective_action/resources -> SmartWeaponProfiles -> TargetSelection -> ResponsiveTrigger/ledger.
- Verified native contract or evidence boundary: 65 registered historical positions; ActionShoot*; actual config/pool; 63 direct ranged player items, Missile Blitz and unresolved Needle M3; UI alias separate.
- Remaining production: Needle chemical active/alternate comparison, Gauntlet/contact value and exact selected multi-config resource; no invented backend mappings.
- Acceptance infrastructure/evidence: 1560 exact fields; 1210 mapped, 240 proof-tagged, 110 unmapped; 2286 distinct fire observations. No current executable receipt.
- External limitation: Needle M3 and Laspistol P1 M2 backend evidence; exact native config.
- Implementation unit: R01-CHEM; R01-CONTACT; A02-FIRE; A05-MATRIX. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 04. Smart weapon-aware target priorities - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartWeaponProfiles.lua and SmartAimingTargetEvaluation.lua`.
- Actual production entry and ownership chain: SmartWeaponProfiles armor/spread/falloff -> TargetEvaluation -> _choose_candidate current/urgent challenger.
- Verified native contract or evidence boundary: Action damage profiles, current config, handling and real next-shot clock.
- Remaining production: Specialist comparisons remain incomplete; retain current close threat/disabler/native ordinary prioritization.
- Acceptance infrastructure/evidence: Exact mode/enemy/armor/next-shot and common target owner; actual current proof. No current executable receipt.
- External limitation: Native damage/target outcomes.
- Implementation unit: R01-CHEM; R01-CONTACT; S03-BUDGET. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 05. Better melee target acquisition - IMPLEMENTED_AWAITING_VALIDATION
- Ledger implementation: `PARTIAL`. First independent classification: `IMPLEMENTED_AWAITING_VALIDATION`. Original ledger source: `SmartMeleeWeaponCatalog.lua:legal_root_probe_next22 and SmartMeleeTargetGeometry.lua:primary_target_next22`.
- Actual production entry and ownership chain: WeaponCatalog:146+ -> TargetGeometry:89-170 -> PlanLifecycle:307-323.
- Verified native contract or evidence boundary: Native exact legal sweep and target geometry, same current committed owner.
- Remaining production: No separate acquisition defect isolated. Keep specialist value work in 1,2,9.
- Acceptance infrastructure/evidence: Legal sweep-aware frontier, follow-up target and replacement/native camera. No current executable receipt.
- External limitation: Actual current geometry and target.
- Implementation unit: M01-POWER (dependency only). Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 06. Weakspot and spread-aware aiming - IMPLEMENTED_AWAITING_VALIDATION
- Ledger implementation: `IMPLEMENTED_AWAITING_VALIDATION`. First independent classification: `IMPLEMENTED_AWAITING_VALIDATION`. Original ledger source: `SmartAimingDamageAndWeakspots.lua and SmartAimingZonePolicy.lua`.
- Actual production entry and ownership chain: DamageAndWeakspots -> ZonePolicy:37-111 -> TargetEvaluation:306+.
- Verified native contract or evidence boundary: Native candidate zone, damage profiles, spread handling, first vs sustained native action.
- Remaining production: No separate implementation gap proven. C02 current context retirement remains cross-cutting.
- Acceptance infrastructure/evidence: Live weakspot/spread/first shot and sustained cadence. No current executable receipt.
- External limitation: Native current zone/contact receipt.
- Implementation unit: C02-CONTEXT (shared safety). Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 07. Native full-auto continuity - IMPLEMENTED_AWAITING_VALIDATION
- Ledger implementation: `IMPLEMENTED_AWAITING_VALIDATION`. First independent classification: `IMPLEMENTED_AWAITING_VALIDATION`. Original ledger source: `ResponsiveTrigger.lua:requested_start143 and SmartAimingTriggerAndLedger.lua:observed_hold`.
- Actual production entry and ownership chain: ResponsiveTrigger:221-312 -> TriggerAndLedger:69-84 -> native action writer.
- Verified native contract or evidence boundary: Actual native raw input/start/context, full-auto continuation and next shot.
- Remaining production: Keep native cadence; receipt counting fix is acceptance, not full-auto production failure.
- Acceptance infrastructure/evidence: Distinct native observations, six historical conflict/cadence fixture corrections, matching next native stop. No current executable receipt.
- External limitation: Real native cadence.
- Implementation unit: A02-FIRE. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 08. Ranged special quality - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartAimingRuntimeAndLifecycle.lua:special_value137 and SmartDefenseCombatDecisions.lua:_ranged_special_timing25`.
- Actual production entry and ownership chain: special_value137 -> current shell profile; Defense._ranged_special_timing25 -> Core ranged-special writer.
- Verified native contract or evidence boundary: Native shell loader vs chemical/selected config/contact/toggle; actual dispatch/effect.
- Remaining production: Non-shell exact offensive comparison and chem/single-select route; pure utility/defense not blanket gaps.
- Acceptance infrastructure/evidence: Actual special vs ordinary comparison and exact field marker. No current executable receipt.
- External limitation: Actual effect, backend mappings as 3.
- Implementation unit: R01-CHEM; R01-CONTACT; C01-HOLD; A05-MATRIX. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 09. Melee special quality - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartMeleeSpecialSemantics.lua and SmartMeleeCombatPlanner.lua:build_plan`.
- Actual production entry and ownership chain: SpecialSemantics -> build_plan -> Engine.choose -> exact native execution.
- Verified native contract or evidence boundary: Special classes and current legal native action/contact/effect.
- Remaining production: Exact powered transitions and Shivs comparison missing; preserve present activation/toggle.
- Acceptance infrastructure/evidence: Class and per-mark native route cases. No current executable receipt.
- External limitation: Actual activation/debit/contact.
- Implementation unit: M01-POWER; M02-SHIVS. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 10. Persistent special and stance state - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartMeleeSpecialSemantics.lua:native_contact_activations and SmartMeleeDecisionEngine.lua:choose`.
- Actual production entry and ownership chain: native_contact_activations, runtime_special_state -> Planner projected count/expiry -> choose.
- Verified native contract or evidence boundary: Native hit/block/kill/heat/activation/abort/expiry vs persistent toggle.
- Remaining production: Separate native transition types; do not reset mode on target replacement.
- Acceptance infrastructure/evidence: Native persistence and class-specific debit/expiry, new target. No current executable receipt.
- External limitation: Actual slot-special mode and action.
- Implementation unit: M01-POWER. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 11. Transonic Blades - IMPLEMENTED_AWAITING_VALIDATION
- Ledger implementation: `IMPLEMENTED_AWAITING_VALIDATION`. First independent classification: `IMPLEMENTED_AWAITING_VALIDATION`. Original ledger source: `SmartMeleeSpecialSemantics.lua and SmartMeleeSpecialResourcePolicy.lua`.
- Actual production entry and ownership chain: SpecialSemantics.special_behavior -> SpecialResourcePolicy -> mode-specific L/H planner.
- Verified native contract or evidence boundary: transonic_sword_transonic_knife_p1_m1:3160 WeaponSpecialActivateToggle; existing mode graph.
- Remaining production: No additional Transonic implementation gap established; preserve persistent toggle.
- Acceptance infrastructure/evidence: Actual native transition, legal branches and return. No current executable receipt.
- External limitation: Live timing and mode state.
- Implementation unit: M01-POWER (preserve only). Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 12. Arc Maul and other powered families - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartMeleeSpecialSemantics.lua:native_contact_activations and SmartMeleeDecisionEngine.lua:choose`.
- Actual production entry and ownership chain: native_contact_activations -> build_plan -> Engine.choose, native resource gate.
- Verified native contract or evidence boundary: Arc sweep/shout cost; shield block/passive; Force 2h kill/activation; four Power charging; cooldown and disorientation.
- Remaining production: Arc present; missing exact class transition and resource/event distinctions. Native explicit explosive count three, not five.
- Acceptance infrastructure/evidence: All relevant individual marks/class evidence. No current executable receipt.
- External limitation: Actual charge and native action terminal.
- Implementation unit: M01-POWER. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 13. Dual Shivs - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartMeleeDualShivsThrow.lua:yield_to_melee and SmartDamageEvidence44.lua:install_hooks`.
- Actual production entry and ownership chain: DualShivsThrow.yield_to_melee -> reachable_melee_finish -> existing native throw.
- Verified native contract or evidence boundary: Both native kill-charge projectile templates; native ActionShootProjectile, local/RPC damage identity.
- Remaining production: Compare supported nonlethal/continuation with throw opportunity; no fabricated unmatched RPC hit.
- Acceptance infrastructure/evidence: Both marks, native charge/target/cost/LOS and exact receipt. No current executable receipt.
- External limitation: Unmatched client damage remains insufficient.
- Implementation unit: M02-SHIVS. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 14. All F/G activation policies - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartAbilitiesPolicy.lua registry and SmartAbilitiesActionCoordinator.lua`.
- Actual production entry and ownership chain: Policy registry/candidate -> Coordinator native snapshot -> Policy.step -> InputRuntime -> native effect/return.
- Verified native contract or evidence boundary: 56 exact identities +6 delegated+inactive; per-family action template/item and own pool.
- Remaining production: Actual weak channel/missile/generic settlement and family-specific value; no duplicate implementation for equivalent variants.
- Acceptance infrastructure/evidence: 54 missing exact full-route fixture registrations; six delegated extra, inactive proof. No current executable receipt.
- External limitation: Actual native effect/terminal/talent, not cast name.
- Implementation unit: F03-SETTLE; F01-ECONOMY; A03-FG. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 15. Excessively restrictive F/G conditions - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartAbilitiesPolicy.lua:assail_live_target and native item admission`.
- Actual production entry and ownership chain: Policy.assail_live_target and existing candidate admission -> native dispatch.
- Verified native contract or evidence boundary: Native true_flight ordering/eligibility and current projectile modes.
- Remaining production: Blocked-nearest secondary LOS omission and reserve overpricing; no general weakening of admission.
- Acceptance infrastructure/evidence: Blocked-nearest and visible candidate, safe failed geometry, exact native release. No current executable receipt.
- External limitation: Actual retarget server-only, compare separate forecast.
- Implementation unit: F02-ASSAIL; F01-ECONOMY. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 16. Proactive regenerating-F economy - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartAbilitiesResource.lua:observe/priority_bonus and SmartAbilitiesActionCoordinator.lua:syringe_offense18`.
- Actual production entry and ownership chain: Resource.observe/priority_bonus -> Policy stance windows -> Coordinator native pool/effect.
- Verified native contract or evidence boundary: Native per-identity regen, paused cooldown, eligible active buff and talent modifier.
- Remaining production: Complete source-proven family effect-window opportunities; no source proof of universal too-low F frequency.
- Acceptance infrastructure/evidence: Quiet travel, cap pressure, paused regen, actual buff duration and eligible weapon. No current executable receipt.
- External limitation: Native live buff/regen timing.
- Implementation unit: F01-ECONOMY. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 17. Conservative G economy - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartPsykerPlanner.lua:assail, SmartAbilitiesPolicy.lua:assail_renewable_last and SmartAbilitiesResource.lua:renewable_throw_payment`.
- Actual production entry and ownership chain: Resource.renewable_throw_payment; Policy last-shard; Planner.assail -> followup.
- Verified native contract or evidence boundary: Actual finite/replenishing pool, native cost and talent, Peril and reserve.
- Remaining production: Assail cap propagation fix; preserve Friend Rock and genuine reserve policy.
- Acceptance infrastructure/evidence: Native same-pool debit, cap/regen paused, scarce last G, one reserve. No current executable receipt.
- External limitation: Live actual charge and talent.
- Implementation unit: F02-ASSAIL; F01-ECONOMY. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 18. Ability-effect synergy - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartPsykerPlanner.lua:assail, SmartMeleePlanLifecycle.lua:reachable_melee_finish, SmartAbilitiesPolicy.lua:wall_opportunity`.
- Actual production entry and ownership chain: Policy wall_opportunity, existing melee/ranged alternative, native PsykerPlanner -> Coordinator.
- Verified native contract or evidence boundary: Native wall plane/dome, eligible weapon/buff and true-flight effects.
- Remaining production: Assail bounded visible second target, exact supported buff/effect value; no fake server hit.
- Acceptance infrastructure/evidence: Weapon vs ability and wall/dome comparisons, effect observed separately. No current executable receipt.
- External limitation: Actual effect and damage/retarget.
- Implementation unit: F02-ASSAIL; F01-ECONOMY. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 19. Grenade release reliability - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartAbilitiesActionCoordinator.lua:grenade_aim_owned18, grenade_cancel25 and Assail geometry`.
- Actual production entry and ownership chain: Coordinator grenade_aim_owned18, grenade_cancel25 -> Policy.step -> InputRuntime.
- Verified native contract or evidence boundary: Native grenade generator anchor/aim/release, ActionSpawnProjectile and actual use cost.
- Remaining production: Existing throw paths strong; eliminate weaker success branches only where demonstrated; exact item channel and release contracts.
- Acceptance infrastructure/evidence: 56 routes, native throw anchor/release/cancel/return and matching pool. No current executable receipt.
- External limitation: Actual dispatch vs effect.
- Implementation unit: F03-SETTLE; A03-FG. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 20. F/G transaction settlement - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartAbilitiesInputRuntime.lua:bind and SmartAbilitiesActionCoordinator.lua:resource_spent18/deployment_observed18`.
- Actual production entry and ownership chain: Coordinator capture_native24/resource_spent18/deployment/throw -> Policy.done/settle_native_activation18 -> InputRuntime.
- Verified native contract or evidence boundary: Native ActionHandler action identity and dispatch/placement/Peril/channel terminal.
- Remaining production: Generic nonordinary name+delay, channel and missile settlement weaker; preserve dedicated native witnesses.
- Acceptance infrastructure/evidence: Wrong context/pool/phase, partial channel, actual terminal/effect/cancel. No current executable receipt.
- External limitation: Native effect and terminal separate.
- Implementation unit: F03-SETTLE; A03-FG. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 21. SmartDefense - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartDefenseCombatDecisions.lua:_sd_dodge_acknowledged18, SmartDefenseBursterWindow27.lua:_sd_burster_tick27 and SmartCombatInputArbitration.lua:_sms_defense_native_started146`.
- Actual production entry and ownership chain: Core exact guard writer -> Defense native dodge/guard/Burster -> ranged special writer.
- Verified native contract or evidence boundary: Native action handler/guard, dodging state, false-HOLD native bash.
- Remaining production: Hard physical interruption drops committed hold; preserve protection and same-frame actual receipt checks.
- Acceptance infrastructure/evidence: Guard/dodge/Burster/native terminal; same-frame physical vs synthetic. No current executable receipt.
- External limitation: Attribution time-window overlap requires runtime witness.
- Implementation unit: C01-HOLD. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 22. Attack over Defense - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartDefenseCombatDecisions.lua:_melee49_finish and SmartCombatInputAndLifecycle_02.lua:_ranged_push_input_due25/_cancel_ranged_push25`.
- Actual production entry and ownership chain: Defense._melee49_finish -> Core threat guard/reservation -> special cancel.
- Verified native contract or evidence boundary: ActionSweep final overlap + fixed step, native blockability and guard physical sample.
- Remaining production: Hard takeover false HOLD; no weakening of final overlap or simultaneous threats.
- Acceptance infrastructure/evidence: Final overlap, distinct clear scans, missing geometry and lawful recovery. No current executable receipt.
- External limitation: Native timing and actual threat contact.
- Implementation unit: C01-HOLD. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 23. Useful offensive availability - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartMeleeChargeAndExecutionState.lua, SmartStaffController.lua and SmartDefenseCombatDecisions.lua:_sd_settle_dodge_cooldown141`.
- Actual production entry and ownership chain: Melee charge/execution, StaffController, Defense dodge cooldown -> current Core writer.
- Verified native contract or evidence boundary: Native failed admission vs actual dodging, exact charge and special hold.
- Remaining production: Preserve available offense after lawful protection; C01 cancellation gap; Staff conditional only.
- Acceptance infrastructure/evidence: Unconfirmed dodge rollback, charge recovery, native return. No current executable receipt.
- External limitation: Native action/camera/hold evidence.
- Implementation unit: C01-HOLD; R02-STAFF (review). Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 24. Melee and ranged input arbitration - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartAimingTriggerAndLedger.lua:_manual_weapon_switch85/_legacy_release_owned18 and SmartCombatInputAndLifecycle_02.lua:_cancel_ranged_push25`.
- Actual production entry and ownership chain: Aiming TriggerAndLedger.manual switch -> Core parse_input140 -> exact melee/ranged owner.
- Verified native contract or evidence boundary: Native physical raw input, action handler, native wield/unwield, hold semantics.
- Remaining production: Hard override branch + following deadline return bypass committed cancel hold.
- Acceptance infrastructure/evidence: Manual/Synthetic overlap, same handler/action generation, native stop. No current executable receipt.
- External limitation: Live exact parser ordering.
- Implementation unit: C01-HOLD; C02-CONTEXT. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 25. Manual mission-object attacks - IMPLEMENTED_AWAITING_VALIDATION
- Ledger implementation: `IMPLEMENTED_AWAITING_VALIDATION`. First independent classification: `IMPLEMENTED_AWAITING_VALIDATION`. Original ledger source: `SmartMeleeTrigger.lua and SmartAimingMeleeTrigger.lua`.
- Actual production entry and ownership chain: MeleeTrigger:498+ -> Aiming manual surface and current ray/weapon bridge.
- Verified native contract or evidence boundary: Native closest/all-hit tuple, manual mission-object handling.
- Remaining production: No new mission-object behavior defect. C02 shared native context issue.
- Acceptance infrastructure/evidence: Exact manual native surface path and valid current world. No current executable receipt.
- External limitation: Native target/object and current action.
- Implementation unit: C02-CONTEXT (shared safety). Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 26. Adaptive Staff behavior - IMPLEMENTED_AWAITING_VALIDATION
- Ledger implementation: `PARTIAL`. First independent classification: `IMPLEMENTED_AWAITING_VALIDATION`. Original ledger source: `SmartStaffController.lua:reset_runtime/tick, SmartStaffPolicy.lua and staff_equipment18.lua`.
- Actual production entry and ownership chain: StaffController.tick -> StaffPolicy.plan_native28 -> current native action/recovery.
- Verified native contract or evidence boundary: Four Staff action graphs and native charge fraction/Peril.
- Remaining production: No specific additional adaptive route proven missing. Conditional fallback review only.
- Acceptance infrastructure/evidence: Four actual Staff variants, partial/full/primary, manual/guard and real charge terminal. No current executable receipt.
- External limitation: Native charge/effect receipt.
- Implementation unit: R02-STAFF (review). Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 27. Equipment and camera ownership - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartAimingWeaponSwitch.lua:observe/active and SmartCombatInputAndLifecycle_02.lua:_ranged_push_input_due25`.
- Actual production entry and ownership chain: WeaponSwitch.observe/active -> TriggerAndLedger -> RuntimeAndLifecycle/_hook_camera -> Core writer; Coordinator return.
- Verified native contract or evidence boundary: Actual native wield/unwield, current handler/extension/world/slot and physical handoff.
- Remaining production: Hard override cancel hold and stale targeting/camera native context.
- Acceptance infrastructure/evidence: Native camera/current owner, actual equipment/ability return, spectator/world/reconnect. No current executable receipt.
- External limitation: Current native camera and context.
- Implementation unit: C01-HOLD; C02-CONTEXT. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 28. Smart Penances talent-tree quality - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `PenanceAdvisor modules/applicability.lua:cryptic_mission_routes/shield_damage_talents and modules/smart_build_optimizer.lua:search_tree`.
- Actual production entry and ownership chain: Applicability -> optimizer.search_tree -> dynamic_build managed preset validation/readback.
- Verified native contract or evidence boundary: Native achievement/stat/talent dependency, actual managed preset.
- Remaining production: Exact companion/native mission eligibility and native counted goal connection.
- Acceptance infrastructure/evidence: Actual managed preset, native talent off/on, objective eligibility. No current executable receipt.
- External limitation: Current native progress/build.
- Implementation unit: N01-PENANCE. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 29. Active F/G penance progression - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `PenanceAdvisor modules/smart_auto_penance.lua:attempt_effect_active/shield_damage_pending and SmartAbilitiesPolicy.lua:penance_links`.
- Actual production entry and ownership chain: Advisor smart_auto_penance -> Policy.penance_links -> Coordinator effect/terminal -> progress.
- Verified native contract or evidence boundary: Native shield damage identities, Punk Rage start/end, other native counted events.
- Remaining production: Complete only exact weak item/effect settlement and supported penance link gaps.
- Acceptance infrastructure/evidence: Effect/terminal + progress version, same native identity. No current executable receipt.
- External limitation: Native stats, not fabricated event.
- Implementation unit: F03-SETTLE; N01-PENANCE. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 30. Other active penance progression - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `PenanceAdvisor modules/applicability.lua and modules/smart_penance_dynamic_build28.lua`.
- Actual production entry and ownership chain: Advisor applicability/pending -> SmartPet existing heal/hack/flame/F owners -> stats readback.
- Verified native contract or evidence boundary: Native Medicae states, four mission hacks and Expedition, unique flame hit, malfunction elite ranged.
- Remaining production: Connect exact supported objective families to existing active controllers; current unrelated rules preserved.
- Acceptance infrastructure/evidence: Native event, player/mission/talent and progress, wrong mode/owner. No current executable receipt.
- External limitation: Actual native progress and dynamic companion event.
- Implementation unit: N01-PENANCE. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 31. Veteran Make Every Shot Count - SOURCE_INVESTIGATION_INCOMPLETE
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `PenanceAdvisor modules/veteran_accuracy_finish.lua:primary_offer/settle_shot and ResponsiveTrigger.lua:tick`.
- Actual production entry and ownership chain: Veteran primary_offer/settle_shot -> ResponsiveTrigger -> native exact shot/stop and stats.
- Verified native contract or evidence boundary: Whole mission won, difficulty 4, native accuracy and zero remaining secondary ammo; exact shot/ammo accounting.
- Remaining production: Additional pellet burst or selected configs only with native correlatable settlement; preserve intentional excluded charged/projectile/explosive/unknown.
- Acceptance infrastructure/evidence: Opt-in, full mission, late join/win/loss, exact single/shell/burst/auto and possible added native modes. No current executable receipt.
- External limitation: Native accuracy and whole-mission successful completion.
- Implementation unit: N02-ACCURACY; R01-CHEM. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 32. SmartMatchmaking complete mission inventory - IMPLEMENTED_AWAITING_VALIDATION
- Ledger implementation: `IMPLEMENTED_AWAITING_VALIDATION`. First independent classification: `IMPLEMENTED_AWAITING_VALIDATION`. Original ledger source: `SmartMatchmaking.lua stage_catalog and b18_mission_route_inventory`.
- Actual production entry and ownership chain: SmartMatchmaking stage_catalog:249-310 and current mission route inventory.
- Verified native contract or evidence boundary: Native mission objective templates and game-mode objective system; 22 numbered routes and reviewed/variable modes.
- Remaining production: No additional authoritative inventory route established; 34/35 separate.
- Acceptance infrastructure/evidence: 81 candidate cases incl40 replays; exact current route identities. No current executable receipt.
- External limitation: Authoritative complete native order for excluded unresolved routes.
- Implementation unit: Preserve; external 34/35. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 33. Verified numbered mission routes - IMPLEMENTED_AWAITING_VALIDATION
- Ledger implementation: `IMPLEMENTED_AWAITING_VALIDATION`. First independent classification: `IMPLEMENTED_AWAITING_VALIDATION`. Original ledger source: `SmartMatchmaking.lua:stage_resolve and immutable smm_trace143.lua expectations`.
- Actual production entry and ownership chain: SmartMatchmaking.stage_resolve:536-613 -> stage publish; immutable smm_trace143.
- Verified native contract or evidence boundary: Native objective group and overlap, actual numbered route inventory.
- Remaining production: No separate missing known-route implementation proved.
- Acceptance infrastructure/evidence: Ten historical fixture corrections and exact current known-stage/replay. No current executable receipt.
- External limitation: Actual authoritative native route order and current game trace.
- Implementation unit: Preserve. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 34. Dark Communion - EXTERNALLY_BLOCKED
- Ledger implementation: `EXTERNALLY_BLOCKED`. First independent classification: `EXTERNALLY_BLOCKED`. Original ledger source: `SmartMatchmaking.lua stage_catalog km_heresy reviewed variants`.
- Actual production entry and ownership chain: SmartMatchmaking reviewed km_heresy phase catalog -> stage_resolve unknown ordinal/total.
- Verified native contract or evidence boundary: Native km_heresy_objective_template.lua objective identities but not full order.
- Remaining production: EXTERNALLY_BLOCKED: do not infer missing initial/ritual/carry/terminal order.
- Acceptance infrastructure/evidence: Continuous native route trace including variants. No current executable receipt.
- External limitation: Authoritative full native mission flow unavailable.
- Implementation unit: MISSION-ORDER boundary. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 35. Spillway - EXTERNALLY_BLOCKED
- Ledger implementation: `EXTERNALLY_BLOCKED`. First independent classification: `EXTERNALLY_BLOCKED`. Original ledger source: `SmartMatchmaking.lua stage_catalog spillway reviewed variants`.
- Actual production entry and ownership chain: SmartMatchmaking reviewed spillway phase catalog -> stage_resolve unknown ordinal/total.
- Verified native contract or evidence boundary: Native spillway_objective_template.lua decoder/demolition/boss phase identity.
- Remaining production: EXTERNALLY_BLOCKED: no invented branch/terminal order or total.
- Acceptance infrastructure/evidence: Continuous decoder/demolition branch and boss-to-extraction witness. No current executable receipt.
- External limitation: Authoritative full flow unavailable.
- Implementation unit: MISSION-ORDER boundary. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 36. Lost-stage handling - IMPLEMENTED_AWAITING_VALIDATION
- Ledger implementation: `IMPLEMENTED_AWAITING_VALIDATION`. First independent classification: `IMPLEMENTED_AWAITING_VALIDATION`. Original ledger source: `SmartMatchmaking.lua:stage_trace_after/stage_resolve and test_smm143.lua`.
- Actual production entry and ownership chain: SmartMatchmaking.stage_trace_after:659+ -> stage_resolve -> stage invalidate.
- Verified native contract or evidence boundary: Native objective group reset, transient empty sets and current mission.
- Remaining production: No additional lost-stage defect established; retain global reset group 1 and empty-set retention.
- Acceptance infrastructure/evidence: Exact current native reset/replay, lost objective overlap. No current executable receipt.
- External limitation: Actual objective event.
- Implementation unit: Preserve. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 37. Hotjoin and reconnect - IMPLEMENTED_AWAITING_VALIDATION
- Ledger implementation: `IMPLEMENTED_AWAITING_VALIDATION`. First independent classification: `IMPLEMENTED_AWAITING_VALIDATION`. Original ledger source: `SmartMatchmaking.lua:stage_prepare/stage_reattach`.
- Actual production entry and ownership chain: SmartMatchmaking.stage_prepare:393+ -> stage_reattach:916-955.
- Verified native contract or evidence boundary: Native hotjoin sync and replacement manager identity.
- Remaining production: Current reconnect checks present; no new missing source path demonstrated.
- Acceptance infrastructure/evidence: Native current hotjoin/reconnect and replay. No current executable receipt.
- External limitation: Actual replacement manager/run identity.
- Implementation unit: Preserve. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 38. SmartRecoil - REVIEWED_NO_CHANGE
- Ledger implementation: `REVIEWED_NO_CHANGE`. First independent classification: `REVIEWED_NO_CHANGE`. Original ledger source: `SmartRecoil.lua:is_rcs_owner_active and module installers`.
- Actual production entry and ownership chain: SmartRecoil.is_rcs_owner_active and module installation.
- Verified native contract or evidence boundary: Existing native owner arbitration.
- Remaining production: REVIEWED_NO_CHANGE; no demonstrated additional defect.
- Acceptance infrastructure/evidence: Current owner/live compatibility only if separately authorized. No current executable receipt.
- External limitation: Exact current native witness if needed.
- Implementation unit: Preserve. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 39. SmartMelee settings - IMPLEMENTED_AWAITING_VALIDATION
- Ledger implementation: `IMPLEMENTED_AWAITING_VALIDATION`. First independent classification: `IMPLEMENTED_AWAITING_VALIDATION`. Original ledger source: `SmartMelee_data.lua and SmartMelee local profile consumers`.
- Actual production entry and ownership chain: SmartMelee_data:19-23 -> SmartMelee:125-154 profile consumers.
- Verified native contract or evidence boundary: Saved custom, independent speed, 0.1-degree boundary settings contract.
- Remaining production: Preserve existing correction; no new defect isolated.
- Acceptance infrastructure/evidence: Current settings, migration and runtime consumers. No current executable receipt.
- External limitation: Actual user saved config.
- Implementation unit: Preserve. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 40. Project-owned localization - IMPLEMENTED_AWAITING_VALIDATION
- Ledger implementation: `IMPLEMENTED_AWAITING_VALIDATION`. First independent classification: `IMPLEMENTED_AWAITING_VALIDATION`. Original ledger source: `SmartMelee_localization.lua and Information Overload locale_pl.lua`.
- Actual production entry and ownership chain: SmartMelee_localization and Info Overload locale_pl -> settings consumers.
- Verified native contract or evidence boundary: DMF localized setting keys and shipped native names.
- Remaining production: Preserve completed localization; no new source defect established in reviewed paths.
- Acceptance infrastructure/evidence: English/Polish actual UI and settings. No current executable receipt.
- External limitation: Live UI.
- Implementation unit: Preserve. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 41. ASCII formatting - IMPLEMENTED_AWAITING_VALIDATION
- Ledger implementation: `IMPLEMENTED_AWAITING_VALIDATION`. First independent classification: `IMPLEMENTED_AWAITING_VALIDATION`. Original ledger source: `Project-owned localization and existing SmartMatchmaking stage_publish text`.
- Actual production entry and ownership chain: Project-owned localization/settings and SmartMatchmaking.stage_publish.
- Verified native contract or evidence boundary: ASCII hyphen-minus source rule already in AGENTS.md; native evidence unmodified.
- Remaining production: Preserve existing corrections; no quota-driven changes.
- Acceptance infrastructure/evidence: Check actual project-owned generated strings and UI in later acceptance. No current executable receipt.
- External limitation: No requirement to rewrite native/history.
- Implementation unit: Preserve. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 42. LuaJIT compatibility - EXTERNALLY_BLOCKED
- Ledger implementation: `PARTIAL`. First independent classification: `SOURCE_INVESTIGATION_INCOMPLETE`. Original ledger source: `SmartAbilitiesActionCoordinator.lua loader partitions and final_acceptance18.py:compile_luajit`.
- Actual production entry and ownership chain: Coordinator partition:3585-3626; final_acceptance18.compile_luajit.
- Verified native contract or evidence boundary: LuaJIT 2.1 / Lua 5.1, real compiled prototypes and limits.
- Remaining production: Static source headroom not proven; fix prerequisite A04, no speculative compiler-driven split without evidence.
- Acceptance infrastructure/evidence: Real compiler identity, nested upvalues/local/register and module load. No current executable receipt.
- External limitation: Actual compiler unavailable/unrun by authorization.
- Implementation unit: A04-JIT; S01-COMPILER. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 43. DMF loader safety - IMPLEMENTED_AWAITING_VALIDATION
- Ledger implementation: `IMPLEMENTED_AWAITING_VALIDATION`. First independent classification: `IMPLEMENTED_AWAITING_VALIDATION`. Original ledger source: `DMF loader RuntimeFix1 and pinned runtimefix_reference`.
- Actual production entry and ownership chain: DMF modules/core/io.lua:11-12,65-103 -> actual loader and module lifecycle.
- Verified native contract or evidence boundary: Pinned LuaJIT/DMF raw/BOM/safe/unsafe args/returns/errors.
- Remaining production: Current source loader correction present; no new loader defect established.
- Acceptance infrastructure/evidence: Real DMF loading and BOM/missing file/error cases. No current executable receipt.
- External limitation: Actual game loader.
- Implementation unit: S01-COMPILER; A04-JIT. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 44. Native engine safety - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartPuzzleSolver RuntimeFix2, SmartProjectileIntercept.lua, SmartMeleeTargetGeometry.lua:_melee_native_neighbours146 and SmartAimingTriggerAndLedger.lua:_trigger49_stop`.
- Actual production entry and ownership chain: Core/Defense geometry, Aiming cache consumers, Melee/Abilities/Puzzle native context.
- Verified native contract or evidence boundary: WorldManager release, targeting extension init, native tuples Actor/Unit and ActionHandler.
- Remaining production: C02 stale native owner confirmed; C01 cancellation; scanner tuple repair already present. Other lifetime risks not crash attribution.
- Acceptance infrastructure/evidence: Native world lifecycle, valid hit tuple, exact context invalidation. No current executable receipt.
- External limitation: RuntimeFix2 log/dump and native access violation cause not supplied.
- Implementation unit: C01-HOLD; C02-CONTEXT. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 45. Callback lifecycle - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `IMPLEMENTED_AWAITING_VALIDATION`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `AutoTitleContinue.lua and SmartCombatInputAndLifecycle_03.lua`.
- Actual production entry and ownership chain: AutoTitleContinue splash cleanup -> Core teardown -> Aiming reset/disable/unload.
- Verified native contract or evidence boundary: Native StateSplash and StateGameplay callback/extension ownership.
- Remaining production: Aiming disable/unload/reset lacks root retirement; keep existing splash and Core cleanup.
- Acceptance infrastructure/evidence: Late callback, reinit/reload, mission/hub and exact no-retired-handle. No current executable receipt.
- External limitation: Native callback teardown ordering.
- Implementation unit: C02-CONTEXT; S01-COMPILER. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 46. Lua heap and memory stability - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartMeleeThreatContext.lua:scene_snapshot and SmartAimingRuntimeAndLifecycle.lua:_reset_runtime`.
- Actual production entry and ownership chain: Aiming cached native owner and reset, Melee scene/damage cache, Core event and optional queues, other retention owners.
- Verified native contract or evidence boundary: Native extension/world lifetime, Lua weak semantics and actual runtime allocations.
- Remaining production: Bounded retained target owner across disable confirmed; no monotonic leak proved. Additional owner attribution requires runtime evidence, no forced GC/heap ceiling.
- Acceptance infrastructure/evidence: Long session beyond 55 min, repeated workload and allocation/retaining owner. No current executable receipt.
- External limitation: Historical heap log/owner and current measurement unverified.
- Implementation unit: C02-CONTEXT; HEAP-OWNER boundary. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 47. Performance preservation - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartCombatPerformanceBudget.lua:begin_optional/finish_optional and bounded Assail splash pricing`.
- Actual production entry and ownership chain: Core PerformanceBudget tick/begin/finish -> optional work; melee plan_budget45; Assail rapid/aimed; Aiming challenger/Defense optional.
- Verified native contract or evidence boundary: Existing cooperative os.clock deadline, current frame/action context; no native scheduler invention.
- Remaining production: Shared 3 ms objective not yet one owner; duplicate Assail neighbor work; preserve critical tasks.
- Acceptance infrastructure/evidence: 170 current benchmark,20 equal-work,12 profile,7 determinism and tail/allocs. No current executable receipt.
- External limitation: Actual measured compliance not established.
- Implementation unit: S03-BUDGET; A05-MATRIX. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 48. Actual production dead-code removal - CONFIRMED_PRODUCTION_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `SmartAbilitiesPolicy.lua:assail_soft and SmartMeleeShivsThrowRules.lua`.
- Actual production entry and ownership chain: Penance preset builder lexical helpers; project-owned production local definitions and exported hooks.
- Verified native contract or evidence boundary: Lua lexical scope, DMF/native dynamic registration and compatibility.
- Remaining production: Two confirmed unused local functions. Other name-count candidates require dependency proof.
- Acceptance infrastructure/evidence: Native managed preset unchanged; exact source and current fixture acceptance. No current executable receipt.
- External limitation: Dynamic/public dependency where not statically decidable.
- Implementation unit: S04-PROD. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 49. Actual validation dead-code removal - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Original ledger source: `validation/harness/test_production143.lua:camera_adverse and retained fixture inventory`.
- Actual production entry and ownership chain: Existing harness native bootstrap and fixture override, test141/test143/test_production143.
- Verified native contract or evidence boundary: Actual Lua lexical references and initialization side effects.
- Remaining production: Three unused bindings only; preserve bootstrap and override; no deletion of historical cases.
- Acceptance infrastructure/evidence: Exact current case inventory/registrations/assertions. No current executable receipt.
- External limitation: Dynamic fixtures/hook dependencies remain protected.
- Implementation unit: S04-VALID. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 50. Complete final acceptance readiness - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED
- Ledger implementation: `PARTIAL`. First independent classification: `ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED`. Original ledger source: `current_acceptance18.py:current_ranged_executor, CURRENT_MATRIX_CASES_143.csv and package_current18.py`.
- Actual production entry and ownership chain: Current-only package/preflight -> exact runner -> report/witness; existing external framework.
- Verified native contract or evidence boundary: Actual current archive/source/harness/native identities; real LuaJIT 2.1 and raw current native receipts.
- Remaining production: A01-A05 and explicit report cardinality/witness corrections; no second framework or historical baseline.
- Acceptance infrastructure/evidence: All frozen 19 definitions and exact matrix/fire/F/G/SMM/performance/native/live/memory counts. No current executable receipt.
- External limitation: Later separate actual authorization, no release approval.
- Implementation unit: A01-IDENTITY; A02-FIRE; A03-FG; A04-JIT; A05-MATRIX. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

## 4. P0 ownership and native lifetime - cross-module state transitions
The correct model is one current native input owner per admitted transition. An offense intent epoch does not make an already-running native action disappear; a native action name alone does not prove a new owner. The following distinguishes admission, continuation, interruption and retirement and identifies the actual owner. It does not replace existing guard or emergency movement.
| Route / owner | Admission and continuation | Interruption, retirement and second-pass result |
|---|---|---|
| Core native input identity | SmartCombatInputAndLifecycle_01/02; parser cache, raw native input, intent epoch, fixed simulation and action context; native action_handler:266-316 | Manual raw input remains authoritative; distinguish current owned release/cancel from uncommitted request. C01-HOLD fixes both hard override returns, not every hold=false. |
| Dodge - Defense + Core | SmartDefenseCombatDecisions:2535-2615 requires emitted edge and fresh native dodging state, same unit/epoch/simulation; Core:1460-1489 rolls back unconfirmed cooldown | Slides/lunges/vaults not confirmation. GET marker time window can be ambiguous if manual + synthetic same frame; needs actual witness, not new owner. |
| Guard - Core arbitration and Defense | SmartCombatInputArbitration:33-109 ties native hold/raw input/start/context; Defense:4134-4190,4217-4300 uses threat scan, physical false RMB and distinct clear scans | Do not release on missing original unit or unresolved geometry; retiring guard watch differs from confirmed protection. Existing exact checks present. |
| Offensive commitment - Melee | Catalog/TargetGeometry -> PlanLifecycle -> native execution uses exact action and committed target; final overlap timing in Defense:1575-1639 | ActionSweep last overlap + fixed step, current chain/impact, other threats and blockability; missing geometry preserves protection. Resume only after real protection or invalidation. |
| Special HOLD - Core | ranged_push_owned25 validates active hold/cancel and matching local handler/template/slot, native raw input, start/context, fixed clock and epoch; _cancel_ranged_push25 records exact cancel state | Hard physical branch 439-484 changes epoch/clears state; following deadline early return also bypasses. Native shield bash false-HOLD legal chain creates concrete unwanted release risk. Capture before epoch, preserve only exact native cancel lease. |
| Ranged fire - Aiming | ResponsiveTrigger and TriggerAndLedger exact start/receipt and cadence; physical equipment edges vs native wield/unwield | WeaponSwitch observes current transition; exact action release only current owner. C01 shared handoff exception; C02 cached context must not bypass live registration. |
| Staff/Plasma | Current native charge and action-specific timing; manual recovery and equipment identity | Pending start not same as active; only exact physical edge inherits owned charge when supported. Clear current controller on invalidation, no stale camera/context. |
| F/G equipment - Abilities | Policy candidate, Coordinator exact native item/slot/pool, InputRuntime existing cache writer, explicit return txn:3142-3155 | Actual native release/terminal or cancel; manual switch and valid previous-weapon return. F03 weaker success predicates, not a new arbitration owner. |
| Camera - Aiming/Melee | _hook_camera current native action/component; committed target or exact manual/current owner; defense/weapon-switch veto | Cached targeting extension must be proven current before dereference. Preserve existing post-guard and new-generation camera follow-ups. |
| Terminal settlement | Native handler/action/context and resource effect/terminal, existing action/clock ownership | Do not label projected contact/hit, animation, charge request or native action name as successful native terminal. C01/C02/F03 common invariants. |

### 4.1 C01 source-level correction
`SmartCombatInputAndLifecycle_02.lua:40-90` proves the cancellation branch already has a suitable owner predicate. `parse_input140:439-489` invalidates it on physical override; simply leaving the request table alive is insufficient since `_advance_intent_epoch` changes the predicate epoch. Before advancing, test the exact owned windup; keep only the cancellation lease (not offensive intent), rebind only after proving current native generation, and use the existing hold write before both hard early returns. The manual path must not issue an automatic weapon switch. On physical special takeover, real native transition or invalid owner, retire. Native `shotpistol_shield_p1_m1.lua:188-213,1008-1025` explicitly starts bash after false special HOLD. Preserve ordinary cancel logic in `1113-1200` and separate native movement owner. No current gameplay frequency is known.

### 4.2 C02 current native targeting owner - use site inventory
Authoritative acquisition is the currently registered local `player_unit_smart_targeting_extension` and current live world, not a cached pair that agrees with itself. `player_unit_smart_targeting_extension.lua:13-49,66-105` creates world/raycast/component references at native init; `world_manager.lua:69-106` destroys world and removes registration; `state_gameplay.lua:79-88` deletes substate on exit. Recheck registration and world before native access. A cached Lua userdata pointer is not a lifetime token, and pcall cannot catch a native access violation.
| Use site | Exact source checkpoint | Required boundary |
|---|---|---|
| Capture and fallback | SmartAimingConfigurationAndContext.lua:316-376 _capture_smart_targeting/_direct_local_context/_stock_targeting_context; _hook_context:466+ | Current local player/unit, current extension registration and current world/generation. Do not rank stale cache above current registry. |
| Camera | same file _hook_camera:495-530 | An explicit/cached extension must match current registration and world before _targeting_parameters; preserve valid fixed-update Psykhanium context despite lagging ALIVE sample. |
| Native ADS | SmartAimingWeaponAndVisibility.lua:273,291 | Cached unit-data access requires same current extension/component proof. |
| Rays/manual surface | SmartAimingWeaponAndVisibility.lua:_physics_world:522-531; 542-576,623-638,667-705; SmartMeleeTrigger:498-499 | Do not return stale cached PhysicsWorld before manager validation. Acquire current world and consume native results in same valid query. |
| Native stock target | SmartAimingTargetEvaluation.lua:_stock_target_unit:583-603 | force_update_smart_tag_targets and unboxed target only current owner; no delayed old extension call. |
| Camera and specialized controllers | SmartAimingNativeInput:866; TriggerAndLedger:684,1072; StaffController:1325,1666; PlasmaController:173; DamageAndWeakspots:723; NativeTelemetry:97; RuntimeAndLifecycle:1107 | All use common current context helper. No alternate raw cached-extension shortcut. |
| Retirement | SmartAimingRuntimeAndLifecycle.lua:129-185,1272-1338,1365-1387 | Gameplay exit already clears roots; add complete reset/disable/unload/owner/world change cleanup with safe ordering. No native teardown dereference after owner is retired. |

### 4.3 Other significant native call families
| Module / family | Authoritative acquisition and use | Retention / retirement / conclusion |
|---|---|---|
| Core cover/sniper World/PhysicsWorld | SmartCombatThreatEvidence_01.lua:320-403 reacquires level_world in cover query; current manager/world native tuple | Immediate query. No queued stale world demonstrated. On cross-callback result, use boxed/scalar snapshot and validate unit/action/generation; no assertion that native handle valid merely because pcall succeeded. |
| Defense contact/geometry | SmartDefenseCombatDecisions.lua:2019-2055,2262-2303; current collision and threat geometry, Actor/Unit from query | Check current unit and actual owner before reuse outside immediate query. No stale physics retention proved here. Keep emergency defense. |
| Melee neighbor, sweeps and Shivs | SmartMeleeTargetGeometry.lua:438-484; SmartMeleeDualShivsThrow.lua:165-185 obtains current world, closest ray fifth result Actor | Bounded scene/target snapshots can cross callback; raw query actor consumed immediately. Revalidate native owner at execution, use current geometry, preserve finite tuple checks. No extra stale world defect shown. |
| Abilities geometry and native action components | SmartAbilitiesActionCoordinator.lua:842-851,1373-1391,1544-1563 current world and first contact; exact native handler/pool snapshot:2743-2955 | Live transaction retains target/anchor/context across callbacks. Anchor only valid under current generation; reacquire actual component/world before native use. F03 evidence issue separate from lifetime. |
| Projectile intercept | SmartProjectileIntercept.lua:88-105,366-387; native actor/unit conversion and closest/all hit tuples; tracker around :598 | Reject malformed tuple, finite distance, correct Actor. Per-target prediction state not proof of native lifetime. No specific retired world path isolated beyond C02. |
| Puzzle scanner | SmartPuzzleSolver.lua:150-181,260-267,334-369,395-454; native scanning.lua:69-111; InteractorExtension init:21-32,433-471 | Closest distance #3, Actor in all-hit #4; weak retired exact zone/interactor owners, state/disable/unload cleanup; ScannerOverlay:24-39,39-104 clears targets. Tuple fix already present. Do not reopen without demonstrated defect. |
| Player/component/weapon context | SmartCombatContextProvider.lua:16-68,350-367,567; current player manager, connection and _players_by_peer identity | Weak row/positions and per-frame/mission caches; current player cache validates native manager identity and not __deleted. Reset at mission boundaries. Existing checks not a proof of every external extension lifecycle. |
| Native vectors | Native immediate queries return Vector3/Quaternion values; existing committed anchor and deferred push use boxed orientation/point | Do not retain temporary native vectors across frames unboxed. Preserve actual existing boxes and exact current generation. Individual dynamic native APIs not all traced to C implementation. |

No specific additional retired-world defect was demonstrated in the current-world immediate queries. C02 is a real source access/retention gap, not evidence that it caused the reported crash. An optional finite-distance guard can reject a malformed hit tuple; it cannot establish ownership of a retired world. The RuntimeFix2 log/dump is not in this input set, so previous log dates/stack labels are not independently reverified. Preserve separate C03 evidence boundary.

## 5. Complete 71-mark melee inventory and route-specific resource modeling
The CSV is the individual 71-mark record. It contains exact native template, native action families, literal Light/Heavy actions and chain edges with source line, conditional/native effect fields, native special class and actual resource/stance source, production path, fixture field map and evidence boundary. Different marks remain separate even when they share the same implementation. The planner is not missing its legal graph: `SmartMeleeWeaponCatalog.lua:146+ -> SmartMeleeTargetGeometry.lua:89-170 -> SmartMeleePlanLifecycle.lua:196-197 -> SmartMeleeCombatPlanner.lua:509-756 -> SmartMeleeDecisionEngine.lua:772+ -> current executor/parser`. Missing specialist projected state is the issue.
| Native class | Marks | Retained second-pass interpretation |
|---|---|---|
| WeaponSpecialDeactivateAfterNumActivations | 9 | Native qualifying damage-window exit (including qualifying abort) and renewed active duration; current projected count only specific scored contact. Preserve count and actual native refresh. |
| No explicit class in template | 36 | No inference that a native class exists; actual direct action-specific graph remains in each row. |
| WeaponSpecialShovels | 4 | One qualifying action and existing activation; compare exact native route, not reset on target. |
| WeaponSpecialActivateToggle | 3 | Persistent toggle, including Transonic and other mode variants; preserve target change. |
| WeaponSpecialKillCountCharges | 4 | Two Force Greatswords and two Dual Shivs; actual kill/passive/decay, activation vs projectile debit distinct. |
| WeaponSpecialWarpChargedAttacks | 2 | Two native charged Force Sword variants; preserve existing contact rule. |
| WeaponSpecialExplodeOnImpactCooldown | 2 | Two explicit classes with actual impact and cooldown. |
| WeaponSpecialExplodeOnImpact | 1 | One explicit class, not all powermaul names. |
| WeaponSpecialHitCharges | 1 | Arc current per-sweep and shout balance present. |
| WeaponSpecialBlockCharges | 2 | Two shield mauls; native block/passive/activation/shout cost. |
| WeaponSpecialCharging | 4 | Four charging marks; 2h and p2 Power Swords, exact Overheat. |
| WeaponSpecialCooldownCharges | 1 | p3 Power Sword native recharge and activation gate. |
| WeaponSpecialSelfDisorientation | 2 | Two thunderhammers; actual condition-dependent disorientation/abort. |

### 5.1 Individual specialist families and precise state transitions
`SmartMeleeSpecialSemantics.lua:native_contact_activations:6-49` models specific contact classes; `runtime_special_state:249-275` already reads actual live count/required/max. `build_plan:563-650` populates active contact count and expiry only for recognized branches. `Engine.choose:815-821,980-982,1054-1064` admits powered variant with nil counter and decrements current contact count on selected sweep or powered shout. The appropriate change is to extend the existing projected state, not replace the graph or add a new executor.
| Family / marks | Native resource transition | Existing support and exact remaining work |
|---|---|---|
| Arc Maul powermaul_p3_m1 | WeaponSpecialHitCharges; inactive actual hit/passive acquisition, active native sweep/shout cost; template:2155,2219-2220 equal cost in this pin | Already models observed active balance and separate powered shout debit. Preserve; do not add a competing class or reactivation on target. |
| Shield Power Mauls p1_m1,p1_m2 | WeaponSpecialBlockCharges:30-82; actual blocked_attack/passive; template:1345+,1554+; native action_weapon_shout:139-157 activation charge, not every sweep; ignore_activation_charges matters | Existing count gate but not exact across-action block/shout/activation projection. Track current balance, future conditional acquired charge vs actual debit, active/expiry. No spend based on predicted block. |
| Power Swords 2h p1_m1,p1_m2 and p2_m1,p2_m2 | WeaponSpecialCharging:23-83, native Overheat.increase_over_time and charge/lockout; actual immediate sweep transition | Four marks in CSV, not two. Use current heat, native duration and legal release/lockout; model exact native transition in existing beam. No universal threshold. |
| Power Sword p3_m1 | WeaponSpecialCooldownCharges:10-63: actual debit at activation, recharge depends on cooldown and active duration | Existing runtime charge and dedicated Power Sword gate. Reconcile only missing projected future activation/recovery, not arbitrary recharge credit. |
| Force Greatswords 2h p1_m1,p1_m2 | WeaponSpecialKillCountCharges:33-57,78-136; qualifying kill or recently hit dying, breed gates, decay; forcesword_2h_p1_m1:2384-2420 active duration=3, clear_charges_on_activation; ActionActivateSpecial:60; native wave | Current dedicated Force Greatsword gate real. Model primer/activation clear, wave/discharge and expiry across chosen graph; forecast kills separate, actual native receipt required for next spend. |
| Other Force Swords, shovels and explicit explosive mauls | Native WarpChargedAttacks, Shovels, ExplodeOnImpact and ExplodeOnImpactCooldown; exact active duration/cooldown and consumption | Existing one qualifying sweep contact state. The WORK_STATE statement of five explicit explosive classes is inaccurate: native explicit classes are 3 (ogryn_powermaul_p1_m1, powermaul_2h_p1_m1/m2); other direct action special semantics must not be guessed from name. |
| Deactivate-after-N | Native class damage-window exit and qualifying abort; active refresh and count | Extend projection only to actual relevant native graph event. Do not price every activation as one hit; preserve actual live count/expiry and current correct route. |
| Thunderhammers | WeaponSpecialSelfDisorientation:42-94 actual hit/abort, only_deactive_on_abort, hazard checks, self-disorientation | Represent native post-contact opportunity/cost and exact deactivation/abort conditions; not unconditional one-hit countdown. |
| Transonic paired blades and other toggles | Native transonic_sword_transonic_knife_p1_m1:3160 ActivateToggle; actual mode graph | No proven new Transonic gap. Preserve current native toggle and exact mode L/H. No reset on target change. |
| Dual Shivs both marks | Native kill-count charge and projectile ActionShootProjectile; exact throw availability | Both use current exact lethal reach helper but miss nonlethal/continuation comparison; M02-SHIVS. No unmatched RPC damage credited. |

### 5.2 Dual Shivs comparison
`SmartMeleeDualShivsThrow.lua:173-204,286-302,369-390` calls the exact one-contact lethal alternative in `SmartMeleePlanLifecycle.lua:288-305`. Keep that helper for existing consumers. Add a scalar view of the existing fresh planned first contact (same unit, health, pose and generation), supported damage/control/continuation and time, and compare with native throw startup, flight where available and actual charge. The existing first-contact recheck and commitment remain. This is a forecast, not an observed hit; `SmartDamageEvidence44.install_hooks` does not recover an action identity from unmatched client RPC reports. Both mark-specific native templates and acceptance maps are retained in CSV.

## 6. Complete 65-position ranged inventory
The CSV retains every historical ranged mark, all literal native fire configurations and action/chain declarations, projectile/charged/pellet/burst/auto mode fields, alternate ammo/special actions, actual native resource field, current trigger/profile/target path, and exact fixture matrix map. Native registry count is 65 historical templates; 63 direct ranged player-item assignments, Missile Launcher Blitz non-secondary slot and unresolved Needle Pistol M3. The UI-only Laspistol P1 M2 alias is not silently assigned to another template or added as a new denominator. A separate actual backend item.weapon_template witness is required for M3 and the UI alias.
`SmartFireCycle.lua:266-376,424-500` derives current native effective action/fire family/cadence. `SmartWeaponProfiles.lua:84-167,210-239` and `SmartAimingTargetEvaluation/Selection` provide native armor/spread/falloff/target value. `SmartAimingRuntimeAndLifecycle.lua:special_value137:1114-1184` requires same verified ordinary shot, shell fields, actual slot, `ranged_load_special`. This is a shell-specific contract, not absence of normal ranging or native special executor.
| Native special family | Verified behavior / comparison boundary | Unit |
|---|---|---|
| Five alternate shell marks | Existing native shell loader, exact conditional burn/cleave and separate native ammo path. Preserve. p3_m1 flashlight is not an alternate-shell model. | Preserve / A02/A05 |
| Needle Pistol M1/M2/M3 | Native action_cycle_chem and fire_special_configuration; active config resolver already reads current native mode. Proactive normal vs chem mode not shell-load contract. M3 backend unresolved. Source p1_m1:271-283,357-369,519-550,862. | R01-CHEM |
| Dual Stubpistol p1_m1 | Native L/R twirl -> special native hitscan, multi_fire_mode=single; native selected configuration must be resolved. SmartFireCycle.resources:583-605 rejects non-alternating multi-config; actual current mode/pool needed. | R01-CHEM |
| Gauntlet | Native action_start_special -> action_execute_special, melee_explosive. Existing native defense execution, no shell-specific ordinary/special offensive value. | R01-CONTACT |
| Shield Pistol | Native light/heavy bash from false HOLD. Actual defensive timing exists; fix ownership first. Do not price/execute unsafe contact. | C01-HOLD; R01-CONTACT conditional |
| Other actual contact actions | Arc rifle bash; autogun p3 bash; lasgun p2 stab/slash; Ogryn heavy-stubber/ripper stab and thumper bash; shotgun bash; other contact candidates in CSV. Shared timing/geometry exists. Add exact offensive comparison only where native damaging/effect branch supports it. | R01-CONTACT family review |
| Pure push / defensive / utility | Autogun/bolter/boltpistol/laspistol/flamer push candidates and flashlight toggles do not by name prove offensive omission. Preserve defensive effect and native safety. | No automatic mark defect |
| Missile launcher | Native Blitz, not secondary weapon. Existing non-secondary-slot proof and own F/G native projectile/backblast. | F03-SETTLE; A05-MATRIX |
| Staff | Actual native per-variant charge/primary/stream graph; adaptive implementation present, no blanket threshold. | R02-STAFF review |

### 6.1 Four Staff variants individually
- `forcestaff_p1_m1` - `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_staffs/forcestaff_p1_m1.lua`. Literal native actions: action_wield@208-230:wield; rapid_left@231-315:spawn_projectile/shoot_pressed; action_charge@316-406:overload_charge_position_finder/charge; action_trigger_explosion@407-462:trigger_explosion; action_stab_start@463-512:windup/special_action_hold; action_swipe_start@513-558:windup/nil; action_stab@559-653:sweep/nil; action_stab_heavy@654-749:sweep/nil; action_swipe@750-846:sweep/nil; action_swipe_heavy@847-942:sweep/nil; action_vent@943-998:vent_warp_charge/vent. Current adaptive controller and native policy already handle exact current fraction, minimum, remaining time and Peril; only source-proven variant-specific omitted native option warrants code change. See its exact fire and condition fields and fixture map in CSV.
- `forcestaff_p2_m1` - `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_staffs/forcestaff_p2_m1.lua`. Literal native actions: action_wield@246-267:wield; action_shoot_flame@268-372:flamer_gas_burst/shoot_pressed; action_charge_flame@373-446:overload_charge/charge; action_shoot_charged_flame@447-519:flamer_gas; action_stab_start@520-569:windup/special_action_hold; action_swipe_start@570-611:windup/nil; action_stab@612-706:sweep/nil; action_stab_heavy@707-802:sweep/nil; action_swipe@803-899:sweep/nil; action_swipe_heavy@900-995:sweep/nil; action_vent@996-1048:vent_warp_charge/vent. Current adaptive controller and native policy already handle exact current fraction, minimum, remaining time and Peril; only source-proven variant-specific omitted native option warrants code change. See its exact fire and condition fields and fixture map in CSV.
- `forcestaff_p3_m1` - `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_staffs/forcestaff_p3_m1.lua`. Literal native actions: action_wield@255-277:wield; rapid_left@278-362:spawn_projectile/shoot_pressed; action_charge@363-441:overload_charge_target_finder/charge; action_shoot_charged@442-536:chain_lightning; action_stab_start@537-586:windup/special_action_hold; action_swipe_start@587-632:windup/nil; action_stab@633-727:sweep/nil; action_stab_heavy@728-823:sweep/nil; action_swipe@824-920:sweep/nil; action_swipe_heavy@921-1016:sweep/nil; action_vent@1017-1072:vent_warp_charge/vent. Current adaptive controller and native policy already handle exact current fraction, minimum, remaining time and Peril; only source-proven variant-specific omitted native option warrants code change. See its exact fire and condition fields and fixture map in CSV.
- `forcestaff_p4_m1` - `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_staffs/forcestaff_p4_m1.lua`. Literal native actions: action_wield@207-229:wield; rapid_left@230-314:spawn_projectile/shoot_pressed; action_charge@315-403:overload_charge_target_finder/charge; action_shoot_charged@404-467:spawn_projectile/shoot_charged; action_stab_start@468-517:windup/special_action_hold; action_swipe_start@518-563:windup/nil; action_stab@564-658:sweep/nil; action_stab_heavy@659-754:sweep/nil; action_swipe@755-851:sweep/nil; action_swipe_heavy@852-947:sweep/nil; action_vent@948-1003:vent_warp_charge/vent. Current adaptive controller and native policy already handle exact current fraction, minimum, remaining time and Peril; only source-proven variant-specific omitted native option warrants code change. See its exact fire and condition fields and fixture map in CSV.

Current `SmartStaffController.lua:1214-1300,1321-1349,1423+,2177-2220,2438-2450` and `SmartStaffPolicy.lua:543-545,597-672,772-851` distinguish native primary/secondary alternatives and safe emergency finish/recovery. The four Staff graphs have different native costs/effect shapes. No newly demonstrated missing adaptive release path; row 26 remains implemented awaiting validation. Preserve pending vs active, manual handoff and actual Peril, no universal charge target.

## 7. F/G 63-position native audit and complete production-family settlement
All 56 historical exact identities are listed separately in the CSV, plus six delegated identities and native inactive placeholder. The native definition includes exact cooldown/charge/talent expressions and aliases, action table or generator, target/placement/continuation/terminal mapping, existing controller owner and exact full-route fixture status. No common cooldown. Literal values such as talent_settings references remain symbolic rather than guessed. Dynamic runtime talent combinations and actual effect/regen/terminal witnesses remain external. F/G selection is `SmartAbilitiesPolicy.candidates -> candidate:744-1595 -> SmartAbilitiesActionCoordinator` native snapshot and action gate `-> Policy.begin/step -> SmartAbilitiesInputRuntime.bind:36-231 -> native ActionHandler/effect -> coordinator receipt -> Policy.settle_native_activation18/done -> native return`.

### 7.1 Final individual dispositions

See section D below and the FINAL CSV, which replace the second-pass partial/family-review labels.

### 7.2 Exact terminal predicates - narrow F03 to demonstrated weak branches
| Predicate / phase | Existing contract | Remaining correction |
|---|---|---|
| capture_native24 / ordinary_native_started24:2743+,2774-2816 | Ordinary native expected template, fresh fixed/start/context/raw and native terminal or qualifying effect; same-pool debit | Keep. Claw explicitly nonordinary; do not count action-name alone. Actual native effect and later progress distinct. |
| resource_spent18:2847-2851 | Same pool and charge or resource decreases | Retain same generation/cast correlation. No universal debit for Peril-only channel. |
| quick_flash18:2828-2845 | Exact native weapon/slot/context, shot count/time | Keep dedicated path. Native base_template_settings.lua:223+ quick flash uninterruptible spawn, fire_time .25, total .55, own ability cost. Knife native action at :163+. |
| deployment_observed18:2852-2884 | Drone native fire time or Stimm real place state and matching pool | No generic action-only replacement. |
| syringe_use_observed18:2885-2905 | Running native _did_use and same pool/action | Preserve native self-use and current offensive talent gate. |
| throw:2920-2940 / settle_before_yield18:2942-2955 | Fresh action context/start and spawn proof plus matching pool; native release/return | Existing stronger route. Check alternate phases only where actual bypass; committed anchor stays. |
| shield_release_observed18:3385-3402 | Exact current placement and matching debit | Existing strong shield release. No claim shield is just action-name completion; wall and dome native effect distinct. |
| action_observed:4419-4468 / Policy.observe:2246-2259 | For unlisted nonordinary routes, action observation + settling delay can count success | Prevent mere name+delay from completing route that needs dispatch/payment/terminal. Inspect actual route-specific success reason. |
| Policy.step:2185-2229 chain/Brain/Relic/missile | Channel observation plus elapsed/geometry/veto, missile item_fire_observed + blast seen can lead to successful reason | Separate native start/live effect/Peril/payment/actual end/cancel; missile requires same committed pool debit. Distinguish cancellation from completed actual effect. |
| Policy.step:2324-2344 wait-throw/return-native | Existing actual dispatch + own spend early settles, timeout unconfirmed | Preserve; do not blanket rewrite grenade release. |
| done:1823-1849 / settle_native_activation18:1852-1865 | Successful reason + action_observed and matching native settle helper | Require exact route-native witness for each successful reason. Start, payment, effect and terminal distinct; do not invent server hits. |

### 7.3 Effect economy and talent-specific distinctions
Resource.observe:62-108 already reads live regen/pause/cap, renewable_throw_payment:116-179 distinguishes actual readiness and payment, priority_bonus:211-234 values use. Veteran stance window:319-369 and non-Veteran stance:370-409 use actual equipped and native effect/reload context in supported branches. Keep these substantive implementations. Where a family still prices static pressure rather than actual eligible weapon/ally and remaining effect, extend that specific native route with verified native buff duration, current effect and actual opportunity; never add a universal cooldown. Finite grenade, renewable/talent-replenished charge, Friend Rock, Assail reserve, Scrier vent, Syringe and native paused pools differ. Native Punk Rage start and actual exit statistic differ (`broker_buff_templates.lua:570-754`, `stat_definitions.lua:7172-7205`). Native Telekine plane vs dome geometry differs. A current pool debit is not by itself proof of effect. Static source does not establish a universal excessive conservation rate. This bounds F01-ECONOMY.

## 8. Deep Assail review - exact defect and proposed implementation
`SmartPsykerPlanner.lua:162-170` computes native available shards and effective Peril, stays below 1 and excludes exploding state. `assail_secondary:171-189` requires cleave, finite radius and chain_los, enumerates legal noncontrolled candidates and records only nearest; final LOS check tests only nearest. Thus when nearest is blocked and another legal visible candidate exists, group credit is incorrectly zero. Native `true_flight_throwing_knives.lua:79-131,173-205` considers radius, already hit/owner, angle/distance and server retarget. Do not model this as guaranteed client secondary hit.
`M.assail:190-259` computes available, startup, window, possible, needed, completion, damage, priority, group value, actual native cost/cadence and ranged/melee alternatives. `M.assail_followup:260-271` computes reserve-adjusted available, then calls `M.assail(s,strategy,nil,false,true)` without passing it. The ranking can award completion/finish bonus using the reserved shard despite later payment safety. Correct this at the input to all scoring, not merely after ranking. Existing initial calls in `SmartAbilitiesPolicy:555-600,1099-1153` and followup path `1830-1843,2072-2149`, Coordinator `4593-4629,4679-4682` must be checked for detail.available/needed consumers.
Proposed minimal function-level change for the reserve defect (new optional local parameter, not a new API):
```lua
-- In the existing M.assail function, replace its signature and capacity setup.
-- The rest of the existing native checks and score calculation stay unchanged.
function M.assail(s,strategy,preferred,last_shard,following,max_available)
    local model=s and s.psyker
    local mode=model and model[strategy]
    local pool=s and s.abilities and s.abilities.psyker_throwing_knives
    local available=M.assail_capacity(s,mode,pool)
    if max_available~=nil then
        if not finite(max_available) then return nil end
        available=math.min(available,math.max(0,math.floor(max_available)))
    end
    -- Continue existing function at its current available<1 guard.
```
This is a proposed edit of the function prologue, not a standalone runnable module. In the actual `M.assail_followup`, replace the existing call with `local e,v,detail=M.assail(s,strategy,nil,false,true,available)`; where the downstream field is intended as feasible action budget, return `available=detail.available`, or retain a separate native capacity field with explicit semantics. Never increase either cap. Keep `needed` a forecast and current dispatch dependent on exact paid shard and fresh native admission. `max_available` is a proposed new local parameter, not an existing native field.
For secondary selection, preserve same live snapshot, hit-mass/armor/Peril gates and existing eight first-target bound. Maintain a small bounded nearest eligible shortlist with deterministic ordering; try a second visible candidate after blocked nearest within the common remaining optional budget. Reuse candidate enumeration between rapid and aimed only for same snapshot, evaluate their distinct radius/trajectory/armor/cost/damage; native angle ordering only when available. Credit at most conservative one secondary, preserve cap/last-shard policy. No guaranteed native hit/retarget, no server receipt invention. Queue F02-ASSAIL specifies actual callers and invariants; S03-BUDGET owns shared optional budget.

## 9. Smart Penances and exact native objective events
`applicability.lua:530-560,615-670,1187-1295` establishes current mission/build eligibility; `smart_build_optimizer.search_tree:689-780` scores eligible goals and alternatives; `smart_penance_dynamic_build28:338-404,453-519` uses managed preset validation/readback; `smart_auto_penance:200-303,409-503` owns pending attempts and native progress. `SmartAbilitiesPolicy.penance_links:200-239` already integrates some F/G. `SmartPetConfigAndContext.lua:_penance_target_active:34` is a predicate with no direct call found in reviewed SmartPet modules. The existing SmartPet owners below are actual insertion points, not a new controller.
| Native objective/stat | Native qualifying event and restriction | Current owner / missing integration |
|---|---|---|
| cryptic_servo_skull_medicae_helps_hogtied_ally / knocked_down / netted | stat_definitions:7489-7516 creates exact state-specific native stat, hook_cryptic_servo_skull_medicae_helps_ally; bt_inject_syringe:211 actual native help event; Cryptic archetype | Applicability:640-641 native talent dependency, current SmartPetMedicaeTransactions._heal_auto_candidate:335 and _auto_heal_tick:401. Connect eligible state + native help/progress receipt to Advisor, not generic healing. |
| cryptic_servo_skull_hacking_on_mission_cm_habs / cm_raid / lm_cooling / op_train | stat_definitions:7518-7551 exact mission include_condition and hook_cryptic_servo_skull_hacking_completed, BT hack decode :137,152 | Applicability.cryptic_mission_routes:615-670; SmartPetHoundSkullState._auto_hack_find_target:217, _auto_hack_send:289, _auto_hack_tick:377 and request_data_interrogator_hack:505. Exact completion/mission/mode/progress, not order request. |
| cryptic_servo_skull_hacking_on_expeditions | stat_definitions:7552-7565 requires game_mode_name==expedition; same actual completed native hook | Same owner but distinct native mode and stat. Do not satisfy mission-specific stat via generic Expedition order. |
| cryptic_servo_skull_flamethrower_unique_kills_on_single_use | stat_definitions:7566-7583: flame_attack_start clears; unique_minion_hit increments; companion_servo_skull_actions:86-87; bt_shoot_flames_action:21,90,212-213 records once for hit_unit. Despite stat name, actual hook is HIT, not necessarily kill. | Applicability:461 native talent; SmartPetPurgatorTransactions._flame_pick_candidate_body:427, _flame_pick_candidate:663, _auto_flame_tick:711. Use exact native action/event/readback, not estimated unique targets or kill assumption. |
| cryptic_weapon_malfunction_applied_on_elite_ranged | stat_definitions:7596-7608 exact native hook; cryptic_buff_templates:803,1355; actual elite ranged malfunction application | Applicability:665 exact alternative native dependencies, existing Discharge/Arc owner and SmartPetDoctrineAndCommands._auto_f_tick:613+. Native effect/progress event, not generic attack. Only actual native eligible link. |
| Psyker shield damage counted objective | Native health/stat identity distinguishes applicable wall/dome; current Policy penance_links and Advisor shield_damage_pending | Keep current identities, actual effect and wait for field end/progress. Do not equate any shield placement with counted damage. |
| Broker Punk Rage / Stimm Field | Native stat_definitions:7172-7205 distinguishes Punk Rage start/damage/actual exit; native effect windows | Current active F/G pending and native progress support; strengthen weak settlement only where F03 demonstrated. No retry before effect and progress settle. |
| Other verified native talent/build and mission goals | Native achievement/stat and exact talent eligibility, current managed preset | Current optimization/managed save/readback real. Preserve Volley Fire native buff + elite flag and already linked goals. Full native objective inventory beyond these explicit reviewed families is not exhaustively mapped to active controllers; no fabricated new automation. |

Medicae, hacking, Flamethrower and malfunction changes must preserve manual pet commands, current native target safety, native mission/player and actual current progress version. No writes to game stats; no fake completion. For N02, `stat_definitions:4412-4433` requires whole_mission_won, difficulty data set to 4, native accuracy and remaining_secondary_ammo==0. `veteran_accuracy_finish:205-232,282-371,374-405,417-467` and ResponsiveTrigger:140-162,221-312 support one exact single hitscan/one-shell/finite single-config hitscan burst/one-round automatic stop. Existing opt-in/advisory, late-join and finale gates stay. Additional pellet burst only with exact per-shell native debit and native attack/accuracy settlement, not one pellet = one trigger; selected config only when actual config/debit is proven. Charged/projectile/explosive/ambiguous multi-config remain excluded where no exact correlatable evidence. Preserve one intended trigger, successful complete mission and no fabricated hit evidence.

## 10. Native retention, callbacks and long-session memory
The approximately 55-minute ~1 GiB historical reservation is an external observation, not an allocation-owner measurement. C02 bounded retention of one cached extension graph after disable is confirmed. No other monotonic heap-growth root cause is established in the inspected source. The table maps actual persistent owners and their insertion/retirement boundaries; where static bound is not demonstrated it is explicitly marked. Do not force GC, raise heap ceiling, reopen completed Information Overload, or blame a module from the crash alone.
| Structure / exact definition | Insertion and retained value | Existing eviction, disable/mission boundary and conclusion |
|---|---|---|
| Aiming targeting owner - ConfigurationAndContext:316-376 | Strong extension/unit/current owner cache via native targeting capture/fallback; native extension contains physics/raycast/components | Gameplay exit RuntimeAndLifecycle:1272-1338 clears roots. Reset/disable/unload :129-185,1365-1387 missing equivalent; bounded stale owner confirmed. C02. |
| Aiming combat snapshots - RuntimeAndLifecycle:95-185 | Current target snapshots and Staff/Plasma state, live current action/target | Reset and specialized reset Staff:2445-2450, Plasma:717+ clear. No monotonically growing target cache proved; cross-callback native owner C02. |
| Core context provider - SmartCombatContextProvider:16-68,350-367,567 | Weak target/context/ammo/profile rows per frame/mission, current local-player cache | begin_frame/reset and manager/player/connection validity; cardinality live snapshot, exact max not proved. No current stale-registration bypass established here. |
| Melee scene - ThreatContext:69-126,210-240 | Scene snapshot and scratch unit buffers (0.15 s reuse) | Scratch buffers cleared after use and teardown. Cache time-limited on use; no monotonic retained-unit growth shown. |
| Melee NativeDamageCache:119-131,220-253 | Strong context per-decision cache; weak per-unit/action maps and scalar profile signatures/native_inputs; cap native queries | Replace on context/template/epoch/expiry; native query count bound. Current retained context can survive until replacement/reset, actual lifetime beyond idle requires audit of all resets; no proved unbounded growth. |
| Melee NativeActionGraph:383-384 | Weak-key graph caches, static native action/template data | Weak-key/value-backreference semantics need care in LuaJIT. Static template count finite; actual retained dynamic key graph not established. No claim weak tables alone guarantee release. |
| Aiming TTK planner:19-31 | Per-call cache/prior_scores/live_scores, keyed by current point | Local call scope, no persistent monotonic cache demonstrated. |
| ProjectileIntercept:598 / StaffController:123,139,1649 | Per-target tracker and weak soul/cache paths | Current tracker/owner state and controller reset; exact retained dynamic reference cardinality beyond mission requires native evidence. |
| Core EventBus:111-159 | Pending event queue with references | 96 slots, clears/reset; exact cap demonstrated. Ensure pending native owner not used after retirement. |
| Core PerformanceBudget:18-54,138 | Optional job closure queue, job_keys, running_job52, queue generation | Max queued 32, drain max 8; cancellation/reset generation drops stale jobs; running closure bound one. S03 reuses existing cap and retirement. |
| Core WeaponMissionHooks:90-110,143-163,195-208,320-354 | Weak actions/contacts/shells/known_names/weapon_cache/info_cache, recent_profiles, active attack/emission, current local player cache, inv_cache per-slot strings, unit_cache | Mission begin clears major caches; finish clears pending reports/active/actions/contacts/recent and weak maps. inv_cache holds identity strings, not full inventory. unit/player cache retains limited references until refresh; no proven increasing retention. Require exact idle/mission teardown measurement. |
| OutcomeBridge:15,47,317 / LearningEngine:144,370 | Per-mission outcome state and pending weak defense state | Mission reset/flush paths present; retained dynamic event cardinality not fully established. Do not delete telemetry merely for being persistent. |
| SmartPetLifecycle:285+,418-423,473+,558+ | Current order state, pet order history, rescue/response and heal/flame native context | Gameplay transition resets state/history; disable/unload clear relevant order/restore/highlights. No full upper bound for order history proven in this audit; measure cardinality and late callbacks. |
| Puzzle ScannerOverlay:24-39 / SmartPuzzleSolver:334-369,395-454 | Current scanner/interactor/target set, weak retirement tracking | Exact state/disable/unload cleanup and weak retirement. No second tuple or monotonic retention defect isolated. |
| BetterInventory customization store:10-14,135-201,321-353 / editor:16,164,786-794 | Persistent item customization pending flag and deleted gear IDs; pending editor closure | Explicit take/clear and editor pending clear. This is not proof of inventory/catalog async lifetime; full asynchronous promise, inventory view and catalog retention attribution remains uninspected. No reopening without demonstrated defect. |
| AutoTitleContinue:10-42 / Core InputAndLifecycle_03:442-468 | Native callback owner and module hooks/teardown | Exact splash owner cleanup and existing Core disable/unload. Repeated init and late callbacks require exact runtime witness. C02 separate missing root retirement. |

Required external memory observation: exact current source/harness; sustained session beyond historical 55 minutes, repeated equivalent hub/mission/inventory workloads; peak/steady/after-transition Lua VM accounting, native allocator and machine RAM separately, GC stalls, actual retaining-owner/callback/queue counts, retained context after disable. The separate historical console/dump is not supplied. No forced GC or heap ceiling change; no inferred crash attribution.

## 11. Shared cooperative 3 ms performance budget
Existing Core owner `SmartCombatPerformanceBudget.lua:56-108` resets frame_spent and frame_serial on `tick` from RuntimeServices:98; begin_optional/finish_optional tracks CPU and a 1 ms optional cap. FeatureBridge:272-288 integrates context frame and queued event work. Melee `plan_budget45:67-95` creates independent os.clock + .003 deadline for build_plan, called from PlanLifecycle:196-197; it is not the common Core optional owner. Assail `assail_secondary:171-189` scans the enemy snapshot for each of up to eight first targets per mode, and Policy:1119-1120 calls rapid and aimed separately. Aiming _choose_candidate:700-794 and optional challenger refresh, Defense optional nonurgent extra evaluation are additional competing work, not permission to throttle urgent scans.
Use existing common owner and frame/simulation identity. Pass remaining deadline/stop token into optional melee frontier and beam, bounded Assail shortlist and repeated neighbor work, optional Aiming/Defense comparisons. Share only same-snapshot neighbor enumeration/geometry with the same valid owner; actual mode damage/armor/Peril and target/pose are separate. Avoid a new scheduler, global cache or duplicate time charge for nested scope. Preserve actual emergency defense, manual input, native settlement/release and mandatory revalidation regardless of optional stop. Current safe partial result or current fallback if deadline expires; fail closed for offense if snapshot invalid. Reset snapshots on unit/slot/action/world/clock generation change. No measured 3 ms compliance. External equal-work and tail/alloc/ray evidence required with 170 direct, 20 equal-work, 12 profiles and seven determinism variants.

## 12. Dead-code closure

See section G below for individually verified removal boundaries; original PenanceAdvisor and validation binding findings are retained there.

## 13. Acceptance infrastructure - current-only, no execution
Current-only package/current_acceptance18 already exist and must be reused. All historical reference positions and raw evidence retained, paired-only gates NOT_EVALUATED_NO_BASELINE. None of the following was executed.
| Inventory | Frozen denominator / source result | Required correction |
|---|---|---|
| Historical gates | 19 required_offline definitions in RELEASE_GATE_143.csv; separate LuaJIT, LIVE and legacy R4 rows | Preserve exact definitions and historical pairing; no baseline. |
| Melee | 1846; 1808 scenario mapped, 38 native absence | Exact current field and authenticated native absence, no invented PASS. |
| Ranged | 1560; 1210 mapped, 240 proof-tagged, 110 unmapped | Exact field evaluator direct/resumed, fill actual missing applicable case/evidence; unresolved item identity remains. |
| Native fire | 2286 positions / 804 join keys / max 20 multiplicity | A02 consume distinct current verified marker occurrences; raw output/context/start/terminal; no receipt reuse. |
| F/G | 56 historical full routes, two exact registered, 54 missing; four contract rows; six active delegated and inactive placeholder | A03 current existing harness adapters and separate extra proof, exact route admission/release/payment/effect/terminal. |
| LuaJIT | Real LuaJIT 2.1 and compiled prototypes, 55-upvalue ceiling; Lua 5.4 supplemental | A04 dependent stages blocked unless exact current real toolchain compile PASS. |
| Current direct benchmarks | 170 =34 categories *5 | Exact independent expected keys/counts; not interchangeable with 20 equal-work. |
| Equal work | 20 | Same actual work, distinct exact receipts. |
| Profiles | 12 required fresh; old archived rows not transferable | Current exact profiling proof. |
| Determinism | Seven variants | Exact current receipts. |
| SMM | 81 cases including 40 replays | Exact native/current raw case and replay evidence. |
| Native/live/memory/IO/SA | Separate from controlled fixtures | Authenticated source/native provenance and exact current external witnesses; no constant NOT_VERIFIED when adequate proof supplied, no release approval. |

### 13.1 A02 distinct observation identity and normalized accounting
`current_acceptance18.py:471-491,573-595` groups historical row keys and uses matching fresh marker as membership proof, not one-to-one occurrence. Independently counted 2,286 historical rows and 804 keys, max multiplicity 20. Fresh logical identity must bind exact source/harness/run/suite/scenario/raw output digest and marker ordinal, plus actual native action/shot identity. Direct and resumed output can refer to the same raw receipt; deduplicate. Do not use absolute historical time/context as a fresh equality key. A valid marker can fill only one applicable reference occurrence. Preserve all raw positions and unmatched reasons, failed or invalid start/terminal, no fabricated shot sequence. `A02-FIRE` queue has implementation criteria.

### 13.2 A03 exact F/G route registration
`current_acceptance18.py:492-498,552,596` constructs exact 56 expected `fg18_full_<class>_<slot>_<id>` keys from current inventory. `validation/harness/direct.py:41-72` contains only Adamant Stance and Zealot Knives exact keys. Extend existing fixture adapters by real native family, preserve all original 56 and four legacy input-contract rows separately. Six delegated active identities go to actual existing owner, inactive zero-charge/no-template separately. Generic input fixture cannot be renamed as full native route. Do not require 56 copy-pasted implementations when native behavior identical.

### 13.3 A04 real LuaJIT prerequisite and current runner
`current_acceptance18.py:265-337` builds supplemental launcher and records LuaJIT compile result separately, yet direct/ranged/supplemental depend on Lua 5.4 syntax_ok alone. Existing performance gate already uses real JIT PASS. Require actual LuaJIT 2.1 identity and exact-current compile PASS before dependent execution; missing/wrong/fail distinct receipts, report-only can still read evidence. Preserve external authorization and prerequisite order in AGENTS.md. Actual compatibility and native loader cannot be inferred by static review.

### 13.4 A05 exact-field proof, independent native absence and additional report defects
`current_acceptance18.py:456-470` prioritizes direct PASS over normalized ranged receipt even for ADS/special/non-root field. `ranged_scope18.py:75-103,117-138` has extra field checks; apply common evaluator to direct and resumed. Example Gauntlet ADS mapped at matrix line 2431 cannot be filled by ordinary root alone. Native proof-tagged positions are forced NOT_VERIFIED by current-only path and independent witness intake is disconnected. Add exact-current authenticated native absence and provenance without requiring Git/historical baseline. An absence is a separate valid disposition, not controlled PASS. Unknown backend assignment remains unresolved.
Additional directly read source at `current_acceptance18.py:575-612`: `coverage_status` uses `all()` of filtered historical statuses without checking the expected key set; if the applicable set is empty/incomplete this can be vacuous (source risk, not assertion that normal inventory is empty). Require explicit exact set and expected cardinality. `benchmarks` combines bench+eq status against sum, which by itself cannot prevent substitution; enforce each expected category/replicate and equal-work key independently. `current_native_provenance` constant NOT_VERIFIED, IO/SA constant NOT_ATTEMPTED after presence, native_live_memory can only report NOT_ATTEMPTED or NOT_VERIFIED; authenticated successful evidence cannot be represented by that branch. Keep presence vs provenance vs runtime separate and permit only adequate authenticated exact-current witness to change its status. `implementation_completion` checks only literal PARTIAL; handle every unresolved state deliberately, preserve genuine external blockers. No silent readiness from missing scope or evidence, no automatic release approval.

### 13.5 A01 final packaging and historical corrections
The 11 manifest entries and three stale identities listed above must be refreshed together only in final authorized private packaging using `validation/package_current18.py:27-111,134-148`, current-only preflight:213-242. No source revert, no competing framework. The historical 0312-04 fixture error groups (six grenade dependencies, four Staff clone, four melee special, six ranged conflict/cadence, two camera followups, ten SMM) have the source corrections in test_fg16:237-276, staff_equipment18:5-43/direct:45-56, test141:986-1008/test143:3283-3305, test_production143:303-442, camera_generation18:60-103/test_production143:1246-1305 and test_smm143:204-237,418-429. Keep original assertions, current raw proof pending. Do not import older PASS.



## C. Targeted weapon closure

Native melee state units now split by shared exact resource contract, not duplicate marks. The following marks share one class-specific projection implementation; actual execution remains native-graph driven. For 58 other melee rows this closure does not claim exhaustive symbolic generated graph proof. Their exact dynamic assignment sites and source omissions are recorded in the CSV. This is the principal remaining melee investigation limitation.

### M01-SHIELD - WeaponSpecialBlockCharges

Marks: powermaul_shield_p1_m1, powermaul_shield_p1_m2. Native `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_block_charges.lua:30-82; blocked_attack/passive acquisition`. Native shout debit in action_weapon_shout.lua:139-157. Maintain projected available native block charges and active/expiry across selected actions. Only actual native block/passive read grants usable charge; no debit on ordinary sweep. For powered shout apply the action cost/ignore_activation_charges, then active depletion/retirement as native class dictates.

### M01-HEAT - WeaponSpecialCharging

Marks: powersword_2h_p1_m1, powersword_2h_p1_m2, powersword_p2_m1, powersword_p2_m2. Native `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_charging.lua:26-92; fixed_update, activation/deactivation and on_sweep_action_start`. Use observed inventory overheat_state, charge_level and current charge_template; project overtime only while active and immediate increase at sweep start using actual Overheat rules. Soft lockout keyword differs from hard lockout; do not model as contact debit. Deactivation changes charge_template_name to none. If native rate not resolved, disallow speculative later powered branch, not legal current action.

### M01-COOLDOWN - WeaponSpecialCooldownCharges

Marks: powersword_p3_m1. Native `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_cooldown_charges.lua:6,35-63; UPDATE_WHEN_UNWIELDED and activation debit`. Read max/num_special_charges and native tweak active_duration/cooldown; debit exactly num_charges_to_consume_on_activation. Recovery timer is t+cooldown+active_duration and updates while unwielded. Do not grant a projected charge if actual timer unavailable. Retain native keep_special_active_on_sweep_chain_from_windup and activation conditions.

### M01-WAVE - WeaponSpecialKillCountCharges

Marks: forcesword_2h_p1_m1, forcesword_2h_p1_m2. Native `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_kill_count_charges.lua:33-57,78-136; kill acquisition, decay`. Native activation clears qualifying charges and opens timed wave window per exact mark; wave action/primer and deactivation consume only what the native graph says. Forecast killed-target value without crediting native charge until actual receipt. Do not force activation if native required count/Peril/admission unknown.

### M01-HAMMER - WeaponSpecialSelfDisorientation

Marks: thunderhammer_2h_p1_m1, thunderhammer_2h_p1_m2. Native `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_self_disorientation.lua:42-94; process_hit, finish and conditional abort`. Project exact active deactivation on hit/abort and native recovery/disorientation cost; obey only_deactive_on_abort and actual hit classification. Do not price unconditional special hit or cancel ordinary recovery. Where hit outcome unknown keep separate conservative branches.

### C.1 All 29 remaining ranged contact records

Current `native_special_routes25` already admits exact direct Extra push/sweep and held windup -> false HOLD chain. `special_value137` is shell-only. The following native contact action inventory establishes the missing comparison for damage-bearing routes, not an instruction to attack when defensive/ordinary alternative is better. Laspistol pure pushes remain defense-only. Flamer is a radial native push with actual damage profile, not a zero-damage label. Each row keeps the exact mark, action, native timing and profile. Dynamic live modifiers and actual effects still require later evidence.

#### arc_rifle_p1_m1 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/arc_rifle/arc_rifle_p1_m1.lua:684-774` `action_bash` (sweep, start `nil`). 689:damage_window_end = 0.3,; 690:damage_window_start = 0.13333333333333333,; 698:start_input = nil,; 700:total_time = 1.1,; 740:action_name = "action_reload",; 743:action_name = "action_shoot_hip",; 744:chain_time = 0.85,; 747:action_name = "action_brace",; 748:chain_time = 0.6,; 766:damage_type = damage_types.weapon_butt,; 767:damage_profile = DamageProfileTemplates.shotgun_weapon_special_bash_light,
  - Native profile: shotgun_weapon_special_bash_light native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_damage_profile_templates.lua:1910; 1912:is_push = true,; 1914:stagger_category = "uppercut",; 1916:cleave_distribution = medium_cleave,; 1918:attack = {; 1928:impact = {; 1942:attack = {; 1946:impact = {; 1958:attack = {; 1962:impact = {; 1974:attack = {; 1978:impact = {; 1990:attack = {; 1994:impact = {
#### autogun_p2_m1 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p2_m1.lua:481-575` `action_push` (sweep, start `special_action`). 486:damage_window_end = 0.3,; 487:damage_window_start = 0.13333333333333333,; 495:start_input = "special_action",; 497:total_time = 1.1,; 537:action_name = "action_reload",; 540:action_name = "action_shoot_hip",; 541:chain_time = 0.5,; 544:action_name = "action_zoom",; 545:chain_time = 0.5,; 548:action_name = "action_push",; 549:chain_time = 0.8,; 567:damage_type = damage_types.weapon_butt,; 568:damage_profile = DamageProfileTemplates.autogun_weapon_special_bash,
  - Native profile: autogun_weapon_special_bash native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua:891; 893:is_push = true,; 895:stagger_category = "melee",; 898:attack = {; 908:impact = {; 924:attack = {; 928:impact = {
#### autogun_p2_m2 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p2_m2.lua:467-561` `action_push` (sweep, start `special_action`). 472:damage_window_end = 0.3,; 473:damage_window_start = 0.13333333333333333,; 481:start_input = "special_action",; 483:total_time = 1.1,; 523:action_name = "action_reload",; 526:action_name = "action_shoot_hip",; 527:chain_time = 0.5,; 530:action_name = "action_zoom",; 531:chain_time = 0.5,; 534:action_name = "action_push",; 535:chain_time = 0.8,; 553:damage_type = damage_types.weapon_butt,; 554:damage_profile = DamageProfileTemplates.autogun_weapon_special_bash,
  - Native profile: autogun_weapon_special_bash native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua:891; 893:is_push = true,; 895:stagger_category = "melee",; 898:attack = {; 908:impact = {; 924:attack = {; 928:impact = {
#### autogun_p2_m3 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p2_m3.lua:481-575` `action_push` (sweep, start `special_action`). 486:damage_window_end = 0.3,; 487:damage_window_start = 0.13333333333333333,; 495:start_input = "special_action",; 497:total_time = 1.1,; 537:action_name = "action_reload",; 540:action_name = "action_shoot_hip",; 541:chain_time = 0.5,; 544:action_name = "action_zoom",; 545:chain_time = 0.5,; 548:action_name = "action_push",; 549:chain_time = 0.8,; 567:damage_type = damage_types.weapon_butt,; 568:damage_profile = DamageProfileTemplates.autogun_weapon_special_bash,
  - Native profile: autogun_weapon_special_bash native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua:891; 893:is_push = true,; 895:stagger_category = "melee",; 898:attack = {; 908:impact = {; 924:attack = {; 928:impact = {
#### autogun_p3_m1 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p3_m1.lua:583-676` `action_bash` (sweep, start `nil`). 587:damage_window_end = 0.3,; 588:damage_window_start = 0.13333333333333333,; 596:start_input = nil,; 598:total_time = 1.1,; 638:action_name = "action_reload",; 641:action_name = "action_shoot_hip",; 642:chain_time = 0.5,; 645:action_name = "action_zoom",; 646:chain_time = 0.5,; 649:action_name = "action_bash_start",; 650:chain_time = 0.8,; 668:damage_type = damage_types.weapon_butt,; 669:damage_profile = DamageProfileTemplates.autogun_weapon_special_bash,
  - Native profile: autogun_weapon_special_bash native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua:891; 893:is_push = true,; 895:stagger_category = "melee",; 898:attack = {; 908:impact = {; 924:attack = {; 928:impact = {
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p3_m1.lua:677-770` `action_bash_heavy` (sweep, start `nil`). 681:damage_window_end = 0.3,; 682:damage_window_start = 0.2,; 690:start_input = nil,; 692:total_time = 1.1,; 732:action_name = "action_reload",; 735:action_name = "action_shoot_hip",; 736:chain_time = 0.6,; 739:action_name = "action_zoom",; 740:chain_time = 0.8,; 743:action_name = "action_bash_start",; 744:chain_time = 0.4,; 762:damage_type = damage_types.weapon_butt,; 763:damage_profile = DamageProfileTemplates.autogun_weapon_special_bash_heavy,
#### autogun_p3_m2 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins. Flashlight toggle is utility, not this contact comparison.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p3_m2.lua:647-740` `action_bash` (sweep, start `nil`). 651:damage_window_end = 0.3,; 652:damage_window_start = 0.13333333333333333,; 660:start_input = nil,; 662:total_time = 1.1,; 702:action_name = "action_reload",; 705:action_name = "action_shoot_hip",; 706:chain_time = 0.5,; 709:action_name = "action_zoom",; 710:chain_time = 0.5,; 713:action_name = "action_bash_start",; 714:chain_time = 0.8,; 732:damage_type = damage_types.weapon_butt,; 733:damage_profile = DamageProfileTemplates.autogun_weapon_special_bash,
  - Native profile: autogun_weapon_special_bash native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua:891; 893:is_push = true,; 895:stagger_category = "melee",; 898:attack = {; 908:impact = {; 924:attack = {; 928:impact = {
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p3_m2.lua:741-834` `action_bash_heavy` (sweep, start `nil`). 745:damage_window_end = 0.3,; 746:damage_window_start = 0.2,; 754:start_input = nil,; 756:total_time = 1.1,; 796:action_name = "action_reload",; 799:action_name = "action_shoot_hip",; 800:chain_time = 0.6,; 803:action_name = "action_zoom",; 804:chain_time = 0.8,; 807:action_name = "action_bash_start",; 808:chain_time = 0.4,; 826:damage_type = damage_types.weapon_butt,; 827:damage_profile = DamageProfileTemplates.autogun_weapon_special_bash_heavy,
#### autogun_p3_m3 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p3_m3.lua:592-685` `action_bash` (sweep, start `nil`). 596:damage_window_end = 0.3,; 597:damage_window_start = 0.13333333333333333,; 605:start_input = nil,; 607:total_time = 1.1,; 647:action_name = "action_reload",; 650:action_name = "action_shoot_hip",; 651:chain_time = 0.5,; 654:action_name = "action_zoom",; 655:chain_time = 0.5,; 658:action_name = "action_bash_start",; 659:chain_time = 0.8,; 677:damage_type = damage_types.weapon_butt,; 678:damage_profile = DamageProfileTemplates.autogun_weapon_special_bash,
  - Native profile: autogun_weapon_special_bash native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua:891; 893:is_push = true,; 895:stagger_category = "melee",; 898:attack = {; 908:impact = {; 924:attack = {; 928:impact = {
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p3_m3.lua:686-779` `action_bash_heavy` (sweep, start `nil`). 690:damage_window_end = 0.3,; 691:damage_window_start = 0.2,; 699:start_input = nil,; 701:total_time = 1.1,; 741:action_name = "action_reload",; 744:action_name = "action_shoot_hip",; 745:chain_time = 0.6,; 748:action_name = "action_zoom",; 749:chain_time = 0.8,; 752:action_name = "action_bash_start",; 753:chain_time = 0.4,; 771:damage_type = damage_types.weapon_butt,; 772:damage_profile = DamageProfileTemplates.autogun_weapon_special_bash_heavy,
#### bolter_p1_m1 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/bolter_p1_m1.lua:450-541` `action_push` (sweep, start `special_action`). 454:damage_window_end = 0.3,; 455:damage_window_start = 0.13333333333333333,; 460:start_input = "special_action",; 462:total_time = 1.1,; 502:action_name = "action_shoot_hip",; 503:chain_time = 0.4,; 506:action_name = "action_push",; 507:chain_time = 0.9,; 510:action_name = "action_reload",; 511:chain_time = 0.6,; 514:action_name = "action_zoom",; 515:chain_time = 0.5,; 533:damage_type = damage_types.weapon_butt,; 534:damage_profile = DamageProfileTemplates.autogun_weapon_special_bash,
  - Native profile: autogun_weapon_special_bash native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua:891; 893:is_push = true,; 895:stagger_category = "melee",; 898:attack = {; 908:impact = {; 924:attack = {; 928:impact = {
#### bolter_p1_m2 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/bolter_p1_m2.lua:447-538` `action_push` (sweep, start `special_action`). 451:damage_window_end = 0.3,; 452:damage_window_start = 0.13333333333333333,; 457:start_input = "special_action",; 459:total_time = 1.1,; 499:action_name = "action_shoot_hip",; 500:chain_time = 0.4,; 503:action_name = "action_push",; 504:chain_time = 0.9,; 507:action_name = "action_reload",; 508:chain_time = 0.6,; 511:action_name = "action_zoom",; 512:chain_time = 0.5,; 530:damage_type = damage_types.weapon_butt,; 531:damage_profile = DamageProfileTemplates.autogun_weapon_special_bash,
  - Native profile: autogun_weapon_special_bash native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua:891; 893:is_push = true,; 895:stagger_category = "melee",; 898:attack = {; 908:impact = {; 924:attack = {; 928:impact = {
#### boltpistol_p1_m1 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/boltpistol_p1_m1.lua:454-547` `action_push` (sweep, start `special_action`). 457:damage_window_end = 0.23333333333333334,; 458:damage_window_start = 0.2,; 465:start_input = "special_action",; 467:total_time = 1.1,; 506:chain_time = 0.4,; 509:action_name = "action_shoot_hip",; 510:chain_time = 0.4,; 513:action_name = "action_push",; 514:chain_time = 0.75,; 517:action_name = "action_reload",; 518:chain_time = 0.6,; 521:action_name = "action_zoom",; 522:chain_time = 0.5,; 540:damage_type = damage_types.weapon_butt,; 541:damage_profile = DamageProfileTemplates.boltpistol_weapon_special,
  - Native profile: boltpistol_weapon_special native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/settings_templates/boltpistol_damage_profile_templates.lua:203; 204:is_push = true,; 205:stagger_category = "melee",; 208:attack = 20,; 209:impact = 11,; 211:cleave_distribution = double_cleave,; 213:attack = {; 223:impact = {
#### boltpistol_p1_m2 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/boltpistol_p1_m2.lua:454-547` `action_push` (sweep, start `special_action`). 457:damage_window_end = 0.23333333333333334,; 458:damage_window_start = 0.2,; 465:start_input = "special_action",; 467:total_time = 1.1,; 506:chain_time = 0.4,; 509:action_name = "action_shoot_hip",; 510:chain_time = 0.4,; 513:action_name = "action_push",; 514:chain_time = 0.75,; 517:action_name = "action_reload",; 518:chain_time = 0.6,; 521:action_name = "action_zoom",; 522:chain_time = 0.5,; 540:damage_type = damage_types.weapon_butt,; 541:damage_profile = DamageProfileTemplates.boltpistol_weapon_special,
  - Native profile: boltpistol_weapon_special native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/settings_templates/boltpistol_damage_profile_templates.lua:203; 204:is_push = true,; 205:stagger_category = "melee",; 208:attack = 20,; 209:impact = 11,; 211:cleave_distribution = double_cleave,; 213:attack = {; 223:impact = {
#### flamer_p1_m1 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins. Native inner weapon_special_push attack=30/impact=15; outer attack=10/impact=10 but ordinary armor attack modifiers zero (disgustingly_resilient=1); radial control and inner contact differ. Do not treat all targets in radius as inner damage.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/flamers/flamer_p1_m1.lua:445-505` `push` (push, start `special_action`). 448:damage_time = 0.2,; 451:start_input = "special_action",; 452:total_time = 1,; 478:action_name = "push",; 479:chain_time = 0.9,; 482:action_name = "action_brace",; 483:chain_time = 0.6,; 486:action_name = "action_unbrace",; 487:chain_time = 0.4,; 490:action_name = "action_reload",; 491:chain_time = 0.4,; 494:action_name = "action_shoot",; 495:chain_time = 0.6,
  - Native profile: weapon_special_push native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/settings_templates/bolter_damage_profile_templates.lua:544; 545:is_push = true,; 546:stagger_category = "melee",; 548:attack = 30,; 549:impact = 15,; 552:attack = {; 562:impact = {
  - Native profile: weapon_special_push_outer native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/settings_templates/bolter_damage_profile_templates.lua:579; 580:is_push = true,; 581:stagger_category = "melee",; 583:attack = 10,; 584:impact = 10,; 587:attack = {; 597:impact = {
#### galvanic_rifle_p1_m1 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins. Flashlight toggle is utility, not this contact comparison.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/galvanic_rifle/galvanic_rifle_p1_m1.lua:547-640` `action_bash` (sweep, start `special_action`). 551:damage_window_end = 0.23333333333333334,; 552:damage_window_start = 0.16666666666666666,; 560:start_input = "special_action",; 562:total_time = 1.1,; 602:action_name = "action_reload",; 605:action_name = "action_shoot_hip",; 606:chain_time = 0.5,; 609:action_name = "action_zoom",; 610:chain_time = 0.5,; 613:action_name = "action_bash",; 614:chain_time = 0.8,; 632:damage_type = damage_types.weapon_butt,; 633:damage_profile = DamageProfileTemplates.galvanic_rifle_weapon_special_push,
  - Native profile: galvanic_rifle_weapon_special_push native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/galvanic_rifle/settings_templates/galvanic_rifle_damage_profile_templates.lua:197; 199:is_push = true,; 201:stagger_category = "melee",; 204:attack = {; 214:impact = {; 230:attack = {; 234:impact = {
#### lasgun_p2_m1 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/lasgun_p2_m1.lua:904-996` `action_stab` (sweep, start `nil`). 907:damage_window_end = 0.36666666666666664,; 908:damage_window_start = 0.3,; 916:start_input = nil,; 918:total_time = 1.6,; 958:action_name = "action_reload",; 961:action_name = "action_shoot_hip_start",; 962:chain_time = 0.475,; 966:action_name = "action_zoom",; 967:chain_time = 0.575,; 970:action_name = "action_stab_start",; 971:chain_time = 0.645,; 989:damage_type = damage_types.knife,; 990:damage_profile = DamageProfileTemplates.bayonette_weapon_special_stab,
  - Native profile: bayonette_weapon_special_stab native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/settings_templates/lasgun_damage_profile_templates.lua:1081; 1085:stagger_category = "melee",; 1086:cleave_distribution = double_cleave,; 1093:attack = {; 1103:impact = {; 1118:attack = {; 1122:impact = {; 1131:attack = {; 1135:impact = {; 1144:impact = 5,; 1145:attack = {
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/lasgun_p2_m1.lua:997-1092` `action_stab_heavy` (sweep, start `nil`). 1001:damage_window_end = 0.23333333333333334,; 1002:damage_window_start = 0.1,; 1011:start_input = nil,; 1013:total_time = 1.1,; 1053:action_name = "action_reload",; 1056:action_name = "action_shoot_hip_start",; 1057:chain_time = 0.475,; 1061:action_name = "action_zoom",; 1062:chain_time = 0.575,; 1065:action_name = "action_stab_start",; 1066:chain_time = 0.575,; 1084:damage_type = damage_types.knife,; 1085:damage_profile = DamageProfileTemplates.bayonette_weapon_special_stab_heavy,
#### lasgun_p2_m2 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/lasgun_p2_m2.lua:904-996` `action_stab` (sweep, start `nil`). 907:damage_window_end = 0.36666666666666664,; 908:damage_window_start = 0.3,; 916:start_input = nil,; 918:total_time = 1.6,; 958:action_name = "action_reload",; 961:action_name = "action_shoot_hip_start",; 962:chain_time = 0.475,; 966:action_name = "action_zoom",; 967:chain_time = 0.575,; 970:action_name = "action_stab_start",; 971:chain_time = 0.645,; 989:damage_type = damage_types.knife,; 990:damage_profile = DamageProfileTemplates.bayonette_weapon_special_stab,
  - Native profile: bayonette_weapon_special_stab native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/settings_templates/lasgun_damage_profile_templates.lua:1081; 1085:stagger_category = "melee",; 1086:cleave_distribution = double_cleave,; 1093:attack = {; 1103:impact = {; 1118:attack = {; 1122:impact = {; 1131:attack = {; 1135:impact = {; 1144:impact = 5,; 1145:attack = {
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/lasgun_p2_m2.lua:997-1092` `action_stab_heavy` (sweep, start `nil`). 1001:damage_window_end = 0.23333333333333334,; 1002:damage_window_start = 0.1,; 1011:start_input = nil,; 1013:total_time = 1.1,; 1053:action_name = "action_reload",; 1056:action_name = "action_shoot_hip_start",; 1057:chain_time = 0.475,; 1061:action_name = "action_zoom",; 1062:chain_time = 0.575,; 1065:action_name = "action_stab_start",; 1066:chain_time = 0.575,; 1084:damage_type = damage_types.knife,; 1085:damage_profile = DamageProfileTemplates.bayonette_weapon_special_stab_heavy,
#### lasgun_p2_m3 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/lasgun_p2_m3.lua:917-1012` `action_slash` (sweep, start `nil`). 921:damage_window_end = 0.26666666666666666,; 922:damage_window_start = 0.13333333333333333,; 931:start_input = nil,; 933:total_time = 1.1,; 973:action_name = "action_reload",; 976:action_name = "action_shoot_hip_start",; 977:chain_time = 0.575,; 981:action_name = "action_zoom",; 982:chain_time = 0.575,; 985:action_name = "action_slash_start",; 986:chain_time = 0.645,; 1004:damage_type = damage_types.knife,; 1005:damage_profile = DamageProfileTemplates.bayonette_weapon_special_slash,
  - Native profile: bayonette_weapon_special_slash native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/lasguns/settings_templates/lasgun_damage_profile_templates.lua:1180; 1184:stagger_category = "melee",; 1185:cleave_distribution = medium_cleave,; 1192:attack = {; 1202:impact = {; 1217:impact = 10,; 1218:attack = {; 1227:impact = 6,; 1228:attack = {; 1237:impact = 5,; 1238:attack = {
#### laspistol_p1_m1 - REVIEWED_NO_CHANGE

No offensive comparison expansion for ordinary/Psyker pushes: native default_push/light_push and push_psyker profile attack is zero; keep defensive control, archetype and Peril gate. No proactive utility toggle.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/laspistols/laspistol_p1_m1.lua:498-569` `action_normal_push` (push, start `special_action_push`). 506:damage_time = 0.1,; 510:start_input = "special_action_push",; 512:total_time = 1,; 539:action_name = "action_reload",; 542:action_name = "action_normal_push",; 543:chain_time = 0.8,; 546:action_name = "action_shoot_hip",; 547:chain_time = 0.25,; 550:action_name = "action_shoot_zoomed",; 551:chain_time = 0.25,; 554:action_name = "action_unzoom",; 555:chain_time = 0.6,; 558:action_name = "action_zoom",; 559:chain_time = 0.65,
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/laspistols/laspistol_p1_m1.lua:570-653` `action_psyker_push` (push, start `special_action_push`). 579:damage_time = 0.4,; 583:start_input = "special_action_push",; 585:total_time = 1,; 612:action_name = "action_reload",; 615:action_name = "action_psyker_push",; 616:chain_time = 0.8,; 619:action_name = "action_shoot_hip",; 620:chain_time = 0.5,; 623:action_name = "action_shoot_zoomed",; 624:chain_time = 0.5,; 627:action_name = "action_unzoom",; 628:chain_time = 0.9,; 631:action_name = "action_zoom",; 632:chain_time = 0.65,; 645:action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
#### laspistol_p1_m3 - REVIEWED_NO_CHANGE

No offensive comparison expansion for ordinary/Psyker pushes: native default_push/light_push and push_psyker profile attack is zero; keep defensive control, archetype and Peril gate. No proactive utility toggle.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/laspistols/laspistol_p1_m3.lua:503-574` `action_normal_push` (push, start `special_action_push`). 511:damage_time = 0.1,; 515:start_input = "special_action_push",; 517:total_time = 1,; 544:action_name = "action_reload",; 547:action_name = "action_normal_push",; 548:chain_time = 0.8,; 551:action_name = "action_shoot_hip",; 552:chain_time = 0.25,; 555:action_name = "action_shoot_zoomed",; 556:chain_time = 0.25,; 559:action_name = "action_unzoom",; 560:chain_time = 0.6,; 563:action_name = "action_zoom",; 564:chain_time = 0.65,
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/laspistols/laspistol_p1_m3.lua:575-658` `action_psyker_push` (push, start `special_action_push`). 584:damage_time = 0.4,; 588:start_input = "special_action_push",; 590:total_time = 1,; 617:action_name = "action_reload",; 620:action_name = "action_psyker_push",; 621:chain_time = 0.8,; 624:action_name = "action_shoot_hip",; 625:chain_time = 0.5,; 628:action_name = "action_shoot_zoomed",; 629:chain_time = 0.5,; 632:action_name = "action_unzoom",; 633:chain_time = 0.9,; 636:action_name = "action_zoom",; 637:chain_time = 0.65,; 650:action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
#### ogryn_heavystubber_p1_m1 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_heavystubbers/ogryn_heavystubber_p1_m1.lua:565-655` `action_stab` (sweep, start `stab`). 569:damage_window_end = 0.5,; 570:damage_window_start = 0.26666666666666666,; 577:start_input = "stab",; 578:total_time = 1.4,; 617:action_name = "action_reload",; 620:action_name = "action_shoot_hip",; 621:chain_time = 1.2,; 624:action_name = "action_zoom",; 625:chain_time = 1.3,; 628:action_name = "action_stab",; 629:chain_time = 1.2,; 647:damage_type = damage_types.blunt_heavy,; 648:damage_profile = DamageProfileTemplates.light_ogryn_shotgun_tank,
  - Native profile: light_ogryn_shotgun_tank native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/settings_templates/thumper_damage_profile_templates.lua:24; 27:stagger_category = "melee",; 28:cleave_distribution = {; 29:attack = 10,; 30:impact = 10,; 33:attack = {; 43:impact = {; 62:attack = {; 72:impact = {; 84:attack = {; 88:impact = {; 97:attack = {; 101:impact = {; 110:attack = 0,; 111:impact = {
#### ogryn_heavystubber_p1_m2 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_heavystubbers/ogryn_heavystubber_p1_m2.lua:565-655` `action_stab` (sweep, start `stab`). 569:damage_window_end = 0.5,; 570:damage_window_start = 0.26666666666666666,; 577:start_input = "stab",; 578:total_time = 1.4,; 617:action_name = "action_reload",; 620:action_name = "action_shoot_hip",; 621:chain_time = 1.2,; 624:action_name = "action_zoom",; 625:chain_time = 1.3,; 628:action_name = "action_stab",; 629:chain_time = 1.2,; 647:damage_type = damage_types.blunt_heavy,; 648:damage_profile = DamageProfileTemplates.light_ogryn_shotgun_tank,
  - Native profile: light_ogryn_shotgun_tank native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/settings_templates/thumper_damage_profile_templates.lua:24; 27:stagger_category = "melee",; 28:cleave_distribution = {; 29:attack = 10,; 30:impact = 10,; 33:attack = {; 43:impact = {; 62:attack = {; 72:impact = {; 84:attack = {; 88:impact = {; 97:attack = {; 101:impact = {; 110:attack = 0,; 111:impact = {
#### ogryn_heavystubber_p1_m3 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_heavystubbers/ogryn_heavystubber_p1_m3.lua:597-687` `action_stab` (sweep, start `stab`). 601:damage_window_end = 0.5,; 602:damage_window_start = 0.3,; 609:start_input = "stab",; 610:total_time = 1.4,; 649:action_name = "action_reload",; 652:action_name = "action_shoot_hip",; 653:chain_time = 1.35,; 656:action_name = "action_zoom",; 657:chain_time = 1.2,; 660:action_name = "action_stab",; 661:chain_time = 1.2,; 679:damage_type = damage_types.blunt_heavy,; 680:damage_profile = DamageProfileTemplates.light_ogryn_shotgun_tank,
  - Native profile: light_ogryn_shotgun_tank native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/settings_templates/thumper_damage_profile_templates.lua:24; 27:stagger_category = "melee",; 28:cleave_distribution = {; 29:attack = 10,; 30:impact = 10,; 33:attack = {; 43:impact = {; 62:attack = {; 72:impact = {; 84:attack = {; 88:impact = {; 97:attack = {; 101:impact = {; 110:attack = 0,; 111:impact = {
#### ogryn_rippergun_p1_m1 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/ogryn_rippergun_p1_m1.lua:572-669` `action_stab` (sweep, start `stab`). 575:damage_window_end = 0.43333333333333335,; 576:damage_window_start = 0.36666666666666664,; 585:start_input = "stab",; 586:total_time = 1.25,; 625:action_name = "action_reload",; 626:chain_time = 0.6,; 629:action_name = "action_shoot_hip",; 630:chain_time = 0.5,; 633:action_name = "action_zoom",; 634:chain_time = 0.6,; 637:action_name = "action_stab",; 638:chain_time = 0.85,; 661:damage_type = damage_types.combat_blade,; 662:damage_profile = DamageProfileTemplates.rippergun_weapon_special,
  - Native profile: rippergun_weapon_special native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/settings_templates/rippergun_damage_profile_templates.lua:457; 461:stagger_category = "flamer",; 462:cleave_distribution = double_cleave,; 469:attack = {; 479:impact = {; 494:attack = {; 504:impact = {; 516:attack = 300,; 517:impact = 30,; 533:attack = {; 543:impact = {
#### ogryn_rippergun_p1_m2 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/ogryn_rippergun_p1_m2.lua:567-664` `action_stab` (sweep, start `stab`). 570:damage_window_end = 0.43333333333333335,; 571:damage_window_start = 0.36666666666666664,; 580:start_input = "stab",; 581:total_time = 1.25,; 620:action_name = "action_reload",; 621:chain_time = 0.6,; 624:action_name = "action_shoot_hip",; 625:chain_time = 0.5,; 628:action_name = "action_zoom",; 629:chain_time = 0.6,; 632:action_name = "action_stab",; 633:chain_time = 0.85,; 656:damage_type = damage_types.combat_blade,; 657:damage_profile = DamageProfileTemplates.rippergun_weapon_special,
  - Native profile: rippergun_weapon_special native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/settings_templates/rippergun_damage_profile_templates.lua:457; 461:stagger_category = "flamer",; 462:cleave_distribution = double_cleave,; 469:attack = {; 479:impact = {; 494:attack = {; 504:impact = {; 516:attack = 300,; 517:impact = 30,; 533:attack = {; 543:impact = {
#### ogryn_rippergun_p1_m3 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/ogryn_rippergun_p1_m3.lua:550-647` `action_stab` (sweep, start `stab`). 553:damage_window_end = 0.43333333333333335,; 554:damage_window_start = 0.36666666666666664,; 563:start_input = "stab",; 564:total_time = 1.25,; 603:action_name = "action_reload",; 604:chain_time = 0.6,; 607:action_name = "action_shoot_hip",; 608:chain_time = 0.5,; 611:action_name = "action_zoom",; 612:chain_time = 0.6,; 615:action_name = "action_stab",; 616:chain_time = 0.85,; 639:damage_type = damage_types.combat_blade,; 640:damage_profile = DamageProfileTemplates.rippergun_weapon_special,
  - Native profile: rippergun_weapon_special native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/settings_templates/rippergun_damage_profile_templates.lua:457; 461:stagger_category = "flamer",; 462:cleave_distribution = double_cleave,; 469:attack = {; 479:impact = {; 494:attack = {; 504:impact = {; 516:attack = 300,; 517:impact = 30,; 533:attack = {; 543:impact = {
#### ogryn_thumper_p1_m1 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/ogryn_thumper_p1_m1.lua:437-547` `action_bash` (sweep, start `bash`). 442:damage_window_end = 0.7333333333333333,; 443:damage_window_start = 0.5333333333333333,; 452:start_input = "bash",; 454:total_time = 1.2,; 497:action_name = "action_reload",; 498:chain_time = 0.8,; 502:action_name = "action_shoot_hip",; 503:chain_time = 1.1,; 507:action_name = "action_bash_right",; 508:chain_time = 0.8,; 511:action_name = "action_zoom",; 512:chain_time = 1.2,; 539:damage_type = damage_types.blunt,; 540:damage_profile = DamageProfileTemplates.light_ogryn_shotgun_tank,
  - Native profile: light_ogryn_shotgun_tank native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/settings_templates/thumper_damage_profile_templates.lua:24; 27:stagger_category = "melee",; 28:cleave_distribution = {; 29:attack = 10,; 30:impact = 10,; 33:attack = {; 43:impact = {; 62:attack = {; 72:impact = {; 84:attack = {; 88:impact = {; 97:attack = {; 101:impact = {; 110:attack = 0,; 111:impact = {
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/ogryn_thumper_p1_m1.lua:548-658` `action_bash_right` (sweep, start `nil`). 553:damage_window_end = 0.8,; 554:damage_window_start = 0.6,; 563:start_input = nil,; 564:total_time = 1.2,; 608:action_name = "action_reload",; 609:chain_time = 0.8,; 613:action_name = "action_shoot_hip",; 614:chain_time = 1.1,; 618:action_name = "action_bash",; 619:chain_time = 0.8,; 622:action_name = "action_zoom",; 623:chain_time = 1,; 650:damage_type = damage_types.ogryn_bullet_bounce,; 651:damage_profile = DamageProfileTemplates.light_ogryn_shotgun_tank,
  - Native profile: light_ogryn_shotgun_tank native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/settings_templates/thumper_damage_profile_templates.lua:24; 27:stagger_category = "melee",; 28:cleave_distribution = {; 29:attack = 10,; 30:impact = 10,; 33:attack = {; 43:impact = {; 62:attack = {; 72:impact = {; 84:attack = {; 88:impact = {; 97:attack = {; 101:impact = {; 110:attack = 0,; 111:impact = {
#### ogryn_thumper_p1_m2 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/ogryn_thumper_p1_m2.lua:448-557` `action_bash` (sweep, start `bash`). 453:damage_window_end = 0.7333333333333333,; 454:damage_window_start = 0.5333333333333333,; 462:start_input = "bash",; 464:total_time = 1.2,; 507:action_name = "action_reload",; 508:chain_time = 0.8,; 512:action_name = "action_shoot_hip",; 513:chain_time = 1.1,; 517:action_name = "action_bash_right",; 518:chain_time = 0.75,; 521:action_name = "action_zoom",; 522:chain_time = 0.9,; 549:damage_type = damage_types.blunt,; 550:damage_profile = DamageProfileTemplates.light_ogryn_shotgun_tank,
  - Native profile: light_ogryn_shotgun_tank native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/settings_templates/thumper_damage_profile_templates.lua:24; 27:stagger_category = "melee",; 28:cleave_distribution = {; 29:attack = 10,; 30:impact = 10,; 33:attack = {; 43:impact = {; 62:attack = {; 72:impact = {; 84:attack = {; 88:impact = {; 97:attack = {; 101:impact = {; 110:attack = 0,; 111:impact = {
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/ogryn_thumper_p1_m2.lua:558-668` `action_bash_right` (sweep, start `nil`). 563:damage_window_end = 0.8,; 564:damage_window_start = 0.6,; 573:start_input = nil,; 574:total_time = 1.2,; 626:action_name = "action_reload",; 627:chain_time = 0.8,; 631:action_name = "action_shoot_hip",; 632:chain_time = 1.1,; 636:action_name = "action_bash",; 637:chain_time = 0.8,; 640:action_name = "action_zoom",; 641:chain_time = 1,; 660:damage_type = damage_types.ogryn_bullet_bounce,; 661:damage_profile = DamageProfileTemplates.light_ogryn_shotgun_tank,
  - Native profile: light_ogryn_shotgun_tank native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/settings_templates/thumper_damage_profile_templates.lua:24; 27:stagger_category = "melee",; 28:cleave_distribution = {; 29:attack = 10,; 30:impact = 10,; 33:attack = {; 43:impact = {; 62:attack = {; 72:impact = {; 84:attack = {; 88:impact = {; 97:attack = {; 101:impact = {; 110:attack = 0,; 111:impact = {
#### ogryn_thumper_p1_m3 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/ogryn_thumper_p1_m3.lua:461-558` `action_bash` (sweep, start `bash`). 466:damage_window_end = 0.7,; 467:damage_window_start = 0.5666666666666667,; 476:start_input = "bash",; 478:total_time = 1.2,; 517:action_name = "action_reload",; 521:action_name = "action_shoot_hip",; 522:chain_time = 1.1,; 526:action_name = "action_bash_right",; 527:chain_time = 1,; 530:action_name = "action_zoom",; 531:chain_time = 1.2,; 550:damage_type = damage_types.blunt,; 551:damage_profile = DamageProfileTemplates.light_ogryn_shotgun_tank,
  - Native profile: light_ogryn_shotgun_tank native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/settings_templates/thumper_damage_profile_templates.lua:24; 27:stagger_category = "melee",; 28:cleave_distribution = {; 29:attack = 10,; 30:impact = 10,; 33:attack = {; 43:impact = {; 62:attack = {; 72:impact = {; 84:attack = {; 88:impact = {; 97:attack = {; 101:impact = {; 110:attack = 0,; 111:impact = {
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/ogryn_thumper_p1_m3.lua:559-655` `action_bash_right` (sweep, start `nil`). 564:damage_window_end = 0.7333333333333333,; 565:damage_window_start = 0.6333333333333333,; 574:start_input = nil,; 575:total_time = 1.2,; 614:action_name = "action_reload",; 618:action_name = "action_shoot_hip",; 619:chain_time = 1.1,; 623:action_name = "action_bash",; 624:chain_time = 1,; 627:action_name = "action_zoom",; 628:chain_time = 1,; 647:damage_type = damage_types.ogryn_bullet_bounce,; 648:damage_profile = DamageProfileTemplates.light_ogryn_shotgun_tank,
  - Native profile: light_ogryn_shotgun_tank native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/settings_templates/thumper_damage_profile_templates.lua:24; 27:stagger_category = "melee",; 28:cleave_distribution = {; 29:attack = 10,; 30:impact = 10,; 33:attack = {; 43:impact = {; 62:attack = {; 72:impact = {; 84:attack = {; 88:impact = {; 97:attack = {; 101:impact = {; 110:attack = 0,; 111:impact = {
#### shotgun_p2_m1 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p2_m1.lua:708-798` `action_bash` (sweep, start `nil`). 713:damage_window_end = 0.3,; 714:damage_window_start = 0.13333333333333333,; 722:start_input = nil,; 724:total_time = 1.1,; 764:action_name = "action_reload",; 767:action_name = "action_shoot_hip",; 768:chain_time = 0.4,; 771:action_name = "action_zoom",; 772:chain_time = 0.5,; 790:damage_type = damage_types.weapon_butt,; 791:damage_profile = DamageProfileTemplates.shotgun_weapon_special_bash_light,
  - Native profile: shotgun_weapon_special_bash_light native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_damage_profile_templates.lua:1910; 1912:is_push = true,; 1914:stagger_category = "uppercut",; 1916:cleave_distribution = medium_cleave,; 1918:attack = {; 1928:impact = {; 1942:attack = {; 1946:impact = {; 1958:attack = {; 1962:impact = {; 1974:attack = {; 1978:impact = {; 1990:attack = {; 1994:impact = {
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p2_m1.lua:799-893` `action_bash_heavy` (sweep, start `nil`). 804:damage_window_end = 0.3,; 805:damage_window_start = 0.2,; 812:start_input = nil,; 814:total_time = 1.1,; 854:action_name = "action_reload",; 855:chain_time = 0.6,; 858:action_name = "action_shoot_hip",; 859:chain_time = 0.9,; 862:action_name = "action_zoom",; 863:chain_time = 0.8,; 866:action_name = "action_bash_start",; 867:chain_time = 0.49,; 885:damage_type = damage_types.weapon_butt,; 886:damage_profile = DamageProfileTemplates.autogun_weapon_special_bash_heavy,
#### shotgun_p2_m3 - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

R01-CONTACT: same live admitted native route and contact profile (not action name); compare armor-adjusted predicted contact/control and contact+recovery time with same-target legal ordinary shot. Keep native conditions, current slot/handler/generation, geometry and physical/defense veto; no second writer. For held chain preserve C01 cancellation, validate exact false HOLD branch. Do not select if unknown or ordinary wins.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p2_m3.lua:701-791` `action_bash` (sweep, start `nil`). 706:damage_window_end = 0.3,; 707:damage_window_start = 0.13333333333333333,; 715:start_input = nil,; 717:total_time = 1.1,; 757:action_name = "action_reload",; 760:action_name = "action_shoot_hip",; 761:chain_time = 0.4,; 764:action_name = "action_zoom",; 765:chain_time = 0.5,; 783:damage_type = damage_types.weapon_butt,; 784:damage_profile = DamageProfileTemplates.shotgun_weapon_special_bash_light,
  - Native profile: shotgun_weapon_special_bash_light native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_damage_profile_templates.lua:1910; 1912:is_push = true,; 1914:stagger_category = "uppercut",; 1916:cleave_distribution = medium_cleave,; 1918:attack = {; 1928:impact = {; 1942:attack = {; 1946:impact = {; 1958:attack = {; 1962:impact = {; 1974:attack = {; 1978:impact = {; 1990:attack = {; 1994:impact = {
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p2_m3.lua:792-886` `action_bash_heavy` (sweep, start `nil`). 797:damage_window_end = 0.3,; 798:damage_window_start = 0.2,; 805:start_input = nil,; 807:total_time = 1.1,; 847:action_name = "action_reload",; 848:chain_time = 0.6,; 851:action_name = "action_shoot_hip",; 852:chain_time = 0.9,; 855:action_name = "action_zoom",; 856:chain_time = 0.8,; 859:action_name = "action_bash_start",; 860:chain_time = 0.49,; 878:damage_type = damage_types.weapon_butt,; 879:damage_profile = DamageProfileTemplates.autogun_weapon_special_bash_heavy,

## D. F/G and delegated owner closure

Stronger ordinary, quick, deployable, shield and throw receipt functions are preserved. Do not force a new generic settlement. The specific Claw, Relic, Brain, Smite, Missile and Assail production gaps below have a concrete edit; ordinary/shared settlement-only observations are not proof of every talent-effect branch. The CSV and omission register identify the latter explicitly.

### cryptic_chordclaw - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/cryptic_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_chordclaw.lua`. install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:4419-4468; install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:2185-2266; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/cryptic_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_chordclaw.lua F03-SETTLE: ClawState.activation_observed27 establishes fresh native weapon action and raw input, but generic observe can complete without matching payment or actual native effect/terminal. Include that receipt in route-specific settlement; do not require ordinary ability_action stamp.

Acceptance: Add exact registration (proposed, not existing): fg18_full_cryptic_combat_ability_cryptic_chordclaw; test_fg16.lua existing native activation and equipment adapters; actual Claw weapon-action stamp (not ordinary ability handler), native weakspot geometry, release, payment and actual terminal; native action cancellation and manual priority.

### cryptic_force_field - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/cryptic_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_force_field.lua`.  

Acceptance: Add exact registration (proposed, not existing): fg18_full_cryptic_grenade_ability_cryptic_force_field; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; fresh qualifying buff start and native duration/talent-specific effect, expiry not inferred from timer.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/cryptic_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_force_field.lua; exact native cryptic field action application and all alternate field buff/termination callbacks not fully mapped to ordinary_native_started24 and generic observe:2246-2259. Do not assert field settlement missing or complete.

### arc_grenade - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/cryptic_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/arc_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed)`. Existing strong throw_observation18:2921-2939 and settle_before_yield18:2940-2955 actual release/dispatch+pool; Policy.step:2268-2344 actual aim/release/return; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_cryptic_grenade_ability_arc_grenade; test_fg16.lua:237-276,379+ existing grenade aim/cancel contract; extend same harness with actual native item template and admitted anchor, equip and both legal release chains, native dispatch, matching pool debit, terminal/return; reject wrong anchor or consumed manual release.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/cryptic_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/arc_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.

### adamant_shout - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/adamant_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/adamant_shout.lua`. Retained ordinary native activation settlement: install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:2774-2816,2847-2851; expected native identity, actual cost, context and terminal/buff start. No specific new production defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_adamant_combat_ability_adamant_shout; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; native destination/target or affected cohort, no geometry-as-effect receipt.

### adamant_shout_improved - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/adamant_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/adamant_shout.lua`. Retained ordinary native activation settlement: install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:2774-2816,2847-2851; expected native identity, actual cost, context and terminal/buff start. No specific new production defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_adamant_combat_ability_adamant_shout_improved; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; native destination/target or affected cohort, no geometry-as-effect receipt.

### adamant_charge - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/adamant_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/adamant_charge.lua`. Retained ordinary native activation settlement: install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:2774-2816,2847-2851; expected native identity, actual cost, context and terminal/buff start. No specific new production defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_adamant_combat_ability_adamant_charge; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; native destination/target or affected cohort, no geometry-as-effect receipt.

### adamant_stance - IMPLEMENTED_AWAITING_VALIDATION

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/adamant_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/adamant_stance.lua`. Existing exact full-route fixture registration and actual native shared/dedicated activation/settlement. No additional source-specific defect identified. 

Acceptance: Existing exact registration; keep and rerun only later: fg18_full_adamant_combat_ability_adamant_stance; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; fresh qualifying buff start and native duration/talent-specific effect, expiry not inferred from timer.

### adamant_area_buff_drone - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/adamant_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_abilities/adamant_area_buff_drone.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/drone_weapon_template_generator.lua (generated base actions; not executed)`. Existing strong deployment_observed18:2852-2885 current native dispatch/place+debit; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_adamant_combat_ability_adamant_area_buff_drone; test_fg16.lua:119-236 native action/ownership adapter and :237-276,379+ equipment/aim/cancel adapter; add native item action from the exact template, no name-only completion. Immediate and held release, spawn fire time, shot stamp and same pool.

### adamant_grenade - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/adamant_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/adamant_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed)`. Existing strong throw_observation18:2921-2939 and settle_before_yield18:2940-2955 actual release/dispatch+pool; Policy.step:2268-2344 actual aim/release/return; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_adamant_grenade_ability_adamant_grenade; test_fg16.lua:237-276,379+ existing grenade aim/cancel contract; extend same harness with actual native item template and admitted anchor, equip and both legal release chains, native dispatch, matching pool debit, terminal/return; reject wrong anchor or consumed manual release.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/adamant_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/adamant_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.

### adamant_grenade_improved - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/adamant_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/adamant_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed)`. Existing strong throw_observation18:2921-2939 and settle_before_yield18:2940-2955 actual release/dispatch+pool; Policy.step:2268-2344 actual aim/release/return; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_adamant_grenade_ability_adamant_grenade_improved; test_fg16.lua:237-276,379+ existing grenade aim/cancel contract; extend same harness with actual native item template and admitted anchor, equip and both legal release chains, native dispatch, matching pool debit, terminal/return; reject wrong anchor or consumed manual release.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/adamant_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/adamant_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.

### adamant_shock_mine - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/adamant_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/shock_mine.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/mine_weapon_template_generator.lua (generated base actions; not executed)`. Existing strong throw_observation18:2921-2939 and settle_before_yield18:2940-2955 actual release/dispatch+pool; Policy.step:2268-2344 actual aim/release/return; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_adamant_grenade_ability_adamant_shock_mine; test_fg16.lua:237-276,379+ existing grenade aim/cancel contract; extend same harness with actual native item template and admitted anchor, equip and both legal release chains, native dispatch, matching pool debit, terminal/return; reject wrong anchor or consumed manual release.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/adamant_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/shock_mine.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/mine_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.

### veteran_combat_ability_stance - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/veteran_combat_ability.lua`. ordinary_native_started24:2774-2816 exact template/start/context and terminal or matching buff start; resource_spent18:2847-2851. Existing Policy:319-409 current eligible stance window. No broad economy defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_veteran_combat_ability_veteran_combat_ability_stance; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; fresh qualifying buff start and native duration/talent-specific effect, expiry not inferred from timer.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/veteran_combat_ability.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.

### veteran_combat_ability_stance_improved - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/veteran_combat_ability.lua`. ordinary_native_started24:2774-2816 exact template/start/context and terminal or matching buff start; resource_spent18:2847-2851. Existing Policy:319-409 current eligible stance window. No broad economy defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_veteran_combat_ability_veteran_combat_ability_stance_improved; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; fresh qualifying buff start and native duration/talent-specific effect, expiry not inferred from timer.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/veteran_combat_ability.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.

### veteran_combat_ability_shout - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/veteran_combat_ability.lua`. Retained ordinary native activation settlement: install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:2774-2816,2847-2851; expected native identity, actual cost, context and terminal/buff start. No specific new production defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_veteran_combat_ability_veteran_combat_ability_shout; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; native destination/target or affected cohort, no geometry-as-effect receipt.

### veteran_combat_ability_stealth - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/veteran_stealth_combat_ability.lua`. ordinary_native_started24:2774-2816 exact template/start/context and terminal or matching buff start; resource_spent18:2847-2851. Existing Policy:319-409 current eligible stance window. No broad economy defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_veteran_combat_ability_veteran_combat_ability_stealth; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; fresh qualifying buff start and native duration/talent-specific effect, expiry not inferred from timer.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/veteran_stealth_combat_ability.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.

### zealot_targeted_dash - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/zealot_dash.lua`. Retained ordinary native activation settlement: install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:2774-2816,2847-2851; expected native identity, actual cost, context and terminal/buff start. No specific new production defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_zealot_combat_ability_zealot_targeted_dash; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; native destination/target or affected cohort, no geometry-as-effect receipt.

### zealot_targeted_dash_improved - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/zealot_dash.lua`. Retained ordinary native activation settlement: install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:2774-2816,2847-2851; expected native identity, actual cost, context and terminal/buff start. No specific new production defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_zealot_combat_ability_zealot_targeted_dash_improved; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; native destination/target or affected cohort, no geometry-as-effect receipt.

### zealot_targeted_dash_improved_double - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/zealot_dash.lua`. Retained ordinary native activation settlement: install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:2774-2816,2847-2851; expected native identity, actual cost, context and terminal/buff start. No specific new production defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_zealot_combat_ability_zealot_targeted_dash_improved_double; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; native destination/target or affected cohort, no geometry-as-effect receipt.

### zealot_invisibility - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/zealot_invisibility.lua`. ordinary_native_started24:2774-2816 exact template/start/context and terminal or matching buff start; resource_spent18:2847-2851. Existing Policy:319-409 current eligible stance window. No broad economy defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_zealot_combat_ability_zealot_invisibility; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; fresh qualifying buff start and native duration/talent-specific effect, expiry not inferred from timer.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/zealot_invisibility.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.

### zealot_invisibility_improved - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/zealot_invisibility.lua`. ordinary_native_started24:2774-2816 exact template/start/context and terminal or matching buff start; resource_spent18:2847-2851. Existing Policy:319-409 current eligible stance window. No broad economy defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_zealot_combat_ability_zealot_invisibility_improved; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; fresh qualifying buff start and native duration/talent-specific effect, expiry not inferred from timer.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/zealot_invisibility.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.

### zealot_relic - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_abilities/zealot_relic.lua`. install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:4419-4468; install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:2185-2266; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_abilities/zealot_relic.lua F03-SETTLE: Track exact owned action_zealot_channel start, same-pool resource/effect and native completion/cancel; expected deadline is not proof of actual end. Preserve committed channel and return.

Acceptance: Add exact registration (proposed, not existing): fg18_full_zealot_combat_ability_zealot_relic; test_fg16.lua:119-236 native action/ownership adapter and :237-276,379+ equipment/aim/cancel adapter; add native item action from the exact template, no name-only completion. Start channel, effect, interruption vs natural native end; debit, native return.

### psyker_discharge_shout - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/psyker_shout.lua`. Retained ordinary native activation settlement: install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:2774-2816,2847-2851; expected native identity, actual cost, context and terminal/buff start. No specific new production defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_psyker_combat_ability_psyker_discharge_shout; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; native destination/target or affected cohort, no geometry-as-effect receipt.

### psyker_discharge_shout_improved - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/psyker_shout.lua`. Retained ordinary native activation settlement: install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:2774-2816,2847-2851; expected native identity, actual cost, context and terminal/buff start. No specific new production defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_psyker_combat_ability_psyker_discharge_shout_improved; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; native destination/target or affected cohort, no geometry-as-effect receipt.

### psyker_overcharge_stance - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/psyker_overcharge_stance.lua`. ordinary_native_started24:2774-2816 exact template/start/context and terminal or matching buff start; resource_spent18:2847-2851. Existing Policy:319-409 current eligible stance window. No broad economy defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_psyker_combat_ability_psyker_overcharge_stance; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; fresh qualifying buff start and native duration/talent-specific effect, expiry not inferred from timer.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/psyker_overcharge_stance.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.

### psyker_force_field - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_abilities/psyker_force_field.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/force_field_weapon_template_generator.lua (generated base actions; not executed)`. Existing strong shield_release_observed18:3385-3402 exact placement+debit; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_psyker_combat_ability_psyker_force_field; test_fg16.lua:119-236 native action/ownership adapter and :237-276,379+ equipment/aim/cancel adapter; add native item action from the exact template, no name-only completion. Wall vs dome geometry, place time, same pool and actual placement; cancel before release.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_abilities/psyker_force_field.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/force_field_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.

### psyker_force_field_improved - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_abilities/psyker_force_field.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/force_field_weapon_template_generator.lua (generated base actions; not executed)`. Existing strong shield_release_observed18:3385-3402 exact placement+debit; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_psyker_combat_ability_psyker_force_field_improved; test_fg16.lua:119-236 native action/ownership adapter and :237-276,379+ equipment/aim/cancel adapter; add native item action from the exact template, no name-only completion. Wall vs dome geometry, place time, same pool and actual placement; cancel before release.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_abilities/psyker_force_field.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/force_field_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.

### psyker_force_field_dome - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_abilities/psyker_force_field_dome.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/force_field_weapon_template_generator.lua (generated base actions; not executed)`. Existing strong shield_release_observed18:3385-3402 exact placement+debit; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_psyker_combat_ability_psyker_force_field_dome; test_fg16.lua:119-236 native action/ownership adapter and :237-276,379+ equipment/aim/cancel adapter; add native item action from the exact template, no name-only completion. Wall vs dome geometry, place time, same pool and actual placement; cancel before release.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_abilities/psyker_force_field_dome.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/force_field_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.

### ogryn_charge - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/ogryn_charge.lua`. Retained ordinary native activation settlement: install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:2774-2816,2847-2851; expected native identity, actual cost, context and terminal/buff start. No specific new production defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_ogryn_combat_ability_ogryn_charge; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; native destination/target or affected cohort, no geometry-as-effect receipt.

### ogryn_charge_increased_distance - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/ogryn_charge.lua`. Retained ordinary native activation settlement: install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:2774-2816,2847-2851; expected native identity, actual cost, context and terminal/buff start. No specific new production defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_ogryn_combat_ability_ogryn_charge_increased_distance; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; native destination/target or affected cohort, no geometry-as-effect receipt.

### ogryn_charge_cooldown_reduction - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/ogryn_charge.lua`. Retained ordinary native activation settlement: install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:2774-2816,2847-2851; expected native identity, actual cost, context and terminal/buff start. No specific new production defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_ogryn_combat_ability_ogryn_charge_cooldown_reduction; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; native destination/target or affected cohort, no geometry-as-effect receipt.

### ogryn_charge_damage - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/ogryn_charge.lua`. Retained ordinary native activation settlement: install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:2774-2816,2847-2851; expected native identity, actual cost, context and terminal/buff start. No specific new production defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_ogryn_combat_ability_ogryn_charge_damage; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; native destination/target or affected cohort, no geometry-as-effect receipt.

### ogryn_charge_bleed - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/ogryn_charge.lua`. Retained ordinary native activation settlement: install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:2774-2816,2847-2851; expected native identity, actual cost, context and terminal/buff start. No specific new production defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_ogryn_combat_ability_ogryn_charge_bleed; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; native destination/target or affected cohort, no geometry-as-effect receipt.

### ogryn_taunt_shout - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/ogryn_taunt_shout.lua`. Retained ordinary native activation settlement: install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:2774-2816,2847-2851; expected native identity, actual cost, context and terminal/buff start. No specific new production defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_ogryn_combat_ability_ogryn_taunt_shout; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; native destination/target or affected cohort, no geometry-as-effect receipt.

### ogryn_ranged_stance - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/ogryn_gunlugger_stance.lua`. ordinary_native_started24:2774-2816 exact template/start/context and terminal or matching buff start; resource_spent18:2847-2851. Existing Policy:319-409 current eligible stance window. No broad economy defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_ogryn_combat_ability_ogryn_ranged_stance; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; fresh qualifying buff start and native duration/talent-specific effect, expiry not inferred from timer.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/ogryn_gunlugger_stance.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.

### broker_ability_focus - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/broker_focus.lua`. ordinary_native_started24:2774-2816 exact template/start/context and terminal or matching buff start; resource_spent18:2847-2851. Existing Policy:319-409 current eligible stance window. No broad economy defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_broker_combat_ability_broker_ability_focus; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; fresh qualifying buff start and native duration/talent-specific effect, expiry not inferred from timer.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/broker_focus.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.

### broker_ability_focus_improved - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/broker_focus.lua`. ordinary_native_started24:2774-2816 exact template/start/context and terminal or matching buff start; resource_spent18:2847-2851. Existing Policy:319-409 current eligible stance window. No broad economy defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_broker_combat_ability_broker_ability_focus_improved; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; fresh qualifying buff start and native duration/talent-specific effect, expiry not inferred from timer.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/broker_focus.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.

### broker_ability_punk_rage - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/broker_punk_rage.lua`. ordinary_native_started24:2774-2816 exact template/start/context and terminal or matching buff start; resource_spent18:2847-2851. Existing Policy:319-409 current eligible stance window. No broad economy defect established. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_broker_combat_ability_broker_ability_punk_rage; test_fg16.lua:119-236 existing native Adamant Stance full-route adapter; use exact native ability definition/template/action and current pool; actual native condition and effect, one admitted edge (hold/release if required), same-generation terminal/debit, manual and defense interruption; fresh qualifying buff start and native duration/talent-specific effect, expiry not inferred from timer.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/broker_punk_rage.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.

### broker_ability_syringe - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/pocketables/syringe_broker_pocketable.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/syringe_pocketable_weapon_template_generator.lua (generated base actions; not executed)`. Existing strong syringe_use_observed18:2886-2905 native _did_use+pool; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_broker_pocketable_ability_broker_ability_syringe; test_fg16.lua:119-236 native action/ownership adapter and :237-276,379+ equipment/aim/cancel adapter; add native item action from the exact template, no name-only completion. ActionUseSyringe._did_use, current pocketable pool and talent effect.

### broker_ability_stimm_field - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_abilities/broker_stimm_field.lua`. Existing strong deployment_observed18:2852-2885 current native dispatch/place+debit; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_broker_combat_ability_broker_ability_stimm_field; test_fg16.lua:119-236 native action/ownership adapter and :237-276,379+ equipment/aim/cancel adapter; add native item action from the exact template, no name-only completion. Actual place_deployable/can_place_time and same pool.

### veteran_frag_grenade - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/frag_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed)`. Existing strong throw_observation18:2921-2939 and settle_before_yield18:2940-2955 actual release/dispatch+pool; Policy.step:2268-2344 actual aim/release/return; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_veteran_grenade_ability_veteran_frag_grenade; test_fg16.lua:237-276,379+ existing grenade aim/cancel contract; extend same harness with actual native item template and admitted anchor, equip and both legal release chains, native dispatch, matching pool debit, terminal/return; reject wrong anchor or consumed manual release.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/frag_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.

### veteran_smoke_grenade - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/smoke_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed)`. Existing strong throw_observation18:2921-2939 and settle_before_yield18:2940-2955 actual release/dispatch+pool; Policy.step:2268-2344 actual aim/release/return; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_veteran_grenade_ability_veteran_smoke_grenade; test_fg16.lua:237-276,379+ existing grenade aim/cancel contract; extend same harness with actual native item template and admitted anchor, equip and both legal release chains, native dispatch, matching pool debit, terminal/return; reject wrong anchor or consumed manual release.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/smoke_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.

### veteran_krak_grenade - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/krak_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_handleless_weapon_template_generator.lua (generated base actions; not executed)`. Existing strong throw_observation18:2921-2939 and settle_before_yield18:2940-2955 actual release/dispatch+pool; Policy.step:2268-2344 actual aim/release/return; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_veteran_grenade_ability_veteran_krak_grenade; test_fg16.lua:237-276,379+ existing grenade aim/cancel contract; extend same harness with actual native item template and admitted anchor, equip and both legal release chains, native dispatch, matching pool debit, terminal/return; reject wrong anchor or consumed manual release.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/krak_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_handleless_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.

### zealot_shock_grenade - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/shock_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_handleless_weapon_template_generator.lua (generated base actions; not executed)`. Existing strong throw_observation18:2921-2939 and settle_before_yield18:2940-2955 actual release/dispatch+pool; Policy.step:2268-2344 actual aim/release/return; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_zealot_grenade_ability_zealot_shock_grenade; test_fg16.lua:237-276,379+ existing grenade aim/cancel contract; extend same harness with actual native item template and admitted anchor, equip and both legal release chains, native dispatch, matching pool debit, terminal/return; reject wrong anchor or consumed manual release.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/shock_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_handleless_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.

### zealot_fire_grenade - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/fire_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed)`. Existing strong throw_observation18:2921-2939 and settle_before_yield18:2940-2955 actual release/dispatch+pool; Policy.step:2268-2344 actual aim/release/return; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_zealot_grenade_ability_zealot_fire_grenade; test_fg16.lua:237-276,379+ existing grenade aim/cancel contract; extend same harness with actual native item template and admitted anchor, equip and both legal release chains, native dispatch, matching pool debit, terminal/return; reject wrong anchor or consumed manual release.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/fire_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.

### zealot_throwing_knives - IMPLEMENTED_AWAITING_VALIDATION

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/base_template_settings.lua:163+; native chain registration:356,360`. Existing exact full-route fixture registration and actual native shared/dedicated activation/settlement. No additional source-specific defect identified. 

Acceptance: Existing exact registration; keep and rerun only later: fg18_full_zealot_grenade_ability_zealot_throwing_knives; test_fg16.lua:16-118 existing knife full-route -> test_native_ranged143.lua knife fixture; inject actual base-template quick action on current weapon, exact input, release/shot timestamp, charge, cancel before/after commit, return without forced equip.

### psyker_smite - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/psyker_smite.lua`. install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:4419-4468; install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:2185-2266; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/psyker_smite.lua F03-SETTLE: Correlate exact current locked target and action_use_power release, native Peril/cost and terminal. Do not treat action name/fire_ready alone or timed return as completed effect.

Acceptance: Add exact registration (proposed, not existing): fg18_full_psyker_grenade_ability_psyker_smite; test_fg16.lua:119-236 native action/ownership adapter and :237-276,379+ equipment/aim/cancel adapter; add native item action from the exact template, no name-only completion. Lock target, legal charge, release/action_use_power and Peril, cancellation.

### psyker_throwing_knives - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/psyker_throwing_knives.lua`. Retained exact F02 root cause and call chain from second audit; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/psyker_throwing_knives.lua F02-ASSAIL: bounded visible secondary candidates and reserve-adjusted maximum passed to every follow-up scoring path; preserve actual native payment/shot context and release ownership.

Acceptance: Add exact registration (proposed, not existing): fg18_full_psyker_grenade_ability_psyker_throwing_knives; test_fg16.lua:119-236 native action/ownership adapter and :237-276,379+ equipment/aim/cancel adapter; add native item action from the exact template, no name-only completion. Rapid and aimed native shot context, reserve, actual same-pool payment, followup aim; estimated retarget not server hit.

### psyker_chain_lightning - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/psyker_chain_lightning.lua`. install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:4419-4468; install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:2185-2266; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/psyker_chain_lightning.lua F03-SETTLE: item-channel-release currently labels fire-confirmed/continued as completed when deciding to stop. Retire holds with existing writer; keep wait-for-native-end/cancel settlement, native Peril read and effect separate.

Acceptance: Add exact registration (proposed, not existing): fg18_full_psyker_grenade_ability_psyker_chain_lightning; test_fg16.lua:119-236 native action/ownership adapter and :237-276,379+ equipment/aim/cancel adapter; add native item action from the exact template, no name-only completion. Light vs charged stream, real continuation, Peril and actual stop/end, reject start-only.

### ogryn_grenade_box - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_box.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed)`. Existing strong throw_observation18:2921-2939 and settle_before_yield18:2940-2955 actual release/dispatch+pool; Policy.step:2268-2344 actual aim/release/return; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_ogryn_grenade_ability_ogryn_grenade_box; test_fg16.lua:237-276,379+ existing grenade aim/cancel contract; extend same harness with actual native item template and admitted anchor, equip and both legal release chains, native dispatch, matching pool debit, terminal/return; reject wrong anchor or consumed manual release.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_box.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.

### ogryn_grenade_box_cluster - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_box_cluster.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed)`. Existing strong throw_observation18:2921-2939 and settle_before_yield18:2940-2955 actual release/dispatch+pool; Policy.step:2268-2344 actual aim/release/return; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_ogryn_grenade_ability_ogryn_grenade_box_cluster; test_fg16.lua:237-276,379+ existing grenade aim/cancel contract; extend same harness with actual native item template and admitted anchor, equip and both legal release chains, native dispatch, matching pool debit, terminal/return; reject wrong anchor or consumed manual release.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_box_cluster.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.

### ogryn_grenade_frag - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_frag.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed)`. Existing strong throw_observation18:2921-2939 and settle_before_yield18:2940-2955 actual release/dispatch+pool; Policy.step:2268-2344 actual aim/release/return; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_ogryn_grenade_ability_ogryn_grenade_frag; test_fg16.lua:237-276,379+ existing grenade aim/cancel contract; extend same harness with actual native item template and admitted anchor, equip and both legal release chains, native dispatch, matching pool debit, terminal/return; reject wrong anchor or consumed manual release.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_frag.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.

### ogryn_grenade_friend_rock - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_friend_rock.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed)`. Existing strong throw_observation18:2921-2939 and settle_before_yield18:2940-2955 actual release/dispatch+pool; Policy.step:2268-2344 actual aim/release/return; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_ogryn_grenade_ability_ogryn_grenade_friend_rock; test_fg16.lua:237-276,379+ existing grenade aim/cancel contract; extend same harness with actual native item template and admitted anchor, equip and both legal release chains, native dispatch, matching pool debit, terminal/return; reject wrong anchor or consumed manual release.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_friend_rock.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.

### broker_flash_grenade - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/base_template_settings.lua:223+; native chain registration:356,360`. Existing strong quick_flash18:2828-2845 current native shot/time+pool; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_broker_grenade_ability_broker_flash_grenade; test_fg16.lua:16-118 existing knife full-route -> test_native_ranged143.lua knife fixture; inject actual base-template quick action on current weapon, exact input, release/shot timestamp, charge, cancel before/after commit, return without forced equip.

### broker_flash_grenade_improved - ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/base_template_settings.lua:223+; native chain registration:356,360`. Existing strong quick_flash18:2828-2845 current native shot/time+pool; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_broker_grenade_ability_broker_flash_grenade_improved; test_fg16.lua:16-118 existing knife full-route -> test_native_ranged143.lua knife fixture; inject actual base-template quick action on current weapon, exact input, release/shot timestamp, charge, cancel before/after commit, return without forced equip.

### broker_tox_grenade - SOURCE_INVESTIGATION_INCOMPLETE

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/tox_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed)`. Existing strong throw_observation18:2921-2939 and settle_before_yield18:2940-2955 actual release/dispatch+pool; Policy.step:2268-2344 actual aim/release/return; preserve exact dedicated path. Missing full-route evidence is not a demonstrated production gap. 

Acceptance: Add exact registration (proposed, not existing): fg18_full_broker_grenade_ability_broker_tox_grenade; test_fg16.lua:237-276,379+ existing grenade aim/cancel contract; extend same harness with actual native item template and admitted anchor, equip and both legal release chains, native dispatch, matching pool debit, terminal/return; reject wrong anchor or consumed manual release.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/tox_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.

### broker_missile_launcher - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

Native `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/missile_launchers/missile_launcher.lua`. install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:4419-4468; install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:2185-2266; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/missile_launchers/missile_launcher.lua F03-SETTLE: item-channel-release success on blast seen plus item_fire_observed before requiring same pool debit/real projectile dispatch. Require exact native release/shot generation and own debit; backblast charge is not a projectile.

Acceptance: Add exact registration (proposed, not existing): fg18_full_broker_grenade_ability_broker_missile_launcher; test_fg16.lua:119-236 native action/ownership adapter and :237-276,379+ equipment/aim/cancel adapter; add native item action from the exact template, no name-only completion. Native backblast, release, actual shoot_projectile action/fire time, same pool, interrupted charge.

### cryptic_discharge_base - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetDischargeGate.lua:new/ack/observe/allow/emitted:5-68; install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetMeleePolicy.lua:_v45_f_final_allowed:256-316; _v47_f_note_emitted:317-325; start hook:326-345; install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatCompanionPriority.lua:request_external_voltaic:65-96; install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:parse_input140:1506-1556; install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_03.lua:ActionCrypticDischarge.start hook:105-110; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_discharge_base.lua:action_activate:23-39; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_discharge.lua:action_activate:23-39; native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/actions/action_cryptic_discharge.lua:start:35-135, finish:136+, native actual cost/effect count

Stamp actual emitted edge with current local player, current ability ID/template/pool, handler/component/context and native fixed clock, before balance. Do not ack from unrelated charge decrease or unrelated same-player start. Use exact fresh native action identity and actual cost from the native action; allow resource change to corroborate, not replace ownership. On context/owner/manual generation change retire the ticket without suppressing real F or creating automatic retry; retain unresolved observation if native terminal absent. Native action is uninterruptible once started; no artificial cancellation. Resolve actual effect charge count from current native talent keyword (always-full bonus) for forecast radius, independent of actual spend and reserve. Do not credit server-only arcs as hits. Use current action finish/terminal where observable; separate accepted local start, same-pool debit, actual end and server effect. Preserve defense rescue priority.

### cryptic_discharge - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetDischargeGate.lua:new/ack/observe/allow/emitted:5-68; install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetMeleePolicy.lua:_v45_f_final_allowed:256-316; _v47_f_note_emitted:317-325; start hook:326-345; install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatCompanionPriority.lua:request_external_voltaic:65-96; install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:parse_input140:1506-1556; install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_03.lua:ActionCrypticDischarge.start hook:105-110; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_discharge_base.lua:action_activate:23-39; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_discharge.lua:action_activate:23-39; native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/actions/action_cryptic_discharge.lua:start:35-135, finish:136+, native actual cost/effect count

Stamp actual emitted edge with current local player, current ability ID/template/pool, handler/component/context and native fixed clock, before balance. Do not ack from unrelated charge decrease or unrelated same-player start. Use exact fresh native action identity and actual cost from the native action; allow resource change to corroborate, not replace ownership. On context/owner/manual generation change retire the ticket without suppressing real F or creating automatic retry; retain unresolved observation if native terminal absent. Native action is uninterruptible once started; no artificial cancellation. Resolve actual effect charge count from current native talent keyword (always-full bonus) for forecast radius, independent of actual spend and reserve. Do not credit server-only arcs as hits. Use current action finish/terminal where observable; separate accepted local start, same-pool debit, actual end and server effect. Preserve defense rescue priority.

### cryptic_precision_stance - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetDoctrineAndCommands.lua:_auto_doctrine_request_stop:305-337; _auto_doctrine_tick:456-612; install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetViewAndTagging.lua:fallback combat_ability_pressed:88-112; install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatCompanionPriority.lua:request_external_doctrine:98-124; stop:126-144; install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:parse_input140:1557-1582; install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetConfigAndContext.lua:reset fields:477,626-638; install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetLifecycle.lua:cleanup:377,517; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_precision_stance.lua:action_stance_change:22-37; native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/actions/action_cryptic_precision_stance_toggle.lua:start, native toggle and cancellation; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/cryptic_abilities.lua:precision stance definition and native resource drain/regen

Request is not ownership. Arm pending exact receipt only after an actually synthetic nonphysical F write in current parser/fallback. Read fresh current native action generation, slot/pool and exact stance toggle; buff activation must belong to it. Core doctrine start/stop branches must observe physical F and not label it synthetic. Clear pending on manual takeover, rejected/expired request, context/equipment/ability replacement, disabled/unload. Keep current active manual stance strictly unowned. Require native current owned active generation before automated stop, and observe actual stop/terminal/active buff disappearance. Do not manufacture release or stop when ownership lost. Use existing smartdefense gates and fallback path.

### cryptic_servo_skull_order_base - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetMedicaeTransactions.lua:_auto_base_skill_tick:170-259; _base_skill_auto_cancel:140+; install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetViewAndTagging.lua:base press:113-132; install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetOrderReliability.lua:existing cancel/retire:128-184,268; install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetLifecycle.lua:base cleanup:345,485; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_servo_skull_order_base.lua:action_companion_start_ability:27-39; native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/actions/action_companion_start_ability.lua:native action start/finish; native_source/Darktide-Source-Code-1.13.4/scripts/utilities/companion/companion_servo_skull_ability.lua:start_order_ability_base:17-36

Preserve one emitted G edge after manual false input and native readiness; replace delivery-only terminal with separate pending native receipt bound to exact unit/ability/template/pool/generation. Correlate actual companion start action and matching consumed charge/buff onset; observe terminal or cancellation. Keep native effect separate. Retire pending at manual/context/companion loss and prevent duplicate automatic request on unconfirmed edge. Use native cooldown pause/ready as authoritative.

### cryptic_servo_skull_order - SOURCE_INVESTIGATION_INCOMPLETE

Inspected native aim/release dispatch in native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_servo_skull_order.lua:11-95; native_source/Darktide-Source-Code-1.13.4/scripts/utilities/companion/companion_servo_skull_ability.lua medicae/flamethrower/start variants; existing install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetMedicaeTransactions.lua:335-519 and install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetPurgatorTransactions.lua:711-999; install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetOrderReliability.lua:128-184 exact cancel; install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetViewAndTagging.lua heal/flame press/hold/release. Free flamethrower charge keyword means generic mandatory debit is wrong.

Retain N01-PENANCE concrete native objective linkage; do not rewrite this route or require finite-charge debit for native free-charge mode without complete per-mode proof.

Uninspected source: native_source/Darktide-Source-Code-1.13.4/scripts/utilities/companion/companion_servo_skull_ability.lua exact mode-specific shooting/hacking/medicae/flamethrower terminal callbacks and each talent-dependent alternate branch; install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetPhysicalInput.lua, SmartPetViewAndTagging.lua, SmartPetPurgatorTransactions.lua all phase-specific terminal/recovery observers not exhaustively matched to these native callbacks.

### adamant_whistle - CONFIRMED_PRODUCTION_CHANGE_REQUIRED

install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetOrdersAndDetonation.lua:_detonate_body:686-785; install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetViewAndTagging.lua:grenade_ability_pressed/hold det_stage:344-369; install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetConfigAndContext.lua:existing det state and reset; install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetLifecycle.lua:existing det cleanup; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/adamant_whistle.lua:action_aim:38-51; action_order_companion:52-60; native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/actions/action_order_companion.lua:native trigger_time and actual companion command; server effect

Retain admitted current dog/target/context and exact grenade_ability identity/charges at press. Actual native aim action generation and legal chain must precede owned release; current physical G remains authoritative. Do not clear ownership at false HOLD alone. Separate press, native aim, one release, waiting native order, matching same pool debit/terminal, cancelled/unconfirmed. Never retransmit due to elapsed time only when native state unresolved. Abort on context/companion/ability/manual/defense replacement without converting stale owned HOLD into unintended order; use native cancel/retirement path already available and current writer. Notification must distinguish request/acceptance; native server effect remains unverified.

### cryptic_servo_skull_order_base_inactive - REVIEWED_NO_CHANGE

Native cryptic_abilities.lua:211-214 overrides cloned max_charges=0 and ability_template=nil. Never cast.




## E. Smart Penances targeted native objective accounting

The following source-supported records supplement retained class ability, shield, Punk Rage and Veteran findings. Native progress is the sole qualifying evidence; no artificial statistic changes. Broader class achievement emitters and all optimizer/active-control paths are not exhaustively closed. This is not a claim that every class objective has now been independently audited.

| Native achievement/stat family | Native source | Qualifying event | Build/mission | Existing owner | Disposition/required change |
|---|---|---|---|---|---|
| cryptic_medicae_saves | achievement_definitions.lua:2198-2223; stat_definitions.lua:7489-7517 | hogtied/knocked_down/netted exact ally state on hook_cryptic_servo_skull_medicae_helps_ally | cryptic_servo_skull_improved and actual Medicae mode; each unfinished stat separately | applicability.lua:640-660; SmartPetMedicaeTransactions.lua:335-519; native progress readback | N01-PENANCE: prioritize qualifying unfinished rescue state within existing safety/eligibility; actual native event only; no fabricated rescue. |
| cryptic_hacking_solves | achievement_definitions.lua:2224-2257; stat_definitions.lua:7518-7565 | hook_cryptic_servo_skull_hacking_completed sets mission-specific flag | cm_habs, cm_raid, lm_cooling, op_train or expedition; improved skull and actual hacking mode | applicability.lua:1036-1044,1187-1295; existing Pet order owner | N01-PENANCE: exact eligible objective/order and native completion/progress; generic scanner success does not count. |
| cryptic_flamethrower_kills | achievement_definitions.lua:2258-2270; stat_definitions.lua:7566-7586 | reset on flame_attack_start; increment on unique_minion_hit; target 80, not unique kills | actual flamethrower mode, no universal finite charge for talent free-use | SmartPetPurgatorTransactions.lua:711-999; applicability/optimizer | N01-PENANCE: use exact current attack cohort and qualifying native unique hits, not forecast or total kills. |
| cryptic_use_three_ability_charges / cryptic_use_one_ability_charge | achievement_definitions.lua:2386-2415; stat_definitions.lua:7678-7713 | hook_ability_charges_consumed_from_ability_use, combat_ability; >=2 for nominal three-charge achievement, exactly1 for one | actual native combat pool; no talent-independent charge assumption | SmartPetMeleePolicy.lua:256-345 and Core Voltaic gate; current Advisor generic progress | F04-DISCHARGE and N01: actual debit size, not full effect count; reserve and emergency always apply. No new unconditional spend. |
| cryptic_precision_stance_weakspot_kills | achievement_definitions.lua:2416+; stat_definitions.lua:7714-7734 | hook_kill ranged, hit_weakspot and attacker buff keyword cryptic_precision_stance | active native precision stance | existing SmartAiming weakspot policy, SmartPet doctrine owner; actual native progress | F04-DOCTRINE exact ownership; no competing target/controller; count only native progress. |
| cryptic_force_field_ranged_attacks_protection | stat_definitions.lua:7735-7753 | hook_crytic_force_field_hit, attack_type ranged or count_as_ranged_attack | actual Cryptic field build/placement | SmartAbilities field policy and Advisor applicability | Do not equate field cast with counted hit; exact native field event/owner still source-investigation incomplete. |
| cryptic_chordclaw_kills_combo | achievement_definitions.lua:2323+; stat_definitions.lua:7657-7677 | hook_elite_chordclaw_kills, increment then decrement after 10s; target5 | actual Chordclaw native qualifying elite kills | SmartAbilitiesClawState and existing native claw planner | F03 exact cast settlement; count actual kill events, not hit estimates. Full native stat source callback and optimizer link not closed. |
| cryptic_weapon_malfunction_on_elite_ranged | achievement_definitions.lua:2286+; stat_definitions.lua:7598+ | native malfunction on ranged elite, not every discharge or arc | applicability.lua:665-670 any of cryptic_discharge / cryptic_grenade_ability_arc_grenade | actual native discharge/Arc effects | Exact event/variant binding and existing progress observation not exhaustively traced; no automatic cast solely on name. |
| cryptic_overload_stacking / cryptic_enemies_electrocuted / cryptic_arc_jumps | achievement_definitions.lua:2271-2322; stat_definitions.lua:7587-7656 | native overload trigger, electrocution and arc jump counters are distinct | actual qualifying talent/effect/weapon | existing optimizer and current effects | Native emitters and full talent alternative linkage not fully adjudicated; no extra artificial stat progress. |
| cryptic_complete_mission_with_all_main_talents / cryptic_win_using_* / cryptic_win_in_all_game_modes | achievement_definitions.lua:2425+; stat_definitions.lua:7760+ | native successful mission/build/mode predicates | actual selected talents, mode and successful completion | applicability.lua:580-637,1044-1077; optimizer search_tree | Retain compound talent route and native progress; no production defect established in inspected path; full per-build callback review remains incomplete. |
| cryptic_restore_ability_charges_using_power_generation / cryptic_percent_mission_won_with_dissector_stacks | stat_definitions.lua:7754+ | actual native ability charge gained / successful mission duration with stacks | cryptic_redline/dissector build restrictions | applicability.lua:585-609 and current optimizer | Exact native qualifying callbacks and actual active controller relevance not fully mapped; no invented objective automation. |
| cryptic_melee_weapons_mastery / cryptic_ranged_weapons_mastery | achievement_definitions.lua:2337-2385 | native mastery track level20 per listed item pattern | actual mastery progression, not combat cast | applicability.lua:1068-1069 and existing BetterInventory | No new active combat implementation; preserve native progression. Not a reason to synthesize stat changes. |

## F. BetterInventory retention and lifecycle closure

Confirmed cancelled catalog generation can continue native backend reads because the existing stage admission parameter is not passed by the Games Lantern producer. The existing ordinary catalog controller does use per-stage admission. Retain current account fences, bounded catalog scope/cache and native shared Promise semantics; do not cancel unowned backend reads. The exact correction is S02-CATALOG-IMPORT. The bounded material target cache retains service identity until invalidated; add explicit teardown after existing cancellation, S02-MATERIAL-CACHE. These are bounded or outstanding-request retention paths, not proven monotonic heap leaks.

Unresolved source investigation: `auto_crafter/darktide/backend.lua:1537-1572,2446-2548` `_catalog_read53`, `discover_weapon_identity57`, `discover_weapon_catalog`; `BetterInventory_h40_crafting117.lua:247-349,502-595,876+` material batch and per-run caches; `SmartCombatCatalogReadScope53.lua:7-78` shared pending callbacks; native Promise cancellation callbacks and every alternate account mutation/cleanup path have not been exhaustively matched. A raw fallback after scope replacement is a candidate risk, not a confirmed extra defect. Do not impose global cache rewrite. Historical 55-minute/1 GiB event remains unattributed.

## G. Dead-code closure

All twelve additional candidates were checked against actual lexical definitions and reference scan of install/mods and validation Lua/Python. A lexical local with exactly one name occurrence at its declaration is not directly exported, captured, registered or dynamically named; preserve all callees and adjacent functions. Scope is project-owned cleanup per AGENTS.md; no quota, no edits made. Original two PenanceAdvisor locals and three validation bindings remain confirmed.

| Name | Exact definition | Reference count | Disposition |
|---|---|---:|---|
| `safe_get` | `install/mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_lifecycle.lua:241-245` | 1 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED - Remove only lexical definition inclusive start/end; preserve adjacent live functions and shared callees. |
| `auto_replace_slot` | `install/mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_lifecycle.lua:1042-1152` | 1 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED - Remove only lexical definition inclusive start/end; preserve adjacent live functions and shared callees. |
| `extraction_result` | `install/mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_lifecycle.lua:1603-1619` | 1 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED - Remove only lexical definition inclusive start/end; preserve adjacent live functions and shared callees. |
| `claim_mastery_if_needed` | `install/mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_lifecycle.lua:1621-1628` | 1 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED - Remove only lexical definition inclusive start/end; preserve adjacent live functions and shared callees. |
| `item_cost_for_operation` | `install/mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_lifecycle.lua:1770-1785` | 1 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED - Remove only lexical definition inclusive start/end; preserve adjacent live functions and shared callees. |
| `general_trait_plan` | `install/mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_lifecycle.lua:2208-2234` | 1 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED - Remove only lexical definition inclusive start/end; preserve adjacent live functions and shared callees. |
| `best_strict_family_godroll` | `install/mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_lifecycle.lua:2981-2989` | 1 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED - Remove only lexical definition inclusive start/end; preserve adjacent live functions and shared callees. |
| `offer_label` | `install/mods/BetterInventory/scripts/mods/BetterInventory/auto_crafter/darktide/panel.lua:357-359` | 1 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED - Remove only lexical definition inclusive start/end; preserve adjacent live functions and shared callees. |
| `offer_detail` | `install/mods/BetterInventory/scripts/mods/BetterInventory/auto_crafter/darktide/panel.lua:403-409` | 1 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED - Remove only lexical definition inclusive start/end; preserve adjacent live functions and shared callees. |
| `auto_hub` | `install/mods/SmartGraphics/scripts/mods/SmartGraphics/SmartGraphics_graphics.lua:1583-1632` | 1 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED - Remove only lexical definition inclusive start/end; preserve adjacent live functions and shared callees. |
| `write_model` | `install/mods/SmartGraphics/scripts/mods/SmartGraphics/SmartGraphics_learning.lua:878-971` | 1 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED - Remove only lexical definition inclusive start/end; preserve adjacent live functions and shared callees. |
| `sprint_blocks_fire` | `install/mods/SmartOverloads/scripts/mods/SmartOverloads/SmartOverloads.lua:1454-1473` | 1 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED - Remove only lexical definition inclusive start/end; preserve adjacent live functions and shared callees. |

Original retained removals: `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_penance_preset_builder.lua:232-250 remembered_managed_id`, `1480-1484 definition_contains` (check declaration preceding body); `validation/harness/test141.lua:517`, `test143.lua:1100` unused old_script binding; `test_production143.lua:4` unused harness binding while preserving native_bootstrap side effect. Keep assail_soft, public Veteran compatibility, dynamic callbacks, shared helpers, historical cases.

## H. Acceptance map - exact 110 previously unmapped ranged positions

These are proposed extensions of the existing fixture families, not new registered cases or proved absence. The source investigation for final native absence must use actual generated native graph, resolved handling and exact field; missing literals do not establish absence. The 54 historical F/G registrations are individually mapped in section D and the JSON. Preserve every denominator and all 19 historical definitions. No execution.

| Matrix line | Native template | Field | Existing fixture family / required extension | Exact proof |
|---:|---|---|---|---|
| 2049 | autogun_p3_m2 | special | responsive_special_hold_sweep or responsive_special_sweep / responsive_special_lifecycle | Exact special native action(s), legal root/chain, utility vs contact, actual own generation/release/terminal; no ordinary shot substitution. |
| 2212 | dual_autopistols_p1_m1 | native_single | responsive_matrix_native_single | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. |
| 2213 | dual_autopistols_p1_m1 | native_burst | responsive_matrix_native_burst | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. |
| 2259 | dual_stubpistols_p1_m1 | native_auto | responsive_matrix_native_auto | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. |
| 2261 | dual_stubpistols_p1_m1 | native_burst | responsive_matrix_native_burst | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. |
| 2285 | flamer_p1_m1 | native_burst | responsive_matrix_native_burst | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. |
| 2289 | flamer_p1_m1 | special | responsive_special_hold_sweep or responsive_special_sweep / responsive_special_lifecycle | Exact special native action(s), legal root/chain, utility vs contact, actual own generation/release/terminal; no ordinary shot substitution. |
| 2307 | forcestaff_p1_m1 | native_auto | charge native mode-specific extension in run_charge_case:832-1036 and exact current Staff/Plasma controller | Distinguish charged primary/secondary and actual effective native fire family; do not use charge presence to prove single/auto/burst. Exact native mode observation or authenticated absence. |
| 2309 | forcestaff_p1_m1 | native_burst | charge native mode-specific extension in run_charge_case:832-1036 and exact current Staff/Plasma controller | Distinguish charged primary/secondary and actual effective native fire family; do not use charge presence to prove single/auto/burst. Exact native mode observation or authenticated absence. |
| 2312 | forcestaff_p1_m1 | mode_transition | charge_mode_transition | Fresh native before/after action/configuration/slot, old generation retired; distinct exact mode, not repeated root. If no separate mode prove absence. |
| 2313 | forcestaff_p1_m1 | special | charge special native vent/quell or actual utility action extension in run_charge_case:832-1036 | Exact current native vent/quell/special input, charge/Peril/heat and action identity; prove absent if none, not from missing matrix case. |
| 2314 | forcestaff_p1_m1 | resource_depletion | charge_resource_depletion | Exact native ammo/Peril/heat resource boundary and safe retirement; no invented resource debit. |
| 2320 | forcestaff_p1_m1 | hard_override | charge_hard_override | Actual physical override after committed/pending state, preserve native action/cancel, no replay/retired owner. |
| 2325 | forcestaff_p1_m1 | native_generation | charge_existing_generation | Distinct action/context/start generation, reject stale receipt, no double emission. |
| 2332 | forcestaff_p2_m1 | native_single | charge native mode-specific extension in run_charge_case:832-1036 and exact current Staff/Plasma controller | Distinguish charged primary/secondary and actual effective native fire family; do not use charge presence to prove single/auto/burst. Exact native mode observation or authenticated absence. |
| 2333 | forcestaff_p2_m1 | native_burst | charge native mode-specific extension in run_charge_case:832-1036 and exact current Staff/Plasma controller | Distinguish charged primary/secondary and actual effective native fire family; do not use charge presence to prove single/auto/burst. Exact native mode observation or authenticated absence. |
| 2336 | forcestaff_p2_m1 | mode_transition | charge_mode_transition | Fresh native before/after action/configuration/slot, old generation retired; distinct exact mode, not repeated root. If no separate mode prove absence. |
| 2337 | forcestaff_p2_m1 | special | charge special native vent/quell or actual utility action extension in run_charge_case:832-1036 | Exact current native vent/quell/special input, charge/Peril/heat and action identity; prove absent if none, not from missing matrix case. |
| 2338 | forcestaff_p2_m1 | resource_depletion | charge_resource_depletion | Exact native ammo/Peril/heat resource boundary and safe retirement; no invented resource debit. |
| 2344 | forcestaff_p2_m1 | hard_override | charge_hard_override | Actual physical override after committed/pending state, preserve native action/cancel, no replay/retired owner. |
| 2349 | forcestaff_p2_m1 | native_generation | charge_existing_generation | Distinct action/context/start generation, reject stale receipt, no double emission. |
| 2355 | forcestaff_p3_m1 | native_auto | charge native mode-specific extension in run_charge_case:832-1036 and exact current Staff/Plasma controller | Distinguish charged primary/secondary and actual effective native fire family; do not use charge presence to prove single/auto/burst. Exact native mode observation or authenticated absence. |
| 2357 | forcestaff_p3_m1 | native_burst | charge native mode-specific extension in run_charge_case:832-1036 and exact current Staff/Plasma controller | Distinguish charged primary/secondary and actual effective native fire family; do not use charge presence to prove single/auto/burst. Exact native mode observation or authenticated absence. |
| 2360 | forcestaff_p3_m1 | mode_transition | charge_mode_transition | Fresh native before/after action/configuration/slot, old generation retired; distinct exact mode, not repeated root. If no separate mode prove absence. |
| 2361 | forcestaff_p3_m1 | special | charge special native vent/quell or actual utility action extension in run_charge_case:832-1036 | Exact current native vent/quell/special input, charge/Peril/heat and action identity; prove absent if none, not from missing matrix case. |
| 2362 | forcestaff_p3_m1 | resource_depletion | charge_resource_depletion | Exact native ammo/Peril/heat resource boundary and safe retirement; no invented resource debit. |
| 2368 | forcestaff_p3_m1 | hard_override | charge_hard_override | Actual physical override after committed/pending state, preserve native action/cancel, no replay/retired owner. |
| 2373 | forcestaff_p3_m1 | native_generation | charge_existing_generation | Distinct action/context/start generation, reject stale receipt, no double emission. |
| 2379 | forcestaff_p4_m1 | native_auto | charge native mode-specific extension in run_charge_case:832-1036 and exact current Staff/Plasma controller | Distinguish charged primary/secondary and actual effective native fire family; do not use charge presence to prove single/auto/burst. Exact native mode observation or authenticated absence. |
| 2381 | forcestaff_p4_m1 | native_burst | charge native mode-specific extension in run_charge_case:832-1036 and exact current Staff/Plasma controller | Distinguish charged primary/secondary and actual effective native fire family; do not use charge presence to prove single/auto/burst. Exact native mode observation or authenticated absence. |
| 2384 | forcestaff_p4_m1 | mode_transition | charge_mode_transition | Fresh native before/after action/configuration/slot, old generation retired; distinct exact mode, not repeated root. If no separate mode prove absence. |
| 2385 | forcestaff_p4_m1 | special | charge special native vent/quell or actual utility action extension in run_charge_case:832-1036 | Exact current native vent/quell/special input, charge/Peril/heat and action identity; prove absent if none, not from missing matrix case. |
| 2386 | forcestaff_p4_m1 | resource_depletion | charge_resource_depletion | Exact native ammo/Peril/heat resource boundary and safe retirement; no invented resource debit. |
| 2392 | forcestaff_p4_m1 | hard_override | charge_hard_override | Actual physical override after committed/pending state, preserve native action/cancel, no replay/retired owner. |
| 2397 | forcestaff_p4_m1 | native_generation | charge_existing_generation | Distinct action/context/start generation, reject stale receipt, no double emission. |
| 2409 | galvanic_rifle_p1_m1 | special | responsive_special_hold_sweep or responsive_special_sweep / responsive_special_lifecycle | Exact special native action(s), legal root/chain, utility vs contact, actual own generation/release/terminal; no ordinary shot substitution. |
| 2427 | ogryn_gauntlet_p1_m1 | native_auto | responsive_matrix_native_auto | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. |
| 2429 | ogryn_gauntlet_p1_m1 | native_burst | responsive_matrix_native_burst | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. |
| 2435 | ogryn_gauntlet_p1_m1 | reload | responsive_reload_lifecycle | Exact native reload/vent/quell as applicable, resource state before/after and terminal; no ammo reload assertion for no-ammo Staff. |
| 2440 | ogryn_gauntlet_p1_m1 | hard_override | responsive_hard_override | Actual physical override after committed/pending state, preserve native action/cancel, no replay/retired owner. |
| 2444 | ogryn_gauntlet_p1_m1 | empty_ammo | responsive_empty_ammo | Actual native ammo pool and empty gate, no synthetic shot; if weapon uses no ammo prove absence. |
| 2524 | lasgun_p2_m1 | native_single | responsive_matrix_native_single | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. |
| 2528 | lasgun_p2_m1 | mode_transition | responsive_mode_transition | Fresh native before/after action/configuration/slot, old generation retired; distinct exact mode, not repeated root. If no separate mode prove absence. |
| 2529 | lasgun_p2_m1 | special | responsive_special_hold_sweep or responsive_special_sweep / responsive_special_lifecycle | Exact special native action(s), legal root/chain, utility vs contact, actual own generation/release/terminal; no ordinary shot substitution. |
| 2530 | lasgun_p2_m1 | resource_depletion | responsive_resource_depletion | Exact native ammo/Peril/heat resource boundary and safe retirement; no invented resource debit. |
| 2531 | lasgun_p2_m1 | reload | responsive_reload_lifecycle | Exact native reload/vent/quell as applicable, resource state before/after and terminal; no ammo reload assertion for no-ammo Staff. |
| 2536 | lasgun_p2_m1 | hard_override | responsive_hard_override | Actual physical override after committed/pending state, preserve native action/cancel, no replay/retired owner. |
| 2539 | lasgun_p2_m1 | native_ray_lost | responsive_ray_lost / responsive_active_ray_lost | Loss of actual target ray while pending and active; retirement, no extra synthetic release. |
| 2540 | lasgun_p2_m1 | empty_ammo | responsive_empty_ammo | Actual native ammo pool and empty gate, no synthetic shot; if weapon uses no ammo prove absence. |
| 2543 | lasgun_p2_m1 | trigger_disable | responsive_trigger_disable / responsive_active_trigger_disable | Disable exact active/pending trigger, preserve user input and native terminal. |
| 2548 | lasgun_p2_m2 | native_single | responsive_matrix_native_single | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. |
| 2552 | lasgun_p2_m2 | mode_transition | responsive_mode_transition | Fresh native before/after action/configuration/slot, old generation retired; distinct exact mode, not repeated root. If no separate mode prove absence. |
| 2553 | lasgun_p2_m2 | special | responsive_special_hold_sweep or responsive_special_sweep / responsive_special_lifecycle | Exact special native action(s), legal root/chain, utility vs contact, actual own generation/release/terminal; no ordinary shot substitution. |
| 2554 | lasgun_p2_m2 | resource_depletion | responsive_resource_depletion | Exact native ammo/Peril/heat resource boundary and safe retirement; no invented resource debit. |
| 2555 | lasgun_p2_m2 | reload | responsive_reload_lifecycle | Exact native reload/vent/quell as applicable, resource state before/after and terminal; no ammo reload assertion for no-ammo Staff. |
| 2560 | lasgun_p2_m2 | hard_override | responsive_hard_override | Actual physical override after committed/pending state, preserve native action/cancel, no replay/retired owner. |
| 2563 | lasgun_p2_m2 | native_ray_lost | responsive_ray_lost / responsive_active_ray_lost | Loss of actual target ray while pending and active; retirement, no extra synthetic release. |
| 2564 | lasgun_p2_m2 | empty_ammo | responsive_empty_ammo | Actual native ammo pool and empty gate, no synthetic shot; if weapon uses no ammo prove absence. |
| 2567 | lasgun_p2_m2 | trigger_disable | responsive_trigger_disable / responsive_active_trigger_disable | Disable exact active/pending trigger, preserve user input and native terminal. |
| 2572 | lasgun_p2_m3 | native_single | responsive_matrix_native_single | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. |
| 2576 | lasgun_p2_m3 | mode_transition | responsive_mode_transition | Fresh native before/after action/configuration/slot, old generation retired; distinct exact mode, not repeated root. If no separate mode prove absence. |
| 2577 | lasgun_p2_m3 | special | responsive_special_hold_sweep or responsive_special_sweep / responsive_special_lifecycle | Exact special native action(s), legal root/chain, utility vs contact, actual own generation/release/terminal; no ordinary shot substitution. |
| 2578 | lasgun_p2_m3 | resource_depletion | responsive_resource_depletion | Exact native ammo/Peril/heat resource boundary and safe retirement; no invented resource debit. |
| 2579 | lasgun_p2_m3 | reload | responsive_reload_lifecycle | Exact native reload/vent/quell as applicable, resource state before/after and terminal; no ammo reload assertion for no-ammo Staff. |
| 2584 | lasgun_p2_m3 | hard_override | responsive_hard_override | Actual physical override after committed/pending state, preserve native action/cancel, no replay/retired owner. |
| 2587 | lasgun_p2_m3 | native_ray_lost | responsive_ray_lost / responsive_active_ray_lost | Loss of actual target ray while pending and active; retirement, no extra synthetic release. |
| 2588 | lasgun_p2_m3 | empty_ammo | responsive_empty_ammo | Actual native ammo pool and empty gate, no synthetic shot; if weapon uses no ammo prove absence. |
| 2591 | lasgun_p2_m3 | trigger_disable | responsive_trigger_disable / responsive_active_trigger_disable | Disable exact active/pending trigger, preserve user input and native terminal. |
| 2670 | laspistol_p1_m1 | charge_release | charge release path / authenticated native absence | Resolve actual charge action and release graph; ordinary Psyker push/held input is not charged projectile. |
| 2673 | laspistol_p1_m1 | special | responsive_special_hold_sweep or responsive_special_sweep / responsive_special_lifecycle | Exact special native action(s), legal root/chain, utility vs contact, actual own generation/release/terminal; no ordinary shot substitution. |
| 2694 | laspistol_p1_m3 | charge_release | charge release path / authenticated native absence | Resolve actual charge action and release graph; ordinary Psyker push/held input is not charged projectile. |
| 2697 | laspistol_p1_m3 | special | responsive_special_hold_sweep or responsive_special_sweep / responsive_special_lifecycle | Exact special native action(s), legal root/chain, utility vs contact, actual own generation/release/terminal; no ordinary shot substitution. |
| 2883 | plasmagun_p1_m1 | native_auto | charge native mode-specific extension in run_charge_case:832-1036 and exact current Staff/Plasma controller | Distinguish charged primary/secondary and actual effective native fire family; do not use charge presence to prove single/auto/burst. Exact native mode observation or authenticated absence. |
| 2884 | plasmagun_p1_m1 | native_single | charge native mode-specific extension in run_charge_case:832-1036 and exact current Staff/Plasma controller | Distinguish charged primary/secondary and actual effective native fire family; do not use charge presence to prove single/auto/burst. Exact native mode observation or authenticated absence. |
| 2885 | plasmagun_p1_m1 | native_burst | charge native mode-specific extension in run_charge_case:832-1036 and exact current Staff/Plasma controller | Distinguish charged primary/secondary and actual effective native fire family; do not use charge presence to prove single/auto/burst. Exact native mode observation or authenticated absence. |
| 2888 | plasmagun_p1_m1 | mode_transition | charge_mode_transition | Fresh native before/after action/configuration/slot, old generation retired; distinct exact mode, not repeated root. If no separate mode prove absence. |
| 2889 | plasmagun_p1_m1 | special | charge special native vent/quell or actual utility action extension in run_charge_case:832-1036 | Exact current native vent/quell/special input, charge/Peril/heat and action identity; prove absent if none, not from missing matrix case. |
| 2890 | plasmagun_p1_m1 | resource_depletion | charge_resource_depletion | Exact native ammo/Peril/heat resource boundary and safe retirement; no invented resource debit. |
| 2891 | plasmagun_p1_m1 | reload | charge hard_override + native reload adapter | Exact native reload/vent/quell as applicable, resource state before/after and terminal; no ammo reload assertion for no-ammo Staff. |
| 2896 | plasmagun_p1_m1 | hard_override | charge_hard_override | Actual physical override after committed/pending state, preserve native action/cancel, no replay/retired owner. |
| 2899 | plasmagun_p1_m1 | native_ray_lost | charge_active_ray_lost | Loss of actual target ray while pending and active; retirement, no extra synthetic release. |
| 2900 | plasmagun_p1_m1 | empty_ammo | charge_empty_ammo | Actual native ammo pool and empty gate, no synthetic shot; if weapon uses no ammo prove absence. |
| 2903 | plasmagun_p1_m1 | trigger_disable | charge_active_trigger_disable | Disable exact active/pending trigger, preserve user input and native terminal. |
| 2907 | plasmagun_p1_m2 | native_auto | charge native mode-specific extension in run_charge_case:832-1036 and exact current Staff/Plasma controller | Distinguish charged primary/secondary and actual effective native fire family; do not use charge presence to prove single/auto/burst. Exact native mode observation or authenticated absence. |
| 2908 | plasmagun_p1_m2 | native_single | charge native mode-specific extension in run_charge_case:832-1036 and exact current Staff/Plasma controller | Distinguish charged primary/secondary and actual effective native fire family; do not use charge presence to prove single/auto/burst. Exact native mode observation or authenticated absence. |
| 2909 | plasmagun_p1_m2 | native_burst | charge native mode-specific extension in run_charge_case:832-1036 and exact current Staff/Plasma controller | Distinguish charged primary/secondary and actual effective native fire family; do not use charge presence to prove single/auto/burst. Exact native mode observation or authenticated absence. |
| 2912 | plasmagun_p1_m2 | mode_transition | charge_mode_transition | Fresh native before/after action/configuration/slot, old generation retired; distinct exact mode, not repeated root. If no separate mode prove absence. |
| 2913 | plasmagun_p1_m2 | special | charge special native vent/quell or actual utility action extension in run_charge_case:832-1036 | Exact current native vent/quell/special input, charge/Peril/heat and action identity; prove absent if none, not from missing matrix case. |
| 2914 | plasmagun_p1_m2 | resource_depletion | charge_resource_depletion | Exact native ammo/Peril/heat resource boundary and safe retirement; no invented resource debit. |
| 2915 | plasmagun_p1_m2 | reload | charge hard_override + native reload adapter | Exact native reload/vent/quell as applicable, resource state before/after and terminal; no ammo reload assertion for no-ammo Staff. |
| 2920 | plasmagun_p1_m2 | hard_override | charge_hard_override | Actual physical override after committed/pending state, preserve native action/cancel, no replay/retired owner. |
| 2923 | plasmagun_p1_m2 | native_ray_lost | charge_active_ray_lost | Loss of actual target ray while pending and active; retirement, no extra synthetic release. |
| 2924 | plasmagun_p1_m2 | empty_ammo | charge_empty_ammo | Actual native ammo pool and empty gate, no synthetic shot; if weapon uses no ammo prove absence. |
| 2927 | plasmagun_p1_m2 | trigger_disable | charge_active_trigger_disable | Disable exact active/pending trigger, preserve user input and native terminal. |
| 3147 | shotgun_p2_m1 | native_auto | responsive_matrix_native_auto | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. |
| 3149 | shotgun_p2_m1 | native_burst | responsive_matrix_native_burst | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. |
| 3171 | shotgun_p2_m3 | native_auto | responsive_matrix_native_auto | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. |
| 3173 | shotgun_p2_m3 | native_burst | responsive_matrix_native_burst | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. |
| 3271 | shotpistol_shield_p1_m1 | ads | responsive_ads_root | Actual native aim action/ADS configuration admitted and distinct aim/shot observation; shield wield/block is not ADS. Authenticate absence if no native ADS. |
| 3272 | shotpistol_shield_p1_m1 | mode_transition | responsive_mode_transition | Fresh native before/after action/configuration/slot, old generation retired; distinct exact mode, not repeated root. If no separate mode prove absence. |
| 3339 | needlepistol_p1_m1 | native_auto | responsive_matrix_native_auto | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. |
| 3341 | needlepistol_p1_m1 | native_burst | responsive_matrix_native_burst | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. |
| 3363 | needlepistol_p1_m2 | native_auto | responsive_matrix_native_auto | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. |
| 3365 | needlepistol_p1_m2 | native_burst | responsive_matrix_native_burst | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. |
| 3387 | needlepistol_p1_m3 | native_auto | responsive_matrix_native_auto | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. Backend item mapping remains unresolved; native controlled template may be tested only under its actual template, not claimed obtainable item identity. |
| 3389 | needlepistol_p1_m3 | native_burst | responsive_matrix_native_burst | Resolve current native effective fire_configuration, actual handling/cadence and native action generator, then use exact applicable mode and distinct native shot receipt; if absent, prove precise field from resolved native graph+handling, not lack of literal or fixture. Backend item mapping remains unresolved; native controlled template may be tested only under its actual template, not claimed obtainable item identity. |
| 3394 | needlepistol_p1_m3 | resource_depletion | responsive_resource_depletion | Exact native ammo/Peril/heat resource boundary and safe retirement; no invented resource debit. Backend item mapping remains unresolved; native controlled template may be tested only under its actual template, not claimed obtainable item identity. |
| 3395 | needlepistol_p1_m3 | reload | responsive_reload_lifecycle | Exact native reload/vent/quell as applicable, resource state before/after and terminal; no ammo reload assertion for no-ammo Staff. Backend item mapping remains unresolved; native controlled template may be tested only under its actual template, not claimed obtainable item identity. |
| 3400 | needlepistol_p1_m3 | hard_override | responsive_hard_override | Actual physical override after committed/pending state, preserve native action/cancel, no replay/retired owner. Backend item mapping remains unresolved; native controlled template may be tested only under its actual template, not claimed obtainable item identity. |
| 3404 | needlepistol_p1_m3 | empty_ammo | responsive_empty_ammo | Actual native ammo pool and empty gate, no synthetic shot; if weapon uses no ammo prove absence. Backend item mapping remains unresolved; native controlled template may be tested only under its actual template, not claimed obtainable item identity. |

## I. Authoritative dependency-ordered change queue

Every unit begins with focused latest-source precheck. No reset. Production changes first; separate infrastructure commits; final private packaging only. The JSON contains every retained and new unit with exact files, function lines, state, invariants, caller changes, development completion and future external validation. Review/evidence units are not speculative production edits.

| Order | Unit | Class | Disposition | Dependencies |
|---:|---|---|---|---|
| 1 | C01-HOLD | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |  |
| 2 | C02-CONTEXT | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |  |
| 3 | F04-DISCHARGE | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | C01-HOLD, C02-CONTEXT |
| 4 | F04-DOCTRINE | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | C01-HOLD, C02-CONTEXT |
| 5 | M01-POWER | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | C01-HOLD, C02-CONTEXT |
| 6 | M01-SHIELD | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | M01-POWER, C01-HOLD, C02-CONTEXT |
| 7 | M01-HEAT | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | M01-POWER, C01-HOLD, C02-CONTEXT |
| 8 | M01-COOLDOWN | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | M01-POWER, C01-HOLD, C02-CONTEXT |
| 9 | M01-WAVE | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | M01-POWER, C01-HOLD, C02-CONTEXT |
| 10 | M01-HAMMER | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | M01-POWER, C01-HOLD, C02-CONTEXT |
| 11 | M02-SHIVS | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | M01-POWER |
| 12 | R01-CHEM | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | C01-HOLD, C02-CONTEXT |
| 13 | R01-CONTACT | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | C01-HOLD, C02-CONTEXT, R01-CHEM |
| 14 | F02-ASSAIL | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | C02-CONTEXT |
| 15 | F03-SETTLE | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | C01-HOLD, C02-CONTEXT, F02-ASSAIL |
| 16 | F04-WHISTLE | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | C01-HOLD, C02-CONTEXT |
| 17 | F04-BASE-SKULL | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | C01-HOLD, C02-CONTEXT |
| 18 | N01-PENANCE | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | F03-SETTLE, F04-DISCHARGE, F04-DOCTRINE, F04-WHISTLE, F04-BASE-SKULL |
| 19 | S02-CATALOG-IMPORT | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | C02-CONTEXT |
| 20 | S02-MATERIAL-CACHE | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | S02-CATALOG-IMPORT |
| 21 | S03-BUDGET | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | C02-CONTEXT, M01-POWER, F02-ASSAIL |
| 22 | S04-PROD | production | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | N01-PENANCE |
| 23 | A02-FIRE | validation | ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED |  |
| 24 | A04-JIT | validation | ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED |  |
| 25 | A03-FG | validation | ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED | F03-SETTLE, N01-PENANCE, A02-FIRE, A04-JIT, F04-DISCHARGE, F04-DOCTRINE, F04-WHISTLE, F04-BASE-SKULL |
| 26 | A05-MATRIX | validation | ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED | A02-FIRE, A04-JIT, A03-FG |
| 27 | S04-VALID | validation | ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED | A03-FG |
| 28 | R02-STAFF | review | REVIEWED_NO_CHANGE | C02-CONTEXT |
| 29 | F01-ECONOMY | review | SOURCE_INVESTIGATION_INCOMPLETE | F02-ASSAIL, F03-SETTLE |
| 30 | N02-ACCURACY | review | SOURCE_INVESTIGATION_INCOMPLETE | R01-CHEM, F03-SETTLE |
| 31 | S01-COMPILER | review | EXTERNALLY_BLOCKED | C02-CONTEXT |
| 32 | A01-IDENTITY | packaging | ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED | A05-MATRIX, S04-VALID, S04-PROD, S03-BUDGET, C01-HOLD, C02-CONTEXT, F04-DISCHARGE, F04-DOCTRINE, M01-POWER, M01-SHIELD, M01-HEAT, M01-COOLDOWN, M01-WAVE, M01-HAMMER, M02-SHIVS, R01-CHEM, R01-CONTACT, F02-ASSAIL, F03-SETTLE, F04-WHISTLE, F04-BASE-SKULL, N01-PENANCE, S02-CATALOG-IMPORT, S02-MATERIAL-CACHE, A02-FIRE, A04-JIT, A03-FG |

### I.1 New function-level implementation units

#### M01-SHIELD

**Defect:** WeaponSpecialBlockCharges projected state does not follow native across-action transition; powermaul_shield_p1_m1, powermaul_shield_p1_m2

**Existing state:** Existing live slot special state, native counter/expiry, beam branch contacts, active variant, projected action times.

**Production paths:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - native_contact_activations:6-49; runtime_special_state:249-275
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:563-650
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - Engine.choose:815-821,980-982,1054-1064
**Native references:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_block_charges.lua` - 30-82; blocked_attack/passive acquisition
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_maul_shields/powermaul_shield_p1_m1.lua` - actual activation, conditional chains and tweak_data in per-mark inventory
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_maul_shields/powermaul_shield_p1_m2.lua` - actual activation, conditional chains and tweak_data in per-mark inventory
**Required edits:**
- Native shout debit in action_weapon_shout.lua:139-157. Maintain projected available native block charges and active/expiry across selected actions. Only actual native block/passive read grants usable charge; no debit on ordinary sweep. For powered shout apply the action cost/ignore_activation_charges, then active depletion/retirement as native class dictates.
- Seed live state in runtime_special_state/build_plan; update copied projected branch at the corresponding native event in Engine.choose. Preserve legal native graph and actual executor. Retire on real generation change, never target change.

**Caller changes:** Use existing planner and special semantics only; do not add a competing trigger.

**Invariants:** Only real native read grants spend permission.; No invented universal threshold or timer.; Keep other classes, defense and native cancel unchanged.

**Completion:** Native shout debit in action_weapon_shout.lua:139-157. Maintain projected available native block charges and active/expiry across selected actions. Only actual native block/passive read grants usable charge; no debit on ordinary sweep. For powered shout apply the action cost/ignore_activation_charges, then active depletion/retirement as native class dictates.

**Preserve:** Arc Maul, Transonic and current native legal branch/executor, defensive arbitration.

**Risk:** Overstating predicted resources, wrong active deactivation/clock, conflating hit and sweep start.

**Later external acceptance:** Exact same mark, native active state, special admission, attack/abort/block/kill/heat/expiry, target replacement, actual spend and terminal; independent later acceptance.

#### M01-HEAT

**Defect:** WeaponSpecialCharging projected state does not follow native across-action transition; powersword_2h_p1_m1, powersword_2h_p1_m2, powersword_p2_m1, powersword_p2_m2

**Existing state:** Existing live slot special state, native counter/expiry, beam branch contacts, active variant, projected action times.

**Production paths:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - native_contact_activations:6-49; runtime_special_state:249-275
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:563-650
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - Engine.choose:815-821,980-982,1054-1064
**Native references:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_charging.lua` - 26-92; fixed_update, activation/deactivation and on_sweep_action_start
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_swords_2h/powersword_2h_p1_m1.lua` - actual activation, conditional chains and tweak_data in per-mark inventory
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_swords_2h/powersword_2h_p1_m2.lua` - actual activation, conditional chains and tweak_data in per-mark inventory
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_swords/powersword_p2_m1.lua` - actual activation, conditional chains and tweak_data in per-mark inventory
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_swords/powersword_p2_m2.lua` - actual activation, conditional chains and tweak_data in per-mark inventory
**Required edits:**
- Use observed inventory overheat_state, charge_level and current charge_template; project overtime only while active and immediate increase at sweep start using actual Overheat rules. Soft lockout keyword differs from hard lockout; do not model as contact debit. Deactivation changes charge_template_name to none. If native rate not resolved, disallow speculative later powered branch, not legal current action.
- Seed live state in runtime_special_state/build_plan; update copied projected branch at the corresponding native event in Engine.choose. Preserve legal native graph and actual executor. Retire on real generation change, never target change.

**Caller changes:** Use existing planner and special semantics only; do not add a competing trigger.

**Invariants:** Only real native read grants spend permission.; No invented universal threshold or timer.; Keep other classes, defense and native cancel unchanged.

**Completion:** Use observed inventory overheat_state, charge_level and current charge_template; project overtime only while active and immediate increase at sweep start using actual Overheat rules. Soft lockout keyword differs from hard lockout; do not model as contact debit. Deactivation changes charge_template_name to none. If native rate not resolved, disallow speculative later powered branch, not legal current action.

**Preserve:** Arc Maul, Transonic and current native legal branch/executor, defensive arbitration.

**Risk:** Overstating predicted resources, wrong active deactivation/clock, conflating hit and sweep start.

**Later external acceptance:** Exact same mark, native active state, special admission, attack/abort/block/kill/heat/expiry, target replacement, actual spend and terminal; independent later acceptance.

#### M01-COOLDOWN

**Defect:** WeaponSpecialCooldownCharges projected state does not follow native across-action transition; powersword_p3_m1

**Existing state:** Existing live slot special state, native counter/expiry, beam branch contacts, active variant, projected action times.

**Production paths:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - native_contact_activations:6-49; runtime_special_state:249-275
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:563-650
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - Engine.choose:815-821,980-982,1054-1064
**Native references:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_cooldown_charges.lua` - 6,35-63; UPDATE_WHEN_UNWIELDED and activation debit
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_swords/powersword_p3_m1.lua` - actual activation, conditional chains and tweak_data in per-mark inventory
**Required edits:**
- Read max/num_special_charges and native tweak active_duration/cooldown; debit exactly num_charges_to_consume_on_activation. Recovery timer is t+cooldown+active_duration and updates while unwielded. Do not grant a projected charge if actual timer unavailable. Retain native keep_special_active_on_sweep_chain_from_windup and activation conditions.
- Seed live state in runtime_special_state/build_plan; update copied projected branch at the corresponding native event in Engine.choose. Preserve legal native graph and actual executor. Retire on real generation change, never target change.

**Caller changes:** Use existing planner and special semantics only; do not add a competing trigger.

**Invariants:** Only real native read grants spend permission.; No invented universal threshold or timer.; Keep other classes, defense and native cancel unchanged.

**Completion:** Read max/num_special_charges and native tweak active_duration/cooldown; debit exactly num_charges_to_consume_on_activation. Recovery timer is t+cooldown+active_duration and updates while unwielded. Do not grant a projected charge if actual timer unavailable. Retain native keep_special_active_on_sweep_chain_from_windup and activation conditions.

**Preserve:** Arc Maul, Transonic and current native legal branch/executor, defensive arbitration.

**Risk:** Overstating predicted resources, wrong active deactivation/clock, conflating hit and sweep start.

**Later external acceptance:** Exact same mark, native active state, special admission, attack/abort/block/kill/heat/expiry, target replacement, actual spend and terminal; independent later acceptance.

#### M01-WAVE

**Defect:** WeaponSpecialKillCountCharges projected state does not follow native across-action transition; forcesword_2h_p1_m1, forcesword_2h_p1_m2

**Existing state:** Existing live slot special state, native counter/expiry, beam branch contacts, active variant, projected action times.

**Production paths:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - native_contact_activations:6-49; runtime_special_state:249-275
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:563-650
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - Engine.choose:815-821,980-982,1054-1064
**Native references:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_kill_count_charges.lua` - 33-57,78-136; kill acquisition, decay
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_swords_2h/forcesword_2h_p1_m1.lua` - actual activation, conditional chains and tweak_data in per-mark inventory
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_swords_2h/forcesword_2h_p1_m2.lua` - actual activation, conditional chains and tweak_data in per-mark inventory
**Required edits:**
- Native activation clears qualifying charges and opens timed wave window per exact mark; wave action/primer and deactivation consume only what the native graph says. Forecast killed-target value without crediting native charge until actual receipt. Do not force activation if native required count/Peril/admission unknown.
- Seed live state in runtime_special_state/build_plan; update copied projected branch at the corresponding native event in Engine.choose. Preserve legal native graph and actual executor. Retire on real generation change, never target change.

**Caller changes:** Use existing planner and special semantics only; do not add a competing trigger.

**Invariants:** Only real native read grants spend permission.; No invented universal threshold or timer.; Keep other classes, defense and native cancel unchanged.

**Completion:** Native activation clears qualifying charges and opens timed wave window per exact mark; wave action/primer and deactivation consume only what the native graph says. Forecast killed-target value without crediting native charge until actual receipt. Do not force activation if native required count/Peril/admission unknown.

**Preserve:** Arc Maul, Transonic and current native legal branch/executor, defensive arbitration.

**Risk:** Overstating predicted resources, wrong active deactivation/clock, conflating hit and sweep start.

**Later external acceptance:** Exact same mark, native active state, special admission, attack/abort/block/kill/heat/expiry, target replacement, actual spend and terminal; independent later acceptance.

#### M01-HAMMER

**Defect:** WeaponSpecialSelfDisorientation projected state does not follow native across-action transition; thunderhammer_2h_p1_m1, thunderhammer_2h_p1_m2

**Existing state:** Existing live slot special state, native counter/expiry, beam branch contacts, active variant, projected action times.

**Production paths:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - native_contact_activations:6-49; runtime_special_state:249-275
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:563-650
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - Engine.choose:815-821,980-982,1054-1064
**Native references:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_self_disorientation.lua` - 42-94; process_hit, finish and conditional abort
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thunder_hammers_2h/thunderhammer_2h_p1_m1.lua` - actual activation, conditional chains and tweak_data in per-mark inventory
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thunder_hammers_2h/thunderhammer_2h_p1_m2.lua` - actual activation, conditional chains and tweak_data in per-mark inventory
**Required edits:**
- Project exact active deactivation on hit/abort and native recovery/disorientation cost; obey only_deactive_on_abort and actual hit classification. Do not price unconditional special hit or cancel ordinary recovery. Where hit outcome unknown keep separate conservative branches.
- Seed live state in runtime_special_state/build_plan; update copied projected branch at the corresponding native event in Engine.choose. Preserve legal native graph and actual executor. Retire on real generation change, never target change.

**Caller changes:** Use existing planner and special semantics only; do not add a competing trigger.

**Invariants:** Only real native read grants spend permission.; No invented universal threshold or timer.; Keep other classes, defense and native cancel unchanged.

**Completion:** Project exact active deactivation on hit/abort and native recovery/disorientation cost; obey only_deactive_on_abort and actual hit classification. Do not price unconditional special hit or cancel ordinary recovery. Where hit outcome unknown keep separate conservative branches.

**Preserve:** Arc Maul, Transonic and current native legal branch/executor, defensive arbitration.

**Risk:** Overstating predicted resources, wrong active deactivation/clock, conflating hit and sweep start.

**Later external acceptance:** Exact same mark, native active state, special admission, attack/abort/block/kill/heat/expiry, target replacement, actual spend and terminal; independent later acceptance.

#### F04-DISCHARGE

**Defect:** Both automatic discharge gates acknowledge any local ActionCrypticDischarge.start or charge decrease while pending; the observed input can belong to a different manual/generation route. In SmartPet final forecast base radius uses charges spent but native always-full keyword can change effect count independently of debit.

**Existing state:** Both gates have pending/last serial, before charge, token reason and time; native start hook currently matches local player only; Core parser separately rejects physical F before actual injection.

**Production paths:**
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetDischargeGate.lua` - new/ack/observe/allow/emitted:5-68
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetMeleePolicy.lua` - _v45_f_final_allowed:256-316; _v47_f_note_emitted:317-325; start hook:326-345
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatCompanionPriority.lua` - request_external_voltaic:65-96
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua` - parse_input140:1506-1556
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_03.lua` - ActionCrypticDischarge.start hook:105-110
**Native references:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_discharge_base.lua` - action_activate:23-39
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_discharge.lua` - action_activate:23-39
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/actions/action_cryptic_discharge.lua` - start:35-135, finish:136+, native actual cost/effect count
**Required edits:**
- Stamp actual emitted edge with current local player, current ability ID/template/pool, handler/component/context and native fixed clock, before balance. Do not ack from unrelated charge decrease or unrelated same-player start. Use exact fresh native action identity and actual cost from the native action; allow resource change to corroborate, not replace ownership.
- On context/owner/manual generation change retire the ticket without suppressing real F or creating automatic retry; retain unresolved observation if native terminal absent. Native action is uninterruptible once started; no artificial cancellation.
- Resolve actual effect charge count from current native talent keyword (always-full bonus) for forecast radius, independent of actual spend and reserve. Do not credit server-only arcs as hits.
- Use current action finish/terminal where observable; separate accepted local start, same-pool debit, actual end and server effect. Preserve defense rescue priority.

**Caller changes:** Core parser and SmartPet fallback emit through their existing mutually exclusive owners; update both callers of gate:emitted/ack/observe consistently and existing hook callbacks.

**Invariants:** No second SmartAbilities owner.; No manual start attributed to pending auto.; No timer-only resend.; Reserve is paid cost, not predicted effect charge count.

**Completion:** Both native IDs settle only their own injected generation; talent forecast corresponds to native effect count; real player F remains unchanged.

**Preserve:** Existing reserve, Hound/Trapper and daemonhost safety, manual priorities and forecast-only logs.

**Risk:** False ack, missed short native transition, stale target token, conflating manual versus auto.

**Later external acceptance:** Both IDs, base/emitter charge variants, always-full keyword on/off, same frame manual F, wrong generation, actual payment and terminal, no server hit fabrication.

#### F04-DOCTRINE

**Defect:** Request acceptance sets _auto_doctrine_pending_owned_until before emission. Any active stance within that wall-clock window is treated as auto-owned. Core also writes true even if physical F already present. A rejected request followed by physical F can therefore be auto-stopped.

**Existing state:** _auto_doctrine_owned, pending_owned_until, owned_since, _auto_f_request, Core _doctrine_request and _doctrine_stop_request; native active buff/stance.

**Production paths:**
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetDoctrineAndCommands.lua` - _auto_doctrine_request_stop:305-337; _auto_doctrine_tick:456-612
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetViewAndTagging.lua` - fallback combat_ability_pressed:88-112
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatCompanionPriority.lua` - request_external_doctrine:98-124; stop:126-144
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua` - parse_input140:1557-1582
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetConfigAndContext.lua` - reset fields:477,626-638
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetLifecycle.lua` - cleanup:377,517
**Native references:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_precision_stance.lua` - action_stance_change:22-37
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/actions/action_cryptic_precision_stance_toggle.lua` - start, native toggle and cancellation
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/cryptic_abilities.lua` - precision stance definition and native resource drain/regen
**Required edits:**
- Request is not ownership. Arm pending exact receipt only after an actually synthetic nonphysical F write in current parser/fallback. Read fresh current native action generation, slot/pool and exact stance toggle; buff activation must belong to it.
- Core doctrine start/stop branches must observe physical F and not label it synthetic. Clear pending on manual takeover, rejected/expired request, context/equipment/ability replacement, disabled/unload. Keep current active manual stance strictly unowned.
- Require native current owned active generation before automated stop, and observe actual stop/terminal/active buff disappearance. Do not manufacture release or stop when ownership lost. Use existing smartdefense gates and fallback path.

**Caller changes:** Notify SmartPet from existing Core actual emission branch; fallback sets same ticket only after _read_real_input false. Existing requests still flow through Core when active.

**Invariants:** Auto ownership derives from native correlated emitted edge, not request time.; Manual F is never auto-stopped.; Actual native resource drain/regen and manual toggle remain authoritative.

**Completion:** No pending time-window-only adoption, exactly one owned native stance may be stopped by current owner; stale pending and stop cleared.

**Preserve:** Current ranged-only start, ammo and threat safety, minimum value hold, actual active buff and reload tail.

**Risk:** Stale owned buff, repeated stop, misclassification of native manually initiated stance, generation change.

**Later external acceptance:** Manual F same frame/rejected request, active manual stance, genuine synthetic start, buff disappearance/exhaustion, manual stop, disable/world replacement and current native resource.

#### F04-WHISTLE

**Defect:** Adamant whistle _detonate_body creates stage press after dwell; input hook clears stage on time-based HOLD release with no exact native aim/release, matching pool debit or terminal. A notification of request can be mistaken for accepted effect; subsequent time-only request does not prove prior settlement.

**Existing state:** _det_stage, _det_hold_until, _det_last_t, _det_close_unit, target dwell and native charges; current synthetic hook.

**Production paths:**
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetOrdersAndDetonation.lua` - _detonate_body:686-785
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetViewAndTagging.lua` - grenade_ability_pressed/hold det_stage:344-369
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetConfigAndContext.lua` - existing det state and reset
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetLifecycle.lua` - existing det cleanup
**Native references:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/adamant_whistle.lua` - action_aim:38-51; action_order_companion:52-60
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/actions/action_order_companion.lua` - native trigger_time and actual companion command; server effect
**Required edits:**
- Retain admitted current dog/target/context and exact grenade_ability identity/charges at press. Actual native aim action generation and legal chain must precede owned release; current physical G remains authoritative.
- Do not clear ownership at false HOLD alone. Separate press, native aim, one release, waiting native order, matching same pool debit/terminal, cancelled/unconfirmed. Never retransmit due to elapsed time only when native state unresolved.
- Abort on context/companion/ability/manual/defense replacement without converting stale owned HOLD into unintended order; use native cancel/retirement path already available and current writer. Notification must distinguish request/acceptance; native server effect remains unverified.

**Caller changes:** Existing SmartPet input hook and _detonate_body, no SmartAbilities owner.

**Invariants:** No fabricated companion hit or detonation.; Reserve retained.; Actual native G edge and pool settlement belong to same cast.

**Completion:** Whistle terminal is source-correlated and cancellation cannot produce extra release; routine cooldown not a completion receipt.

**Preserve:** Current rescue/boss opt-in, reserve, native target dwell, daemonhost veto and manual input.

**Risk:** Cancel becoming unintended release; stale companion target; duplicate spend.

**Later external acceptance:** Wrong context/dog/ability, manual G, rejected aim, native legal release, exact pool debit, native order terminal, actual server effect independently.

#### F04-BASE-SKULL

**Defect:** Base skull _auto_base_skill_tick stages press; SmartPetViewAndTagging marks DELIVERED then clears stage immediately, so no current native activation/payment/terminal ticket exists for the one-frame order. Delivery is not native completion.

**Existing state:** _base_skill_auto_stage, started_t, last_target, existing skill trace and preempt gate.

**Production paths:**
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetMedicaeTransactions.lua` - _auto_base_skill_tick:170-259; _base_skill_auto_cancel:140+
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetViewAndTagging.lua` - base press:113-132
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetOrderReliability.lua` - existing cancel/retire:128-184,268
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetLifecycle.lua` - base cleanup:345,485
**Native references:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_servo_skull_order_base.lua` - action_companion_start_ability:27-39
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/actions/action_companion_start_ability.lua` - native action start/finish
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/companion/companion_servo_skull_ability.lua` - start_order_ability_base:17-36
**Required edits:**
- Preserve one emitted G edge after manual false input and native readiness; replace delivery-only terminal with separate pending native receipt bound to exact unit/ability/template/pool/generation.
- Correlate actual companion start action and matching consumed charge/buff onset; observe terminal or cancellation. Keep native effect separate. Retire pending at manual/context/companion loss and prevent duplicate automatic request on unconfirmed edge. Use native cooldown pause/ready as authoritative.

**Caller changes:** Existing base skill and SmartDefense skill preempt/commit bridge. No new writer.

**Invariants:** No synthetic retry on timer alone.; No competing owner.; Manual G untouched.

**Completion:** Base skull delivery, actual cast, cost and effect are separately recorded, exact terminal/cancel retained.

**Preserve:** Stable worthy target, native ready, SmartDefense gate and reserve.

**Risk:** Mistaking initial delivery for effect, suppressing manual G, duplicating charge.

**Later external acceptance:** Base ability exact start/payment, buff, companion replacement, manual/defense cancel, no native acceptance.

#### S02-CATALOG-IMPORT

**Defect:** Games Lantern async catalog producer keeps identity/jobs, catalogs and completion callback in nested closures; cancellation only nulls host generation. discover_weapon_catalog already accepts admit, but import omits it, so cancelled old generation can launch mastery/sticker reads and retain old request payload until chain settles.

**Existing state:** games_lantern_catalog_generation, request.generation, identity.jobs, local catalogs, index, complete, settled; backend read chain; existing memory guard.

**Production paths:**
- `install/mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_auto_crafter.lua` - games_lantern_fetch_catalogs:979-1039; cancel_catalogs:1041-1047; shutdown:1665-1710; existing memory module:654+
- `install/mods/BetterInventory/scripts/mods/BetterInventory/auto_crafter/darktide/backend.lua` - discover_weapon_catalog:2467-2548; _catalog_read53:1537-1572
- `install/mods/BetterInventory/scripts/mods/BetterInventory/auto_crafter/core/controller.lua` - cancel_catalog:1532-1546; _schedule_catalog:1623-1633
- `install/mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_memory_budget57.lua` - sample/admit:1-47; catalog lease:48-61
**Native references:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/foundation/utilities/promise.lua` - native Promise ownership and completion; never cancel shared reads blindly
**Required edits:**
- Move request-owned mutable payload into the existing request table; nested callbacks capture only request and scalar job identity, not old job list or callback independently. Check exact active request object, not just recycled serial.
- Pass the existing discover_weapon_catalog(offer,on_stage,admit) admission callback from games_lantern_fetch_catalogs; enforce active exact generation and existing optional memory admission at every native read stage, including initial and final summarization. Do not launch raw next stage after cancel.
- On finish, cancel, replacement and shutdown invalidate request first, detach jobs/catalogs/complete (retain result only while invoking current completion); old callbacks observe invalid request and return without starting further reads. Pending native shared reads may settle without mutating active state.
- Handle optional_read_deferred57 with existing import failure/defer route; no automatic retry storm, forced collection or heap limit change.

**Caller changes:** Use existing import controller fetch_catalogs/cancel_catalogs callbacks, current backend admit parameter, existing Memory57 guard and existing shutdown; no competing scheduler.

**Invariants:** Cancelled generation cannot issue next optional backend call.; Old callbacks cannot invoke new completion or mutate new catalogs.; No cancellation of shared native promise without ownership.

**Completion:** Only one current import generation owns its payload; cancellation/replacement/disable promptly detaches references and prevents additional optional catalog reads.

**Preserve:** Existing UI catalog controller already uses per-stage admit; preserve native mutations, economy fences, current import callback and bounds.

**Risk:** Promise rejection propagation, old request retaining backend through outstanding native request, cancelling shared work, changed import UX.

**Later external acceptance:** Cancel at each stage, replace/recreate same serial, disable/unload, memory gate pause, one pending native read allowed to settle, no later stale request; measure equivalent workload long session.

#### S02-MATERIAL-CACHE

**Defect:** Bounded _bi_material_targets47 stores exact service/account identities and compact target rows across disable; runtime shutdown clears view/item caches but no explicit reset of this root. Even bounded retention of service graph after disable is unnecessary; no evidence it causes historical 1 GiB exhaustion.

**Existing state:** mod._bi_material_targets47 with schema/account/service identity, serial57, targets/shared57; bounds 4096+1024, TTL; static _bi_material_profiles46.

**Production paths:**
- `install/mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_h40_crafting117.lua` - material cache:175-220; prepare_material_targets47:247-349+; current serial check:259
- `install/mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_runtime.lua` - release_transient_item_caches:103-113; shutdown:1497-1542
- `install/mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_account_mutation_guard.lua` - invalidate_economic53:185-209
**Native references:**
**Required edits:**
- After existing lane/controller cancellation at disable/unload, invalidate old material cache serial and detach mod._bi_material_targets47. Existing async current()/account/cache identity fence then rejects old completions. Preserve account mutation settlement and do not clear active mutation state.
- Keep static Profiles.by_class root only if it does not retain account/native service; no need to clear immutable native-independent profile definitions. Do not change cap/TTL without evidence.

**Caller changes:** Use current runtime.shutdown and existing cache serial guard; no global GC.

**Invariants:** Old cache cannot become current after disable.; Do not alter native/backend mutation state.

**Completion:** No material-target cache/service root remains owned by disabled module; new active identity reconstructs only through existing read path.

**Preserve:** Bounded account/manager identity, native economy and catalog invalidation.

**Risk:** Invalidating before existing mutation bookkeeping, over-clearing static profiles.

**Later external acceptance:** Disable during pending material read, re-enable/new account, no old cache publication; later long-session memory measurements.


## J. Explicit remaining source-investigation omissions (not external blockers)

The audit does not claim full closure. The following exact remaining source paths are uninspected or only partially followed because the source investigation was not completed in this pass. They are not new proven production defects. Do not turn them into a broad Codex implementation assignment or silently mark them complete. Confirmed edits in section I are independently actionable.

- **chainsword_2h_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/chain_swords_2h/chainsword_2h_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **chainsword_2h_p1_m2** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/chain_swords_2h/chainsword_2h_p1_m2.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **chainsword_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/chain_swords/chainsword_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **chainsword_p1_m2** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/chain_swords/chainsword_p1_m2.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **chainaxe_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/chain_axes/chainaxe_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **chainaxe_p1_m2** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/chain_axes/chainaxe_p1_m2.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combataxe_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_axes/combataxe_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combataxe_p1_m2** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_axes/combataxe_p1_m2.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combataxe_p1_m3** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_axes/combataxe_p1_m3.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combataxe_p2_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_axes/combataxe_p2_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combataxe_p2_m2** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_axes/combataxe_p2_m2.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combataxe_p2_m3** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_axes/combataxe_p2_m3.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combataxe_p3_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_axes/combataxe_p3_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combataxe_p3_m2** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_axes/combataxe_p3_m2.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combataxe_p3_m3** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_axes/combataxe_p3_m3.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **crowbar_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/crowbars/crowbar_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **ogryn_combatblade_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/ogryn_combatblade_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **ogryn_combatblade_p1_m2** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/ogryn_combatblade_p1_m2.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **ogryn_combatblade_p1_m3** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/ogryn_combatblade_p1_m3.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combatknife_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_knives/combatknife_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combatknife_p1_m2** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_knives/combatknife_p1_m2.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combatsword_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combatsword_p1_m2** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p1_m2.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combatsword_p1_m3** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p1_m3.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combatsword_p2_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p2_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combatsword_p2_m2** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p2_m2.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combatsword_p2_m3** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p2_m3.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combatsword_p3_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p3_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combatsword_p3_m2** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p3_m2.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **combatsword_p3_m3** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p3_m3.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **forcesword_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_swords/forcesword_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **forcesword_p1_m2** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_swords/forcesword_p1_m2.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **forcesword_p1_m3** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_swords/forcesword_p1_m3.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **ogryn_club_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_clubs/ogryn_club_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **ogryn_club_p1_m2** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_clubs/ogryn_club_p1_m2.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **ogryn_club_p1_m3** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_clubs/ogryn_club_p1_m3.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **ogryn_club_p2_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_clubs/ogryn_club_p2_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **ogryn_club_p2_m2** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_clubs/ogryn_club_p2_m2.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **ogryn_club_p2_m3** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_clubs/ogryn_club_p2_m3.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **ogryn_powermaul_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_power_mauls/ogryn_powermaul_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **ogryn_powermaul_slabshield_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_powermaul_slabshield/ogryn_powermaul_slabshield_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **ogryn_powermaul_slabshield_p1_m2** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_powermaul_slabshield/ogryn_powermaul_slabshield_p1_m2.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **ogryn_hammer_2h_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_hammers_2h/ogryn_hammer_2h_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **ogryn_pickaxe_2h_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_pickaxes_2h/ogryn_pickaxe_2h_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **ogryn_pickaxe_2h_p1_m2** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_pickaxes_2h/ogryn_pickaxe_2h_p1_m2.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **ogryn_pickaxe_2h_p1_m3** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_pickaxes_2h/ogryn_pickaxe_2h_p1_m3.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **powermaul_2h_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls_2h/powermaul_2h_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **powermaul_2h_p1_m2** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls_2h/powermaul_2h_p1_m2.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **powermaul_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **powermaul_p1_m2** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p1_m2.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **powermaul_p2_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p2_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **powermaul_p3_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): Not a fresh exhaustive proof of all dynamic conditional chains.
- **powersword_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_swords/powersword_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **powersword_p1_m2** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_swords/powersword_p1_m2.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **saw_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/saws/saw_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **transonic_knife_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/transonic_knife/transonic_knife_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **transonic_sword_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/transonic_sword/transonic_sword_p1_m1.lua; exact conditional callbacks, inherited/rewritten input and chain tables and generated BaseTemplateSettings routes were not exhaustively individually adjudicated. Retained shared native planner support is not a mark-level completion proof. Relevant generated/clone sites are enumerated in closure_generated_semantics_map; source map is not their semantic adjudication.
- **transonic_sword_transonic_knife_p1_m1** (MELEE; SOURCE_INVESTIGATION_INCOMPLETE): Not a fresh exhaustive proof of all dynamic conditional chains.
- **cryptic_force_field** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/cryptic_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_force_field.lua; exact native cryptic field action application and all alternate field buff/termination callbacks not fully mapped to ordinary_native_started24 and generic observe:2246-2259. Do not assert field settlement missing or complete.
- **arc_grenade** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/cryptic_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/arc_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.
- **adamant_grenade** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/adamant_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/adamant_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.
- **adamant_grenade_improved** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/adamant_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/adamant_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.
- **adamant_shock_mine** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/adamant_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/shock_mine.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/mine_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.
- **veteran_combat_ability_stance** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/veteran_combat_ability.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.
- **veteran_combat_ability_stance_improved** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/veteran_combat_ability.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.
- **veteran_combat_ability_stealth** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/veteran_stealth_combat_ability.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.
- **zealot_invisibility** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/zealot_invisibility.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.
- **zealot_invisibility_improved** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/zealot_invisibility.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.
- **psyker_overcharge_stance** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/psyker_overcharge_stance.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.
- **psyker_force_field** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_abilities/psyker_force_field.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/force_field_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.
- **psyker_force_field_improved** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_abilities/psyker_force_field.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/force_field_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.
- **psyker_force_field_dome** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_abilities/psyker_force_field_dome.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/force_field_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.
- **ogryn_ranged_stance** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/ogryn_gunlugger_stance.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.
- **broker_ability_focus** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/broker_focus.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.
- **broker_ability_focus_improved** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/broker_focus.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.
- **broker_ability_punk_rage** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/broker_punk_rage.lua; inherited variant effect duration, conditional talent-dependent buff callbacks and actual remaining-effect/weapon opportunity path not individually closed against Policy:319-409,1038-1098,1231-1356,1402-1509.
- **veteran_frag_grenade** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/frag_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.
- **veteran_smoke_grenade** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/smoke_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.
- **veteran_krak_grenade** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/krak_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_handleless_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.
- **zealot_shock_grenade** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/shock_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_handleless_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.
- **zealot_fire_grenade** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/fire_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.
- **ogryn_grenade_box** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_box.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.
- **ogryn_grenade_box_cluster** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_box_cluster.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.
- **ogryn_grenade_frag** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_frag.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.
- **ogryn_grenade_friend_rock** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_friend_rock.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.
- **broker_tox_grenade** (FG_HISTORICAL; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/tox_grenade.lua; native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua (generated base actions; not executed); every inherited talent-specific effect callback, alternative resource configuration and matching production scoring branch was not individually closed. Settlement-specific disposition only; see separate source omission ledger.
- **cryptic_servo_skull_order** (FG_DELEGATED; SOURCE_INVESTIGATION_INCOMPLETE): native_source/Darktide-Source-Code-1.13.4/scripts/utilities/companion/companion_servo_skull_ability.lua exact mode-specific shooting/hacking/medicae/flamethrower terminal callbacks and each talent-dependent alternate branch; install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetPhysicalInput.lua, SmartPetViewAndTagging.lua, SmartPetPurgatorTransactions.lua all phase-specific terminal/recovery observers not exhaustively matched to these native callbacks.

Additional non-inventory omissions:
- Full native generated melee action construction, including crowbar _generate_action_overrides, clones/inherited action input hierarchies and conditional chains of the remaining marks. The literal site map is not a semantic proof. The actual live graph remains authoritative.
- Broader native achievements/stat emitters across all original class families: `scripts/managers/achievements/achievement_definitions.lua`, `scripts/managers/stats/stat_definitions.lua`, `PenanceAdvisor/modules/applicability.lua:1187-1395`, `smart_build_optimizer.lua:689-780`, `smart_auto_penance.lua:200-303,409-503`, actual owner callbacks; not exhaustively mapped to each unfinished objective. Preserve already verified native requirements and do not fabricate progress.
- Exact 110 native field absence decisions are not all closed. Per-position fixture/proof plans are complete as accounting, not implementation or proof. No genuine backend mapping invented.
- Current-only real LuaJIT 2.1 compiled headroom, server damage/retarget/effect, measured budget and heap owner, backend Needle/Laspistol mapping, mission order and crash binary attribution are distinct external evidence limitations. Source-only no-op findings do not establish live PASS.

## K. Workflow and preservation

After EVERY completed coherent production change update validation/CURRENT_SCOPE_143.json and validation/WORK_STATE.md, commit, immediately push to smartfamily-143-b18, then begin the next change. Record rule in AGENTS.md. Keep validation infrastructure separate. No validation before/after commits or pushes. Keep 71 melee, 65 ranged, 56 historical full-route F/G + six delegated + inactive placeholder, 1846/1560 matrices, 2286 historical fire observations, 19 historical acceptance gate definitions, 81 SMM cases and 40 replays, 170 direct/20 equal-work/12 profiles/7 determinism variants. Historical comparison gates NOT_EVALUATED_NO_BASELINE. Preserve complete original private install, dependencies, native source, independent current-only acceptance infrastructure, Simple Assets DLL and load order, Information Overload, Mortis/history/gallery/backup, SmartRecoil no-change, settings/localization and ASCII. Final authorized private packaging exception only, no release approval. No B19, no scope expansion.
