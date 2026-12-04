# SMART FAMILY 1.4.3 B18 - 0412-02 DEEP STATIC IMPLEMENTATION AUDIT
**Second-pass independent engineering handoff.** Repository `S1NNR916/SmartTide`, branch `smartfamily-143-b18`, build `R9_SMM_143_FIX_B18`. This report supersedes the first audit only where more precise evidence or corrected conclusions are provided. Its companion CSV contains one record per historical weapon/ability position; the JSON is the authoritative dependency-ordered change queue. Line numbers refer to the supplied checkpoint, not a newer branch.

`MODE=DEEP_STATIC_IMPLEMENTATION_AUDIT | PRODUCTION_MODIFICATION_AUTHORIZED=NO | EXECUTABLE_VALIDATION_AUTHORIZED=NO | HISTORICAL_BASELINE_REQUIRED=NO | GITHUB_ACCESS_REQUIRED=NO | RELEASE_APPROVED=NO`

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
| Change units | 21 | Confirmed gaps, conditional review units, separate validation/packaging; not 21 mandatory production edits |

CSV columns are intentionally verbose: literal branches/edges and their line positions, condition source, resource/effect symbols, native references, current production path, source-specific omission or review boundary, acceptance fields and exact fixture IDs. A native declaration is not proof of actual availability; an unresolved or candidate family is not a confirmed defect. The CSV is UTF-8 with BOM for practical opening and quoted multiline-safe records. For generated templates the base generator is cited and overrides retained; quick knife/flash have injected native actions rather than a standalone weapon template. `native_literal_edges` lists literal source edges only, not a runtime legality proof.

## 2. Independent reconciliation of C01-C03 through A01-A05
| Finding | Second-pass classification | Verified correction / extension |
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
Independent disposition totals: 31 PARTIAL_IMPLEMENTATION; 14 IMPLEMENTED_AWAITING_VALIDATION; 2 EXTERNALLY_BLOCKED; 1 REVIEWED_NO_CHANGE; 1 INSUFFICIENT_SOURCE_EVIDENCE; 1 ACCEPTANCE_INFRASTRUCTURE_INCOMPLETE. The same top-level totals as the first audit are retained because new source evidence changes the concrete work and evidence boundaries, not the broad requirement status. This is not a transfer of validation PASS. Every current acceptance remains unexecuted.

### 01. Complete native melee profiles - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartMeleeWeaponCatalog.lua and the pinned weapons registry`.
- Actual production entry and ownership chain: Catalog legal_root_probe_next22 -> TargetGeometry -> PlanLifecycle -> CombatPlanner -> DecisionEngine -> native execution.
- Verified native contract or evidence boundary: Pinned 71 mark templates, direct native action graphs, native special classes in CSV.
- Remaining production: Class-specific projection gaps, not missing mark catalog; exact shield/kill/charging/abort/debit transitions.
- Acceptance infrastructure/evidence: 1846 exact positions including 38 native absence dispositions; all native branch and class-specific comparisons. No current executable receipt.
- External limitation: Actual current native action/slot/conditions and effect.
- Implementation unit: M01-POWER; A05-MATRIX. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 02. Complete melee combo quality - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartMeleeChainSearch.lua and SmartMeleeCombatPlanner.lua:build_plan`.
- Actual production entry and ownership chain: ChainSearch and bounded build_plan -> Engine.choose -> existing charge and owned parser.
- Verified native contract or evidence boundary: Native allowed_chain_actions and sweep overlap; class resources, native projectile Shivs.
- Remaining production: Missing class-specific transitions and nonlethal Shivs comparison; optional shared work.
- Acceptance infrastructure/evidence: 71 individual route comparisons, replay native L/H, special and exact continuation. No current executable receipt.
- External limitation: Actual sweep/contact and action receipt.
- Implementation unit: M01-POWER; M02-SHIVS; S03-BUDGET. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 03. Complete native ranged profiles - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartFireCycle.lua and NON_SECONDARY_SLOT_PROOF_143.json`.
- Actual production entry and ownership chain: SmartFireCycle.effective_action/resources -> SmartWeaponProfiles -> TargetSelection -> ResponsiveTrigger/ledger.
- Verified native contract or evidence boundary: 65 registered historical positions; ActionShoot*; actual config/pool; 63 direct ranged player items, Missile Blitz and unresolved Needle M3; UI alias separate.
- Remaining production: Needle chemical active/alternate comparison, Gauntlet/contact value and exact selected multi-config resource; no invented backend mappings.
- Acceptance infrastructure/evidence: 1560 exact fields; 1210 mapped, 240 proof-tagged, 110 unmapped; 2286 distinct fire observations. No current executable receipt.
- External limitation: Needle M3 and Laspistol P1 M2 backend evidence; exact native config.
- Implementation unit: R01-CHEM; R01-CONTACT; A02-FIRE; A05-MATRIX. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 04. Smart weapon-aware target priorities - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartWeaponProfiles.lua and SmartAimingTargetEvaluation.lua`.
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

### 08. Ranged special quality - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartAimingRuntimeAndLifecycle.lua:special_value137 and SmartDefenseCombatDecisions.lua:_ranged_special_timing25`.
- Actual production entry and ownership chain: special_value137 -> current shell profile; Defense._ranged_special_timing25 -> Core ranged-special writer.
- Verified native contract or evidence boundary: Native shell loader vs chemical/selected config/contact/toggle; actual dispatch/effect.
- Remaining production: Non-shell exact offensive comparison and chem/single-select route; pure utility/defense not blanket gaps.
- Acceptance infrastructure/evidence: Actual special vs ordinary comparison and exact field marker. No current executable receipt.
- External limitation: Actual effect, backend mappings as 3.
- Implementation unit: R01-CHEM; R01-CONTACT; C01-HOLD; A05-MATRIX. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 09. Melee special quality - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartMeleeSpecialSemantics.lua and SmartMeleeCombatPlanner.lua:build_plan`.
- Actual production entry and ownership chain: SpecialSemantics -> build_plan -> Engine.choose -> exact native execution.
- Verified native contract or evidence boundary: Special classes and current legal native action/contact/effect.
- Remaining production: Exact powered transitions and Shivs comparison missing; preserve present activation/toggle.
- Acceptance infrastructure/evidence: Class and per-mark native route cases. No current executable receipt.
- External limitation: Actual activation/debit/contact.
- Implementation unit: M01-POWER; M02-SHIVS. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 10. Persistent special and stance state - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartMeleeSpecialSemantics.lua:native_contact_activations and SmartMeleeDecisionEngine.lua:choose`.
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

### 12. Arc Maul and other powered families - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartMeleeSpecialSemantics.lua:native_contact_activations and SmartMeleeDecisionEngine.lua:choose`.
- Actual production entry and ownership chain: native_contact_activations -> build_plan -> Engine.choose, native resource gate.
- Verified native contract or evidence boundary: Arc sweep/shout cost; shield block/passive; Force 2h kill/activation; four Power charging; cooldown and disorientation.
- Remaining production: Arc present; missing exact class transition and resource/event distinctions. Native explicit explosive count three, not five.
- Acceptance infrastructure/evidence: All relevant individual marks/class evidence. No current executable receipt.
- External limitation: Actual charge and native action terminal.
- Implementation unit: M01-POWER. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 13. Dual Shivs - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartMeleeDualShivsThrow.lua:yield_to_melee and SmartDamageEvidence44.lua:install_hooks`.
- Actual production entry and ownership chain: DualShivsThrow.yield_to_melee -> reachable_melee_finish -> existing native throw.
- Verified native contract or evidence boundary: Both native kill-charge projectile templates; native ActionShootProjectile, local/RPC damage identity.
- Remaining production: Compare supported nonlethal/continuation with throw opportunity; no fabricated unmatched RPC hit.
- Acceptance infrastructure/evidence: Both marks, native charge/target/cost/LOS and exact receipt. No current executable receipt.
- External limitation: Unmatched client damage remains insufficient.
- Implementation unit: M02-SHIVS. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 14. All F/G activation policies - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartAbilitiesPolicy.lua registry and SmartAbilitiesActionCoordinator.lua`.
- Actual production entry and ownership chain: Policy registry/candidate -> Coordinator native snapshot -> Policy.step -> InputRuntime -> native effect/return.
- Verified native contract or evidence boundary: 56 exact identities +6 delegated+inactive; per-family action template/item and own pool.
- Remaining production: Actual weak channel/missile/generic settlement and family-specific value; no duplicate implementation for equivalent variants.
- Acceptance infrastructure/evidence: 54 missing exact full-route fixture registrations; six delegated extra, inactive proof. No current executable receipt.
- External limitation: Actual native effect/terminal/talent, not cast name.
- Implementation unit: F03-SETTLE; F01-ECONOMY; A03-FG. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 15. Excessively restrictive F/G conditions - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartAbilitiesPolicy.lua:assail_live_target and native item admission`.
- Actual production entry and ownership chain: Policy.assail_live_target and existing candidate admission -> native dispatch.
- Verified native contract or evidence boundary: Native true_flight ordering/eligibility and current projectile modes.
- Remaining production: Blocked-nearest secondary LOS omission and reserve overpricing; no general weakening of admission.
- Acceptance infrastructure/evidence: Blocked-nearest and visible candidate, safe failed geometry, exact native release. No current executable receipt.
- External limitation: Actual retarget server-only, compare separate forecast.
- Implementation unit: F02-ASSAIL; F01-ECONOMY. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 16. Proactive regenerating-F economy - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartAbilitiesResource.lua:observe/priority_bonus and SmartAbilitiesActionCoordinator.lua:syringe_offense18`.
- Actual production entry and ownership chain: Resource.observe/priority_bonus -> Policy stance windows -> Coordinator native pool/effect.
- Verified native contract or evidence boundary: Native per-identity regen, paused cooldown, eligible active buff and talent modifier.
- Remaining production: Complete source-proven family effect-window opportunities; no source proof of universal too-low F frequency.
- Acceptance infrastructure/evidence: Quiet travel, cap pressure, paused regen, actual buff duration and eligible weapon. No current executable receipt.
- External limitation: Native live buff/regen timing.
- Implementation unit: F01-ECONOMY. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 17. Conservative G economy - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartPsykerPlanner.lua:assail, SmartAbilitiesPolicy.lua:assail_renewable_last and SmartAbilitiesResource.lua:renewable_throw_payment`.
- Actual production entry and ownership chain: Resource.renewable_throw_payment; Policy last-shard; Planner.assail -> followup.
- Verified native contract or evidence boundary: Actual finite/replenishing pool, native cost and talent, Peril and reserve.
- Remaining production: Assail cap propagation fix; preserve Friend Rock and genuine reserve policy.
- Acceptance infrastructure/evidence: Native same-pool debit, cap/regen paused, scarce last G, one reserve. No current executable receipt.
- External limitation: Live actual charge and talent.
- Implementation unit: F02-ASSAIL; F01-ECONOMY. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 18. Ability-effect synergy - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartPsykerPlanner.lua:assail, SmartMeleePlanLifecycle.lua:reachable_melee_finish, SmartAbilitiesPolicy.lua:wall_opportunity`.
- Actual production entry and ownership chain: Policy wall_opportunity, existing melee/ranged alternative, native PsykerPlanner -> Coordinator.
- Verified native contract or evidence boundary: Native wall plane/dome, eligible weapon/buff and true-flight effects.
- Remaining production: Assail bounded visible second target, exact supported buff/effect value; no fake server hit.
- Acceptance infrastructure/evidence: Weapon vs ability and wall/dome comparisons, effect observed separately. No current executable receipt.
- External limitation: Actual effect and damage/retarget.
- Implementation unit: F02-ASSAIL; F01-ECONOMY. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 19. Grenade release reliability - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartAbilitiesActionCoordinator.lua:grenade_aim_owned18, grenade_cancel25 and Assail geometry`.
- Actual production entry and ownership chain: Coordinator grenade_aim_owned18, grenade_cancel25 -> Policy.step -> InputRuntime.
- Verified native contract or evidence boundary: Native grenade generator anchor/aim/release, ActionSpawnProjectile and actual use cost.
- Remaining production: Existing throw paths strong; eliminate weaker success branches only where demonstrated; exact item channel and release contracts.
- Acceptance infrastructure/evidence: 56 routes, native throw anchor/release/cancel/return and matching pool. No current executable receipt.
- External limitation: Actual dispatch vs effect.
- Implementation unit: F03-SETTLE; A03-FG. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 20. F/G transaction settlement - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartAbilitiesInputRuntime.lua:bind and SmartAbilitiesActionCoordinator.lua:resource_spent18/deployment_observed18`.
- Actual production entry and ownership chain: Coordinator capture_native24/resource_spent18/deployment/throw -> Policy.done/settle_native_activation18 -> InputRuntime.
- Verified native contract or evidence boundary: Native ActionHandler action identity and dispatch/placement/Peril/channel terminal.
- Remaining production: Generic nonordinary name+delay, channel and missile settlement weaker; preserve dedicated native witnesses.
- Acceptance infrastructure/evidence: Wrong context/pool/phase, partial channel, actual terminal/effect/cancel. No current executable receipt.
- External limitation: Native effect and terminal separate.
- Implementation unit: F03-SETTLE; A03-FG. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 21. SmartDefense - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartDefenseCombatDecisions.lua:_sd_dodge_acknowledged18, SmartDefenseBursterWindow27.lua:_sd_burster_tick27 and SmartCombatInputArbitration.lua:_sms_defense_native_started146`.
- Actual production entry and ownership chain: Core exact guard writer -> Defense native dodge/guard/Burster -> ranged special writer.
- Verified native contract or evidence boundary: Native action handler/guard, dodging state, false-HOLD native bash.
- Remaining production: Hard physical interruption drops committed hold; preserve protection and same-frame actual receipt checks.
- Acceptance infrastructure/evidence: Guard/dodge/Burster/native terminal; same-frame physical vs synthetic. No current executable receipt.
- External limitation: Attribution time-window overlap requires runtime witness.
- Implementation unit: C01-HOLD. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 22. Attack over Defense - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartDefenseCombatDecisions.lua:_melee49_finish and SmartCombatInputAndLifecycle_02.lua:_ranged_push_input_due25/_cancel_ranged_push25`.
- Actual production entry and ownership chain: Defense._melee49_finish -> Core threat guard/reservation -> special cancel.
- Verified native contract or evidence boundary: ActionSweep final overlap + fixed step, native blockability and guard physical sample.
- Remaining production: Hard takeover false HOLD; no weakening of final overlap or simultaneous threats.
- Acceptance infrastructure/evidence: Final overlap, distinct clear scans, missing geometry and lawful recovery. No current executable receipt.
- External limitation: Native timing and actual threat contact.
- Implementation unit: C01-HOLD. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 23. Useful offensive availability - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartMeleeChargeAndExecutionState.lua, SmartStaffController.lua and SmartDefenseCombatDecisions.lua:_sd_settle_dodge_cooldown141`.
- Actual production entry and ownership chain: Melee charge/execution, StaffController, Defense dodge cooldown -> current Core writer.
- Verified native contract or evidence boundary: Native failed admission vs actual dodging, exact charge and special hold.
- Remaining production: Preserve available offense after lawful protection; C01 cancellation gap; Staff conditional only.
- Acceptance infrastructure/evidence: Unconfirmed dodge rollback, charge recovery, native return. No current executable receipt.
- External limitation: Native action/camera/hold evidence.
- Implementation unit: C01-HOLD; R02-STAFF (review). Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 24. Melee and ranged input arbitration - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartAimingTriggerAndLedger.lua:_manual_weapon_switch85/_legacy_release_owned18 and SmartCombatInputAndLifecycle_02.lua:_cancel_ranged_push25`.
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

