# SmartTide B18 0412-02 independent implementation audit

Static source review of the supplied development snapshot. The audit inspected the production install, pinned native Lua, ledger, selected fixtures and current-only acceptance path. Evidence from the attached console is identified by its own build. Candidate code, fixtures, validators and executables were left unrun. The extracted candidate was read only. The branch and release status remain outside this audit.

## A. Inspected identity

| Item | Observed value |
|---|---|
| Input | `SmartTide-smartfamily-143-b18-0412-02.zip`, 27,947 regular files and 2,180 directory entries |
| Archive SHA-256 | `22a8dfc0f35ae99295d2bf9e3ca8f6f84207a9c8f2153ba16aeb09725739934e` |
| ZIP comment | `f4d835a691fd1af0cab84dc1f881fe127236c8c5`, recorded from the ZIP as supplied |
| Declared branch and build | `smartfamily-143-b18`, `R9_SMM_143_FIX_B18` |
| Declared source commit | `e38f8d5070a3b247d78d2f3a222b47f6ad519412`, `SOURCE_BEFORE_IDENTITY_COMMIT` |
| Computed canonical install/mods SHA-256 | `ef2ae1a193d43c48b8bbca940a179e027a05eb92ba25c9ccc00487b783785356` |
| Declared canonical source SHA-256 | `f90f2e94201f51a15bdd39747b62a0f5b490bff35f156aaeb857b3eae334705b` |
| Computed harness SHA-256 | `107c2950e6be607f44795a1c557b543c2236d98e95521d50f77fc8d01d84a5ea` |
| Declared harness SHA-256 | `db46a37b83eb699a3a2842e31e62dc1f0fcd3c298e9f5a6f534dc82679214dac` |
| Computed raw install tree SHA-256 | `ac645129a31e7e4148c6cd97cd0e98228a1d0be4a01eae5106f59c1772eacf2d` |
| Declared raw install tree SHA-256 | `694ac712fea25b79386077fcbce47cc71901d27bad6fa54079ccc60fe80d3647` |
| Pinned native manifest | `9099a94a27b56a348fbac4c7e70ed88d83edda6f1743e1ea1d630819a5b05855`, all 10,556 path and digest pairs match the embedded manifest |
| Simple Assets | 40 files, 19 Lua files, 6,537,976-byte original DLL. All file hashes match the declared dependency inventory. Load order places it immediately before Information Overload. |
| Separate console build | `R9_SMM_143_FIX_B18_RUNTIMEFIX2`, reported source `e07666dd602a754ba17892277797160483c120e9c598da372f7e20ed16bf2bd1` |

Source, install and harness hashes were calculated by an independent data-reading script using the file inputs and ordering documented by `validation/finalize_installer18.py:24-39`, `validation/current_acceptance18.py:10-16,73-80` and `validation/harness/paired_b18.py:29-36`. The inputs include the line-2 exclusion for the BetterInventory source marker. The ZIP comment and the declared commit are archive metadata. Commit ancestry remains unverified. See **A01** for the packaging consequence.

The directly read scope inputs were `AGENTS.md`, `README.md`, `validation/WORK_STATE.md`, `validation/CURRENT_SCOPE_143.json`, `validation/STATUS.md`, `validation/RUN_OFFLINE.md`, `validation/LIVE_TEST_PLAN.md`, `validation/candidate_identity.json` and `install/MODPACK_VERSION.json`. Repository-relative paths below refer to the supplied ZIP. The path prefixes in this table apply throughout.

| Module or prefix | Exact repository directory |
|---|---|
| Core | `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/` |
| Defense | `install/mods/SmartDefense/scripts/mods/SmartDefense/` |
| Melee | `install/mods/SmartMelee/scripts/mods/SmartMelee/` |
| Aiming | `install/mods/SmartAiming/scripts/mods/SmartAiming/` |
| Abilities | `install/mods/SmartAbilities/scripts/mods/SmartAbilities/` |
| Penances | `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/` |
| Puzzle | `install/mods/SmartPuzzleSolver/scripts/mods/SmartPuzzleSolver/` |
| Matchmaking | `install/mods/SmartMatchmaking/scripts/mods/SmartMatchmaking/` |
| Native | `native_source/Darktide-Source-Code-1.13.4/` |

## B. Executive findings

1. **Production ownership**

   the ranged-special controller keeps an exact owned hold during ordinary cancellation. The hard physical takeover branch can still discard it before a native transition is known, which exposes the shield-pistol's native false-HOLD chain (**C01**). SmartAiming also reads a cached targeting extension's physics world using only matching cached unit identity. The selection bypasses current registration and world checks (**C02**).
2. **Planner quality**

   the production melee planner already chooses and commits legal roots and continuations. The meaningful gaps are route-specific powered-resource projections and the narrow Dual Shivs comparison (**M01-M02**). Ranged alternate-shell scoring and adaptive Staff planning already exist. Offensive non-shell special valuation is narrower than the native mode inventory (**R01-R02**).
3. **F/G**

   all 56 historical coordinator route IDs are present and match the current full-route inventory. Six additional native identities are delegated and one skull placeholder is inactive. Exact production release/debit checks exist for several important families. The generic settlement path still permits a weaker completion condition in some routes. Assail has a specific bounded target-selection defect and an overoptimistic reserve projection (**F01-F03**).
4. **Acceptance**

   repair the distinct fire-observation accounting, LuaJIT prerequisite and current native absence ingestion. The current report names 56 F/G cases but registers only two of those exact full-route case IDs. Production intake and source development can proceed using this snapshot's bytes. Final private packaging needs fresh identity metadata (**A01-A05**).
5. **Reviewed prior corrections**

   source fixes for all three classes of historical fixture exceptions, the six ranged receipt cases, two camera follow-ups and ten SmartMatchmaking cases are present. They still require exact-candidate evidence. Dark Communion and Spillway remain externally blocked for full route numbering.

## C. Independent accounting of all 50 groups

The ledger in `validation/CURRENT_SCOPE_143.json` has 13 implemented awaiting validation, 34 partial, two externally blocked and one reviewed with no change. Full independent labels used below are `IMPLEMENTED_AWAITING_VALIDATION`, `PARTIAL_IMPLEMENTATION`, `ACCEPTANCE_INFRASTRUCTURE_INCOMPLETE`, `REVIEWED_NO_CHANGE`, `EXTERNALLY_BLOCKED` and `INSUFFICIENT_SOURCE_EVIDENCE`. The table records the classification delta and a code basis or evidence boundary for every row. Runtime PASS is outside the meaning of the implementation status.

