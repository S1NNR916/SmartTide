# M01-COOLDOWN

Class: PRODUCTION; priority: P1; batch: DEV_10

WeaponSpecialCooldownCharges projected state does not follow native across-action transition; powersword_p3_m1

Requirements: 1, 2, 5, 9, 10, 12, 21, 22, 23, 24, 44, 47.

Read `M01-COOLDOWN.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Read max/num_special_charges and native tweak active_duration/cooldown; debit exactly num_charges_to_consume_on_activation. Recovery timer is t+cooldown+active_duration and updates while unwielded. Do not grant a projected charge if actual timer unavailable. Retain native keep_special_active_on_sweep_chain_from_windup and activation conditions.

2. Seed live state in runtime_special_state/build_plan; update copied projected branch at the corresponding native event in Engine.choose. Preserve legal native graph and actual executor. Retire on real generation change, never target change.

3. Use existing planner and special semantics only; do not add a competing trigger.

4. Share the existing finite-charge state and recovery projection with ExplodeOnImpactCooldown only where class contracts coincide: live gate, activation debit1, duration4 and cooldown6, recovery t+duration+cooldown and unwield updates. Do not project refill as actual spend authorization. Separate PowerSword lane activation/debit from Ogryn Maul normal L/H after activation; use exact class effect callback/terminal (MELEE03-IMPACT-EFFECT). No extra timer or reset on target change.

5. Use existing build_plan/activation_marginal resource opportunity and exact ACK; future projected refill remains hypothetical until native readback, no new input path.

## Provenance
- SMARTTIDE_B18_FINAL_IMPLEMENTATION_WORK_QUEUE.json
- BATCH_MELEE_03_IMPLEMENTATION_UNITS.json
- BATCH_MELEE_04_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.

## Additive gameplay follow-up - B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206

- C PARTIAL_SOURCE: Compare complete useful native legal special versus ordinary action including preparation, resource and timing cost. Modest repeatable gain can justify unmetered, cooldown-only or quickly recovered special. Distinguish persistent mode, hit/kill-earned, slowly recovering finite, passive-benefit, Peril and timed primer/conditional contact families. Never spend unknown or missing resource. Preserve Arc persistent mode, no unnecessary toggles; exact activation and commit balance. Preserve both Force Greatsword marks known-zero native low tier, evaluate single/multi-target value without highest-tier requirement. Preserve manual/defense and exact powered action/contact/settlement.

Full evidence, exact scope and implementation disposition: `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. All prior contracts remain binding.
