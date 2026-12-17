# REV2 recovery on offline-142, 17 December 2026

Live regression. Acceptance pending. Reviewed all 18,525 lines from startup at 07:09:58.543 UTC through shutdown 08:02:08.494 and [Log end]. Input SHA256 bba0cb860f9443f7f5ea1bc0df0398cc188d4931618697ef9b29a02ba6d940d2. No raw log in Git. Development base 20615ea8. The 1712-01 archive with requested hash ed762a47... was absent. The older split OFF142 is a different snapshot. The client identifies 1.14.0-b842021, content 143716. Reference 1.14.3 is pinned below. Startup labels (Core HOTFIX144, Defense NEXT27, Abilities NEXT27, Melee NEXT22 and engine 1.5.0-next18, Aiming 146_27 and pipeline 0.1.31, Gore 2.1.6, Matchmaking 1.3.6) are mixed component labels. No per-file or client template identity can be inferred for this run from them, the other module hooks or the BI marker.

## Baseline

One exit per mission interval. Excluded loading, hub and duplicated state/unload totals. Synchronisation, focus changes and disabled states remain inside these elapsed intervals. They are not active control time. Default ability profile.

| Lines | mission | UTC | scans / ready / proposals / F or G | IO channel / personal |
|---|---|---|---|---|
|4146-7112|km_heresy|07:12:54.666-07:34:15.159|4812 / 2613 / 0 / 0|14863 / 945|
|9044-9266|km_enforcer_twins|07:36:04.703-07:36:28.955|95 / 14 / 0 / 0|191 / 0|
|10829-10989|km_station|07:37:26.926-07:37:32.854|22 / 9 / 0 / 0|0 / 0|
|12407-12605|km_heresy|07:38:18.412-07:38:31.505|53 / 39 / 0 / 0|112 / 0|
|13913-17424|core_research|07:39:12.751-08:01:16.130|4862 / 2234 / 0 / 0|19667 / 601|

Short attempts left at 9161, 10901 and 12504. No inferred cause. 9844 scans, 4909 ready samples, no native activation or spend. In attempt four alone (12576-88), Syringe transition unknown 39, Whip no opportunity 38 and defense window 1. In long missions respectively (7082-94, 17391-17403) Syringe unknown 1257 / 1569 with 1217 / 1307 combat-ready samples. Whip no opportunity 1270 / 1262 and manual owner 687 / 615 with 1920 / 1606 combat-ready samples. Counts overlap. This class has no commandable pet.

Long missions only, lines 7037-7112, 7134-66, 17346-17424, 17446-80. Values below follow mission order.

* chainsword_2h_p2_m1 plans 156 / 47, requested 65 / 16, accepted 62 / 16, sent 18 / 3, auto native starts 18 / 3. Events can cover multiple phases. Of 140 / 55 starts, 122 / 52 unknown, none proven manual. Light 126 / 49, heavy 14 / 6, special attack and push follow-up 0. These are attack kinds. Toggle activity is separate. Owned windows 14 / 3, local complete contacts 6 / 1. IO hooks 517-590 and Core fallback 0 / 0. Client melee candidate damage reports 355 / 170, all unmatched, no real auto sample. No basis to transfer these to auto or equate incomplete observations with interruptions.
* Selected 369 / 93, veto 76 / 43, no turn 78 / 9, turn requested 4 / absent. Sensor populated 747 / 158 against empty 2040 / 3264. Melee camera assist 14 / 0 in 2787 / 3422 frames. R8 eligibility 0 in 308 / 204, unknown native action 97 / 27. Trigger 280 / 281 starts and 279 / 281 observed shots, separate counter channel 0 / 0. Guide arrivals 398 of 1730 and 275 of 1414. Switches 207 / 151, point rays 156413 / 109226. None of these measure accuracy.
* Dodge considered 435 / 430, no request 405 / 422, proximity 222 / 197, local rejection 50 / 213, preempt candidate 16 / 14, preempt request 13 / 0, new 23 / 6, native 8 / 3. Short attempts add 3 proximity and 6 local. Guard considered 210 / 187, no plan 167 / 170 including ranged weapon 164 / 168, late 41 / 17, ready 2 / 0. Inject 1150 / 281 vs ACK 65 / 14 have different scopes. Hard retry, 360 dodge, critical guard, push, parry and counter paths report zero. High 27 / 14 and critical 8 / 10. Sprint reload holds 245 / 137. Incoming reported 3694 / 9322 cannot measure HP loss.
* Verified 379 main and 254 renderer stalls across the whole file, 112 Panic start/resolve pairs. In long missions 48 / 99 main, 30 / 52 at least 500 ms, max 826 / 3233 ms, 37 / 63 Panic starts. Deepest frames fence 35 / 75, Lua 8 / 15, application 2 / 4, full GC 2 / 0, window 1 / 5. Main and renderer overlap. Focus near worst window stall. Fence waits also during combat. Shared deadline 7727 / 4377, allowance 4007 / 2817, distinct from individual planner decisions. No sub-threshold frame distribution or causal mod profile in this file.
* Separate observations include 145 ItemPackage rows (141 and 4), 74 Wwise prayer husk warnings, 205 unknown Gore profiles, 11 resend warnings, title retries and network changes around transitions. Scanner / BI diagnostics, heap totals and hub Curio material warnings do not prove a stall source or mission purchase. No Smart mod error explains this run.

## Incident reconstruction

* 07:13:21 early collapse with three close, HP .79, toughness .22, no F/G. 5395-96 Mutant at 2.23 m, predicted .061, request age .204, older confirmed dodge 3.965. 5453-54 caught after a start .322 earlier. 07:27:21 and 07:28:26 down after pressure, incomplete or late threat. 6156 and 14016 Hound latches cannot identify attackers. No pounced or dog incident. Only Burster text is a startup label at 822. No explosion count possible.
* 14908-09 runtime Mutant .97 m, .035 TTI rejected as nonlocal. 15682-83 caught at 1.06 m during a dodge started .160 earlier. All four Mutant incidents in focus. Five nets 6143-44, 6770-71, 15717-18, 15955-56 and 17063-64 all seen-not-active with no current record. Third latch is Mutant. Fourth Trapper at 11.20 m, request age 67.137. Last at 1.94 m. Last SMARTFOCUS65 state was false at 6771 and 17064, true at the other three. A latch is not attribution.
* 16177 HP .12 under pressure without a candidate, 16655 six close HP .39, 16686 five HP .30, 16691 down, 16792 dead. 16910-39 two block starts and a heavy_1/light_2/light_1 proposal only. 16961 HP .10, two close, 16974 down. Focus lost 07:59:28.468, back 43.934, lost 46.344 until 08:01:14.450. Six close at 17058, switch 1.7 to 2.2 m at 17062, net, downs 07:59:58 and 08:00:31, death 08:01:11. Total downs 8 / 15, deaths 0 / 3. Physical idle boundaries cannot be determined.

