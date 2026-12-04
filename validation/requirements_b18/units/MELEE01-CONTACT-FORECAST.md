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
