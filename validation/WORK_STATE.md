# WORK_STATE - offline-142

NEXT_ACTION - P0 AUTONOMOUS COMBAT RECOVERY REV2 / LIVE REGRESSION 2026-12-17 (blocking work priority, not a runtime gate).

Updated 2026-12-17. Active command: `validation/NEXT_ACTION.md` (P0 AUTONOMOUS COMBAT RECOVERY REV2). Previous long-form state: `docs/history/WORK_STATE_TO_REV2.md`.

## Baseline

- Import of OFF142: `aeffb684`. Native reference 1.14.3 pinned at `185d23f0`. Combat changes since then: `docs/CHANGELOG.md`, `docs/COMBAT142.md`.
- No client run, account operation, formal acceptance or release approval after the REV2 fixes. BetterInventory and SmartRecoil unchanged since import.
- Archived plan (paused by P0, scope unchanged): 60 batches / 63 units / 50 requirements, progress 31/63 units, 29/60 batches; current batch DEV_27 (unit R01-CONTACT, 5/29), Novitiate 0/6. Source: `requirements_b18/IMPLEMENTATION_STATE.json` (`progress`, `current_work`) and `requirements_b18/SOURCE_REVIEW_143.csv`.

## REV2 - done (source only, not verified live)

| Commit | Area |
|---|---|
| `38c265c`, `20615ea` | Crowbar: native priority, generated post-toggle chains, stable victim and verified flag change |
| `2afb82a` | REV2 tracking; native activation/toggle observed through read proxy and handler writer |
| `0024b7f` | F/G: Sister Syringe slot transitions, Whip native cone opportunity, delegated-combat gaps instead of MANUAL_OWNER veto |
| `204c13c` | Melee: point-blank Mk sweep acquisition, retained witnessed windups, legal basic roots on optional planner expiry |
| `486fa97` | Defense: replicated net flight, crossing disablers (Trapper, Mutant) beyond stale target IDs |
| `5dbe292` | Manual ownership: guard, camera and reload yield to deliberate sprint edges |
| `bb70158` | Defense: native push geometry, Poxburster contact separated from post-push escape |
| `12c716d` | Aiming: single-shot aim held through native emission, current threats ahead of optional scans |
| `de39294` | Melee specials: chainsword activation primed and retained into held special sweeps |
| (this commit) | IO measurement, part 1: client melee reports correlated to recent exact local contacts (cause: server RPC arrives outside the synchronous contact scope); melee auto / client / manual counters in SMARTDAMAGE44 and SMARTMELEE summaries. Blocker audit table started in `docs/COMBAT142.md` |

## REV2 - remaining

Section numbers refer to `validation/NEXT_ACTION.md` section 2. Verify each against current code before acting; log counts are in `docs/COMBAT142.md`.

1. P0-G 8.1 - InformationOverload measurement, part 2 (part 1 done: melee client correlation, `94cd4c6`). (a) Ranged has the same client gap: `SmartCombatNativeShotHooks.lua` `_smart_damage44_shot_witness` (~line 192) accepts only a report inside the synchronous native shot call, so on a client the server report arriving via `rpc_add_attack_result` gets no `shot_id`. Apply the same bounded recent-exact-local-shot pairing (same victim, profile name, epoch, short window; ambiguous stays unknown), attribution only. Check first how the local client shot path records its exact hit (`report_scope`, `model.report`) and that pellets / multi-hit keep separate counts. (b) Then one compact per-mission summary line from existing data only (SMARTDAMAGE44, SmartMelee report stats, ranged shot ledger, `SMARTTX144` F/G, focus and physical vs synthetic input where an owner tracks them) at the `StateGameplay` exit in `SmartCombatCore.lua` (~line 163). Beware of other mods resetting their counters at the same exit: read them before reset or emit from the owner. Missing data prints UNKNOWN, never 0. No new collector, no InformationOverload change, no per-frame logging.
2. P0-D 5.1-5.2: guard with ranged weapon equipped ("no plan" 164 / 168 of 210 / 187); Mutant at .97 m, .035 TTI rejected as nonlocal (log 14908-09) and caught during an early dodge (15682-83) - check what `486fa97` covers; Hound; dodge local rejections 50 / 213, zero hard retry / 360 / critical guard / parry / counter paths; idle under pressure (5.1a).
3. P0-E 6.1a, 6.2: rifle target choice, shooters before they fire, turning to the right target, crossbow and all semi/single-shot modes (partly `12c716d`).
4. P0-C 4, 4.1 and P0-A 2: melee veto 76 / 43, no turn 78 / 9, melee camera assist 14 / 0, R8 eligibility 0, no minimum-distance qualification; Core coordination and player priority.
5. P0-F 7: special usage and persistence beyond chainsword and Crowbar.
6. P0-B 3: remaining Sister abilities and talents only after basic combat is confirmed (11.7); check other classes for regression.
7. P0-G 8, 8.1: stalls only where a Smart-mod cause is shown; SmartRecoil only on a concrete problem.
8. Documentation required by 0.2, 10.1 and 11.2-11.4: blocker audit table and per-area changes in `docs/COMBAT142.md`, including commits `204c13c`..`de39294`; logging of key failures (10.1) without per-frame spam.
9. 11.5-11.6: installation package, Smart checkpoint identifier and manifest only on explicit user command (see amendments); then hand over for a live session measured with InformationOverload and mark `P0_IMPLEMENTED_OFFLINE` / `LIVE_ACCEPTANCE_PENDING` only if true.
10. After live confirmation: P1 Horde Awareness (section 9), then the archived queue (11.8).

## Next step

Item 1 part 2 (a): ranged client RPC correlation in `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatNativeShotHooks.lua` (start at `report_scope` and `_smart_damage44_shot_witness`), mirroring `match_client_report143` in `SmartMeleeSwingTelemetry.lua`. Then part 2 (b), then item 2 (guard plan with ranged weapon).

Note: production Lua changed after the last `OFFLINE142_INSTALLATION_MANIFEST_SHA256.txt`; the manifest is regenerated only on explicit user command (packaging, item 9).
