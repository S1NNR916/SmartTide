# MELEE01-CONTACT-FORECAST

Class: PRODUCTION; priority: P1; batch: DEV_22

estimate_action_damage captures only first two returns of Action.damage_template and Engine.project schedules only initial impact (or separate sweep window end). Actual abort-specific profiles and selected sticky follow-up damage and time are absent from scoring; normal vs powered and combo comparisons can omit both native damage and commitment. Native sticky tick count is not one sweep per tick; contact and timing are conditional.

Requirements: 1, 2, 5, 9, 10, 12, 21, 22, 23, 24, 44, 47.

Read `MELEE01-CONTACT-FORECAST.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. In estimate_action_damage factor the existing scalar native DamageCalculation path so a selected profile and its actual damage type/power/target index can be evaluated without mutating action or native state. Read 3rd/4th abort returns as well as ordinary/special; use native _damage_profile and _process_hit selection semantics, not "always use abort". Sticky profile selection is exactly (snapshot active and action.hit_stickyness_settings_special_active) or action.hit_stickyness_settings. No sticky if absent, no aborted contact, or disallowed actor/zone/armor/nonobjective prop. For source-proven forced abort tag + known eligible first contact, represent conditional sticky opportunity; other uncertain hit-mass/armor collision paths retain conservative nonsticky estimate with explicit unknown. Never infer actual hit from forecast.

2. Represent ordinary initial/abort impact separately from bounded delayed native sticky instances. Use duration * 0.9 / (instances or 1) and native fixed-step schedule, last_damage_profile or damage_profile; damage.damage_type; DEFAULT_POWER_LEVEL (PowerLevelSettings.default_power_level), target_index=1, same charge and actual target. No use of action.power_level for sticky ticks. Forecast crit, weakspot and applicable native buffs conservatively; do not assume server-only buff callbacks or guaranteed dodge-exit damage. Respect extra_duration, minimum dead-target fraction and native interruption. No credit to additional targets after a predicted abort unless separate native sweeps actually support it.

3. Extend decision_native_damage cache inputs or keep separate bounded per-decision profile bucket keyed by actual profile, damage type, phase, target, armor, zone, charge, power and existing context. Do not alias sticky and initial damage. Limit optional queries with current cooperative budget, preserve first-hit available fallback, no extra native objects retained.

4. Engine.project: keep first impact/first_prediction141/verified lethal-before-hit based on initial phase only. Add separate ordered delayed impact forecast and conservative chain-lock interval from eligible predicted sticky start. Engine.choose: schedule delayed damage and kill time at their own offsets (truncate at horizon/earlier death or interruption); do not add every tick to first-contact damage, and do not treat stick duration as new first-impact delay. combo_edge_time18 and fallback edge_time must not schedule offensive continuation inside predicted sticky lock; preserve source chain_time, time-scale, inclusive overlap and actual-live checks. Different branches remain separate cache keys.

5. Reuse same phased estimate in activation_breakpoint_probe/marginal, entries_frontier_snapshot, attack_utility and chain_tactical_candidate146/search for normal vs powered value, cost and timing. For this batch, either compute phase-aware value under budget or label unknown; never fabricate immediate lethal or make normal path appear free when it has native normal sticky. Do not change actual damage, inputs, buffs or resources. Coordinate shared projected resource transition with MELEE01-SNAPSHOT rather than charging per tick.

6. Extend existing contact event forecast for Force Sword light/heavy sticky tables (3 instances, native normal and last profiles and dodge damage). Apply actual abort override ordinary damage on initial contact, qualifying snapshot and breed/actor/hit-zone/armor conditions, then native SweepStickyness tick schedule and extra recovery. Preserve no-stick branches (unpowered, no abort, disallowed zone, invalid actor/prop); do not award future ticks after target death, interruption or dodge. Use scalar snapshots, no retained native actors.

7. Engine.project uses existing damage estimator with exact selected damage profile/power and conditional timing; pass scalar staged outcomes and native lock time to Engine.choose; compare same frontier in direct_primer_special_marginal and direct special comparator. Keep bounded work under S03-BUDGET.

## Provenance
- BATCH_MELEE_01_IMPLEMENTATION_UNITS.json
- BATCH_MELEE_02_IMPLEMENTATION_UNITS.json
- BATCH_MELEE_03_IMPLEMENTATION_UNITS.json
- BATCH_MELEE_04_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.

## Additive gameplay follow-up - B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206

- C PARTIAL_SOURCE: Compare complete useful native legal special versus ordinary action including preparation, resource and timing cost. Modest repeatable gain can justify unmetered, cooldown-only or quickly recovered special. Distinguish persistent mode, hit/kill-earned, slowly recovering finite, passive-benefit, Peril and timed primer/conditional contact families. Never spend unknown or missing resource. Preserve Arc persistent mode, no unnecessary toggles; exact activation and commit balance. Preserve both Force Greatsword marks known-zero native low tier, evaluate single/multi-target value without highest-tier requirement. Preserve manual/defense and exact powered action/contact/settlement.
- D PENDING_SOURCE: Both dual_shivs_p1_m1/m2 actual native ordered action graphs, first legal conditional branch, left/right and offhand sweep, native timing, multi-contact, armor/hit-zone, current resource, legal throw/special/push continuation and interruption. Compare complete useful bounded sequences, preserve useful existing legal chain, no fixed universal combo or unbounded search. Preserve DEV_13 throw-versus-melee. Exact native action/generation/contact learning attribution only; unmatched client reports remain unmatched. Shared 3 ms.
- E PENDING_SOURCE: Use actual selected native game attack eligibility and collision configuration for acquisition, planning and commit. Separate visual LOS, generic LOS, native contact, destructible/nonblocking geometry, blocking geometry, stale/unknown. Unknown and blocking remain veto; preserve range, shields, native ownership, world state. No generic through-wall override, collision mutation, door mutation or fabricated hit/damage. No confirmed reproducible door case in log.
- F PARTIAL_SOURCE: Compare selected native melee, Staff primary/secondary, Blitz (Assail, Brain Burst, Smite), legal combat ability/Shield, current effects, Peril, time-to-useful-effect, native continuation, recovery and mandatory defense. Do not assume one build. Preserve DEV_18 and HOTFIX3 all Staff and movement-compatible Voidblast, useful adaptive partial charge. Avoid redundant control, wasted capped resource and unnecessary interruption of useful near-complete charge, safe quelling windows without universal Peril threshold or overload. Preserve manual input. Native identities: psyker_smite is Brain Burst; psyker_chain_lightning is Smite, so historical no-request for psyker_smite is not evidence that native Smite was selected.

Full evidence, exact scope and implementation disposition: `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. All prior contracts remain binding.