| ID | Requirement | Existing ledger | Independent classification | Basis |
|---:|---|---|---|---|
| 01 | Complete native melee profiles | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | M01. Legal roots and 71 marks exist. Class-specific resource/action projection coverage is incomplete. |
| 02 | Complete melee combo quality | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | M01-M02. The beam chooses legal tempo and exact contacts. Several powered continuations and ordinary-versus-throw comparisons lack native value modeling. |
| 03 | Complete native ranged profiles | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | R01, A02, A05. Native fire graph and weapon registry exist. Specialized mode coverage is incomplete and two item assignments need external evidence. |
| 04 | Smart weapon-aware target priorities | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | R01. Current fire configuration, armor, falloff, close threats and disabler handling are active. Offensive non-shell opportunity remains outside the complete comparison. |
| 05 | Better melee target acquisition | `PARTIAL` | `IMPLEMENTED_AWAITING_VALIDATION` | M01. SmartMeleeWeaponCatalog.lua:146+, SmartMeleeTargetGeometry.lua:89-170 and SmartMeleePlanLifecycle.lua:307-323 provide legal sweep-aware frontier, committed owner and follow-up checks. Remaining specialist route quality belongs to rows 1, 2 and 9. |
| 06 | Weakspot and spread-aware aiming | `IMPLEMENTED_AWAITING_VALIDATION` | `IMPLEMENTED_AWAITING_VALIDATION` | SmartAimingTargetEvaluation.lua:306+, SmartAimingZonePolicy.lua:37-111 and SmartAimingDamageAndWeakspots.lua supply native candidate-zone and spread-aware evaluation. Observe weapon/fire-mode outcomes. |
| 07 | Native full-auto continuity | `IMPLEMENTED_AWAITING_VALIDATION` | `IMPLEMENTED_AWAITING_VALIDATION` | P0 table and R01. Matching receipt and continuation flow are present. A02 is proof accounting rather than a failure of native cadence. |
| 08 | Ranged special quality | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | R01. Native defensive routes and alternate shells are real. Offensive non-shell special/ordinary value coverage remains open. |
| 09 | Melee special quality | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | M01-M02. Direct special, activation, persistent modes and exact geometry are implemented. The native-powered and Dual Shivs comparison gaps remain. |
| 10 | Persistent special and stance state | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | M01. Arc, warp/impact and activation-count state are modeled. Other powered state transitions remain only partly projected across actions. |
| 11 | Transonic Blades | `IMPLEMENTED_AWAITING_VALIDATION` | `IMPLEMENTED_AWAITING_VALIDATION` | M01, Transonic subsection. Native mode graph and explicit mode-toggles are in use. Need live timing and transition/return comparisons. |
| 12 | Arc Maul and other powered families | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | M01. Arc Maul native per-sweep and shout balance is supported. Shield-charge, Force Greatsword, and charging/debit combinations still need exact cross-action representation. |
| 13 | Dual Shivs | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | M02. Both marks have admitted native throws and a one-hit alternative. Missing exact ordinary nonlethal comparison and external client attribution. |
| 14 | All F/G activation policies | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | F01-F03, A03 and F/G appendix. All 56 registry routes and six delegated IDs are accounted. Native effect/terminal contracts vary in completeness. |
| 15 | Excessively restrictive F/G conditions | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | F01-F02. Broad admission improvements already exist. Assail occluded nearest candidate can suppress a legal group opportunity. |
| 16 | Proactive regenerating-F economy | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | F01. Native regenerating readiness carries across fights. Several kinds still lack an exact current effect/weapon window value. |
| 17 | Conservative G economy | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | F01-F02. Finite, replenishing and talent-dependent pools are distinguished. Follow-up Assail ranking uses more shards than its reserve permits. |
| 18 | Ability-effect synergy | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | F01-F02. Shot and melee alternatives, native Psyker cost and shield placement exist. Broader effect synergy and actual native retarget valuation are incomplete. |
| 19 | Grenade release reliability | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | F03. Committed anchor, hold, actual release and cancellation exist. Dedicated native release and cost rules must cover remaining item variants consistently. |
| 20 | F/G transaction settlement | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | F03. Same-pool spend is implemented and several item routes have exact proof. Generic observe can complete with a weaker action-only terminal. |
| 21 | SmartDefense | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | C01 and section E. Exact guard/dodge ownership is implemented in several paths. Hard takeover cancellation of a native special remains unsafe at the input boundary. |
| 22 | Attack over Defense | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | C01 and section E. Final sweep overlap and incoming protection remain. Some handoffs still drop the owned hold before native protection or cancellation acts. |
| 23 | Useful offensive availability | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | C01, R02. Existing melee/Staff recovery and unconfirmed dodge rollback are present. Hard takeover can briefly leave a native special without its cancellation owner. |
| 24 | Melee and ranged input arbitration | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | C01 and section E. Melee/ranged arbitrate through the existing writer. A physical hard-input branch still bypasses exact owned-hold terminal. |
| 25 | Manual mission-object attacks | `IMPLEMENTED_AWAITING_VALIDATION` | `IMPLEMENTED_AWAITING_VALIDATION` | Melee SmartMeleeTrigger.lua:498+ and Aiming SmartAimingWeaponAndVisibility.lua:542-576 support native manual mission-object handling. Shared native context issue tracked in 44. |
| 26 | Adaptive Staff behavior | `PARTIAL` | `IMPLEMENTED_AWAITING_VALIDATION` | R02. Legal charge and cost comparisons, primary recovery and manual/defense handoff exist for supported Staff snapshots. No new missing adaptive route was isolated. Remaining comparative evidence belongs to acceptance. |
| 27 | Equipment and camera ownership | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | C01-C02 and section E. Existing physical and native wield bridge is present. Native context invalidation and owned special handoff still have a concrete lifetime/ownership gap. |
| 28 | Smart Penances talent-tree quality | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | N01. Native dependency and bounded managed optimization are real. Exact companion/mission objective links remain incomplete. |
| 29 | Active F/G penance progression | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | F03, N01. Current shield, Stimm Field and Punk Rage effect windows exist. Exact progress/cast settlement for other applicable abilities remains open. |
| 30 | Other active penance progression | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | N01. Actual stat-specific Volley Fire behavior exists. Cryptic companion and mission-specific eligible receipt integration remains incomplete. |
| 31 | Veteran Make Every Shot Count | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | N02. Exact single, shell, finite hitscan burst and supported automatic stop routes exist. More general pellet bursts/multi-config need a native correlatable settlement path before admission. |
| 32 | SmartMatchmaking complete mission inventory | `IMPLEMENTED_AWAITING_VALIDATION` | `IMPLEMENTED_AWAITING_VALIDATION` | Section J. Production catalog has 22 numbered routes, reviewed routes and variable/excluded categories. No additional authoritative route was identified. |
| 33 | Verified numbered mission routes | `IMPLEMENTED_AWAITING_VALIDATION` | `IMPLEMENTED_AWAITING_VALIDATION` | P0 table and section J. Reviewed source and oracle retain ordinals through known overlap. New replays required. |
| 34 | Dark Communion | `EXTERNALLY_BLOCKED` | `EXTERNALLY_BLOCKED` | Section J. Native objective IDs exist. Full Dark Communion flow order remains unavailable. |
| 35 | Spillway | `EXTERNALLY_BLOCKED` | `EXTERNALLY_BLOCKED` | Section J. Decoder/demolition and boss phases exist. Spillway branch and extraction order remain externally unresolved. |
| 36 | Lost-stage handling | `IMPLEMENTED_AWAITING_VALIDATION` | `IMPLEMENTED_AWAITING_VALIDATION` | P0 table and section J. Native reset group, empty-set retention and stage invalidation exist. Need a matching native event and replay. |
| 37 | Hotjoin and reconnect | `IMPLEMENTED_AWAITING_VALIDATION` | `IMPLEMENTED_AWAITING_VALIDATION` | Section J. Hotjoin synchronization and replacement manager identity are checked. Requires current reconnect observation. |
| 38 | SmartRecoil | `REVIEWED_NO_CHANGE` | `REVIEWED_NO_CHANGE` | SmartRecoil.lua:16+, is_rcs_owner_active, and existing module installation. No defect demonstrated in that review scope. |
| 39 | SmartMelee settings | `IMPLEMENTED_AWAITING_VALIDATION` | `IMPLEMENTED_AWAITING_VALIDATION` | SmartMelee_data.lua:19-23 and SmartMelee.lua:125-154 preserve profile and saved Custom, independent speeds and the 0.1-degree boundary. |
| 40 | Project-owned localization | `IMPLEMENTED_AWAITING_VALIDATION` | `IMPLEMENTED_AWAITING_VALIDATION` | SmartMelee_localization.lua:9-23 and Info Overload Polish overrides match the shipped options in the reviewed paths. Live settings verification pending. |
| 41 | ASCII formatting | `IMPLEMENTED_AWAITING_VALIDATION` | `IMPLEMENTED_AWAITING_VALIDATION` | Scoped project-owned settings/localization scan found no disallowed dash variants in the reviewed data files. SmartMatchmaking.lua:548-555 preserves ASCII formatting for the generated label. |
| 42 | LuaJIT compatibility | `PARTIAL` | `INSUFFICIENT_SOURCE_EVIDENCE` | S01 and A04. Coordinator partition exists and the real LuaJIT requirement is correctly explicit. Exact current whole-install headroom cannot be established from the available source receipts. |
| 43 | DMF loader safety | `IMPLEMENTED_AWAITING_VALIDATION` | `IMPLEMENTED_AWAITING_VALIDATION` | S01. DMF optional BOM and compile/runtime contract are present. Native current loader behavior still needs witnessing. |
| 44 | Native engine safety | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | C02-C03 and section E. Scanner tuple repair is present. SmartAiming still permits a cached resource to bypass registration/world checks. RuntimeFix2 crash attribution remains open. |
| 45 | Callback lifecycle | `IMPLEMENTED_AWAITING_VALIDATION` | `PARTIAL_IMPLEMENTATION` | S01-S02. Splash ownership cleanup is present. Targeting extension retirement was not carried through the disable/reset boundary. |
| 46 | Lua heap and memory stability | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | S02. Demonstrable bounded cached-owner retention across disable. Historical heap owner and present long-session outcome remain externally unverified. |
| 47 | Performance preservation | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | S03. Existing independent optional cap, melee planner deadline and Assail mode scans do not yet establish a shared 3 ms owner. |
| 48 | Actual production dead-code removal | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | S04. Two removable lexical production helpers are confirmed. Keep the existing removals and do targeted cleanup after functional changes. |
| 49 | Actual validation dead-code removal | `PARTIAL` | `PARTIAL_IMPLEMENTATION` | S04. Three dead fixture bindings can be retired independently of native bootstrap and fixture behavior. |
| 50 | Complete final acceptance readiness | `PARTIAL` | `ACCEPTANCE_INFRASTRUCTURE_INCOMPLETE` | A01-A05. Current-only path exists. Exact-byte preflight, fire cardinality, F/G route coverage, prerequisites and native proof intake still block complete acceptance. |

Independent totals

- `PARTIAL_IMPLEMENTATION` 31
- `IMPLEMENTED_AWAITING_VALIDATION` 14
- `EXTERNALLY_BLOCKED` 2
- `REVIEWED_NO_CHANGE` 1
- `INSUFFICIENT_SOURCE_EVIDENCE` 1
- `ACCEPTANCE_INFRASTRUCTURE_INCOMPLETE` 1

## D. P0 historical corrections and current defects

The external `0312-04` counts (14 errors, 8 assertion failures, 10 SmartMatchmaking failures) are historical. The checkpoint changelog names the affected cases and this audit inspected the following production and fixture paths. Neither historical fixture status nor the saved optimized results transfer to the calculated source hash in section A.

| Historical issue | Current source and remaining evidence |
|---|---|
| Six grenade fixture dependency errors | `validation/harness/test_fg16.lua:237-276`, `grenade_aim_source`, extracts the actual `grenade_aim_owned18` closure and its dependencies. Production predicate in Abilities `SmartAbilitiesActionCoordinator.lua:1268-1289` ties aim to the selected native action and clock. The scoped fixtures retain previous-weapon, quick-wield, generation, no-restore, camera and admitted-location checks. |
| Four Staff clone errors | `validation/harness/staff_equipment18.lua:5-43` keeps separate native conditions and has a cloned new axe action table. The live Staff slot reference stays in its own condition. `validation/harness/direct.py:45-56` routes all four override cases through `staff_override18.lua`. A global claim that all clone call sites are safe still requires exact toolchain evidence. |
| Four melee special fixture dependency errors | `validation/harness/test141.lua:986-1008` and `test143.lua:3283-3305` load `SmartMeleeSpecialSemantics` before the planner in the weak/high-value special cases. Keep both value assertions. |
| Six ranged conflict and cadence assertions | `validation/harness/test_production143.lua:303-442` supplies native before/after action receipt fields. Aiming `SmartAimingTriggerAndLedger.lua:69-84` matches handler, player, action component, context and start. `ResponsiveTrigger.lua:221-312` handles pending/single/burst/auto lifecycle. Controlled fixtures can verify arbitration. Game receipts are still required for cadence and release. |
| Two melee camera follow-ups | `validation/harness/camera_generation18.lua:60-103` and `test_production143.lua:1246-1305` exercise generation or real guard, then introduce the replacement target in the fixture's health model. Keep the guard and new-generation assertions. |
| Ten SmartMatchmaking cases | `validation/harness/test_smm143.lua:204-237,418-429` retains three exact known-stage overlaps, six reviewed `?/?` displays, and native global reset group 1. Native `scripts/extension_systems/mission_objective/mission_objective_system.lua` stores objectives per group. Frozen replay data remains in `smm_trace143.lua`. The corrected assertions still need a new replay run. |

### C01 - A physical takeover can drop an owned ranged-special hold

- **Requirement / priority / confidence**

   21-24 and 27. P0. High for the source path and native input semantics. Live frequency remains unknown.
- **Production**

   Core `SmartCombatInputAndLifecycle_02.lua:40-90,439-484,1113-1200`, `ranged_push_owned25`, `_cancel_ranged_push25`, `parse_input140`. Core `SmartCombatInputAndLifecycle_01.lua:5-35`, `_is_hard_user_override`, includes reload, interact, ability and equipment inputs. Defense `SmartDefenseCombatDecisions.lua:1853-1958`, `_ranged_special_timing25`.
- **Native contract**

   `scripts/settings/equipment/weapon_templates/shotpistol_shield/shotpistol_shield_p1_m1.lua:188-213,1008-1025` defines light/heavy bash from native false `weapon_extra_hold`. `scripts/utilities/action/action_handler.lua:266-316` starts the actual chain and stamps the raw input and context.
- **Behavior and cause**

   expiry, UI and failed route preflight have an exact cancellation path that keeps a confirmed windup hold. The physical branch changes the intent epoch, clears the ranged-special state and returns. Reload or interact can reach this branch without an observed native unwield or other interruption. With the cache's physical special hold false, native input sees the hold drop even when the windup still owns that parser frame. A native chain can then interpret it as a valid offensive follow-up.
- **Change and dependencies**

   capture the exact current windup before advancing the offensive epoch. Preserve only its existing cancellation hold through the currently owned handler/template/slot/action generation while the physical input is delivered unchanged. Retire on real interruption, equipment transition, actual physical special takeover or invalid context. Use the existing Core writer, native cancel and movement paths. Uncommitted requests should retire immediately. Never replay a physical command or extend the hold of a different generation.