### 27. Equipment and camera ownership - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartAimingWeaponSwitch.lua:observe/active and SmartCombatInputAndLifecycle_02.lua:_ranged_push_input_due25`.
- Actual production entry and ownership chain: WeaponSwitch.observe/active -> TriggerAndLedger -> RuntimeAndLifecycle/_hook_camera -> Core writer; Coordinator return.
- Verified native contract or evidence boundary: Actual native wield/unwield, current handler/extension/world/slot and physical handoff.
- Remaining production: Hard override cancel hold and stale targeting/camera native context.
- Acceptance infrastructure/evidence: Native camera/current owner, actual equipment/ability return, spectator/world/reconnect. No current executable receipt.
- External limitation: Current native camera and context.
- Implementation unit: C01-HOLD; C02-CONTEXT. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 28. Smart Penances talent-tree quality - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `PenanceAdvisor modules/applicability.lua:cryptic_mission_routes/shield_damage_talents and modules/smart_build_optimizer.lua:search_tree`.
- Actual production entry and ownership chain: Applicability -> optimizer.search_tree -> dynamic_build managed preset validation/readback.
- Verified native contract or evidence boundary: Native achievement/stat/talent dependency, actual managed preset.
- Remaining production: Exact companion/native mission eligibility and native counted goal connection.
- Acceptance infrastructure/evidence: Actual managed preset, native talent off/on, objective eligibility. No current executable receipt.
- External limitation: Current native progress/build.
- Implementation unit: N01-PENANCE. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 29. Active F/G penance progression - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `PenanceAdvisor modules/smart_auto_penance.lua:attempt_effect_active/shield_damage_pending and SmartAbilitiesPolicy.lua:penance_links`.
- Actual production entry and ownership chain: Advisor smart_auto_penance -> Policy.penance_links -> Coordinator effect/terminal -> progress.
- Verified native contract or evidence boundary: Native shield damage identities, Punk Rage start/end, other native counted events.
- Remaining production: Complete only exact weak item/effect settlement and supported penance link gaps.
- Acceptance infrastructure/evidence: Effect/terminal + progress version, same native identity. No current executable receipt.
- External limitation: Native stats, not fabricated event.
- Implementation unit: F03-SETTLE; N01-PENANCE. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 30. Other active penance progression - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `PenanceAdvisor modules/applicability.lua and modules/smart_penance_dynamic_build28.lua`.
- Actual production entry and ownership chain: Advisor applicability/pending -> SmartPet existing heal/hack/flame/F owners -> stats readback.
- Verified native contract or evidence boundary: Native Medicae states, four mission hacks and Expedition, unique flame hit, malfunction elite ranged.
- Remaining production: Connect exact supported objective families to existing active controllers; current unrelated rules preserved.
- Acceptance infrastructure/evidence: Native event, player/mission/talent and progress, wrong mode/owner. No current executable receipt.
- External limitation: Actual native progress and dynamic companion event.
- Implementation unit: N01-PENANCE. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 31. Veteran Make Every Shot Count - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `PenanceAdvisor modules/veteran_accuracy_finish.lua:primary_offer/settle_shot and ResponsiveTrigger.lua:tick`.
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

### 42. LuaJIT compatibility - INSUFFICIENT_SOURCE_EVIDENCE
- Ledger implementation: `PARTIAL`. First independent classification: `INSUFFICIENT_SOURCE_EVIDENCE`. Original ledger source: `SmartAbilitiesActionCoordinator.lua loader partitions and final_acceptance18.py:compile_luajit`.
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

### 44. Native engine safety - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartPuzzleSolver RuntimeFix2, SmartProjectileIntercept.lua, SmartMeleeTargetGeometry.lua:_melee_native_neighbours146 and SmartAimingTriggerAndLedger.lua:_trigger49_stop`.
- Actual production entry and ownership chain: Core/Defense geometry, Aiming cache consumers, Melee/Abilities/Puzzle native context.
- Verified native contract or evidence boundary: WorldManager release, targeting extension init, native tuples Actor/Unit and ActionHandler.
- Remaining production: C02 stale native owner confirmed; C01 cancellation; scanner tuple repair already present. Other lifetime risks not crash attribution.
- Acceptance infrastructure/evidence: Native world lifecycle, valid hit tuple, exact context invalidation. No current executable receipt.
- External limitation: RuntimeFix2 log/dump and native access violation cause not supplied.
- Implementation unit: C01-HOLD; C02-CONTEXT. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 45. Callback lifecycle - PARTIAL_IMPLEMENTATION
- Ledger implementation: `IMPLEMENTED_AWAITING_VALIDATION`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `AutoTitleContinue.lua and SmartCombatInputAndLifecycle_03.lua`.
- Actual production entry and ownership chain: AutoTitleContinue splash cleanup -> Core teardown -> Aiming reset/disable/unload.
- Verified native contract or evidence boundary: Native StateSplash and StateGameplay callback/extension ownership.
- Remaining production: Aiming disable/unload/reset lacks root retirement; keep existing splash and Core cleanup.
- Acceptance infrastructure/evidence: Late callback, reinit/reload, mission/hub and exact no-retired-handle. No current executable receipt.
- External limitation: Native callback teardown ordering.
- Implementation unit: C02-CONTEXT; S01-COMPILER. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 46. Lua heap and memory stability - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartMeleeThreatContext.lua:scene_snapshot and SmartAimingRuntimeAndLifecycle.lua:_reset_runtime`.
- Actual production entry and ownership chain: Aiming cached native owner and reset, Melee scene/damage cache, Core event and optional queues, other retention owners.
- Verified native contract or evidence boundary: Native extension/world lifetime, Lua weak semantics and actual runtime allocations.
- Remaining production: Bounded retained target owner across disable confirmed; no monotonic leak proved. Additional owner attribution requires runtime evidence, no forced GC/heap ceiling.
- Acceptance infrastructure/evidence: Long session beyond 55 min, repeated workload and allocation/retaining owner. No current executable receipt.
- External limitation: Historical heap log/owner and current measurement unverified.
- Implementation unit: C02-CONTEXT; HEAP-OWNER boundary. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 47. Performance preservation - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartCombatPerformanceBudget.lua:begin_optional/finish_optional and bounded Assail splash pricing`.
- Actual production entry and ownership chain: Core PerformanceBudget tick/begin/finish -> optional work; melee plan_budget45; Assail rapid/aimed; Aiming challenger/Defense optional.
- Verified native contract or evidence boundary: Existing cooperative os.clock deadline, current frame/action context; no native scheduler invention.
- Remaining production: Shared 3 ms objective not yet one owner; duplicate Assail neighbor work; preserve critical tasks.
- Acceptance infrastructure/evidence: 170 current benchmark,20 equal-work,12 profile,7 determinism and tail/allocs. No current executable receipt.
- External limitation: Actual measured compliance not established.
- Implementation unit: S03-BUDGET; A05-MATRIX. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 48. Actual production dead-code removal - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `SmartAbilitiesPolicy.lua:assail_soft and SmartMeleeShivsThrowRules.lua`.
- Actual production entry and ownership chain: Penance preset builder lexical helpers; project-owned production local definitions and exported hooks.
- Verified native contract or evidence boundary: Lua lexical scope, DMF/native dynamic registration and compatibility.
- Remaining production: Two confirmed unused local functions. Other name-count candidates require dependency proof.
- Acceptance infrastructure/evidence: Native managed preset unchanged; exact source and current fixture acceptance. No current executable receipt.
- External limitation: Dynamic/public dependency where not statically decidable.
- Implementation unit: S04-PROD. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 49. Actual validation dead-code removal - PARTIAL_IMPLEMENTATION
- Ledger implementation: `PARTIAL`. First independent classification: `PARTIAL_IMPLEMENTATION`. Original ledger source: `validation/harness/test_production143.lua:camera_adverse and retained fixture inventory`.
- Actual production entry and ownership chain: Existing harness native bootstrap and fixture override, test141/test143/test_production143.
- Verified native contract or evidence boundary: Actual Lua lexical references and initialization side effects.
- Remaining production: Three unused bindings only; preserve bootstrap and override; no deletion of historical cases.
- Acceptance infrastructure/evidence: Exact current case inventory/registrations/assertions. No current executable receipt.
- External limitation: Dynamic fixtures/hook dependencies remain protected.
- Implementation unit: S04-VALID. Exact source paths, function ranges and completion criteria are in the corresponding sections and queue.

### 50. Complete final acceptance readiness - ACCEPTANCE_INFRASTRUCTURE_INCOMPLETE
- Ledger implementation: `PARTIAL`. First independent classification: `ACCEPTANCE_INFRASTRUCTURE_INCOMPLETE`. Original ledger source: `current_acceptance18.py:current_ranged_executor, CURRENT_MATRIX_CASES_143.csv and package_current18.py`.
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
| Native class | Marks | Second-pass interpretation |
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