## Blocker decisions

Keep A for native legality, actual risk, focus, authorization and deliberate physical control. Use B to rank or re-evaluate. C is observation only. Idle input never requires a key to unlock an enabled action. Distinguish rejected legal opportunities, ineffective executions, no legal reaction and insufficient evidence. No second controller.

* SmartCombatManualOverrides observes the cache before _sa_parse_input, ahead of automatic attack injection. Raw buttons alone cannot prove automation. SmartAbilitiesActionCoordinator.base_snapshot checks the previous same-player physical delegation with current hold, configured melee mode, no new edge or guard latch. SmartAbilitiesPolicy.candidate retains real overrides (A), permits delegated gaps, moves Faith time estimates to ranking (B), and the coordinator admits a fresh legal idle window after sweep. Native incompatibility still yields to the next window. No inference that all MANUAL_OWNER samples were wrong.
* SmartCombatAbilityCompatibility.equipment_transition12 originally treated the Syringe kind as an unknown graph. Recognize only the selected dedicated item and template in either slot. Keep unknown graph rejection and current handler validation (A). Whip previously lost the ordinary cone when PlayerUnitTalentExtension returned nil for an absent rule. Use the native flat direction, displaced sphere and strict hit dot of ActionDauntlessWhip, including a single immediate or full-resource opportunity. Preserve LOS, shared pool, payment and active state. For Syringe an injured or downed sighted ally must match the close/lunge target finder again before select_lunge_or_use. Existing InputRuntime and NativeSettlement observe native use and return. No self-target fallback. Unit tests cover slots, opportunity and staged inputs, not network healing, full rotations or every talent.

## REV2 changes by area

Source changes only; none verified in game. Commit messages carry the details.

| Area (REV2) | Commits | Change |
|---|---|---|
| P0-B F/G | `0024b7f`, `8a656eb` | Sister Syringe slot transitions, Whip native cone opportunity, delegated gaps instead of MANUAL_OWNER veto; ordinary F/G forecast no longer starved by the optional budget |
| P0-C melee | `204c13c`, `a16af97` | Point-blank Mk sweep acquisition, retained witnessed windups, legal basic roots on planner expiry; per-mission trigger deny reasons |
| P0-D defense | `486fa97`, `bb70158`, `d5b563b` | Net flight and crossing disablers beyond stale target ids; native push geometry and Poxburster contact vs escape; ranged push for ordinary horde and Hound despite an available dodge |
| P0-A manual priority | `5dbe292` | Guard, camera and reload yield to deliberate sprint edges |
| P0-E aiming | `12c716d` | Single-shot aim held through native emission; current threats ahead of optional scans |
| P0-F specials | `38c265c`, `20615ea`, `2afb82a`, `de39294`, `bd890e1` | Crowbar route and verified flag change; activation and toggle observed through the real read proxy; chainsword activation primed into held special sweeps; per-mission special refusal reasons |
| Archived queue DEV27 R01-CONTACT | `96fc29d`, (this commit) | Native ranged push geometry follows inner/outer half-angles and the native weak push; `SMARTPUSH_BRANCH27` per mission. Staff and Lasgun P2 held light/heavy routes re-checked against 1.14.3, already exact since `98acd21`; Bolter / Bolt pistol bash join the direct hip-shot vs contact comparison while the bolt-shell explosion cannot arm at contact; Phosphor whip kept out (unpriced burn) |
| R4 live log 2026-12-17 | (this commit) | Corpse (ragdoll) in front of a living target no longer vetoes the automatic hitscan shot; Whip only for groups or a priority target not whipped in 6 s, Faith debit after our input settles the Whip; Custom melee profile may turn off-FOV like Semi Rage / Rage; `SMARTHIT13_STAGES_R4` for ranged IO attribution |
| R5 user follow-up | (this commit) | Whip priced from native mechanics (no timer / group-only rule); Syringe opportunities widened and Faith shared with the Whip; bounded pull to the chosen point before automatic shots (`SMARTPULL_R5`); best point of an admitted unit searched inside its silhouette beyond the FOV edge; F/G audit of all classes (Sister buff drone, Broker stimm field self benefit) |
| P0-G / 8.1 measurement | `94cd4c6`, `b013cf1`, `d1c6007` | Client melee and ranged damage reports paired with recent exact local contacts; measurement map |

## Measurement map (REV2 8.1)

Per-mission log lines at gameplay exit, read together with InformationOverload. No separate aggregate line: these already cover every category.

| Category | Lines | Auto / manual / unknown |
|---|---|---|
| Damage base (IO) | `SMARTDAMAGE44 summary`, `SMARTDAMAGE44 scope=...` | `melee_correlated`, `melee_client_rpc`, `melee_manual`, `ranged_client_rpc`, `ranged_client_unpaired`; per-source `auto_*` |
| Ranged | `SMARTHIT13`, `SMARTNATIVE146`, `SMARTTRIGGER49`, `SMARTAUTO143_BOUNDARY`, `SMARTMANUAL146` | shot ledger by owner |
| Melee | `SMARTMELEE NATIVE_REPORT`, `REPORT_SCOPE143`, `DAMAGE_ATTRIBUTION_NEXT11`, `WEAPON_RUNTIME_R3`, `CONTACT43` | `matched_auto`, `client_rpc_auto`, `manual_assist`, unmatched reasons |
| Defense | `SMARTDODGE58`, `SMARTDEFENSE_NEXT26`, `SMARTDAMAGE44 incidents` | incidents keep `attribution=UNKNOWN` |
| F/G | `SMARTABILITY NEXT27`, `NEXT26_VETO`, `SMARTFAITH51`, `SMARTTX144` | transactions by strategy |
| Planner, budget | `SMARTDECISION141 SUMMARY`, `SMARTMELEE BUDGET42` | - |

## Blocker audit (REV2 0.2, 10.1)