- **Expected result and completion**

   an expired or aborted synthetic request creates zero unintended bash releases during reload, interact, ability or dodge handoff. A real wield, native cancel or player-owned special still proceeds. The old owner becomes unavailable immediately on genuine invalidation.
- **Regression and external evidence**

   risk of retaining a hold through legitimate physical special or disabling emergency movement. Exercise both light and heavy timings, same-frame and rejected physical input, native auto-dodge, ability equip/return, and compare the raw hold, context and terminal receipt. Preserve existing Core manual and protection tests.

### C02 - Cached SmartAiming targeting extension lacks a current world check

- **Requirement / priority / confidence**

   27, 44-46. P0. High for the stale access path in source. Medium for whether a particular gameplay transition reaches it.
- **Production**

   Aiming `SmartAimingConfigurationAndContext.lua:316-376`, `_capture_smart_targeting`, `_direct_local_context`, `_stock_targeting_context`. Aiming `SmartAimingWeaponAndVisibility.lua:522-576,623-638,667-705`, `_physics_world` and ray consumers. Melee `SmartMeleeTrigger.lua:498-499` reaches `smartmelee_manual_surface18` from physical input. Aiming `SmartAimingRuntimeAndLifecycle.lua:129-185,1272-1338,1365-1387` clears the cached targeting owner on gameplay exit. Disable, unload and general reset have no equivalent clear of those three references.
- **Native contract**

   `scripts/extension_systems/smart_targeting/player_unit_smart_targeting_extension.lua:13-49,66-105` creates the physics and component references for the native extension's init context. `scripts/foundation/managers/world/world_manager.lua:69-106` releases the world and deletes registrations. `scripts/game_states/game/state_gameplay.lua:79-88` deletes its native substate on exit.
- **Behavior and cause**

   the cached extension and cached unit can continue to agree with each other after the registration used to create them has changed. `_physics_world` returns the cached handle from that match, before consulting the world manager. Rays and other readers can under those conditions use the retired world or target extension. A Lua-protected call handles Lua errors and provides no native handle-lifetime guarantee. The reviewed source does not establish that this path caused the console crash.
- **Change and dependencies**

   refresh the current local targeting extension from the authoritative current owner, or prove the cached extension still belongs to that unit and gameplay/world generation at acquisition. Make cross-callback consumers fail closed when that proof is missing. Invalidate the three cached references together on owner loss, disable, unload, reconnect and relevant world change. Keep the stock fixed-update fallback for valid Psykhanium context, where the global `ALIVE` sample can lag.
- **Expected result and completion**

   an old extension, raycast object or world is unreachable from new input, camera, Staff, Plasma, and manual-object callbacks after retirement. Current-generation valid native usage still works. Use the current owner path for resets and preserve all existing exact trigger/hold release guards.
- **Regression and external evidence**

   exercise late registration, missing/replaced target system and world, spectator/no local unit, live Psykhanium, and disable/re-enable; compare unchanged normal rays and no retired generation calls. Runtime crash attribution needs separate evidence.

## E. P1 shared combat and native safety

| Path | Existing transaction and boundary |
|---|---|
| Dodge | Defense `SmartDefenseCombatDecisions.lua:2535-2615` correlates the emitted fixed edge to a fresh native `dodging` state with matching unit, epoch and simulation. Slides, lunges and vaults fail the state check. Core `SmartCombatInputAndLifecycle_02.lua:439-455,1460-1489` separates physical input using the existing GET marker and clears unconfirmed cooldown. Because the GET marker is time-window based, require a same-frame physical/synthetic overlap witness before declaring exact attribution in that path. Native `scripts/extension_systems/character_state_machine/character_states/player_character_state_dodging.lua` supplies the state transition. |
| Guard entry and release | Core `SmartCombatInputArbitration.lua:33-109` binds hold, handler, unit, action start/input and context. Defense `SmartDefenseCombatDecisions.lua:4134-4190,4217-4300` keeps guard for unresolved/live threats and requires a fresh physical false RMB plus distinct clear scans before early release. Preserve the normal reservation when a scan drops the original unit. Retiring a guard watch and proving native protection remain separate outcomes. |
| Finish without weakening defense | Defense `SmartDefenseCombatDecisions.lua:1575-1639` checks the current swing and last overlap + fixed-step, chain time, impact window, other threats and proven blockability. Core `SmartCombatThreatEvidence_02.lua:12-40` governs fresh physical RMB data. Native `scripts/extension_systems/weapon/actions/action_sweep.lua` owns the final overlap. The aggressive use case is earlier lawful resumption after actual protection or invalidation. Retain the current protection on missing geometry and concurrent threats. |
| Ranged and F/G equipment ownership | Aiming `SmartAimingWeaponSwitch.lua:19-103`, `SmartAimingTriggerAndLedger.lua:922-956` and `SmartAimingRuntimeAndLifecycle.lua` recognize physical wield or live wield/unwield, retire current fire owners and suspend aiming. Only a physical equipment edge can inherit a valid native charge hold. Abilities `SmartAbilitiesActionCoordinator.lua:3142-3155` retains an explicit return transaction. C01 remains the shared exception across hard interruption and ongoing special holds. |
| Core and Defense world use | Core `SmartCombatThreatEvidence_01.lua:320-403` reacquires `level_world` within cover/sniper queries. Defense `SmartDefenseCombatDecisions.lua:2019-2055,2262-2303` uses current collision/defense geometry. Check ownership before invoking Actor or Unit on data outside the immediate query. No queued stale world was demonstrated along these paths. |
| Melee and Abilities world use | Melee `SmartMeleeTargetGeometry.lua:438-484` bounds geometry work, and `SmartMeleeDualShivsThrow.lua:165-185` resolves a current world then consumes the closest ray's fifth result as Actor. Abilities `SmartAbilitiesActionCoordinator.lua:842-851,1373-1391,1544-1563` resolves the current world and checks first contact. The code review established an immediate query path. Keep the native filter/tuple and require exact action/window ownership for later writes. |
| Projectile and hit values | Aiming `SmartProjectileIntercept.lua:88-105,366-387` rejects malformed hit records and checks Actor-to-unit mapping. `SmartAimingWeaponAndVisibility.lua:686-705` consumes all-hit tuple fields and skips the player's actors before HitZone. Some paths only require a numeric distance or non-nil userdata. A finite-distance check can fail closed on malformed tuples. That change cannot validate the lifetime of a retired world. |
| Scanner | Puzzle `SmartPuzzleSolver.lua:150-181,260-267,334-369,395-454` already reads closest distance #3 and all-hit Actor #4 and uses weak retirement sets for exact zone/interactor owners plus state/disable/unload cleanup. Native `scripts/utilities/scanning.lua:69-111` and `scripts/extension_systems/interaction/interactor_extension.lua:21-32,433-471` corroborate the tuple and init ownership. `ScannerOverlay.lua:24-39,39-104` clears its current tracked targets. No second closest-normal-to-Actor defect was found. Witness release after interactor or world invalidation, with the full module still present. |

### C03 - Separate RuntimeFix2 shutdown incident

- **Requirement / priority / confidence**

   44-46. P0 diagnostic evidence. High for shutdown classification and low for assignment to a particular module or native API.
- **Log**

   `console-2026-12-04-05.54.37-8771680a-c793-4fd9-ac6f-d1e1d6aeb0f7.log`, SHA-256 `27f080f7f896decab81175ca1bb001e58e0c1ceb6a8d95509e0745fb111e7732`. Build marker at 1016, scanner runtime marker at 1287. On 4 December 2026 in Warsaw, Lua requested exit at 07:03:51.554 (3271). ODIN unload was logged at 07:03:51.624 (3272) and DMF unload at 07:03:51.723 (3307). Renderer and allocation teardown warnings followed (3317-3346). The main thread logged native `0xc0000005` at 07:03:56.817 (3349-3352, 3453-3458).
- **Attribution**

   engine revision `d8a1132565cafd95d51ea776dbc8ee82c1b88a69`, game `1.13.0-b819406`, first engine RVA `0x7872c3`. Textual stack labels and adjacent D3D12 warnings do not identify an owning mod, allocator, physics call, or root cause. The sample lasts roughly 9m19s and its combat summaries report zero activity for the cited melee and F/G paths. The similarly named 26-minute historical sample in `validation/evidence_b18/B18_4_RUNTIME_OBSERVATIONS.md` is a different observation.
- **Next evidence**

   keep the existing dump referenced at log line 3506, match binary and symbols to the engine revision and inspect the failing instruction and loaded modules. Later authorized runtime work should compare same-build shutdown, gameplay teardown and unmodded shutdown. No production change follows solely from this log.

## F. P2 SmartMelee

The reconstructed planner path is `SmartMeleeWeaponCatalog.lua:146+` legal root probe -> `SmartMeleeTargetGeometry.lua:89-170` context-bound target frontier -> `SmartMeleePlanLifecycle.lua:196-197` and `SmartMeleeCombatPlanner.lua:509-756` -> `SmartMeleeDecisionEngine.lua:772+` -> action executor/owned parser. The beam compares contact timing, armor, damage and multiple targets and preserves route input identity through execution. Available graph routes are more numerous than the specialist lanes that receive a complete effect/resource comparison. The acceptance input has 71 distinct melee marks with 26 fields each. An independent set comparison of the matrix, native `scripts/settings/equipment/weapon_templates/weapon_templates.lua` and `scripts/settings/ui/ui_weapon_pattern_settings.lua` found 203 registered templates and a direct native player-item name for every melee mark. The 65 ranged marks all exist in the registry, with 63 direct ranged player-item names. The remaining two and the UI-only Laspistol alias are described in R01. Source matrices and legal roots do not themselves prove every route was taken in the game.

### M01 - Powered-resource projection covers specific contact classes

- **Requirement / priority / confidence**

   1, 2, 5, 9, 10, 11, 12. P2. High for current coverage and omissions. Medium for the practical ranking impact on each mark.
- **Production**

   Melee `SmartMeleeSpecialSemantics.lua:6-49,51-125`, `native_contact_activations` and `special_behavior`; `SmartMeleeCombatPlanner.lua:563-650`, `build_plan`; `SmartMeleeDecisionEngine.lua:815-821,980-982,1054-1064`, `Engine.choose`.
- **Native contract**

   `scripts/extension_systems/weapon/special_classes/weapon_special_hit_charges.lua`, `weapon_special_deactivate_after_num_activations.lua`, `weapon_special_warp_charged_attacks.lua`, `weapon_special_explode_on_impact.lua`, `weapon_special_block_charges.lua:30-82`, `weapon_special_charging.lua`, `weapon_special_kill_count_charges.lua:33-57,121-136` in the same directory. Arc Maul `scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p3_m1.lua:2155,2219-2220` has the same cost for a damaging sweep and powered shout in this native revision. Shield power-mauls `power_maul_shields/powermaul_shield_p1_m1.lua:1345` and `powermaul_shield_p1_m2.lua:1554` use block charges. The two `force_swords_2h/forcesword_2h_p1_m{1,2}.lua` use kill-count charges, and the two `power_swords_2h/powersword_2h_p1_m{1,2}.lua` use charging. These paths are under the native weapon templates directory.