### 7.1 Source-level disposition by route, not fixture count
A missing exact full-route case is not evidence that the route lacks production implementation. Ordinary F uses the fresh native template/start/context, native terminal or qualifying buff start and same-pool debit. Dedicated deployable/syringe/quick throw/shield paths use stronger predicates. 21 CSV historical rows have shared settlement and no specific production defect isolated, 35 are partial or family-specific review. These are source-review dispositions, not a claim that all 21 variants have exhaustive complete effect/talent behavior or that all 35 are broken. Below is the route-level summary; exact native definitions/fields and action edges are in the individual CSV record.
| Identity | Native template / kind | Production disposition | Acceptance |
|---|---|---|---|
| cryptic_chordclaw | cryptic_chordclaw / claw | Native Claw activation from weapon generation; exact action/debit must be distinguished from observed start. | Exact historical full-route fixture not registered |
| cryptic_force_field | cryptic_force_field / field | Ordinary native action + pool terminal exists if stamped ordinary; verify exact field buff/application, not generic action-only path. | Exact historical full-route fixture not registered |
| arc_grenade | arc_grenade / arc | Shared admitted anchor and native dispatch/debit path present; distinguish effect/economy and actual special variant. No blanket missing throw settlement inferred. F03 only if weaker exact success branch is source-proven. | Exact historical full-route fixture not registered |
| adamant_shout | adamant_shout / shout | Ordinary activation exact action identity + native terminal or qualifying start effect + pool spend. No isolated source settlement gap for this ordinary variant. | Exact historical full-route fixture not registered |
| adamant_shout_improved | adamant_shout / shout | Ordinary activation exact action identity + native terminal or qualifying start effect + pool spend. No isolated source settlement gap for this ordinary variant. | Exact historical full-route fixture not registered |
| adamant_charge | adamant_charge / charge | Ordinary native action and terminal + same pool; target/destination and actual native lunge remain separate live witness. | Exact historical full-route fixture not registered |
| adamant_stance | adamant_stance / stance | Ordinary stance start and active buff witness supported; separate duration/live evidence. | Exact full route registered; current receipt not executed |
| adamant_area_buff_drone | adamant_area_buff_drone / drone | Dedicated deployment_observed18 checks native spawn time, same pool and action context; do not replace with equip proof. | Exact historical full-route fixture not registered |
| adamant_grenade | adamant_grenade / frag | Shared admitted anchor and native dispatch/debit path present; distinguish effect/economy and actual special variant. No blanket missing throw settlement inferred. F03 only if weaker exact success branch is source-proven. | Exact historical full-route fixture not registered |
| adamant_grenade_improved | adamant_grenade / frag | Shared admitted anchor and native dispatch/debit path present; distinguish effect/economy and actual special variant. No blanket missing throw settlement inferred. F03 only if weaker exact success branch is source-proven. | Exact historical full-route fixture not registered |
| adamant_shock_mine | shock_mine / mine | Shared admitted anchor and native dispatch/debit path present; distinguish effect/economy and actual special variant. No blanket missing throw settlement inferred. F03 only if weaker exact success branch is source-proven. | Exact historical full-route fixture not registered |
| veteran_combat_ability_stance | veteran_combat_ability / ranged_stance | Ordinary native activation and resource settlement present; compare remaining buff duration with actual equipped attack/return/reload. | Exact historical full-route fixture not registered |
| veteran_combat_ability_stance_improved | veteran_combat_ability / ranged_stance | Ordinary native activation and resource settlement present; compare remaining buff duration with actual equipped attack/return/reload. | Exact historical full-route fixture not registered |
| veteran_combat_ability_shout | veteran_combat_ability / team_shout | Ordinary action+pool terminal present; actual effect/progress separate. | Exact historical full-route fixture not registered |
| veteran_combat_ability_stealth | veteran_stealth_combat_ability / stealth | Ordinary native action settlement present; exact usable buff window/opportunity needs source-specific reconciliation. | Exact historical full-route fixture not registered |
| zealot_targeted_dash | zealot_dash / target_dash | Ordinary action+pool terminal present; actual target/lunge effect and improved/double talent receipt external. | Exact historical full-route fixture not registered |
| zealot_targeted_dash_improved | zealot_dash / target_dash | Ordinary action+pool terminal present; actual target/lunge effect and improved/double talent receipt external. | Exact historical full-route fixture not registered |
| zealot_targeted_dash_improved_double | zealot_dash / target_dash | Ordinary action+pool terminal present; actual target/lunge effect and improved/double talent receipt external. | Exact historical full-route fixture not registered |
| zealot_invisibility | zealot_invisibility / stealth | Ordinary native action settlement present; exact usable buff window/opportunity needs source-specific reconciliation. | Exact historical full-route fixture not registered |
| zealot_invisibility_improved | zealot_invisibility / stealth | Ordinary native action settlement present; exact usable buff window/opportunity needs source-specific reconciliation. | Exact historical full-route fixture not registered |
| zealot_relic | zealot_relic / item_relic | Observed action_zealot_channel and end estimate can become action-only completion; require actual native channel start, resource, effect/end/cancel separately. | Exact historical full-route fixture not registered |
| psyker_discharge_shout | psyker_shout / peril_shout | Ordinary exact native action+pool terminal; current Peril/effect modifiers already evaluated. | Exact historical full-route fixture not registered |
| psyker_discharge_shout_improved | psyker_shout / peril_shout | Ordinary exact native action+pool terminal; current Peril/effect modifiers already evaluated. | Exact historical full-route fixture not registered |
| psyker_overcharge_stance | psyker_overcharge_stance / peril_stance | Ordinary native receipt with native talent gate; retain Scrier-specific Peril and current effect window. | Exact historical full-route fixture not registered |
| psyker_force_field | psyker_force_field / item_shield | Dedicated shield_release_observed18 already requires actual placement and matching pool. No additional generic action-only shield defect demonstrated; wall/dome opportunity and exact route proof remain family-specific. | Exact historical full-route fixture not registered |
| psyker_force_field_improved | psyker_force_field / item_shield | Dedicated shield_release_observed18 already requires actual placement and matching pool. No additional generic action-only shield defect demonstrated; wall/dome opportunity and exact route proof remain family-specific. | Exact historical full-route fixture not registered |
| psyker_force_field_dome | psyker_force_field_dome / item_shield | Dedicated shield_release_observed18 already requires actual placement and matching pool. No additional generic action-only shield defect demonstrated; wall/dome opportunity and exact route proof remain family-specific. | Exact historical full-route fixture not registered |
| ogryn_charge | ogryn_charge / ogryn_charge | Ordinary exact action+pool terminal; native lunge variant separately observed. | Exact historical full-route fixture not registered |
| ogryn_charge_increased_distance | ogryn_charge / ogryn_charge | Ordinary exact action+pool terminal; native lunge variant separately observed. | Exact historical full-route fixture not registered |
| ogryn_charge_cooldown_reduction | ogryn_charge / ogryn_charge | Ordinary exact action+pool terminal; native lunge variant separately observed. | Exact historical full-route fixture not registered |
| ogryn_charge_damage | ogryn_charge / ogryn_charge | Ordinary exact action+pool terminal; native lunge variant separately observed. | Exact historical full-route fixture not registered |
| ogryn_charge_bleed | ogryn_charge / ogryn_charge | Ordinary exact action+pool terminal; native lunge variant separately observed. | Exact historical full-route fixture not registered |
| ogryn_taunt_shout | ogryn_taunt_shout / taunt | Ordinary exact action+pool terminal; actual enemy taunt effect separate. | Exact historical full-route fixture not registered |
| ogryn_ranged_stance | ogryn_gunlugger_stance / ranged_stance | Ordinary native activation and resource settlement present; compare remaining buff duration with actual equipped attack/return/reload. | Exact historical full-route fixture not registered |
| broker_ability_focus | broker_focus / ranged_stance | Ordinary native activation and resource settlement present; compare remaining buff duration with actual equipped attack/return/reload. | Exact historical full-route fixture not registered |
| broker_ability_focus_improved | broker_focus / ranged_stance | Ordinary native activation and resource settlement present; compare remaining buff duration with actual equipped attack/return/reload. | Exact historical full-route fixture not registered |
| broker_ability_punk_rage | broker_punk_rage / rage | Ordinary native stance start/effect and pool spend supported; Punk Rage exit/progress not equal to start. | Exact historical full-route fixture not registered |
| broker_ability_syringe | syringe_broker_pocketable / item_inject | Dedicated syringe_use_observed18 uses running._did_use, own pool and exact action; preserve current talent offense gate. | Exact historical full-route fixture not registered |
| broker_ability_stimm_field | broker_stimm_field / item_stimm | Dedicated deployment_observed18 uses action_place state, placement delay + same pool; no generic action-only completion needed. | Exact historical full-route fixture not registered |
| veteran_frag_grenade | frag_grenade / frag | Shared admitted anchor and native dispatch/debit path present; distinguish effect/economy and actual special variant. No blanket missing throw settlement inferred. F03 only if weaker exact success branch is source-proven. | Exact historical full-route fixture not registered |
| veteran_smoke_grenade | smoke_grenade / smoke | Shared admitted anchor and native dispatch/debit path present; distinguish effect/economy and actual special variant. No blanket missing throw settlement inferred. F03 only if weaker exact success branch is source-proven. | Exact historical full-route fixture not registered |
| veteran_krak_grenade | krak_grenade / krak | Shared admitted anchor and native dispatch/debit path present; distinguish effect/economy and actual special variant. No blanket missing throw settlement inferred. F03 only if weaker exact success branch is source-proven. | Exact historical full-route fixture not registered |
| zealot_shock_grenade | shock_grenade / stun | Shared admitted anchor and native dispatch/debit path present; distinguish effect/economy and actual special variant. No blanket missing throw settlement inferred. F03 only if weaker exact success branch is source-proven. | Exact historical full-route fixture not registered |
| zealot_fire_grenade | fire_grenade / fire | Shared admitted anchor and native dispatch/debit path present; distinguish effect/economy and actual special variant. No blanket missing throw settlement inferred. F03 only if weaker exact success branch is source-proven. | Exact historical full-route fixture not registered |
| zealot_throwing_knives | Current weapon + BaseTemplateSettings.actions.grenade_ability_zealot_throwing_knives / item_quick | Exact native quick-blitz spawn and current weapon/slot context already represented. Preserve stronger current receipt; verify remaining success branches against same-pool dispatch contract only if a real weak branch is found. | Exact full route registered; current receipt not executed |
| psyker_smite | psyker_smite / item_brain | Exact target lock/charge and release gate exist; item-channel-release can finish on item_fire_observed without same exact Peril/effect terminal. | Exact historical full-route fixture not registered |
| psyker_throwing_knives | psyker_throwing_knives / item_assail | Rapid follow-up requires native shot identity and paid shard; reserve ceiling not passed to comparison, nearest-only LOS. Aimed terminal must retain own release/payment. | Exact historical full-route fixture not registered |
| psyker_chain_lightning | psyker_chain_lightning / item_chain | Channel start/continuation exists; completion label can follow observed start then veto/time rather than actual native end/Peril. | Exact historical full-route fixture not registered |
| ogryn_grenade_box | ogryn_grenade_box / rock | Shared admitted anchor and native dispatch/debit path present; distinguish effect/economy and actual special variant. No blanket missing throw settlement inferred. F03 only if weaker exact success branch is source-proven. | Exact historical full-route fixture not registered |
| ogryn_grenade_box_cluster | ogryn_grenade_box_cluster / rock | Shared admitted anchor and native dispatch/debit path present; distinguish effect/economy and actual special variant. No blanket missing throw settlement inferred. F03 only if weaker exact success branch is source-proven. | Exact historical full-route fixture not registered |
| ogryn_grenade_frag | ogryn_grenade_frag / big_frag | Shared admitted anchor and native dispatch/debit path present; distinguish effect/economy and actual special variant. No blanket missing throw settlement inferred. F03 only if weaker exact success branch is source-proven. | Exact historical full-route fixture not registered |
| ogryn_grenade_friend_rock | ogryn_grenade_friend_rock / rock | Shared admitted anchor and native dispatch/debit path present; distinguish effect/economy and actual special variant. No blanket missing throw settlement inferred. F03 only if weaker exact success branch is source-proven. | Exact historical full-route fixture not registered |
| broker_flash_grenade | Current weapon + BaseTemplateSettings.actions.grenade_ability_quick_flash_grenade / quick_flash | Dedicated quick_flash18 uses exact weapon/slot/context and shot time/count, plus same pool in settle_native_activation18. | Exact historical full-route fixture not registered |
| broker_flash_grenade_improved | Current weapon + BaseTemplateSettings.actions.grenade_ability_quick_flash_grenade / quick_flash | Dedicated quick_flash18 uses exact weapon/slot/context and shot time/count, plus same pool in settle_native_activation18. | Exact historical full-route fixture not registered |
| broker_tox_grenade | tox_grenade / tox | Shared admitted anchor and native dispatch/debit path present; distinguish effect/economy and actual special variant. No blanket missing throw settlement inferred. F03 only if weaker exact success branch is source-proven. | Exact historical full-route fixture not registered |
| broker_missile_launcher | missile_launcher / item_missile | Backblast/release, then exact projectile action; success branch does not require matching debit in that branch. Keep resource change alone unverified. | Exact historical full-route fixture not registered |
| cryptic_discharge_base | cryptic_discharge_base / delegated | Delegated owner exists; exact active per-id behavior not fully traced. Native companion/stance/pool effect and mission penance receipt not equivalent to order request. | Additional delegated route proof |
| cryptic_discharge | cryptic_discharge / delegated | Delegated owner exists; exact active per-id behavior not fully traced. Native companion/stance/pool effect and mission penance receipt not equivalent to order request. | Additional delegated route proof |
| cryptic_precision_stance | cryptic_precision_stance / delegated | Delegated owner exists; exact active per-id behavior not fully traced. Native companion/stance/pool effect and mission penance receipt not equivalent to order request. | Additional delegated route proof |
| cryptic_servo_skull_order_base | cryptic_servo_skull_order_base / delegated | Delegated owner exists; exact active per-id behavior not fully traced. Native companion/stance/pool effect and mission penance receipt not equivalent to order request. | Additional delegated route proof |
| cryptic_servo_skull_order | cryptic_servo_skull_order / delegated | Delegated owner exists; exact active per-id behavior not fully traced. Native companion/stance/pool effect and mission penance receipt not equivalent to order request. | Additional delegated route proof |
| adamant_whistle | adamant_whistle / delegated | Delegated owner exists; exact active per-id behavior not fully traced. Native companion/stance/pool effect and mission penance receipt not equivalent to order request. | Additional delegated route proof |
| cryptic_servo_skull_order_base_inactive | NONE: native clone sets ability_template=nil and max_charges=0 / delegated | Native inactive placeholder: clone sets max_charges=0 and ability_template=nil; do not cast. | Native inactive zero-charge/no-template evidence |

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

