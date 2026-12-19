# WORK_STATE - offline-142

Updated 2026-12-18. Active command: `validation/NEXT_ACTION.md` (R11). Full state history up to R10: `docs/history/WORK_STATE_REV2_2026-12-17.md` (commit table by area); per-change detail: `docs/CHANGELOG.md`, `docs/COMBAT142.md`.

## Baseline

- OFF142 import `aeffb684`; native reference 1.14.3 `185d23f0`. BetterInventory and SmartRecoil unchanged since import.
- Nothing after REV2 is verified in game; no package, manifest or release approval (packaging only on explicit command).
- Archived plan paused by P0, scope unchanged: 31/63 units, 29/60 batches; current batch DEV_27 (R01-CONTACT) with MELEE02 / MELEE02-CROWBAR-MODE source work in progress. Exact state: `requirements_b18/IMPLEMENTATION_STATE.json` (`progress`, `current_work`, `units.*.partial_source`).

## Done (source only)

- REV2 P0 code slices, R4-R9 live-log fixes and audits: see the history file and CHANGELOG.
- MELEE02 checklist 1, 2, 5, 6 (pickaxe, P2 sword debuffs), 7; CROWBAR-MODE crowbar 1-5 and Transonic live mode (`c9f878a`).
- R10 Psykhanium shooting range as combat mission, dormant minions ignored by defense (`0593159`).
- R11 stage 1: start documents reorganized; full requirements in `validation/ACTIVE_REQUIREMENTS.md`.
- R11 item 2: SmartAbilities nil template fixed at the source (rawget over the strict native table).
- R11 item 8 (part): online ordinary/elite melee attack start from the replicated animation event (enemies_improved `anim_db`, live native timing) feeds the existing threat scan.
- R11 item 8 (part 2): hound leap start from the replicated animation event with native leap tti; cone-free push for a confirmed leap (native extra push within 5 m); push_follow_up holds LMB through the native duration element (and FGS find_target until its automatic fling). R13 recorded.
- R11 item 8 (part 3): proximity_horde dodge allowed under real pressure without a ready block; smart counter admits anim-event timing and holds the follow-up continuously; no dodge request while natively sprinting. R14: counter and horde push enabled by a one-time settings migration.
- R15: dodge exits sprint with the key held (one masked frame; hold resumes natively, toggle restored), forced side/back dodge axes for sprint and disabler/radial threats, movement component toward an active hound/mutant/trapper removed while tti <= 1.5 s.
- R12 1: started swing retargets to the enemy nearest the new view on large mouse moves (`contact142` steer mode).
- R12 2: per-staff strategy recorded in `docs/COMBAT142.md` (R12 section); Inferno DoT-lethal spread rule from a native warp_fire projection, spread-on-kill talent threshold, Voidstrike charged shot for armored single targets, `_armor_type` nil-zone fix.
- R12 3: guide text supplied by the user; rules checked natively and applied (Peril band for Warp Rider / Unstable Power, EK single-target LMB, Disrupt Destiny mark priority, FGS single-target middle/high wave); table in `docs/COMBAT142.md` R12 3.
- R11 items 5, 6: held sprint key no longer a hard trigger override (bounded verified sprint exit kept); started swing guided to contact, only a decisive turn yields (`_melee_decisive_move_r11`).
- R11 item 3: offense continues in native dodging/sliding/jumping/falling (trigger, executor, batch writer, sprint ready-up); automatic dodge no longer owns offense input or cancels the native route; dodge/jump not hard overrides, a physical melee dodge keeps plan/epoch/hold and replaces only automatic defense for 0.12 s; `no-target-in-reach-r11` split from the off-FOV reason; melee lane runs sensor-only (no camera writes) during an automatic dodge.
- R11 item 4 (part 1): combo Engine credits a hit that natively staggers or kills the committed incoming attacker before its tti and penalizes a verified no-stagger first hit; native projection via `SmartBeastPolicy:impact` with the running-action stagger reduction; `risk=` in CHOICE_NEXT15.
- R11 item 4 (part 2): interrupt credit for the attacker as a modelled cleave victim (native target_index, conservative slot); `root=` and `light_geo=` in CHOICE_NEXT15 explain a missing Light root.
- R11 item 7 (part 1): secondary cleave victims from the native sweep volume, hit order and hit mass (`sweep_victims_r11`); side enemies admitted into free cleave slots; the 360 turn prefers a committed attacker inside the same reach tier.
- R11 item 9 (part 1): plan -> native start chain explained (COMBAT142 R11 9); the defense commit veto passes a plan that natively interrupts the same attacker first.
- R11 item 13: IO melee report terms add up (`NATIVE_REPORT`, Core `melee_manual` includes the physical-LMB native path, `non_auto_window` split from unmatched); `CHAIN_LATE_R11` measures transition writes after the native opening; no attack waits on an IO report.
- R11 item 14: basic class-A fallback confirmed when optional search is deferred; R11 additions bounded; `SMARTPERF_R11` logs frames, long frames and per-owner optional CPU (engine vs mod cost).
- REV2 D: LIVE_TEST_PLAN scenarios 9v-9ac for R11-R17; horde special preparation resolved from native `active_duration` (not added, COMBAT142 P1 Horde).
- MELEE02-CROWBAR-MODE (DEV30): native toggle-with-block window (Transonic 0.75 s, P2/2h power sword 0.6 s) passes `edge_safety` and is not counted as lost offense (`toggle_block_covers_dev30`).
- Archived queue DEV_31 `MELEE02-HIT-MASS` reconciled with R11 7 (no code change); DEV_32 `MELEE03-FORCE-PUSH`: finder -> fling valued by its damage_target, precision-target reach instead of sweep reach.
- Archived queue DEV_33 `MELEE03-IMPACT-EFFECT`: power maul first-contact blast priced natively once per activation (`impact_explosion_dev33`, `IMPACT_BLAST_DEV33`).
- Archived queue DEV_34 `MELEE03-UNMETERED-LANE`: Ogryn 2h hammer and Eviscerator special L/H no longer refused by a fake zero-charge budget; lane power from the destination sweep; chain-only hammer windup 2 committed; native windup power hold steps valued.
- Archived queue DEV_35 `MELEE04-SHOUT-PROJECTION`: Arc Maul push follow-up shout valued by its native cone cohort and front delivery (`shout_cohort_dev35`), no chain AoE for a shout.
- Archived queue DEV_36 `R02-FLAME-VALUE`: ordinary flamer gas priced natively (nil zone, charge 1, target_index 1), center-mass aim, direct-pulse cone from the native flame size.
- Archived queue DEV_37 `R03-PHOSPHOR-VALUE`: Phosphor M1 backblast valued as control plus one conditional burn interval for neighbors inside its native radius (`backblast37`, `_phosphor_tick37`), no splash damage.
- Archived queue DEV_38 `R03-PLASMA-PLAN` (partial): earliest legal brace release option, early release when the current native charge already kills the single planned target (`SMARTPLASMA_DEV38`); group geometry per option not done.
- Archived queue DEV_39 `R04-SHELL-STATE` (partial): P2 double-barrel ADS shot forecast with the special shell when the clip holds 2+ (`prospective_special39`); loader transactions and P4 effects not done.
- Archived queue DEV_40 `F01-ECONOMY` reconciled (no code; concrete F02/F03/F04 units already done); DEV_41 `R01-ARC-VALUE`: Arc Rifle chain valued from the exact action's native chain parameters (`arc_chain41`, `arc-chain41`, `_arc_link41`).
- Archived queue DEV_42 `R01-BOLT-VALUE`: Bolt armed type at the exact native arming distance, conditional hitmass kill/stop and static stop explosions forecast with read-only native victims (`bolt_victims42`, `bolt42`).
- Archived queue DEV_43 `N02-ACCURACY` reconciled (native accuracy is per shot; Bolt explosions do not change eligibility); DEV_44 `R04-THUMPER-VALUE`: Rumbler M2 circle from native radii (`thumper44`, `native-thumper-m2-radius44`).
- Item 3 follow-ups: DEV_37 Phosphor rending priced for one follow-up shot (`_phosphor_rend37`); DEV_41 Arc jump LOS (`_arc_los41`) and depth 4-5 links; DEV_36 optional cone enumeration reconciled (not added).
- Log `console-2026-12-19-05.55.55` (Psyker staffs/force swords, Dauntless Eviscerator + crossbow) fixes L1219: crate error (`SmartSupportConsumableTransactions` frame-temporary Vector3 kept across frames, now `Vector3Box`); Dauntless holy grenade 75/83 cancelled by any mouse move in the pre-snap search stage (now re-based, snap deferred, own view probed); shared 3 ms budget used the 1 ms `os.clock` (now `Application.time_since_launch`). Findings without a fix in `docs/COMBAT142.md` "Log 2026-12-19".
- R18 (log 2026-12-19 follow-up): mouse look no longer cancels a snapped holy grenade/F aim (steering stops, release revalidates from the player view; SmartPet flame re-searches in 0.25 s without target skip); dodge terrain accepts a wall-limited dodge of at least 0.8 m (native dodge reach/cone, ledges and missing floor still veto); attack as defense: block and parry skip when the fresh melee plan natively staggers/kills the attacker first, or when a single ordinary hit costs 0 HP at full toughness and cannot cut the swing (Ogryn or stun_immune); BetterInventory allocates unlocked mastery points without the curio/godroll toggles; one precise family budget clock (`smart_time.cpu_clock`) replaces direct `os.clock` checks (COMBAT142 "R18").
- MELEE02-CROWBAR-MODE Saw: coating toggled ON and OFF by one native damage comparator with the rending ramp and shared stance hysteresis (R17, COMBAT142 "Saw coating").
- R16: boss void shield modeled natively in SmartMelee (victim health = remaining shield, per-hit cap, no control while stagger immune, break stagger only for captains); SmartAbilities shield veto kept except the fire grenade; rules table in `docs/COMBAT142.md` R16.

