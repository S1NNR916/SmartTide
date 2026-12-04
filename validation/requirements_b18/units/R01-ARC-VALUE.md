# R01-ARC-VALUE

Class: PRODUCTION; priority: P3; batch: DEV_41

SmartFireCycle.describe correctly labels native chain/auto and direct damage, but SmartAoEValue.native_profile and profile have no Arc hitscan-chain path. Existing Staff chain footprint is not the Arc mechanism. Target selection can rank the direct shot but ignores source-proven additional chain opportunity and its hip/braced differences.

Requirements: .

Read `R01-ARC-VALUE.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. In _weapon_aim_profile expose current selected action chain template and resolved native live chain parameters only when selected action identity is verified. For non-active mode use exact selected weapon tweak; never substitute unrelated currently active chain. Base max_jumps one hip/two brace, max_targets one, radius/angle live interpolation and buff modifiers via read-only ChainLightning.targeting_parameters. Preserve same direct scan/profile on both; chain link profile from actual action.chain_damage_settings.

2. In existing SmartAoEValue.native_profile/profile add explicit native Arc chain opportunity (distinct from stream and Staff). Reuse bounded existing target snapshot. Forecast only plausible eligible live nodes with native current side, alive, untargetable/electrocuted target-or-source gate, radius, angle, vertical/LOS conditions; no native ChainLightning.jump/make_chain execution. Respect unique targets, max jumps and current trait modifiers. Native root may differ after actual hit or death; if root or required geometry/buff unknown, keep direct value only or conservative opportunity label, never guaranteed chain hit.

3. Score collateral control/damage using actual link profile and conservative known eligible targets, not direct hit damage repeated at each target. Do not use generic AoE circle as all targets hit. Keep exact direct priority and hard disabler/safety veto; no group score can create new primary admission. Reuse existing S03 budget and temporary arena; retire at callback/owner change.

4. Pass only current action-local scalar chain parameters into AoE profile/choose and existing _evaluate_enemy bounded candidate path. Preserve normal direct estimate and native shot receipt family chain/auto.

## Provenance
- BATCH_RANGED_01_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.
