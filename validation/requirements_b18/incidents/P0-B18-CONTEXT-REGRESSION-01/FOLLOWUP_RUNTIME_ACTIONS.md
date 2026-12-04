# B18 HOTFIX1 - runtime follow-up, implementation addendum (2026-12-04)

**Use this as additive implementation guidance, not a new audit, new queue or HOTFIX2.** The 50 original requirements, 63 units and 60 batches remain authoritative. No new batch IDs or reordered DAG. Apply the following obligations in the corresponding existing units, including already-planned acceptance units. If a unit is already completed on the newer checkout, inspect only the specific residual contract and record actual coverage or a narrowly scoped corrective change. Do not repeat completed work. The original HOTFIX1 patch and integration contract remain unchanged.

## Evidence identity and limits

- Full private source log: `private_evidence/console-2026-12-04-15.09.26-454b1285-0835-4426-946f-c88e80782dae.log` (20,578 lines, UTC, log end present; 84 min 11 s from first startup timestamp to final timestamp).
- SHA-256: `05f94de82599ff0106fed507bc4e07229646c5ef1eb9a6a7e4cff3cc4c1cd40d`.
- Source marker L874: `5187893194e4b70b155271c11fc9038353393290b5f38751c3c0ad6a1caab0a7` (matches HOTFIX1, not a byte-by-byte live attestation).
- User says aiming is better; preserve the working general aiming behavior. Remaining feedback: Arc Maul repeatedly activates special instead of preserving mode, Dual Pistols and Arc Rifle feel short-range, F/G not yet good.
- Four combat exit summaries: 1,128,312 accepted captures, 6,376,954 direct context reads, 3,071 observed trigger shots, 382 native melee starts, 113 automatic melee starts, 1,492 plans. No reported physics/world/registration/extension-player mismatch or ray API errors in those four summaries. All four report `legacy_physics=different`. Normal log end; no repeated renderer deadlock or Lua heap-exhaustion crash reported. This extends historical recovery evidence beyond Psykhanium, not formal validation.
- Use the committed `FOLLOWUP_RUNTIME_EVIDENCE.json` for exact counters and line pointers. The selected `FOLLOWUP_RUNTIME_EXCERPTS.txt` is available in the private input packet for targeted review. Read raw log only if a specific discrepancy remains. No need to reparse 20,578 lines or repeat source investigations already supplied in the authoritative unit contracts.

## Required changes within existing units

### 1. Preserve context HOTFIX1 (DEV_01 / C02-CONTEXT)

Integrate all eight files through the verified patch/pre/post references first. Preserve current native owner/registration/world/physics proof, retirement and melee snapshot generation. Do not reinstate legacy fresh PhysicsWorld equality veto. Keep original P0 incident and add this longer-session evidence, clearly tied to old source marker. The successful run does not prove every respawn/fallback/lifecycle or later merged candidate. Do not change global aim speeds, sensitivity, FOV, renderer, SmartRecoil or native behavior just because selected weapons still have issues.

### 2. Arc Maul persistent special - DEV_07 M01-POWER, DEV_23 MELEE01-SNAPSHOT, DEV_35 MELEE04-SHOUT-PROJECTION; DEV_02 C01-HOLD where input ownership applies

Native identity `powermaul_p3_m1`. L19763 inactive/40; L19855 activation injection; L19858 native acknowledgement active/40; L19890 inactive/32; L19915 later activation; L20219 another activation; L20222 active/40. L20344 three injections, one exact activation ACK, 25 local hit reports. This does not prove a reactivation after every attack, nor the exact cause of the earlier inactive transition. An inactive sample with 32 charges is not a proof of the resource value at the earlier actual transition.