## 12. Systematic dead-code review - no deletion quota
Read-only raw lexical scan covered 623 Lua files across 19 project-owned module folders and 26 Lua/Python harness files. It counted 5832 local function declarations and 14 names occurring only once across these scanned files. Counting includes strings and comments conservatively. This is a candidate screen, not proof of lexical reachability or proof of external compatibility. Dynamic dispatch, DMF hooks, callbacks, module exports, native registration, localization keys, fixture bootstrap, and historical acceptance definitions must remain unless their actual dependency contract proves dead. No code removed.
| Confirmed definition | Reference evidence and removal boundary |
|---|---|
| smart_penance_preset_builder.lua:232-250 remembered_managed_id | Lexical local, no reference beyond definition in scanned production/kept fixtures. Remove only function after latest scope check. Keep managed_setting_key, remember_managed_id and persistence. |
| smart_penance_preset_builder.lua:1480-1484 definition_contains | Lexical local, no live use or export. Remove only definition after latest check. |
| validation/harness/test141.lua:517 and test143.lua:1100 old_script | Unused local bindings. Preserve actual ScriptUnit override and all assertions. |
| validation/harness/test_production143.lua:4 harness | Unused returned binding; bootstrap invocation has side effects. Keep invocation/order. |

Potential dead-code name-count candidates below are **not authorized removals**. A local may be captured by a dynamically registered closure, lexical shadowing may change the result, or the file may be an interface or historical copy. Only a focused actual dependency review can promote a candidate. Public compatibility surfaces (including inactive Veteran helper), private still-used assail_soft, current hook registrations, historical fixture definitions and localization keys stay.
| Candidate name | Source definition | Raw identifier count |
|---|---|---|
| safe_get | `install/mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_lifecycle.lua:240` | 1 |
| auto_replace_slot | `install/mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_lifecycle.lua:1041` | 1 |
| extraction_result | `install/mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_lifecycle.lua:1602` | 1 |
| claim_mastery_if_needed | `install/mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_lifecycle.lua:1620` | 1 |
| item_cost_for_operation | `install/mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_lifecycle.lua:1769` | 1 |
| general_trait_plan | `install/mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_lifecycle.lua:2207` | 1 |
| best_strict_family_godroll | `install/mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_lifecycle.lua:2981` | 1 |
| offer_label | `install/mods/BetterInventory/scripts/mods/BetterInventory/auto_crafter/darktide/panel.lua:356` | 1 |
| offer_detail | `install/mods/BetterInventory/scripts/mods/BetterInventory/auto_crafter/darktide/panel.lua:402` | 1 |
| remembered_managed_id | `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_penance_preset_builder.lua:231` | 1 |
| definition_contains | `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_penance_preset_builder.lua:1479` | 1 |
| auto_hub | `install/mods/SmartGraphics/scripts/mods/SmartGraphics/SmartGraphics_graphics.lua:1583` | 1 |
| write_model | `install/mods/SmartGraphics/scripts/mods/SmartGraphics/SmartGraphics_learning.lua:878` | 1 |
| sprint_blocks_fire | `install/mods/SmartOverloads/scripts/mods/SmartOverloads/SmartOverloads.lua:1454` | 1 |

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

## 14. Dependency-ordered implementation units - actual source path index and changes
The JSON contains these exact units in dependency order, machine-readable with existing state, source files/functions/lines, native references, caller changes, state invariants, expected behavior, regression risks, development completion and future acceptance. Check latest branch before EVERY unit. Review-only or external units do not authorize speculative editing. P0 production first; acceptance P0 repairs separate coherent commits. Final package last. No executable validation.
### 01. C01-HOLD - P0 / CONFIRMED_IMPLEMENTATION_GAP
Original requirements: 21, 22, 23, 24, 27, 44, 45. Change class: `production`. Dependencies: none.

Physical hard override advances the offensive intent epoch and deletes a committed ranged-special request; the next hard-override timeout return also bypasses the existing cancel hold. False weapon_extra_hold is a legal offensive release of the native shield-pistol windup.

**Exact source entries**
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_01.lua` - _is_hard_user_override; _advance_intent_epoch:5-35+.
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua` - ranged_push_owned25; _cancel_ranged_push25:40-90; parse_input140:439-489,1113-1200.
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua` - _ranged_special_timing25:1853-1958; dodge:2535-2615.
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua` - _sms_defense_native_started146:33-109.
**Native contracts**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotpistol_shield/shotpistol_shield_p1_m1.lua` - 188-213,1008-1025: false-HOLD native light/heavy chains.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - 215-247,266-316: raw input, action context, generation, terminal.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/character_state_machine/character_states/player_character_state_dodging.lua` - native dodge state.
**Existing state:** Existing request stage hold/cancel, native handler/template/slot/local unit, action start/context/raw input, clock generation, simulation, intent epoch, hard override deadline; existing parser cache and physical-special sample.

**Required changes after latest-source check:**
- Before changing epoch, capture whether ranged_push_owned25 proves the active exact windup. Distinguish an uncommitted request from an owned native hold.
- Retire uncommitted request immediately; for committed cancellation preserve only its exact cancel-stage ownership across the intent-epoch change. The old epoch is not valid by itself: rebind the same checked native generation to the new epoch or use the existing cancel-state predicate with a separately verified cancellation generation.
- Apply the already-owned true HOLD on the physical early-return branch AND subsequent hard-override-window early return when native windup is still the exact owner and physical special has not taken ownership. Do not replay/consume reload, interact, ability, movement or real physical special. Do not inject a competing automatic wield on the manual branch.
- Retire immediately on actual action/context/start/slot/handler/world replacement, native cancellation/terminal, or real physical special takeover. Maintain native-admitted cancellation/wield only on existing automatic cancellation path.
**Caller changes:** Use the existing Core parser writer in parse_input140; callers of _cancel_ranged_push25 remain on the existing transaction. Do not create another input owner; keep Defense and Aiming reading current cancellation state.

**Transition invariants:** No false hold from cancellation becomes an unintended bash. Real user input passes unchanged except retention of the already-owned special hold. Only the exact native generation can retain the cancel lease; no renewal from stale request. Guard/dodge/manual equipment remain authoritative.

**Preserve:** Existing expiry/UI/preflight cancellation, automatic dodge, final overlap, physical special, guard, return-to-weapon, native movement and camera veto.

**Risk:** Over-retaining through true physical special or new action; manual reload/interact denied by artificial wield; stale epoch blocks real cancel; unconfirmed dodge mistaken for confirmation.

**Development completion:** All hard early returns preserve existing proven cancel hold until actual terminal/ownership invalidation; no duplicate owner. Record current exact source transitions, not a PASS.

**Future independent acceptance (not executed):** Both shield-pistol bash variants, other exact HOLD routes, rejected/same-frame manual reload/interact/F/G/equipment, actual physical special, dodge/guard and normal release; native raw HOLD/context/start and terminal.

### 02. C02-CONTEXT - P0 / CONFIRMED_IMPLEMENTATION_GAP
Original requirements: 27, 44, 45, 46. Change class: `production`. Dependencies: none.

Aiming cache checks cached extension._unit against cached unit, not current registration or world. Camera, target, ADS and ray readers cross callbacks. Gameplay exit clears roots but disable/unload/general reset do not.

**Exact source entries**
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingConfigurationAndContext.lua` - _capture_smart_targeting, _direct_local_context, _stock_targeting_context:316-376; _hook_context:466+; _hook_camera:495-530.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingWeaponAndVisibility.lua` - ADS native component:273,291; _physics_world:522-531; surface/rays:542-576,623-638,667-705.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetEvaluation.lua` - _stock_target_unit:583-603.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua` - _reset_runtime:129-185; hooks:203-209; gameplay exit:1272-1338; disable/unload:1365-1387.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua` - manual surface callback:498-499.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput.lua` - camera consumer:866.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTriggerAndLedger.lua` - camera consumers:684,1072.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffController.lua` - context consumers:1325,1666.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartPlasmaController.lua` - context consumer:173.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingDamageAndWeakspots.lua` - camera:723.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeTelemetry.lua` - camera:97.
**Native contracts**
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/smart_targeting/player_unit_smart_targeting_extension.lua` - 13-49,66-105: init-owned physics/raycast/components.
- `native_source/Darktide-Source-Code-1.13.4/scripts/foundation/managers/world/world_manager.lua` - 69-106: world release and removal.
- `native_source/Darktide-Source-Code-1.13.4/scripts/game_states/game/state_gameplay.lua` - 79-88: native substate deletion.
**Existing state:** Cached targeting extension/unit/third local owner reference in existing capture/reset functions, current local player, current ScriptUnit registration, level_world, component/raycast owner, current hook unit; existing release and reset guards.

**Required changes after latest-source check:**
- Make _direct_local_context and _stock_targeting_context share a current-owner check: actual current local player/unit, current smart_targeting_system registration, live world/generation, and the same native extension. Obtain native PhysicsWorld only from a currently registered world/extension.
- Do not prefer a self-consistent stale cache before current registration in _hook_context, _hook_camera or _physics_world. Recheck all raw cached extension consumers before native access; fail closed if owner cannot be established.
- Keep the valid stock fixed-update fallback in Psykhanium when global ALIVE is late: prove the hook/registration and current world, not a blanket ALIVE veto.
- Centralize retirement of all three cached ownership roots on owner loss, disable, unload, reset, reconnect and relevant world replacement. Exact release/settlement may run before teardown only while its owner is current. Do not touch retired handles during cleanup.
**Caller changes:** Aiming camera/input/ADS/Staff/Plasma/manual-object consumers and Melee surface bridge call the same verified current context; no cross-world cached native userdata use. Native hook data valid only in its current callback unless reacquired.

**Transition invariants:** Current owner identity and world proof before dereference. Drop old native owner together; no cached owner resurrected by an old callback. Manual current input remains legal; no arbitrary ALIVE gate. pcall is not native lifetime protection.

**Preserve:** Exact trigger release, Staff/Plasma recovery, equipment handoff, current stock targeting and native manual mission-object handling.

**Risk:** Too-early invalidation breaks Psykhanium or native active release; checking a retired native object to decide if retired; on-exit hook ordering.

**Development completion:** Every cache acquisition, use and retirement named in this unit is reconciled; stale cached extension no longer bypasses current registration/world; no teardown native calls without proof.

**Future independent acceptance (not executed):** Late registration, replaced unit/world/system, spectator, mission/hub/reconnect, enable/disable/reload, current valid Psykhanium, manual surface/ranged/Staff/Plasma, same-generation normal rays and no retired calls.

### 03. A02-FIRE - P0-ACCEPTANCE / CONFIRMED_ACCEPTANCE_DEFECT
Original requirements: 3, 7, 50. Change class: `validation`. Dependencies: none.

Report maps 2286 historical positions to 804 keys and can reuse one fresh marker repeatedly; max historical multiplicity 20. First match/parser does not prove every distinct occurrence.

**Exact source entries**
- `validation/current_acceptance18.py` - report:471-491,573-595.
- `validation/NATIVE_FIRE_MODE_MATRIX_143.csv` - all 2286 historical positions.
- `validation/harness/test_native_ranged143.lua` - native shot marker generation.
- `validation/harness/ranged_scope18.py` - normalized receipt consumption.
**Existing state:** Raw current stdout, exact case/source/harness/execution identity, historical scenario/template/action/index/config/family/cadence/special key; raw start/context/terminal and occurrence evidence.

**Required changes after latest-source check:**
- Preserve all 2286 historical rows. Parse every applicable actual marker occurrence, validate its required native fields and start/context/terminal semantics. Group by same historical semantic key and consume distinct fresh observations, not set membership.
- Define fresh receipt identity from exact candidate/harness/run/suite/scenario/raw output digest and marker ordinal, plus logical native action/shot occurrence evidence. Deduplicate copied/resumed raw receipts; do not invent repeated auto shot identity if native sequence absent.
- Historical timestamps/context IDs are not required to equal fresh run. Preserve multiplicity, raw markers, unmatched reasons, invalid/failed statuses, no reuse.
**Caller changes:** report and direct/resumed ranged adapters share same receipt consumption contract; A05 exact field evaluator reuses this raw identity.