| File / function | Call path | Historical reason | Evidence | Class | Decision | Effect in play |
|---|---|---|---|---|---|---|
| `SmartMeleeChargeAndExecutionState.lua` `record_melee_report`, `SmartMeleeSwingTelemetry.lua` `match_report44` | Core `AttackReportManager.add_attack_result` -> `SmartDamageEvidence` -> SmartMelee attribution | Accept only a report inside the synchronous `ActionSweep._do_damage_to_unit` scope; no temporal match | Client melee reports 355 / 170, all unmatched; native 1.14.3 `rpc_add_attack_result` adds client reports later, outside that scope | C (attribution) | Fixed: client reports pair with the oldest unused exact local contact of the same victim, profile name and epoch within 1.5 s (`match_client_report143`); mixed manual/auto candidates stay unresolved; provenance `CLIENT_RPC_AFTER_EXACT_LOCAL_CONTACT`, origin `AUTO_CLIENT_RPC_CORRELATED` | No action gate changed. Auto melee damage becomes measurable on clients; new counters `melee_client_rpc`, `melee_manual`, `client_rpc_auto` in the mission summaries |
| `SmartCombatNativeShotHooks.lua` `_smart_damage44_shot_witness`, `SmartDamageEvidence.lua` `_process_attack_result` hook | Core `add_attack_result` -> shot witness -> `attack_processed` -> SmartAiming shot model | Witness only inside the synchronous `RangedAction.execute_attack` call | Native 1.14.3 `Attack.execute` adds reports only on the server (`attack.lua` ~394-396); clients receive them via `rpc_add_attack_result`, so client hits never got a `shot_id` | C (attribution) | Fixed: client report pairs with the oldest unused exact local hit of the same attacker, victim and profile name within 1.5 s; `shot_id` without the damage-equality check (server damage may differ from prediction), provenance `CLIENT_RPC_AFTER_EXACT_LOCAL_HIT`; host path unchanged | No shot or decision gate changed. Counters `ranged_client_rpc`, `ranged_client_unpaired` in SMARTDAMAGE44 summary |
| `SmartCombatInputArbitration.lua` `block_no_plan_ranged` | melee threat -> single block plan with ranged weapon wielded | Count of missing block plan | 164 / 168 in the REV2 log; native 1.14.3: no ranged template defines a `block` action | A (native) | Kept. Not a veto: the path continues to ranged push and dodge. REV2 6.1 forbids a new default automatic weapon switch | Counter only |
| `SmartDefenseCombatDecisions.lua` `_ranged_push_worthwhile` | arbitration -> `_request_ranged_push` | Prefer dodge whenever available and budget not scarce | With a ranged weapon an ordinary horde swing had no push (dodge available) and its dodge was held to the final ~0.28 s (`horde_dodge_suppressed`) | B used as veto | Fixed: available dodge no longer vetoes push for an ordinary horde swing or a Hound targeting the local player; elites, bosses and full-magazine reload keep the last-resort rule | Native push/bash used against ordinary horde and Hound while holding a ranged weapon |
| `SmartDefenseCombatDecisions.lua` dodge admission, `not_local` | threat -> dodge admission | Never dodge an off-target or non-intersecting attack | Mutant .97 m / .035 TTI rejected as nonlocal (log 14908-09) | A for melee without intersection; was over-strict for disablers with stale `target_me` | Already fixed in `486fa97`: a disabler whose path intersects (live window, motion intercept, net envelope) is admitted despite a stale target id; retry while the disabler stays unresolved | Disabler escape no longer lost to replication lag |
| same, `proximity_horde` | heuristic horde pulse -> dodge admission | Heuristic TTI must not spend dodges for one close poxwalker | REV2 5.1a | B | Kept for dodge only (block and push still evaluated); `486fa97` admits it when the same attacker already hit the player with 2+ melee around | No dodge spam; real hits still answered |
| `ResponsiveTrigger.lua` `native_counter_delta146` (`SMARTAUTO146 counter_shots`) | ResponsiveTrigger route only | Separate native counter channel | 0 / 0 while `SMARTTRIGGER49` observed 279 / 281 shots | C (telemetry of an unused route) | Kept; not a fire gate | None |
| `SmartAimPriority.lua` `offensive_class14613` | candidate ranking | Shooter rank only with native action, LOS and confirmed target role | REV2 6.1a | B | Reviewed: a gunner without that proof still gets `ranged-preventive17` (rank 1, score 62) while a ranged weapon is wielded and wins ties over rank 0 | Preventive shooters already ranked; no change |
| `SmartAimingTargetSelection.lua` `rear360_permission`, acquisition `fov_rad` | target discovery outside the cone | Aim profile, `rear360_*` settings, cursor, manual input, sprint, spectator/trust clearance | REV2 6.1a | A (explicit user settings and authorization) | Kept; turning beyond the configured cone stays with rear360 under those settings | Next live log: read rear360 refusal reasons and `SMARTCLOSE146` before changing anything |
| `SmartMeleeTrigger.lua` `T:deny` reasons (`off-fov-reacquisition-owner-Aiming`, `no-plan`, `native-windup-branch-unverified`, `attack-would-break-defense`, ...) | automatic melee trigger admission | Fail closed on unverified native state | Veto 76 / 43 and sensor empty 2040 / 3264 in the REV2 log, but the reasons were only readable with a manual console command, so the dominant gate cannot be identified from that log | unresolved (A/B mix) | Added per-mission `SMARTMELEE TRIGGER_DENY_REV2` with the top 10 deny reasons and top no-plan reasons; no gate changed without evidence | Next live log names the gate to fix |
| `SmartAimingMeleeAssist.lua` close-360 physical-input check | off-FOV melee turn | Unknown physical attack input fails closed | Native 1.14.3 `pressed`/`held` actions use boolean defaults and combiners, so "unknown" occurs only on a read error | A | Kept | None |
| `SmartMeleeSpecialInputTransactions.lua` `special_input` gates (`_smart_melee_special_admission146`) | planned special edge -> native admission -> input | Native slot, charge, peril, two-stage and graph checks | `special=0` in `WEAPON_RUNTIME_R3`; the refusal reason was overwritten every call and never reported | unresolved (mostly A) | Added per-mission `SMARTMELEE SPECIAL_REFUSAL_REV2` (top 10 reasons, frame counts); no gate changed without evidence | Next live log names the special gate to fix |
| `SmartMeleeSpecialResourcePolicy.lua` `arc_should_deactivate` | powermaul_p3_m1 arc mode OFF | Deactivate only after a quiet period, no native action, no manual input, no defense | REV2 7 (no oscillation) | B, justified | Kept: deactivation requires a sustained quiet engagement corridor from a fresh Core scan | No ON/OFF oscillation from this path |
| `SmartMeleeSpecialSemantics.lua` `special_behavior`, `SmartMeleeChainSearch.lua` | special edge classification and search | A second press of an active powered special is not another activation | REV2 7 (persistence) | B, justified | Kept: automatic OFF exists only for the arc maul; an active Power Sword / Force Sword style special is `utility` (no re-press); transonic and Crowbar mode toggles only via the preferred special edge | Active specials stay active; no oscillation path found in source |
| `SmartAbilitiesActionCoordinator.lua` ordinary F/G forecast (`SmartAbilities.OrdinaryForecast20`) | F/G proposal -> `run_family_optional` | Ordinary (non-urgent) F/G candidates treated as optional work in the shared 3 ms allowance | REV2 log: 12104 DEADLINE_EXPIRED and 6824 SHARED_ALLOWANCE_EXHAUSTED in the two long missions; F/G 4909 ready samples, 0 proposals; a denied run sets `rejected.global=optional-budget21` | B/C used as A (basic action depending on optional budget, REV2 8) | Fixed: starvation guard - after 0.5 s without a successful ordinary forecast, run it once outside the allowance with its own 1.5 ms CPU cap (at most every 0.5 s); a capped partial result is discarded. Counters `ordinary_budget_guard_rev2`, `ordinary_budget_guard_capped_rev2`. Limits not raised | F/G gets evaluated under load instead of starving; worst-case extra CPU 1.5 ms per 0.5 s |
| `SmartAimingTargetEvaluation.lua` `optional18` callers | target discovery and ranking | Extra challengers, ranking and AoE under the optional allowance | REV2 8 | B | Kept: reticle, current target, stock target, Core's nearest pressure and one shooter are mandatory seeds outside the budget; only extra challengers are optional | Basic aim not starved |
| `SmartPetThreatTracking.lua` `SmartPetCommander.PrimaryShortlist19` | ordinary pet command target (Arbites whistle) | Ordinary target shortlist only inside the optional allowance | REV2 8 (same pattern as F/G) | B/C used as A | Fixed with the same 0.5 s starvation guard and own 1.5 ms cap; rescue targets were already outside the budget | Command target chosen under load |
| `SmartDefenseCombatDecisions.lua` `Core.GauntletContact49` | Gauntlet / direct contact offer vs ordinary shot | Optional comparison | REV2 8 | B | Kept: the ordinary shot remains available when the comparison is skipped | None |
| `SmartAbilitiesPolicy.lua` `faith_opportunity143` Banner | Sister F/G Banner proposal | Banner only with an ally near | Native 1.14.3 `DauntlessBannerSystem` gives the toughness bonus to every allied player in line of sight, owner included (`dauntless_banner_extension.lua` relation `allied`) | B used as A | Fixed: heavy local fight (5+ unstaggered, boss, 2+ elites, or toughness < .5 with pressure) also proposes it without allies (`banner-self-pressure-rev2`); team rule unchanged | Banner usable solo under real pressure |
| `SmartDefenseCombatDecisions.lua` `_ranged_push_geometry25` (native push branch) | `_ranged_push_worthwhile` -> `_ranged_push_timing` -> geometry | Target only inside the outer half-angle times `outer_push_angle_modifier` | Native 1.14.3 `push_attack.lua` 48-83: a unit inside the inner OR the outer half-angle is hit (each with its own modifier); `action_push.lua` 79-88: a weak push (stamina < `push_cost` * `push_cost_multiplier`) applies the outer profile to every overlapped unit without an angle test | B (over-strict geometry) | Fixed (DEV27 R01-CONTACT, Flamer and every ranged `kind=push`): angle gate = max(inner, outer) with their modifiers, no angle gate for a native weak push; unknown stamina keeps the angle gate; branch (inner / outer / weak / unknown) recorded per request in `SMARTPUSH_BRANCH27`. No damage credited to any push, push never offered as an offensive contact | Ranged push no longer refused for a unit that the native push would hit |
| `SmartAbilitiesActionCoordinator.lua:802-803` RMB fallback -> `SmartAbilitiesPolicy.lua` `MANUAL_OWNER` | F/G candidate | Fallback to cached `action_two_hold` | `_sa_parse_input` runs at `SmartCombatManualOverrides.lua:765`, before synthetic block writes the cache (842, 1185+) | A (physical input) | Kept: an automatic block does not veto F/G | None |
| `SmartAimingWeaponAndVisibility.lua` `shot_first_hit30` | auto trigger fire gate: first unit on the shot ray must be the target | Any other unit first = blocked | R4 live log: `other_unit` 75770 ray rejections; native 1.14.3 `HitScan.process_hits` only pushes a ragdolled unit (`attack_ragdoll`) and continues without consuming hit mass | B (artificial) | Fixed: a ragdolled unit before the target is passed (`native_ragdoll_pass`); allies were already passed through `friendly_hit_mass = 0` | Corpses no longer stop automatic shots |
| `SmartAbilitiesPolicy.lua` `faith_opportunity143` Whip | Sister F/G Whip proposal | One close ordinary enemy, full Faith or any priority target was enough (`whip-forward-contact`) | R4 live log: 39 Whip requests, Faith spent on one Hound three times | B (too loose, not a blocker) | Now a group (3+ in the native cone, or 2+ with priority, two close, danger or 4+ unstaggered near) or a priority target not whipped within 6 s | Whip used as a group / priority tool |
| `SmartAbilitiesActionCoordinator.lua` `finish` Whip settlement | Whip transaction -> retry gap | Without an observed native start every Whip was unconfirmed / manual-takeover -> fast retry | R4 live log: `native_action=false resource=false` while balance 100 -> 81; native `action_whip_left` `consume_usage_cost_at_start` | B | Fixed narrowly: a combat-pool debit after our issued input marks the payment (normal retry gap, counter `whip_paid_unverified_r4`); still not a hit receipt. Native start detection remains open | No repeated paid Whips from fast retries |
| `SmartMeleeTrigger.lua` turn intent, `SmartAimingMeleeAssist.lua` close360 / rear counter / `turn_intent_valid` | off-FOV melee turn | Only Semi Rage and Rage profiles | R4 live log: profile `custom`, `off-fov-reacquisition-owner-Aiming` 1796, `TARGET_NO_TURN` 16 | B | Custom added (Legit stays in the cone) | Melee can turn 360 with the Custom profile |
| `SmartMeleeChargeAndExecutionState.lua` press -> release | auto melee request -> `INPUT_SENT` | - | R4 live log: `AUTO_INPUT_ACCEPTED` 13, `INPUT_SENT` 2, `manual-override` 4336 (user mostly attacked manually), owned cancel reasons empty | Open | Not changed: no provable artificial gate; check press-without-release in the next log | - |
| `SmartCombatNativeShotHooks.lua` hitscan stages | `ActionShootHitScan._shoot` -> `HitScan.process_hits` -> `RangedAction.execute_attack` -> client pairing | - | R4 live log: `ranged_candidate auto_reports=0`, `ranged_client_rpc=0`, `ranged_client_unpaired=0` (no local hit was recorded); `SMARTSHOT_HOTFIX6` decode layout OK | Open | Counters per stage in `SMARTHIT13_STAGES_R4`; fix once the next log names the stage | - |
| `SmartAbilitiesPolicy.lua` `faith_opportunity143` Whip (R4 rule) | Whip proposal | R4: group only, 6 s per priority target | User: no artificial blocker. Native: 20 Faith, `ignore_stagger_reduction`, stagger x1.5, electrocution 2 s (`max_stacks_cap` 1, no refresh), power lerp(1/4,1,easeInCubic) by distance | B (artificial) | Replaced by a value of all enemies in the native cone (elite/special/threat weights, still-electrocuted enemies x0.35) vs Faith (lower bar at the cap or in danger; Syringe reserve) | Whip used where it buys stagger/shock, never re-whips a shocked Hound |
| `SmartAbilitiesPolicy.lua` `faith_opportunity143` Syringe | Syringe proposal | Ally below 65% hp AND extra pressure | Native: 75 Faith, 100 golden health, 25% self heal; R4 log 0 uses (weapon action 463 - native admission, Faith 305) | B (too strict) | Ally below 50%, below 80% in a fight, or below 95% with Faith at the cap. Native precision ally targeting (0.1 deg under the crosshair) still needs the camera on the ally: open, next step | More Syringe uses when an ally is in view |
| `SmartAimingTriggerAndLedger.lua` responsive `target` | automatic fire admission | Zone alignment only for a single-shot lock; otherwise any centre-ray contact with the unit fires | R4 log: 228 auto shots, 271 locks, user reports hip shots passing by | B | Bounded pull (<= 0.30 s) to the chosen zone / point for non-continuous hitscan, then fire | Hip shots land on the chosen point |
| `SmartAimingTargetEvaluation.lua` `_evaluate_enemy` post-admission search | point choice of an admitted ranged unit | Points beyond 18 deg from the camera centre never inspected | User: target caught at the FOV edge gets a leg shot instead of a head one-shot | B | Search bounded by the admitted unit's silhouette from its admission angle (cap 40 deg); acquisition stays FOV-bound | Best point (head) chosen after acquisition |
| `SmartAbilitiesPolicy.lua` Sister buff drone, Broker stimm field (+ `SmartAbilitiesResource.lua` eligibility) | F/G proposal | Elite / pressure only with an ally near | Native `ProximityDauntlessAreaBuffDrone` / `ProximityBrokerStimmField` buff every allied player in range, owner included | B (artificial) | Self-benefit routes added | Used when alone |
| F/G audit, all classes (R5) | `candidate` per kind | - | Reviewed: dash / charge forward-input rule is bypassed for every class that has them (`opportunity54_classes`); cooldown F/G have the cap-waste route (`Resource142.proactive`); grenade thresholds protect finite charges and have a cap renewal route; Arbites charge low-health (hp <= 25%) and dash toughness < 15% kept as real risk | A / B justified | No further change | - |

