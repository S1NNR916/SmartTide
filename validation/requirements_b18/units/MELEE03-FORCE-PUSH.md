# MELEE03-FORCE-PUSH

Class: PRODUCTION; priority: P2; batch: DEV_32

The native Force Sword push follow-up is target_finder -> conditional action_end -> damage_target, not a sweep. Current follow_reachable always requires verified sweep reach; decision_edges exposes only the first link and existing scalar damage_target support does not connect it. This excludes useful native control from the existing push-follow comparison and execution path.

Requirements: 1, 2, 5, 9, 21, 22, 23, 24, 44, 47.

Read `MELEE03-FORCE-PUSH.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Recognize exactly action.kind==target_finder with its actual allowed_chain_actions.fling_target pointing to kind==damage_target AND conditional_state_to_action_input.action_end input_name==fling_target, only in current native graph. Model a composite forecast under the existing push_follow_up edge (actual first action remains finder); carry separate phase timing and control value from the terminal profile, not sweep damage/reach. No automatic expansion to arbitrary damage_target actions.

2. In decision_edges and Engine.project/choose, preserve .1 native link and .15 finder window, actual fixed/stop/chain terminal, damage target .4 action and own next node; compute bounded native impact with actual armor profile and zero HP attack. No artificial separate fling press, fake target lock or kill. If no comparable native geometry/control evidence, exclude discretionary route rather than claiming success.

3. In follow_reachable dispatch by exact action kind: retain existing sweep path unchanged; for target_finder read current local smart_targeting extension via C02 owner-safe acquisition, current target/pose, live native targeting template and range. Pre-admission for selected same target uses native targeting evidence and currently valid LOS/range; native component may only become authoritative after finder starts. Missing/stale evidence cannot grant reach. Never call sweep reach for target_finder.

4. In _smart_melee_apply_input use existing push-follow owner and existing LMB hold native admission, with current physical RMB/push ownership and Peril check from extended MELEE02-PARRY-PERIL before optional finder entry. Track observed finder action/handler/context/slot/clock generation, target_unit_1 after native update, and conditional native fling transition. Keep native input hierarchy, do not synthesize fling_target, direct component writes or release extra key. Revalidate exact context and protect manual or defensive interruption; retire on real native terminal, stun, equipment, owner change, no extra hold.

5. Only use existing native scalar cost/effect forecast and receipt owner. ActionDamageTarget pays on real deal_damage event, incl early terminal if owed. Do not claim server damage or actual control from predicted target, and do not clear paid state at a target change.

## Provenance
- BATCH_MELEE_03_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.

## Additive gameplay follow-up - B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206

- C PARTIAL_SOURCE: Compare complete useful native legal special versus ordinary action including preparation, resource and timing cost. Modest repeatable gain can justify unmetered, cooldown-only or quickly recovered special. Distinguish persistent mode, hit/kill-earned, slowly recovering finite, passive-benefit, Peril and timed primer/conditional contact families. Never spend unknown or missing resource. Preserve Arc persistent mode, no unnecessary toggles; exact activation and commit balance. Preserve both Force Greatsword marks known-zero native low tier, evaluate single/multi-target value without highest-tier requirement. Preserve manual/defense and exact powered action/contact/settlement.

Full evidence, exact scope and implementation disposition: `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. All prior contracts remain binding.


## Additive gameplay requirement I - OFFLINE-18

Prefer useful native-legal offensive openings and continuation, without generic RMB preparation solely for proximity or graph availability; compare complete equivalent route timelines including native guard entry/hold/release, push, special activation, windup, sticky timing and recovery. No global block ban, fixed light/heavy rule, new writer, scheduler or TTK engine. Preserve physical manual input, mandatory defense, native guard-associated offensive routes, actual current safety, current committed actions and exact receipts; retire only stale owned automatic guard. Forecast is not observed TTK. Use existing 3 ms shared optional budget.

Disposition PARTIAL_SOURCE; canonical unit state unchanged. See `validation/requirements_b18/incidents/B18-OFFLINE18-MELEE-OFFENSIVE-FIRST-20261207/INCIDENT_RECORD.json` and `validation/requirements_b18/incidents/B18-OFFLINE18-MELEE-OFFENSIVE-FIRST-20261207/OFFENSIVE_FIRST_ACCEPTANCE_CASES.json`. All 36 supplemental cases NOT_ATTEMPTED.
