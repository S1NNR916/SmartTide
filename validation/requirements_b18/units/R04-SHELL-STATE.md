# R04-SHELL-STATE

Class: PRODUCTION; priority: P2; batch: DEV_39

P2 alternate is selected at native shot start based on nominal ammo, unlike P1 loader or P4 finite charge. Current effective_action only reads already-active state; P2 prospective mode can be wrong. P1/P4 existing loader does not explicitly check native reserve or special pool before candidate and unknown tx can remain latched without exact cancellation retirement; P4 same direct/cleave/burn comparison omits its stun/rending effects and actual charge spend.

Requirements: 3, 4, 7, 8, 19, 20, 23, 24, 27, 47.

Read `R04-SHELL-STATE.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. ```json
{
  "function": "SmartFireCycle.effective_action and _weapon_aim_profile",
  "edit": "Add explicit prospective vs observed active configuration descriptor for native activate_special_on_required_ammo actions. Read the correct current nominal ammo pool before start; if nominal requirement met project special shell, if native allow_shots_with_less_than_required_ammo and positive but insufficient project ordinary fallback, if zero no shot. Never set native special flag. After start use actual selected slot mode and current action generation, verify actual selected shell through existing receipt. Keep native actual spend independent of nominal threshold and pellet count."
}
```

2. ```json
{
  "function": "SmartMeleeRangedUtility._sd_shotgun_special_loader / _sd_shotgun_special_candidate / _sd_request_shotgun_special",
  "edit": "For exact native ranged_load_special, apply same native admission contract as weapon_action_handler_data 338-374: limited pool uses positive num_special_charges, otherwise reserve >= actual cost; do not assume reload is possible with full clip transfer because native admission occurs before start. Revalidate at Core commit. Carry native type, pre-start clip/reserve/charges, native loader identity and request scope. No loader for P2 automatic special or P3 flashlight."
}
```

3. ```json
{
  "function": "_sd_shotgun_injected135 / _sd_shotgun_observe135",
  "edit": "Extend current tx fields with pre/post native pool snapshots and observed start, actual has_refilled_ammunition, same-generation active flag, exact native terminal/cancel. P1 reserve cost and full-clip transfer, P4 separate one charge activation debit are distinct. Native finish may refill, so inspect actual mutation before retirement even if action has just ended. If canceled pre-refill with no activation, retire after verified native terminal; unknown does not permanently block later valid requests, but never retry during unresolved native owner. Manual adoption remains manual, not automatic acknowledgment."
}
```

4. ```json
{
  "function": "SmartAimingRuntimeAndLifecycle.special_value137 / smartdefense_enemy_hint",
  "edit": "Keep P1 cleave/slug/burn algorithms. Add typed P4 M1 stun opportunity from exact shell impact buff, active effect snapshot and control eligibility; bounded estimate, no assumed random tick or stun for immune/invalid target. P4 M2 rending uses exact 8s native buff and compatible subsequent damage opportunity; no fabricated immediate DPS or effect credit. Compare one special plus native load time/limited resource to ordinary on same current validated target/frontier. Preserve normal one-shot preference except actual supported independent control/group gain. Current exact loader route required; no synthetic ADS release."
}
```

5. ```json
{
  "function": "SmartShotgunValue / native shell profile consumers",
  "edit": "Pass actual/prospective shell and selected action, resource and mode generation in existing cache key. Invalidate on native mode/slot/reload/target-context changes, not persistent native special reset. Preserve per-shell armor thresholds and pellet spread. P3/P4 fixed native shot clock remains native admission; no universal hardcoded interval."
}
```

6. Core existing loader commit calls existing candidate and injected135; new scalars on existing tx only. Existing SmartFireCycle/SmartShotgunValue/TargetEvaluation receive mode descriptor. R01-NATIVE-RECEIPT supplies actual shell and dispatch; C01 supplies held bash ownership.

## Provenance
- BATCH_RANGED_04_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.