- **Behavior and cause**

   Shovels, charged Force Sword variants and explosive mauls get one qualifying sweep. Arc gets an observed balance and native debit. Deactivate-after-N gets the live count and a renewed expiry at contact. Other classes return no contact counter through this function. The engine allows a powered branch with nil contact state. The planner already has dedicated Power Sword and Force Greatsword gates, so this is a comparison/projection gap across later actions with different resource events, rather than a missing activation for each mark.
- **Change and dependencies**

   extend the existing projected state only for supported per-action transitions. Preserve the actual shield charge source and debit, charging actions and legal discharge, and the Force Greatsword wave primer, contact or deactivation route. A future kill or block may contribute value as a forecast, while the actual subsequent cast must wait for native receipt before spending that credit. Keep action, slot and generation admission in place. Compare within the same evaluated target frontier and budget.
- **Transonic**

   the native combined template `scripts/settings/equipment/weapon_templates/transonic_sword_transonic_knife/transonic_sword_transonic_knife_p1_m1.lua:3160` uses `WeaponSpecialActivateToggle`. `special_behavior` detects its stance action despite parry animation names. The planner uses actual mode-specific L/H graph and existing transition cost. A target change by itself supplies no missing ownership change. Row 11 stays implementation-complete pending live transition and return evidence.
- **Completion / external**

   test exact supported alternatives of the same mark and threat, one-hit versus persistent activation, shield partial charge, charge cancelled before launch, wave timing, Arc sweep/shout exhaustion, target replacement and passing legal control back to defense. Regression risk is mispricing a real persistent mode as a one-hit activation or pretending that an unobserved contact charged it.

### M02 - Dual Shivs compare only a narrow melee alternative

- **Requirement / priority / confidence**

   2, 9, 13. P2. High.
- **Production**

   Melee `SmartMeleeDualShivsThrow.lua:173-204,286-302,369-390`, `clear_los` and `yield_to_melee`; `SmartMeleePlanLifecycle.lua:288-305`, `reachable_melee_finish`.
- **Native contract**

   `scripts/settings/equipment/weapon_templates/dual_shivs/dual_shivs_p1_m1.lua:1483` and `dual_shivs_p1_m2.lua:1562` use kill-count charges and native projectile actions. `scripts/extension_systems/weapon/actions/action_shoot_projectile.lua` owns projectile dispatch. Core `SmartDamageEvidence44.lua:install_hooks` consumes native local and RPC observations with different identity guarantees.
- **Behavior and cause**

   the native throw has independent first contact, timed lease and native action tracking. It yields only to a fresh, exact, reachable, one-contact lethal Light or Heavy while physical primary input is held. A valuable exact nonlethal sweep or lower-opportunity-cost continuation has no comparison here. Unmatched client damage has insufficient action identity for exact automatic attribution.
- **Change and dependencies**

   expose a fresh scalar comparison from the existing melee plan for the same unit, health, pose and generation, including first contact time and known damage/control in the native window. Include throw startup, flight where available, and cost from its native action. Preserve first-contact recheck, manual intent, actual charge and post-commit ownership. Keep unmatched native reports out of the verified total.
- **Completion / external**

   both marks select the appropriate already legal alternative for a lethal or good nonlethal sweep, hard/high-priority ranged threat, and a blocker appearing before throw. Reproduce save/spend and action terminal cases on the exact candidate. The regression risk is valuing a projected sweep collision as an observed hit.

## G. P3 SmartAiming

### R01 - Ranged profile and offensive special comparison coverage

- **Requirement / priority / confidence**

   3, 4, 6-8. P3. High for the demonstrated scope of the calculators.
- **Production**

   Aiming `SmartFireCycle.lua:266-376,424-500` derives fire family/cadence from current native action and effective configuration. `SmartWeaponProfiles.lua:84-167,210-239` weights armor, spread and falloff when the data is available. `SmartAimingTargetSelection.lua:700-794,1348+` reevaluates selected and urgent challenger targets. `SmartAimingRuntimeAndLifecycle.lua:1114-1184`, `special_value137`, requires a verified ordinary shot, matching shell fields and a native `ranged_load_special` action. Defense `SmartDefenseCombatDecisions.lua:1853-1958,3411-3490` separately selects native defensive specials by contact and deadline.
- **Native contract**

   `scripts/extension_systems/weapon/actions/action_shoot.lua`, `action_shoot_hit_scan.lua`, `action_shoot_pellets.lua`, `action_shoot_projectile.lua` and the live `fire_configuration`/native handling. The shell code models one conditional first burn tick and bounded cleave, with the native damage type and load/release time.
- **Behavior and cause**

   normal full-auto, burst, single, alternative shell and charged control paths are real. The offensive comparison function's contract is shell-specific. The Gauntlet, for example, has an existing native special executor/fixture but does not fit the shell comparison contract. Similarity of a native special name alone supplies neither effect nor scheduling evidence.
- **Change and dependencies**

   preserve shell logic. For exact non-shell actions, use their current admitted branch and native contact and special damage/effect source. Start with `ogryn_gauntlet_p1_m1` and its mapped `responsive_special_lifecycle` controlled case since admission, release and contact are already represented. Compare immediate ordinary projectile vs special contact/dispatch, loaded vs empty, actual armor, interrupt/stagger where the native action supplies it, and current target worth. Keep hard disablers, weakspot-exposure and close safety priority.
- **Identity boundary**

   the archive contains the native Needle Pistol M3 template at `scripts/settings/equipment/weapon_templates/needlepistols/needlepistol_p1_m3.lua`. An authoritative backend assignment to an obtainable player item was not identified in this pin. The Laspistol P1 M2 UI name also needs actual `item.weapon_template` evidence. Preserve the 65 historical ranged marks, the 63 direct player ranged mappings, the Missile Launcher Blitz scope in `validation/NON_SECONDARY_SLOT_PROOF_143.json`, and the unresolved slot. Do not invent item or alternate-mode mappings.
- **Completion / external**

   run the existing exact native-mode scenarios later with current evidence and compare ordinary/special value for actual weapon, firing mode and enemy. Do not count ordinary profile admission as special-mode value coverage. Rows 6 and 7 keep their implementation classification pending new receipts.

### R02 - Staff adaptive decision is implemented for supported snapshots

- **Requirement / priority / confidence**

   23, 24, 26, 27. P3. High for the supported path. Medium for remaining fallback opportunities.
- **Production**

   Aiming `SmartStaffController.lua:1214-1300,1321-1349,1423+,2177-2220,2438-2450`, `tick`, manual charge handoff and resets. `SmartStaffPolicy.lua:543-545,597-672,772-851`, `can_finish_now`, native scalar resource forecast and `plan_native28`.
- **Native contract**

   `scripts/extension_systems/weapon/actions/action_charge.lua` and the four `forcestaff_p1_m1` through `forcestaff_p4_m1` native templates. The controller builds native minimum, current fraction, remaining duration and available primary/secondary samples. The native policy compares valid alternative actions or streams and estimates damage/cost. The emergency early-finish estimate and per-Staff tactical fractions are fallbacks within this decision.
- **Behavior and change**

   a real adaptive route exists, including safe Peril admission, short/manual override, abandoned secondary recovery, and owner reset. Keep those paths. Audit each existing fallback in the corresponding template where a native fraction/effect/cost model is available. Extend native option comparison only where the current model misses a legal row, such as a useful partial outcome while an estimate is missing or the fallback cannot compare current primary. Require exact native release checks and preserve manual and safe recovery. No universal charge target is supported by this source.
- **Completion / external**

   four Staffs, legal partial/full and primary alternatives, Peril and controlled blockers, pending-vs-active ownership, equipment/defense handoff, current fixed-clock charge readings and exact terminal. Do not turn a wait after a missing native receipt into a stronger claim that native refused it.

## H. P4 SmartAbilities and Assail

The static F/G path is `SmartAbilitiesPolicy.lua:122-184,831-1568,1640+` registry and opportunity -> `SmartAbilitiesActionCoordinator.lua:420-552,1851+,4419+` live ability/pool, item admission and outcome -> `SmartAbilitiesInputRuntime.lua:36-231` parsed cache writer -> `SmartAbilitiesPolicy.lua:1852-2367` native settlement, cancel and return. Every historically tracked full-route identity has a policy kind and native definition or alias. The appendix records all 56 individually. `PENDING_SCOPE_143.json` already contains all 56, including Adamant Stance and Zealot Knives. The 54-row `fg` list elsewhere in the scope is not the current gate input.

### F01 - F/G economy and effect opportunity remain family-dependent

- **Requirement / priority / confidence**

   14-18, 29. P4. High for code behavior. Medium where the practical benefit needs comparative evidence.
- **Production**

   Abilities `SmartAbilitiesResource.lua:8-51,62-108,116-179,211-234`, `observe`, `renewable_throw_payment`, `priority_bonus`; `SmartAbilitiesPolicy.lua:319-409,1038-1098,1231-1356,1402-1509` kind-specific value; `SmartAbilitiesActionCoordinator.lua:441-454,542-552,2906-2919` reads native charge, regen pause/modifiers and effects. Native `scripts/settings/ability/player_abilities/player_abilities.lua` and the per-class definitions in its `abilities/` directory supply identity, slot, charges, resource and native template. `scripts/settings/ability/archetype_talents/talents/broker_talents.lua:273-300` and the matching buff templates supply actual Punk Rage effect modifiers.
- **Behavior and cause**

   admitted combat time, full replenishing pools, stance ADS/secondary-reload effects, active Syringe and Scrier talent gates, ranked Telekine plane vs Dome and last-shard/Friend Rock payment economy already participate. Some F branches still get utility from static incoming pressure/timing rather than the equipped attack's actual current and remaining buff window. G contains explicit divergent kinds plus threshold-based heuristics. A finite grenade and a talent-replenished grenade can deserve different reserves under the current build. Static inventory alone proves no practical overconservation rate.
- **Change and dependencies**

   reuse `Resource.observe` and matching pool reads. First close per-kind value for the ordinary hot path (native effect duration, current effect, eligible weapon or ally/position, real consumable charge and current time window). Price the optional reserve only where current observed regeneration or a genuine native talent payment covers it. Add no universal cooldown and keep exact safety vetoes. Preserve each routed manual/defense state and the item's native action graph.
- **Completion / external**

   two fights separated by quiet travel, cap pressure with paused regeneration, one/multiple charge variants, actual ranged stance reload, Syringe active effect and native talent off/on, and the scarce last G versus replenishing variants. Record policy choice, actual native input acceptance, spent pool and resulting effect separately.

### F02 - Assail second-target selection and reserve projection

- **Requirement / priority / confidence**

   15, 17-20 and 47. P4. High for the deterministic selection defect.
- **Production**

   Abilities `SmartPsykerPlanner.lua:52-99,162-270,537-582`, `M.build`, `assail_secondary`, `M.assail`, `M.assail_followup`. Abilities `SmartAbilitiesActionCoordinator.lua:820-851,1544-1563,4593-4629,4679-4682` and `SmartAbilitiesPolicy.lua:597-600,1099-1153,1830-1843,2072-2149`.