Source anchors in HOTFIX1 (full paths and hashes in JSON): `SmartMeleeArcModeEconomyNext19.lua:80-130` `M.should_deactivate`; `SmartMeleeSpecialResourcePolicy.lua:277-307` `arc_should_deactivate`; `SmartMeleeAttackExecutor.lua:972`; `SmartMeleeChainSearch.lua:16`. Native `powermaul_p3_m1.lua:2155-2220`, `weapon_special_hit_charges.lua:27-121`: capacity 40, minimum/cost 5, no reactivation while active, no clear on activation; native inactive reasons include not_enough_charges/manual_toggle/unwield. Actual qualifying native contact and shout debit rules, not a generic every-attack charge. Ordinary sprint/stun/vault keep active.

- Complete existing class-specific projected/live resource, snapshot and shout contracts; avoid resetting state when target changes or ordinary attack completes. Re-read actual native slot and committed action-start special flag at the next decision.
- Trace the existing deactivation request gate, native exact toggle ACK, actual inactive reason and real weapon changes. Do not auto-toggle a still-active mode during combat merely to replan/recharge. Preserve legitimate manual toggle, unwield, true depletion and justified quiet non-combat economy. No invented meter, forced special state, or extra writer.
- If current telemetry lacks a transition reason, use existing bounded diagnostic stream to record scalar prior/new active flag, exact action/weapon generation, current charge and native/owned/manual reason where actually known. Unknown is explicit. No per-frame log flooding or added native hooks where current observation suffices.

### 3. Dual Stubpistols - DEV_17 R01-NATIVE-RECEIPT, DEV_25 R01-HITSCAN-GEOMETRY, DEV_26 R01-CHEM, DEV_27 R01-CONTACT

`dual_stubpistols_p1_m1`. L16528: checks 8719/pass 2941/wait 5778 (66.3% wait); L16531: aggregate 34238 checks, 7 footprint rejects, 0 native_range/0 damage_zero; L16532-16535 show 3180 hip, 29176 zoomed, 160 flash grenade and 1722 unknown checks. Do not label every aggregate check a pistol shot. L16510: 519 trigger starts, 511 observed shots. Distances of rejected targets not established.

- Implement existing exact selected native configuration, left/right, hip/zoomed and alternate/twirl obligations; use the actual mode's native dispersion and geometry, not a generic or stale config. `SmartAimingSpread.lua:122-132` precision single/charged wait and narrow Galvanic exception are inspection anchors, not proof every wait has that cause.
- Address demonstrated mode-specific admission/model defects only, within the legal native range and original safety/geometry contract. Do not increase native weapon range or damage, lower global spread threshold, ignore blockers, or remove proven manual/defense protections. Record bounded per-mode reasons and actual measured distances if needed by future acceptance. Reuse shared profile/contact and exact native receipt logic; no duplicate planner.

### 4. Arc Rifle - DEV_17, DEV_25, DEV_27, DEV_41 R01-ARC-VALUE

`arc_rifle_p1_m1`. L20444: 2236 spread checks, 1904 pass, 332 wait (14.8%); L20447: 9324 checks, 0 native_range, damage_zero or footprint rejects. L20448-20450: 7930 braced, 1089 hip, 305 unknown. L20426: 169 trigger starts, 111 observed shots. These counts do not measure actual effective range or prove why a particular target was not acquired.

- Complete the existing exact hip/braced selected configuration, actual direct native contact/range/geometry and chain-specific value contracts. Check target acquisition/normal range admission separately from spread and exact shot receipt. Retain the native distinctions and conservative chain-effect evidence; no predicted chain contact as actual hit, no global range change. Use existing target resolver and bounded budget.

### 5. F/G and delegated behavior - DEV_02, DEV_15, DEV_19 F03-SETTLE + N01-PENANCE, DEV_40 F01-ECONOMY

129 `SMARTTX145` outcomes, 88 controller completed, 41 not completed. Punk Rage 22/22, Focus Improved 30/30, Syringe 7/28, improved flash 25/41, Chordclaw 4/8. 34 `manual-takeover`, 2 item-equip-unconfirmed, 2 preempted, 1 context/build change, 1 generation change, 1 claw aim preemption. Controller completed is not proof of actual effect. Some cancellations may be legitimate. L11646 improved flash requests/input/native_action=17/17/17, native_resource=14, completed=11; L20377 Chordclaw requests=8 input=7 native_action=7 native_resource=7 completed=4. L20394 skull sent=29 ACK=17 timeout=8 superseded=2 repeats=46. Retain separate ownership/effect boundaries.

