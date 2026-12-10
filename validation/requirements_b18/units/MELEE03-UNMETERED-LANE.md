# MELEE03-UNMETERED-LANE

Class: PRODUCTION; priority: P2; batch: DEV_34

The alternate Hammer special L/H input lane has no charge class, yet numeric default zero slot charges are treated as finite special budget. Native special lights are ordinary sweeps, but decision_edges forces powered state for both. Chain-only special windup2 is not recognized as committed. Built-in native windup power stack timing is not represented by the generic fixed-sweep charge scalar or the Crunch buff rule.

Requirements: 1, 2, 5, 9, 10, 12, 21, 22, 24, 47.

Read `MELEE03-UNMETERED-LANE.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Separate the lane input identity from its cost/effect. Keep _sms_special_lane for weapon_extra ownership. Derive powered flag from actual windup or terminal sweep native activation fields/current snapshot, not alternate lane name; special light1/light4 must remain ordinary. For native unmetered lane (no metered class/tweak and exact native special graph), do not divide slot default zero by synthetic required1 or increment projected charge spend. Bound by ordinary horizon/beam and real native action constraints, preserve actual P3 finite budget/reserve/cooldown and all other metered classes.

2. In build_plan and preferred_special_attack_edge detect an already entered special windup by exact live current action, handler used raw and native L/H special links; chain-only windup2 is valid only when actual observed from legal chain. Never independently start nil start_input from idle. Carry committed owner across frame, preserve same handler/slot/context and existing manual/defense cancellation. Keep actual raw extra_hold press/release, .35 and 1.6 parser thresholds plus .8 native chain time; recheck live native chain/admission. For light do not synthesize special_active; heavy activates only native sweep start and clears at terminal.

3. Use existing decision_charge_variants and adaptive hold machinery, not a parallel charge controller. For exact template on_equip windup_increases_power_default_four_steps_parent, resolve child and actual native proc timing from selected windup._latest_chain_time (actual largest chain_time, input-specific), default .25 interval or proc_time_interval. Preserve fixed scalar charge=1 when action.use_charge absent, but include bounded alternate legal holds at supported buff-step boundaries when native child and item-wield evidence exist. Account stack_offset=-1 and max4, +.1 melee_power_level_modifier per effective stack; do not add predicted stacks over current observed stat buffs. Reuse scalar copy and existing native damage calculation input. Read exact native child in charge_and_buffs rather than matching Crunch token on any Ogryn; no arbitrary threshold. Native on_sweep_finish, non-valid action and wield clear child; missing/unknown buffs or budget fall back to baseline, never fabricate damage.

## Provenance
- BATCH_MELEE_03_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.

## Additive gameplay follow-up - B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206

- C PARTIAL_SOURCE: Compare complete useful native legal special versus ordinary action including preparation, resource and timing cost. Modest repeatable gain can justify unmetered, cooldown-only or quickly recovered special. Distinguish persistent mode, hit/kill-earned, slowly recovering finite, passive-benefit, Peril and timed primer/conditional contact families. Never spend unknown or missing resource. Preserve Arc persistent mode, no unnecessary toggles; exact activation and commit balance. Preserve both Force Greatsword marks known-zero native low tier, evaluate single/multi-target value without highest-tier requirement. Preserve manual/defense and exact powered action/contact/settlement.

Full evidence, exact scope and implementation disposition: `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. All prior contracts remain binding.