## P1 Horde Awareness (REV2 9) - source-only, not confirmed in game

Native signal: `HordePacing._trigger_pre_stinger` / `_trigger_stinger` -> `FxSystem.trigger_wwise_event` (host) and `FxSystem.rpc_trigger_wwise_event` (client). Pre-stinger events `*_2d` (ambisonics) mark the announcement; stinger events `*_3d` carry the horde position. Native `PRE_STINGER_DELAYS` is 7 s for ambush and far-vector hordes; it is only a hint.

| Part | File | Behaviour |
|---|---|---|
| Context | `SmartCombatHordeContext.lua`, `SmartCombatFeatureBridge.lua` | Phases `announced` (TTL 15 s), `approaching` (TTL 30 s), `present` (6+ enemies within 10 m reported by a consumer; ends after 6 s without evidence), `ended` / `expired` (readable 5 s). API `horde_context_rev2`, `horde_phase_rev2`, `horde_note_pressure_rev2`. Reset on scene exit |
| Telemetry | `SmartCombatCore.lua` | `SMARTHORDE_REV2 hooks= announced= approached= present= ended= expired=` per mission |
| SmartAbilities | `SmartAbilitiesActionCoordinator.lua` scan, `SmartAbilitiesPolicy.lua` `candidate` | Reports near count; +3 ranking for group abilities that already have a current reason while a horde approaches or is present. No new reason, no delay, no veto (`HORDE_CONTEXT_ONLY`, `EMERGENCY_OVERRIDE`) |
| Not used | SmartRecoil (by rule), SmartDefense, SmartAiming, SmartPetCommander | Current threat decides; no horde input needed |
| Open | SmartMelee special | Cost-free preparation of a holdable special before an approaching horde needs per-family drain data; not done |