- **Native contract**

   `scripts/settings/equipment/weapon_templates/grenades/psyker_throwing_knives.lua` defines both rapid actions, aimed action, live projectile resolver, charge and targeting. `scripts/extension_systems/locomotion/utilities/true_flight_functions/true_flight_throwing_knives.lua:79-131,173-205` considers native search radius, already hit and owner gates, plus angle and distance, then retargets on the server when applicable.
- **Existing behavior**

   rapid and aimed value uses current projectile, hit mass, native effective Peril, armor, resource payment and cadence. Existing nearby group credit is capped and weighted, and loaded single-target ranged or a same-target, exact quick melee finish can win. Release requires live geometry and the correct aimed target. Follow-up selection is conditional on both matching native shot context and shard payment, then revalidates the new camera and geometry. A first-contact forecast is not a later server hit receipt.
- **Cause and missing behavior**

   `assail_secondary` finds the closest eligible unit and performs LOS only for that one. If it is blocked, a visible in-radius second candidate is skipped entirely, reducing group value to zero and potentially saving the last regenerating shard. The current projection uses an approximation of the native target ordering. In `assail_followup` the local available count honors reserve, then invokes `M.assail` without carrying that reduced ceiling into comparison. Ranking can credit a finish it cannot legally afford, although existing release gates still preserve actual resource and Peril safety.
- **Change and dependencies**

   rank a bounded set from the existing enemy snapshot with source-backed distance and travel direction, native hit-mass gate and a bounded LOS shortlist. If the nearest candidate is blocked, evaluate another eligible visible candidate within the same existing planning budget. Use that result as conservative value, not guaranteed target identity. Pass the reserve-adjusted maximum into `M.assail` before scoring all follow-up candidates. Retain the current native trajectory, independent alternative attack scoring and exact paid-shard prerequisite. No build-wide talent assumptions.
- **Completion / external**

   cover one unblocked second contact behind an occluded nearest candidate, native non-piercing armor, rapid and aimed talent variants, unavailable stats, one reserved shard, and equivalent damage to normal ranged/melee alternatives. Require exact current release and same-pool debit, plus independent native hit/retarget evidence. Risk is extra LOS work or overstating server contact. Keep a fixed shortlist and preserve failed or uncertain evidence.

### F03 - Item and ordinary F/G terminal evidence is inconsistent across families

- **Requirement / priority / confidence**

   14, 19, 20, 29. P4. High for differing source settlement. Scope is limited to the route and phase that uses each predicate.
- **Production**

   Abilities `SmartAbilitiesActionCoordinator.lua:2774-2816,2828-2954,4419-4450`. Abilities `SmartAbilitiesPolicy.lua:1845-1865,1910-1923,2185-2266,2284-2344`, `done`, `settle_native_activation18`, `step`. Abilities `SmartAbilitiesInputRuntime.lua:36-231` owns input withdrawal and writes.
- **Native contract**

   `scripts/utilities/action/action_handler.lua:215-247,266-316`; `scripts/extension_systems/weapon/actions/action_spawn_projectile.lua` stamps projectile payment, `action_place_deployable.lua` pays on placement and `action_use_syringe.lua` sets `_did_use` when used. `scripts/settings/buff/archetype_buff_templates/broker_buff_templates.lua:570-754` and `scripts/managers/stats/stat_definitions.lua:7172-7205` distinguish Punk Rage start and actual exit statistic.
- **Behavior and cause**

   native ordinary actions require the expected template, fresh start/context and a terminal or qualifying buff start plus matching debit. Syringe, Nuncio, Stimm Field and Quick Flash already have dedicated witnesses. Several item modes also expose weaker action-name/phase observations. The `observe` branch at 2246-2259 can complete an unlisted non-ordinary route from observed action plus a settling delay without requiring terminal/debit. Missile and channel paths have separate exits. Relevant finite item or effect proof can therefore be missing even when an action began. A resource edge reused at a later phase should remain tied to the same committed input and pool. Existing cancellation and release guards are more precise than a blanket change to every `hold=false` write.
- **Change and dependencies**

   for each exact owned item action, choose its native terminal boundary. For a finite release, pair the action generation and real dispatch with its own spend. For a channel, store native channel start/continuation and its observed end or interruption; use native Peril evidence for its cost. For Relic, distinguish the native wielded channel start, live effect and exact terminal. Reuse the coordinator's current receipt object and cancellation/handoff. A committed throw keeps the admitted anchor. Only item, target or ownership invalidation should retire it on the existing native cancel path. Do not infer server-side progress from local geometry.
- **Completion / external**

   reject false completion from equip/aim/name-only, wrong phase or pool, interrupted cast without payment, and manual takeover. Accept only the verified route-specific application, dispatch, effect or cancellation. Maintain valid return-to-previous-weapon and physically requested switches. For prior Punk Rage observations verify exact start, pool debit, current buff and native exit independently.

## I. P5 Smart Penances

### N01 - Talent decisions and active objective coverage

- **Requirement / priority / confidence**

   28-30. P5. High for the specific coverage boundary.
- **Production**

   Penances `applicability.lua:530-560,615-670,1187-1295`, `shield_damage_talents`, `cryptic_mission_routes`, `compute_for_mission`; `smart_build_optimizer.lua:689-780`, `search_tree`; `smart_penance_dynamic_build28.lua:338-404,453-519` uses compatible preset validation and readback. `smart_auto_penance.lua:200-303,409-503` owns pending attempts, native progress reads and generic applicability. Abilities `SmartAbilitiesPolicy.lua:200-239`, `penance_links`, ties specific ability choices to eligible objectives. `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetConfigAndContext.lua:34+` exposes a penance predicate with no direct call in the reviewed SmartPet code.
- **Native contract**

   `scripts/managers/stats/stat_definitions.lua:7172-7205,7489-7608,7734+` differentiates Punk Rage damage from duration/exit and the Cryptic Medicae, hacking, Flamethrower and weapon-malfunction counters. Native achievement data specifies combinations, mission scope and target values.
- **Behavior and cause**

   the talent search already scores verified eligible goals once, handles alternatives and applies changes through native preset operations. F/G retains current effect windows and exact progress snapshots for supported rules. A general build score or matching ability identity supplies no active controller receipt for the distinct pet and mission scopes. For example, the Cryptic hacking native statistics distinguish mission-specific and Expedition completions. A generic scanner/order or a successful cast cannot stand in for the exact qualifying completion.
- **Change and dependencies**

   connect existing owners only for supported native objectives. First add exact Cryptic skull hacking eligibility and receipt handling in its existing order controller and the Advisor's attempt settlement. Carry player, mission/mode, native objective completion and current progress version. Extend to Medicae and the native unique killed-target Flamethrower condition separately. Preserve option/managed preset admission, latest native stats, manual orders, and retry suppression until the applicable effect and progress readback settle. For F/G keep the native counted identities on shield progress and the Punk Rage exit requirement. For talent coverage, add exact dependency/eligibility only when native stat definitions establish the counter.
- **Completion / external**

   a confirmed eligible goal affects ranking and advances only on its native event. A success in the wrong mission, a different shield, an unmatched projectile/native hit or stale progress after a reset cannot advance the wrong rule. Observe build recovery and failed native save, user opt-out, progress before/after and separately the actual native activity.

### N02 - Veteran Make Every Shot Count has bounded native routes

- **Requirement / priority / confidence**

   31. P5. High for intentional coverage boundaries.
- **Production**

   Penances `veteran_accuracy_finish.lua:205-232,282-371,374-405,417-467` includes the native whole-mission trigger, signed action/ammo/stat observations, default advisory and separate opt-in. Aiming `ResponsiveTrigger.lua:140-162,221-312` owns the native request together with ordinary auto-fire and recognizes finite burst terminal or automatic one-round stop.
- **Native contract**

   `scripts/managers/stats/stat_definitions.lua:4412-4433` requires `whole_mission_won`, difficulty data set to 4, native `accuracy` and native `remaining_secondary_ammo == 0`. `scripts/extension_systems/weapon/actions/action_shoot.lua` and `action_shoot_pellets.lua` establish native trigger and shell boundaries. Multiple pellets spread across frames can belong to one shell and one native attack.
- **Behavior and cause**

   one hitscan, one shell, finite single-configuration hitscan bursts using the entire worst-case shot allowance, and one automatic hitscan round with a proven native stop have actual production paths. `primary_offer` excludes charged, explosive, alternate/unobserved/multiple configurations and unsupported ammo/mode combinations. Those exclusions preserve the contract when no exact settlement is available. Additional supported pellet bursts or multi-configuration modes need proof of their actual native ammo and accuracy cardinality before implementing input. Exact current whole-mission completion is still live-only.
- **Change and dependencies**

   keep a single ResponsiveTrigger writer and current finale, late-join, guard and zero-ammo gates. Add a mode only when the native action establishes the selected configuration and the exact per-generation number of ammo and accuracy observations. For terminal loss, interrupted burst or readback disagreement stop without fabricating either. The native stat remains the only source of achievement completion.
- **Completion / external**

   native start and terminal from one action generation, same weapon, exact fired/missed/ammo deltas, no second trigger before settlement. Cover default advisory and opt-in, one shell, fixed burst/auto, insufficient margin, extraction arming, zero ammo, completed/failed mission, start-to-finish vs late join, and no fabricated hit. Risk is counting pellets as separate trigger events or spending in an unobserved configuration.

## J. SmartMatchmaking and external blockers

Matchmaking `SmartMatchmaking.lua:249-310` contains 22 numbered routes, reviewed phase observations for `km_heresy` and `spillway`, plus variable modes (Expedition/Mortis) and excluded templates as recorded in the archive. `stage_resolve` (536-613) handles transient overlap/emptiness and unknown output. `stage_prepare` (393+), `stage_trace_after` (659+) and `stage_reattach` (916-955) match the active native mission, replacement managers and the hotjoin sync hook before publishing. The native references are `scripts/managers/game_mode/game_modes/game_mode_coop_complete_objective.lua` and `scripts/extension_systems/mission_objective/mission_objective_system.lua`. Exact current numbered route and reconnect acceptance remains pending.

| Group | Verified native material | Missing evidence |
|---|---|---|
| 34 Dark Communion | `scripts/settings/mission_objective/templates/km_heresy_objective_template.lua` identifies observed objectives. Reviewed production entries cover survival, monster, summoners, ritual, carry and target phases. | A continuous native trace or authoritative serialized level-flow order from initial encounter through the terminal transition, including encounter and ritual/carry variants. |
| 35 Spillway | `scripts/settings/mission_objective/templates/spillway_objective_template.lua` and the production phase registry identify decoder and demolition branch candidates and the boss phase. | Full branch-order evidence and boss-to-extraction transition with stable native level and mission identity. |

Continue truthful phase display and keep `?/?` where numbering is unknown. A named objective in a template does not by itself establish global sequence or a total. Needle M3 and Laspistol P1 M2 backend assignments, current live game outcomes, binary shutdown attribution and the historical heap owner are independent evidence gaps.