**Transition invariants:** One verified occurrence credits one applicable position. Wrong context, missing terminal or duplicate raw evidence cannot inflate count. Historical denominator unchanged.

**Preserve:** Existing native fixture IDs, historical reference positions, raw log and resume exact identity.

**Risk:** Over-dedup distinct valid repeated shots or accept same copied receipt twice; conflating mode names with observations.

**Development completion:** Example 1 marker vs 6 required positions counts 1; full independent six count six. All 2286 dispositions preserved.

**Future independent acceptance (not executed):** Authorized exact-current acceptance of distinct repeated native observations, including duplicate/invalid/partial receipts and current native absence.

### 04. A04-JIT - P0-ACCEPTANCE / CONFIRMED_ACCEPTANCE_DEFECT
Original requirements: 42, 43, 50. Change class: `validation`. Dependencies: none.

Lua 5.4 syntax_ok alone admits direct/ranged/supplemental after missing/failed real LuaJIT. Performance gate has stricter prerequisite.

**Exact source entries**
- `validation/current_acceptance18.py` - main:265-337.
- `validation/final_acceptance18.py` - compile_luajit:35-66.
- `validation/harness/run_offline.py` - invoke:48-55.
- `AGENTS.md` - actual prerequisite order.
**Existing state:** Actual LuaJIT 2.1 version, compile receipt for current source, 55-upvalue ceiling; Lua 5.4 supplemental syntax result.

**Required changes after latest-source check:**
- Require actual verified LuaJIT 2.1 version and current compile PASS before dependent execution (including direct, ranged, supplemental, determinism and performance as applicable). Preserve Lua 5.4 separately; never use its PASS to substitute.
- Record absent/wrong version/failure/blocked precisely; no stale compile receipt from other bytes or unverified executable. In report/resume bind exact candidate/toolchain identity.
**Caller changes:** Current main stage guards and existing compile_luajit; keep existing runner and prerequisite ordering, not a second framework.

**Transition invariants:** No dependent acceptance before required real toolchain PASS. Separate toolchain receipts.

**Preserve:** 55-upvalue check, real LuaJIT requirement, supplemental Lua 5.4.

**Risk:** Deadlock report-only or independent evidence reading; accidentally allowing Lua 5.4 fallback for required stage.

**Development completion:** All dependent guards check required real version and compile receipt; reporting remains available when blocked.

**Future independent acceptance (not executed):** Later authorized missing/wrong/fail/PASS real toolchain cases, nested prototypes and loader; none executed now.

### 05. M01-POWER - P1 / CONFIRMED_IMPLEMENTATION_GAP
Original requirements: 1, 2, 9, 10, 11, 12. Change class: `production`. Dependencies: C01-HOLD, C02-CONTEXT.

The beam has a real native graph and contact counts, but nil count leaves some powered states effectively unconstrained in later modeled actions. The contact-only branch cannot encode class-specific block/kill/heat/abort transitions. Four charging marks, not only two 2h marks; three explicit explosive classes, not five.

**Exact source entries**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - native_contact_activations:6-49; special_behavior:51-125; runtime_special_state:249-275.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:509-756; state creation:563-650.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - Engine.choose:772+; 815-821,980-982,1054-1064.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialResourcePolicy.lua` - existing admission/resource policy.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua` - legal_root_probe_next22:146+.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua` - planner call:196-197; follow-up:307-323.
**Native contracts**
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_block_charges.lua` - 30-82: blocked_attack/passive resource; actual charge source.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_charging.lua` - 23-83: Overheat charge, action continuation and lockout.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_kill_count_charges.lua` - 33-57,78-136: kill/decay, qualifying breed; exact active state.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_cooldown_charges.lua` - 10-63: native activation and recharge.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_self_disorientation.lua` - 42-94: hit/abort and condition-dependent disorientation.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_deactivate_after_num_activations.lua` - damage-window exit, including qualifying abort.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_hit_charges.lua` - actual per-hit and passive charge.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_warp_charged_attacks.lua` - native charged consumption.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_explode_on_impact.lua` - native impact deactivation.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_explode_on_impact_cooldown.lua` - native impact and cooldown.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p3_m1.lua` - 2155,2219-2220: sweep/shout cost.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_maul_shields/powermaul_shield_p1_m1.lua` - 1345+: block charge and native activation cost.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_maul_shields/powermaul_shield_p1_m2.lua` - 1554+: block charge.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_swords_2h/forcesword_2h_p1_m1.lua` - 2384-2420: live kill-count wave activation.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_activate_special.lua` - 60: native clear on activation.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_weapon_shout.lua` - 139-157: native activation debit.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/transonic_sword_transonic_knife/transonic_sword_transonic_knife_p1_m1.lua` - 3160: toggle.
**Existing state:** Existing native graph, planner candidate/beam state, slot_special active/count/required/max/expiry, current variant, existing spent and contact count, exact native input/handler ownership. CSV provides exact per-mark action branches and native special classes.

**Required changes after latest-source check:**
- Extend current projected state with only native-derived class-specific values; distinguish active effect, activation payment, per-contact payment, predicted acquisition, expiry, heat and persistent toggle. Do not implement 71 duplicate planners.
- Use class-specific transition on exact graph edge: Arc sweep/shout balance already present; shield activation/shout debit from real block/passive balance; Force Greatsword wave primer, actual kill-count requirement/clear, native active/expiry and exact discharge; charging 2h and p2 Power Swords use actual Overheat, charge time, legal discharge and cooldown/lockout; preserve existing p3 cooldown charge gate; thunderhammer disorientation on qualifying contact or abort, not unconditional 1-hit timeout.
- For deactivate-after-N, honor native damage-window consumption/refresh including the actual abort path. Forecast possible future acquisition separately from confirmed spendable balance; only current native receipt authorizes later dispatch.
- Keep persistent Transonic/crowbar/saw state on target change. Do not assign a special class to templates without one; use direct native action semantics where available.
**Caller changes:** Catalog -> legal geometry frontier -> PlanLifecycle -> build_plan -> Engine.choose -> existing charge/execution/parser. Feed selected native transition and current authoritative resource through existing admission and continuation; re-read actual balance before next input.

**Transition invariants:** Projected event is never a real hit/kill/block receipt. Charge, clear, debit, expiration and abort follow selected native action and class. Native persistent mode survives target replacement. No automatic spend from unobserved acquired resource.

**Preserve:** Arc verified sweep/shout; Transonic legal mode graph; legal Light/Heavy continuation, exact target/camera/guard owner; native activation gates; existing bounded beam.

**Risk:** Reset persistent mode, fabricate future charge, price non-consuming attacks as consuming or miss abort, universal damage multiplier, unbounded combinatorics.

**Development completion:** Route-specific projections cover the identified classes/marks; evidence of shared identical paths used once; all remaining unproved routes stay explicitly bounded in the ledger.

**Future independent acceptance (not executed):** 71 marks, 1846 positions, class-specific activation/expiry/debit/charge/abort, shield partial charge, wave and charge cancel, Arc exhaustion, new target and native defense handoff; compare equal legal work.

### 06. M02-SHIVS - P1 / CONFIRMED_IMPLEMENTATION_GAP
Original requirements: 2, 9, 13. Change class: `production`. Dependencies: M01-POWER.

Dual Shivs yield_to_melee only recognizes reachable one-hit lethal Light/Heavy during physical primary. A timely high-value nonlethal sweep or legal continuation is not compared with throw cost.

**Exact source entries**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDualShivsThrow.lua` - clear_los/yield_to_melee:173-204,286-302,369-390.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua` - reachable_melee_finish:288-305.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:509-756.
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartDamageEvidence44.lua` - install_hooks: native local/RPC observations.
**Native contracts**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/dual_shivs/dual_shivs_p1_m1.lua` - 1483+: KillCountCharges, projectile graph.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/dual_shivs/dual_shivs_p1_m2.lua` - 1562+: KillCountCharges, projectile graph.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot_projectile.lua` - native projectile dispatch.
**Existing state:** Current melee plan, exact unit/health/pose/generation, native slot action, throw charge, first contact, timed lease, known damage/control/flight.

**Required changes after latest-source check:**
- Expose an existing-plan scalar for fresh native first contact timing, expected damage/control/cleave and next legal continuation; preserve exact lethal helper for existing users.
- Compare the same target snapshot and time window against the native throw startup/flight and real cost. Nonlethal does not mean automatically better; prefer the native legal alternative only where its supported comparison wins.
- Keep LOS, current charge, manual primary, action generation and post-commit recheck; no credit for unmatched client reports.
**Caller changes:** yield_to_melee consumes new scalar result from PlanLifecycle, not a new planner or input writer; retain other callers of reachable_melee_finish.

**Transition invariants:** Both marks use same native-based comparison. Projected contact is not observed damage. Fresh target and native action identity at commitment.

**Preserve:** Lethal one-hit alternative, scarce throw charge, priority ranged threat, manual and actual first contact.

**Risk:** Speculative nonlethal estimate suppresses legitimate throw or grants fabricated RPC hit.

**Development completion:** Both marks compare a supported nonlethal/continuation alternative with exact current throw before commitment.

**Future independent acceptance (not executed):** Native exact lethal/nonlethal/persistent charge/blocked path and manual handoff; no fabricated hit.

### 07. R01-CHEM - P2 / CONFIRMED_IMPLEMENTATION_GAP
Original requirements: 3, 4, 8, 31. Change class: `production`. Dependencies: C01-HOLD, C02-CONTEXT.

special_value137 requires shell-specific fields and ranged_load_special; Needle chemical switching has distinct fire_special_configuration. Existing effective_action reads active configuration, but there is no corresponding proactive ordinary vs chemical-mode comparison. Dual Stubpistol single-selected multi-config resource is another exact profile boundary.

**Exact source entries**
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua` - special_value137:1114-1184.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua` - effective_action:266-292; fire-family/cadence:266-376,424-500; resources:583-605.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartWeaponProfiles.lua` - native profile:84-167,210-239.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetSelection.lua` - _choose_candidate:700-794; challengers:1348+.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTriggerAndLedger.lua` - native start/receipt:69-84.
**Native contracts**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/needlepistols/needlepistol_p1_m1.lua` - 271-283,357-369,519-550,862: cycle chem, actual selected profile.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/needlepistols/needlepistol_p1_m2.lua` - native action_cycle_chem and fire_special_configuration.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/needlepistols/needlepistol_p1_m3.lua` - native template only; item assignment unresolved.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/dual_stub_pistols/dual_stubpistols_p1_m1.lua` - 645-898: twirl and native special hitscan, single-selected multi-fire.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot_hit_scan.lua` - native selected fire configuration.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot.lua` - native shot and resource.
**Existing state:** Existing shell estimator, effective action/config, target/profile, live same weapon/action receipt, ammo resources, native toggle state; current fire_configuration arrays.

**Required changes after latest-source check:**
- Retain the shell comparison unchanged for verified shell loaders. Add a distinct chemical-mode comparison only from native selected damage/effect, timing and live current mode; do not model as an extra shell pool. Compare with current normal round and honor exact action generation and switch.
- For Dual Stubpistol single-selected arrays, inspect actual selected index and ammo debit from native action. Resolve resources only when exact selected configuration and usage are established. Do not turn unknown multiple arrays into a guessed sum or allow automatic Veteran spend without exact proof.
- Preserve known ordinary and active alternative mode paths. Needle M3 and UI Laspistol P1 M2 remain externally unresolved for backend assignment; no invented mapping.
**Caller changes:** Use existing Aiming decision and Core admitted special writer; no second special owner; update SmartFireCycle resource/profile consumers when native selected config is exact.

**Transition invariants:** Same template/config/action and actual pool. Utility toggle never treated as attack. No assumed poison ticks or backend item identities.

**Preserve:** Five alternate-shell mark paths and their actual pools, weakspot/spread/falloff, native cadence and full-auto.

**Risk:** False damage credit, unnecessary mode toggle, wrong pool, breaking native automatic continuity.

**Development completion:** Supported chem modes and exact selected multi-config resource get explicit current profile/decision; ambiguous configurations remain excluded.

**Future independent acceptance (not executed):** M1/M2 current mode, current target effect and actual native config switch, exact ammo/receipt, Dual Stubpistol selected and alternate profiles; independent backend evidence for unresolved M3/UI alias.

### 08. R01-CONTACT - P2 / CONFIRMED_IMPLEMENTATION_GAP
Original requirements: 3, 4, 8, 23, 24. Change class: `production`. Dependencies: C01-HOLD, C02-CONTEXT, R01-CHEM.

Existing ranged-special valuation is shell-only while native non-shell contact specials are admitted defensively. Gauntlet exact windup->melee_explosive is a demonstrated offensive comparison omission; other contact candidates require exact native damage/effect and legal branch, not merely a special name.

**Exact source entries**
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua` - special_value137:1114-1184.
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua` - _ranged_special_timing25:1853-1958; selection:3411-3490.
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua` - ranged special writer:1113-1200.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua` - native mode/profile:266-376,424-500.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetSelection.lua` - _choose_candidate:700-794.
**Native contracts**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenadier_gauntlets/ogryn_gauntlet_p1_m1.lua` - native action_start_special -> action_execute_special, melee_explosive.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotpistol_shield/shotpistol_shield_p1_m1.lua` - native bash light/heavy.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot_projectile.lua` - native ordinary dispatch.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_melee_explosive.lua` - native contact/effect.
**Existing state:** Existing exact defensive timing and contact feasibility, ordinary ranged profile, native action/effect/impact, loaded state, selected target/time window. CSV enumerates candidate branches individually.