## Open problems (R11 log `console-2026-12-18-05.27.10`, hm_strain, Sister, chainsword_2h_p2_m1 Eviscerator + crossbow)

1. SmartAbilities: 43x `Archetype ability "nil" does not exist` (input error, F/G canceled), F/G=0. Fixed in source; needs a live log.
2. Melee idle between attacks: 66 plans, 24 auto requests, 23 accepted, 12 native starts, 0 special, 0 push_follow_up; deny counters off-fov-reacquisition-owner-Aiming 2263 (now split from no-target-in-reach-r11), manual-override 1367, not-normal-state 297 (state/dodge gates fixed in source); gate-no-native-envelope 1335 = crossbow frames; melee sensor empty 642/913. Melee sensor now publishes sensor-only during an automatic dodge.
3. Follow-through lost on small mouse moves. Fixed in source; needs a live log.
4. Group in melee stance not handled; proximity_horde rejections; three knock-downs. Online attack detection, hound leap timing/push and push follow-up fixed in source; need a live log.
5. Still open from REV2 (history file "REV2 - remaining"): live-log-driven deny/special refusal fixes, Sister talent rules, stalls, P1 Horde special preparation, R01-CONTACT ordinals 10, 12, 22, 24, 25, 27, 29.

## Continuation point

R11 stage 2: items 8, 3 and 4 part 1 done in source (need a live log). Saw coating, item 9 part 1, items 13 and 14 done in source. REV2 section D items doable without a log done (rest needs a live log or a packaging command). Archived queue: DEV_31 reconciled, DEV_32 to DEV_37 done in source, DEV_38 and DEV_39 partial, DEV_40 and DEV_43 reconciled, DEV_41, DEV_42 and DEV_44 done in source (DEV_45 already implemented, DEV_46-DEV_59 acceptance and DEV_60 packaging need an explicit command). DEV_39 items 2 and 5 reconciled; DEV_36/37/41 follow-ups done. Log 2026-12-19 fixes L1219 done in source (crate error, holy grenade search look, budget clock); R18 done in source (look after snap, wall-limited dodge, attack as defense, BI mastery points). Next: a new log to check L1219 and R18 and their open findings (COMBAT142 "Log 2026-12-19"); DEV_39 P4 stun/rending value and DEV_38 group geometry (source), then live logs; item 14 log check: `SMARTPERF_R11` long frames vs owner max ms; item 13 log check: `CHAIN_LATE_R11 late_gt_100ms` and `NATIVE_REPORT non_auto_window` vs `unmatched`; item 7 remainder (360 turn by group value, crowd sensor ray budget) stays optional. Item 4 log check: `light_geo=B-dropped` on decisions a Light would win (NEXT22 A-over-B root rule). Item 3 findings: INPUT_SENT 12 = NATIVE_START 12 (no lost input); idle from no target in reach, user hard overrides, dodge/state gates (fixed). SmartAbilities wall placement deferred (guide follow-up).
