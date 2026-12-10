# F02-ASSAIL

Class: PRODUCTION; priority: P2; batch: DEV_18

assail_secondary chooses nearest legal unit then tests only its LOS; blocked nearest hides visible alternatives. assail_followup computes reserve-adjusted available but calls M.assail without it, so completion and score can credit unaffordable shards.

Requirements: 15, 17, 18, 19, 20, 47.

Read `F02-ASSAIL.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Add a proposed optional final parameter max_available to M.assail (existing callers remain compatible). After assail_capacity and before any possible/completion/score calculation, clamp by finite nonnegative integer cap. Pass reserve-adjusted available from M.assail_followup into M.assail; propagate actual feasible detail.available into followup result where consumers use a firing budget.

2. Build bounded secondary shortlist from same live snapshot, same native eligibility, controlled exclusion, finite coordinates, radius, hit-mass/armor constraints. Try next eligible visible candidate after occluded nearest within existing cooperative cap; source-backed angle/distance only when available. Credit at most conservative one secondary, never claim actual server retarget.

3. Share neighbor enumeration for rapid and aimed only within same snapshot; retain distinct native damage, Peril, range, speed, cadence and LOS validity. S03 integrates the common budget.

4. Initial assail_live_target and rapid/aimed calls keep optional parameter absent. Followup passes its reduced capacity; coordinator revalidates exact camera, native paid shard and resource before release. Inspect every detail.available/needed consumer before edit.

## Provenance
- SMARTTIDE_B18_FINAL_IMPLEMENTATION_WORK_QUEUE.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.

## Additive gameplay follow-up - B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206

- F PARTIAL_SOURCE: Compare selected native melee, Staff primary/secondary, Blitz (Assail, Brain Burst, Smite), legal combat ability/Shield, current effects, Peril, time-to-useful-effect, native continuation, recovery and mandatory defense. Do not assume one build. Preserve DEV_18 and HOTFIX3 all Staff and movement-compatible Voidblast, useful adaptive partial charge. Avoid redundant control, wasted capped resource and unnecessary interruption of useful near-complete charge, safe quelling windows without universal Peril threshold or overload. Preserve manual input. Native identities: psyker_smite is Brain Burst; psyker_chain_lightning is Smite, so historical no-request for psyker_smite is not evidence that native Smite was selected.

Full evidence, exact scope and implementation disposition: `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. All prior contracts remain binding.

## OFFLINE-12 additive gameplay H

Automation-only native selected ordinary weapon-slot affinity: require the currently registered matching slot for native ordinary auto-wield; use selected tweak override and concrete action behavior, not ability name. No ordinary switch plan. Preserve native dedicated item transitions, no-switch actions, qualified temporary lunge return, and exact active Precision Stance stop. Unknown classifications do not authorize automatic initiation. Apply to default, capped/proactive, survival and Penance candidates, delegated starts, pending timing and exact fresh pre-input commit. Retire on changed registered owner/equipment/context; never constrain physical F/G or retroactively cancel valid admitted successors. Use bounded selected configuration cache and current native legality, no extra scanner/writer.

Source: Shared SmartCombatAbilityCompatibility metadata and automation_slot12 policy; exact selected native configuration, template and registered read/write owner, current wielded weapon, context/start stamp. Candidate and merged-begin gate; fresh initial commit gate before Penance baseline. Desperado deferral requires compatible current ranged slot. Delegated Precision Stance start uses shared gate; active stop branch is separate. Dedicated grenade, pocketable syringe, Blitz, Relic, shield item, Drone and Claw equipment paths remain distinct; no-switch actions and native temporary unarmed lunge return preserved. Unknown unqualified transition fails closed. Native can_start and physical inputs unchanged.

Remaining: Reconcile any remaining unclassified supported concrete action variants against selected native source rather than assume exemption; A03-FG must extend existing fixture inputs and run 30 additive cases externally when authorized. Runtime/manual/return coverage and stale candidate timing remain unmeasured.

See `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. Acceptance NOT_ATTEMPTED.