**Required changes after latest-source check:**
- First implement source-proven Gauntlet ordinary projectile vs actual damaging special contact; use native action duration, armor/effect, reach and real payment.
- Review each CSV contact candidate by action/effect. Add ordinary-vs-special scoring only for demonstrated offensive branch, including legitimate bayonet/whip/bash/damaging variants; a pure push remains defense unless native useful effect specifically supports the comparison. Flashlights and utility toggles not offensive defects.
- Reuse current Core exact special request/hold/release and Defense protection admission; do not bypass native timing, unsafe close contact or hard disabler priority.
**Caller changes:** Aiming comparison obtains native route timing and geometry from existing owning helpers; Core writer remains sole input owner. No duplicate contact path.

**Transition invariants:** Actual selected legal route and target. Contact forecast vs dispatch distinguished. No weaker defense or synthetic release.

**Preserve:** Shell loader, full-auto, ordinary profile, shield-pistol cancellation, defensive push and no unnecessary utility toggles.

**Risk:** Treating every contact route as damage, competing writers, spending wrong ammo, overpricing stagger or explosion.

**Development completion:** Exact Gauntlet comparison implemented and every candidate marked supported/no offensive gap/unresolved by actual source; do not manufacture 31 separate defects.

**Future independent acceptance (not executed):** Native ordinary vs special for actual template/config/target, admitted effect and resource, contact geometry, blockers, loaded/empty, close safety.

### 09. R02-STAFF - P2 / REVIEW_ONLY_NO_NEW_DEFECT_ESTABLISHED
Original requirements: 23, 24, 26, 27. Change class: `review`. Dependencies: C02-CONTEXT.

No new definite missing adaptive route established. Native option planner, charge fraction, Peril and primary recovery are present; fallback reconciliation remains conditional rather than a blanket rewrite.

**Exact source entries**
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffController.lua` - tick:1214-1300,1321-1349,1423+,2177-2220; reset_runtime:2438-2450.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartStaffPolicy.lua` - can_finish_now:543-545; native forecast:597-672; plan_native28:772-851.
**Native contracts**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_staffs/forcestaff_p1_m1.lua` - native area/charge graph.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_staffs/forcestaff_p2_m1.lua` - native flame stream graph.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_staffs/forcestaff_p3_m1.lua` - native chain-lightning graph.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/force_staffs/forcestaff_p4_m1.lua` - native charged projectile graph.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_charge.lua` - native charge timing.
**Existing state:** Current native fraction, minimum, remaining charge, action-specific samples, Peril, primary and alternate native option; controller owner and recovery.

**Required changes after latest-source check:**
- Check four variants against inventory and live source option selection. Only change an actual native legal option missed by current planner or fallback with sufficient native damage/cost evidence.
- Preserve existing fallback when evidence absent; never replace with universal fraction/threshold; keep pending vs active ownership and manual recovery.
**Caller changes:** Existing controller tick and plan_native28 only; no new scheduler.

**Transition invariants:** No speculative release, valid Peril admission, exact current action.

**Preserve:** Current adaptive Staff implementation and four override fixture corrections.

**Risk:** Unnecessary reimplementation or universal threshold; confusion between no receipt and native refusal.

**Development completion:** Review and skip if no source-proven omission remains; any actual fix is exact variant-specific and documented.

**Future independent acceptance (not executed):** Four Staffs, native primary/partial/full/stream options, safe Peril, geometry, manual and defensive ownership, charge cancellation and terminal.

### 10. F02-ASSAIL - P2 / CONFIRMED_IMPLEMENTATION_GAP
Original requirements: 15, 17, 18, 19, 20, 47. Change class: `production`. Dependencies: C02-CONTEXT.

assail_secondary chooses nearest legal unit then tests only its LOS; blocked nearest hides visible alternatives. assail_followup computes reserve-adjusted available but calls M.assail without it, so completion and score can credit unaffordable shards.

**Exact source entries**
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartPsykerPlanner.lua` - assail_capacity:162-170; assail_secondary:171-189; M.assail:190-259; M.assail_followup:260-271; native_snapshot:487+,537-582.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua` - assail_live_target:555-600; candidate:1099-1153; followup/step:1830-1843,2072-2149.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua` - chain LOS:820-851,1544-1563; followup:4593-4629,4679-4682.
**Native contracts**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/psyker_throwing_knives.lua` - rapid/aimed native projectile, charge and targeting.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/locomotion/utilities/true_flight_functions/true_flight_throwing_knives.lua` - 79-131,173-205: native radius/angle/distance/already hit/owner and server retarget.
**Existing state:** M.assail_capacity(s,mode,pool), current pool and native Peril, s.enemies, mode.search_radius, model.assail_cleave, model.chain_los, available/possible/needed, score/detail, existing 8 first-target cap.

**Required changes after latest-source check:**
- Add a proposed optional final parameter max_available to M.assail (existing callers remain compatible). After assail_capacity and before any possible/completion/score calculation, clamp by finite nonnegative integer cap. Pass reserve-adjusted available from M.assail_followup into M.assail; propagate actual feasible detail.available into followup result where consumers use a firing budget.
- Build bounded secondary shortlist from same live snapshot, same native eligibility, controlled exclusion, finite coordinates, radius, hit-mass/armor constraints. Try next eligible visible candidate after occluded nearest within existing cooperative cap; source-backed angle/distance only when available. Credit at most conservative one secondary, never claim actual server retarget.
- Share neighbor enumeration for rapid and aimed only within same snapshot; retain distinct native damage, Peril, range, speed, cadence and LOS validity. S03 integrates the common budget.
**Caller changes:** Initial assail_live_target and rapid/aimed calls keep optional parameter absent. Followup passes its reduced capacity; coordinator revalidates exact camera, native paid shard and resource before release. Inspect every detail.available/needed consumer before edit.

**Transition invariants:** Reserve-adjusted capacity bounds every follow-up scoring path. No overcap Peril or speculative shard release. Secondary estimate is not confirmed hit; exact native shard payment required.

**Preserve:** Current last-shard policy, native hit mass/armor, ranged/melee alternatives, rapid vs aimed, actual native release ownership.

**Risk:** Extra LOS cost/starvation, overstated server contact, stale snapshot, changing native Peril veto.

**Development completion:** Blocked-nearest path can reach another bounded visible candidate; no follow-up score uses more available shards than reserve and time permit.

**Future independent acceptance (not executed):** Blocked nearest and visible alternate, no visible candidate, hit-mass and armor, talents rapid/aimed, reserve 1 and insufficient budget, exact native release/debit and actual server hit as separate evidence.

### 11. F03-SETTLE - P2 / CONFIRMED_IMPLEMENTATION_GAP
Original requirements: 14, 19, 20, 29. Change class: `production`. Dependencies: C01-HOLD, C02-CONTEXT, F02-ASSAIL.

Generic observe can complete a nonordinary route from action observation plus delay. Channel (including chain) and missile success branches may not prove actual native terminal and matching resource. Existing ordinary, shield, throws, drone, Stimm, quick-flash and syringe have stronger dedicated witnesses; do not generalize defect to all variants.

**Exact source entries**
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua` - capture_native24:2743+; ordinary_native_started24:2774-2816; quick_flash18:2828-2845; resource_spent18:2847-2851; deployment_observed18:2852-2884; syringe:2885-2905; throw:2920-2940; settle_before_yield18:2942-2955; shield_release_observed18:3385-3402; action_observed:4419-4468.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua` - done/success:1823-1849; settle_native_activation18:1852-1865; step:2185-2266,2284-2344.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesInputRuntime.lua` - bind:36-231.
**Native contracts**
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - 215-247,266-316: native action identity/start and terminal.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_spawn_projectile.lua` - native dispatch and cost.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_place_deployable.lua` - native placement and cost.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_use_syringe.lua` - _did_use.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/broker_buff_templates.lua` - 570-754: Punk Rage start and exit.
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua` - 7172-7205: separate duration/exit and damage.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/psyker_smite.lua` - Brain Burst native lock/charge.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/psyker_chain_lightning.lua` - native stream action.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/missile_launchers/missile_launcher.lua` - native backblast/projectile.
**Existing state:** Existing tx.def, native start/terminal, handler/item/slot, context/raw input and pool, tx.action_observed, native item fire, native effect state, committed anchor, cancellation and return.

**Required changes after latest-source check:**
- Map each route family to its actual terminal, not a generic delay: finite throw real dispatch plus same committed pool debit; deployment real placement plus own debit; syringe running._did_use and pool; quick flash exact current weapon/shot clock/count and pool; shield existing placement plus pool; preserve these stronger current paths.
- For item_relic/brain/chain and claw, inspect actual native channel/action and resource contract. Split started, effect/dispatch, paid, native terminal and cancelled. A release request, animation name or timeout is not native success. A channel can be validly interrupted without success; record native start/continuation and real end, with native Peril or resource where applicable.
- Missile success requires actual own projectile dispatch and native same-pool debit; preserve backblast/geometry/release. Ensure action-only observe branch cannot complete a route requiring stronger evidence. For ordinary F preserve exact fresh action, native terminal OR qualifying buff start and matching pool, but actual effect/exit/progress separate.
- For every success branch in Policy.step, demand route-specific witness. Do not blanket require a charge debit for native Peril-only routes; read their actual settlement. Keep committed grenade anchor and valid cancellation.
**Caller changes:** Coordinator builds exact native witness in its existing snapshot; Policy.step/done consume it; InputRuntime keeps current writer, cancellation and return. Audit all callers of done and settle_native_activation18 by family.

**Transition invariants:** Admission, continuation, interruption, native settlement, return all refer to same action/slot/pool generation. No name-only successful cast. Effect/terminal/progress are separate. Physical handoff remains authoritative.

**Preserve:** Native grenade aim/release, shield/dedicated deployables and quick-blitz, native cancel and previous-weapon return, all live safety gates.

**Risk:** Weakening existing receipt paths, treating partial channel as successful terminal, requiring impossible debit on Peril, breaking manual return.

**Development completion:** Specific weak branches removed; each applicable route uses exact native contract or explicit unresolved evidence. No reimplementation of already correct dedicated witnesses.

**Future independent acceptance (not executed):** All 56 historical full-route cases and six delegated proof routes; wrong pool/phase/context, equip-only, interrupted, native dispatch/placement/charge, ordinary buffs and Punk Rage exit. Native effect/live progress separately.

### 12. F01-ECONOMY - P3 / PARTIALLY_SUPPORTED_FAMILY_SPECIFIC
Original requirements: 14, 15, 16, 17, 18, 29. Change class: `production`. Dependencies: F02-ASSAIL, F03-SETTLE.

Several policies already model active and regenerating pools; source does not prove a global overconservation rate. Some opportunity comparisons remain static instead of binding eligible equipped weapon/ally and current remaining buff/effect window; treat as family-specific improvement, not missing all economy.

**Exact source entries**
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesResource.lua` - observe:8-51,62-108; renewable_throw_payment:116-179; priority_bonus:211-234.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua` - veteran_stance_window14614:319-369; nonveteran_stance_window14614:370-409; candidate:1038-1098,1231-1356,1402-1509.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua` - pool:441-454,542-552; syringe_offense18:2906-2919.
**Native contracts**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/player_abilities.lua` - native identity/slot/resource definitions.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua` - native cooldown/charge/tweak definitions.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/broker_talents.lua` - 273-300: Punk Rage modifiers.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/broker_buff_templates.lua` - 570-754: native active and exit state.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua` - native shield and Scrier variants.
**Existing state:** Existing Resource.observe, native charges/max/regen/pause/modifier, actual buff windows, target/ally and native weapon profile; live pool ownership and actual settlement.

**Required changes after latest-source check:**
- Use per-identity native definition fields from CSV; distinguish cap pressure, observed regeneration/paused cooldown, finite G, replenishing G/talent payment, Scrier native vent and syringe effect.
- Complete actual eligible attack/buff-window comparison for source-proven ranged stance, stealth, rage and other affected families; no universal cooldown or static damage multiplier. Use actual current equipped/return/reload and valid native buff remaining time where supplied.
- For G preserve exact blast/recipient geometry, native effect and reserve rules. Change only specific source-proven omission; reserve pricing must be backed by observed regeneration/talent, not an assumed cooldown.
**Caller changes:** Policy.candidate and Resource helpers; no new owner, use F03 settlement witness for actual activation/consumption and F02 Assail followup.

**Transition invariants:** Forecast benefit not actual effect. One actual native pool and native regeneration mechanism per identity. Native manual/safety veto unchanged.

**Preserve:** Current stance ADS/secondary reload, shield wall vs dome, Syringe/Scrier, friend rock, last shard, direct effects and existing native limits.

**Risk:** Over-spending scarce G, static thresholds replacing native cooldown, double-count buff, valuing unobserved talent.

**Development completion:** Concrete remaining source-proven effect/economy omissions corrected or marked unproved; all family-specific current choices documented in scope, no fabricated tactical rate.

**Future independent acceptance (not executed):** Two fights and quiet interval, cap/paused regen, talent on/off, exact cooldown and resource, actual stance weapon/buff and return, scarce vs renewable G.

### 13. N01-PENANCE - P3 / CONFIRMED_IMPLEMENTATION_GAP
Original requirements: 28, 29, 30. Change class: `production`. Dependencies: F03-SETTLE.

Native build optimization and several progress rules exist. Companion objectives lack direct connection from the existing penance predicate to the exact native order/receipt paths. The Flamethrower stat name says kills but native trigger is unique minion hit; do not implement a kill counter from its name.

**Exact source entries**
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua` - shield_damage_talents:530-560; cryptic_mission_routes:615-670; compute_for_mission:1187-1295; flame talent:461.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_build_optimizer.lua` - search_tree:689-780.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_penance_dynamic_build28.lua` - managed preset:338-404,453-519.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua` - pending/progress:200-303,409-503.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua` - penance_links:200-239.
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetConfigAndContext.lua` - _penance_target_active:34+.
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetHoundSkullState.lua` - _auto_hack_find_target:217; _auto_hack_send:289; _auto_hack_tick:377; request_data_interrogator_hack:505.
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetMedicaeTransactions.lua` - _heal_auto_candidate:335; _auto_heal_tick:401; cancel:261.
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetPurgatorTransactions.lua` - _flame_pick_candidate_body:427; _flame_pick_candidate:663; _auto_flame_tick:711.
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetDoctrineAndCommands.lua` - _auto_f_tick:613+.
**Native contracts**
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua` - 7489-7608: Medicae states, mission/Expedition hack, flame start and unique hit, weapon malfunction; 7172-7205 Punk Rage.
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/achievements/achievement_definitions.lua` - 2261: flame native stat and achievement.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/behavior/nodes/actions/bt_inject_syringe.lua` - 211: native ally help hook.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/behavior/nodes/actions/bt_hack_decode_action.lua` - 137,152: native completed hook.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/behavior/nodes/actions/bt_shoot_flames_action.lua` - 21,90,212-213: unique hit per actual action.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/breed/breed_actions/companion/companion_servo_skull_actions.lua` - 86-87: flame start/unique hit hooks.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/cryptic_buff_templates.lua` - 803,1355: elite ranged weapon malfunction hook.
**Existing state:** Current native applicability/managed opt-in, exact native progress snapshots, pending attempts, existing SmartPet order owners, mission/mode, native ally character state, current companion identity.

