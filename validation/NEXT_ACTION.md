# NEXT_ACTION - P0 AUTONOMOUS COMBAT RECOVERY & CONTEXT ECONOMY (R11, 2026-12-18)

Status: ACTIVE on `offline-142`. Live acceptance pending, release not approved. Full binding text: `validation/ACTIVE_REQUIREMENTS.md` section A (R11 n.m); REV2 and R1-R10 stay binding (sections B-D). Progress and continuation point: `validation/WORK_STATE.md`.

## Goal

With mouse and keyboard released, the enabled combat systems fight on their own: early first hit, continuous fast combos (ATTACK -> ATTACK -> REAL THREAT -> DEFENSE -> ATTACK), attacks held on target until contact, group fights in melee stance, timely defense, aggressive F/G and specials, best real TTK, minimal health loss, no interference with deliberate control. Real code fixes, not plans.

## Order (R11 17; adapt to code dependencies, skip nothing)

1. Context economy - start docs reorganized (R11 1). Done.
2. SmartAbilities `Archetype ability "nil"` (R11 10): `sprint_conflict_r8` / `AbilityTemplates24[native.ability_template]`, definitions with `inventory_item_name` (Drone) and other classes. Done in source.
3. No waiting between attacks (R11 3, 9): executor path plan -> accept -> start -> contact; `off-fov-reacquisition-owner-Aiming`, `manual-override`, `gate-no-native-envelope`, empty melee sensor; push_follow_up planned 05:31:42.515 never started.
4. Continuous fast combos, real TTK incl. group TTK (R11 3, 4, 11).
5. Follow-through to contact despite small mouse moves (R11 6): `SmartAimingMeleeAssist.lua` (`_melee_manual_move14627`, `_melee_follow_seed98`, `_melee_follow_through98`, `_melee_volume_yaw98`, manual-view-yield, 0.20 deg). Done in source.
6. Attack prepared during approach / sprint (R11 5). Done in source (trigger + Aiming sprint vetoes).
7. Autonomous 360 group fight, no minimum distance (R11 7).
8. Offense-defense cooperation (R11 8): Hound 05:31:06.562 expired dodge, 25 proximity_horde rejections, no counters, three knock-downs; no useless defense during deliberate sprint. Online attack start from replicated animation event done in source.
9. Remaining blockers and owner conflicts (R11 9), IO correlation (R11 13), smoothness (R11 14), then remaining REV2 (section D), then the archived queue (REV2 11.8, `requirements_b18/IMPLEMENTATION_STATE.json`).

## Constraints (details in AGENTS.md)

Native mechanics verified in `native_source/` on demand. No tests, validation, compilation or SHA256 without explicit command. Commit and push after each logical change. BetterInventory frozen; SmartRecoil only on concrete need; no new parallel engine, input owner or collector. Horde announcements never cause passivity (R11 15).
