# R03-PHOSPHOR-VALUE

Class: PRODUCTION; priority: P2; batch: DEV_37

Current SmartAoEValue.native_profile 33-93 handles pellets and plasma but no inherent Phosphor profile, despite actual native hitscan on-minion-hit once-only backblast and typed burn/rending. Existing dot guard only reacts after confirmed buff report; it does not value legal initial control/effect opportunity. Backblast is zero attack, and treating it as direct shot AoE damage would be incorrect.

Requirements: 3, 4, 6, 8, 44, 47.

Read `R03-PHOSPHOR-VALUE.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Add a typed native inherent-effect profile to existing SmartAoEValue.native_profile/profile when exact selected Phosphor hitscan template exposes real minion-hit explosion, explode_once, arming distance and native backblast buff. Use actual native radius and target filters, compare actual direct hit value separately. In factor_for/choose represent zero-attack impact/control and bounded conditional buff opportunity, not other.dmg*factor as direct damage on neighbors. Exclude forbidden or urgent displacement; no claim that geometry is authoritative server effect. Preserve existing native first-surface gate and use parent budget.

2. Use actual native on-equip proc conditions and current observable target buffs when available: only wielded matching item, damaging ranged hit, one-stack burn and rending refresh. Backblast can apply burn through its own native effect, not rending by inference. Price one prospective burn interval conservatively and control only where native source and current eligibility support it; do not award 20/.55 ticks. Preserve current SmartFireCycle.native_dot_snapshot146/new_dot_guard146 and actual confirmed report guard; no second hook. Any prospective effect remains unobserved, never fabricated progress or damage.

3. Carry current exact profile/effect metadata through existing target evaluation, compare weakspot/torso using actual native damage profile (including ignore_hitzone_multiplier and finesse) and conditionally useful impact/burn versus current direct best. Separate immediate priority damage from future effect, do not wait on unconfirmed burn. No R01-CHEM mode switching or projectile marking inferred.

4. SmartAimingTargetEvaluation existing candidate pool/choose passes typed effect inputs (scalar current, no additional native object retention); existing dot report and shared first-hit used unchanged.

5. R01-CONTACT handles actual pistol whip; no buff-on-ranged-hit credit for sweep.

## Provenance
- BATCH_RANGED_03_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.