**Required changes after latest-source check:**
- Connect existing penance predicate only to native eligible objective: exact hacking stat names cm_habs/cm_raid/lm_cooling/op_train and expedition; use actual native completed hook with current mission/mode/player, not generic hack request or scanner.
- Medicae help must match native hogtied/knocked_down/netted at native help event; keep separate existing heal policy and no unsafe action.
- Flamethrower per native flame start clears counter and unique_minion_hit increments; use exact native observed progress and current action identity, not kill count or forecast target count. Native elite-ranged malfunction hook distinct from a generic attack.
- Connect to Advisor pending/progress readback without fabricating stat writes. Exact talent applicability from native definition and actual build. Preserve shield identities and Punk Rage exit. Do not make all six delegated identities new automation work: only supported objective gaps.
**Caller changes:** Advisor applicability/search/managed preset -> current SmartPet hack/Medicae/Purgator/F owners -> native event/progress -> smart_auto_penance settlement; existing SmartAbilities penance links for F/G.

**Transition invariants:** Only eligible current player/mission/mode/talent and native event. No simulated stat increments. No retry before native effect/progress settles. Manual companion ownership preserved.

**Preserve:** Native managed preset validation/readback, current shield/Punk Rage/Stimm and Volley Fire rules, current SmartPet safe orders.

**Risk:** Treating an order as completed, wrong mission or stat, confusing flame hit vs kill, unsafe companion choice, new competing controller.

**Development completion:** Exact supported native objective families integrated into current controllers with explicit event and readback boundary; unresolved native progress stays unverified.

**Future independent acceptance (not executed):** Eligible/ineligible mission/mode and talent, exact ally states, native unique hit and reset, actual hacking completion, malfunction, wrong owner, native progress and managed opt-out.

### 14. N02-ACCURACY - P3 / CONDITIONAL_NATIVE_EVIDENCE_BOUNDARY
Original requirements: 31. Change class: `production`. Dependencies: R01-CHEM, F03-SETTLE.

Existing exact single hitscan/one-shell/finite hitscan burst/one-round auto path is intentional. Charged, explosive, alternate/unobserved/multiple config and unsupported pellet-burst modes remain excluded. Additional modes only with exact native ammo and attack cardinality.

**Exact source entries**
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/veteran_accuracy_finish.lua` - primary_offer:205-232,282-371; settle_shot:374-405; whole mission/opt-in:417-467.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/ResponsiveTrigger.lua` - native request/stop:140-162,221-312.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua` - native config/resources:266-376,583-605.
**Native contracts**
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua` - 4412-4433: whole_mission_won, difficulty 4, native accuracy and remaining_secondary_ammo=0.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot.lua` - native attack/shot and ammo.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot_pellets.lua` - shell/attack boundary, multi-frame pellet processing.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot_hit_scan.lua` - native fire identity.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot_projectile.lua` - projectile dispatch vs damage receipt.
**Existing state:** Opt-in, mission start-to-finish, current native accuracy margin, ammo deltas, fired/missed stats, exact weapon/action/start/context, ResponsiveTrigger writer.

**Required changes after latest-source check:**
- Preserve default advisory and one intended trigger. Admit a pellet burst only if each native shell debit and native attack/accuracy settlement is provably correlated in one generation; calculate worst-case full burst, include interrupted/partial terminal.
- For selected/alternating configurations, resolve exact native configuration and debit/accuracy observations before admission. Do not admit explosive/charged/projectile or unknown modes without the same proof; no fabricated server hit or damage-based accuracy.
- On inconsistent/late native readback or terminal loss stop and stay advisory; native stat and successful whole-mission completion sole achievement source.
**Caller changes:** Use existing primary_offer/settle_shot and ResponsiveTrigger; update SmartFireCycle only for exact selected config already covered in R01-CHEM.

**Transition invariants:** Explicit opt-in, whole mission, native accuracy threshold and zero ammo, difficulty, success. One request before settlement, exact native ammo and accuracy. No new writer or fabricated hit.

**Preserve:** Supported single/shell/hitscan burst/one-round auto, exact finale/late join/guard gates.

**Risk:** Counting pellets as triggers, crediting predicted hit, wrong pool, automatic spending with uncertain config.

**Development completion:** Only demonstrably correlatable new mode added; exclusions with missing native contract remain explicitly unresolved, not forced complete.

**Future independent acceptance (not executed):** Whole mission win/loss, late join, native accuracy and ammo margin, exact burst/shell terminal/stop, opt-in and one trigger; current native stat.

### 15. S03-BUDGET - P3 / CONFIRMED_IMPLEMENTATION_GAP
Original requirements: 2, 4, 17, 26, 47. Change class: `production`. Dependencies: C02-CONTEXT, M01-POWER, F02-ASSAIL.

Core optional owner resets frame budget and caps at 1 ms; melee creates independent 3 ms plan deadline and Assail rapid/aimed repeat enemy neighbor work. No shared measured 3 ms owner yet.

**Exact source entries**
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatPerformanceBudget.lua` - new, tick:56-76; begin_optional/finish_optional:77-108; queue:18-54,138.
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatRuntimeServices.lua` - budget tick:98.
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatFeatureBridge.lua` - context begin_frame/event drain:272-288.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - plan_budget45:67-95; build_plan:744-756.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua` - build_plan call:196-197.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartPsykerPlanner.lua` - assail_secondary/assail:171-250.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua` - rapid/aimed:1119-1120.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetSelection.lua` - _choose_candidate:700-794; challenger refresh:1119+.
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua` - critical threat and optional continuation decision.
**Existing state:** Existing os.clock CPU token, frame_serial/frame_spent, pressure tier, queued optional jobs, current context frame snapshot; independent melee plan budget and bounded Assail checks.

**Required changes after latest-source check:**
- Use existing Core cooperative owner with same simulation/update identity; establish shared remaining time for optional work instead of a fresh 3 ms window per module. Preserve 3 ms shared objective and existing 1 ms optional cap where appropriate; avoid double counting nested scopes.
- Pass current stop/token into melee optional frontier/search and Assail bounded shortlist/mode comparisons; share neighbor enumeration only in current same snapshot. Aiming optional challenger/value/geometry and Defense optional nonurgent extra evaluation use same remaining budget when they compete.
- Critical input, manual, emergency defense, native settlement/release and mandatory revalidation never starved; current best safe partial result or known existing fallback if optional cap expires. If no valid snapshot, fail closed for offense only.
- Retire shared snapshots on unit/world/action/weapon/clock/context change; do not retain native handles across boundary. Bound queue and preserve existing cancellation.
**Caller changes:** RuntimeServices -> existing PerformanceBudget, FeatureBridge context frame, module optional work via existing budget API or focused extension; no competing scheduler.

**Transition invariants:** Only optional work deferred. Single budget owner; no stale snapshot; no duplicate CPU charge. No claim of measured compliance.

**Preserve:** Emergency/manual/settlement, existing pressure fallback and queue caps, per-mode native damage/cost.

**Risk:** Starving protection, repeated frames resetting same window, nested double count, overcaching native context.

**Development completion:** Shared source-level optional deadline and bounded work, documented owners and fallback. Measurement remains external.

**Future independent acceptance (not executed):** 170 direct benchmark measurements, 20 equal-work, 12 profiles, seven determinism variants; mean/tail, rays/allocs, dense and normal, no defense starvation.

### 16. S01-COMPILER - P4 / REQUIRES_EXTERNAL_EVIDENCE
Original requirements: 42, 43, 45. Change class: `review`. Dependencies: C02-CONTEXT.

Source partition and loader corrections are present. Static reading cannot establish compiled LuaJIT prototype headroom or real native loader behavior.

**Exact source entries**
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua` - partitioned helper table:3585-3626.
- `install/mods/dmf/scripts/mods/dmf/modules/core/io.lua` - 11-12,65-103: BOM/raw read/compile/runtime contract.
- `install/mods/AutoTitleContinue/scripts/mods/AutoTitleContinue/AutoTitleContinue.lua` - 10-42: native splash ownership.
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_03.lua` - 442-468: disable/unload.
- `validation/final_acceptance18.py` - compile_luajit:35-66.
**Native contracts**
- `native_source/Darktide-Source-Code-1.13.4/scripts/game_states/game/state_splash.lua` - native splash lifecycle.
**Existing state:** Existing coordinator partition, loader safe/unsafe modes and callbacks.

**Required changes after latest-source check:**
- Preserve existing partition/loader. Only split new closures if static capture evidence warrants; do not run compiler in development. Record external exact-current prerequisite.
**Caller changes:** Existing loader and module partition, no speculative global redesign.

**Transition invariants:** No executable validation in development.

**Preserve:** BOM, errors, safe/unsafe args/returns, splash exact ownership.

**Risk:** Unnecessary partition or callback removal.

**Development completion:** No unsupported completeness claim; preserve existing correction, track exact-current compile proof.

**Future independent acceptance (not executed):** Real LuaJIT 2.1, 55-upvalue ceiling and loader lifecycle; separately authorized.

### 17. S04-PROD - P4 / CONFIRMED_IMPLEMENTATION_GAP
Original requirements: 48. Change class: `production`. Dependencies: N01-PENANCE.

