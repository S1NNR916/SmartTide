# R01-BOLT-VALUE

Class: PRODUCTION; priority: P3; batch: DEV_42

Native HitScan.process_hits selects damage_type_explode vs damage_type at actual distance with explosion_arming_distance_multiplier (104-108,377-400). _damage_type_for always prioritizes fc.damage_type and ignores distance/armed variant. Additionally SmartFireCycle.describe.explosive considers shell/projectile only and SmartAoEValue.native_profile has no Bolt conditional hitmass/penetration contract. Therefore armed direct type and conditional group effect opportunity are not represented. Native single/auto cadence is correct; do not convert hitscan to projectile/shell.

Requirements: .

Read `R01-BOLT-VALUE.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Extend _damage_type_for caller contract with current actual candidate hit distance and validated live attacker stat_buffs (already read in _estimate_noncrit_damage); for active shoot_hit_scan with native arming configuration follow _fetch_damage_type noncrit branch and scaled threshold exactly. At boundary select native armed type; if distance/buff/type unavailable, do not substitute a guaranteed armed effect. Preserve charged/profile selection and native noncrit behavior. Compare direct damage using actual direct profile, not explosion profile.

2. Represent explicit conditional hitscan effect metadata in current mode separately from cadence/family/prediction; bind to exact config. Use native hitmass_consumed_explosion kill/stop templates and penetration.stop_explosion_template, hitmass/armor/attack-result and scaled arming gates. Do not simply mark all armed shots as unconditional circle damage. Mode.explosive and N02 eligibility must distinguish conditional effects; preserve intentional exclusion until exact native accuracy accounting shown.

3. Extend existing SmartAoEValue native conditional line/effect valuation with exact Bolt source data. For credible first contact, use native noncrit hitmass budget and consume/stop read-only contract; no native attacks. Only forecast kill vs stop when known noncrit outcome/health and depleted budget justify that branch, with actual explosion profile and radius/LOS; otherwise no guaranteed collateral. World penetration stop depends actual surface and penetration; no wall bypass, no fabricated second hit. M1 vs M2 use exact depth, range, scaled arming, target_index increase and own profiles. Do not blindly reuse Plasma armor-specific unconditional approximation.

4. Evaluate direct and conditional opportunity on same current bounded snapshot and shared S03 deadline, preserving first-hit safety and direct weakspot/torso comparison. Carry exact actual shot identity for native receipt separately from damage forecast.

5. Update _estimate_noncrit_damage call to _damage_type_for with already-read distance/stat buffs; keep other callers compatible. _weapon_aim_profile/M.describe expose exact selected effect metadata; SmartAoEValue.profile and _evaluate_enemy consume it only in supported modes. N02-ACCURACY extension below controls any eligibility change, no extra trigger.

## Provenance
- BATCH_RANGED_01_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.
