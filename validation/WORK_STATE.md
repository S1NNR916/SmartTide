# Smart Family B18-3 work state

Branch `smartfamily-143-b18`, status `DEVELOPMENT_CANDIDATE`, mode `DEVELOPMENT`. The containing commit identifies the current source. The direct B17 parent is `59ef25b6c27cf2a7cad1c232b21328eb749165e7`. Validation is unauthorized. [Policy](../AGENTS.md) · [Scope](CURRENT_SCOPE_143.json)

## Production implementation

- Manual melee leaves physical primary and camera with the player on recognized melee-damageable mission objects, unsupported surfaces and unknown contact. Current hostile contact or exact automatic ownership retains the existing combat WAIT and protected windup.
- Defense retires stale reservations by player, slot, template, threat and generation. Fresh native redirect and retirement may settle the old guard subject to its native minimum and concurrent threats. Dodge acknowledgement is read before melee arbitration.
- Melee retains an admitted parser-owned route during competing physical primary. A direct special or final sweep can hand off to a legal native continuation after its last damage window. Roots from distinct admitted action families get a first evaluation within the existing cooperative 3 ms limit. Special comparisons reuse damage only within an exact weapon, native root, moveset, power and target scope and recompute breakpoints with fresh health.
- Ordinary admitted area grenades can try nearby legal native arcs against current formations. The final write checks live trajectory, identity and safety. Psyker force-field cancellation retains its exact owned equip hold until native normal aim permits cancel. Native manual instant placement continues to use its own engine route. An exact native terminal and observed cost settle a regular F/G activation without waiting for the fixed timer.
- Ranged physical equipment handoff keeps the camera and offensive controllers clear through the observed native wield action. Staff and Plasma settle their local synthetic owners once per physical request and do not extend a second cooldown every frame. Native ranged applicability observations are recorded separately from execution and absence proofs. [Ranged inventory](CURRENT_SCOPE_143.json)
- LuaJIT graph-cache values no longer directly retain their weak action-table keys, and an equipment change retires the previous graph. Earlier RuntimeFix, BetterInventory pacing and pressure controls remain in the preceding commit. The Lua heap incident at roughly 55 minutes still requires an extended LIVE witness. [Runtime references](evidence_b18/runtimefix_reference/)

## Work still open

- Complete all-template comparative melee quality, the automatic high-value special with actual resources and a meaningful native breakpoint, and useful action availability. Finish and dodge need all cross-owner cases. Historical coverage includes one finish case. Eight finish and nine dodge cases remain open.
- Complete the unresolved shared F/G routes and the four Staff physical quick-wield lifecycles, with prior native settlement, changed slot/template and a fresh independent action. The existing Staff fixture observes the preserved physical edge and retired charge. It cannot observe native equipment ownership. Two ranged camera cases and ten ranged fields still lack exact applicable execution or verified absence.
- Exercise all twelve manual object requirements, physical input and ownership through equipment changes, actual native and DMF behavior, memory admission and prolonged LIVE operation. [LIVE plan](LIVE_TEST_PLAN.md)
- Collect actual LuaJIT, DMF, native callback and memory observations and all independent functional evidence from the exact candidate. The existing runner stages paired functional and matrix work, independent witness intake, 340 direct benchmark measurements, controlled equal work, twelve profiling markers, seven determinism variants and SmartMatchmaking. Its nineteen gate positions are unchanged. [Authorized runner](RUN_OFFLINE.md)
- Review remaining dead-code candidates after functional completion. No candidate was removed based on textual reachability alone.

## Production changes since the preceding B18 checkpoint

The table compares production with `f0d0fa1d`. Harness, runner, inventory and documentation changes have separate Git diffs.

| Production file | Added | Removed |
| --- | ---: | ---: |
| SmartAbilitiesActionCoordinator.lua | 123 | 31 |
| SmartAbilitiesAoE.lua | 2 | 2 |
| SmartAbilitiesPolicy.lua | 2 | 1 |
| SmartAimingDestructibles.lua | 7 | 2 |
| SmartAimingRuntimeAndLifecycle.lua | 9 | 0 |
| SmartAimingTriggerAndLedger.lua | 6 | 9 |
| SmartAimingWeaponAndVisibility.lua | 45 | 0 |
| SmartAimingWeaponSwitch.lua | 14 | 3 |
| SmartPlasmaController.lua | 1 | 2 |
| SmartStaffController.lua | 1 | 2 |
| SmartCombatInputAndLifecycle_02.lua | 16 | 20 |
| SmartCombatInputAndLifecycle_03.lua | 2 | 1 |
| SmartCombatInputArbitration.lua | 2 | 2 |
| SmartDefenseCombatDecisions.lua | 57 | 15 |
| SmartDefenseLearningModel.lua | 1 | 0 |
| SmartMeleeAttackExecutor.lua | 10 | 8 |
| SmartMeleeDecisionEngine.lua | 30 | 4 |
| SmartMeleeNativeActionGraph.lua | 13 | 7 |
| SmartMeleeNativeChainRouting.lua | 53 | 3 |
| SmartMeleeSpecialResourcePolicy.lua | 16 | 13 |
| SmartMeleeSpecialSemantics.lua | 3 | 1 |
| SmartMeleeTrigger.lua | 41 | 15 |
| SmartMeleeWeaponCatalog.lua | 0 | 1 |

[Earlier checkpoint with prior production and evidence](https://github.com/S1NNR916/SmartTide/blob/f0d0fa1d41551823e99725d5e1fc9239bed168c0/validation/WORK_STATE.md)