Two lexical locals in preset builder have no reference beyond definition. Other apparent unused public exports or native callbacks are not proven dead.

**Exact source entries**
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_penance_preset_builder.lua` - remembered_managed_id:232-250; definition_contains:1480-1484.
**Existing state:** Lexical local functions, managed_setting_key, remember_managed_id and active preset persistence.

**Required changes after latest-source check:**
- Recheck actual latest entire lexical scope and kept fixtures; remove only these two whole unused local definitions if still unreferenced.
- Keep public/injected/hook/string-dispatched exports and live assail_soft local. No deletion quota.
**Caller changes:** No caller changes for confirmed lexical locals.

**Transition invariants:** No native behavior or exported compatibility change.

**Preserve:** Preset persistence/readback and all existing functions with actual references.

**Risk:** Deleting bootstrap or externally called interface based on name count.

**Development completion:** Exactly proven dead definitions removed; no other code removed without dependency proof.

**Future independent acceptance (not executed):** Managed preset exact readback and native selection behavior; no change in kept registrations.

### 18. A03-FG - P4 / CONFIRMED_ACCEPTANCE_DEFECT
Original requirements: 14, 19, 20, 29, 50. Change class: `validation`. Dependencies: F03-SETTLE, N01-PENANCE, A02-FIRE, A04-JIT.

All 56 expected route IDs constructed, exact cases registered only for Adamant Stance and Zealot Knives. Six delegated active and inactive placeholder must be separate, four legacy input-contract rows not full-route.

**Exact source entries**
- `validation/current_acceptance18.py` - report:492-498,552,596.
- `validation/harness/direct.py` - inventory:41-72.
- `validation/harness/test_fg16.lua` - 16,119,237+: route adapters/fixtures.
- `validation/evidence_b18/PENDING_SCOPE_143.json` - 56 exact historical rows.
- `validation/FG_LIFECYCLE_143.csv` - historical full route and contract positions.
**Existing state:** Existing direct inventory, case IDs, shared native route adapters, historical lifecycle rows and current registered cases.

**Required changes after latest-source check:**
- For each of 54 missing exact full-route IDs, register existing genuinely equivalent full route via exact receipt or extend current fixture family adapter. No renamed partial fixture can fill missing route.
- Require native admission/start/continuation, exact own release/terminal/cancellation and real resource/effect boundary per F03 and native definition. Preserve both currently registered full-route fixtures.
- Add six delegated routes with actual existing owner; keep inactive placeholder and four contract rows separately; preserve original denominator 56.
**Caller changes:** direct.inventory and existing test_fg16/related fixture families, current report and native witness intake.

**Transition invariants:** Actual reachable full-route fixture or explicit exact proof. No missing route labeled PASS. Historical 56 unchanged; six additional separate.

**Preserve:** Existing native fixture assertions, all 56 IDs and four contract rows; no second harness.

**Risk:** Coverage by action name only, duplicate registration, treating delegated path as SmartAbilities.

**Development completion:** Every required position has exact reachable case or explicit current native proof/evidence boundary; report preserves each status.

**Future independent acceptance (not executed):** Authorized current exact candidate full-route run, actual native/live event where controlled fixture cannot prove effect.

### 19. A05-MATRIX - P4 / CONFIRMED_ACCEPTANCE_DEFECT
Original requirements: 3, 8, 12, 42, 44, 46, 47, 50. Change class: `validation`. Dependencies: A02-FIRE, A04-JIT, A03-FG.

Matrix mapping bypasses field-specific normalized checks when direct PASS exists; native absence forced NOT_VERIFIED; 110 ranged positions without map/proof. Additional report gaps: historical applicable coverage uses all() without explicit expected-key cardinality; benchmark direct+equal are summed; native/live/IO provenance status cannot reflect complete authenticated witnesses.

**Exact source entries**
- `validation/current_acceptance18.py` - main:263-264,316-325; report:456-470,575-612.
- `validation/harness/ranged_scope18.py` - run:75-103,117-138.
- `validation/final_acceptance18.py` - witness_rows:105-145.
- `validation/CURRENT_MATRIX_CASES_143.csv` - 1846 melee,1560 ranged.
- `validation/RELEASE_GATE_143.csv` - 19 historical required gate definitions.
**Existing state:** Exact candidate/receipt identity, normalized/direct raw results, matrix field scenario and absence flag, historical gate dictionary, current bench/equal/profile/SMM inventories, authenticated witness.

**Required changes after latest-source check:**
- Unify exact field-specific direct/resumed normalization; direct PASS cannot bypass ADS/nonroot/special evidence. Preserve Gauntlet ADS example and all original positions.
- Add current-only native absence and provenance intake from independently authenticated exact-source/native proof. Native absence occupies its own disposition, not a fabricated controlled PASS. Unresolved item identities remain unresolved; fill 110 unmapped ranged rows only with correct evidence/case.
- Enforce exact expected historical applicable key set before all(); missing entries cannot vacuously satisfy coverage. Independently validate 170 benchmark and 20 equal-work identities/counts and reject duplicates/substitution; retain 12 profiles and seven variants.
- Allow authenticated complete native/live/memory and IO/SA/provenance witnesses to be represented accurately without treating hashes as provenance or readiness as release. Interpret all unresolved ledger states deliberately, not just literal PARTIAL; do not silently relabel external blockers or suppress their evidence.
- Keep historical-only comparison definitions NOT_EVALUATED_NO_BASELINE and raw evidence; exact candidate gates only.
**Caller changes:** Existing report, current_ranged_executor, ranged_scope18 evaluator, witness_rows and exact current preflight; share A02 distinct observation identity.

**Transition invariants:** Exact field evidence and cardinality, not generic PASS. Missing/invalid/failed/current-only/absence distinct. No Git/historical baseline. No release approval.

**Preserve:** All 19 historical definitions; 1846/1560,2286 fire,56 routes,81 SMM incl40,170/20/12/7, native and memory.

**Risk:** Vacuous PASS or duplicated benchmark; witness ingestion promoting self-authored proof; overwriting old evidence.

**Development completion:** Every row has exact field disposition, proof provenance, expected inventory keys and independent counts; report can represent complete authentic external evidence without inventing it.

**Future independent acceptance (not executed):** Independent exact-current runs and authentication; adversarial direct PASS with missing ADS marker, duplicate/absent benchmark, incomplete scope and native absence, actual live/memory/IO witnesses.

### 20. S04-VALID - P4 / CONFIRMED_DEAD_BINDINGS
Original requirements: 49. Change class: `validation`. Dependencies: A03-FG.

Three unused lexical fixture bindings; one wraps a bootstrap with side effects.

**Exact source entries**
- `validation/harness/test141.lua` - old_script:517.
- `validation/harness/test143.lua` - old_script:1100.
- `validation/harness/test_production143.lua` - harness:4.
**Existing state:** Existing ScriptUnit fixture override and native_bootstrap call.

**Required changes after latest-source check:**
- Remove only unused old_script bindings, preserve actual overrides. Remove unused harness binding while preserving native_bootstrap.lua invocation and order. Recheck latest lexical references before edit.
**Caller changes:** No registration or behavior changes.

**Transition invariants:** Every kept fixture ID, assertion, bootstrap side effect preserved.

**Preserve:** Native setup, case inventory, all historical evidence.

**Risk:** Deleting actual initialization or assertions.

**Development completion:** Only unused bindings removed, no behavior changes.

**Future independent acceptance (not executed):** Later exact current fixture inventory and run, no weakening.

### 21. A01-IDENTITY - P5 / CONFIRMED_PACKAGING_DRIFT
Original requirements: 50. Change class: `packaging`. Dependencies: A05-MATRIX, S04-VALID, S04-PROD, S03-BUDGET.

Computed source, harness and raw install differ from tracked declared fingerprints; 11 manifest entries stale. Native and dependency inventory are separate. Final authorized private packaging only.

**Exact source entries**
- `validation/candidate_identity.json` - tracked metadata.
- `install/MODPACK_VERSION.json` - tracked identity.
- `install/chatgpt-readme-first/MANIFEST_SHA256.txt` - 11 stale entries in this checkpoint.
- `validation/package_current18.py` - stage_checkpoint/finalize:27-111,134-148.
- `validation/current_acceptance18.py` - preflight:213-242.
**Existing state:** Exact frozen final checkout, source marker exclusion, raw install tree, native manifest and harness identities, complete private dependencies.

**Required changes after latest-source check:**
- At final previously authorized private packaging only, use existing packager against actual final checkout; update manifest/version/source marker/harness/native references together. No new competing release archive inside branch; no historical PASS transfer.
- Independently read final bytes/hashes and required dependencies, Simple Assets DLL and load order. Do not invoke executable acceptance or approval.
**Caller changes:** Existing current-only packager and private artifact handoff.

**Transition invariants:** Final frozen identity binds all exact bytes. No code/manifest revert to stale declared hash. No executable validation, no release approval.

**Preserve:** Complete installation, dependencies, native source, independent acceptance infrastructure, original SA DLL and Information Overload.

**Risk:** Packaging wrong checkout or stale manifest; transferring old PASS.

**Development completion:** One complete private B18 package of current source, fresh identities, no release approval.

**Future independent acceptance (not executed):** Independent exact-byte preflight and later separately authorized acceptance.

## 15. Preserved work, remaining evidence boundaries and audit limitations
Preserve Information Overload 1.1.2 CUSTOM_LOCAL_MORTIS REV2, Mortis/history/gallery/backup, original Simple Assets 2.0.1 bytes and DLL/load order, SmartRecoil REVIEWED_NO_CHANGE, completed settings/localization/loader and native identifiers/historical evidence. Preserve Dark Communion and Spillway truthful reviewed phase and unknown ordinal/total. No B19, no functional expansion. AGENTS.md in this checkpoint already contains the commit/push-after-every-coherent-production-change rule and ASCII hyphen rule; verify and preserve permanently rather than create a contradictory duplicate.

- **C03-SHUTDOWN** (REQUIRES_EXTERNAL_EVIDENCE): RuntimeFix2 log/dump is not an input of this second audit. First audit records teardown access violation; cannot independently authenticate the log or attribute crash. Need actual matching console, dump, binary revision/symbols and controlled same-build shutdown evidence.
- **HEAP-OWNER** (REQUIRES_EXTERNAL_EVIDENCE): 55 minute ~1 GiB historical reservation is not retaining-owner evidence. C02 bounded retention is real but no monotonic leak proved. Need exact candidate long session and allocation-owner evidence, no forced GC/heap ceiling.
- **NATIVE-ITEMS** (REQUIRES_EXTERNAL_EVIDENCE): Needle Pistol M3 native template but no authoritative obtainable backend item mapping; Laspistol P1 M2 UI alias needs actual item.weapon_template. Missile Launcher Blitz non-secondary slot preserved.
- **MISSION-ORDER** (EXTERNALLY_BLOCKED): Dark Communion and Spillway complete authoritative order and terminal route unavailable. Keep unknown ordinals/totals; no invented sequence.
- **CURRENT-RUNTIME** (NOT_ATTEMPTED): No executable validation authorized; real LuaJIT 2.1, native/live game, performance, memory and exact private package required later.

**Explicit incompleteness of this static investigation:** Every original requirement and 199 inventory position is individually accounted, and the demonstrated gaps above have source-level work units. The literal action/condition inventories do not fully resolve dynamic table clones, generated native conditional chains, every talent-combination effect or server-side hit/resource outcome. The 56 historical F/G definitions and actual shared route settlement were reviewed; not every per-variant native buff callback and alternate cancellation branch was exhaustively followed through all native engine/BT code. The six delegated production routes have existing owner and native definition, but their complete controller/talent/effect terminal traces remain incomplete; N01 targets exact known objectives, not all delegated functionality. The broader native objective inventory beyond the named companion/F/G/Veteran families, detailed BetterInventory async/catalog retention, all dynamically loaded public interfaces, and exact compiled LuaJIT capture/register limits remain unresolved. The 392 native weapon paths were indexed, 136 inventory templates inspected through direct literal extraction and focused route review; not a full native engine source audit. For 29 ranged contact candidates there is no independently isolated per-mark offensive defect; review only actual native useful action. No claim of complete static equivalence for all 71 marks, no fabricated route success, no claim of measured performance or heap stability. Future work must resolve source-provable gaps on latest branch, while leaving genuinely unavailable native/runtime evidence explicit. Where complete source resolution is not achieved, this report and CSV say so rather than classify a missing receipt as missing code.

**Handoff:** update original ledger and WORK_STATE after each coherent production change, commit, immediately push before next. Keep validation infrastructure separate. No validation before/after commit/push. Final private current B18 candidate including installation/dependencies/pinned native/independent acceptance infrastructure only under previously authorized packaging exception. Release not approved. Use the companion authoritative Codex continuation and JSON; do not repeat already-completed source fixes.