## Additive gameplay requirement I - OFFLINE-18

Prefer useful native-legal offensive openings and continuation, without generic RMB preparation solely for proximity or graph availability; compare complete equivalent route timelines including native guard entry/hold/release, push, special activation, windup, sticky timing and recovery. No global block ban, fixed light/heavy rule, new writer, scheduler or TTK engine. Preserve physical manual input, mandatory defense, native guard-associated offensive routes, actual current safety, current committed actions and exact receipts; retire only stale owned automatic guard. Forecast is not observed TTK. Use existing 3 ms shared optional budget.

Disposition PARTIAL_SOURCE; canonical unit state unchanged. See `validation/requirements_b18/incidents/B18-OFFLINE18-MELEE-OFFENSIVE-FIRST-20261207/INCIDENT_RECORD.json` and `validation/requirements_b18/incidents/B18-OFFLINE18-MELEE-OFFENSIVE-FIRST-20261207/OFFENSIVE_FIRST_ACCEPTANCE_CASES.json`. All 36 supplemental cases NOT_ATTEMPTED.


## OFFLINE-21 current-source reconciliation

Actual conditional phase implementation in OFFLINE-21. Remaining checklist 1/2/6 eligibility and interruption, 4 exact post-lock timing, 5/7 same phase-aware direct/frontier comparison; see active implementation state and existing I incident.


