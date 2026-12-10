# HOTFIX6 focused static callback and lexical scope review

Production source only. No Lua execution, syntax check, compiler or test. Scope includes affected modules, their changed functions and directly adjacent interfaces/initialization. Not a whole-modpack nil-free assertion.

## Demonstrated lexical defect

OFFLINE26 SmartAbilitiesNativeSettlement19.lua:1519 defines local proc_events in child_observer12. M.install:3282 is outside that lexical scope and reads the global. The actual repair exports wants_queued_proc6 from that child state, preserving required native module enum, server qualification, queued params identity, windows and Flash-pending branch. No _G.proc_events, empty fake enum or removal of observation. Module capability is explicitly classified unsupported if unavailable. State.windows and state.proc_origins initialized before hook registration; params must be actual table before indexing; no invented receipts.

## Demonstrated positional defect

1.13.4 native ActionShootHitScan/ActionShootPellets/ActionShootProjectile._shoot(self,position,rotation,power_level,charge_level,t,fire_config). Actual 1.14 hitscan stack has self,dt,t,position,rotation,power_level,charge_level,fire_config. Old G.before_shot sees numeric dt and t, not vectors. Shared DT13Compat decoder recognizes exact shape and uses native validators; original native sequence not normalized or retried. Actual current owner, template, native configuration, generation and context retained by respective consumers. No 1.14 pellet/projectile equivalence claim.

## Directly related registrations and dispositions

| File | Scope | Disposition | Evidence/correction |
| --- | --- | --- | --- |
| SmartAbilitiesNativeSettlement19.lua | M.install PlayerUnitBuffExtension.add_proc_event | SOURCE_CORRECTED | Out-of-scope global proc_events removed; child_observer12.wants_queued_proc6 closes over required module enum and state; queued_proc retains native params identity and Flash-pending branch. |
| DT13Compat.lua | shot_arguments6 / pellet_completion6 | SOURCE_CORRECTED | Finite times, native Vector3/Quaternion.is_valid, class-selected actual config field, guarded native component/list checks; scalar bounded diagnostics. Unknown does not publish observation. Shifted pellet/projectile shape qualified, not observed in 1.14 log. |
| SmartAimingCorruptor.lua | G.before_shot / G.after_shot / three _shoot registrations | SOURCE_CORRECTED | Validated actual shot vector/quaternion; current registered local context and resimulation; generic mission-object native ray retained; UNKNOWN no shot-away. Full original varargs and pack/unpack, exactly once. |
| SmartCombatNativeShotHooks.lua | ActionShootHitScan._shoot | SOURCE_CORRECTED | Decoder config/charge, context-local observation and exception-safe restoration; original varargs unchanged. |
| SmartCombatNativeShotHooks.lua | ActionShootPellets._shoot / _process_hits | SOURCE_CORRECTED | Validated config and shell callback, single shell lifecycle, unknown retires without confirmed complete; no observed 1.14 pellet signature. |
| SmartCombatNativeShotHooks.lua | ActionShootProjectile._shoot | SOURCE_CORRECTED | Validated config/charge; native launch remains separate from outcome; no observed 1.14 projectile signature. |
| SmartAbilitiesNativeSettlement19.lua | M.install ActionShootProjectile._shoot and missile spend | SOURCE_CORRECTED | Decoder supplies actual t and config, exact current tx and native readback, original varargs/errors/returns. |
| SmartAbilitiesNativeSettlement19.lua | child_observer12.install_veteran generic _shoot | COMPATIBLE_EXISTING_SOURCE | No positional geometry dependency; preserve existing observer and improve exceptional scope restoration/multiple returns. |
| SmartWeaponMissionHooks.lua | shooting: hitscan/pellets/projectile and pellet completion | SOURCE_CORRECTED | Remove args[6] legacy configuration assumption; preserve metrics/receipt identity and UNKNOWN outcomes; original native forwarding. |
| SmartWeaponMissionHooks.lua | shooting: ActionFlamerGas/ActionFlamerGasBurst | NOT_AFFECTED_ARGUMENT_INDEPENDENT | Do not reinterpret channel emission as hitscan/projectile layout; original args retained; existing selected action profile metrics. |
| SmartFireCycle.lua | install_action_shoot_receipts fixed_update, _spend_ammunition, _handle_shot_concluded_stats, _process_hits | SOURCE_CORRECTED | Keep separate known callback layouts; preserve full varargs/return arity and exception scope; guard absent shot result/pellet maps and validate completion config before receipt. |
| SmartFireCycle.lua | five _prepare_shooting registrations / observe_preparation | NOT_AFFECTED_ARGUMENT_INDEPENDENT | Uses actual self/current native owner; no old positional shot config. |
| InformationOverload/collector_attacks.lua | ActionShootHitScan._shoot | NOT_AFFECTED_ARGUMENT_INDEPENDENT | Uses self only for attack context. Frozen bytes unchanged. |
| InformationOverload/collector_attacks.lua | ActionShootProjectile._shoot | EXTERNAL_EVIDENCE_PENDING | Legacy positional fire_config (sixth after self). No actual projectile signature observation; retain all 331 frozen files. If shifted projectile callback is independently observed, minimal explicitly approved dependency exception is required; no global native argument rewrite. |

## Finite adjacent review

- Scope/declaration/export: child proc enum local, state method defined before M.install registers callback. DT13Compat decoder and completion method exported before dependent modules load. Native validators are actual pinned APIs; optional methods are checked before call. No fabricated module table.
- Result type and nil-key: invalid/missing callback config, time, vectors, parameter table, shot result or pellet maps cannot yield a confirmed receipt. Native configuration proxy reads are guarded. Unknown status distinct from a known event or zero resource.
- Ownership and lifetime: local player, current registered targeting/physics and resimulation gates in existing owners; preserve native original errors, full argument/return arity and restore observer scopes. No unboxed vector stored across callbacks. Current context retirement and native ordering still require independent runtime verification.
- Exact scope audit: read all production _shoot/_prepare_shooting registrations, their explicit positional fields, relevant completion/spend/fixed callbacks, and all newly changed functions. No arbitrary broad native API migration. The audit is static and finite; no assertion that all undeclared globals elsewhere are eliminated.
- InformationOverload projectile callback requires separate actual 1.14 evidence before any frozen exception. No edits to that dependency.