## K. P6 LuaJIT, native retention and performance

### S01 - Compiler and loader coverage

- **Requirement / priority / confidence**

   42, 43, 45, 50. P6. High for source structure and current gate order. Whole-install compatibility remains unverified.
- **Production**

   Abilities `SmartAbilitiesActionCoordinator.lua:3585-3626` installs the extracted commit runtime and helper dependency table. The practical partition is present. `install/mods/dmf/scripts/mods/dmf/modules/core/io.lua:11-12,65-103` retains raw reads, optional BOM normalization, compile error and safe/unsafe modes. `install/mods/AutoTitleContinue/scripts/mods/AutoTitleContinue/AutoTitleContinue.lua:10-42` removes only stale matches of its native splash callback owner. Core `SmartCombatInputAndLifecycle_03.lua:442-468` contains disable/unload teardown.
- **Native and gate**

   pinned Lua 5.1/LuaJIT game semantics and native StateSplash lifecycle. `validation/final_acceptance18.py:35-66`, `compile_luajit`, walks nested compiled prototypes and checks the 55-upvalue ceiling. `validation/current_acceptance18.py:279-329` records LuaJIT and Lua 5.4 independently. A real compiler result for the actual source remains mandatory. See **A04**.
- **Change and completion**

   retain the existing module split and DMF behavior. Do focused static inspection of newly expanded closures as implementation lands. Only use further partitioning when a source capture count or authorized compiler receipt shows need. Exercise file absence, BOM, syntax/runtime failure, safe/unsafe modes, arguments and return values in later acceptance, along with callback ownership and late/reload lifecycle.

### S02 - Demonstrable retention and limits of the heap evidence

- **Requirement / priority / confidence**

   44-46. P6. High for extension/reference retention at disable. No allocation-owner conclusion for the historical heap fault.
- **Production and native chain**

   C02 traces the strong references held by Aiming's mod from `_capture_smart_targeting` or `_direct_local_context` to gameplay exit. `_reset_runtime` and disable clear combat target and specialized-controller state without clearing that owner, leaving one stale targeting extension and its native-linked graph reachable while disabled. `PlayerUnitSmartTargetingExtension` owns native raycast and other component references.
- **Expected lifetime / change**

   release each cached ownership root after the last callback that can use it in the current gameplay epoch, including disable/reload. Keep its known active lifecycle. If clearing earlier, use the existing exact trigger retirement path while its preconditions still hold. This is bounded retention per cached owner. It does not show growth to the 1 GiB limit.
- **Other examined owners**

   Melee `SmartMeleeThreatContext.lua:69-126,210-240` shares a 0.15-second scene and clears temporary unit buffers. Aiming `SmartAimingRuntimeAndLifecycle.lua:95-185` clears retained target snapshots and resets Staff/Plasma. `SmartStaffController.lua:2445-2450` and `SmartPlasmaController.lua:717+` clear specialized controller state. Core `SmartCombatEventBus.lua:111-159` limits queue retention to 96 slots and clears them. `SmartCombatPerformanceBudget.lua:18-54,138` bounds optional jobs at 32 and tears down their queue generation. Puzzle `ScannerOverlay.lua:24-39` and main scanner lifecycle clear the current tracked context. The source review did not establish a monotonic leak for these owners. Aiming/Abilities per-snapshot caches and BetterInventory async inventory/catalog retention remain places for measured attribution. The archive's separate 26-minute note records 755.6 MiB of Lua accounting with inventory admission paused, not a retaining-owner measurement.
- **Completion / external**

   capture start/steady/peak and after repeated equivalent mission/hub and inventory workloads, extending beyond 55 minutes. Separate Lua VM accounting, native allocator usage, transient allocations, GC stalls and machine RAM. Retain the prior same-build heap assertion evidence if it recurs. Keep bounded scheduling and native cleanup, with no change to the heap ceiling or forced GC.

### S03 - Shared 3 ms budget needs an end-to-end owner

- **Requirement / priority / confidence**

   2, 4, 17, 26, 47. P6. High for independent source clocks and repeat checks. No measurement of budget compliance follows.
- **Production**

   Melee `SmartMeleeCombatPlanner.lua:67-95,744-756`, `plan_budget45`, `build_plan`, and `SmartMeleePlanLifecycle.lua:196-197` share a cooperative 3 ms deadline inside that melee decision. Core `SmartCombatPerformanceBudget.lua:56-108`, `tick`, `begin_optional`, measures a separate frame/optional cap of 1 ms. Abilities `SmartPsykerPlanner.lua:171-250`, `assail_secondary`, `M.assail`, loops over the current snapshot for up to eight first targets per mode. Policy `SmartAbilitiesPolicy.lua:1119-1120` calls both rapid and aimed.
- **Behavior and cause**

   native calls, sample hits and evaluator stops exist, but the inspected optional-pressure budget is not the common 3 ms deadline across the melee decision and the independent Assail mode comparisons. Assail does repeat neighborhood traversals within one snapshot. Per-mode projectile evaluation and cost remain distinct, so a wholesale memoization of damage or live armor would be incorrect.
- **Change and dependencies**

   pass the remaining existing cooperative budget into optional shortlist and repeated geometry/value work that competes in the same frame. Use a single bounds-aware shortlist from the valid current snapshot if the two modes can share the neighbor enumeration. Reevaluate the physical, native and target dimensions that differ. Do not spend or throttle actual emergency/manual input on behalf of optional planning. Reuse existing clocks and exclusion checks instead of adding a competing scheduler or speculative world cache.
- **Completion / external**

   prove before/after equivalent work stays equivalent and capture shared-clock pass and budget stops, allocation and rays per decision at normal and dense scenes, and both mean and tail runtime. Account for 170 direct, 20 equal-work and 12 profiles. The regression risks are starving protection or assuming a stale target still matches.

### S04 - Confirmed removable dead bindings

| Area / requirements | Exact definition and reachability | Change and completion |
|---|---|---|
| Production / 48, P6, high confidence | Penances `smart_penance_preset_builder.lua:232-250`, local `remembered_managed_id`, and 1480-1484, local `definition_contains`. Each identifier appears only at its declaration in production and the kept fixtures. Both are lexical locals. Neither is returned, stored, registered or used in the management or selection call chains. | Remove those two local functions in the existing production cleanup. Keep `managed_setting_key`, `remember_managed_id`, persistence and current managed-preset sources because they have live references. Compare exact current managed-preset readback after cleanup. |
| Validation / 49, P6, high confidence | `validation/harness/test141.lua:517` and `test143.lua:1100` bind `old_script` and never read it. Both code paths immediately install a fixture override into the existing `ScriptUnit` table. `validation/harness/test_production143.lua:4` binds `harness` without using the returned object. Its bootstrap invocation still has initialization side effects. | Remove the unused locals while preserving the original fixture assignments and call to `native_bootstrap.lua`. Preserve all registrations, case IDs and assertions. Risk is deleting the bootstrap call itself, or dropping the ScriptUnit override when removing the binding. No runtime native change is needed for either. |

The old public Assail soft-target export is already gone. A private `assail_soft` local is still used at `SmartAbilitiesPolicy.lua:555-574`. Keep it. The inactive Veteran input method is not a proposed removal since the public compatibility surface deserves separate dependency proof. No cleanup quota is implied.

## L. P7 Acceptance infrastructure

### A01 - Tracked install and harness identity are stale

- **Requirement / priority / confidence**

   50. P7 packaging with immediate diagnostic relevance. High.
- **Files / functions**

   `validation/candidate_identity.json`, `install/MODPACK_VERSION.json`, `install/chatgpt-readme-first/MANIFEST_SHA256.txt`, `validation/package_current18.py:27-111,134-148`, `stage_checkpoint`, `finalize`, and `validation/current_acceptance18.py:213-242`, preflight.
- **Behavior and cause**

   the manifest file hash itself matches the declared metadata, but the referenced hashes differ for 11 production files. Source, harness and raw install identities differ as shown in section A. Native and Simple Assets bytes match their inventories. Current preflight requires exact hashes and would report incomplete packaging for these bytes. This is packaging drift during development, with no need to revert those source changes.
- **Change / dependency / result**

   at separately authorized packaging, use the existing current-only packager on the actual frozen source and refresh the marker, source fingerprint, native manifest, install manifest and candidate identity together. Both exact hash lineage and complete dependencies must match. Avoid injecting a new duplicate release archive into the branch. Then verify as an independent reader using the current-only preflight. Risk is stamping a different checkout or bringing old PASS along. Current static inspection may continue.

The stale install manifest names the following files, grouped by the exact directory mapping in section A.

| Directory | Manifest entries with changed bytes |
|---|---|
| Aiming | `SmartAimingRuntimeAndLifecycle.lua`, `SmartAimingTriggerAndLedger.lua`, `SmartAimingWeaponSwitch.lua` |
| Core | `SmartCombatInputAndLifecycle_01.lua`, `SmartCombatInputAndLifecycle_02.lua`, `SmartCombatInputAndLifecycle_03.lua`, `SmartCombatInputArbitration.lua`, `SmartCombatThreatConfig_02.lua`, `SmartCombatThreatEvidence_02.lua` |
| Defense | `SmartDefenseBursterWindow27.lua`, `SmartDefenseCombatDecisions.lua` |

### A02 - Historical fire observations can share one fresh receipt

- **Requirement / priority / confidence**

   3, 7, 50. P0 acceptance correctness. High.
- **Files / function**

   `validation/current_acceptance18.py:471-491,573-595`, `report`; `validation/NATIVE_FIRE_MODE_MATRIX_143.csv`; `validation/harness/test_native_ranged143.lua` and the specialized fixture emit the native shot markers.
- **Behavior and cause**

   2,286 historical rows contain 804 distinct keys under the report's selected join fields. The join omits historical start, context, terminal and repetition. Each historical row accepts any matching current controlled PASS and the same marker can be credited repeatedly. For example, Arc Rifle responsive root has six historical occurrences of the same selected key. One matched current marker can satisfy all six as currently calculated.
- **Change / dependency / result**

   preserve all 2,286 positions. Require a verified current evidence identity per scenario and a distinct current marker occurrence for each applicable position. Group by scenario/template/action/index/configuration/family/cadence/special and compare required occurrence counts or a demonstrably equivalent ordered mapping. Validate the observed start/context/terminal within the fresh execution. Historical absolute time and context values are local to the old run. Use the existing raw marker and file receipt. Retain the raw inventory and current unmatched reasons.
- **Completion / external**

   one valid marker against six required observations counts one, while a complete sequence of six independent current markers can cover six. Keep invalid, repeated, incomplete and failed receipts unresolved or failed as appropriate. Recompute the exact current gate in external acceptance. Risk is conflating distinct observations with unique production mode names.

### A03 - The current F/G gate names 54 unregistered full-route cases

- **Requirement / priority / confidence**

   14, 19, 20, 50. P7. High.
