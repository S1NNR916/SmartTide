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
| (this commit) | IO measurement, part 2a: client ranged reports paired with recent exact local hits (server-only native reports arrive via RPC); `ranged_client_rpc` / `ranged_client_unpaired` in SMARTDAMAGE44 summary |
| (this commit) | IO measurement closed: existing per-module mission lines cover all 8.1 categories; measurement map in `docs/COMBAT142.md` instead of a duplicate aggregate line |
| (this commit) | Defense with ranged weapon: block impossible natively (kept, counter only); available dodge no longer vetoes native ranged push for ordinary horde and Hound targeting the player |
| (this commit) | P0-D source review closed: Mutant nonlocal and proximity-horde paths already covered by `486fa97`; audit rows added. Remaining defense questions need the next live log |
| (this commit) | P0-E source review: no artificial blocker in shooter ranking; FOV / rear360 gates are user settings (A); `counter_shots` is telemetry of an unused trigger route (C); semi/single hold already in `12c716d`. Audit rows added |
| (this commit) | P0-C: automatic melee deny reasons and no-plan reasons now logged per mission (`SMARTMELEE TRIGGER_DENY_REV2`); source review found no provable artificial gate without these data |
| (this commit) | P0-F: melee special refusal reasons counted per mission (`SMARTMELEE SPECIAL_REFUSAL_REV2`); arc-maul deactivation reviewed (justified, no oscillation) |
| (this commit) | P0-F source review closed (automatic OFF only for arc maul, no oscillation path); `docs/COMBAT142.md` gains "REV2 changes by area" covering `204c13c`..`de39294` and later commits |
| (this commit) | P0-G / P0-B: ordinary F/G forecast was computed only inside the optional 3 ms allowance and starved under load (REV2 log: 0 F/G proposals with thousands of budget denials); added a 0.5 s starvation guard with its own 1.5 ms cap. Aiming optional paths reviewed (mandatory seeds exist) |
| (this commit) | P0-G: pet command target shortlist gets the same starvation guard; Gauntlet contact offer kept optional (ordinary shot remains) |
| (this commit) | 10.1: live scenario list for the next session written at the top of `validation/LIVE_TEST_PLAN.md`; P1 confirmed blocked until live P0 confirmation (REV2 9, 11.6) |
| (this commit) | User amendment: continue without a live log. P0-B 11.7 Sister: Banner no longer needs an ally near (native buff includes the owner); Prayer, Holy Grenade, Whip, Syringe, Buff Drone reviewed; F/G RMB fallback confirmed physical-only |
| (this commit) | P1 Horde Awareness (9), source-only: native pre-stinger / stinger hooks, shared horde context in Core, `SMARTHORDE_REV2` mission line, SmartAbilities ranking-only consumer |
| (this commit) | Archived queue DEV27 R01-CONTACT, Flamer slice: native ranged push geometry follows PushAttack (inner OR outer half-angle with their modifiers; weak push - stamina below push cost - hits every overlapped unit without an angle test); `SMARTPUSH_BRANCH27` per mission. Push never priced as damage or offered as offense (checked). Staff p1-p4 and Lasgun P2 m1-m3 held light/heavy routes re-checked against 1.14.3: already exact since `98acd21`, no change |

## REV2 - remaining

Section numbers refer to `validation/NEXT_ACTION.md` section 2. Verify each against current code before acting; log counts are in `docs/COMBAT142.md`.

1. P0-C 4, 4.1 and P0-A 2: fix the dominant melee deny / no-plan gates once `SMARTMELEE TRIGGER_DENY_REV2` from a live log names them (REV2 log: veto 76 / 43, no turn 78 / 9, camera assist 14 / 0, sensor empty 2040 / 3264, R8 eligibility 0). `204c13c` already covered point-blank acquisition.
2. P0-F 7: fix dominant special refusals once `SMARTMELEE SPECIAL_REFUSAL_REV2` from a live log names them (source review of deactivation paths done).
3. P0-B 3 / 11.7 Sister: source review of all six abilities done, Banner fixed. Talent-specific rules (banner faith return, vs monsters, drone charges) only with live evidence.
4. P0-G 8, 8.1: budget starvation of basic actions done (F/G, pet command; aiming, Gauntlet and melee planner have non-optional fallbacks). Stalls only where a Smart-mod cause is shown in a live log; SmartRecoil only on a concrete problem.
5. Documentation (0.2, 10.1, 11.2-11.4): blocker audit and "REV2 changes by area" exist in `docs/COMBAT142.md`; keep both updated with every change. Live scenario list (10.1) is in `validation/LIVE_TEST_PLAN.md`; update it with every change.
6. 11.5-11.6: installation package, Smart checkpoint identifier and manifest only on explicit user command (see amendments); then hand over for a live session (check in that log: dodge local-rejection reasons in `SMARTDODGE58`, `ranged_push_requests`, zero hard-retry / 360 / parry / counter paths; rear360 refusal reasons and `SMARTCLOSE146` for aiming) measured with InformationOverload and mark `P0_IMPLEMENTED_OFFLINE` / `LIVE_ACCEPTANCE_PENDING` only if true.
7. P1 Horde Awareness: context, telemetry and SmartAbilities consumer done (source-only); open: SmartMelee cost-free special preparation (needs per-family drain data), live check with scenario 13. Then (section 9), then the archived queue (11.8).

## Next step

Archived queue (REV2 11.8). Queue state unchanged: 31 units `IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION`, 31 `PENDING_LATEST_SOURCE_RECONCILIATION`, 1 `EXTERNAL_EVIDENCE_PENDING`; current work `DEV_27` / `R01-CONTACT` (P2, DEV27 5/29; spec `validation/requirements_b18/units/R01-CONTACT.json`, 176 KB - read `implementation_checklist_deduplicated` and `additive_contracts[*].contract.required_changes` only). Done in source: hip comparison for ten direct sweeps and three P3 variants, Gauntlet owner, Staff / Lasgun P2 held routes (`98acd21`), Flamer push geometry (this commit). Next concrete slice: checklist item 15 (1-based) - direct dual-autopistol whip and Galvanic bash in `direct_contact143` / `_sd_direct_value143` (`SmartDefenseCombatDecisions.lua`): verify that the admitted direct sweep uses the current attack profile and start/contact/recovery cost, and that the Galvanic flashlight route stays utility (never interchangeable with bash); then item 18-19 (Gauntlet melee_explosive: chain .5, window 2.8, separate sweep / scheduled explosion / debit counters). Verify each native route in `native_source` first. Do not raise the 31/63 and 29/60 counters without real completion. Live log items stay open.

Note: production Lua changed after the last `OFFLINE142_INSTALLATION_MANIFEST_SHA256.txt`; the manifest is regenerated only on explicit user command (packaging, item 9).
