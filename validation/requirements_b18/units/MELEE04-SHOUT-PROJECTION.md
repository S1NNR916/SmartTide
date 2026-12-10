# MELEE04-SHOUT-PROJECTION

Class: PRODUCTION; priority: P2; batch: DEV_35

Native Arc weapon_shout dispatch/geometry differs from sweep; Engine.project and measure_target use ordinary action reach, trajectory, cleave and generic damage timing despite estimate_action_damage already having correct shout attack_type/torso/index0. Native ActionWeaponShout.start/collect/update and action settings establish actual dispatch .1, cone and distance-travel effect, block and charge semantics. ActionSweep chain-lightning path is not a proof of extra shout links.

Requirements: 1, 2, 5, 9, 10, 12, 21, 22, 23, 24, 44, 47.

Read `MELEE04-SHOUT-PROJECTION.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Add a narrow weapon_shout branch inside existing projection for exact native action and resolved current shout template. Use range/dot and squared close test from actual ActionWeaponShout._collect_targets, not swept hitbox/cleave/reticle; broadphase stepping and current visible living cohort remain uncertain estimates, never server hit proof. Use native torso and attack_type already implemented; preserve safety visibility vetoes and actual target deduplication. No global cache.

2. Use actual shout_at_time and native travel speed range/(shout_time or total_time)*4 for conservative per-target estimated delivery; keep separate action dispatch for spend and action chain clock/block_duration, no generic .3 hit delay. Native per-target dropoff uses target_index for lerp but Attack.execute omits target_index, preserve that actual distinction; if current effective template or geometry is not available, return conservative existing non-exact result rather than fabricated reach/damage.

3. Do not project chain-link damage solely from declared chain_damage_settings in shout action; native ActionWeaponShout does not run ActionSweep chain setup. Keep actual supported chain valuation for sweeps and actual native observed effect receipts. Reuse snapshot and ordered branch extensions for charge/spend; do not change Arc activation reserve.

4. Engine.project passes action-specific timing/effect through existing api.safe and Engine.choose; measure_target or narrow per-kind branch uses native shout parameters, existing damage helper receives correct target/index/dropoff. Build_plan only provides current scalar context from valid current owner; use existing budget. No new executor.

## Provenance
- BATCH_MELEE_04_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.

## Additive gameplay follow-up - B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206

- C PARTIAL_SOURCE: Compare complete useful native legal special versus ordinary action including preparation, resource and timing cost. Modest repeatable gain can justify unmetered, cooldown-only or quickly recovered special. Distinguish persistent mode, hit/kill-earned, slowly recovering finite, passive-benefit, Peril and timed primer/conditional contact families. Never spend unknown or missing resource. Preserve Arc persistent mode, no unnecessary toggles; exact activation and commit balance. Preserve both Force Greatsword marks known-zero native low tier, evaluate single/multi-target value without highest-tier requirement. Preserve manual/defense and exact powered action/contact/settlement.

Full evidence, exact scope and implementation disposition: `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. All prior contracts remain binding.