- **Files / function**

   `validation/current_acceptance18.py:492-498,552,596`, `report`; `validation/harness/direct.py:41-72`, `inventory`; `validation/harness/test_fg16.lua:16,119,237+`; `validation/evidence_b18/PENDING_SCOPE_143.json` and `validation/FG_LIFECYCLE_143.csv`.
- **Behavior and cause**

   all 56 historical exact route keys are constructed, but only Adamant Stance and Zealot Knives have the expected `fg18_full_...` registrations and fixture branches. The other 54 keys are missing from the direct inventory. The four input-contract rows are intentionally accounted for apart, and no existing generic input test should be promoted to a full native route.
- **Change / dependency / result**

   preserve the 56 historical positions. For each missing applicable route either map an existing truly complete equivalent fixture using its exact receipt or register an appropriate case in the existing F/G harness. Use shared fixture adapters for families with the same native semantics, preserving action identity, ownership, real release/terminal and its accounting. Add the six active delegated identities in explicit coverage without rewriting the historical denominator, and keep the inactive skull variant as inactive backed by native zero charges and absent template.
- **Completion / external**

   all applicable routes have a reachable exact case or explicit current native proof with the correct scope. The report retains individual `NOT_ATTEMPTED`, `NOT_VERIFIED`, FAIL/ERROR or adequate evidence. No renamed partial fixture can silently fill a full-route slot. Authorized external run required.

### A04 - Lua 5.4 can open dependent execution after a LuaJIT failure or block

- **Requirement / priority / confidence**

   42, 50. P0 acceptance prerequisites. High.
- **Files / functions**

   `validation/current_acceptance18.py:265-337`, `main`; `validation/final_acceptance18.py:35-66`, `compile_luajit`; `validation/harness/run_offline.py:48-55`, `invoke`; prerequisite order in `AGENTS.md`.
- **Behavior and cause**

   the runner compiles the controlled launcher, records real LuaJIT version and compile result, and separately calculates `syntax_ok` from Lua 5.4. Direct, ranged and supplemental stages check only `syntax_ok`, whereas performance requires real LuaJIT PASS. Thus a verification failure or missing LuaJIT allow dependent Lua 5.4 work under the current external entry point.
- **Change / dependency / result**

   require the actual current LuaJIT 2.1 compile receipt with PASS for applicable dependent acceptance. Leave supplementary Lua 5.4 and explicit reports separately accounted. Where a blocked prerequisite exists, preserve the receipts with precise reasons and avoid recording dependent work against the candidate by default.
- **Completion / external**

   absent, wrong, failed and correct LuaJIT produce distinct receipts. Only actual PASS allows the dependent stages in the accepted sequence. Review one resumed exact-candidate run and preserve both toolchain identities and fallback status without executing tests during implementation.

### A05 - Matrix proof and raw controlled result intake need one field contract

- **Requirement / priority / confidence**

   3, 8, 12, 50. P7. High.
- **Files / functions**

   `validation/current_acceptance18.py:263-264,316-325,456-470,583-612`, `main` and `report`; `validation/harness/ranged_scope18.py:75-103,117-138`, `run`; `validation/final_acceptance18.py:105-145`, `witness_rows`; `validation/CURRENT_MATRIX_CASES_143.csv`.
- **Behavior and cause**

   1,808/1,846 melee positions map to a fixture, with 38 native-absence proof positions. 1,210/1,560 ranged positions map to a fixture. The remaining ranged positions split into 240 proof-tagged and 110 without a mapped case or such a tag. Current-only deliberately disables the older Git-backed proof runner. Its reporting then forces proof-tagged rows to `NOT_VERIFIED` with no independent absence receipt ingestion. The separate witness result remains outside those matrix rows. In addition, a direct mapped PASS takes priority over the ranged-normalized result. When that field needs ADS or exact special evidence, the branch can bypass the extra detail checks in `ranged_scope18.run`. One example mapping is Gauntlet ADS at matrix line 2431.
- **Change / dependency / result**

   use a shared field-specific evaluator for exact current direct and resumed ranged receipts. Build on existing raw logs, case identity and witness ingestion. Add authenticated current source/native evidence for precise absence rows, without requiring public Git, a historical source or a parser fallback that invents absence. For a proved absent position record its own verdict and provenance as valid disposition, with gate accounting for applicable PASS and authenticated absence. Keep actual failures and unauthenticated positions distinct. Apply the same current exact-identity receipts to native/live/memory status and report successful accepted evidence explicitly.
- **Completion / external**

   an ordinary root cannot satisfy ADS or a non-root/special condition without its marker. A native absence occupies the correct inventory position with an independently authenticated witness. Unknown item mappings remain unresolved. Keep all 19 historical required gate definitions and their paired status, including `NOT_EVALUATED_NO_BASELINE`.

### Existing acceptance worth retaining

`validation/package_current18.py` and `validation/current_acceptance18.py` already implement the current-only local package and external runner. Preserve the private install with Simple Assets and Information Overload. `current_ranged_executor` (165-196) resumes per exact execution identity and copies verified raw files from the same direct case. `validation/harness/run_offline.py:48-64` wraps the existing launcher and handles timeout. `validation/current_acceptance18.py:354-445` keeps raw determinism/SMM/performance evidence checks. Use these paths for incremental improvements. A fresh standalone candidate can be assembled without a historical installer. Readiness is still incomplete until the gate defects, source work, native/live witnesses and actual independent validation are addressed.

| Required evidence | Frozen inventory and current disposition |
|---|---|
| Historical gate | 19 `required_offline` definitions in `RELEASE_GATE_143.csv`, plus three separate recorded rows for LuaJIT, LIVE and legacy R4. Preserve identities and distinguish current-only positions and historical pairing. |
| Melee and ranged | 1,846 across 71 and 1,560 across 65. Keep case maps and exact native absence boundaries in A05. |
| Native fire modes | 2,286 raw positions. Require consumption of distinct current observations in A02. |
| F/G | 56 historical full-route positions, four preserved separate contract rows, six delegated identities and one inactive native variant. See A03 and the appendix. |
| SMM | 81 candidate cases including 40 stage/party replays. Use the verified raw exit receipt and exact IDs. |
| Performance and determinism | 34 benchmark categories times five = 170 current direct measurements, 20 equal-work, 12 required profiles and seven determinism variants. The archived `HOT_PATH_PROFILE_RUNS_143.csv` contains 10 prior rows. The current gate requires 12 fresh rows. No old measurement transfers. |
| Native/live and integrity | Actual LuaJIT 2.1 and DMF readiness, exact native APIs/load and lifecycle, live decision and effect witnesses, long-session retention and isolation of the shutdown crash, plus source/archive/harness identity. Native tree hashes alone identify the embedded copy. Independent provenance is a separate acceptance input. |

## M. Dependency-ordered implementation handoff

For every unit, inspect the actual latest branch and working tree for the named production/fixture functions before editing. The expected baseline for each action is the source in section A. Keep newer fixes if they already fulfill the same contract. None of the units require stepping back to this ZIP.

| Order | Work to carry forward | Completion for the development change |
|---|---|---|
| 1 | C01 + C02. Close exact ownership in hard physical handoff and retire SmartAiming's native-context references. Respect shared guard/dodge, equipment, physical special and active scanner contracts. | Remove stale-context and accidental false-HOLD source paths. Record future native witnesses for their actual ability/equipment/dodge and world lifecycle. |
| 2 | M01 + M02. Reuse the melee graph, decision engine, offense handoff and current native resource rules to model exact missing powered transitions, then compare both Shivs marks with supported ordinary attacks. | Unit/slot/action-specific forecast and admitted input, supported resource transitions, no extra reactivation or premature release. |
| 3 | R01 + R02. Extend existing normal/special comparisons for exact native non-shell routes, then close specific Staff option gaps where native inputs prove them. | Current aligned fire profile, effects and legal option timing. Preserve full-auto, weapon transitions, manual controls and existing charge behavior. |
| 4 | F01-F03. Keep the 56-route tracker. Enforce exact terminal/payment contracts and fix Assail shortlist/reserve scoring using existing transaction state. Reconcile native effect/economy for other families and preserve delegated owners. | Per-family effect and cancellation boundaries backed by source, with additional live proof identified separately. |
| 5 | N01 + N02. Wire only native eligible penance events and supported exact Veteran shooting modes after their weapon/ability owners are settled. | Matching native progress and build identity, exact ammo/accuracy/event settlement and no second owner. |
| 6 | S01-S04. Keep compiler structure and loader contracts, lifecycle retirement and bounded shared work. Land production and validation dead code in distinct scoped changes. | Keep useful native callbacks, cleanup and current fixture inventory. Record outstanding external compatibility and retained memory evidence. |
| 7 | A02 + A04 early in a separate acceptance correction if still present, then A03 + A05 and A01 for the final authorized freeze. | Reachable exact cases, independent current evidence intake, prerequisites, 19 historical definitions preserved, fresh manifests and no historical PASS transfer. |

After each coherent production change, update its original rows in `validation/CURRENT_SCOPE_143.json` and record the current checkpoint in `validation/WORK_STATE.md`. Commit it and push it immediately to `smartfamily-143-b18`, then move to the next unresolved unit. Keep validations external and subject to separate authorization. Carry forward Information Overload, Mortis/history/backup behavior, Simple Assets bytes and load order, existing settings/localization/ASCII work, and the SmartRecoil review.

## N. Audit limits

Reviewed the production call chain and native reference for each scoped mechanism, and reconciled all 50 groups and the F/G route IDs. A complete per-action behavioral proof for every weapon and every live F/G/talent variant requires the later independent acceptance. The audit identifies specific code paths, not a result of running them. The 0312-04 history was used through checkpoint records and fixture source, not a fresh run or a reconstructed old baseline. The newest branch changes beyond this ZIP, native backend item assignment, missing mission order, exact crashed binary stack and historical Lua allocation owner remain outside the available proof. No source-level claim about exact current LuaJIT headroom, server damage or shared-budget performance is warranted. Release approval was outside the requested audit.

## Appendix - individual F/G inventory

The route list below was joined from the actual `SmartAbilitiesPolicy.lua` registry, native per-class definitions and `FG_LIFECYCLE_143.csv`. The current runner's key for each ordinary row is `fg18_full_<class>_<slot>_<id>`. The rows share the existing coordinator and the indicated policy kind. A kind indicates the implemented selection family. The route evidence column identifies reachable full-route fixture registration, with all execution deferred.

