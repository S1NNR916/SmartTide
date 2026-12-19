# NEXT_ACTION - P0 AUTONOMOUS COMBAT RECOVERY & CONTEXT ECONOMY (R11, 2026-12-18)

Status: ACTIVE on `offline-142`. Live acceptance pending, release not approved. Full binding text: `validation/ACTIVE_REQUIREMENTS.md` section A (R11 n.m); REV2 and R1-R10 stay binding (sections B-D). Progress and continuation point: `validation/WORK_STATE.md`.

## Goal

With mouse and keyboard released, the enabled combat systems fight on their own: early first hit, continuous fast combos (ATTACK -> ATTACK -> REAL THREAT -> DEFENSE -> ATTACK), attacks held on target until contact, group fights in melee stance, timely defense, aggressive F/G and specials, best real TTK, minimal health loss, no interference with deliberate control. Real code fixes, not plans.

## Order (R11 17; adapt to code dependencies, skip nothing)

1. Context economy - start docs reorganized (R11 1). Done.
2. SmartAbilities `Archetype ability "nil"` (R11 10): `sprint_conflict_r8` / `AbilityTemplates24[native.ability_template]`, definitions with `inventory_item_name` (Drone) and other classes. Done in source.
3. No waiting between attacks (R11 3, 9): done in source (offense in native dodge/slide/jump/fall states, automatic and physical dodge keep the combo, sensor-only melee lane during an automatic dodge, `no-target-in-reach-r11` telemetry; push_follow_up fixed in item 8); live log pending.
4. Continuous fast combos, real TTK incl. group TTK (R11 3, 4, 11). Part 1 done in source: native stagger/kill interrupt of the incoming attacker credited, verified no-stagger first hit penalized (COMBAT142 R11 4). Part 2 done in source: cleave-victim interrupt credit, `root=` / `light_geo=` diagnosis of a missing Light root. Open (log): NEXT22 drops a turn-requiring Light when a Heavy covers the target (`light_geo=B-dropped`).
5. Follow-through to contact despite small mouse moves (R11 6): `SmartAimingMeleeAssist.lua` (`_melee_manual_move14627`, `_melee_follow_seed98`, `_melee_follow_through98`, `_melee_volume_yaw98`, manual-view-yield, 0.20 deg). Done in source.
6. Attack prepared during approach / sprint (R11 5). Done in source (trigger + Aiming sprint vetoes).
7. Autonomous 360 group fight, no minimum distance (R11 7). Part 1 done in source: native sweep victims (volume order, hit mass, aborts) for cleave and group TTK; side enemies in free cleave slots; no minimum distance in the melee target path; 360 turn prefers a committed attacker.
8. Offense-defense cooperation (R11 8): done in source (online attack start from animation, hound leap tti and cone-free push, push_follow_up hold, proximity_horde pressure dodge, online counter admission, no dodge while natively sprinting); live log pending.
Saw coating ON/OFF (MELEE02-CROWBAR-MODE remainder): done in source.
R21 (2026-12-19): mouse movement is never an action blocker - it may only end camera steering. Done in source for SmartAiming ranged trigger, SmartAbilities grenade/F after snap and Assail, dual shivs, SmartPet flame retry (COMBAT142 "R21"); a live log is pending.

R20 (2026-12-19, log c624baaa): melee sensor keeps running while the player turns the mouse (approach, next to an enemy, horde); plasma gunner dodge timed to the native shot; holy grenade re-searches on a look during the pending snap. Done in source (COMBAT142 "R20"); a live log is pending.

R19 (2026-12-19): melee attacks a target closing in (native approach lead to the damage window) and a target moving between sensor scans; an allowed_during_sprint swing starts in sprint natively; automatic weapon switching deferred by the user until melee is judged perfect. Done in source (COMBAT142 "R19"); a live log is pending.
R18 (2026-12-19, log follow-up): mouse movement is never a blocker (re-search from the new view); dodge terrain and budget; sword defense and "attack is the best defense when no HP is lost"; BetterInventory mastery adding (BI freeze lifted for that path only). Done in source (COMBAT142 "R18"); a live log is pending. Open: melee automation does not act with a ranged weapon out (no automatic switch to melee exists).
R16: boss void shields (shield vs exposed window for weapons, blitzes, abilities). Done in source; open: Voidstrike minimal charge to the cap, shock maul P2 primer on a shield.
R15: a needed dodge breaks sprint even with the key held (sprint resumes afterwards); movement toward an active hound/mutant/trapper is blocked briefly and the dodge may override held movement. Done in source.
R14: block counter and horde push enabled by default (one-time R11 settings migration; later user changes kept).
R13: guides are input only; every rule is decided by native source data for the best result (R12 3 rules re-checked against native numbers).

R12 (amendment, `ACTIVE_REQUIREMENTS.md` section R12), merged into this order:
- R12 1 -> item 5: a started swing keeps guiding on LARGE mouse moves too: retarget to the enemy nearest the new view inside the current action reach, reach contact, keep the combo; no wait or reset because of mouse movement; the feature toggle stays the deliberate off switch.
- R12 2 -> Done in source (see COMBAT142 R12 section); IO/live log pending. Was: after item 8: per-family Psyker staff strategy (all force staff families and Mk, primary / charged / partial / continuous), e.g. Inferno focus vs spread for DoT; real TTK, group damage, stacking, stagger, charge time, Peril, armor, priorities, talent synergies; IO as the measurement source.
- R12 3 -> Done in source (COMBAT142 R12 3 table); force push and Push,L follow-ups join item 8, wall placement deferred. Was: with R12 2: Havoc 40 melee Psyker guide rules (combo, talents, Peril, priorities, offense/defense), checked against native mechanics, no build dependency. Host darktide.gameslantern.com is blocked by the session network.

9. Remaining blockers and owner conflicts (R11 9): part 1 done in source (chain explained, defense commit veto yields to a native interrupt of the same attacker). IO correlation (R11 13) done in source (report terms add up, `CHAIN_LATE_R11` idle measure). Smoothness (R11 14) done in source (`SMARTPERF_R11`, basic fallback confirmed). REV2 section D: no-log items done (LIVE_TEST_PLAN 9v-9ac, horde preparation resolved natively). DEV30 Transonic block window credited; DEV_31 reconciled, DEV_32 Force Sword push follow-up and DEV_33 power maul impact blast and DEV_34 unmetered hammer / Eviscerator lane and DEV_35 Arc Maul shout projection and DEV_36 flamer gas value and DEV_37 Phosphor backblast done in source, DEV_38 plasma brace timing and DEV_39 P2 double shot partial, DEV_40 and DEV_43 reconciled, DEV_41 Arc chain, DEV_42 Bolt explosions and DEV_44 Rumbler M2 radius done in source; DEV_46-DEV_59 acceptance and DEV_60 packaging need an explicit command. DEV_39 items 2 and 5 reconciled; DEV_36/37/41 follow-ups done. Log 2026-12-19: L1219 fixes (crate error, holy grenade search look, budget clock) done in source; open findings in COMBAT142 "Log 2026-12-19" need a new log. Next: DEV_39 P4 value and DEV_38 group geometry; remaining REV2 items wait for a log; archived queue (REV2 11.8, `requirements_b18/IMPLEMENTATION_STATE.json`).

## Constraints (details in AGENTS.md)

Native mechanics verified in `native_source/` on demand. No tests, validation, compilation or SHA256 without explicit command. Commit and push after each logical change. BetterInventory frozen; SmartRecoil only on concrete need; no new parallel engine, input owner or collector. Horde announcements never cause passivity (R11 15).
