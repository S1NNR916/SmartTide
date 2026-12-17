# WORK_STATE - offline-142

NEXT_ACTION - P0 AUTONOMOUS COMBAT RECOVERY REV2 / LIVE REGRESSION 2026-12-17 (blocking work priority, not a runtime gate).

Updated 2026-12-17. Active command: `validation/NEXT_ACTION.md` (P0 AUTONOMOUS COMBAT RECOVERY REV2). Previous long-form state: `docs/history/WORK_STATE_TO_REV2.md`.

## Baseline

- Import of OFF142: `aeffb684`. Native reference 1.14.3 pinned at `185d23f0`. Combat changes since then: `docs/CHANGELOG.md`, `docs/COMBAT142.md`.
- No client run, account operation, formal acceptance or release approval after the REV2 fixes. BetterInventory and SmartRecoil unchanged since import.
- Archived plan (paused by P0, scope unchanged): 60 batches / 63 units / 50 requirements, progress 31/63 units, 29/60 batches; current batch DEV_27 (unit R01-CONTACT, 7/29), Novitiate 0/6. Source: `requirements_b18/IMPLEMENTATION_STATE.json` (`progress`, `current_work`) and `requirements_b18/SOURCE_REVIEW_143.csv`.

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
| (this commit) | DEV27 R01-CONTACT items 15, 18-19 checked: dual-autopistol whip, Galvanic bash (flashlight is `toggle_special`, never a contact route) and Gauntlet descriptor / receipts already in source. Bolter p1 m1/m2 and Bolt pistol p1 m1/m2 added to `direct_contact143`, compared only while the bolt-shell explosion cannot arm at contact (`explosion_arming_distance` * stat multiplier > reach + 1 m). Phosphor whip kept out (ordinary burn unpriced) |
| (this commit) | DEV27 R01-CONTACT families without a priceable ordinary shot (Phosphor burn, Ripper / Thumper / Shield pellets, Lasgun P2 charge, Arc rifle chain lightning) recorded as defense-only (item 6); `IMPLEMENTATION_STATE.json` R01-CONTACT completed ordinals 8, 9, 15, 16, 17, 19, 23 (DEV27 7/29), partial adds 24, 27 |
| (this commit) | R4 live log 2026-12-17 (first live log after REV2; analysis in `docs/COMBAT142.md` blocker audit): corpse (ragdoll) before a living target passes the hitscan fire gate as natively (`SMARTAIM PASS_THROUGH_R4`); Whip only for groups or a priority target not whipped in 6 s, and a Faith debit after our input settles the Whip (no fast retry); Custom melee profile may turn off-FOV; `SMARTHIT13_STAGES_R4` for zero ranged IO attribution. Open from that log: melee press without release (13 accepted / 2 sent), Whip native start detection, ranged IO stage, Syringe 0 uses (`ability-weapon-action-incompatible144` 463), user's "pull before the shot without RMB" (to clarify) |
| (this commit) | DEV27 R01-CONTACT ordinals 2 and 13 closed by source review, no code change: every `docs/special_routes143.csv` contact candidate is either in the direct comparison, the Gauntlet offer, the Staff held routes, defense-only (Shotgun P2 added: damaging bash but pellet ordinary shot) or a pure native push (Flamer, Meltagun, Laspistol); the contact value reads the contact action's own native profile (`Action.damage_template`, heavy bash and `boltpistol_weapon_special` never inferred from light), hit-zone armor and action time scale. DEV27 9/29 |
| (this commit) | R5 user follow-up: Whip priced from native mechanics (no timer / group-only rule, electrocuted enemies discounted, Faith shared with Syringe); Syringe opportunities widened; bounded pull to the chosen point before automatic shots (`SMARTPULL_R5`); best point of an admitted ranged unit searched inside its silhouette beyond the FOV edge; F/G audit of all classes (Sister buff drone and Broker stimm field no longer need an ally near; rest reviewed in `docs/COMBAT142.md`). Open: Syringe camera turn onto the ally (native precision targeting needs the ally under the crosshair) |
| `383ce3c` | R6 live log 2026-12-17 (shooting range + fm_cargo): DMF keeps one hook per mod / function / type, and SmartAbilities and SmartMelee share the SmartCombatCore identity, so the delayed Veteran / projectile settlement `_shoot` hooks replaced the IO shot observer (`hitscan_calls=0` with 105 auto shots) and one `DefaultPlayerOrientation.pre_update` handler was lost; new multiplexer `mod._smart_hook_mux146` calls every owner. Melee block: a "too late" forecast (38 of 92 windows, 0 armed) now still starts a legal block when no slide / dodge was queued (`SMARTBLOCK_R6`). 360 melee turn yield reasons counted (`SMART360_R6`). Buff drone Faith debit settles the transaction. Checked, no change: hold without release resolves natively (heavy `auto_complete`), Syringe waited on Faith and native weapon-action admission |
| (this commit) | R7 plan step, Syringe camera turn: when no ally is under the crosshair, gather offers the best visible wounded / downed ally inside the native precision range (`dauntless_syringe_target_ally_close` 0.5-3 m or `_lunge` 1-21 m; downed any angle, hp < 50% within 120 deg, else 60 deg); during the native aim action the view hook steers the camera onto the ally torso (14 rad/s, exact final snap; physical look, other camera owner, UI, LOS loss or 1.6 s deadline release, no restore); LMB commit threshold aligned with the R5 rule (hp < 95%, was 65%); Whip Faith reserve also counts the turn candidate; `SMARTSYRINGE_R7`; EN/PL setting text updated |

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

R4 / R5 / R6 / R7 items need the next live log (LIVE_TEST_PLAN 8e, 8f, 9a-9i). From that log: fix the dominant melee-turn gate named by `SMART360_R6` and the auto-attack denies in `TRIGGER_DENY_REV2` (fm_cargo R6: manual-override 4081, off-FOV reacquisition 1931, not-normal-state 428, other-input-owner 294, defense 257); check `SMARTBLOCK_R6`, `SMARTSYRINGE_R7` and ranged IO attribution. Syringe camera turn done (R7, source only). Next code step without a log: the archived queue below. Meanwhile:

Archived queue (REV2 11.8). Queue state unchanged: 31 units `IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION`, 31 `PENDING_LATEST_SOURCE_RECONCILIATION`, 1 `EXTERNAL_EVIDENCE_PENDING`; current work `DEV_27` / `R01-CONTACT` (P2, DEV27 9/29; completed / partial ordinals in `IMPLEMENTATION_STATE.json` `units.R01-CONTACT.partial_source`; checklist in `units/R01-CONTACT.json` `implementation_checklist_deduplicated`, 1-based). Next concrete slice: ordinals 12 / 22 (sweep receipts: `sweep_receipt143_*` and `gauntlet_receipt50_*` already exist - confirm the direct Bolter / Bolt pistol path reaches them and that a native contact start is observed in its own exact context, without input or elapsed time certifying damage), then the remaining partial ordinals in order (1, 3, 4, 5, 7, ...). Do not raise the 31/63 and 29/60 counters without real completion. Live log items stay open.

Note: production Lua changed after the last `OFFLINE142_INSTALLATION_MANIFEST_SHA256.txt`; the manifest is regenerated only on explicit user command (packaging, item 9).