# SmartTide OFFLINE-142 - system walki

Bazę OFF142 (`aeffb684`) zaktualizowano do [Darktide 1.14.3](https://github.com/Aussiemon/Darktide-Source-Code/commit/185d23f0469d9e90bf3db0f91dae99052ff35935). Katalog dotyczy tych źródeł. Dostępność przedmiotów na koncie, mapowanie po stronie serwera i powodzenie akcji w grze pozostają do sprawdzenia.

## Zakres danych

- [Umiejętności](abilities142.csv) zawierają 70 definicji ośmiu archetypów, łącznie z nieaktywnym rozkazem i techniczną pulą Faith. Puste pole oznacza brak deklaracji. Czas bazowy to koszt podzielony przez przyrost bez efektów, pauz i wydatków. Koszt strzykawki Brokera zależy od profilu.
- [Szablony](weapons142.csv) obejmują 218 wpisów rejestru. W 77 melee i 66 dystansowych słowa kluczowe i nazwa Mk w UI są zgodne. `missile_launcher` jest Blitzem. `needlepistol_p1_m3` i widoczny w UI `laspistol_p1_m2` wymagają potwierdzenia mapowania. Kolumny akcji obejmują deklaracje dosłowne. Przejścia warunkowe, generowane akcje i koszty ocenia właściciel w czasie gry.
- [Talenty](talents142.csv) indeksują bloki deklaracji, ich pozycje i bezpośrednie odwołania do zdolności, reguł i buffów. Zależności tworzone przez funkcje oraz aktywny zestaw gracza wymagają odczytu w grze.

Odtworzenie katalogów z katalogu głównego repozytorium wymaga Pythona i biblioteki Lua 5.4.

```sh
python3 -B validation/harness/combat_catalog142.py
python3 validation/harness/lua54.py run validation/harness/ability_catalog142.lua native_source/Darktide-Source-Code-1.14.3 > docs/abilities142.csv
```

## Właściciele decyzji

SmartCombatCore zbiera zagrożenia i rozstrzyga wejścia. SmartDefense ocenia kontakt, osłonę i drogę uniku. SmartMelee buduje graf z aktywnego szablonu i sprawdza skutki kolejnych akcji. SmartAiming prowadzi kamerę i oddzielnie obsługuje wyzwalanie ataku. SmartAbilities wybiera F/G i kontroluje przejścia, a SmartPetCommander obsługuje osobny cykl rozkazu gwizdka i czaszki. Do decyzji o wydaniu zasobu potrzebne są dostępność akcji, cel i obserwacja bieżącego właściciela.

W źródłach gry `PlayerUnitAbilityExtension` obsługuje ciągły przyrost, pauzy, koszty i modyfikatory. Talenty `veteran_grenade_replenishment` i `adamant_grenade_replenishment` uruchamiają własny licznik dopiero przy niedoborze. Zwroty warunkowe po zabójstwach, trafieniach lub aktywacji talentu (m.in. Broker, Zealot, Ogryn, Cryptic) wymagają odczytu otrzymanego ładunku. Psyker uwzględnia Peril, a Dauntless korzysta ze wspólnej puli.

### Dauntless

SmartAbilities odczytuje parę założoną na F i G. Wszystkie sześć aktywnych umiejętności korzysta z jednej puli `combat_ability`. Bazowo mieści ona 100 punktów i odzyskuje 1 punkt na sekundę. W trakcie gry liczy się bieżący koszt po modyfikatorach i rzeczywiste saldo. Techniczna siódma definicja nie dostaje wejścia.

| Wybór | Koszt bazowy | Decyzja i przebieg |
|---|---:|---|
| Whip | 20 | W stożku wyznaczonym przez talent musi być ważny przeciwnik lub co najmniej dwóch bez ogłuszenia. Jedno wejście prowadzi przez dobycie i celowanie do pierwszego lewego uderzenia. Bez ponawiania HOLD. |
| Banner | 100 | Potrzebny jest sojusznik w pobliżu i presja grupy, elit lub bossa. Aktywny buff blokuje powtórzenie. Puszczenie przycisku pozwala grze przejść od celowania do rozstawienia. |
| Buff Drone | 50 | Grupa w zasięgu impulsu, boss lub ważny przeciwnik przy sojuszniku. Rozstawienie obsługuje natywna akcja wyposażonego slotu. |
| Syringe | 75 | Najwyższy priorytet ma powalony sojusznik pod celownikiem. Pozostali kwalifikują się przy zdrowiu poniżej 65% pod presją albo do 30% bez presji. Są to progi moda. Natywny cel musi się zgadzać przed pojedynczym wyborem LMB. Talent odblokowuje doskok. |
| Prayer | 65 | Dotychczasowy wybór okna modlitwy, sprawdzenie aktywnego efektu i odbiorców. |
| Holy Grenade | 35 | Dotychczasowy wybór celu, rzutu i powrotu. |

Cztery nowe trasy mają osobne ustawienia PL i EN. Obserwacja użycia, pobrania Faith i zakończenia akcji odbywa się osobno. Przewidziane lokalnie rozstawienie nie dowodzi pojawienia się obiektu na serwerze. Pozostają do sprawdzenia m.in. pokrycie sojuszników efektami, ręczne przejęcie, wpływ talentów na zwroty, kolejne uderzenia Whip oraz obie kolejności każdej pary F/G.

## Zasoby i akcje specjalne

Wartość czasu w [katalogu umiejętności](abilities142.csv) dotyczy bazowego kosztu. Aktywna pula, modyfikatory, stan ładowania, legalność wejścia oraz skutki poprzedniego użycia pochodzą z bieżącej postaci. SmartAbilities podnosi priorytet użytecznych akcji przy pełnej odnawialnej puli. Po wyczerpaniu ładunków sam upływ oszacowanego czasu nie daje zgody na wejście.

- **Weteran i Adamant.** Przy odnowie zależnej od talentu wymagane są jednocześnie aktywny buff, dodatni okres ze źródeł i zgodna pula G. Dla pełnego zapasu dodatkowa okazja obejmuje trzy cele podatne na kontrolę dla odłamkowego, grupę dwóch z ważnym celem dla miny lub co najmniej trzech strzelców dla dymu. To progi taktyczne moda. Krak zachowuje własne kryteria. Przy wypuszczeniu moduł ponownie ocenia wartość grupy.
- **Cybermastiff.** W źródłach gwizdek ma dwa bazowe ładunki i 50 s odnowienia na ładunek. Pełny zapas można wykorzystać na pojedynczy cel wysokiego priorytetu lub elitę z dodatkowym celem. Poniżej maksimum nadal obowiązują progi grupy i rezerwa. Ratunek i boss zachowują wyjątki. Domyślne `dog_det_enabled=true` i `dog_det_keep_charges=1` dotyczą braku własnego ustawienia. Przejęcie celu przez gracza, brak legalnej akcji lub utrata celu mogą zatrzymać próbę.
- **Pozostałe pule.** Broker korzysta ze zmiennego kosztu strzykawki. Wspólny zasób Dauntless wymaga identyfikacji slotu oraz kosztu konkretnej akcji. Ładunki zdobywane warunkowo, amunicja i Peril zachowują osobne ograniczenia. Rezerwa ma znaczenie przy wyborze, a zgodę na wykonanie nadal wydaje natywny mechanizm.

[Specjale według Mk](specials142.csv) obejmują 143 szablony gracza. Kolumna `literal_events` podaje nazwy akcji, bezpośrednio zadeklarowane wejścia i czasy. Znak zapytania oznacza brak dosłownego pola. Puste pole klasy jest możliwe również przy dostępnej akcji specjalnej. Katalog rozpoznaje 14 jawnie przypisanych klas logiki speciala. Dla wartości dynamicznych miarodajne są kod klasy, akcja, aktywne parametry i stan wyposażenia.

| Mechanika | Warunek lub ograniczenie |
|---|---|
| `CooldownCharges` i `ExplodeOnImpactCooldown` | Pierwsze odnowienie po koszcie aktywacji obejmuje czas aktywności i cooldown. Kolejne przyrosty mają własny interwał. |
| `BlockCharges` i `HitCharges` | Blok lub trafienie oraz przyrost pasywny według Mk. Sprawdzane są odrębne progi i koszty. |
| `HitChargesDecreaseWithTime` | `maul_2h_p1_m1` gromadzi do 120, koszt wynosi 40. Utrata ładunków zależy od czasu i modyfikatora. Jedna próbka `weapon_extra_hold` wymaga legalnego początku, wartościowego celu w sferze i dostępnego zwykłego zamachu. Naturalne zakończenie pozostaje po stronie gry. |
| `KillCountCharges` | Miecze i podwójne ostrza mają różne reguły zdobywania, zużycia i utraty. Rzut ma oddzielnego właściciela. |
| `Charging` i `WarpChargedAttacks` | Ograniczenia zależą od stanu ładowania, temperatury lub Peril. |
| `ActivateToggle`, `Shovels`, `DeactivateAfterNumActivations` | Przełączenie trybu, automatyczne wyłączenie i liczba aktywacji zależą od szablonu. Nowa aktywacja wymaga potwierdzenia nieaktywnego stanu w slocie. |
| `SelfDisorientation` i `ExplodeOnImpact` | Liczą się czas aktywności i konsekwencje kontaktu. Sama aktywacja nie potwierdza kontaktu. |
| `FakeSeparateAmmoPool` | W strzelbach P4 źródło nadaje odrębny zapas przy wyposażeniu. Brak przyrostu czasowego w klasie. Ładowanie zwykłego speciala P1 podlega kosztowi amunicji. |

SmartMelee ponownie sprawdza saldo przed wysłaniem speciala. Odrzucony start nie usuwa fizycznego LMB na tej ścieżce. Obsługa strzelb, przełączania chemii i przygotowania Twirl korzysta z istniejącego właściciela wejść. Przy ładowaniu naboju specjalnego automatyczne strzelanie ustępuje do czasu zmiany stanu. Wygaśnięcie oczekiwania bez obserwacji pozostawia wynik nieznany. Nie włączono bezwarunkowego sterowania latarkami, trybami użytkowymi ani niezweryfikowanymi akcjami.

[Trasy 143 szablonów](special_routes143.csv) zestawiają wejścia Extra, akcje docelowe, klasy i progi. Kontrola odczytuje rzeczywiste deklaracje. Funkcje wykonywane przez silnik i ich skutki wymagają oddzielnej weryfikacji. W 12 wierszach bez dosłownego zdarzenia speciala znaleziono sześć pchnięć ostrzem, trzy uderzenia Thumpera, dwa odpowietrzenia Plasmy i jedno odepchnięcie Flamera.

Dla 40 szablonów dystansowych odczytano przejścia do kontaktu. Obsługa ciężkiego zwolnienia obejmuje też cztery laski, trzy Lasguny P2, dwa Shotguny P2 i pistolet z tarczą. O wyborze momentu decydują stan parsera, warunek łańcucha, tempo akcji i ewentualne wymuszone zakończenie.

W 13 wariantach SmartDefense porównuje uderzenie z dostępnym strzałem z biodra. Są to dwa Stub Revolvery, trzy Autoguny P2, trzy P3, Galvanic Rifle, Dual Autopistols i trzy Ogryn Heavy Stubbery P1. Musi zyskać czas zarówno do pokonania tego samego celu, jak i do odzyskania gotowości. Dla P3 lekkie i ciężkie uderzenie mają osobne czasy i profile. Porównanie uwzględnia pełne serie. Core ponownie sprawdza właściciela, geometrię, zagrożenia i ręczne wejście. Gauntlet ma odrębną obsługę warunkowej eksplozji i kosztu. Pozostałe efekty wymagają własnej wyceny, w tym działania w czasie, obszaru i ładowania. Sam opis przejścia nie włącza automatycznego ataku.

## Zamachy, obrona i celowanie

[Zestawienie zamachów](sweeps142.csv) obejmuje 670 deklaracji `sweep` z 77 szablonów. `exported_envelope` to górne ograniczenie wyznaczone z macierzy animacji i kształtu broni. Odległość do celu nie wystarcza do potwierdzenia trafienia.

Planer porównuje dostępne przejścia, geometrię, profil obrażeń i stan zasobów. Dla ścieżek specjalnych mierzy pozostały czas akcji, osobne skale kolejnych akcji, okno poprzedniego zamachu i rzeczywisty czas przytrzymania wejścia. Okna kontaktu uwzględniają `action_time_offset`. Dane potrzebne do wykonania są sprawdzane ponownie na bieżącym stanie. Wynik obliczenia nie jest potwierdzeniem wejścia.

Przy zwykłym ataku hordy o dokładnym czasie i potwierdzonym przecięciu mod może dokończyć zamach, jeżeli nadal zdąży wejść w blok. Ostatnie legalne okno, zagrożenia krytyczne, obecność kolejnego zagrożenia i ręczna obrona zachowują pierwszeństwo. Typowe odroczenie można rozpoznać po liczniku `melee_guard_wait_native_window`.

Przy włączonym `smart_melee_aim19` ręczny zamach korzysta z tożsamości bieżącej akcji z Core. Zatwierdzony zamach automatyczny korzysta z obserwacji ActionSweep. Kamera ponownie bada widoczne powierzchnie w ustawionym stożku. Pomija przebyte odcinki animacji, może wybrać nowy cel po utracie poprzedniego i uwzględnia korzyść z objęcia grupy. Przy niejednoznacznym wyborze light/heavy korekta czeka. Przy przytrzymaniu można uwzględnić znaną gałąź heavy po jej otwarciu. Ruch myszy, ręczny blok, unik, przyklejenie broni i zamknięcie okna zatrzymują korektę. Mod nie rozlicza obrażeń na podstawie kierunku kamery.

[Konfiguracje dystansowe](ranged142.csv) pochodzą z projekcji źródeł dla 66 oznaczonych szablonów gracza i dwóch dodatkowych pozycji rejestru. W 148 konfiguracjach rozpoznano rodzinę i rytm. Dwie ścieżki Melty przechodzą z ładowania do natywnej wiązki. Zasięg ogranicza szablon do 20 m i ustawienie gracza. Celowanie może trwać po pierwszym impulsie przy pustym magazynku aż do końca bieżącej wiązki. Automatyczny spust dla Melty pozostaje wyłączony.

W `ActionShoot` odczyt czasu strzału, numeru konfiguracji oraz liczby wystrzałów korzysta z `_action_shoot_component`. Zaplanowany strzał, wykonanie lokalne, stan magazynka i potwierdzony efekt na celu to oddzielne obserwacje. Obejmuje to też naprzemienne lufy i pocisk Brokera. SmartRecoil zachowuje dotychczasową odpowiedzialność.

Przy aktywnym ADS pozostają wymagane ustawienia wspomagania i dopuszczenie obrotu z tyłu. Obrót może uzyskać tylko aktualny, skierowany na gracza atak z potwierdzonym przecięciem, bliskim terminem trafienia i widocznym celem. Nowe naciśnięcie PPM, ręczny strzał, ładowanie, ruch myszy i nieznany tryb wykluczają tę korektę. SmartDefense zachowuje kierunek bieżącego zatwierdzonego uniku od decyzji do natywnego ruchu lub utraty ważności żądania.

### Co wykazał dostarczony log z 16 grudnia

Sesja klienta `1.14.0-b842021(143716)` obejmuje hub i strzelnicę, bez zwykłej misji. Log poprzedza poprawki. Dla `powermaul_2h_p1_m2` o 15:59:24.722 i 16:00:37.277 UTC wystąpiło `score=inf`. Oba wpisy da się powiązać z wysłaniem wejścia i odczytem aktywacji przy spadku ładunku z 1 do 0. Nie ma dowodu na automatyczną oscylację ON/OFF/ON. Nieskończone przebicie w źródłach gry zawyżało ocenę i w drugim miejscu zerowało część kontaktów. Poprawka ogranicza tylko wpływ tej liczby na porównanie. Pierwsza i kolejna ofiara korzystają z odpowiednich wartości profilu oraz nadpisań pancerza.

Zapisano 69 rozpoczętych i zakończonych zamachów (48 lekkich, 21 ciężkich), w tym 29 przypisanych automatyce. Flaga `aborted` wystąpiła 39 razy. Może oznaczać zatrzymanie penetracji. Nie można z niej wyliczyć liczby przerwań przez obronę. Przy 241 próbach planowania na strzelnicy licznik `melee_scope=DEADLINE_EXPIRED` wyniósł 111. Wpływ tych przekroczeń na wybór wymaga dalszego sprawdzenia. Brak próby strzelania i F/G w tym wycinku. Surowy log pozostaje poza repozytorium.

## Diagnostyka i weryfikacja

| Obserwacja | Interpretacja |
|---|---|
| `SMARTTX144` z tym samym numerem transakcji | `request` opisuje wybór i saldo początkowe, `input` zapis wejścia, `finish` odrębnie obserwację akcji i zasobu. Odczyt salda nie ustala przyczyny zmiany. |
| `adamant_whistle` i `MATCHING_POOL_DEBIT` | Obserwacja rozkazu oraz osobne sprawdzenie kosztu. Efekt serwerowy pozostaje niepotwierdzony. |
| `SMARTMELEE CHOICE_NEXT15`, `SMARTMELEE_NEXT22`, `MELEE_CORRECTION142` | Wybór sekwencji, etapy wykonania i rzeczywista korekta widoku. Część zdarzeń wymaga aktywnej diagnostyki modułu. |
| `SMARTCONTACT143` | Początek w kolejnej generacji akcji, lokalny kontakt z wybranym celem, wyjście z okna, zakończenie i odczyt magazynka. Wynik obrażeń pozostaje nieznany. |
| `RANGED_SPECIAL142` | Zapis wejścia, początek akcji, odczyt przeładowania lub zmiany trybu, ewentualnie wynik nieznany. |

### Wyniki offline

- Składnia 968 plików Lua w instalacji przeszła kontrolę Lua 5.4. Dodatkowo 253 pliki ośmiu modułów Smart przeszły kompilację LuaJIT 2.1 i Lua 5.1.
- `python3 -B validation/harness/check142.py` obejmuje 19 grup kontrolowanych prób i porównanie trzech katalogów. Wszystkie grupy przeszły. Osobno sprawdzono projekcje 670 zamachów, 143 tras speciali i 148 konfiguracji strzału. Są to odczyty definicji, bez symulacji całego silnika. Flaga `--write` aktualizuje CSV.
- Starsza próba `stubrevolver_p1_m1 responsive_hip` w `test_native_ranged143.lua` kończy się błędem niepełnego środowiska kontrolera. Brakuje `_direct_local_context`, a po lokalnym podstawieniu również `_observe_shot`. Próba pozostaje nierozstrzygnięta.
- Historycznie na `524f5514` w porównaniu z `aeffb684` starsze zestawy zachowały status każdego przypadku. W `test143.lua` było 25 PASS i 1557 ERROR, w `test_production143.lua` 1 PASS i 740 ERROR. Najczęstsze problemy to niedostępne w środowisku testowym zależności gry, zwłaszcza `hit_zone`, `hit_mass`, oraz niepełne zastępstwa `Vector3` i Core. W siedmiu dodatkowych scenariuszach `test_fg16.lua` jeden przeszedł, sześć zakończyło się błędem w obu wersjach. Dotyczy to brakujących funkcji w izolowanych fragmentach oraz asercji rozpoczęcia postawy Adamanta. Te testy nie rozstrzygają braku regresji.
- Porównanie katalogów BetterInventory i SmartRecoil z importem nie wykazało zmian. Drzewo źródeł gry jest zgodne z przypiętym commitem 1.14.3. Sprawdzono 1240 plików instalacji i 11 268 plików źródeł odniesienia według manifestów.

### Do potwierdzenia w grze

1. Obserwuj gwizdek przy pełnym i ostatnim ładunku, wyłączonym ustawieniu, zmianie celu i próbie ratowania sojusznika. Porównaj stan puli przed rozkazem i po jego wykonaniu.
2. Porównaj granaty z talentem odnawiającym i bez niego. Sprawdź zmianę grupy między wyborem a wypuszczeniem oraz przypadek pustej przestrzeni.
3. Porównaj szybką broń i wolny heavy przeciw hordzie, elicie i drugiemu napastnikowi. Sprawdź, czy kolejny blok pozostaje legalny i czy gracz może przejąć obronę.
4. Sprawdź maul przy niewystarczającym, wystarczającym i pełnym saldzie, aktywny special i ręczne przejęcie. Przy strzelbie zweryfikuj kolejność wejścia, rozpoczęcia ładowania, zmiany slotu i wznowienia strzelania.
5. Przy włączonym melee aim porównaj ręczne kliknięcie, przytrzymanie oraz automatyczne combo. Zmień pozycję i cel w trakcie zamachu. Zweryfikuj brak korekty po oknie kontaktu i przy ręcznym ruchu myszy.
6. Sprawdź ADS trzymany i przełączany przy biernym przeciwniku z tyłu, aktywnym ataku, przeszkodzie oraz koniecznym uniku. Porównaj faktyczną zmianę stanu ruchu z samym żądaniem.

Pełne potwierdzenie wszystkich wariantów klas, talentów, wyposażenia i efektów serwerowych wymaga obserwacji działającego klienta. Klient gry nie był uruchamiany.