- Implement the already specified route-specific start, exact input, committed anchor, native effect/dispatch, actual matching resource payment, terminal and cancellation; real physical takeover versus owned/synthetic input must remain distinct. Preserve lawful manual and defense priority. Do not simply make all F/G more aggressive. Complete existing regenerative versus finite economy, item equip/settlement, quick flash, Chordclaw and skull contracts. Confirmed penance fixes only; 117 unresolved penances remain deferred.
- Keep full native/live evidence obligations and no fabricated server effects, resource consumption or completion.

### 6. Melee exact contact attribution - DEV_02, DEV_05, DEV_22, DEV_23 and existing context/acceptance obligations

L6978-6982, L11596-11600, L16411-16415, L20345-20348: 234 local melee damage reports in four combat exit summaries (169/32/8/25), 0 matched_auto, `client-report-no-exact-native-contact143` for all 234, `real_auto_melee_samples=0` and `learned_variants=0`. This is a receipt/correlation failure, not proof that attacks never hit. Source anchor: `SmartMeleeChargeAndExecutionState.lua:461`.

- Complete existing exact local action/parser/target/epoch/generation/native contact bridge and action lifecycle contracts, inspect the precise rejection in current source; do not broaden matches by temporal proximity or mark unknown/manual hits automatic. Preserve exact-contact fail-closed behavior and repair missing legitimate receipts rather than removing the check. Connect field-specific future acceptance to A05-MATRIX/A09-REPORT-WITNESSES. No extra damage hook or competing learning controller.

### 7. Memory, shared budget and lifecycle - DEV_16, DEV_20, DEV_21, DEV_55

L18342 MEMORY57=725.4 MiB, admission=PAUSED, soft limit 704, resume 640. L19900 melee planner 1400 measurements, 180 over 3 ms, max 4 ms. This is not a measurement of total Smart Family shared cost. Recorded full GC totals: 87 entries, 30.621 s aggregate, max 506 ms. Allocation owner unproven.

- Implement S02-CATALOG-IMPORT, S02-MATERIAL-CACHE and S03-BUDGET without bypassing admission guard, forcing GC, increasing heap limits or inventing allocation ownership. Preserve original shared 3 ms objective and A08-PERF measurement contract. No profiling execution in Codex.
- L20466-20469 four shutdown callback warnings, names `hordes_mode_on_mcguffin_picked_up` and `event_lobby_vote_started`. Native registration anchors `game_mode_survival.lua:149`, `lobby_view.lua:104,317-318,774`. No literal registration of these names in installed Lua found. This is a lifecycle evidence boundary under requirement 45, not a demonstrated mod-owned defect. Inspect only a relevant proven current owner path; no blanket unregister or removal of native handlers. Resource skin/asset errors, attached-unit warnings, presence/audio issues and renderer release warnings are recorded in the raw log, but not assigned a speculative production fix. No changes to frozen mods or game resources without demonstrated scope.

## Persist and resume

Use the existing incident directory for the original P0 plus this follow-up, or the existing authoritative index's additive incident mechanism. Persist this compact addendum and sanitized JSON/selected excerpts, not the private raw log or packet/reference trees. Link each item to the existing unit/batch, record current disposition and actual checkpoint in `IMPLEMENTATION_STATE.json`, `CURRENT_SCOPE_143.json`, `WORK_STATE.md`; do not replace old state or modify original denominators. Each affected unit must read this addendum when it is implemented; preserve immutable contracts. Record the addendum import in a separate coherent commit/push if needed; integrate HOTFIX1 first if not already present. Do not add a new broad analysis phase. No executable validation, LuaJIT installation, syntax checks, tests, compilation, performance runs or native/live acceptance. Formal acceptance for new bytes remains NOT_ATTEMPTED. Continue all eligible units in existing dependency order to DEV_60, with immediate verified push after each coherent change. No B19, no release approval.