| Native identity | Slot and policy kind | Native definition or alias | Current full-route coverage and focus |
|---|---|---|---|
| `cryptic_chordclaw` | `combat_ability` / `claw` | `cryptic_abilities.lua:142` | Full-route case missing. Exact native claw branch, range/cost, target and terminal. |
| `cryptic_force_field` | `grenade_ability` / `field` | `cryptic_abilities.lua:169` | Full-route case missing. F01 and N01. Exact active field effect and native projectile blocking statistic. |
| `arc_grenade` | `grenade_ability` / `arc` | `cryptic_abilities.lua:195` | Full-route case missing. F01. Grenade release, target area and native Brittleness modifier if active. |
| `adamant_shout` | `combat_ability` / `shout` | `adamant_abilities.lua:7` | Full-route case missing. Native hold/release, current nearby threat and same-pool terminal. |
| `adamant_shout_improved` | `combat_ability` / `shout` | `adamant_abilities.lua:25` | Full-route case missing. Native hold/release, current nearby threat and same-pool terminal. |
| `adamant_charge` | `combat_ability` / `charge` | `adamant_abilities.lua:43` | Full-route case missing. Native target/lunge, timing, interruption and its pool. |
| `adamant_stance` | `combat_ability` / `stance` | `adamant_abilities.lua:60` | Full-route fixture registered. Native activation and active-effect window need a fresh receipt. |
| `adamant_area_buff_drone` | `combat_ability` / `drone` | `adamant_abilities.lua:77` | Full-route case missing. F03. Exact native projectile payment frame and matching pool. |
| `adamant_grenade` | `grenade_ability` / `frag` | `adamant_abilities.lua:93` | Full-route case missing. Committed impact anchor, native throw and debit, class-specific effect. |
| `adamant_grenade_improved` | `grenade_ability` / `frag` | `adamant_abilities.lua:105` | Full-route case missing. Committed impact anchor, native throw and debit, class-specific effect. |
| `adamant_shock_mine` | `grenade_ability` / `mine` | `adamant_abilities.lua:135` | Full-route case missing. Native safe anchor and deployment, debit and placement. |
| `veteran_combat_ability_stance` | `combat_ability` / `ranged_stance` | `veteran_abilities.lua:65` | Full-route case missing. F01. Whole native ADS/equipped and active buff window. |
| `veteran_combat_ability_stance_improved` | `combat_ability` / `ranged_stance` | `veteran_abilities.lua:70` | Full-route case missing. F01. Secondary return/reload talent and active buff variant. |
| `veteran_combat_ability_shout` | `combat_ability` / `team_shout` | `veteran_abilities.lua:81` | Full-route case missing. Current allies, actual shout effect and native pool. |
| `veteran_combat_ability_stealth` | `combat_ability` / `stealth` | `veteran_abilities.lua:73` | Full-route case missing. Fresh native effect, intended window and return/manual outcome. |
| `zealot_targeted_dash` | `combat_ability` / `target_dash` | `zealot_abilities.lua:34` | Full-route case missing. Exact target, native dash/lunge variant, effect and same pool. |
| `zealot_targeted_dash_improved` | `combat_ability` / `target_dash` | `zealot_abilities.lua:35` | Full-route case missing. Exact target, native dash/lunge variant, effect and same pool. |
| `zealot_targeted_dash_improved_double` | `combat_ability` / `target_dash` | `zealot_abilities.lua:36` | Full-route case missing. Exact target, native dash/lunge variant, effect and same pool. |
| `zealot_invisibility` | `combat_ability` / `stealth` | `zealot_abilities.lua:60` | Full-route case missing. Fresh native effect, intended window and return/manual outcome. |
| `zealot_invisibility_improved` | `combat_ability` / `stealth` | `zealot_abilities.lua:77` | Full-route case missing. Fresh native effect, intended window and return/manual outcome. |
| `zealot_relic` | `combat_ability` / `item_relic` | `zealot_abilities.lua:37` | Full-route case missing. F03. Native wieldable channel duration, effect, interruption and return. |
| `psyker_discharge_shout` | `combat_ability` / `peril_shout` | `psyker_abilities.lua:25` | Full-route case missing. Live Peril and selected shout modifier with native effect and spend. |
| `psyker_discharge_shout_improved` | `combat_ability` / `peril_shout` | `psyker_abilities.lua:26` | Full-route case missing. Live Peril and selected shout modifier with native effect and spend. |
| `psyker_overcharge_stance` | `combat_ability` / `peril_stance` | `psyker_abilities.lua:78` | Full-route case missing. F01. Current Peril, native vent talent, temporary effect and terminal. |
| `psyker_force_field` | `combat_ability` / `item_shield` | `psyker_abilities.lua:27` | Full-route case missing. F01. Live forward pressure, native wall plane, placement/cancel. |
| `psyker_force_field_improved` | `combat_ability` / `item_shield` | `psyker_abilities.lua:44` | Full-route case missing. F01 and N01. Improved native wall effect and separate progress identity. |
| `psyker_force_field_dome` | `combat_ability` / `item_shield` | `psyker_abilities.lua:61` | Full-route case missing. F01 and N01. Dome area pressure, active field and native counted damage. |
| `ogryn_charge` | `combat_ability` / `ogryn_charge` | `ogryn_abilities.lua:8` | Full-route case missing. Exact current charge variant, native path/recovery, collision/progress. |
| `ogryn_charge_increased_distance` | `combat_ability` / `ogryn_charge` | `ogryn_abilities.lua:59` | Full-route case missing. Exact current charge variant, native path/recovery, collision/progress. |
| `ogryn_charge_cooldown_reduction` | `combat_ability` / `ogryn_charge` | `ogryn_abilities.lua:25` | Full-route case missing. Exact current charge variant, native path/recovery, collision/progress. |
| `ogryn_charge_damage` | `combat_ability` / `ogryn_charge` | `ogryn_abilities.lua:42` | Full-route case missing. Exact current charge variant, native path/recovery, collision/progress. |
| `ogryn_charge_bleed` | `combat_ability` / `ogryn_charge` | `ogryn_abilities.lua:76` | Full-route case missing. Exact current charge variant, native path/recovery, collision/progress. |
| `ogryn_taunt_shout` | `combat_ability` / `taunt` | `ogryn_abilities.lua:111` | Full-route case missing. Qualifying enemy cohort, native taunt and ability payment. |
| `ogryn_ranged_stance` | `combat_ability` / `ranged_stance` | `ogryn_abilities.lua:93` | Full-route case missing. Native stance effect and weapon compatibility window, same pool. |
| `broker_ability_focus` | `combat_ability` / `ranged_stance` | `broker_abilities.lua:7` | Full-route case missing. Native stance effect and weapon compatibility window, same pool. |
| `broker_ability_focus_improved` | `combat_ability` / `ranged_stance` | `broker_abilities.lua:37` | Full-route case missing. Native stance effect and weapon compatibility window, same pool. |
| `broker_ability_punk_rage` | `combat_ability` / `rage` | `broker_abilities.lua:67` | Full-route case missing. F03. Check start-time debit, fresh native buff, and separate end/progress. |
| `broker_ability_syringe` | `pocketable_ability` / `item_inject` | `broker_abilities.lua:140` | Full-route case missing. F03. Same pocketable pool and native self-use. |
| `broker_ability_stimm_field` | `combat_ability` / `item_stimm` | `broker_abilities.lua:98` | Full-route case missing. F03. Native deployable placement and same-pool debit. |
| `veteran_frag_grenade` | `grenade_ability` / `frag` | `veteran_abilities.lua:27` | Full-route case missing. Committed impact anchor, native throw and debit, class-specific effect. |
| `veteran_smoke_grenade` | `grenade_ability` / `smoke` | `veteran_abilities.lua:39` | Full-route case missing. Native smoke placement with distinct useful shooter geometry and debit. |
| `veteran_krak_grenade` | `grenade_ability` / `krak` | `veteran_abilities.lua:51` | Full-route case missing. Native target availability and release, relevant armor/recipient and debit. |
| `zealot_shock_grenade` | `grenade_ability` / `stun` | `zealot_abilities.lua:94` | Full-route case missing. Actual native target/disabler contact, release and debit. |
| `zealot_fire_grenade` | `grenade_ability` / `fire` | `zealot_abilities.lua:106` | Full-route case missing. Useful native burn area, single release, pool and terminal. |
| `zealot_throwing_knives` | `grenade_ability` / `item_quick` | `zealot_abilities.lua:118` | Full-route fixture registered. Verify exact aimed release/charge and local ammo terminal. |
| `psyker_smite` | `grenade_ability` / `item_brain` | `psyker_abilities.lua:106` | Full-route case missing. F03. Owned Brain Burst charge/lock and native release with Peril. |
| `psyker_throwing_knives` | `grenade_ability` / `item_assail` | `psyker_abilities.lua:132` | Full-route case missing. F02. Compare rapid/aimed native projectile, actual pool debit and validated retarget. |
| `psyker_chain_lightning` | `grenade_ability` / `item_chain` | `psyker_abilities.lua:119` | Full-route case missing. F03. Smite stream duration, continuation, Peril and actual end. |
| `ogryn_grenade_box` | `grenade_ability` / `rock` | `ogryn_abilities.lua:140` | Full-route case missing. Native impact/recipient and appropriate finite or replenishing resource policy. |
| `ogryn_grenade_box_cluster` | `grenade_ability` / `rock` | `ogryn_abilities.lua:152` | Full-route case missing. Native impact/recipient and appropriate finite or replenishing resource policy. |
| `ogryn_grenade_frag` | `grenade_ability` / `big_frag` | `ogryn_abilities.lua:128` | Full-route case missing. Native blast anchor/opportunity and real throw, debit and terminal. |
| `ogryn_grenade_friend_rock` | `grenade_ability` / `rock` | `ogryn_abilities.lua:164` | Full-route case missing. F01. Actual replenishment and selected target contact when spending final charge. |
| `broker_flash_grenade` | `grenade_ability` / `quick_flash` | `broker_abilities.lua:211` | Full-route case missing. Native uninterruptible release on current weapon with shot clock and own pool. |
| `broker_flash_grenade_improved` | `grenade_ability` / `quick_flash` | `broker_abilities.lua:227` | Full-route case missing. Native uninterruptible release on current weapon with shot clock and own pool. |
| `broker_tox_grenade` | `grenade_ability` / `tox` | `broker_abilities.lua:243` | Full-route case missing. Native toxic effect anchor for current usable target group, release and debit. |
| `broker_missile_launcher` | `grenade_ability` / `item_missile` | `broker_abilities.lua:255` | Full-route case missing. F03. Owned backblast hold, exact projectile release and depletion. |

### Additional native identities

| Native ID | Ownership and acceptance boundary |
|---|---|
| `cryptic_discharge_base`, `cryptic_discharge` | SmartDefense and SmartPetCommander. Keep native Capacitance, refill/paused and reserve context, actual spend and effect. |
| `cryptic_precision_stance` | SmartPetCommander and SmartDefense. Keep native active stance, stop and effect observation with manual priority. |
| `cryptic_servo_skull_order_base`, `cryptic_servo_skull_order` | SmartPetCommander. Preserve native order, identity and actual companion outcome for the selected mode. |
| `adamant_whistle` | SmartPetCommander. Preserve companion and native command ownership, with actual command receipt. |
| `cryptic_servo_skull_order_base_inactive` | Native `cryptic_abilities.lua:211-214` creates a zero-charge placeholder and removes its ability template. Keep excluded from casting and preserve the separate native evidence. |

The delegated routes and their focus are also listed in Abilities `SmartAbilitiesPolicy.lua:186-194`. Remaining useful live evidence runs through the actual owner. The four historical grenade input-contract rows remain contract rows and do not increase the 56 original full-route positions.
