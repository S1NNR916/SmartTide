# R02-FLAME-VALUE

Class: PRODUCTION; priority: P2; batch: DEV_36

Ordinary flamer has a native hip gas burst and sustained braced gas. SmartWeaponProfiles.damage_profile excludes gas and ordinary AoE profile has no flamer cone; generic weakspot target scoring does not reproduce native nil-zone/target-index gas semantics. Existing main Action.damage_template and current stream reach are valid and must be retained.

Requirements: 3, 4, 6, 7, 23, 44, 47, 50.

Read `R02-FLAME-VALUE.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Extend SmartWeaponProfiles.damage_profile to use native registered gas damage template for exact gas action, without overriding _action_damage_profiles or assuming hitscan profile. Select current burst vs continuous profile.

2. In _estimate_noncrit_damage and current target evaluation pass native appropriate gas contact context (nil-zone, actual target-index assumptions conservatively bounded), not guaranteed headshot from aim direction. Use existing native damage helper and actual armor.

3. Add ordinary flamer conservative cone opportunity to existing SmartAoEValue/profile and target comparison using native current gas size and reach already read in _weapon_aim_profile. Separate direct pulse forecast from conditional burn; reuse native-supported Inferno geometry pieces only when their contract truly matches. Do not invent stacks, all-target hits or server damage.

4. Keep current braced pulse continuity; native shot/debit observation remains R01-NATIVE-RECEIPT, no new controller. Optional enumeration under S03-BUDGET.

5. SmartAimingTargetEvaluation and TargetSelection use same current native gas snapshot and bounded cone estimate; ResponsiveTrigger existing admission/continuation unchanged.

## Provenance
- BATCH_RANGED_02_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.