## OFFLINE-22 current-source reconciliation

- Checklist 1/2/6: sticky_contact22 evaluates known prop, actor, hit-zone and armor exclusions before unresolved nonforced abort; preserves conservative ordinary nonsticky estimate with explicit UNKNOWN for uncertain collision provenance, native normal/special selected profile, native fixed-step schedule and conservative dodge-exit handling. Earlier OFFLINE-21 separate initial/sticky power and bounded phase cache unchanged.
- Checklist 4: SmartMeleeNativeActionGraph.post_sticky_edge_time22 and combo_edge_time18, CombatPlanner.decision_plan and Engine.choose now admit a source-qualified single unambiguous chain link after predicted sticky lock ends while native source sweep still runs, with exact chain_time/chain_until inclusive OR semantics, selected action scale and actual raw-input route. No arbitrary callbacks; unknown ordered/running-state links remain ineligible. Lockless conditional uninterrupted events scheduled separately, clipped at native end, horizon and predicted death. Existing live root safety unchanged.
- Checklist 5/7: damage_snapshot/attack_utility, activation_breakpoint_probe/marginal, frontier_snapshot/entries_frontier_snapshot/frontier_value, chain_tactical_candidate146, direct_primer_special_marginal, preferred_special_attack_edge and search now mark unresolved phase-sensitive comparisons explicitly UNKNOWN instead of treating initial scalar as complete breakpoint or free special. Rejected optional direct special with unresolved phase is not a native input denial. Preserve existing committed native continuation and exact resource owner.
- Checklist 1/2/6: SmartMeleeSpecialSemantics.sticky_contact22/estimate_action_damage and Engine.project/choose: preserve exact conditional forced-abort eligible contact; nonforced mass/armor collision UNKNOWN remains canonical conservative path, not missing native runtime certainty. Remaining current source: exact action-specific recovery, interruption/dodge-exit timeline where source establishes it, normal sticky branch timing under interruption; never award unobserved dodge damage.
- Checklist 4: SmartMeleeDecisionEngine.Engine.choose and SmartMeleeNativeActionGraph.post_sticky_edge_time22/combo_edge_time18: single exact post-lock chain now implemented, but lockless delayed events cannot yet interleave with an earlier selected native chain interruption; currently lockless branch clips at native end and remains terminal. Complete timeline-aware event clipping and applicable native chain transitions without assuming unknown successor/running state. Full ordered projected alternatives belong to DEV24, not a reason to require runtime certainty now.
- Checklist 5/7: SmartMeleeSpecialResourcePolicy.direct_primer_special_marginal, SmartMeleeActivationPolicy.activation_marginal and SmartMeleeNativeActionGraph.entries_frontier_snapshot: current unresolved phase returns explicit UNKNOWN (permitted by checklist 5). Complete same phased direct/frontier comparison and exact route recovery where source-qualified; do not invent immediate lethal or native resource debit per tick. The canonical item 7 same-frontier comparison remains partial; optional unresolved special alternatives conservatively deferred.
- DEV23 later owner: committed sweep-start special snapshot and exact intermediate windup timestamps, live-vs-committed powered state, hit/exit resource transition and expiry. DEV24 later owner: exact first-valid ordered projected alternatives and state-aware activation frontier; both remain dependent on actual DEV22 closure.


## OFFLINE-23 current-source reconciliation

See `validation/requirements_b18/MELEE01_CONTACT_FORECAST_OFFLINE23_CLOSURE_MATRIX.md`. Seven original current-source checklist items reconciled, source complete awaiting independent validation.
