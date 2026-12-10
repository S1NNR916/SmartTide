# R02-STAFF

Class: PRODUCTION; priority: P2; batch: DEV_28

No new definite missing adaptive route established. Native option planner, charge fraction, Peril and primary recovery are present; fallback reconciliation remains conditional rather than a blanket rewrite.

Requirements: 3, 4, 7, 8, 23, 24, 26, 27, 44, 47, 50.

Read `R02-STAFF.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- Original review classification superseded by later confirmed implementation-ready extensions; preserve working specialist behavior and unresolved boundaries.

## Consolidated change checklist

1. Retain implemented four-Staff adaptive charge, primary recovery and manual/defense handoff. No new source-proven production defect in this audit; no broad charge rewrite.

2. Existing controller tick and plan_native28 only; no new scheduler.

3. In SmartFireCycle.native_state/describe separate immediate primary with charge_template used solely for Peril from actual charge action, charged release action and native channel. Preserve native current graph and current charged projectile/explosion distinction. Inferno immediate primary is one native gas burst, not charge input.

4. In native_plan28 1211-1216 and 1263-1307 use the already calculated attainable legal minimum (and current measured fraction) as candidate when meaningful and below current sample .35. Bound options with existing plan_native28 772-877 (currently compares first three); if necessary replace redundant middle sample or explicitly share optional budget, do not append an unreachable fourth candidate. No universal new fraction.

5. Change tick lower-goal eligibility at 2105 to same legal/native forecast floor, not hardcoded .35, only when current legal timing, committed goal and native cost/effect forecast allow. Preserve can_finish_now and actual min hold.

6. P1 Voidblast: use actual live marker and current valid geometry, preserve position-finder gate. P2 Inferno: evaluate lower charge only if native sustained window and per-pulse Peril/ramp/actual effect justify it. P3 Electrokinetic: native .6 stop/one-jump model, below .35 only if actual native time/scale allows. P4 Voidstrike: preserve correctly defaulted missing chain_time (zero), native projectile fire delay and current safety/tactical minimum.

7. Keep cost guard and native quelling/manual charge recovery unchanged. R01-NATIVE-RECEIPT consumes typed release/payment/effect; no start-ACK treated as attack landed.

8. SmartStaffPolicy.plan_native28 sees bounded legal candidate set, SmartStaffController.tick preserves exact current owner and release gate, _weapon_aim_profile and _staff_damage_forecast28 use current native mode; existing specialized fixture adapter exercises actual options.

## Provenance
- SMARTTIDE_B18_FINAL_IMPLEMENTATION_WORK_QUEUE.json
- BATCH_RANGED_02_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.

## Additive gameplay follow-up - B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206

- E PENDING_SOURCE: Use actual selected native game attack eligibility and collision configuration for acquisition, planning and commit. Separate visual LOS, generic LOS, native contact, destructible/nonblocking geometry, blocking geometry, stale/unknown. Unknown and blocking remain veto; preserve range, shields, native ownership, world state. No generic through-wall override, collision mutation, door mutation or fabricated hit/damage. No confirmed reproducible door case in log.
- F PARTIAL_SOURCE: Compare selected native melee, Staff primary/secondary, Blitz (Assail, Brain Burst, Smite), legal combat ability/Shield, current effects, Peril, time-to-useful-effect, native continuation, recovery and mandatory defense. Do not assume one build. Preserve DEV_18 and HOTFIX3 all Staff and movement-compatible Voidblast, useful adaptive partial charge. Avoid redundant control, wasted capped resource and unnecessary interruption of useful near-complete charge, safe quelling windows without universal Peril threshold or overload. Preserve manual input. Native identities: psyker_smite is Brain Burst; psyker_chain_lightning is Smite, so historical no-request for psyker_smite is not evidence that native Smite was selected.

Full evidence, exact scope and implementation disposition: `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. All prior contracts remain binding.
