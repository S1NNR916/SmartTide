# MELEE01-STICKY-ADMISSION

Class: PRODUCTION; priority: P0; batch: DEV_05

ActionHandler.action_input_is_currently_valid validates chain link and action condition, but not running_action:allow_chain_actions. SmartMelee native_admission146 repeats the same validation, and departure_ready accepts after_damage_window. Native ActionSweep ends damage window at sticky start and refuses chain actions while is_sticky and disallow_chain_actions. All referenced sticky tables of the eight assigned marks set that flag. Thus a source-admissible optional synthetic attack can be ranked/emitted while actual native chain start is blocked; this is a missing admission witness, not evidence of an actual unintended attack or guard failure.

Requirements: 1, 2, 9, 21, 22, 23, 24, 44.

Read `MELEE01-STICKY-ADMISSION.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Extend the existing observation in sweep_state143 (or its existing lane identity acquisition shared with native_admission146) to read is_sticky and running:allow_chain_actions() ONLY for matching current lane/component/template/name/start/context. Return UNKNOWN on mismatch, do not store the running action or native extension in a cross-frame cache. Keep sweep_state143 first return compatible with existing callers.

2. At actual emission of an expected synthetic chain action from a running sweep, require native allow_chain_actions as well as native_admission146 ordered action identity. For current-frame expected sweep links, make native_admission146 distinguish chain lock from missing condition; keep future-time probes such as ActionTiming:238 as forecasts, not assertions about future live lock. Do not equate after_damage_window with sticky exit. An explicit false must defer optional offense. UNKNOWN must not grant fresh optional chain; retain current committed ownership and normal retirement path.

3. Apply the same current check at AttackExecutor ordinary L/H departure and optional/native-chain start, NativeChainRouting actual step, and SpecialInputTransactions actual expected chained start; use existing admission/settlement return path and re-evaluate after native sticky retirement. Do not suppress raw manual inputs, existing hold release/rollback, stop_input cancellation, guard/dodge, equipment or F/G. Never force exit sticky or synthesize a physical release.

4. Extend existing live ActionSweep.allow_chain_actions gate to both Force Sword sticky settings. The slot may be false after the initial live hit, but the committed action snapshot and is_sticky still govern chain admission. Native allow_chain_actions owns readiness; exact native block/dodge and manual interruption remain possible only where native permits. Do not equate slot false, nominal last overlap or expired clock with sticky terminal.

5. Use same live guard at root, continuation and final executor; retain shock direct transaction through native sticky retirement. Replan only from fresh native action/generation.

## Provenance
- BATCH_MELEE_01_IMPLEMENTATION_UNITS.json
- BATCH_MELEE_02_IMPLEMENTATION_UNITS.json
- BATCH_MELEE_03_IMPLEMENTATION_UNITS.json
- BATCH_MELEE_04_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.


## Additive gameplay requirement I - OFFLINE-18

Prefer useful native-legal offensive openings and continuation, without generic RMB preparation solely for proximity or graph availability; compare complete equivalent route timelines including native guard entry/hold/release, push, special activation, windup, sticky timing and recovery. No global block ban, fixed light/heavy rule, new writer, scheduler or TTK engine. Preserve physical manual input, mandatory defense, native guard-associated offensive routes, actual current safety, current committed actions and exact receipts; retire only stale owned automatic guard. Forecast is not observed TTK. Use existing 3 ms shared optional budget.

Disposition PARTIAL_SOURCE; canonical unit state unchanged. See `validation/requirements_b18/incidents/B18-OFFLINE18-MELEE-OFFENSIVE-FIRST-20261207/INCIDENT_RECORD.json` and `validation/requirements_b18/incidents/B18-OFFLINE18-MELEE-OFFENSIVE-FIRST-20261207/OFFENSIVE_FIRST_ACCEPTANCE_CASES.json`. All 36 supplemental cases NOT_ATTEMPTED.
