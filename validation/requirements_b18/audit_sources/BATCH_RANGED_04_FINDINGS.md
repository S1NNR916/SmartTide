# SMART FAMILY B18 - RANGED_04 focused static source audit

Checkpoint: `0412-02`; branch `smartfamily-143-b18`; archive SHA-256 `22a8dfc0f35ae99295d2bf9e3ca8f6f84207a9c8f2153ba16aeb09725739934e`. Canonical production fingerprint `ef2ae1a193d43c48b8bbca940a179e027a05eb92ba25c9ccc00487b783785356` retained from FINAL queue, not recomputed.

## 1. Scope and closure

Original RANGED positions 46-65, in original CSV order before all deltas. All prior dispositions included. No overlaps with RANGED_01-03. No candidate execution, validation, compiler, GitHub, production modification, baseline or release approval. Independent data-reading and hashing only.

Assigned **20**, inspected **20**, resolved source dispositions **20**, incomplete source investigation **0**. 19 require production changes including shared native-receipt correction; one (Needle M3) has genuine external player-item mapping blocker. Source resolution is not implementation completion. Original queue source_investigation_omissions matched: **0** (scope override; original omissions are not used to exclude any ranged identity).

| Batch | Identities | Original matrix fields | Historical observations |
|---|---:|---:|---:|
| RANGED_01 | 15 | 360 | 630 |
| RANGED_02 | 15 | 360 | 398 |
| RANGED_03 | 15 | 360 | 578 |
| RANGED_04 | 20 | 480 | 680 |
| TOTAL | 65 | 1560 | 2286 |

Disjoint identity and original CSV ordinal sets from the three previous deltas and this batch were compared against the original supplied matrices: exact union, no overlap. All 199 inventory positions, 50 original requirements, 19 historical gate definitions, 65/1560/2286 denominators retained. No historical receipt is current evidence.

## 2. Shared source contracts (apply to all assigned identities, with individual distinctions below)

Native BaseTemplateSettings supplies missing actions and ordered missing root keys, not a replacement of weapon-specific input order. ActionInputHierarchy.add_missing appends only absent keys; generated wield and unwield edges preserve the native conditions. Explicit native chain candidates in SmartFireCycle.resolve are validated by the live handler, including conditional action ordering. A graph edge is not permission. The native active action and actual selected configuration determine mode; keep manual LMB/RMB, native minimum hold, real release and actual equipment/context owner.

Native dispatch, per-shell pellet batches, resource mutation, concluded attack statistic and actual server hit/effect are distinct. ActionShoot.start may activate an alternate shell before firing; _spend_ammunition owns actual native modifiers and debit. ActionShootPellets._next_fire_state continues until all pellets and native max-shot state, not per-pellet input. ActionShoot._handle_shot_concluded_stats records the actual native concluded attack when valid. Reload transfer/refill is not firing. Current _observe_shot loose OR is the same demonstrated parent defect in each actual native route, not 20 unrelated new defects.

Production path: _weapon_aim_profile -> SmartFireCycle.resolve/effective_action/live_description/resources -> _select_live_damage_destination/_evaluate_enemy -> _fire_ready/_maybe_auto_fire -> ResponsiveTrigger.tick and _inject_fire -> native handler -> existing dispatch/processed receipt -> _observe_shot/terminal -> native statistic if applicable. Existing defense requests and Core cache writer own contact/held specials; existing SmartMeleeRangedUtility owns shotgun loader. Native physical inputs and emergency protection remain primary. Reuse shared context retirement and cooperative budget; no measured compliance.

### Native reference map
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/base_template_settings.lua:110-377` - generate_unwield_action; base actions; base hierarchy; generate_action_overrides; generate_wield_chain_actions
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_input_hierarchy.lua:48-62` - add_missing: keep ordered destination, append missing input keys only
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua:215-316` - native action start/context/used input
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_action_handler_data.lua:338-374` - native ranged_load_special admission; native action-kind dispatch
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot.lua:170-200` - start: nominal-ammo conditional special state
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot.lua:315-374` - fire state, dispatch, spend and native state transition
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot.lua:402-563` - _prepare_shooting and _spend_ammunition: native buff/cost accounting
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot.lua:1168-1218` - _handle_shot_concluded_stats; actual ammo pool and timestamp
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot_pellets.lua:151-357` - _shoot/_save_pellet_hits
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot_pellets.lua:358-775` - _process_hits; _add_shotshell_buff
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot_pellets.lua:824-915` - _next_fire_state, _prepare_shooting, _shotshell_template
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:274-325` - shots_fired, shots_missed, native accuracy

### Production reference map
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingConfigurationAndContext.lua:316-378` - _capture_smart_targeting, _direct_local_context, _stock_targeting_context
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingConfigurationAndContext.lua:760-984` - _weapon_aim_profile: resolved native action, selected mode, resource and native validator
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua:156-375` - resolve / effective_action / describe
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua:452-520` - live_description: actual action and handling, configuration and chain cadence
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua:585-648` - resources
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua:862-930` - install: existing native observation / pellet hooks
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartWeaponProfiles.lua:84-167` - native armor, spread, falloff and range
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartWeaponProfiles.lua:210-239` - profile weighting
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingDamageAndWeakspots.lua:242-305` - _estimate_noncrit_damage
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetEvaluation.lua:306-581` - _select_live_damage_destination
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetEvaluation.lua:1083-1558` - _evaluate_enemy: bounded native target/area value
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetSelection.lua:674-794` - _remember_ranged_point25, selection and challenger context
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTriggerAndLedger.lua:107-140` - _fire_ready
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTriggerAndLedger.lua:384-565` - _maybe_auto_fire
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTriggerAndLedger.lua:922-1110` - _manual_weapon_switch85, trigger_tick146, _inject_fire
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTrackingAndFire.lua:550-654` - _shot_snapshot, _observe_shot
- `install/mods/SmartAiming/scripts/mods/SmartAiming/ResponsiveTrigger.lua:21-104` - requested_start143 / native generation and continuation admission
- `install/mods/SmartAiming/scripts/mods/SmartAiming/ResponsiveTrigger.lua:117-312` - tick: native owner, pending, auto/burst/single settlement
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput.lua:241-320` - native_special_routes25
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingWeaponAndVisibility.lua:522-541` - _physics_world
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingWeaponAndVisibility.lua:664-821` - _shot_first_hit
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingWeaponSwitch.lua:19-93` - native wield/physical equipment ownership
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua:123-185` - clear_target_snapshots18 / _reset_runtime
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua:1365-1387` - disable/unload and retirement
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatPerformanceBudget.lua:8-138` - shared optional queue and deadline
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartDamageEvidence44.lua:229-287` - install_hooks (existing damage observer)

## 3. Individual source adjudications

Each section cites actual native template, generated routes, exact selected contracts and its applicable unit extensions. The JSON delta contains the full line-indexed ordered action/condition evidence and original matrix/historical ordinals; the unit JSON carries exact function-level changes and caller invariants.

### 46. `ogryn_rippergun_p1_m1`

Original CSV data ordinal `117` (line/record `118`); original closure `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`; final source disposition **CONFIRMED_PRODUCTION_CHANGE_REQUIRED**.

Native hip/brace fire are distinct actions (230-302 / 303-367). 21 pellets per shell; default_rippergun_assault -> default_rippergun_snp. The handling template name does not determine cardinality. Native handling 450-489: burst startup 0.1, interval 0.15->0.075, max3; semi startup 0.1, interval 0.125->0.075, max2; auto startup 0.1, M1 0.25->0.15, M2 0.225->0.125. Preserve the native minimum hold and release legality, including a held physical RMB/LMB; no synthetic repeated pressed edges to simulate native continuation. Special is an actual stabbing sweep, not a loaded shell; native damage window and contact depend on that action. Brace reload remains distinct from ordinary reload. No charge or vent route.

**Fire configuration:** {"hip": "rippergun_burst (max 3), hold 0.5, action 1 s", "ads": "rippergun_full_auto (unbounded), hold 0.5; release chain", "shells": "21 pellets per shell; default_rippergun_assault -> default_rippergun_snp"}

**Native resource:** One nominal ammo unit per native shell, not one per pellet. Native spend modifiers and partial magazine are observed separately; a finite burst can end early on actual depletion/interruption.

**Special and continuation:** action_stab 572-669; native rippergun_weapon_special profile, generated wield edges, admitted stab/self chain, use native contact and recovery; any talent/bleed value must be bound to active exact native source, not presumed.

**Reload:** Distinct action_brace_reload and action_reload, 3 s base (native scaled handling). Do not use reload-start as refill; preserve original brace-return permission.

**Supported production to preserve:** Existing pellet mode, live handling and native burst/auto continuation are supported; no new firing controller. Existing defense remains highest priority.

**Changes:** R01-NATIVE-RECEIPT, R01-CONTACT, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/ogryn_rippergun_p1_m1.lua:1-990` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua:450-489` - rippergun firing variants
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/settings_templates/rippergun_shotshell_templates.lua:12-153` - actual six native shotshell templates
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/settings_templates/rippergun_damage_profile_templates.lua:1-606` - native Ripper damage profiles and overrides

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 194-229 | kind = "ranged_wield",; weapon_handling_template = "time_scale_1_3", |
| `action_shoot_hip` | 230-302 | ammunition_usage = 1,; kind = "shoot_pellets",; minimum_hold_time = 0.5,; start_input = "shoot",; weapon_handling_template = "rippergun_burst",; shotshell = ShotshellTemplates.default_rippergun_assault, |
| `action_shoot_zoomed` | 303-367 | ammunition_usage = 1,; kind = "shoot_pellets",; minimum_hold_time = 0.5,; start_input = "zoom_shoot",; weapon_handling_template = "rippergun_full_auto",; shotshell = ShotshellTemplates.default_rippergun_snp, |
| `action_zoom` | 368-397 | kind = "aim",; start_input = "zoom",; weapon_handling_template = "time_scale_1_3", |
| `action_zoom_fast` | 398-426 | kind = "aim",; start_input = nil, |
| `action_unzoom` | 427-445 | kind = "unaim",; start_input = "zoom_release", |
| `action_brace_reload` | 446-507 | kind = "reload_state",; start_input = "brace_reload",; weapon_handling_template = "time_scale_1_2", |
| `action_reload` | 508-571 | kind = "reload_state",; start_input = "reload",; weapon_handling_template = "time_scale_1_2", |
| `action_stab` | 572-669 | kind = "sweep",; start_input = "stab",; damage_profile = DamageProfileTemplates.rippergun_weapon_special, |
| `action_inspect` | 670-697 | kind = "inspect",; start_input = "inspect_start", |
| `action_inspect_alt` | 698-719 | kind = "inspect", |

**Specialist production callers:**
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:1779-2058` - _ranged_push_action_settings, _ranged_special_timing25, _ranged_push_geometry25
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3411-3490` - _ranged_push_worthwhile
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3576-3630` - _request_ranged_push
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:40-110` - ranged_push_owned25 / _cancel_ranged_push25
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:439-486` - parse_input140: hard physical override and early return
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1086-1215` - native ranged special writer, manual handoff and release

**Future acceptance:** M1/M2: 3-shell hip, unbounded ADS; M3: 2-shell hip, 3-shell ADS. Test full and short ammo, physical early release vs minimum hold, actual stop, pending/active context, two or three distinct per-shell emissions and one terminal per generation; stab contact, native debit and no cross-mode receipt.

24 matrix positions, 72 historical observations in 13 groups. No runtime PASS.

### 47. `ogryn_rippergun_p1_m2`

Original CSV data ordinal `118` (line/record `119`); original closure `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`; final source disposition **CONFIRMED_PRODUCTION_CHANGE_REQUIRED**.

Native hip/brace fire are distinct actions (227-298 / 299-362). 7 pellets per shell; rippergun_p1_m2_assault -> rippergun_p1_m2_snp; both select M2 damage. The handling template name does not determine cardinality. Native handling 450-489: burst startup 0.1, interval 0.15->0.075, max3; semi startup 0.1, interval 0.125->0.075, max2; auto startup 0.1, M1 0.25->0.15, M2 0.225->0.125. Preserve the native minimum hold and release legality, including a held physical RMB/LMB; no synthetic repeated pressed edges to simulate native continuation. Special is an actual stabbing sweep, not a loaded shell; native damage window and contact depend on that action. Brace reload remains distinct from ordinary reload. No charge or vent route.

**Fire configuration:** {"hip": "rippergun_burst (max 3), hold 0.25, action 0.5 s", "ads": "rippergun_full_auto_slow (math.huge max), hold 0.5", "shells": "7 pellets per shell; rippergun_p1_m2_assault -> rippergun_p1_m2_snp; both select M2 damage"}

**Native resource:** One nominal ammo unit per native shell, not one per pellet. Native spend modifiers and partial magazine are observed separately; a finite burst can end early on actual depletion/interruption.

**Special and continuation:** action_stab 567-664; native rippergun_weapon_special profile, generated wield edges, admitted stab/self chain, use native contact and recovery; any talent/bleed value must be bound to active exact native source, not presumed.

**Reload:** Distinct action_brace_reload and action_reload, 3 s base (native scaled handling). Do not use reload-start as refill; preserve original brace-return permission.

**Supported production to preserve:** Existing pellet mode, live handling and native burst/auto continuation are supported; no new firing controller. Existing defense remains highest priority.

**Changes:** R01-NATIVE-RECEIPT, R01-CONTACT, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/ogryn_rippergun_p1_m2.lua:1-977` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua:450-489` - rippergun firing variants
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/settings_templates/rippergun_shotshell_templates.lua:12-153` - actual six native shotshell templates
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/settings_templates/rippergun_damage_profile_templates.lua:1-606` - native Ripper damage profiles and overrides

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 194-226 | kind = "ranged_wield",; weapon_handling_template = "time_scale_1_3", |
| `action_shoot_hip` | 227-298 | ammunition_usage = 1,; kind = "shoot_pellets",; minimum_hold_time = 0.25,; start_input = "shoot",; weapon_handling_template = "rippergun_burst",; shotshell = ShotshellTemplates.rippergun_p1_m2_assault, |
| `action_shoot_zoomed` | 299-362 | ammunition_usage = 1,; kind = "shoot_pellets",; minimum_hold_time = 0.5,; start_input = "zoom_shoot",; weapon_handling_template = "rippergun_full_auto_slow",; shotshell = ShotshellTemplates.rippergun_p1_m2_snp, |
| `action_zoom` | 363-392 | kind = "aim",; start_input = "zoom",; weapon_handling_template = "time_scale_1_3", |
| `action_zoom_fast` | 393-421 | kind = "aim",; start_input = nil, |
| `action_unzoom` | 422-440 | kind = "unaim",; start_input = "zoom_release", |
| `action_brace_reload` | 441-502 | kind = "reload_state",; start_input = "brace_reload",; weapon_handling_template = "time_scale_1_2", |
| `action_reload` | 503-566 | kind = "reload_state",; start_input = "reload",; weapon_handling_template = "time_scale_1_2", |
| `action_stab` | 567-664 | kind = "sweep",; start_input = "stab",; damage_profile = DamageProfileTemplates.rippergun_weapon_special, |
| `action_inspect` | 665-692 | kind = "inspect",; start_input = "inspect_start", |
| `action_inspect_alt` | 693-714 | kind = "inspect", |

**Specialist production callers:**
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:1779-2058` - _ranged_push_action_settings, _ranged_special_timing25, _ranged_push_geometry25
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3411-3490` - _ranged_push_worthwhile
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3576-3630` - _request_ranged_push
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:40-110` - ranged_push_owned25 / _cancel_ranged_push25
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:439-486` - parse_input140: hard physical override and early return
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1086-1215` - native ranged special writer, manual handoff and release

**Future acceptance:** M1/M2: 3-shell hip, unbounded ADS; M3: 2-shell hip, 3-shell ADS. Test full and short ammo, physical early release vs minimum hold, actual stop, pending/active context, two or three distinct per-shell emissions and one terminal per generation; stab contact, native debit and no cross-mode receipt.

24 matrix positions, 72 historical observations in 13 groups. No runtime PASS.

### 48. `ogryn_rippergun_p1_m3`

Original CSV data ordinal `119` (line/record `120`); original closure `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`; final source disposition **CONFIRMED_PRODUCTION_CHANGE_REQUIRED**.

Native hip/brace fire are distinct actions (209-281 / 282-345). 7 pellets per shell; rippergun_p1_m3_assault -> rippergun_p1_m3_snp; both select M3 damage. The handling template name does not determine cardinality. Native handling 450-489: burst startup 0.1, interval 0.15->0.075, max3; semi startup 0.1, interval 0.125->0.075, max2; auto startup 0.1, M1 0.25->0.15, M2 0.225->0.125. Preserve the native minimum hold and release legality, including a held physical RMB/LMB; no synthetic repeated pressed edges to simulate native continuation. Special is an actual stabbing sweep, not a loaded shell; native damage window and contact depend on that action. Brace reload remains distinct from ordinary reload. No charge or vent route.

**Fire configuration:** {"hip": "rippergun_semi (max 2), hold 0.5, action 1 s", "ads": "rippergun_burst (max 3), hold 0.5, action 1 s", "shells": "7 pellets per shell; rippergun_p1_m3_assault -> rippergun_p1_m3_snp; both select M3 damage"}

**Native resource:** One nominal ammo unit per native shell, not one per pellet. Native spend modifiers and partial magazine are observed separately; a finite burst can end early on actual depletion/interruption.

**Special and continuation:** action_stab 550-647; native rippergun_weapon_special profile, generated wield edges, admitted stab/self chain, use native contact and recovery; any talent/bleed value must be bound to active exact native source, not presumed.

**Reload:** Distinct action_brace_reload and action_reload, 3 s base (native scaled handling). Do not use reload-start as refill; preserve original brace-return permission.

**Supported production to preserve:** Existing pellet mode, live handling and native burst/auto continuation are supported; no new firing controller. Existing defense remains highest priority.

**Changes:** R01-NATIVE-RECEIPT, R01-CONTACT, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/ogryn_rippergun_p1_m3.lua:1-960` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua:450-489` - rippergun firing variants
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/settings_templates/rippergun_shotshell_templates.lua:12-153` - actual six native shotshell templates
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/settings_templates/rippergun_damage_profile_templates.lua:1-606` - native Ripper damage profiles and overrides

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 176-208 | kind = "ranged_wield",; weapon_handling_template = "time_scale_1_3", |
| `action_shoot_hip` | 209-281 | ammunition_usage = 1,; kind = "shoot_pellets",; minimum_hold_time = 0.5,; start_input = "shoot",; weapon_handling_template = "rippergun_semi",; shotshell = ShotshellTemplates.rippergun_p1_m3_assault, |
| `action_shoot_zoomed` | 282-345 | ammunition_usage = 1,; kind = "shoot_pellets",; minimum_hold_time = 0.5,; start_input = "zoom_shoot",; weapon_handling_template = "rippergun_burst",; shotshell = ShotshellTemplates.rippergun_p1_m3_snp, |
| `action_zoom` | 346-375 | kind = "aim",; start_input = "zoom",; weapon_handling_template = "time_scale_1_3", |
| `action_zoom_fast` | 376-404 | kind = "aim",; start_input = nil, |
| `action_unzoom` | 405-423 | kind = "unaim",; start_input = "zoom_release", |
| `action_brace_reload` | 424-485 | kind = "reload_state",; start_input = "brace_reload",; weapon_handling_template = "time_scale_1_2", |
| `action_reload` | 486-549 | kind = "reload_state",; start_input = "reload",; weapon_handling_template = "time_scale_1_2", |
| `action_stab` | 550-647 | kind = "sweep",; start_input = "stab",; damage_profile = DamageProfileTemplates.rippergun_weapon_special, |
| `action_inspect` | 648-675 | kind = "inspect",; start_input = "inspect_start", |
| `action_inspect_alt` | 676-697 | kind = "inspect", |

**Specialist production callers:**
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:1779-2058` - _ranged_push_action_settings, _ranged_special_timing25, _ranged_push_geometry25
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3411-3490` - _ranged_push_worthwhile
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3576-3630` - _request_ranged_push
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:40-110` - ranged_push_owned25 / _cancel_ranged_push25
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:439-486` - parse_input140: hard physical override and early return
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1086-1215` - native ranged special writer, manual handoff and release

**Future acceptance:** M1/M2: 3-shell hip, unbounded ADS; M3: 2-shell hip, 3-shell ADS. Test full and short ammo, physical early release vs minimum hold, actual stop, pending/active context, two or three distinct per-shell emissions and one terminal per generation; stab contact, native debit and no cross-mode receipt.

24 matrix positions, 56 historical observations in 13 groups. No runtime PASS.

### 49. `ogryn_thumper_p1_m1`

Original CSV data ordinal `120` (line/record `121`); original closure `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`; final source disposition **CONFIRMED_PRODUCTION_CHANGE_REQUIRED**.

Hip and ADS actions both emit pellets; 32 native pellets in default_thumper_assault and default_thumper_assault_ads. Both profiles select default_ogryn_shotgun_assault but use different shell spreads. No projectile effect is inferred from grenade-launcher nomenclature. The native bash and bash-right are successive damaging sweep contacts, not two simultaneously executable actions.

**Fire configuration:** "hip/ADS immediate_single_shot, action duration 0.2; 32 pellets, different shell templates"

**Native resource:** One nominal round per shell; reload is a native separate state, pellet completion not 32 attacks.

**Special and continuation:** action_bash 437-547, action_bash_right 548-658: light_ogryn_shotgun_tank, damage windows .5333-.7333 and .6-.8, duration 1.2. Ordered continuation and live contact admission.

**Reload:** action_reload 374-436, 2.333 base, native reload state.

**Supported production to preserve:** Keep current native pellet classification, weakspot/armor/shell spread valuation and separate defensive owner.

**Changes:** R01-NATIVE-RECEIPT, R01-CONTACT, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/ogryn_thumper_p1_m1.lua:1-914` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/settings_templates/thumper_shotshell_templates.lua:12-58` - actual hip/ADS shell definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/settings_templates/thumper_damage_profile_templates.lua:1-348` - Thumper contact and pellet damage definitions

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 159-191 | kind = "ranged_wield", |
| `action_shoot_hip` | 192-267 | ammunition_usage = 1,; kind = "shoot_pellets",; start_input = "shoot_pressed",; weapon_handling_template = "immediate_single_shot",; shotshell = ShotshellTemplates.default_thumper_assault, |
| `action_zoom` | 268-290 | kind = "aim",; start_input = "zoom", |
| `action_unzoom` | 291-311 | kind = "unaim",; start_input = "zoom_release", |
| `action_shoot_zoomed` | 312-373 | ammunition_usage = 1,; kind = "shoot_pellets",; start_input = "zoom_shoot",; weapon_handling_template = "immediate_single_shot",; shotshell = ShotshellTemplates.default_thumper_assault_ads, |
| `action_reload` | 374-436 | kind = "reload_state",; start_input = "reload",; weapon_handling_template = "time_scale_1_1", |
| `action_bash` | 437-547 | kind = "sweep",; start_input = "bash",; damage_profile = DamageProfileTemplates.light_ogryn_shotgun_tank, |
| `action_bash_right` | 548-658 | kind = "sweep",; start_input = nil,; weapon_handling_template = "time_scale_1_1",; damage_profile = DamageProfileTemplates.light_ogryn_shotgun_tank, |

**Specialist production callers:**
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:1779-2058` - _ranged_push_action_settings, _ranged_special_timing25, _ranged_push_geometry25
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3411-3490` - _ranged_push_worthwhile
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3576-3630` - _request_ranged_push
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:40-110` - ranged_push_owned25 / _cancel_ranged_push25
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:439-486` - parse_input140: hard physical override and early return
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1086-1215` - native ranged special writer, manual handoff and release

**Future acceptance:** Single hip and aimed shell with all pellet batches concluded; interrupted shell cannot claim all hits. Both native bash branches, blocker/late target, ordinary comparison, real reload.

24 matrix positions, 26 historical observations in 13 groups. No runtime PASS.

### 50. `ogryn_thumper_p1_m2`

Original CSV data ordinal `121` (line/record `122`); original closure `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`; final source disposition **CONFIRMED_PRODUCTION_CHANGE_REQUIRED**.

Actual kind is shoot_projectile in both actions despite hip carrying shotshell presentation. SmartFireCycle.describe checks projectile kind before pellet metadata, correctly. Hip selects ogryn_thumper_grenade_hip_fire; aimed selects ogryn_thumper_grenade_aim. Native projectile effect is impact/fuse dependent, sticky on specified monster/Ogryn tags; min life/arm timing and different trajectory inputs are not immediate explosion receipts. Native explosion has scalable radius table, close and far profiles. SmartAoEValue.profile currently falls back to fixed legacy 3m circle from template prefix, omitting the selected projectile explosion/fuse geometry; this is a projection deficiency, not missing native launch.

**Fire configuration:** "hip/ADS immediate_single_shot, duration 0.75; selected projectile configurations differ, not pellets"

**Native resource:** One nominal round per dispatch. Dispatch, native resource debit, eventual impact/explosion and actual damage are separate.

**Special and continuation:** action_bash 448-557, action_bash_right 558-668, same contact profile as M1 and windows .5333-.7333/.6-.8; use existing contact owner.

**Reload:** action_reload 382-447, 2.333 base.

**Supported production to preserve:** Preserve current projectile intercept and conservative unverified outcome; no new projectile hook or synthetic damage.

**Changes:** R01-NATIVE-RECEIPT, R01-CONTACT, R04-THUMPER-VALUE, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/ogryn_thumper_p1_m2.lua:1-926` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/player_projectile_templates.lua:57-143` - ogryn_thumper_grenade_hip_fire / aim
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_weapon_explosion_templates.lua:83-110` - ogryn_thumper_grenade_instant radius/close/far damage
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot_projectile.lua:1-85` - ActionShootProjectile._shoot and item association
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/settings_templates/thumper_damage_profile_templates.lua:1-348` - native projectile and contact damage

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 160-196 | kind = "ranged_wield", |
| `action_shoot_hip` | 197-274 | ammunition_usage = 1,; kind = "shoot_projectile",; start_input = "shoot_pressed",; weapon_handling_template = "immediate_single_shot",; projectile = ProjectileTemplates.ogryn_thumper_grenade_hip_fire,; shotshell = ShotshellTemplates.default_thumper_assault, |
| `action_zoom` | 275-297 | kind = "aim",; start_input = "zoom", |
| `action_unzoom` | 298-318 | kind = "unaim",; start_input = "zoom_release", |
| `action_shoot_zoomed` | 319-381 | ammunition_usage = 1,; kind = "shoot_projectile",; start_input = "zoom_shoot",; weapon_handling_template = "immediate_single_shot",; projectile = ProjectileTemplates.ogryn_thumper_grenade_aim, |
| `action_reload` | 382-447 | kind = "reload_state",; start_input = "reload",; weapon_handling_template = "time_scale_1", |
| `action_bash` | 448-557 | kind = "sweep",; start_input = "bash",; damage_profile = DamageProfileTemplates.light_ogryn_shotgun_tank, |
| `action_bash_right` | 558-668 | kind = "sweep",; start_input = nil,; weapon_handling_template = "time_scale_1_1",; damage_profile = DamageProfileTemplates.light_ogryn_shotgun_tank, |

**Specialist production callers:**
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:1779-2058` - _ranged_push_action_settings, _ranged_special_timing25, _ranged_push_geometry25
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3411-3490` - _ranged_push_worthwhile
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3576-3630` - _request_ranged_push
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:40-110` - ranged_push_owned25 / _cancel_ranged_push25
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:439-486` - parse_input140: hard physical override and early return
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1086-1215` - native ranged special writer, manual handoff and release
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAoEValue.lua:8-151` - impact_of, native_profile, M.profile (legacy fallback)
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartProjectileIntercept.lua:416-610` - _projectile_aim_point, selected native launch integration

**Future acceptance:** Exact selected projectile identity/trajectory, no misclassified pellet, launch receipt even if no target hit, early impact/normal fuse/sticky eligibility, conditional radius and actual server evidence; both bashes.

24 matrix positions, 28 historical observations in 13 groups. No runtime PASS.

### 51. `ogryn_thumper_p1_m3`

Original CSV data ordinal `122` (line/record `123`); original closure `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`; final source disposition **CONFIRMED_PRODUCTION_CHANGE_REQUIRED**.

Both actions use ogryn_thumper_p1_m3_bfg hitscan; not the M2 projectile. Native collision combines static ray and dynamic sphere radius .25, range100. Actual thumper profile is the BFG profile; no named projectile explosion assumption. Shared current _shot_first_hit uses ray rather than the selected native dynamic sphere; extend existing geometry unit.

**Fire configuration:** "hip/ADS stubrevolver_single_shot, duration .25; hitscan (one native emission)"

**Native resource:** One nominal ammo unit, native exact spend including modifiers; no pellet count.

**Special and continuation:** action_bash 461-558 and action_bash_right 559-655, light_ogryn_shotgun_tank, windows .5667-.7 and .6333-.7333.

**Reload:** action_reload 397-460, 2.333 base.

**Supported production to preserve:** Preserve the actual hitscan family and legal native reload; no projectile or explosion controller.

**Changes:** R01-NATIVE-RECEIPT, R01-CONTACT, R01-HITSCAN-GEOMETRY, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/ogryn_thumper_p1_m3.lua:1-905` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/settings_templates/thumper_hitscan_templates.lua:1-35` - native M3 BFG hitscan
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/settings_templates/thumper_damage_profile_templates.lua:1-348` - M3 BFG and contact profiles
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua:793-805` - stubrevolver_single_shot

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 160-196 | kind = "ranged_wield", |
| `action_shoot_hip` | 197-268 | ammunition_usage = 1,; kind = "shoot_hit_scan",; start_input = "shoot_pressed",; weapon_handling_template = "stubrevolver_single_shot",; hit_scan_template = HitScanTemplates.ogryn_thumper_p1_m3_bfg, |
| `action_zoom` | 269-290 | kind = "aim",; start_input = "zoom", |
| `action_unzoom` | 291-311 | kind = "unaim",; start_input = "zoom_release", |
| `action_shoot_zoomed` | 312-396 | ammunition_usage = 1,; kind = "shoot_hit_scan",; start_input = "zoom_shoot",; weapon_handling_template = "stubrevolver_single_shot",; hit_scan_template = HitScanTemplates.ogryn_thumper_p1_m3_bfg, |
| `action_reload` | 397-460 | kind = "reload_state",; start_input = "reload",; weapon_handling_template = "time_scale_1_1", |
| `action_bash` | 461-558 | kind = "sweep",; start_input = "bash",; damage_profile = DamageProfileTemplates.light_ogryn_shotgun_tank, |
| `action_bash_right` | 559-655 | kind = "sweep",; start_input = nil,; damage_profile = DamageProfileTemplates.light_ogryn_shotgun_tank, |

**Specialist production callers:**
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:1779-2058` - _ranged_push_action_settings, _ranged_special_timing25, _ranged_push_geometry25
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3411-3490` - _ranged_push_worthwhile
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3576-3630` - _request_ranged_push
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:40-110` - ranged_push_owned25 / _cancel_ranged_push25
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:439-486` - parse_input140: hard physical override and early return
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1086-1215` - native ranged special writer, manual handoff and release

**Future acceptance:** Hip and aimed sphere/static geometry, blocker disagreement, one emission and one actual cost, both bash windows, no invented M2 explosion.

24 matrix positions, 26 historical observations in 13 groups. No runtime PASS.

### 52. `shotgun_p1_m1`

Original CSV data ordinal `123` (line/record `124`); original closure `IMPLEMENTED_AWAITING_VALIDATION`; final source disposition **CONFIRMED_PRODUCTION_CHANGE_REQUIRED**.

Ordinary: default_shotgun_assault / default_shotgun_killshot, 13 ordinary pellets. Alternate: shotgun_cleaving_special (13 horizontal pellets; actual cleave profile). Native loading is ranged_load_special (1.5 s total) with refill at .62 scaled, cost 1 from reserve, refill_amount 1. At full clip native start transfers one ordinary round to reserve; actual refill sets special_active. finish can invoke _reload, so interrupted start and real refill must be distinguished. Native ActionShootPellets clears special at shell conclusion. Existing cleaving_value18 estimates bounded group contact; keep current group gain calculation and native first-hit checks. Existing loader admits exact chain, compares same normal snapshot and verifies action start/refill, but has no early native reserve-cost check and leaves unresolved tx state without a scoped native terminal retirement; extend the existing transaction rather than rewriting the value path.

**Fire configuration:** "hip and ADS immediate single shell; from-reload native shotgun_from_reload startup .3, not separate burst"

**Native resource:** Nominal 1 ordinary round per shell; loader cost=1 from reserve and native refill/transfer distinct from later shot. Track clip and reserve before/after; not a new special pool.

**Special and continuation:** action_weapon_special = ranged_load_special; no charge-release or contact special. Only native loaded shell, one alternate shell and normal subsequent shots.

**Reload:** action_start_reload .95, action_reload_loop .5; refill timings .62/.1 and native interrupt chain. Do not equate reload loop count with shot count.

**Supported production to preserve:** Existing cleaving_value18 estimates bounded group contact; keep current group gain calculation and native first-hit checks.

**Changes:** R01-NATIVE-RECEIPT, R04-SHELL-STATE, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, N02-ACCURACY. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p1_m1.lua:1-1110` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/shotshell_templates.lua:83-179` - global per-mark ordinary shotgun shells
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_shotshell_templates.lua:14-173` - ordinary/cleaving/slug/burninating shells
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_damage_profile_templates.lua:1-2008` - exact per-mark native damage profiles and overrides
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_ranged_load_special.lua:1-114` - ActionRangedLoadSpecial.start/fixed_update/finish/_reload
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua:402-408` - from-reload handling

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 183-214 | kind = "ranged_wield", |
| `action_shoot_hip` | 215-297 | ammunition_usage = 1,; kind = "shoot_pellets",; start_input = "shoot_pressed",; weapon_handling_template = "immediate_single_shot",; shotshell = ShotshellTemplates.default_shotgun_assault,; shotshell_special = ShotshellTemplates.shotgun_cleaving_special, |
| `action_shoot_hip_from_reload` | 298-380 | ammunition_usage = 1,; kind = "shoot_pellets",; weapon_handling_template = "shotgun_from_reload",; shotshell = ShotshellTemplates.default_shotgun_assault,; shotshell_special = ShotshellTemplates.shotgun_cleaving_special, |
| `action_shoot_zoomed` | 381-461 | ammunition_usage = 1,; kind = "shoot_pellets",; start_input = "zoom_shoot",; weapon_handling_template = "immediate_single_shot",; shotshell = ShotshellTemplates.shotgun_killshot,; shotshell_special = ShotshellTemplates.shotgun_cleaving_special, |
| `action_zoom` | 462-480 | kind = "aim",; start_input = "zoom", |
| `action_unzoom` | 481-494 | kind = "unaim",; start_input = "zoom_release", |
| `action_start_reload` | 495-570 | kind = "reload_shotgun",; start_input = "reload",; weapon_handling_template = "time_scale_1_1", |
| `action_reload_loop` | 571-647 | kind = "reload_shotgun",; weapon_handling_template = "time_scale_1_1", |
| `action_weapon_special` | 648-712 | kind = "ranged_load_special",; start_input = "special_action",; weapon_handling_template = "time_scale_1_1", |

**Specialist production callers:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeRangedUtility.lua:29-104` - _sd_shotgun_observe135, _sd_shotgun_injected135, _sd_shotgun_special_loader
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeRangedUtility.lua:126-199` - _sd_shotgun_special_candidate, _sd_request_shotgun_special
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua:1039-1212` - special_burn_tick, cleaving_value18, special_value137, smartdefense_enemy_hint
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:998-1050` - existing exact loader request commit/revalidation
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua:332-351` - existing shotgun special request path
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_03.lua:300-315` - existing request/transaction teardown
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartShotgunValue.lua:1-142` - evaluate / cached aim

**Future acceptance:** Full/partial clip, no reserve, exact loader start/refill/payment including interruption, loaded mode next shell, mode retirement only on native change; exact hip/ADS/from-reload shell. Existing cleaving_value18 estimates bounded group contact; keep current group gain calculation and native first-hit checks.

24 matrix positions, 32 historical observations in 15 groups. No runtime PASS.

### 53. `shotgun_p1_m2`

Original CSV data ordinal `124` (line/record `125`); original closure `IMPLEMENTED_AWAITING_VALIDATION`; final source disposition **CONFIRMED_PRODUCTION_CHANGE_REQUIRED**.

Ordinary: shotgun_p1_m2_assault / shotgun_p1_m2_killshot. Alternate: shotgun_slug_special (one pellet, heavy_stubber_bullet damage type). Native loading is ranged_load_special (1.5 s total) with refill at .62 scaled, cost 1 from reserve, refill_amount 1. At full clip native start transfers one ordinary round to reserve; actual refill sets special_active. finish can invoke _reload, so interrupted start and real refill must be distinguished. Native ActionShootPellets clears special at shell conclusion. Existing special_value137 compares native selected slug damage against ordinary shell. Preserve one-pellet precision, no fictional cone or group credit. Existing loader admits exact chain, compares same normal snapshot and verifies action start/refill, but has no early native reserve-cost check and leaves unresolved tx state without a scoped native terminal retirement; extend the existing transaction rather than rewriting the value path.

**Fire configuration:** "hip and ADS immediate single shell; from-reload native shotgun_from_reload startup .3, not separate burst"

**Native resource:** Nominal 1 ordinary round per shell; loader cost=1 from reserve and native refill/transfer distinct from later shot. Track clip and reserve before/after; not a new special pool.

**Special and continuation:** action_weapon_special = ranged_load_special; no charge-release or contact special. Only native loaded shell, one alternate shell and normal subsequent shots.

**Reload:** action_start_reload .95, action_reload_loop .5; refill timings .62/.1 and native interrupt chain. Do not equate reload loop count with shot count.

**Supported production to preserve:** Existing special_value137 compares native selected slug damage against ordinary shell. Preserve one-pellet precision, no fictional cone or group credit.

**Changes:** R01-NATIVE-RECEIPT, R04-SHELL-STATE, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, N02-ACCURACY. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p1_m2.lua:1-1122` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/shotshell_templates.lua:83-179` - global per-mark ordinary shotgun shells
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_shotshell_templates.lua:14-173` - ordinary/cleaving/slug/burninating shells
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_damage_profile_templates.lua:1-2008` - exact per-mark native damage profiles and overrides
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_ranged_load_special.lua:1-114` - ActionRangedLoadSpecial.start/fixed_update/finish/_reload
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua:402-408` - from-reload handling

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 183-214 | kind = "ranged_wield", |
| `action_shoot_hip` | 215-299 | ammunition_usage = 1,; kind = "shoot_pellets",; start_input = "shoot_pressed",; weapon_handling_template = "immediate_single_shot",; shotshell = ShotshellTemplates.shotgun_p1_m2_assault,; shotshell_special = ShotshellTemplates.shotgun_slug_special, |
| `action_shoot_hip_from_reload` | 300-384 | ammunition_usage = 1,; kind = "shoot_pellets",; weapon_handling_template = "shotgun_from_reload",; shotshell = ShotshellTemplates.shotgun_p1_m2_assault,; shotshell_special = ShotshellTemplates.shotgun_slug_special, |
| `action_shoot_zoomed` | 385-467 | ammunition_usage = 1,; kind = "shoot_pellets",; start_input = "zoom_shoot",; weapon_handling_template = "immediate_single_shot",; shotshell = ShotshellTemplates.shotgun_p1_m2_killshot,; shotshell_special = ShotshellTemplates.shotgun_slug_special, |
| `action_zoom` | 468-486 | kind = "aim",; start_input = "zoom", |
| `action_unzoom` | 487-500 | kind = "unaim",; start_input = "zoom_release", |
| `action_start_reload` | 501-576 | kind = "reload_shotgun",; start_input = "reload",; weapon_handling_template = "time_scale_1_1", |
| `action_reload_loop` | 577-653 | kind = "reload_shotgun",; weapon_handling_template = "time_scale_1_1", |
| `action_weapon_special` | 654-719 | kind = "ranged_load_special",; start_input = "special_action",; weapon_handling_template = "time_scale_1_1", |

**Specialist production callers:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeRangedUtility.lua:29-104` - _sd_shotgun_observe135, _sd_shotgun_injected135, _sd_shotgun_special_loader
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeRangedUtility.lua:126-199` - _sd_shotgun_special_candidate, _sd_request_shotgun_special
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua:1039-1212` - special_burn_tick, cleaving_value18, special_value137, smartdefense_enemy_hint
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:998-1050` - existing exact loader request commit/revalidation
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua:332-351` - existing shotgun special request path
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_03.lua:300-315` - existing request/transaction teardown
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartShotgunValue.lua:1-142` - evaluate / cached aim

**Future acceptance:** Full/partial clip, no reserve, exact loader start/refill/payment including interruption, loaded mode next shell, mode retirement only on native change; exact hip/ADS/from-reload shell. Existing special_value137 compares native selected slug damage against ordinary shell. Preserve one-pellet precision, no fictional cone or group credit.

24 matrix positions, 32 historical observations in 15 groups. No runtime PASS.

### 54. `shotgun_p1_m3`

Original CSV data ordinal `125` (line/record `126`); original closure `IMPLEMENTED_AWAITING_VALIDATION`; final source disposition **CONFIRMED_PRODUCTION_CHANGE_REQUIRED**.

Ordinary: shotgun_p1_m3_assault / shotgun_p1_m3_killshot. Alternate: shotgun_burninating_special / shotgun_burninating_special_killshot (18 pellets, pellet_incendiary). Native loading is ranged_load_special (1.5 s total) with refill at .62 scaled, cost 1 from reserve, refill_amount 1. At full clip native start transfers one ordinary round to reserve; actual refill sets special_active. finish can invoke _reload, so interrupted start and real refill must be distinguished. Native ActionShootPellets clears special at shell conclusion. Existing special_burn_tick estimates one conditional first burn tick and compares time-to-kill, not observed burn. Preserve exact hip/ADS alternate shell identities and conservative first-tick estimate. Existing loader admits exact chain, compares same normal snapshot and verifies action start/refill, but has no early native reserve-cost check and leaves unresolved tx state without a scoped native terminal retirement; extend the existing transaction rather than rewriting the value path.

**Fire configuration:** "hip and ADS immediate single shell; from-reload native shotgun_from_reload startup .3, not separate burst"

**Native resource:** Nominal 1 ordinary round per shell; loader cost=1 from reserve and native refill/transfer distinct from later shot. Track clip and reserve before/after; not a new special pool.

**Special and continuation:** action_weapon_special = ranged_load_special; no charge-release or contact special. Only native loaded shell, one alternate shell and normal subsequent shots.

**Reload:** action_start_reload .95, action_reload_loop .5; refill timings .62/.1 and native interrupt chain. Do not equate reload loop count with shot count.

**Supported production to preserve:** Existing special_burn_tick estimates one conditional first burn tick and compares time-to-kill, not observed burn. Preserve exact hip/ADS alternate shell identities and conservative first-tick estimate.

**Changes:** R01-NATIVE-RECEIPT, R04-SHELL-STATE, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, N02-ACCURACY. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p1_m3.lua:1-1124` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/shotshell_templates.lua:83-179` - global per-mark ordinary shotgun shells
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_shotshell_templates.lua:14-173` - ordinary/cleaving/slug/burninating shells
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_damage_profile_templates.lua:1-2008` - exact per-mark native damage profiles and overrides
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_ranged_load_special.lua:1-114` - ActionRangedLoadSpecial.start/fixed_update/finish/_reload
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua:402-408` - from-reload handling

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 183-214 | kind = "ranged_wield", |
| `action_shoot_hip` | 215-301 | ammunition_usage = 1,; kind = "shoot_pellets",; start_input = "shoot_pressed",; weapon_handling_template = "immediate_single_shot",; shotshell = ShotshellTemplates.shotgun_p1_m3_assault,; shotshell_special = ShotshellTemplates.shotgun_burninating_special, |
| `action_shoot_hip_from_reload` | 302-388 | ammunition_usage = 1,; kind = "shoot_pellets",; weapon_handling_template = "shotgun_from_reload",; shotshell = ShotshellTemplates.shotgun_p1_m3_assault,; shotshell_special = ShotshellTemplates.shotgun_burninating_special, |
| `action_shoot_zoomed` | 389-473 | ammunition_usage = 1,; kind = "shoot_pellets",; start_input = "zoom_shoot",; weapon_handling_template = "immediate_single_shot",; shotshell = ShotshellTemplates.shotgun_p1_m3_killshot,; shotshell_special = ShotshellTemplates.shotgun_burninating_special_killshot, |
| `action_zoom` | 474-492 | kind = "aim",; start_input = "zoom", |
| `action_unzoom` | 493-506 | kind = "unaim",; start_input = "zoom_release", |
| `action_start_reload` | 507-582 | kind = "reload_shotgun",; start_input = "reload",; weapon_handling_template = "time_scale_1_1", |
| `action_reload_loop` | 583-659 | kind = "reload_shotgun",; weapon_handling_template = "time_scale_1_1", |
| `action_weapon_special` | 660-725 | kind = "ranged_load_special",; start_input = "special_action",; weapon_handling_template = "time_scale_1_1", |

**Specialist production callers:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeRangedUtility.lua:29-104` - _sd_shotgun_observe135, _sd_shotgun_injected135, _sd_shotgun_special_loader
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeRangedUtility.lua:126-199` - _sd_shotgun_special_candidate, _sd_request_shotgun_special
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua:1039-1212` - special_burn_tick, cleaving_value18, special_value137, smartdefense_enemy_hint
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:998-1050` - existing exact loader request commit/revalidation
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua:332-351` - existing shotgun special request path
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_03.lua:300-315` - existing request/transaction teardown
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartShotgunValue.lua:1-142` - evaluate / cached aim

**Future acceptance:** Full/partial clip, no reserve, exact loader start/refill/payment including interruption, loaded mode next shell, mode retirement only on native change; exact hip/ADS/from-reload shell. Existing special_burn_tick estimates one conditional first burn tick and compares time-to-kill, not observed burn. Preserve exact hip/ADS alternate shell identities and conservative first-tick estimate.

24 matrix positions, 32 historical observations in 15 groups. No runtime PASS.

### 55. `shotgun_p2_m1`

Original CSV data ordinal `126` (line/record `127`); original closure `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`; final source disposition **CONFIRMED_PRODUCTION_CHANGE_REQUIRED**.

ADS action declares DOUBLE_SHOT_AMMO_USAGE, activate_special_on_required_ammo=true and allow_shots_with_less_than_required_ammo=true. With two nominal rounds ActionShoot.start activates the selected alternate shell; with one round it legally falls back to the single shell. hip always uses the single nominal-cost route. default_shotgun_shotshell_p2 = 16 pellets; special_shotgun_shotshell_p2 = 32 pellets. This is one action/emission with one native concluded attack, not a two-shot burst. Existing SmartFireCycle.effective_action takes only current special_active; prospective target/damage evaluation can select the single shell for an upcoming double action. Need an admission-aware prospective descriptor and actual post-start receipt, never pre-toggle native slot. Native cock/reload conditions and conditional held bash must remain.

**Fire configuration:** "ADS: one shell action, nominal cost 2 with native one-round fallback; hip: one shell, cost 1; immediate_single_shot."

**Native resource:** Separate nominal admission threshold (pre-spend native clip >=2) from actual buff-modified spend (can be 0,1,2 or other native actual amount); never infer attack count from resource debit.

**Special and continuation:** action_bash_start windup; native false-HOLD light vs heavy selected by ordered hierarchy and chain times. Actual action_bash / action_bash_heavy profiles and damage windows; no ranged_load_special.

**Reload:** Native double-barrel reload_state and _can_shoot_due_to_reload 254-259; cock state and ammo conditions control interruption.

**Supported production to preserve:** Existing mode-aware pellet/spread valuation remains, once the correct selected shell is supplied. Preserve native hard input and real cock state.

**Changes:** R01-NATIVE-RECEIPT, R04-SHELL-STATE, R01-CONTACT, C01-HOLD, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, N02-ACCURACY. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p2_m1.lua:1-1184` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_shotshell_templates.lua:174-225` - P2 single/double shell definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_shotshell_templates.lua:454-505` - P2 M3 single/double shell definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_damage_profile_templates.lua:1-2008` - native P2 attack profiles
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot.lua:186-192` - start conditional special activation

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 262-306 | kind = "ranged_wield", |
| `action_shoot_hip` | 307-398 | ammunition_usage = 1,; kind = "shoot_pellets",; start_input = "shoot_pressed",; weapon_handling_template = "immediate_single_shot",; shotshell = ShotshellTemplates.default_shotgun_shotshell_p2, |
| `action_shoot_zoomed` | 399-510 | kind = "shoot_pellets",; minimum_hold_time = 0.6,; start_input = "zoom_shoot",; ammunition_usage = DOUBLE_SHOT_AMMO_USAGE,; shotshell = ShotshellTemplates.default_shotgun_shotshell_p2,; shotshell_special = ShotshellTemplates.special_shotgun_shotshell_p2, |
| `action_zoom` | 511-541 | kind = "aim",; start_input = "zoom", |
| `action_unzoom` | 542-558 | kind = "unaim",; start_input = "zoom_release", |
| `action_reload` | 559-637 | kind = "reload_state",; start_input = "reload",; weapon_handling_template = "time_scale_1", |
| `action_bash_start` | 638-707 | kind = "windup",; start_input = "special_action_hold", |
| `action_bash` | 708-798 | kind = "sweep",; start_input = nil,; weapon_handling_template = "time_scale_1_2",; damage_profile = DamageProfileTemplates.shotgun_weapon_special_bash_light, |
| `action_bash_heavy` | 799-893 | kind = "sweep",; start_input = nil,; weapon_handling_template = "time_scale_1_3",; damage_profile = DamageProfileTemplates.autogun_weapon_special_bash_heavy, |

**Specialist production callers:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeRangedUtility.lua:29-104` - _sd_shotgun_observe135, _sd_shotgun_injected135, _sd_shotgun_special_loader
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeRangedUtility.lua:126-199` - _sd_shotgun_special_candidate, _sd_request_shotgun_special
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua:1039-1212` - special_burn_tick, cleaving_value18, special_value137, smartdefense_enemy_hint
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:998-1050` - existing exact loader request commit/revalidation
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua:332-351` - existing shotgun special request path
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_03.lua:300-315` - existing request/transaction teardown
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartShotgunValue.lua:1-142` - evaluate / cached aim
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:1779-2058` - _ranged_push_action_settings, _ranged_special_timing25, _ranged_push_geometry25
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3411-3490` - _ranged_push_worthwhile
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3576-3630` - _request_ranged_push
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:40-110` - ranged_push_owned25 / _cancel_ranged_push25
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:439-486` - parse_input140: hard physical override and early return
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1086-1215` - native ranged special writer, manual handoff and release

**Future acceptance:** Both 2/1/0-round states, normal/alternate exact selected shell, raw input branch, actual cost modifiers, one concluded attack per selected shell, cock/reload, light/heavy native release and cancel without unintended sweep.

24 matrix positions, 28 historical observations in 13 groups. No runtime PASS.

### 56. `shotgun_p2_m3`

Original CSV data ordinal `127` (line/record `128`); original closure `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`; final source disposition **CONFIRMED_PRODUCTION_CHANGE_REQUIRED**.

hip action declares DOUBLE_SHOT_AMMO_USAGE, activate_special_on_required_ammo=true and allow_shots_with_less_than_required_ammo=true. With two nominal rounds ActionShoot.start activates the selected alternate shell; with one round it legally falls back to the single shell. ADS always uses the single nominal-cost route. default_shotgun_shotshell_single_p2_m3 = 16 pellets; default_shotgun_shotshell_double_p2_m3 = 32 pellets. This is one action/emission with one native concluded attack, not a two-shot burst. Existing SmartFireCycle.effective_action takes only current special_active; prospective target/damage evaluation can select the single shell for an upcoming double action. Need an admission-aware prospective descriptor and actual post-start receipt, never pre-toggle native slot. Native cock/reload conditions and conditional held bash must remain.

**Fire configuration:** "hip: one shell action, nominal cost 2 with native one-round fallback; ADS: one shell, cost 1; immediate_single_shot."

**Native resource:** Separate nominal admission threshold (pre-spend native clip >=2) from actual buff-modified spend (can be 0,1,2 or other native actual amount); never infer attack count from resource debit.

**Special and continuation:** action_bash_start windup; native false-HOLD light vs heavy selected by ordered hierarchy and chain times. Actual action_bash / action_bash_heavy profiles and damage windows; no ranged_load_special.

**Reload:** Native double-barrel reload_state and _can_shoot_due_to_reload 254-259; cock state and ammo conditions control interruption.

**Supported production to preserve:** Existing mode-aware pellet/spread valuation remains, once the correct selected shell is supplied. Preserve native hard input and real cock state.

**Changes:** R01-NATIVE-RECEIPT, R04-SHELL-STATE, R01-CONTACT, C01-HOLD, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, N02-ACCURACY. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p2_m3.lua:1-1177` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_shotshell_templates.lua:174-225` - P2 single/double shell definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_shotshell_templates.lua:454-505` - P2 M3 single/double shell definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_damage_profile_templates.lua:1-2008` - native P2 attack profiles
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot.lua:186-192` - start conditional special activation

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 262-306 | kind = "ranged_wield", |
| `action_shoot_hip` | 307-415 | kind = "shoot_pellets",; start_input = "shoot_pressed",; ammunition_usage = DOUBLE_SHOT_AMMO_USAGE,; shotshell = ShotshellTemplates.default_shotgun_shotshell_single_p2_m3,; shotshell_special = ShotshellTemplates.default_shotgun_shotshell_double_p2_m3, |
| `action_shoot_zoomed` | 416-506 | ammunition_usage = 1,; kind = "shoot_pellets",; minimum_hold_time = 0.6,; start_input = "zoom_shoot",; weapon_handling_template = "immediate_single_shot",; shotshell = ShotshellTemplates.default_shotgun_shotshell_single_p2_m3, |
| `action_zoom` | 507-534 | kind = "aim",; start_input = "zoom", |
| `action_unzoom` | 535-551 | kind = "unaim",; start_input = "zoom_release", |
| `action_reload` | 552-630 | kind = "reload_state",; start_input = "reload",; weapon_handling_template = "time_scale_1", |
| `action_bash_start` | 631-700 | kind = "windup",; start_input = "special_action_hold", |
| `action_bash` | 701-791 | kind = "sweep",; start_input = nil,; weapon_handling_template = "time_scale_1_2",; damage_profile = DamageProfileTemplates.shotgun_weapon_special_bash_light, |
| `action_bash_heavy` | 792-886 | kind = "sweep",; start_input = nil,; weapon_handling_template = "time_scale_1_3",; damage_profile = DamageProfileTemplates.autogun_weapon_special_bash_heavy, |

**Specialist production callers:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeRangedUtility.lua:29-104` - _sd_shotgun_observe135, _sd_shotgun_injected135, _sd_shotgun_special_loader
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeRangedUtility.lua:126-199` - _sd_shotgun_special_candidate, _sd_request_shotgun_special
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua:1039-1212` - special_burn_tick, cleaving_value18, special_value137, smartdefense_enemy_hint
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:998-1050` - existing exact loader request commit/revalidation
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua:332-351` - existing shotgun special request path
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_03.lua:300-315` - existing request/transaction teardown
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartShotgunValue.lua:1-142` - evaluate / cached aim
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:1779-2058` - _ranged_push_action_settings, _ranged_special_timing25, _ranged_push_geometry25
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3411-3490` - _ranged_push_worthwhile
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3576-3630` - _request_ranged_push
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:40-110` - ranged_push_owned25 / _cancel_ranged_push25
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:439-486` - parse_input140: hard physical override and early return
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1086-1215` - native ranged special writer, manual handoff and release

**Future acceptance:** Both 2/1/0-round states, normal/alternate exact selected shell, raw input branch, actual cost modifiers, one concluded attack per selected shell, cock/reload, light/heavy native release and cancel without unintended sweep.

24 matrix positions, 28 historical observations in 13 groups. No runtime PASS.

### 57. `shotgun_p3_m1`

Original CSV data ordinal `128` (line/record `129`); original closure `IMPLEMENTED_AWAITING_VALIDATION`; final source disposition **CONFIRMED_PRODUCTION_CHANGE_REQUIRED**.

Actual hip/from-reload/ADS use shotgun_p3_m1_hip and shotgun_p3_m1_ads with no shotshell_special selected. The separately declared P3 shock shells are not reached by this mark. action_weapon_special is toggle_special activation_time=0, total .2, flashlight_template=FlashlightTemplates.autogun_p1. Native shot start/finish callbacks (274-299, 375-391, 471-502) enforce last_shoot_action_t + .8 for ordinary root; preserve native timestamp, no artificial per-mark cooldown.

**Fire configuration:** "Single immediate shell, hip/from-reload/ADS native action, .8 native admission clock"

**Native resource:** One nominal ammo per shell; native reload refill.

**Special and continuation:** Flashlight toggle is utility, no automatic offensive Extra and no invented shock shell.

**Reload:** Native per-round reload_start/loop; from-reload condition and self-chain legal windows.

**Supported production to preserve:** Reviewed no change for flashlight, special ammo, native per-mark clock and native input arbitration; shared shot evidence correction only.

**Changes:** R01-NATIVE-RECEIPT, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, N02-ACCURACY. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p3_m1.lua:1-1146` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/shotshell_templates.lua:180-226` - actual P3 ordinary hip/ADS shell definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_shotshell_templates.lua:226-282` - unselected P3 special declarations are not reachable proof
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special.lua:1-64` - native toggle action
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_damage_profile_templates.lua:1-2008` - P3 native profile

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 184-216 | kind = "ranged_wield",; weapon_handling_template = "time_scale_0_5", |
| `action_shoot_hip` | 217-323 | ammunition_usage = 1,; kind = "shoot_pellets",; start_input = "shoot_pressed",; weapon_handling_template = "immediate_single_shot",; shotshell = ShotshellTemplates.shotgun_p3_m1_hip, |
| `action_shoot_hip_from_reload` | 324-415 | ammunition_usage = 1,; kind = "shoot_pellets",; weapon_handling_template = "immediate_single_shot",; shotshell = ShotshellTemplates.shotgun_p3_m1_hip, |
| `action_shoot_zoomed` | 416-522 | ammunition_usage = 1,; kind = "shoot_pellets",; start_input = "zoom_shoot",; weapon_handling_template = "immediate_single_shot",; shotshell = ShotshellTemplates.shotgun_p3_m1_ads, |
| `action_zoom` | 523-541 | kind = "aim",; start_input = "zoom", |
| `action_zoom_from_shoot` | 542-561 | kind = "aim",; start_input = "nil", |
| `action_unzoom` | 562-583 | kind = "unaim",; start_input = "zoom_release", |
| `action_unzoom_from_shoot` | 584-606 | kind = "unaim",; start_input = "nil", |
| `action_start_reload` | 607-681 | kind = "reload_shotgun",; start_input = "reload", |
| `action_weapon_special` | 682-700 | kind = "toggle_special",; start_input = "special_action", |
| `action_reload_loop` | 701-769 | kind = "reload_shotgun",; weapon_handling_template = "time_scale_1", |

**Future acceptance:** Native single-shell hip/ADS, exact cooldown and reload condition, flashlight toggle without damage/ammo special mode, physical override, correct receipt.

24 matrix positions, 30 historical observations in 14 groups. No runtime PASS.

### 58. `shotgun_p4_m1`

Original CSV data ordinal `129` (line/record `130`); original closure `IMPLEMENTED_AWAITING_VALIDATION`; final source disposition **CONFIRMED_PRODUCTION_CHANGE_REQUIRED**.

Ordinary hip/ADS shotgun_p4_m1_hip/ads; alternate shotgun_p4_m1_hip_special/ads_special. shotgun_special_stun: electrocuted, 3s, native random interval .3-.8, server interval attack guarded for staggered bomber; M1 alternate both 13 pellets, 5/frame, separate hip/ADS native min-hit thresholds, hip max_stack_per_attack 5, ADS 32; actual buff max_stacks 1. Do not infer fixed first-tick time. Native ranged_load_special total1.5, refill at .79, no reserve cost field. WeaponSpecialFakeSeparateAmmoPool starts at six charges on actual equip; on_special_activation debits one, not shot dispatch. Native handler rejects zero. Keep active on sprint/stun/unwield/vault, until shot complete. Existing _sd_shotgun_special_loader checks flag and route but not num_special_charges; generic value137 only direct, cleave and first burn, no exact stun/rending comparison or pool debit receipt. Extend its existing path with finite pool admission, typed effect and persistent loaded native state. Native shot clock is a conditional callback, not a universal shotgun interval.

**Fire configuration:** "Single native shell hip/from-reload/ADS, actual per-mark special shell only if active"

**Native resource:** One nominal ordinary ammo per emitted shell plus separate special pool debit at real activation, not at every emission. Refill and possible full-clip transfer, pickup refill of separate charges, and resource exhaustion distinct.

**Special and continuation:** action_weapon_special native loader; preserve active state across transient action/target and allowed wield transitions, re-read slot on re-equip. No free unlimited special reload.

**Reload:** Native per-shell reload_start/loop, loader separate, .79 scaled refill; avoid treating native action end before refill as success.

**Supported production to preserve:** Keep actual alternate-shell selection and native load transaction; extend effect valuation and finite admission only.

**Changes:** R01-NATIVE-RECEIPT, R04-SHELL-STATE, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, N02-ACCURACY. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p4_m1.lua:1-1236` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/shotshell_templates.lua:227-325` - actual P4 normal shells
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_shotshell_templates.lua:283-401` - distinct P4 alternate shells
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua:892-956` - shotgun_special_stun and shotgun_special_rending_debuff
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_fake_separate_ammo_pool.lua:1-72` - native six-charge class and activation debit
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_ranged_load_special.lua:1-114` - loader actual refill/finish
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_action_handler_data.lua:338-374` - native loader admission
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_damage_profile_templates.lua:1-2008` - native P4 profiles

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 185-217 | kind = "ranged_wield",; weapon_handling_template = "time_scale_0_5", |
| `action_shoot_hip` | 218-328 | ammunition_usage = 1,; kind = "shoot_pellets",; start_input = "shoot_pressed",; weapon_handling_template = "immediate_single_shot",; shotshell = ShotshellTemplates.shotgun_p4_m1_hip,; shotshell_special = ShotshellTemplates.shotgun_p4_m1_hip_special, |
| `action_shoot_hip_from_reload` | 329-424 | ammunition_usage = 1,; kind = "shoot_pellets",; weapon_handling_template = "immediate_single_shot",; shotshell = ShotshellTemplates.shotgun_p4_m1_hip,; shotshell_special = ShotshellTemplates.shotgun_p4_m1_hip_special, |
| `action_shoot_zoomed` | 425-537 | ammunition_usage = 1,; kind = "shoot_pellets",; start_input = "zoom_shoot",; weapon_handling_template = "immediate_single_shot",; shotshell = ShotshellTemplates.shotgun_p4_m1_ads,; shotshell_special = ShotshellTemplates.shotgun_p4_m1_ads_special, |
| `action_zoom` | 538-559 | kind = "aim",; start_input = "zoom", |
| `action_zoom_from_shoot` | 560-579 | kind = "aim",; start_input = "nil", |
| `action_unzoom` | 580-601 | kind = "unaim",; start_input = "zoom_release", |
| `action_unzoom_from_shoot` | 602-624 | kind = "unaim",; start_input = "nil", |
| `action_start_reload` | 625-699 | kind = "reload_shotgun",; start_input = "reload", |
| `action_weapon_special` | 700-763 | kind = "ranged_load_special",; start_input = "special_action",; weapon_handling_template = "time_scale_1", |
| `action_reload_loop` | 764-840 | kind = "reload_shotgun",; weapon_handling_template = "time_scale_1", |

**Specialist production callers:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeRangedUtility.lua:29-104` - _sd_shotgun_observe135, _sd_shotgun_injected135, _sd_shotgun_special_loader
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeRangedUtility.lua:126-199` - _sd_shotgun_special_candidate, _sd_request_shotgun_special
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua:1039-1212` - special_burn_tick, cleaving_value18, special_value137, smartdefense_enemy_hint
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:998-1050` - existing exact loader request commit/revalidation
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua:332-351` - existing shotgun special request path
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_03.lua:300-315` - existing request/transaction teardown
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartShotgunValue.lua:1-142` - evaluate / cached aim

**Future acceptance:** Six/one/zero charges, pickup refill, full-clip transfer, interrupted load before/after refill, retained mode across allowed lifecycle, exact shell and actual effect observation, M1 stun vs M2 rending separate, no generic PASS.

24 matrix positions, 28 historical observations in 13 groups. No runtime PASS.

### 59. `shotgun_p4_m2`

Original CSV data ordinal `130` (line/record `131`); original closure `IMPLEMENTED_AWAITING_VALIDATION`; final source disposition **CONFIRMED_PRODUCTION_CHANGE_REQUIRED**.

Ordinary hip/ADS shotgun_p4_m2_hip/ads; alternate shotgun_p4_m2_hip_special/ads_special. shotgun_special_rending_debuff: 8s, max1, rending_multiplier .25, not stun; M2 alternate hip 24 pellets/12 per frame, ADS 18/6, max_stack_per_attack 1, stacks_per_pellet .5. Credit future compatible damage only with observed effect or conservative candidate forecast, not invented direct damage. Native ranged_load_special total1.5, refill at .79, no reserve cost field. WeaponSpecialFakeSeparateAmmoPool starts at six charges on actual equip; on_special_activation debits one, not shot dispatch. Native handler rejects zero. Keep active on sprint/stun/unwield/vault, until shot complete. Existing _sd_shotgun_special_loader checks flag and route but not num_special_charges; generic value137 only direct, cleave and first burn, no exact stun/rending comparison or pool debit receipt. Extend its existing path with finite pool admission, typed effect and persistent loaded native state. Native shot clock is a conditional callback, not a universal shotgun interval.

**Fire configuration:** "Single native shell hip/from-reload/ADS, actual per-mark special shell only if active"

**Native resource:** One nominal ordinary ammo per emitted shell plus separate special pool debit at real activation, not at every emission. Refill and possible full-clip transfer, pickup refill of separate charges, and resource exhaustion distinct.

**Special and continuation:** action_weapon_special native loader; preserve active state across transient action/target and allowed wield transitions, re-read slot on re-equip. No free unlimited special reload.

**Reload:** Native per-shell reload_start/loop, loader separate, .79 scaled refill; avoid treating native action end before refill as success.

**Supported production to preserve:** Keep actual alternate-shell selection and native load transaction; extend effect valuation and finite admission only.

**Changes:** R01-NATIVE-RECEIPT, R04-SHELL-STATE, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, N02-ACCURACY. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p4_m2.lua:1-1224` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/shotshell_templates.lua:227-325` - actual P4 normal shells
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_shotshell_templates.lua:283-401` - distinct P4 alternate shells
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua:892-956` - shotgun_special_stun and shotgun_special_rending_debuff
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_fake_separate_ammo_pool.lua:1-72` - native six-charge class and activation debit
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_ranged_load_special.lua:1-114` - loader actual refill/finish
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_action_handler_data.lua:338-374` - native loader admission
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_damage_profile_templates.lua:1-2008` - native P4 profiles

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 185-217 | kind = "ranged_wield",; weapon_handling_template = "time_scale_0_5", |
| `action_shoot_hip` | 218-326 | ammunition_usage = 1,; kind = "shoot_pellets",; start_input = "shoot_pressed",; weapon_handling_template = "immediate_single_shot",; shotshell = ShotshellTemplates.shotgun_p4_m2_hip,; shotshell_special = ShotshellTemplates.shotgun_p4_m2_hip_special, |
| `action_shoot_hip_from_reload` | 327-420 | ammunition_usage = 1,; kind = "shoot_pellets",; weapon_handling_template = "immediate_single_shot",; shotshell = ShotshellTemplates.shotgun_p4_m2_hip,; shotshell_special = ShotshellTemplates.shotgun_p4_m2_hip_special, |
| `action_shoot_zoomed` | 421-533 | ammunition_usage = 1,; kind = "shoot_pellets",; start_input = "zoom_shoot",; weapon_handling_template = "immediate_single_shot",; shotshell = ShotshellTemplates.shotgun_p4_m2_ads,; shotshell_special = ShotshellTemplates.shotgun_p4_m2_ads_special, |
| `action_zoom` | 534-555 | kind = "aim",; start_input = "zoom", |
| `action_zoom_from_shoot` | 556-575 | kind = "aim",; start_input = "nil", |
| `action_unzoom` | 576-597 | kind = "unaim",; start_input = "zoom_release", |
| `action_unzoom_from_shoot` | 598-620 | kind = "unaim",; start_input = "nil", |
| `action_start_reload` | 621-695 | kind = "reload_shotgun",; start_input = "reload", |
| `action_weapon_special` | 696-759 | kind = "ranged_load_special",; start_input = "special_action",; weapon_handling_template = "time_scale_1", |
| `action_reload_loop` | 760-828 | kind = "reload_shotgun",; weapon_handling_template = "time_scale_1", |

**Specialist production callers:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeRangedUtility.lua:29-104` - _sd_shotgun_observe135, _sd_shotgun_injected135, _sd_shotgun_special_loader
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeRangedUtility.lua:126-199` - _sd_shotgun_special_candidate, _sd_request_shotgun_special
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua:1039-1212` - special_burn_tick, cleaving_value18, special_value137, smartdefense_enemy_hint
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:998-1050` - existing exact loader request commit/revalidation
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua:332-351` - existing shotgun special request path
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_03.lua:300-315` - existing request/transaction teardown
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartShotgunValue.lua:1-142` - evaluate / cached aim

**Future acceptance:** Six/one/zero charges, pickup refill, full-clip transfer, interrupted load before/after refill, retained mode across allowed lifecycle, exact shell and actual effect observation, M1 stun vs M2 rending separate, no generic PASS.

24 matrix positions, 32 historical observations in 15 groups. No runtime PASS.

### 60. `shotpistol_shield_p1_m1`

Original CSV data ordinal `131` (line/record `132`); original closure `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`; final source disposition **CONFIRMED_PRODUCTION_CHANGE_REQUIRED**.

Hip action_shoot_hip and shield action_shoot_blocking both reference actual global shotpistol_shield (16 pellets, 6/frame, range80), NOT the unused 11-pellet default_shotpistol_shield_hip/ads declarations. Native block is block_aiming, includes melee+ranged block types; .3 minimum hold, blocking fire allowed at .5 chain with positive clip and .55 last-shot gate; hip .3 last-shot and post-block condition. Block special ordered direct empty push then normal light push. Windup action_bash_start is uninterruptible for native action duration 2, false HOLD selects light chain0 or heavy .525; legal wield, shoot .275, block .15. Heavy requires not alternate_fire; empty push requires <=0 ammo. Existing C01 hard override clears owned request before observed terminal; manual LMB/RMB also disables exact cancel hold though they need not take physical Extra ownership. Preserve exact raw hold on same native generation until real interruption or genuine physical Extra ownership, never blindly synthesize false HOLD.

**Fire configuration:** "Single shell hip and actual blocking fire (not ordinary firearm ADS); stubrevolver_single_shot, .75 action"

**Native resource:** One nominal round per shell; block empty direct push does not spend ammo. Reload separate state; native block stamina and guard ownership remain native.

**Special and continuation:** action_bash_light / action_bash_light_from_block_no_ammo are kind push; heavy is sweep with shotpistol_weapon_special_heavy, window .1417-.3167, duration1.1. Only actual admitted heavy compared as offensive; no automatic extra light release to simulate attack.

**Reload:** action_reload 916-970, 2.5 base. Native block_from_shoot/block_from_bash and unaim ownership.

**Supported production to preserve:** Existing native guard, block fire, push and native Defense arbitration must remain; no competing shield owner.

**Changes:** R01-NATIVE-RECEIPT, C01-HOLD, R01-CONTACT, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotpistol_shield/shotpistol_shield_p1_m1.lua:1-1608` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/shotshell_templates.lua:326-350` - selected global shotpistol_shield shell
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_shotshell_templates.lua:402-453` - unselected hip/ads shell templates
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua:793-805` - stubrevolver_single_shot

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 326-357 | kind = "ranged_wield", |
| `action_shoot_hip` | 358-463 | ammunition_usage = 1,; kind = "shoot_pellets",; start_input = "shoot_pressed",; weapon_handling_template = "stubrevolver_single_shot",; shotshell = ShotshellTemplates.shotpistol_shield, |
| `action_shoot_blocking` | 464-561 | ammunition_usage = 1,; kind = "shoot_pellets",; start_input = "block_shoot_pressed",; weapon_handling_template = "stubrevolver_single_shot",; shotshell = ShotshellTemplates.shotpistol_shield, |
| `action_block` | 562-659 | kind = "block_aiming",; minimum_hold_time = 0.3,; start_input = "block_hold",; weapon_handling_template = "time_scale_1_4", |
| `action_block_from_shoot` | 660-756 | kind = "block_aiming", |
| `action_block_from_bash` | 757-852 | kind = "block_aiming", |
| `action_unaim` | 853-915 | kind = "block_unaim",; start_input = "block_release", |
| `action_reload` | 916-970 | kind = "reload_state",; start_input = "reload_pressed",; weapon_handling_template = "time_scale_1_2", |
| `action_bash_start` | 971-1031 | kind = "windup",; start_input = "special_action_hold", |
| `action_bash_light` | 1032-1125 | kind = "push",; start_input = nil,; weapon_handling_template = "time_scale_1", |
| `action_bash_light_from_block_no_ammo` | 1126-1211 | kind = "push",; start_input = nil,; weapon_handling_template = "time_scale_1", |
| `action_bash_heavy` | 1212-1308 | kind = "sweep",; start_input = nil,; weapon_handling_template = "time_scale_1_3",; damage_profile = DamageProfileTemplates.shotpistol_weapon_special_heavy, |
| `action_movement_curve` | 1363-1385 |  |

**Specialist production callers:**
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:1779-2058` - _ranged_push_action_settings, _ranged_special_timing25, _ranged_push_geometry25
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3411-3490` - _ranged_push_worthwhile
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3576-3630` - _request_ranged_push
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:40-110` - ranged_push_owned25 / _cancel_ranged_push25
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:439-486` - parse_input140: hard physical override and early return
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1086-1215` - native ranged special writer, manual handoff and release
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua:33-109` - guard reservation / exact hold

**Future acceptance:** All three block states, hip/blocked shot exact mode, empty vs loaded direct push, held windup light and heavy, rejected hard input and legitimate native shoot/block/wield interruption, physical Extra, disable/context retirement, no accidental offensive release; manual RMB and emergency defense.

24 matrix positions, 22 historical observations in 10 groups. No runtime PASS.

### 61. `stubrevolver_p1_m1`

Original CSV data ordinal `132` (line/record `133`); original closure `IMPLEMENTED_AWAITING_VALIDATION`; final source disposition **CONFIRMED_PRODUCTION_CHANGE_REQUIRED**.

stub_revolver_p1_m1 both, dynamic sphere .1, default_stub_pistol_bfg. Native handling stubrevolver_single_shot: fire_time=0, auto_fire_time=nil, native crit modifier .05-.25. It remains a single even with nil max_shots. M1 whip branches are actual sweep with weapon_special_push profile is_push=true, attack=30/impact=15, armor-dependent (super armor zero direct). Not proof of a high-value offensive branch; existing defensive contact remains, only exact admitted native sweep can compete with ordinary one-shot where source-backed comparison demonstrates value. Extend geometry for dynamic sphere/static ray and receipt; do not add special ammunition.

**Fire configuration:** "hip and ADS single hitscan, .56 base; stub_revolver_p1_m1 both, dynamic sphere .1, default_stub_pistol_bfg"

**Native resource:** One nominal round per native dispatch, actual critical/talent spend observed; do not infer shot from refill or weapon animation.

**Special and continuation:** Native whip and whip-right distinct action windows, real is_push damage/control, no ammo toggle.

**Reload:** action_start_reload and action_reload_loop, 1.45/.52 per native stage; per-round reload_shotgun, not full cylinder on start

**Supported production to preserve:** Preserve native single-fire and actual native reload type; do not substitute M1 cylinder logic for M2 or vice versa.

**Changes:** R01-NATIVE-RECEIPT, R01-HITSCAN-GEOMETRY, R01-CONTACT, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, N02-ACCURACY. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/stub_pistols/stubrevolver_p1_m1.lua:1-1053` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/stub_pistols/settings_templates/stub_pistol_hitscan_templates.lua:10-72` - native M1/M2 scan definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/stub_pistols/settings_templates/stub_pistol_damage_profile_templates.lua:1-388` - native individual stub pistol damage profiles
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/settings_templates/bolter_damage_profile_templates.lua:544-578` - weapon_special_push profile
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua:793-805` - stubrevolver_single_shot

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 156-187 | kind = "ranged_wield", |
| `action_shoot_hip` | 188-257 | ammunition_usage = 1,; kind = "shoot_hit_scan",; start_input = "shoot_pressed",; weapon_handling_template = "stubrevolver_single_shot",; hit_scan_template = HitScanTemplates.stub_revolver_p1_m1, |
| `action_shoot_zoomed` | 258-324 | ammunition_usage = 1,; kind = "shoot_hit_scan",; start_input = "zoom_shoot",; weapon_handling_template = "stubrevolver_single_shot",; hit_scan_template = HitScanTemplates.stub_revolver_p1_m1, |
| `action_zoom` | 325-366 | kind = "aim",; start_input = "zoom", |
| `action_unzoom` | 367-387 | kind = "unaim",; start_input = "zoom_release", |
| `action_start_reload` | 388-466 | kind = "reload_shotgun",; start_input = "reload",; weapon_handling_template = "time_scale_1_1", |
| `action_reload_loop` | 467-552 | kind = "reload_shotgun",; weapon_handling_template = "time_scale_1", |
| `action_pistol_whip` | 553-646 | kind = "sweep",; start_input = "special_action_pistol_whip",; damage_profile = DamageProfileTemplates.weapon_special_push, |
| `action_pistol_whip_followup` | 647-748 | kind = "sweep",; start_input = nil,; damage_profile = DamageProfileTemplates.weapon_special_push, |
| `action_movement_curve` | 804-826 |  |

**Specialist production callers:**
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:1779-2058` - _ranged_push_action_settings, _ranged_special_timing25, _ranged_push_geometry25
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3411-3490` - _ranged_push_worthwhile
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3576-3630` - _request_ranged_push
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:40-110` - ranged_push_owned25 / _cancel_ranged_push25
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:439-486` - parse_input140: hard physical override and early return
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1086-1215` - native ranged special writer, manual handoff and release

**Future acceptance:** Both native geometry branches and one exact attack, actual critical zero-cost if applicable, reload transaction correct for this mark, manual input, contact admission and no false activation.

24 matrix positions, 28 historical observations in 13 groups. No runtime PASS.

### 62. `stubrevolver_p1_m2`

Original CSV data ordinal `133` (line/record `134`); original closure `IMPLEMENTED_AWAITING_VALIDATION`; final source disposition **CONFIRMED_PRODUCTION_CHANGE_REQUIRED**.

stub_revolver_p1_m2_hip (sphere .1) vs stub_revolver_p1_m2 ADS (sphere .05), both use stub_pistol_p1_m2. Native handling stubrevolver_single_shot: fire_time=0, auto_fire_time=nil, native crit modifier .05-.25. It remains a single even with nil max_shots. M2 whip branches are actual sweep with weapon_special_push profile is_push=true, attack=30/impact=15, armor-dependent (super armor zero direct). Not proof of a high-value offensive branch; existing defensive contact remains, only exact admitted native sweep can compete with ordinary one-shot where source-backed comparison demonstrates value. Extend geometry for dynamic sphere/static ray and receipt; do not add special ammunition.

**Fire configuration:** "hip and ADS single hitscan, .56 base; stub_revolver_p1_m2_hip (sphere .1) vs stub_revolver_p1_m2 ADS (sphere .05), both use stub_pistol_p1_m2"

**Native resource:** One nominal round per native dispatch, actual critical/talent spend observed; do not infer shot from refill or weapon animation.

**Special and continuation:** Native whip and whip-right distinct action windows, real is_push damage/control, no ammo toggle.

**Reload:** action_start_reload reload_state 3 s; native cylinder reload, not M1 shell loop

**Supported production to preserve:** Preserve native single-fire and actual native reload type; do not substitute M1 cylinder logic for M2 or vice versa.

**Changes:** R01-NATIVE-RECEIPT, R01-HITSCAN-GEOMETRY, R01-CONTACT, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, N02-ACCURACY. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/stub_pistols/stubrevolver_p1_m2.lua:1-956` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/stub_pistols/settings_templates/stub_pistol_hitscan_templates.lua:10-72` - native M1/M2 scan definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/stub_pistols/settings_templates/stub_pistol_damage_profile_templates.lua:1-388` - native individual stub pistol damage profiles
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/settings_templates/bolter_damage_profile_templates.lua:544-578` - weapon_special_push profile
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua:793-805` - stubrevolver_single_shot

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 155-186 | kind = "ranged_wield", |
| `action_shoot_hip` | 187-257 | ammunition_usage = 1,; kind = "shoot_hit_scan",; start_input = "shoot_pressed",; weapon_handling_template = "stubrevolver_single_shot",; hit_scan_template = HitScanTemplates.stub_revolver_p1_m2_hip, |
| `action_shoot_zoomed` | 258-329 | ammunition_usage = 1,; kind = "shoot_hit_scan",; start_input = "zoom_shoot",; weapon_handling_template = "stubrevolver_single_shot",; hit_scan_template = HitScanTemplates.stub_revolver_p1_m2, |
| `action_zoom` | 330-374 | kind = "aim",; start_input = "zoom", |
| `action_unzoom` | 375-395 | kind = "unaim",; start_input = "zoom_release", |
| `action_start_reload` | 396-463 | kind = "reload_state",; start_input = "reload",; weapon_handling_template = "time_scale_1_2", |
| `action_pistol_whip` | 464-557 | kind = "sweep",; start_input = "special_action_pistol_whip",; damage_profile = DamageProfileTemplates.weapon_special_push, |
| `action_pistol_whip_followup` | 558-659 | kind = "sweep",; start_input = nil,; damage_profile = DamageProfileTemplates.weapon_special_push, |
| `action_movement_curve` | 715-737 |  |

**Specialist production callers:**
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:1779-2058` - _ranged_push_action_settings, _ranged_special_timing25, _ranged_push_geometry25
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3411-3490` - _ranged_push_worthwhile
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3576-3630` - _request_ranged_push
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:40-110` - ranged_push_owned25 / _cancel_ranged_push25
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:439-486` - parse_input140: hard physical override and early return
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1086-1215` - native ranged special writer, manual handoff and release

**Future acceptance:** Both native geometry branches and one exact attack, actual critical zero-cost if applicable, reload transaction correct for this mark, manual input, contact admission and no false activation.

24 matrix positions, 28 historical observations in 13 groups. No runtime PASS.

### 63. `needlepistol_p1_m1`

Original CSV data ordinal `134` (line/record `135`); original closure `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`; final source disposition **CONFIRMED_PRODUCTION_CHANGE_REQUIRED**.

Actual default_needlepistol_dart vs needlepistol_dart_aoe in both hip/ADS. Despite handling name needlepistol_burst, max_shots=1. The selected special scan uses same direct damage profile plus hitmass_consumed_explosion kill/stop and depth .001 penetration.stop_explosion_template, not the unused alternate/flame/stun scan declarations. needlepistol_p1_toxins: 6 normal/2 special, +2 critical/+2 weakspot, neurotoxin_interval_buff3 in both; special adds toxin_death_explosion (primer_explosion on native death). Native on_hit validates ranged hit, non-shield, exact attacking item, wielded slot and living target; applies buff on server. Death proc checks matching target, died result, server and done latch. Mode toggle is persistent and only manual_toggle clears it. SmartFireCycle.effective_action already selects native alternate when active, but shell-specific special_value137 cannot compare chemical route, and native_dot_snapshot146 only knows warp_fire/phosphor_burn. Extend existing R01-CHEM rather than inventing a new controller or guaranteed DoT damage. 

**Fire configuration:** "hip/ADS single hitscan, .5/.3 actions, normal and AOE exact scan; same selected configuration identity rules"

**Native resource:** One nominal ammo per dispatch, native modifier and actual debit; toggle does not use a special shell pool.

**Special and continuation:** action_cycle_chem toggle_special, activation_time 0, .8 action; native legal chain, observed special_active and exact transition owner, no forced reset on target change. Native effect depends on confirmed hit and buff state.

**Reload:** Native reload_state 3s; preserve mark action timing and actual reserve/clip mutation.

**Supported production to preserve:** Existing selected-mode, physical input and ordinary native single-shot handling retained; no new hook or input writer.

**Changes:** R01-NATIVE-RECEIPT, R01-CHEM, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/needlepistols/needlepistol_p1_m1.lua:1-872` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/needlepistols/settings_templates/needlepistol_hitscan_templates.lua:11-59` - actual and unselected native scan definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/needlepistols/settings_templates/needlepistol_damage_profile_templates.lua:1-250` - native dart, toxin and effect profiles
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua:1333-1435` - native proc_buff and cloned mark-specific toxin definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua:1462-1523` - buff2 and buff3 interval contracts
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua:1598-1637` - server death explosion and gas clone
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special.lua:1-64` - native toggle action
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_activate_toggle.lua:1-117` - native persistent special class
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua:1018-1024` - needlepistol_burst (max1)

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 181-227 | kind = "ranged_wield", |
| `action_shoot_hip` | 228-312 | ammunition_usage = 1,; kind = "shoot_hit_scan",; start_input = "shoot_pressed",; weapon_handling_template = "needlepistol_burst",; hit_scan_template = HitScanTemplates.default_needlepistol_dart,; hit_scan_template = HitScanTemplates.needlepistol_dart_aoe, |
| `action_shoot_zoomed` | 313-393 | ammunition_usage = 1,; kind = "shoot_hit_scan",; start_input = "zoom_shoot",; weapon_handling_template = "needlepistol_burst",; hit_scan_template = HitScanTemplates.default_needlepistol_dart,; hit_scan_template = HitScanTemplates.needlepistol_dart_aoe, |
| `action_zoom` | 394-438 | kind = "aim",; start_input = "zoom", |
| `action_unzoom` | 439-460 | kind = "unaim",; start_input = "zoom_release", |
| `action_reload` | 461-518 | kind = "reload_state",; start_input = "reload", |
| `action_cycle_chem` | 519-582 | kind = "toggle_special",; start_input = "special_action_push", |

**Specialist production callers:**
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua:709-768` - native_dot_snapshot146 only warpfire/phosphor
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua:1114-1184` - special_value137 shell-only admission
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartDamageEvidence44.lua:229-287` - existing shared damage observer

**Future acceptance:** Both actual modes, toggle before/after native acknowledgment and manual takeover, no shield hit/foreign weapon attribution, actual same-source stack cap/ticks, M1 explosion vs M2 gas vs M3 no death proc, no optimistic server damage. 

24 matrix positions, 28 historical observations in 13 groups. No runtime PASS.

### 64. `needlepistol_p1_m2`

Original CSV data ordinal `135` (line/record `136`); original closure `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`; final source disposition **CONFIRMED_PRODUCTION_CHANGE_REQUIRED**.

Actual default_needlepistol_dart vs needlepistol_dart_aoe in both hip/ADS. Despite handling name needlepistol_burst, max_shots=1. The selected special scan uses same direct damage profile plus hitmass_consumed_explosion kill/stop and depth .001 penetration.stop_explosion_template, not the unused alternate/flame/stun scan declarations. m2_toxins clones M1 but 6/2, +1 critical/+1 weakspot, buff3 in both, special adds toxin_death_explosion_gas (primer_gas on native death). Native on_hit validates ranged hit, non-shield, exact attacking item, wielded slot and living target; applies buff on server. Death proc checks matching target, died result, server and done latch. Mode toggle is persistent and only manual_toggle clears it. SmartFireCycle.effective_action already selects native alternate when active, but shell-specific special_value137 cannot compare chemical route, and native_dot_snapshot146 only knows warp_fire/phosphor_burn. Extend existing R01-CHEM rather than inventing a new controller or guaranteed DoT damage. 

**Fire configuration:** "hip/ADS single hitscan, .5/.3 actions, normal and AOE exact scan; same selected configuration identity rules"

**Native resource:** One nominal ammo per dispatch, native modifier and actual debit; toggle does not use a special shell pool.

**Special and continuation:** action_cycle_chem toggle_special, activation_time 0, .8 action; native legal chain, observed special_active and exact transition owner, no forced reset on target change. Native effect depends on confirmed hit and buff state.

**Reload:** Native reload_state 3s; preserve mark action timing and actual reserve/clip mutation.

**Supported production to preserve:** Existing selected-mode, physical input and ordinary native single-shot handling retained; no new hook or input writer.

**Changes:** R01-NATIVE-RECEIPT, R01-CHEM, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/needlepistols/needlepistol_p1_m2.lua:1-869` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/needlepistols/settings_templates/needlepistol_hitscan_templates.lua:11-59` - actual and unselected native scan definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/needlepistols/settings_templates/needlepistol_damage_profile_templates.lua:1-250` - native dart, toxin and effect profiles
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua:1333-1435` - native proc_buff and cloned mark-specific toxin definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua:1462-1523` - buff2 and buff3 interval contracts
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua:1598-1637` - server death explosion and gas clone
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special.lua:1-64` - native toggle action
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_activate_toggle.lua:1-117` - native persistent special class
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua:1018-1024` - needlepistol_burst (max1)

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 181-227 | kind = "ranged_wield", |
| `action_shoot_hip` | 228-312 | ammunition_usage = 1,; kind = "shoot_hit_scan",; start_input = "shoot_pressed",; weapon_handling_template = "needlepistol_burst",; hit_scan_template = HitScanTemplates.default_needlepistol_dart,; hit_scan_template = HitScanTemplates.needlepistol_dart_aoe, |
| `action_shoot_zoomed` | 313-393 | ammunition_usage = 1,; kind = "shoot_hit_scan",; start_input = "zoom_shoot",; weapon_handling_template = "needlepistol_burst",; hit_scan_template = HitScanTemplates.default_needlepistol_dart,; hit_scan_template = HitScanTemplates.needlepistol_dart_aoe, |
| `action_zoom` | 394-435 | kind = "aim",; start_input = "zoom", |
| `action_unzoom` | 436-457 | kind = "unaim",; start_input = "zoom_release", |
| `action_reload` | 458-515 | kind = "reload_state",; start_input = "reload", |
| `action_cycle_chem` | 516-579 | kind = "toggle_special",; start_input = "special_action_push", |

**Specialist production callers:**
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua:709-768` - native_dot_snapshot146 only warpfire/phosphor
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua:1114-1184` - special_value137 shell-only admission
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartDamageEvidence44.lua:229-287` - existing shared damage observer

**Future acceptance:** Both actual modes, toggle before/after native acknowledgment and manual takeover, no shield hit/foreign weapon attribution, actual same-source stack cap/ticks, M1 explosion vs M2 gas vs M3 no death proc, no optimistic server damage. 

24 matrix positions, 28 historical observations in 13 groups. No runtime PASS.

### 65. `needlepistol_p1_m3`

Original CSV data ordinal `136` (line/record `137`); original closure `EXTERNALLY_BLOCKED`; final source disposition **EXTERNALLY_BLOCKED**.

Actual default_needlepistol_dart vs needlepistol_dart_aoe in both hip/ADS. Despite handling name needlepistol_burst, max_shots=1. The selected special scan uses same direct damage profile plus hitmass_consumed_explosion kill/stop and depth .001 penetration.stop_explosion_template, not the unused alternate/flame/stun scan declarations. m3_toxins clones M1 but 6/3, +3 critical/+3 weakspot, uses buff2 in both, no death explosion buff. Buff2 has duration .35/interval .35, not M1/M2 2.6/.35. Native on_hit validates ranged hit, non-shield, exact attacking item, wielded slot and living target; applies buff on server. Death proc checks matching target, died result, server and done latch. Mode toggle is persistent and only manual_toggle clears it. SmartFireCycle.effective_action already selects native alternate when active, but shell-specific special_value137 cannot compare chemical route, and native_dot_snapshot146 only knows warp_fire/phosphor_burn. Extend existing R01-CHEM rather than inventing a new controller or guaranteed DoT damage. Template semantics are statically available; actual obtainable item/backend mapping is not. Preserve EXTERNALLY_BLOCKED for item assignment; no substitute M1/M2.

**Fire configuration:** "hip/ADS single hitscan, .5/.3 actions, normal and AOE exact scan; same selected configuration identity rules"

**Native resource:** One nominal ammo per dispatch, native modifier and actual debit; toggle does not use a special shell pool.

**Special and continuation:** action_cycle_chem toggle_special, activation_time 0, .8 action; native legal chain, observed special_active and exact transition owner, no forced reset on target change. Native effect depends on confirmed hit and buff state.

**Reload:** Native reload_state 3s; preserve mark action timing and actual reserve/clip mutation.

**Supported production to preserve:** Existing selected-mode, physical input and ordinary native single-shot handling retained; no new hook or input writer.

**Changes:** R01-NATIVE-RECEIPT, R01-CHEM, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX. Exact function-level edits below and in the matching unit JSON; apply only where the latest actual source still lacks the contract.

**Native source and line ranges:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/needlepistols/needlepistol_p1_m3.lua:1-855` - full native mark template, ordered input hierarchy, conditions and generated chain/action definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/needlepistols/settings_templates/needlepistol_hitscan_templates.lua:11-59` - actual and unselected native scan definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/needlepistols/settings_templates/needlepistol_damage_profile_templates.lua:1-250` - native dart, toxin and effect profiles
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua:1333-1435` - native proc_buff and cloned mark-specific toxin definitions
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua:1462-1523` - buff2 and buff3 interval contracts
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua:1598-1637` - server death explosion and gas clone
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special.lua:1-64` - native toggle action
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_activate_toggle.lua:1-117` - native persistent special class
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua:1018-1024` - needlepistol_burst (max1)
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_templates.lua:341-343` - registered Needle templates M1/M2/M3
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ui/ui_weapon_pattern_settings.lua:962-979` - Needle UI patterns: only M1/M2 item mappings
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/archetype/archetypes/broker_archetype.lua:133-134` - Broker family item
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/weapon_unlock/weapon_unlock_settings_broker.lua:108-108` - Broker unlock item
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/broker_buff_utils.lua:134-135` - Broker item allowlist M1/M2

Native action spans (actual template, including inherited/generator call sites in the delta):

| Action | Lines | Kind / input / selected native configuration |
|---|---|---|
| `action_wield` | 181-213 | kind = "ranged_wield", |
| `action_shoot_hip` | 214-298 | ammunition_usage = 1,; kind = "shoot_hit_scan",; start_input = "shoot_pressed",; weapon_handling_template = "needlepistol_burst",; hit_scan_template = HitScanTemplates.default_needlepistol_dart,; hit_scan_template = HitScanTemplates.needlepistol_dart_aoe, |
| `action_shoot_zoomed` | 299-379 | ammunition_usage = 1,; kind = "shoot_hit_scan",; start_input = "zoom_shoot",; weapon_handling_template = "needlepistol_burst",; hit_scan_template = HitScanTemplates.default_needlepistol_dart,; hit_scan_template = HitScanTemplates.needlepistol_dart_aoe, |
| `action_zoom` | 380-421 | kind = "aim",; start_input = "zoom", |
| `action_unzoom` | 422-443 | kind = "unaim",; start_input = "zoom_release", |
| `action_reload` | 444-501 | kind = "reload_state",; start_input = "reload", |
| `action_cycle_chem` | 502-565 | kind = "toggle_special",; start_input = "special_action_push", |
| `action_movement_curve` | 733-755 |  |

**Specialist production callers:**
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua:709-768` - native_dot_snapshot146 only warpfire/phosphor
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua:1114-1184` - special_value137 shell-only admission
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartDamageEvidence44.lua:229-287` - existing shared damage observer

**Future acceptance:** Both actual modes, toggle before/after native acknowledgment and manual takeover, no shield hit/foreign weapon attribution, actual same-source stack cap/ticks, M1 explosion vs M2 gas vs M3 no death proc, no optimistic server damage. Controlled exact template fixture is permitted; live item witness requires authenticated item.weapon_template mapping.

24 matrix positions, 24 historical observations in 11 groups. No runtime PASS.

**External identity boundary:** exact native registered M3 template and distinct toxin behavior established; UI and player item mapping not established. See section 6.

## 4. Implementation-ready unit deltas

All prior work-unit contracts and additive deltas are preserved. Priority fields retain original parent priority; earlier priority history is recorded in JSON. Dependency additions are additive, not silently replacing earlier dependencies. No changes to unrelated Arc/Bolt/Flame/Staff/Phosphor/Plasma specialist parents.

### `R01-NATIVE-RECEIPT` - EXTEND_EXISTING_UNIT / P1

Current _observe_shot accepts a time advance OR ammo timestamp OR decreased magazine OR salvo_complete as a verified shot. The callback in SmartFireCycle.install is not an exact generation-bound dispatch and shell completion proof. For multi-frame shell, finite bursts, doubles, reload transfer, zero-cost modifier, and delayed projectile, these are different events. R04 adds native shell/emission semantics to the already confirmed parent, not a second hook.

Assigned identities: ogryn_rippergun_p1_m1, ogryn_rippergun_p1_m2, ogryn_rippergun_p1_m3, ogryn_thumper_p1_m1, ogryn_thumper_p1_m2, ogryn_thumper_p1_m3, shotgun_p1_m1, shotgun_p1_m2, shotgun_p1_m3, shotgun_p2_m1, shotgun_p2_m3, shotgun_p3_m1, shotgun_p4_m1, shotgun_p4_m2, shotpistol_shield_p1_m1, stubrevolver_p1_m1, stubrevolver_p1_m2, needlepistol_p1_m1, needlepistol_p1_m2, needlepistol_p1_m3. Dependencies: C02-CONTEXT, C01-HOLD.

**Exact existing functions and source lines**
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTrackingAndFire.lua:550-654` - _shot_snapshot, _observe_shot
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua:862-930` - install
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua:452-648` - live_description/resources
- `install/mods/SmartAiming/scripts/mods/SmartAiming/ResponsiveTrigger.lua:94-312` - tick/admit continuation
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTriggerAndLedger.lua:977-1110` - _inject_fire and release owner
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartDamageEvidence44.lua:229-287` - install_hooks

**Required edits**
- `SmartFireCycle.install: extend existing shared dispatch/processed callback`: Capture actual native action generation, selected fire configuration/pool, slot identity, and pre-dispatch native counters at the existing observation point; append exactly one emission ordinal after actual native dispatch. For pellets, bind _prepare_shooting and completed _process_hits/_next_fire_state to that ordinal; incomplete fragments and repeated processed callbacks never count as a second shell. Do not equate _process_hits with actual hit on predicted target. Use the existing native hook locations, not additional parallel observers.
- `_shot_snapshot / _observe_shot`: Replace loose OR with the same-generation emission receipt from parent. Keep ammo_t, clip, reserve, native action count, shell completion and resource cost as separate observations. Record cost zero only from native path, do not infer shot from clip transfer/refill. Preserve native concluded-attack statistic separately. A P2 double is one emission/one shell attack with actual selected 32-pellet shell and nominal cost2 or one-round fallback; a Ripper burst is per-shell ordinals; projectile dispatch is not impact.
- `ResponsiveTrigger.tick and _inject_fire`: Consume only matching receipt for current owned generation; retain native minimum-hold and raw input continuation through bounded burst/auto; if no matching terminal, record unknown/cancel and do not fabricate attack. Preserve exact physical/defense priority; do not force repeated presses to mimic cadence.

**Caller changes:** Pass existing pending action identity and selected shell/config/pool to shared receipt and terminal consumer; retain parent R01 configuration identity. Feed A02 exactly one distinct per-emission receipt and link terminal separately.

**State invariants:** One local generation per native owner; emission ordinal monotonically scoped; one receipt consumed once; no resource debit inferred from name/timestamp; no post-terminal replay; native physical input and safety win.

**Preserve:** Correct native burst/automatic continuation, manual input, projectile tracking, weakspot/armor; actual ammo modifiers and all prior parent contracts.

**Regression risks:** Losing finite burst due to premature terminal; double-counting pellet frames; ignoring zero-cost native shot; falsely attributing reload or manual fire.

**Development completion:** All 20 templates use same existing receipt path; source supports shell vs projectile vs hitscan distinctions and exact cost. No competing native hook or writer. M3 controlled template only pending mapping.

**Future independent acceptance:** Current exact source receipts for 680 historical rows, Ripper 2/3/auto with min hold, P2 1/2 rounds, P4 charge/refill vs ordinary shot, interrupted salvo, native dispatch/impact separation, manual/defense/switch/cancel.

### `R01-HITSCAN-GEOMETRY` - EXTEND_EXISTING_UNIT / P2

The native selected M3 Thumper dynamic sphere .25, M1 Stub .1, M2 hip .1/ADS .05 are not equivalent to current ordinary ray-only first-hit. Parent geometry correction already owns this.

Assigned identities: ogryn_thumper_p1_m3, stubrevolver_p1_m1, stubrevolver_p1_m2. Dependencies: C02-CONTEXT, S03-BUDGET, R01-NATIVE-RECEIPT.

**Exact existing functions and source lines**
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingWeaponAndVisibility.lua:664-821` - _shot_first_hit
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingConfigurationAndContext.lua:760-984` - _weapon_aim_profile
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetEvaluation.lua:306-581` - _select_live_damage_destination
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingDamageAndWeakspots.lua:242-305` - _estimate_noncrit_damage

**Required edits**
- `_shot_first_hit / _weapon_aim_profile`: Use parent selected native collision-test contract from exact active/prospective configuration. Preserve static ray separately from actual dynamic sphere; use native filters and tuple semantics, merge earliest admissible contact without assuming wide ray is same native result. M2 must change radius when actual mode changes. Do not cache native hit actor past context retirement.
- `_select_live_damage_destination`: Consume only native-geometry-backed candidate validity and correct current armor/zone. If safe selected geometry cannot be established, leave uncertain; never widen target selection from weapon name.

**Caller changes:** Use parent geometry resolver in existing aim and fire readiness, not a new ray owner.

**State invariants:** Static obstruction remains authoritative; selected mode and world generation match; no stale target credit.

**Preserve:** Existing ordinary ray, projectile/Staff handling, weakspot and safety priorities.

**Regression risks:** Unsafe widened dynamic ray; stale hit; mistaking M1/M2 hip/ADS geometries.

**Development completion:** Exact M3/M1/M2 native scan geometry reaches existing consumers with correct mode; no new native controller.

**Future independent acceptance:** Static obstruction, dynamic sphere edge, hip/ADS transition, physical and target switch, no stale world.

### `C01-HOLD` - EXTEND_EXISTING_UNIT / P0

Shield native windup false HOLD starts light/heavy, hard physical override clears state and returns before proof. In same writer manual_handoff25 includes physical LMB/RMB so existing owned cancel hold is not retained when unrelated physical input is delivered. P2 native held bash shares false-HOLD contract. This is P0 parent correction, not new special controller.

Assigned identities: shotgun_p2_m1, shotgun_p2_m3, shotpistol_shield_p1_m1. Dependencies: C02-CONTEXT.

**Exact existing functions and source lines**
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:1779-2058` - _ranged_push_action_settings, _ranged_special_timing25, _ranged_push_geometry25
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3411-3490` - _ranged_push_worthwhile
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3576-3630` - _request_ranged_push
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:40-110` - ranged_push_owned25 / _cancel_ranged_push25
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:439-486` - parse_input140: hard physical override and early return
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1086-1215` - native ranged special writer, manual handoff and release

**Required edits**
- `parse_input140 hard_override and hard_override_until branches`: Capture existing exact owned windup before incrementing epoch or clearing requests. Keep only the existing cancellation-hold identity while native action/handler/template/slot/context/clock and simulation are still the same; return actual hard physical input untouched. Uncommitted request retires immediately. In the followup hard window do not bypass the hold-retirement writer.
- `ranged_push_owned25 / _cancel_ranged_push25 and manual_handoff25 branch`: Differentiate physical Extra ownership from unrelated LMB/RMB/reload/interact/ability/dodge. Preserve exact cancel HOLD until genuine native interruption, native wield, verified block/shoot transition, physical Extra takeover, or actual context invalidation. Do not replay physical input and do not manufacture a release in replacement generation. Native allowed shoot/block transitions remain available.

**Caller changes:** Use original Core cache writer and existing Defense request; Shield block and P2 special release routes recheck exact native branch.

**State invariants:** No accidental false HOLD from abandoned synthetic request; actual physical Extra owns its own hold; actual native interruption retires old owner immediately; never preserve across invalid context.

**Preserve:** Native emergency dodge/guard, manual shield block and block shot, legal wield, existing earlier C01 fixes.

**Regression risks:** Holding across a true physical takeover, starving protection, false release on cancel, stale-world hold.

**Development completion:** All exact false-HOLD branches retain native cancel boundary, not a competing writer.

**Future independent acceptance:** Shield light/heavy/empty push, P2 M1/M3, reload/interact/dodge/ability/physical LMB/RMB/Extra at same/next frame, rejected transition, context retirement and re-equip.

### `C02-CONTEXT` - EXTEND_EXISTING_UNIT / P0

Previously confirmed stale targeting/physics_world cache also feeds shotgun, native geometry, projectile and chemical optional scoring. R04 adds selected mode/resource snapshot retirement, not a new lifetime owner.

Assigned identities: ogryn_rippergun_p1_m1, ogryn_rippergun_p1_m2, ogryn_rippergun_p1_m3, ogryn_thumper_p1_m1, ogryn_thumper_p1_m2, ogryn_thumper_p1_m3, shotgun_p1_m1, shotgun_p1_m2, shotgun_p1_m3, shotgun_p2_m1, shotgun_p2_m3, shotgun_p3_m1, shotgun_p4_m1, shotgun_p4_m2, shotpistol_shield_p1_m1, stubrevolver_p1_m1, stubrevolver_p1_m2, needlepistol_p1_m1, needlepistol_p1_m2, needlepistol_p1_m3. Dependencies: .

**Exact existing functions and source lines**
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingConfigurationAndContext.lua:316-378` - _capture_smart_targeting/_direct_local_context
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingWeaponAndVisibility.lua:522-576` - _physics_world and manual surface
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua:123-185` - reset and target snapshots
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua:1365-1387` - on_disabled/on_unload
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartShotgunValue.lua:88-142` - M.new/reset/aim cache
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartProjectileIntercept.lua:328-448` - tracker and native projectile query

**Required edits**
- `existing C02 context capture and reset`: Apply exact current registration/world identity checks before selected shell/chemical/projectile geometry and before reuse of any cached target/value. Clear existing cached shot-value entry and specialized snapshot on retirement/disable/unload or mode/slot invalidation; no strong reference to retired native context. Keep current valid Psykhanium fallback.

**Caller changes:** Reuse current Core lifecycle and Aiming reset paths.

**State invariants:** Current generation only; no new native object capture crosses callbacks without ownership proof.

**Preserve:** Existing parent C02, correct native manual targeting and scanner safety; no claim of unbounded leak.

**Regression risks:** Over-clearing current fallback, stale cached shell on mode change, extra per-frame native scans.

**Development completion:** R04 paths use current context or fail closed; existing cache reused only with valid key.

**Future independent acceptance:** World replacement, target death, equipment switch, disable/re-enable, valid training scene, no retired native call.

### `R01-CONTACT` - EXTEND_EXISTING_UNIT / P2

Shared shell-specific offensive valuation excludes native damaging stab/bash/sweep. Ripper stab, Thumper bash/alternate, P2 held bash, Shield heavy, Stub whip are exact native contact actions with different kinds/timings; pure push remains defense. No blanket offensive action based on label.

Assigned identities: ogryn_rippergun_p1_m1, ogryn_rippergun_p1_m2, ogryn_rippergun_p1_m3, ogryn_thumper_p1_m1, ogryn_thumper_p1_m2, ogryn_thumper_p1_m3, shotgun_p2_m1, shotgun_p2_m3, shotpistol_shield_p1_m1, stubrevolver_p1_m1, stubrevolver_p1_m2. Dependencies: C01-HOLD, C02-CONTEXT, R01-CHEM, R01-NATIVE-RECEIPT, S03-BUDGET, R01-HITSCAN-GEOMETRY.

**Exact existing functions and source lines**
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:1779-2058` - _ranged_push_action_settings, _ranged_special_timing25, _ranged_push_geometry25
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3411-3490` - _ranged_push_worthwhile
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:3576-3630` - _request_ranged_push
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:40-110` - ranged_push_owned25 / _cancel_ranged_push25
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:439-486` - parse_input140: hard physical override and early return
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1086-1215` - native ranged special writer, manual handoff and release
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput.lua:241-320` - native_special_routes25
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua:1114-1184` - existing special_value137

**Required edits**
- `SmartAimingNativeInput.native_special_routes25 / SmartDefense._ranged_special_timing25`: Retain native branch order and current legality; add typed scalar description of exact damaging action (kind, damage profile, window, recovery, resource, source generation). Ripper stab, Thumper left/right, P2 light/heavy, Shield heavy, Stub whip each get their own branch; shield light and empty push remain defensive, not ordinary damage forecasts.
- `_ranged_push_worthwhile / existing request and Core writer`: Compare admitted contact damage/control and startup/recovery against same current target ordinary shot value only where native profile and contact permit. Respect is_push armor modifiers, reach and threats; do not create new offense when ordinary opportunity wins or context unknown. Existing writer rechecks current native edge and exact ownership, commits once. A predicted contact is not hit or terminal.

**Caller changes:** Reuse existing SmartAiming enemy hint/current shot snapshot and existing Defense contact request. Bind to C01 exact cancellation for P2 and Shield, R01 receipt for ordinary alternative.

**State invariants:** No contact beyond current native graph/geometry; no forced false HOLD; no weakening emergency protection; no separate input owner.

**Preserve:** Correct existing defense timings, manual control, native specials and earlier parent contracts.

**Regression risks:** Treating weak push as efficient damage, wrong branch from empty shield, dropping windup, extra optional ray cost.

**Development completion:** Exact per-mark native contact description and same-generation ordinary comparison integrated into existing owner.

**Future independent acceptance:** Each actual native branch, ordinary better/blocked/unavailable, armor/target movement, defensive interruption, exact terminal/cancel.

### `R01-CHEM` - EXTEND_EXISTING_UNIT / P2

Native Needle persistent alternate mode selected already by effective_action, but shell-only special_value137 cannot compare chemical modes; existing DOT snapshot recognizes only warp_fire/phosphor, not source-owned toxin profiles. Exact M3 template differs and item assignment is unavailable. Extend earlier chemical unit without new writer or report hook.

Assigned identities: needlepistol_p1_m1, needlepistol_p1_m2, needlepistol_p1_m3. Dependencies: C01-HOLD, C02-CONTEXT, R01-NATIVE-RECEIPT, R01-HITSCAN-GEOMETRY, S03-BUDGET.

**Exact existing functions and source lines**
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua:266-293` - effective_action and native_dot_snapshot146
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua:709-768` - native_dot_snapshot146
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua:862-930` - install shared observation
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua:1114-1212` - special_value137/smartdefense_enemy_hint
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput.lua:241-320` - native special routes
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartDamageEvidence44.lua:229-287` - install_hooks
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1086-1215` - existing native special ownership

**Required edits**
- `SmartFireCycle.effective_action / existing R01-CHEM descriptor`: Preserve observed active flag and native fire_special_configuration. Add exact per-template typed chemical descriptors based on active item proc buff and selected scan: M1 6/2 +2/+2 buff3 + conditional primer_explosion; M2 6/2 +1/+1 buff3 + conditional primer_gas; M3 6/3 +3/+3 buff2, no death proc. Do not turn unselected alternate/flame/stun definitions into routes.
- `SmartFireCycle.native_dot_snapshot146 and existing SmartDamageEvidence44 report consumers`: Extend existing typed snapshot validation, only for exact observed buff name, current owner and target, valid native clock, actual interval/duration/count/cap and live source. Toxin stack multiplier and profile come from actual buff; do not use phosphor max1 or warpfire max31 checks for toxin max30. Missing or unmatched native hit/stack owner remains unknown, no synthetic stack or guessed server damage.
- `SmartAimingRuntimeAndLifecycle.special_value137 / existing R01-CHEM ordinary-special decision`: Add separate typed comparison for actual persistent toggle route (not ranged_load_special). Use current direct native scan estimate, exact ordinary vs special toxin contract and bounded conditional hitmass/death effect opportunity; discount unknown server outcome and use actual effect readback when available. Charge native transition time and keep current mode when advantage not source-supported. Manual Extra priority and native persistent mode across target changes; no auto reset/re-toggle on target change.
- `Existing Core special input and native receipt consumer`: Use same admitted action_cycle_chem route and exact native state transition acknowledgment; no competing input writer. Do not treat action start as successful toggle or server effect. Retire request on actual cancellation/equipment generation; re-read actual native flag, never write it. M3 template-level fixtures allowed only; do not assign player item by string similarity.

**Caller changes:** Existing SmartFireCycle selected mode, native DamageEvidence44 and Aiming target valuation; existing Core special writer and exact native transition owner.

**State invariants:** One native mode owner, persistent until real manual_toggle or native transition; actual server effects not fabricated; one distinct hit report per actual native identity; no guessed backend.

**Preserve:** Existing correct selected active fire configuration, ordinary single cadence, manual and defense; all earlier R01-CHEM contracts.

**Regression risks:** Assuming toxin tick or death effect without hit, repeating toggle, resetting persistent mode, conflating M1/M2/M3, stale buff refs.

**Development completion:** Actual per-mark mode and observed effect contract integrated; no new hook; M3 item remains externally blocked until minimum evidence.

**Future independent acceptance:** Both modes, actual toggle, actual hit/stack owner, critical/weakspot additions, shield/foreign item rejection, server death proc M1/M2 only, actual M3 item.weapon_template witness or explicit blocked; zero fake effect receipts.

### `N02-ACCURACY` - EXTEND_EXISTING_UNIT / P3

P2 double-shell cost can be two units for one concluded attack, while special loader transfer and finite pool debit are not a shot. The original Veteran exact whole-mission contract cannot assume cost=attack cardinality. Preserve existing conservative exclusions until current exact native evidence supports a route.

Assigned identities: shotgun_p1_m1, shotgun_p1_m2, shotgun_p1_m3, shotgun_p2_m1, shotgun_p2_m3, shotgun_p3_m1, shotgun_p4_m1, shotgun_p4_m2, stubrevolver_p1_m1, stubrevolver_p1_m2. Dependencies: R01-CHEM, F03-SETTLE, R01-BOLT-VALUE, R01-NATIVE-RECEIPT, C01-HOLD, C02-CONTEXT, R04-SHELL-STATE.

**Exact existing functions and source lines**
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/veteran_accuracy_finish.lua:282-405` - settle_shot / primary_offer / primary_observed
- `install/mods/SmartAiming/scripts/mods/SmartAiming/ResponsiveTrigger.lua:117-312` - tick
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTrackingAndFire.lua:559-654` - _observe_shot

**Required edits**
- `primary_offer / settle_shot / primary_observed`: Keep opt-in whole mission, native accuracy and zero remaining secondary ammo, same owner and exact one trigger. Admit a native selected single shell or hitscan only where actual eligible Veteran loadout and one concluded attack with actual resource settlement are proved. P2 double/one-round fallback: nominal threshold and actual cost separately; no new automatic route until native result + debit cardinality can be bound. Loader transfer, special charge and effect never count as shots. Preserve excluded multi-shell/unsupported modes.

**Caller changes:** Consume parent R01-NATIVE-RECEIPT and R04-SHELL-STATE exact selected mode; no extra input owner or simulated stats.

**State invariants:** One intended trigger; exact native stats; no fake hits; successful whole mission and native zero ammo required.

**Preserve:** Existing valid single-shell/hitscan and explicit opt-in; class eligibility, no expansion to Ogryn/Broker/Adamant.

**Regression risks:** Counting two ammo as two attacks, assuming all pellets hit, using special pool as ordinary ammo, wrong class or mission.

**Development completion:** No new mode admitted without exact native accounting; existing conservative exclusions remain safe.

**Future independent acceptance:** Veteran eligible actual loadout, one/two ammo case, zero-cost, miss, interruption, success/fail/late join, no fabricated progress.

### `S03-BUDGET` - EXTEND_EXISTING_UNIT / P3

New typed special/effect geometry shares current target scans; independent repeated work and cached mode across generation would violate the existing shared budget/retirement objective. Extend existing budget only.

Assigned identities: ogryn_rippergun_p1_m1, ogryn_rippergun_p1_m2, ogryn_rippergun_p1_m3, ogryn_thumper_p1_m1, ogryn_thumper_p1_m2, ogryn_thumper_p1_m3, shotgun_p1_m1, shotgun_p1_m2, shotgun_p1_m3, shotgun_p2_m1, shotgun_p2_m3, shotgun_p3_m1, shotgun_p4_m1, shotgun_p4_m2, shotpistol_shield_p1_m1, stubrevolver_p1_m1, stubrevolver_p1_m2, needlepistol_p1_m1, needlepistol_p1_m2, needlepistol_p1_m3. Dependencies: C02-CONTEXT, M01-POWER, F02-ASSAIL.

**Exact existing functions and source lines**
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatPerformanceBudget.lua:8-138` - optional queue and clock
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetEvaluation.lua:1083-1558` - _evaluate_enemy
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAoEValue.lua:179-355` - scratch and candidate choice
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartShotgunValue.lua:88-142` - single cached aim and reset
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua:1066-1184` - special_value137/cleaving_value18

**Required edits**
- `existing optional budget and target evaluator`: Charge R04 candidate special valuation, alternate shell or projectile/effect projection and geometry checks to existing shared deadline; reuse same current bounded candidate list and valid shell/target/owner key, evaluate mode-dependent effects only when changed. If optional budget ends, keep current safe native behavior; never block critical physical input, active release, emergency defense or native terminal observation.

**Caller changes:** Existing Core budget API begin_optional/finish_optional/deadline; no second scheduler.

**State invariants:** Shared 3ms objective preserved, not measured; no stale world or target; critical work never starved.

**Preserve:** Existing bounded scans and cache lifecycle, all previous S03 additions.

**Regression risks:** Optional work starvation; excessive cache invalidation; stale mode.

**Development completion:** R04 extra work bounded and integrated with parent budget; no measured compliance claim.

**Future independent acceptance:** Future exact-candidate 170/20/12 and seven determinism positions; dense/normal current scenes, budget stops, no critical starvation.

### `A02-FIRE` - EXTEND_EXISTING_UNIT / P0-ACCEPTANCE

Original 680 historical observations have 264 selected keys. Current report permits same marker reuse across equal keys. Batch retains every original ordinal and cardinality, not a deduplicated denominator.

Assigned identities: ogryn_rippergun_p1_m1, ogryn_rippergun_p1_m2, ogryn_rippergun_p1_m3, ogryn_thumper_p1_m1, ogryn_thumper_p1_m2, ogryn_thumper_p1_m3, shotgun_p1_m1, shotgun_p1_m2, shotgun_p1_m3, shotgun_p2_m1, shotgun_p2_m3, shotgun_p3_m1, shotgun_p4_m1, shotgun_p4_m2, shotpistol_shield_p1_m1, stubrevolver_p1_m1, stubrevolver_p1_m2, needlepistol_p1_m1, needlepistol_p1_m2, needlepistol_p1_m3. Dependencies: R01-NATIVE-RECEIPT, A04-JIT.

**Exact existing functions and source lines**
- `validation/current_acceptance18.py:456-498` - current matrix and native fire report
- `validation/current_acceptance18.py:573-612` - report exact field and fire counts

**Required edits**
- `current_acceptance18.report`: Use original historical row ordinal, scenario/template/action/index/config/family/cadence/special and required occurrence cardinality from delta. Authenticate fresh exact candidate/harness/run/raw log and distinct current emission occurrence; match each once and preserve actual terminal and pool evidence. Keep old clock/context as historical, not equality keys. A P2 double shell is one occurrence, Ripper finite burst emits distinct shells; no generic action start or duplicate pellet completion can fill several rows.

**Caller changes:** Existing raw logs and current evidence identity; parent A02 no second framework.

**State invariants:** 680 positions in this batch, 2286 across all batches, distinct observations consumed once; no historical PASS.

**Preserve:** Historical raw data, all 19 gate definitions, current-only no-baseline distinction.

**Regression risks:** Collapsing different action/config/mode, reusing same evidence, treating old historical timestamp as current identity.

**Development completion:** Distinct counts and unmatched reasons explicit for all current rows.

**Future independent acceptance:** Future exact candidate run after LuaJIT prerequisite; one receipt against six required counts one, independent sequence counts each; preserve failures.

### `A05-MATRIX` - EXTEND_EXISTING_UNIT / P4

480 fields with original case identity and exact future proof; missing original mappings include P2/Needle absent modes, shield mode/ADS and M3 resource/reload/hard/empty fields. Direct PASS must not bypass field-specific evidence or authenticate native absence. M3 live mapping remains blocked.

Assigned identities: ogryn_rippergun_p1_m1, ogryn_rippergun_p1_m2, ogryn_rippergun_p1_m3, ogryn_thumper_p1_m1, ogryn_thumper_p1_m2, ogryn_thumper_p1_m3, shotgun_p1_m1, shotgun_p1_m2, shotgun_p1_m3, shotgun_p2_m1, shotgun_p2_m3, shotgun_p3_m1, shotgun_p4_m1, shotgun_p4_m2, shotpistol_shield_p1_m1, stubrevolver_p1_m1, stubrevolver_p1_m2, needlepistol_p1_m1, needlepistol_p1_m2, needlepistol_p1_m3. Dependencies: A02-FIRE, A04-JIT, A03-FG, R01-CONTACT, R01-NATIVE-RECEIPT, R01-HITSCAN-GEOMETRY, R02-STAFF, R03-PLASMA-PLAN, R03-PHOSPHOR-VALUE, R01-CHEM, R04-SHELL-STATE, R04-THUMPER-VALUE.

**Exact existing functions and source lines**
- `validation/current_acceptance18.py:456-498` - current matrix and native fire report
- `validation/current_acceptance18.py:573-612` - report exact field and fire counts
- `validation/harness/ranged_scope18.py:12-138` - execution_case and current exact-field proof path
- `validation/harness/direct.py:41-72` - inventory
- `validation/harness/test_native_ranged143.lua:1980-2005` - existing specialized special/reload fixture dispatch

**Required edits**
- `direct.inventory / existing test_native_ranged143.lua scenario dispatch`: Use every per-row proposed_exact_case in delta. Register missing exact scenarios in existing inventory and extend existing responsive fixture families. Use exact native selected action, raw input, native resource, terminal and field-specific assertions in delta; Shield blocking fire is distinct ADS-mode witness, not hip fallback. P2 auto/burst and Needle auto/burst require authenticated native absence, not fixture pretending to execute nonexistent mode.
- `ranged_scope18.execution_case / run and current_acceptance18.report`: Normalize mapped direct and resumed receipts through parent exact field evaluator. For native absence require authenticated pinned native source/action graph including BaseTemplateSettings and actual handling; source audit is not proof receipt. Preserve original ordinal/field denominator; no current PASS until exact field-specific assertion is evidenced. M3 controlled template can support static template behavior but not obtainable-item assignment.

**Caller changes:** Reuse existing current-only harness, NativeBranchProofVerifier integration without Git baseline, A02 distinct raw receipt, A04 LuaJIT prerequisite.

**State invariants:** No denominator changes, no fake native absence, no generic PASS, no new framework; 480/1560, 680/2286 preserved.

**Preserve:** Existing direct/resume fixtures, 19 required gates, 50 requirements, 199 records and external blockers.

**Regression risks:** Promoting generic PASS, mapping M3 to M1, removing absence rows, accepting fixture registration as proof.

**Development completion:** All 480 exact field records mapped to current case/proposed registration or authenticated-absence requirement; no runtime claim.

**Future independent acceptance:** Later authorized exact current source/harness evidence only; field-specific and negative assertion, retain unverified/error/fail states.

### `R04-SHELL-STATE` - ADD_NEW_UNIT / P2

P2 alternate is selected at native shot start based on nominal ammo, unlike P1 loader or P4 finite charge. Current effective_action only reads already-active state; P2 prospective mode can be wrong. P1/P4 existing loader does not explicitly check native reserve or special pool before candidate and unknown tx can remain latched without exact cancellation retirement; P4 same direct/cleave/burn comparison omits its stun/rending effects and actual charge spend.

Assigned identities: shotgun_p1_m1, shotgun_p1_m2, shotgun_p1_m3, shotgun_p2_m1, shotgun_p2_m3, shotgun_p4_m1, shotgun_p4_m2. Dependencies: C01-HOLD, C02-CONTEXT, R01-NATIVE-RECEIPT, S03-BUDGET.

**Exact existing functions and source lines**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeRangedUtility.lua:29-104` - _sd_shotgun_observe135, _sd_shotgun_injected135, _sd_shotgun_special_loader
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeRangedUtility.lua:126-199` - _sd_shotgun_special_candidate, _sd_request_shotgun_special
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua:1039-1212` - special_burn_tick, cleaving_value18, special_value137, smartdefense_enemy_hint
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:998-1050` - existing exact loader request commit/revalidation
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua:332-351` - existing shotgun special request path
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_03.lua:300-315` - existing request/transaction teardown
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartShotgunValue.lua:1-142` - evaluate / cached aim
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua:266-293` - effective_action
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua:585-648` - resources
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingConfigurationAndContext.lua:760-984` - _weapon_aim_profile
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAoEValue.lua:33-49` - native shell profile

**Required edits**
- `SmartFireCycle.effective_action and _weapon_aim_profile`: Add explicit prospective vs observed active configuration descriptor for native activate_special_on_required_ammo actions. Read the correct current nominal ammo pool before start; if nominal requirement met project special shell, if native allow_shots_with_less_than_required_ammo and positive but insufficient project ordinary fallback, if zero no shot. Never set native special flag. After start use actual selected slot mode and current action generation, verify actual selected shell through existing receipt. Keep native actual spend independent of nominal threshold and pellet count.
- `SmartMeleeRangedUtility._sd_shotgun_special_loader / _sd_shotgun_special_candidate / _sd_request_shotgun_special`: For exact native ranged_load_special, apply same native admission contract as weapon_action_handler_data 338-374: limited pool uses positive num_special_charges, otherwise reserve >= actual cost; do not assume reload is possible with full clip transfer because native admission occurs before start. Revalidate at Core commit. Carry native type, pre-start clip/reserve/charges, native loader identity and request scope. No loader for P2 automatic special or P3 flashlight.
- `_sd_shotgun_injected135 / _sd_shotgun_observe135`: Extend current tx fields with pre/post native pool snapshots and observed start, actual has_refilled_ammunition, same-generation active flag, exact native terminal/cancel. P1 reserve cost and full-clip transfer, P4 separate one charge activation debit are distinct. Native finish may refill, so inspect actual mutation before retirement even if action has just ended. If canceled pre-refill with no activation, retire after verified native terminal; unknown does not permanently block later valid requests, but never retry during unresolved native owner. Manual adoption remains manual, not automatic acknowledgment.
- `SmartAimingRuntimeAndLifecycle.special_value137 / smartdefense_enemy_hint`: Keep P1 cleave/slug/burn algorithms. Add typed P4 M1 stun opportunity from exact shell impact buff, active effect snapshot and control eligibility; bounded estimate, no assumed random tick or stun for immune/invalid target. P4 M2 rending uses exact 8s native buff and compatible subsequent damage opportunity; no fabricated immediate DPS or effect credit. Compare one special plus native load time/limited resource to ordinary on same current validated target/frontier. Preserve normal one-shot preference except actual supported independent control/group gain. Current exact loader route required; no synthetic ADS release.
- `SmartShotgunValue / native shell profile consumers`: Pass actual/prospective shell and selected action, resource and mode generation in existing cache key. Invalidate on native mode/slot/reload/target-context changes, not persistent native special reset. Preserve per-shell armor thresholds and pellet spread. P3/P4 fixed native shot clock remains native admission; no universal hardcoded interval.

**Caller changes:** Core existing loader commit calls existing candidate and injected135; new scalars on existing tx only. Existing SmartFireCycle/SmartShotgunValue/TargetEvaluation receive mode descriptor. R01-NATIVE-RECEIPT supplies actual shell and dispatch; C01 supplies held bash ownership.

**State invariants:** P2 double = single emission and actual native cost; P1 loaded state exact reserve/refill; P4 charges spend once on activation, ordinary cost separately; persistence obeys native class; no new hook, no native write; no wrong-mode proof.

**Preserve:** P1 existing correct cleave/slug/burn, P3 utility, native reload/clock, all manual and defensive ownership.

**Regression risks:** Premature load ACK, duplicate charge spend, retry on unknown, stale loaded mode, overvaluing P4 control/rending, wrong P2 one-round fallback.

**Development completion:** Existing mode/loader owners reflect native P1/P2/P4 distinctions; no new controller. Typed P4 forecast never replaces actual server effect.

**Future independent acceptance:** P1 full/partial clip reserve zero/one, cancel before/after refill; P2 both marks 2/1/0 and modifiers, one attack vs two ammo, held bash; P4 six/one/zero, pickup, retained mode, stun vs rending, exact pool and actual server effect; P3 flashlight untouched.

### `R04-THUMPER-VALUE` - ADD_NEW_UNIT / P3

M2 actual projectile explosion uses selected native projectile and impact/fuse settings; SmartAoEValue.profile returns legacy fixed 3m proxy rather than source-typed selection. No missing projectile execution proved; improve conservative opportunity only.

Assigned identities: ogryn_thumper_p1_m2. Dependencies: C02-CONTEXT, R01-NATIVE-RECEIPT, S03-BUDGET.

**Exact existing functions and source lines**
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAoEValue.lua:8-151` - PROFILE / impact_of / native_profile / profile
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAoEValue.lua:211-355` - factor_for / choose
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartProjectileIntercept.lua:416-610` - native projectile aim
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetEvaluation.lua:1083-1558` - _evaluate_enemy existing AoE consumers

**Required edits**
- `SmartAoEValue.native_profile / profile`: For exact selected ogryn_thumper_grenade_hip_fire or _aim projectile, resolve its supplied native impact/fuse explosion table and native charge/scale context if valid; use conservative lower bound of actual native radius table (not arbitrary 3m), distinguish close and outer profile, actual impact eligibility, no promised sticky/instant hit. If scale or actual impact unavailable, retain explicitly uncertain conservative fallback without effect credit beyond supported geometry.
- `_evaluate_enemy / factor_for / choose`: Reuse current bounded validated candidates and native projectile trajectory; price conditional impact/fuse opportunity separately from direct launch/ordinary shot. No new world scan or native hook. Keep exact live projectile alignment as firing gate; projected area cannot confirm hit or terminal.

**Caller changes:** Current selected projectile mode from SmartFireCycle and existing intercept into native_profile; R01 receipt remains dispatch owner.

**State invariants:** No effect settlement on dispatch; no area credit on incompatible/unknown projectile; no fabricated server outcome; no change to cadence.

**Preserve:** Existing projectile intercept, actual launch, conservative fallback and native protection.

**Regression risks:** Overestimating radius from table, ignoring blocker/fuse/sticky, additional expensive scans.

**Development completion:** Selected M2 projectile source drives bounded geometry/effect forecast; M1 pellets/M3 hitscan unchanged.

**Future independent acceptance:** Hip vs aimed, valid/invalid launch parameters, impact/fuse/sticky, current server explosion receipt distinct from dispatch/debit; no invented damage.

## 5. Acceptance accounting

480 original fields; 680 historical observations in 264 groups. Actual missing historical case registrations: 0. All evidence remains NOT_ATTEMPTED. Original row identities are unchanged. Per-row native assertions and exact original data ordinals are in the inventory delta.

| Field disposition | Count |
|---|---:|
| ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF | 396 |
| NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF | 78 |
| REMAP_TO_EXISTING_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF | 2 |
| EXACT_REGISTRATION_REQUIRED | 4 |

The audit uses original matrix field and exact direct registration from B16_EXPECTED_CASES_143.json, EXTRA_INVENTORY_143.json, PENDING_SCOPE_143.json and direct.inventory literal registrations. A mapped case requires exact field evidence; registered is not proven. Native absence is not yet authenticated by a future acceptance receipt. Distinct actual current occurrences must be consumed once by A02. Do not treat P2 double as native burst, a Needle handling name as a burst, a Shield block as hip fallback, or a special hold as a charged-fire mode.

| Identity | Original RANGED position | Matrix dispositions | Historical observations | Groups |
|---|---:|---|---:|---:|
| `ogryn_rippergun_p1_m1` | 46 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 21, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 3 | 72 | 13 |
| `ogryn_rippergun_p1_m2` | 47 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 21, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 3 | 72 | 13 |
| `ogryn_rippergun_p1_m3` | 48 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 20, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 4 | 56 | 13 |
| `ogryn_thumper_p1_m1` | 49 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 20, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 4 | 26 | 13 |
| `ogryn_thumper_p1_m2` | 50 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 20, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 4 | 28 | 13 |
| `ogryn_thumper_p1_m3` | 51 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 20, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 4 | 26 | 13 |
| `shotgun_p1_m1` | 52 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 20, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 4 | 32 | 15 |
| `shotgun_p1_m2` | 53 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 20, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 4 | 32 | 15 |
| `shotgun_p1_m3` | 54 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 20, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 4 | 32 | 15 |
| `shotgun_p2_m1` | 55 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 20, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 4 | 28 | 13 |
| `shotgun_p2_m3` | 56 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 20, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 4 | 28 | 13 |
| `shotgun_p3_m1` | 57 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 20, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 4 | 30 | 14 |
| `shotgun_p4_m1` | 58 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 20, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 4 | 28 | 13 |
| `shotgun_p4_m2` | 59 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 20, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 4 | 32 | 15 |
| `shotpistol_shield_p1_m1` | 60 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 18, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 4, REMAP_TO_EXISTING_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 2 | 22 | 10 |
| `stubrevolver_p1_m1` | 61 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 20, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 4 | 28 | 13 |
| `stubrevolver_p1_m2` | 62 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 20, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 4 | 28 | 13 |
| `needlepistol_p1_m1` | 63 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 20, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 4 | 28 | 13 |
| `needlepistol_p1_m2` | 64 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 20, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 4 | 28 | 13 |
| `needlepistol_p1_m3` | 65 | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF: 16, NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF: 4, EXACT_REGISTRATION_REQUIRED: 4 | 24 | 11 |

### Exact matrix map (all 480 original positions)

| CSV data ordinal | Identity | Field | Existing or proposed exact case | Source disposition |
|---:|---|---|---|---|
| 2927 | `ogryn_rippergun_p1_m1` | idle | `test_native_ranged143.lua / ogryn_rippergun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2928 | `ogryn_rippergun_p1_m1` | ready | `test_native_ranged143.lua / ogryn_rippergun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2929 | `ogryn_rippergun_p1_m1` | native_primary_start | `test_native_ranged143.lua / ogryn_rippergun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2930 | `ogryn_rippergun_p1_m1` | native_auto | `test_native_ranged143.lua / ogryn_rippergun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2931 | `ogryn_rippergun_p1_m1` | native_single | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 2932 | `ogryn_rippergun_p1_m1` | native_burst | `test_native_ranged143.lua / ogryn_rippergun_p1_m1__responsive_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2933 | `ogryn_rippergun_p1_m1` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 2934 | `ogryn_rippergun_p1_m1` | ads | `test_native_ranged143.lua / ogryn_rippergun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2935 | `ogryn_rippergun_p1_m1` | mode_transition | `test_native_ranged143.lua / ogryn_rippergun_p1_m1__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2936 | `ogryn_rippergun_p1_m1` | special | `test_native_ranged143.lua / ogryn_rippergun_p1_m1__responsive_special_sweep` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2937 | `ogryn_rippergun_p1_m1` | resource_depletion | `test_native_ranged143.lua / ogryn_rippergun_p1_m1__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2938 | `ogryn_rippergun_p1_m1` | reload | `test_native_ranged143.lua / ogryn_rippergun_p1_m1__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2939 | `ogryn_rippergun_p1_m1` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 2940 | `ogryn_rippergun_p1_m1` | routing | `test_native_ranged143.lua / ogryn_rippergun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2941 | `ogryn_rippergun_p1_m1` | existing_owner | `test_native_ranged143.lua / ogryn_rippergun_p1_m1__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2942 | `ogryn_rippergun_p1_m1` | manual_lmb_priority | `test_native_ranged143.lua / ogryn_rippergun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2943 | `ogryn_rippergun_p1_m1` | hard_override | `test_native_ranged143.lua / ogryn_rippergun_p1_m1__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2944 | `ogryn_rippergun_p1_m1` | target_switch | `test_production143.lua / native_matrix_ranged_ogryn_rippergun_p1_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2945 | `ogryn_rippergun_p1_m1` | side_rear | `test_production143.lua / native_matrix_ranged_ogryn_rippergun_p1_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2946 | `ogryn_rippergun_p1_m1` | native_ray_lost | `test_native_ranged143.lua / ogryn_rippergun_p1_m1__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2947 | `ogryn_rippergun_p1_m1` | empty_ammo | `test_native_ranged143.lua / ogryn_rippergun_p1_m1__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2948 | `ogryn_rippergun_p1_m1` | native_generation | `test_native_ranged143.lua / ogryn_rippergun_p1_m1__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2949 | `ogryn_rippergun_p1_m1` | terminal | `test_native_ranged143.lua / ogryn_rippergun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2950 | `ogryn_rippergun_p1_m1` | trigger_disable | `test_native_ranged143.lua / ogryn_rippergun_p1_m1__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2951 | `ogryn_rippergun_p1_m2` | idle | `test_native_ranged143.lua / ogryn_rippergun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2952 | `ogryn_rippergun_p1_m2` | ready | `test_native_ranged143.lua / ogryn_rippergun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2953 | `ogryn_rippergun_p1_m2` | native_primary_start | `test_native_ranged143.lua / ogryn_rippergun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2954 | `ogryn_rippergun_p1_m2` | native_auto | `test_native_ranged143.lua / ogryn_rippergun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2955 | `ogryn_rippergun_p1_m2` | native_single | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 2956 | `ogryn_rippergun_p1_m2` | native_burst | `test_native_ranged143.lua / ogryn_rippergun_p1_m2__responsive_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2957 | `ogryn_rippergun_p1_m2` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 2958 | `ogryn_rippergun_p1_m2` | ads | `test_native_ranged143.lua / ogryn_rippergun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2959 | `ogryn_rippergun_p1_m2` | mode_transition | `test_native_ranged143.lua / ogryn_rippergun_p1_m2__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2960 | `ogryn_rippergun_p1_m2` | special | `test_native_ranged143.lua / ogryn_rippergun_p1_m2__responsive_special_sweep` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2961 | `ogryn_rippergun_p1_m2` | resource_depletion | `test_native_ranged143.lua / ogryn_rippergun_p1_m2__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2962 | `ogryn_rippergun_p1_m2` | reload | `test_native_ranged143.lua / ogryn_rippergun_p1_m2__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2963 | `ogryn_rippergun_p1_m2` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 2964 | `ogryn_rippergun_p1_m2` | routing | `test_native_ranged143.lua / ogryn_rippergun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2965 | `ogryn_rippergun_p1_m2` | existing_owner | `test_native_ranged143.lua / ogryn_rippergun_p1_m2__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2966 | `ogryn_rippergun_p1_m2` | manual_lmb_priority | `test_native_ranged143.lua / ogryn_rippergun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2967 | `ogryn_rippergun_p1_m2` | hard_override | `test_native_ranged143.lua / ogryn_rippergun_p1_m2__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2968 | `ogryn_rippergun_p1_m2` | target_switch | `test_production143.lua / native_matrix_ranged_ogryn_rippergun_p1_m2_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2969 | `ogryn_rippergun_p1_m2` | side_rear | `test_production143.lua / native_matrix_ranged_ogryn_rippergun_p1_m2_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2970 | `ogryn_rippergun_p1_m2` | native_ray_lost | `test_native_ranged143.lua / ogryn_rippergun_p1_m2__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2971 | `ogryn_rippergun_p1_m2` | empty_ammo | `test_native_ranged143.lua / ogryn_rippergun_p1_m2__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2972 | `ogryn_rippergun_p1_m2` | native_generation | `test_native_ranged143.lua / ogryn_rippergun_p1_m2__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2973 | `ogryn_rippergun_p1_m2` | terminal | `test_native_ranged143.lua / ogryn_rippergun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2974 | `ogryn_rippergun_p1_m2` | trigger_disable | `test_native_ranged143.lua / ogryn_rippergun_p1_m2__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2975 | `ogryn_rippergun_p1_m3` | idle | `test_native_ranged143.lua / ogryn_rippergun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2976 | `ogryn_rippergun_p1_m3` | ready | `test_native_ranged143.lua / ogryn_rippergun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2977 | `ogryn_rippergun_p1_m3` | native_primary_start | `test_native_ranged143.lua / ogryn_rippergun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2978 | `ogryn_rippergun_p1_m3` | native_auto | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 2979 | `ogryn_rippergun_p1_m3` | native_single | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 2980 | `ogryn_rippergun_p1_m3` | native_burst | `test_native_ranged143.lua / ogryn_rippergun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2981 | `ogryn_rippergun_p1_m3` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 2982 | `ogryn_rippergun_p1_m3` | ads | `test_native_ranged143.lua / ogryn_rippergun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2983 | `ogryn_rippergun_p1_m3` | mode_transition | `test_native_ranged143.lua / ogryn_rippergun_p1_m3__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2984 | `ogryn_rippergun_p1_m3` | special | `test_native_ranged143.lua / ogryn_rippergun_p1_m3__responsive_special_sweep` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2985 | `ogryn_rippergun_p1_m3` | resource_depletion | `test_native_ranged143.lua / ogryn_rippergun_p1_m3__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2986 | `ogryn_rippergun_p1_m3` | reload | `test_native_ranged143.lua / ogryn_rippergun_p1_m3__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2987 | `ogryn_rippergun_p1_m3` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 2988 | `ogryn_rippergun_p1_m3` | routing | `test_native_ranged143.lua / ogryn_rippergun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2989 | `ogryn_rippergun_p1_m3` | existing_owner | `test_native_ranged143.lua / ogryn_rippergun_p1_m3__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2990 | `ogryn_rippergun_p1_m3` | manual_lmb_priority | `test_native_ranged143.lua / ogryn_rippergun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2991 | `ogryn_rippergun_p1_m3` | hard_override | `test_native_ranged143.lua / ogryn_rippergun_p1_m3__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2992 | `ogryn_rippergun_p1_m3` | target_switch | `test_production143.lua / native_matrix_ranged_ogryn_rippergun_p1_m3_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2993 | `ogryn_rippergun_p1_m3` | side_rear | `test_production143.lua / native_matrix_ranged_ogryn_rippergun_p1_m3_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2994 | `ogryn_rippergun_p1_m3` | native_ray_lost | `test_native_ranged143.lua / ogryn_rippergun_p1_m3__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2995 | `ogryn_rippergun_p1_m3` | empty_ammo | `test_native_ranged143.lua / ogryn_rippergun_p1_m3__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2996 | `ogryn_rippergun_p1_m3` | native_generation | `test_native_ranged143.lua / ogryn_rippergun_p1_m3__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2997 | `ogryn_rippergun_p1_m3` | terminal | `test_native_ranged143.lua / ogryn_rippergun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2998 | `ogryn_rippergun_p1_m3` | trigger_disable | `test_native_ranged143.lua / ogryn_rippergun_p1_m3__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 2999 | `ogryn_thumper_p1_m1` | idle | `test_native_ranged143.lua / ogryn_thumper_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3000 | `ogryn_thumper_p1_m1` | ready | `test_native_ranged143.lua / ogryn_thumper_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3001 | `ogryn_thumper_p1_m1` | native_primary_start | `test_native_ranged143.lua / ogryn_thumper_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3002 | `ogryn_thumper_p1_m1` | native_auto | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3003 | `ogryn_thumper_p1_m1` | native_single | `test_native_ranged143.lua / ogryn_thumper_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3004 | `ogryn_thumper_p1_m1` | native_burst | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3005 | `ogryn_thumper_p1_m1` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3006 | `ogryn_thumper_p1_m1` | ads | `test_native_ranged143.lua / ogryn_thumper_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3007 | `ogryn_thumper_p1_m1` | mode_transition | `test_native_ranged143.lua / ogryn_thumper_p1_m1__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3008 | `ogryn_thumper_p1_m1` | special | `test_native_ranged143.lua / ogryn_thumper_p1_m1__responsive_special_sweep` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3009 | `ogryn_thumper_p1_m1` | resource_depletion | `test_native_ranged143.lua / ogryn_thumper_p1_m1__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3010 | `ogryn_thumper_p1_m1` | reload | `test_native_ranged143.lua / ogryn_thumper_p1_m1__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3011 | `ogryn_thumper_p1_m1` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3012 | `ogryn_thumper_p1_m1` | routing | `test_native_ranged143.lua / ogryn_thumper_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3013 | `ogryn_thumper_p1_m1` | existing_owner | `test_native_ranged143.lua / ogryn_thumper_p1_m1__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3014 | `ogryn_thumper_p1_m1` | manual_lmb_priority | `test_native_ranged143.lua / ogryn_thumper_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3015 | `ogryn_thumper_p1_m1` | hard_override | `test_native_ranged143.lua / ogryn_thumper_p1_m1__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3016 | `ogryn_thumper_p1_m1` | target_switch | `test_production143.lua / native_matrix_ranged_ogryn_thumper_p1_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3017 | `ogryn_thumper_p1_m1` | side_rear | `test_production143.lua / native_matrix_ranged_ogryn_thumper_p1_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3018 | `ogryn_thumper_p1_m1` | native_ray_lost | `test_native_ranged143.lua / ogryn_thumper_p1_m1__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3019 | `ogryn_thumper_p1_m1` | empty_ammo | `test_native_ranged143.lua / ogryn_thumper_p1_m1__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3020 | `ogryn_thumper_p1_m1` | native_generation | `test_native_ranged143.lua / ogryn_thumper_p1_m1__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3021 | `ogryn_thumper_p1_m1` | terminal | `test_native_ranged143.lua / ogryn_thumper_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3022 | `ogryn_thumper_p1_m1` | trigger_disable | `test_native_ranged143.lua / ogryn_thumper_p1_m1__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3023 | `ogryn_thumper_p1_m2` | idle | `test_native_ranged143.lua / ogryn_thumper_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3024 | `ogryn_thumper_p1_m2` | ready | `test_native_ranged143.lua / ogryn_thumper_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3025 | `ogryn_thumper_p1_m2` | native_primary_start | `test_native_ranged143.lua / ogryn_thumper_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3026 | `ogryn_thumper_p1_m2` | native_auto | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3027 | `ogryn_thumper_p1_m2` | native_single | `test_native_ranged143.lua / ogryn_thumper_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3028 | `ogryn_thumper_p1_m2` | native_burst | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3029 | `ogryn_thumper_p1_m2` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3030 | `ogryn_thumper_p1_m2` | ads | `test_native_ranged143.lua / ogryn_thumper_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3031 | `ogryn_thumper_p1_m2` | mode_transition | `test_native_ranged143.lua / ogryn_thumper_p1_m2__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3032 | `ogryn_thumper_p1_m2` | special | `test_native_ranged143.lua / ogryn_thumper_p1_m2__responsive_special_sweep` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3033 | `ogryn_thumper_p1_m2` | resource_depletion | `test_native_ranged143.lua / ogryn_thumper_p1_m2__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3034 | `ogryn_thumper_p1_m2` | reload | `test_native_ranged143.lua / ogryn_thumper_p1_m2__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3035 | `ogryn_thumper_p1_m2` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3036 | `ogryn_thumper_p1_m2` | routing | `test_native_ranged143.lua / ogryn_thumper_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3037 | `ogryn_thumper_p1_m2` | existing_owner | `test_native_ranged143.lua / ogryn_thumper_p1_m2__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3038 | `ogryn_thumper_p1_m2` | manual_lmb_priority | `test_native_ranged143.lua / ogryn_thumper_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3039 | `ogryn_thumper_p1_m2` | hard_override | `test_native_ranged143.lua / ogryn_thumper_p1_m2__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3040 | `ogryn_thumper_p1_m2` | target_switch | `test_production143.lua / native_matrix_ranged_ogryn_thumper_p1_m2_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3041 | `ogryn_thumper_p1_m2` | side_rear | `test_production143.lua / native_matrix_ranged_ogryn_thumper_p1_m2_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3042 | `ogryn_thumper_p1_m2` | native_ray_lost | `test_native_ranged143.lua / ogryn_thumper_p1_m2__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3043 | `ogryn_thumper_p1_m2` | empty_ammo | `test_native_ranged143.lua / ogryn_thumper_p1_m2__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3044 | `ogryn_thumper_p1_m2` | native_generation | `test_native_ranged143.lua / ogryn_thumper_p1_m2__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3045 | `ogryn_thumper_p1_m2` | terminal | `test_native_ranged143.lua / ogryn_thumper_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3046 | `ogryn_thumper_p1_m2` | trigger_disable | `test_native_ranged143.lua / ogryn_thumper_p1_m2__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3047 | `ogryn_thumper_p1_m3` | idle | `test_native_ranged143.lua / ogryn_thumper_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3048 | `ogryn_thumper_p1_m3` | ready | `test_native_ranged143.lua / ogryn_thumper_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3049 | `ogryn_thumper_p1_m3` | native_primary_start | `test_native_ranged143.lua / ogryn_thumper_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3050 | `ogryn_thumper_p1_m3` | native_auto | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3051 | `ogryn_thumper_p1_m3` | native_single | `test_native_ranged143.lua / ogryn_thumper_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3052 | `ogryn_thumper_p1_m3` | native_burst | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3053 | `ogryn_thumper_p1_m3` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3054 | `ogryn_thumper_p1_m3` | ads | `test_native_ranged143.lua / ogryn_thumper_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3055 | `ogryn_thumper_p1_m3` | mode_transition | `test_native_ranged143.lua / ogryn_thumper_p1_m3__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3056 | `ogryn_thumper_p1_m3` | special | `test_native_ranged143.lua / ogryn_thumper_p1_m3__responsive_special_sweep` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3057 | `ogryn_thumper_p1_m3` | resource_depletion | `test_native_ranged143.lua / ogryn_thumper_p1_m3__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3058 | `ogryn_thumper_p1_m3` | reload | `test_native_ranged143.lua / ogryn_thumper_p1_m3__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3059 | `ogryn_thumper_p1_m3` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3060 | `ogryn_thumper_p1_m3` | routing | `test_native_ranged143.lua / ogryn_thumper_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3061 | `ogryn_thumper_p1_m3` | existing_owner | `test_native_ranged143.lua / ogryn_thumper_p1_m3__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3062 | `ogryn_thumper_p1_m3` | manual_lmb_priority | `test_native_ranged143.lua / ogryn_thumper_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3063 | `ogryn_thumper_p1_m3` | hard_override | `test_native_ranged143.lua / ogryn_thumper_p1_m3__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3064 | `ogryn_thumper_p1_m3` | target_switch | `test_production143.lua / native_matrix_ranged_ogryn_thumper_p1_m3_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3065 | `ogryn_thumper_p1_m3` | side_rear | `test_production143.lua / native_matrix_ranged_ogryn_thumper_p1_m3_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3066 | `ogryn_thumper_p1_m3` | native_ray_lost | `test_native_ranged143.lua / ogryn_thumper_p1_m3__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3067 | `ogryn_thumper_p1_m3` | empty_ammo | `test_native_ranged143.lua / ogryn_thumper_p1_m3__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3068 | `ogryn_thumper_p1_m3` | native_generation | `test_native_ranged143.lua / ogryn_thumper_p1_m3__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3069 | `ogryn_thumper_p1_m3` | terminal | `test_native_ranged143.lua / ogryn_thumper_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3070 | `ogryn_thumper_p1_m3` | trigger_disable | `test_native_ranged143.lua / ogryn_thumper_p1_m3__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3071 | `shotgun_p1_m1` | idle | `test_native_ranged143.lua / shotgun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3072 | `shotgun_p1_m1` | ready | `test_native_ranged143.lua / shotgun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3073 | `shotgun_p1_m1` | native_primary_start | `test_native_ranged143.lua / shotgun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3074 | `shotgun_p1_m1` | native_auto | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3075 | `shotgun_p1_m1` | native_single | `test_native_ranged143.lua / shotgun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3076 | `shotgun_p1_m1` | native_burst | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3077 | `shotgun_p1_m1` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3078 | `shotgun_p1_m1` | ads | `test_native_ranged143.lua / shotgun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3079 | `shotgun_p1_m1` | mode_transition | `test_native_ranged143.lua / shotgun_p1_m1__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3080 | `shotgun_p1_m1` | special | `test_native_ranged143.lua / shotgun_p1_m1__responsive_special_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3081 | `shotgun_p1_m1` | resource_depletion | `test_native_ranged143.lua / shotgun_p1_m1__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3082 | `shotgun_p1_m1` | reload | `test_native_ranged143.lua / shotgun_p1_m1__responsive_reload_fire` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3083 | `shotgun_p1_m1` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3084 | `shotgun_p1_m1` | routing | `test_native_ranged143.lua / shotgun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3085 | `shotgun_p1_m1` | existing_owner | `test_native_ranged143.lua / shotgun_p1_m1__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3086 | `shotgun_p1_m1` | manual_lmb_priority | `test_native_ranged143.lua / shotgun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3087 | `shotgun_p1_m1` | hard_override | `test_native_ranged143.lua / shotgun_p1_m1__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3088 | `shotgun_p1_m1` | target_switch | `test_production143.lua / native_matrix_ranged_shotgun_p1_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3089 | `shotgun_p1_m1` | side_rear | `test_production143.lua / native_matrix_ranged_shotgun_p1_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3090 | `shotgun_p1_m1` | native_ray_lost | `test_native_ranged143.lua / shotgun_p1_m1__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3091 | `shotgun_p1_m1` | empty_ammo | `test_native_ranged143.lua / shotgun_p1_m1__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3092 | `shotgun_p1_m1` | native_generation | `test_native_ranged143.lua / shotgun_p1_m1__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3093 | `shotgun_p1_m1` | terminal | `test_native_ranged143.lua / shotgun_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3094 | `shotgun_p1_m1` | trigger_disable | `test_native_ranged143.lua / shotgun_p1_m1__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3095 | `shotgun_p1_m2` | idle | `test_native_ranged143.lua / shotgun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3096 | `shotgun_p1_m2` | ready | `test_native_ranged143.lua / shotgun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3097 | `shotgun_p1_m2` | native_primary_start | `test_native_ranged143.lua / shotgun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3098 | `shotgun_p1_m2` | native_auto | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3099 | `shotgun_p1_m2` | native_single | `test_native_ranged143.lua / shotgun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3100 | `shotgun_p1_m2` | native_burst | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3101 | `shotgun_p1_m2` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3102 | `shotgun_p1_m2` | ads | `test_native_ranged143.lua / shotgun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3103 | `shotgun_p1_m2` | mode_transition | `test_native_ranged143.lua / shotgun_p1_m2__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3104 | `shotgun_p1_m2` | special | `test_native_ranged143.lua / shotgun_p1_m2__responsive_special_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3105 | `shotgun_p1_m2` | resource_depletion | `test_native_ranged143.lua / shotgun_p1_m2__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3106 | `shotgun_p1_m2` | reload | `test_native_ranged143.lua / shotgun_p1_m2__responsive_reload_fire` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3107 | `shotgun_p1_m2` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3108 | `shotgun_p1_m2` | routing | `test_native_ranged143.lua / shotgun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3109 | `shotgun_p1_m2` | existing_owner | `test_native_ranged143.lua / shotgun_p1_m2__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3110 | `shotgun_p1_m2` | manual_lmb_priority | `test_native_ranged143.lua / shotgun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3111 | `shotgun_p1_m2` | hard_override | `test_native_ranged143.lua / shotgun_p1_m2__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3112 | `shotgun_p1_m2` | target_switch | `test_production143.lua / native_matrix_ranged_shotgun_p1_m2_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3113 | `shotgun_p1_m2` | side_rear | `test_production143.lua / native_matrix_ranged_shotgun_p1_m2_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3114 | `shotgun_p1_m2` | native_ray_lost | `test_native_ranged143.lua / shotgun_p1_m2__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3115 | `shotgun_p1_m2` | empty_ammo | `test_native_ranged143.lua / shotgun_p1_m2__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3116 | `shotgun_p1_m2` | native_generation | `test_native_ranged143.lua / shotgun_p1_m2__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3117 | `shotgun_p1_m2` | terminal | `test_native_ranged143.lua / shotgun_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3118 | `shotgun_p1_m2` | trigger_disable | `test_native_ranged143.lua / shotgun_p1_m2__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3119 | `shotgun_p1_m3` | idle | `test_native_ranged143.lua / shotgun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3120 | `shotgun_p1_m3` | ready | `test_native_ranged143.lua / shotgun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3121 | `shotgun_p1_m3` | native_primary_start | `test_native_ranged143.lua / shotgun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3122 | `shotgun_p1_m3` | native_auto | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3123 | `shotgun_p1_m3` | native_single | `test_native_ranged143.lua / shotgun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3124 | `shotgun_p1_m3` | native_burst | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3125 | `shotgun_p1_m3` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3126 | `shotgun_p1_m3` | ads | `test_native_ranged143.lua / shotgun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3127 | `shotgun_p1_m3` | mode_transition | `test_native_ranged143.lua / shotgun_p1_m3__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3128 | `shotgun_p1_m3` | special | `test_native_ranged143.lua / shotgun_p1_m3__responsive_special_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3129 | `shotgun_p1_m3` | resource_depletion | `test_native_ranged143.lua / shotgun_p1_m3__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3130 | `shotgun_p1_m3` | reload | `test_native_ranged143.lua / shotgun_p1_m3__responsive_reload_fire` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3131 | `shotgun_p1_m3` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3132 | `shotgun_p1_m3` | routing | `test_native_ranged143.lua / shotgun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3133 | `shotgun_p1_m3` | existing_owner | `test_native_ranged143.lua / shotgun_p1_m3__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3134 | `shotgun_p1_m3` | manual_lmb_priority | `test_native_ranged143.lua / shotgun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3135 | `shotgun_p1_m3` | hard_override | `test_native_ranged143.lua / shotgun_p1_m3__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3136 | `shotgun_p1_m3` | target_switch | `test_production143.lua / native_matrix_ranged_shotgun_p1_m3_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3137 | `shotgun_p1_m3` | side_rear | `test_production143.lua / native_matrix_ranged_shotgun_p1_m3_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3138 | `shotgun_p1_m3` | native_ray_lost | `test_native_ranged143.lua / shotgun_p1_m3__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3139 | `shotgun_p1_m3` | empty_ammo | `test_native_ranged143.lua / shotgun_p1_m3__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3140 | `shotgun_p1_m3` | native_generation | `test_native_ranged143.lua / shotgun_p1_m3__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3141 | `shotgun_p1_m3` | terminal | `test_native_ranged143.lua / shotgun_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3142 | `shotgun_p1_m3` | trigger_disable | `test_native_ranged143.lua / shotgun_p1_m3__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3143 | `shotgun_p2_m1` | idle | `test_native_ranged143.lua / shotgun_p2_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3144 | `shotgun_p2_m1` | ready | `test_native_ranged143.lua / shotgun_p2_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3145 | `shotgun_p2_m1` | native_primary_start | `test_native_ranged143.lua / shotgun_p2_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3146 | `shotgun_p2_m1` | native_auto | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3147 | `shotgun_p2_m1` | native_single | `test_native_ranged143.lua / shotgun_p2_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3148 | `shotgun_p2_m1` | native_burst | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3149 | `shotgun_p2_m1` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3150 | `shotgun_p2_m1` | ads | `test_native_ranged143.lua / shotgun_p2_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3151 | `shotgun_p2_m1` | mode_transition | `test_native_ranged143.lua / shotgun_p2_m1__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3152 | `shotgun_p2_m1` | special | `test_native_ranged143.lua / shotgun_p2_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3153 | `shotgun_p2_m1` | resource_depletion | `test_native_ranged143.lua / shotgun_p2_m1__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3154 | `shotgun_p2_m1` | reload | `test_native_ranged143.lua / shotgun_p2_m1__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3155 | `shotgun_p2_m1` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3156 | `shotgun_p2_m1` | routing | `test_native_ranged143.lua / shotgun_p2_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3157 | `shotgun_p2_m1` | existing_owner | `test_native_ranged143.lua / shotgun_p2_m1__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3158 | `shotgun_p2_m1` | manual_lmb_priority | `test_native_ranged143.lua / shotgun_p2_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3159 | `shotgun_p2_m1` | hard_override | `test_native_ranged143.lua / shotgun_p2_m1__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3160 | `shotgun_p2_m1` | target_switch | `test_production143.lua / native_matrix_ranged_shotgun_p2_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3161 | `shotgun_p2_m1` | side_rear | `test_production143.lua / native_matrix_ranged_shotgun_p2_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3162 | `shotgun_p2_m1` | native_ray_lost | `test_native_ranged143.lua / shotgun_p2_m1__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3163 | `shotgun_p2_m1` | empty_ammo | `test_native_ranged143.lua / shotgun_p2_m1__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3164 | `shotgun_p2_m1` | native_generation | `test_native_ranged143.lua / shotgun_p2_m1__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3165 | `shotgun_p2_m1` | terminal | `test_native_ranged143.lua / shotgun_p2_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3166 | `shotgun_p2_m1` | trigger_disable | `test_native_ranged143.lua / shotgun_p2_m1__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3167 | `shotgun_p2_m3` | idle | `test_native_ranged143.lua / shotgun_p2_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3168 | `shotgun_p2_m3` | ready | `test_native_ranged143.lua / shotgun_p2_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3169 | `shotgun_p2_m3` | native_primary_start | `test_native_ranged143.lua / shotgun_p2_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3170 | `shotgun_p2_m3` | native_auto | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3171 | `shotgun_p2_m3` | native_single | `test_native_ranged143.lua / shotgun_p2_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3172 | `shotgun_p2_m3` | native_burst | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3173 | `shotgun_p2_m3` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3174 | `shotgun_p2_m3` | ads | `test_native_ranged143.lua / shotgun_p2_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3175 | `shotgun_p2_m3` | mode_transition | `test_native_ranged143.lua / shotgun_p2_m3__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3176 | `shotgun_p2_m3` | special | `test_native_ranged143.lua / shotgun_p2_m3__responsive_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3177 | `shotgun_p2_m3` | resource_depletion | `test_native_ranged143.lua / shotgun_p2_m3__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3178 | `shotgun_p2_m3` | reload | `test_native_ranged143.lua / shotgun_p2_m3__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3179 | `shotgun_p2_m3` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3180 | `shotgun_p2_m3` | routing | `test_native_ranged143.lua / shotgun_p2_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3181 | `shotgun_p2_m3` | existing_owner | `test_native_ranged143.lua / shotgun_p2_m3__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3182 | `shotgun_p2_m3` | manual_lmb_priority | `test_native_ranged143.lua / shotgun_p2_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3183 | `shotgun_p2_m3` | hard_override | `test_native_ranged143.lua / shotgun_p2_m3__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3184 | `shotgun_p2_m3` | target_switch | `test_production143.lua / native_matrix_ranged_shotgun_p2_m3_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3185 | `shotgun_p2_m3` | side_rear | `test_production143.lua / native_matrix_ranged_shotgun_p2_m3_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3186 | `shotgun_p2_m3` | native_ray_lost | `test_native_ranged143.lua / shotgun_p2_m3__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3187 | `shotgun_p2_m3` | empty_ammo | `test_native_ranged143.lua / shotgun_p2_m3__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3188 | `shotgun_p2_m3` | native_generation | `test_native_ranged143.lua / shotgun_p2_m3__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3189 | `shotgun_p2_m3` | terminal | `test_native_ranged143.lua / shotgun_p2_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3190 | `shotgun_p2_m3` | trigger_disable | `test_native_ranged143.lua / shotgun_p2_m3__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3191 | `shotgun_p3_m1` | idle | `test_native_ranged143.lua / shotgun_p3_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3192 | `shotgun_p3_m1` | ready | `test_native_ranged143.lua / shotgun_p3_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3193 | `shotgun_p3_m1` | native_primary_start | `test_native_ranged143.lua / shotgun_p3_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3194 | `shotgun_p3_m1` | native_auto | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3195 | `shotgun_p3_m1` | native_single | `test_native_ranged143.lua / shotgun_p3_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3196 | `shotgun_p3_m1` | native_burst | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3197 | `shotgun_p3_m1` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3198 | `shotgun_p3_m1` | ads | `test_native_ranged143.lua / shotgun_p3_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3199 | `shotgun_p3_m1` | mode_transition | `test_native_ranged143.lua / shotgun_p3_m1__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3200 | `shotgun_p3_m1` | special | `test_native_ranged143.lua / shotgun_p3_m1__responsive_special_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3201 | `shotgun_p3_m1` | resource_depletion | `test_native_ranged143.lua / shotgun_p3_m1__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3202 | `shotgun_p3_m1` | reload | `test_native_ranged143.lua / shotgun_p3_m1__responsive_reload_fire` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3203 | `shotgun_p3_m1` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3204 | `shotgun_p3_m1` | routing | `test_native_ranged143.lua / shotgun_p3_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3205 | `shotgun_p3_m1` | existing_owner | `test_native_ranged143.lua / shotgun_p3_m1__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3206 | `shotgun_p3_m1` | manual_lmb_priority | `test_native_ranged143.lua / shotgun_p3_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3207 | `shotgun_p3_m1` | hard_override | `test_native_ranged143.lua / shotgun_p3_m1__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3208 | `shotgun_p3_m1` | target_switch | `test_production143.lua / native_matrix_ranged_shotgun_p3_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3209 | `shotgun_p3_m1` | side_rear | `test_production143.lua / native_matrix_ranged_shotgun_p3_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3210 | `shotgun_p3_m1` | native_ray_lost | `test_native_ranged143.lua / shotgun_p3_m1__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3211 | `shotgun_p3_m1` | empty_ammo | `test_native_ranged143.lua / shotgun_p3_m1__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3212 | `shotgun_p3_m1` | native_generation | `test_native_ranged143.lua / shotgun_p3_m1__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3213 | `shotgun_p3_m1` | terminal | `test_native_ranged143.lua / shotgun_p3_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3214 | `shotgun_p3_m1` | trigger_disable | `test_native_ranged143.lua / shotgun_p3_m1__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3215 | `shotgun_p4_m1` | idle | `test_native_ranged143.lua / shotgun_p4_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3216 | `shotgun_p4_m1` | ready | `test_native_ranged143.lua / shotgun_p4_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3217 | `shotgun_p4_m1` | native_primary_start | `test_native_ranged143.lua / shotgun_p4_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3218 | `shotgun_p4_m1` | native_auto | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3219 | `shotgun_p4_m1` | native_single | `test_native_ranged143.lua / shotgun_p4_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3220 | `shotgun_p4_m1` | native_burst | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3221 | `shotgun_p4_m1` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3222 | `shotgun_p4_m1` | ads | `test_native_ranged143.lua / shotgun_p4_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3223 | `shotgun_p4_m1` | mode_transition | `test_native_ranged143.lua / shotgun_p4_m1__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3224 | `shotgun_p4_m1` | special | `test_native_ranged143.lua / shotgun_p4_m1__responsive_special_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3225 | `shotgun_p4_m1` | resource_depletion | `test_native_ranged143.lua / shotgun_p4_m1__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3226 | `shotgun_p4_m1` | reload | `test_native_ranged143.lua / shotgun_p4_m1__responsive_reload_fire` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3227 | `shotgun_p4_m1` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3228 | `shotgun_p4_m1` | routing | `test_native_ranged143.lua / shotgun_p4_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3229 | `shotgun_p4_m1` | existing_owner | `test_native_ranged143.lua / shotgun_p4_m1__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3230 | `shotgun_p4_m1` | manual_lmb_priority | `test_native_ranged143.lua / shotgun_p4_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3231 | `shotgun_p4_m1` | hard_override | `test_native_ranged143.lua / shotgun_p4_m1__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3232 | `shotgun_p4_m1` | target_switch | `test_production143.lua / native_matrix_ranged_shotgun_p4_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3233 | `shotgun_p4_m1` | side_rear | `test_production143.lua / native_matrix_ranged_shotgun_p4_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3234 | `shotgun_p4_m1` | native_ray_lost | `test_native_ranged143.lua / shotgun_p4_m1__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3235 | `shotgun_p4_m1` | empty_ammo | `test_native_ranged143.lua / shotgun_p4_m1__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3236 | `shotgun_p4_m1` | native_generation | `test_native_ranged143.lua / shotgun_p4_m1__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3237 | `shotgun_p4_m1` | terminal | `test_native_ranged143.lua / shotgun_p4_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3238 | `shotgun_p4_m1` | trigger_disable | `test_native_ranged143.lua / shotgun_p4_m1__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3239 | `shotgun_p4_m2` | idle | `test_native_ranged143.lua / shotgun_p4_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3240 | `shotgun_p4_m2` | ready | `test_native_ranged143.lua / shotgun_p4_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3241 | `shotgun_p4_m2` | native_primary_start | `test_native_ranged143.lua / shotgun_p4_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3242 | `shotgun_p4_m2` | native_auto | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3243 | `shotgun_p4_m2` | native_single | `test_native_ranged143.lua / shotgun_p4_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3244 | `shotgun_p4_m2` | native_burst | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3245 | `shotgun_p4_m2` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3246 | `shotgun_p4_m2` | ads | `test_native_ranged143.lua / shotgun_p4_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3247 | `shotgun_p4_m2` | mode_transition | `test_native_ranged143.lua / shotgun_p4_m2__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3248 | `shotgun_p4_m2` | special | `test_native_ranged143.lua / shotgun_p4_m2__responsive_special_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3249 | `shotgun_p4_m2` | resource_depletion | `test_native_ranged143.lua / shotgun_p4_m2__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3250 | `shotgun_p4_m2` | reload | `test_native_ranged143.lua / shotgun_p4_m2__responsive_reload_fire` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3251 | `shotgun_p4_m2` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3252 | `shotgun_p4_m2` | routing | `test_native_ranged143.lua / shotgun_p4_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3253 | `shotgun_p4_m2` | existing_owner | `test_native_ranged143.lua / shotgun_p4_m2__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3254 | `shotgun_p4_m2` | manual_lmb_priority | `test_native_ranged143.lua / shotgun_p4_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3255 | `shotgun_p4_m2` | hard_override | `test_native_ranged143.lua / shotgun_p4_m2__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3256 | `shotgun_p4_m2` | target_switch | `test_production143.lua / native_matrix_ranged_shotgun_p4_m2_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3257 | `shotgun_p4_m2` | side_rear | `test_production143.lua / native_matrix_ranged_shotgun_p4_m2_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3258 | `shotgun_p4_m2` | native_ray_lost | `test_native_ranged143.lua / shotgun_p4_m2__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3259 | `shotgun_p4_m2` | empty_ammo | `test_native_ranged143.lua / shotgun_p4_m2__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3260 | `shotgun_p4_m2` | native_generation | `test_native_ranged143.lua / shotgun_p4_m2__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3261 | `shotgun_p4_m2` | terminal | `test_native_ranged143.lua / shotgun_p4_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3262 | `shotgun_p4_m2` | trigger_disable | `test_native_ranged143.lua / shotgun_p4_m2__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3263 | `shotpistol_shield_p1_m1` | idle | `test_native_ranged143.lua / shotpistol_shield_p1_m1__responsive_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3264 | `shotpistol_shield_p1_m1` | ready | `test_native_ranged143.lua / shotpistol_shield_p1_m1__responsive_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3265 | `shotpistol_shield_p1_m1` | native_primary_start | `test_native_ranged143.lua / shotpistol_shield_p1_m1__responsive_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3266 | `shotpistol_shield_p1_m1` | native_auto | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3267 | `shotpistol_shield_p1_m1` | native_single | `test_native_ranged143.lua / shotpistol_shield_p1_m1__responsive_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3268 | `shotpistol_shield_p1_m1` | native_burst | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3269 | `shotpistol_shield_p1_m1` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3270 | `shotpistol_shield_p1_m1` | ads | `test_native_ranged143.lua / shotpistol_shield_p1_m1__responsive_mode_transition` | REMAP_TO_EXISTING_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3271 | `shotpistol_shield_p1_m1` | mode_transition | `test_native_ranged143.lua / shotpistol_shield_p1_m1__responsive_mode_transition` | REMAP_TO_EXISTING_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3272 | `shotpistol_shield_p1_m1` | special | `test_native_ranged143.lua / shotpistol_shield_p1_m1__responsive_special_hold_sweep` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3273 | `shotpistol_shield_p1_m1` | resource_depletion | `test_native_ranged143.lua / shotpistol_shield_p1_m1__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3274 | `shotpistol_shield_p1_m1` | reload | `test_native_ranged143.lua / shotpistol_shield_p1_m1__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3275 | `shotpistol_shield_p1_m1` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3276 | `shotpistol_shield_p1_m1` | routing | `test_native_ranged143.lua / shotpistol_shield_p1_m1__responsive_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3277 | `shotpistol_shield_p1_m1` | existing_owner | `test_native_ranged143.lua / shotpistol_shield_p1_m1__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3278 | `shotpistol_shield_p1_m1` | manual_lmb_priority | `test_native_ranged143.lua / shotpistol_shield_p1_m1__responsive_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3279 | `shotpistol_shield_p1_m1` | hard_override | `test_native_ranged143.lua / shotpistol_shield_p1_m1__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3280 | `shotpistol_shield_p1_m1` | target_switch | `test_production143.lua / native_matrix_ranged_shotpistol_shield_p1_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3281 | `shotpistol_shield_p1_m1` | side_rear | `test_production143.lua / native_matrix_ranged_shotpistol_shield_p1_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3282 | `shotpistol_shield_p1_m1` | native_ray_lost | `test_native_ranged143.lua / shotpistol_shield_p1_m1__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3283 | `shotpistol_shield_p1_m1` | empty_ammo | `test_native_ranged143.lua / shotpistol_shield_p1_m1__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3284 | `shotpistol_shield_p1_m1` | native_generation | `test_native_ranged143.lua / shotpistol_shield_p1_m1__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3285 | `shotpistol_shield_p1_m1` | terminal | `test_native_ranged143.lua / shotpistol_shield_p1_m1__responsive_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3286 | `shotpistol_shield_p1_m1` | trigger_disable | `test_native_ranged143.lua / shotpistol_shield_p1_m1__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3287 | `stubrevolver_p1_m1` | idle | `test_native_ranged143.lua / stubrevolver_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3288 | `stubrevolver_p1_m1` | ready | `test_native_ranged143.lua / stubrevolver_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3289 | `stubrevolver_p1_m1` | native_primary_start | `test_native_ranged143.lua / stubrevolver_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3290 | `stubrevolver_p1_m1` | native_auto | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3291 | `stubrevolver_p1_m1` | native_single | `test_native_ranged143.lua / stubrevolver_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3292 | `stubrevolver_p1_m1` | native_burst | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3293 | `stubrevolver_p1_m1` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3294 | `stubrevolver_p1_m1` | ads | `test_native_ranged143.lua / stubrevolver_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3295 | `stubrevolver_p1_m1` | mode_transition | `test_native_ranged143.lua / stubrevolver_p1_m1__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3296 | `stubrevolver_p1_m1` | special | `test_native_ranged143.lua / stubrevolver_p1_m1__responsive_special_sweep` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3297 | `stubrevolver_p1_m1` | resource_depletion | `test_native_ranged143.lua / stubrevolver_p1_m1__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3298 | `stubrevolver_p1_m1` | reload | `test_native_ranged143.lua / stubrevolver_p1_m1__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3299 | `stubrevolver_p1_m1` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3300 | `stubrevolver_p1_m1` | routing | `test_native_ranged143.lua / stubrevolver_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3301 | `stubrevolver_p1_m1` | existing_owner | `test_native_ranged143.lua / stubrevolver_p1_m1__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3302 | `stubrevolver_p1_m1` | manual_lmb_priority | `test_native_ranged143.lua / stubrevolver_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3303 | `stubrevolver_p1_m1` | hard_override | `test_native_ranged143.lua / stubrevolver_p1_m1__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3304 | `stubrevolver_p1_m1` | target_switch | `test_production143.lua / native_matrix_ranged_stubrevolver_p1_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3305 | `stubrevolver_p1_m1` | side_rear | `test_production143.lua / native_matrix_ranged_stubrevolver_p1_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3306 | `stubrevolver_p1_m1` | native_ray_lost | `test_native_ranged143.lua / stubrevolver_p1_m1__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3307 | `stubrevolver_p1_m1` | empty_ammo | `test_native_ranged143.lua / stubrevolver_p1_m1__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3308 | `stubrevolver_p1_m1` | native_generation | `test_native_ranged143.lua / stubrevolver_p1_m1__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3309 | `stubrevolver_p1_m1` | terminal | `test_native_ranged143.lua / stubrevolver_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3310 | `stubrevolver_p1_m1` | trigger_disable | `test_native_ranged143.lua / stubrevolver_p1_m1__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3311 | `stubrevolver_p1_m2` | idle | `test_native_ranged143.lua / stubrevolver_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3312 | `stubrevolver_p1_m2` | ready | `test_native_ranged143.lua / stubrevolver_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3313 | `stubrevolver_p1_m2` | native_primary_start | `test_native_ranged143.lua / stubrevolver_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3314 | `stubrevolver_p1_m2` | native_auto | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3315 | `stubrevolver_p1_m2` | native_single | `test_native_ranged143.lua / stubrevolver_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3316 | `stubrevolver_p1_m2` | native_burst | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3317 | `stubrevolver_p1_m2` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3318 | `stubrevolver_p1_m2` | ads | `test_native_ranged143.lua / stubrevolver_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3319 | `stubrevolver_p1_m2` | mode_transition | `test_native_ranged143.lua / stubrevolver_p1_m2__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3320 | `stubrevolver_p1_m2` | special | `test_native_ranged143.lua / stubrevolver_p1_m2__responsive_special_sweep` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3321 | `stubrevolver_p1_m2` | resource_depletion | `test_native_ranged143.lua / stubrevolver_p1_m2__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3322 | `stubrevolver_p1_m2` | reload | `test_native_ranged143.lua / stubrevolver_p1_m2__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3323 | `stubrevolver_p1_m2` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3324 | `stubrevolver_p1_m2` | routing | `test_native_ranged143.lua / stubrevolver_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3325 | `stubrevolver_p1_m2` | existing_owner | `test_native_ranged143.lua / stubrevolver_p1_m2__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3326 | `stubrevolver_p1_m2` | manual_lmb_priority | `test_native_ranged143.lua / stubrevolver_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3327 | `stubrevolver_p1_m2` | hard_override | `test_native_ranged143.lua / stubrevolver_p1_m2__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3328 | `stubrevolver_p1_m2` | target_switch | `test_production143.lua / native_matrix_ranged_stubrevolver_p1_m2_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3329 | `stubrevolver_p1_m2` | side_rear | `test_production143.lua / native_matrix_ranged_stubrevolver_p1_m2_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3330 | `stubrevolver_p1_m2` | native_ray_lost | `test_native_ranged143.lua / stubrevolver_p1_m2__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3331 | `stubrevolver_p1_m2` | empty_ammo | `test_native_ranged143.lua / stubrevolver_p1_m2__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3332 | `stubrevolver_p1_m2` | native_generation | `test_native_ranged143.lua / stubrevolver_p1_m2__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3333 | `stubrevolver_p1_m2` | terminal | `test_native_ranged143.lua / stubrevolver_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3334 | `stubrevolver_p1_m2` | trigger_disable | `test_native_ranged143.lua / stubrevolver_p1_m2__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3335 | `needlepistol_p1_m1` | idle | `test_native_ranged143.lua / needlepistol_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3336 | `needlepistol_p1_m1` | ready | `test_native_ranged143.lua / needlepistol_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3337 | `needlepistol_p1_m1` | native_primary_start | `test_native_ranged143.lua / needlepistol_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3338 | `needlepistol_p1_m1` | native_auto | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3339 | `needlepistol_p1_m1` | native_single | `test_native_ranged143.lua / needlepistol_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3340 | `needlepistol_p1_m1` | native_burst | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3341 | `needlepistol_p1_m1` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3342 | `needlepistol_p1_m1` | ads | `test_native_ranged143.lua / needlepistol_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3343 | `needlepistol_p1_m1` | mode_transition | `test_native_ranged143.lua / needlepistol_p1_m1__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3344 | `needlepistol_p1_m1` | special | `test_native_ranged143.lua / needlepistol_p1_m1__responsive_special_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3345 | `needlepistol_p1_m1` | resource_depletion | `test_native_ranged143.lua / needlepistol_p1_m1__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3346 | `needlepistol_p1_m1` | reload | `test_native_ranged143.lua / needlepistol_p1_m1__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3347 | `needlepistol_p1_m1` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3348 | `needlepistol_p1_m1` | routing | `test_native_ranged143.lua / needlepistol_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3349 | `needlepistol_p1_m1` | existing_owner | `test_native_ranged143.lua / needlepistol_p1_m1__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3350 | `needlepistol_p1_m1` | manual_lmb_priority | `test_native_ranged143.lua / needlepistol_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3351 | `needlepistol_p1_m1` | hard_override | `test_native_ranged143.lua / needlepistol_p1_m1__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3352 | `needlepistol_p1_m1` | target_switch | `test_production143.lua / native_matrix_ranged_needlepistol_p1_m1_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3353 | `needlepistol_p1_m1` | side_rear | `test_production143.lua / native_matrix_ranged_needlepistol_p1_m1_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3354 | `needlepistol_p1_m1` | native_ray_lost | `test_native_ranged143.lua / needlepistol_p1_m1__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3355 | `needlepistol_p1_m1` | empty_ammo | `test_native_ranged143.lua / needlepistol_p1_m1__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3356 | `needlepistol_p1_m1` | native_generation | `test_native_ranged143.lua / needlepistol_p1_m1__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3357 | `needlepistol_p1_m1` | terminal | `test_native_ranged143.lua / needlepistol_p1_m1__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3358 | `needlepistol_p1_m1` | trigger_disable | `test_native_ranged143.lua / needlepistol_p1_m1__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3359 | `needlepistol_p1_m2` | idle | `test_native_ranged143.lua / needlepistol_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3360 | `needlepistol_p1_m2` | ready | `test_native_ranged143.lua / needlepistol_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3361 | `needlepistol_p1_m2` | native_primary_start | `test_native_ranged143.lua / needlepistol_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3362 | `needlepistol_p1_m2` | native_auto | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3363 | `needlepistol_p1_m2` | native_single | `test_native_ranged143.lua / needlepistol_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3364 | `needlepistol_p1_m2` | native_burst | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3365 | `needlepistol_p1_m2` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3366 | `needlepistol_p1_m2` | ads | `test_native_ranged143.lua / needlepistol_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3367 | `needlepistol_p1_m2` | mode_transition | `test_native_ranged143.lua / needlepistol_p1_m2__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3368 | `needlepistol_p1_m2` | special | `test_native_ranged143.lua / needlepistol_p1_m2__responsive_special_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3369 | `needlepistol_p1_m2` | resource_depletion | `test_native_ranged143.lua / needlepistol_p1_m2__responsive_resource_depletion` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3370 | `needlepistol_p1_m2` | reload | `test_native_ranged143.lua / needlepistol_p1_m2__responsive_reload_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3371 | `needlepistol_p1_m2` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3372 | `needlepistol_p1_m2` | routing | `test_native_ranged143.lua / needlepistol_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3373 | `needlepistol_p1_m2` | existing_owner | `test_native_ranged143.lua / needlepistol_p1_m2__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3374 | `needlepistol_p1_m2` | manual_lmb_priority | `test_native_ranged143.lua / needlepistol_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3375 | `needlepistol_p1_m2` | hard_override | `test_native_ranged143.lua / needlepistol_p1_m2__responsive_hard_override` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3376 | `needlepistol_p1_m2` | target_switch | `test_production143.lua / native_matrix_ranged_needlepistol_p1_m2_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3377 | `needlepistol_p1_m2` | side_rear | `test_production143.lua / native_matrix_ranged_needlepistol_p1_m2_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3378 | `needlepistol_p1_m2` | native_ray_lost | `test_native_ranged143.lua / needlepistol_p1_m2__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3379 | `needlepistol_p1_m2` | empty_ammo | `test_native_ranged143.lua / needlepistol_p1_m2__responsive_empty_ammo` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3380 | `needlepistol_p1_m2` | native_generation | `test_native_ranged143.lua / needlepistol_p1_m2__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3381 | `needlepistol_p1_m2` | terminal | `test_native_ranged143.lua / needlepistol_p1_m2__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3382 | `needlepistol_p1_m2` | trigger_disable | `test_native_ranged143.lua / needlepistol_p1_m2__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3383 | `needlepistol_p1_m3` | idle | `test_native_ranged143.lua / needlepistol_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3384 | `needlepistol_p1_m3` | ready | `test_native_ranged143.lua / needlepistol_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3385 | `needlepistol_p1_m3` | native_primary_start | `test_native_ranged143.lua / needlepistol_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3386 | `needlepistol_p1_m3` | native_auto | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3387 | `needlepistol_p1_m3` | native_single | `test_native_ranged143.lua / needlepistol_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3388 | `needlepistol_p1_m3` | native_burst | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3389 | `needlepistol_p1_m3` | charge_release | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3390 | `needlepistol_p1_m3` | ads | `test_native_ranged143.lua / needlepistol_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3391 | `needlepistol_p1_m3` | mode_transition | `test_native_ranged143.lua / needlepistol_p1_m3__responsive_mode_transition` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3392 | `needlepistol_p1_m3` | special | `test_native_ranged143.lua / needlepistol_p1_m3__responsive_special_lifecycle` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3393 | `needlepistol_p1_m3` | resource_depletion | `test_native_ranged143.lua / needlepistol_p1_m3__responsive_resource_depletion` | EXACT_REGISTRATION_REQUIRED |
| 3394 | `needlepistol_p1_m3` | reload | `test_native_ranged143.lua / needlepistol_p1_m3__responsive_reload_lifecycle` | EXACT_REGISTRATION_REQUIRED |
| 3395 | `needlepistol_p1_m3` | vent | `Native absence witness required` | NATIVE_ABSENCE_REQUIRES_AUTHENTICATED_PROOF |
| 3396 | `needlepistol_p1_m3` | routing | `test_native_ranged143.lua / needlepistol_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3397 | `needlepistol_p1_m3` | existing_owner | `test_native_ranged143.lua / needlepistol_p1_m3__responsive_existing_owner` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3398 | `needlepistol_p1_m3` | manual_lmb_priority | `test_native_ranged143.lua / needlepistol_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3399 | `needlepistol_p1_m3` | hard_override | `test_native_ranged143.lua / needlepistol_p1_m3__responsive_hard_override` | EXACT_REGISTRATION_REQUIRED |
| 3400 | `needlepistol_p1_m3` | target_switch | `test_production143.lua / native_matrix_ranged_needlepistol_p1_m3_target_switch` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3401 | `needlepistol_p1_m3` | side_rear | `test_production143.lua / native_matrix_ranged_needlepistol_p1_m3_side_rear` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3402 | `needlepistol_p1_m3` | native_ray_lost | `test_native_ranged143.lua / needlepistol_p1_m3__responsive_active_pending_ray_lost` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3403 | `needlepistol_p1_m3` | empty_ammo | `test_native_ranged143.lua / needlepistol_p1_m3__responsive_empty_ammo` | EXACT_REGISTRATION_REQUIRED |
| 3404 | `needlepistol_p1_m3` | native_generation | `test_native_ranged143.lua / needlepistol_p1_m3__responsive_native_generation` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3405 | `needlepistol_p1_m3` | terminal | `test_native_ranged143.lua / needlepistol_p1_m3__responsive_ads_initial_conflict` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |
| 3406 | `needlepistol_p1_m3` | trigger_disable | `test_native_ranged143.lua / needlepistol_p1_m3__responsive_active_pending_trigger_disable` | ORIGINAL_REGISTERED_CASE_REQUIRES_EXACT_FIELD_PROOF |

### Historical fire observations (all original ordinals retained)

Each row below retains its historical scenario, native action, configuration identity, family/cadence/special and required occurrence cardinality; full old run/source/harness/context/start/terminal fields remain in the JSON. Current evidence must match the exact current candidate and be consumed once, not use old times as equality keys.

| CSV data ordinal | Identity | Scenario | Action | Config/index | Family / cadence / special | Occurrence | Registered |
|---:|---|---|---|---|---|---|---|
| 626 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_root` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/6 | True |
| 627 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_root` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/6 | True |
| 628 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_root` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/6 | True |
| 629 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/6 | True |
| 630 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/6 | True |
| 631 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/6 | True |
| 632 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/6 | True |
| 633 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/6 | True |
| 634 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/6 | True |
| 635 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/6 | True |
| 636 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/6 | True |
| 637 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/6 | True |
| 638 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 1/6 | True |
| 639 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 2/6 | True |
| 640 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 3/6 | True |
| 641 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 1/6 | True |
| 642 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 2/6 | True |
| 643 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 3/6 | True |
| 644 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/2 | True |
| 645 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/6 | True |
| 646 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/6 | True |
| 647 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/6 | True |
| 648 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/6 | True |
| 649 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/6 | True |
| 650 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/6 | True |
| 651 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/6 | True |
| 652 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/6 | True |
| 653 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/6 | True |
| 654 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/6 | True |
| 655 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/6 | True |
| 656 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/6 | True |
| 1028 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/6 | True |
| 1029 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/6 | True |
| 1030 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/6 | True |
| 1031 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 1/4 | True |
| 1032 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 2/4 | True |
| 1766 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_root` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/6 | True |
| 1767 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_root` | `action_shoot_hip` | 1/1 | pellets/burst/false | 5/6 | True |
| 1768 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_root` | `action_shoot_hip` | 1/1 | pellets/burst/false | 6/6 | True |
| 1769 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/6 | True |
| 1770 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/burst/false | 5/6 | True |
| 1771 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/burst/false | 6/6 | True |
| 1772 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/6 | True |
| 1773 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 5/6 | True |
| 1774 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 6/6 | True |
| 1775 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/6 | True |
| 1776 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 5/6 | True |
| 1777 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 6/6 | True |
| 1778 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 4/6 | True |
| 1779 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 5/6 | True |
| 1780 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 6/6 | True |
| 1781 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 4/6 | True |
| 1782 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 5/6 | True |
| 1783 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 6/6 | True |
| 1784 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/2 | True |
| 1785 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/6 | True |
| 1786 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 5/6 | True |
| 1787 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 6/6 | True |
| 1788 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/6 | True |
| 1789 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 5/6 | True |
| 1790 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 6/6 | True |
| 1791 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/6 | True |
| 1792 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/burst/false | 5/6 | True |
| 1793 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/burst/false | 6/6 | True |
| 1794 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/6 | True |
| 1795 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/burst/false | 5/6 | True |
| 1796 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/burst/false | 6/6 | True |
| 2168 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/6 | True |
| 2169 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/burst/false | 5/6 | True |
| 2170 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/burst/false | 6/6 | True |
| 2171 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 3/4 | True |
| 2172 | `ogryn_rippergun_p1_m1` | `ogryn_rippergun_p1_m1__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 4/4 | True |
| 657 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_root` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/6 | True |
| 658 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_root` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/6 | True |
| 659 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_root` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/6 | True |
| 660 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/6 | True |
| 661 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/6 | True |
| 662 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/6 | True |
| 663 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/6 | True |
| 664 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/6 | True |
| 665 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/6 | True |
| 666 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/6 | True |
| 667 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/6 | True |
| 668 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/6 | True |
| 669 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 1/6 | True |
| 670 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 2/6 | True |
| 671 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 3/6 | True |
| 672 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 1/6 | True |
| 673 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 2/6 | True |
| 674 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 3/6 | True |
| 675 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/2 | True |
| 676 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/6 | True |
| 677 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/6 | True |
| 678 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/6 | True |
| 679 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/6 | True |
| 680 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/6 | True |
| 681 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/6 | True |
| 682 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/6 | True |
| 683 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/6 | True |
| 684 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/6 | True |
| 685 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/6 | True |
| 686 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/6 | True |
| 687 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/6 | True |
| 1033 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/6 | True |
| 1034 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/6 | True |
| 1035 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/6 | True |
| 1036 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 1/4 | True |
| 1037 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 2/4 | True |
| 1797 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_root` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/6 | True |
| 1798 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_root` | `action_shoot_hip` | 1/1 | pellets/burst/false | 5/6 | True |
| 1799 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_root` | `action_shoot_hip` | 1/1 | pellets/burst/false | 6/6 | True |
| 1800 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/6 | True |
| 1801 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/burst/false | 5/6 | True |
| 1802 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/burst/false | 6/6 | True |
| 1803 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/6 | True |
| 1804 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 5/6 | True |
| 1805 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 6/6 | True |
| 1806 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/6 | True |
| 1807 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 5/6 | True |
| 1808 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 6/6 | True |
| 1809 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 4/6 | True |
| 1810 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 5/6 | True |
| 1811 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 6/6 | True |
| 1812 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 4/6 | True |
| 1813 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 5/6 | True |
| 1814 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 6/6 | True |
| 1815 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/2 | True |
| 1816 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/6 | True |
| 1817 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 5/6 | True |
| 1818 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 6/6 | True |
| 1819 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/6 | True |
| 1820 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 5/6 | True |
| 1821 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 6/6 | True |
| 1822 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/6 | True |
| 1823 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/burst/false | 5/6 | True |
| 1824 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/burst/false | 6/6 | True |
| 1825 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/6 | True |
| 1826 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/burst/false | 5/6 | True |
| 1827 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/burst/false | 6/6 | True |
| 2173 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/6 | True |
| 2174 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/burst/false | 5/6 | True |
| 2175 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/burst/false | 6/6 | True |
| 2176 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 3/4 | True |
| 2177 | `ogryn_rippergun_p1_m2` | `ogryn_rippergun_p1_m2__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/auto/false | 4/4 | True |
| 688 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_root` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/4 | True |
| 689 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_root` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/4 | True |
| 690 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/4 | True |
| 691 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/4 | True |
| 692 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/4 | True |
| 693 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/4 | True |
| 694 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/4 | True |
| 695 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/4 | True |
| 696 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/burst/false | 1/6 | True |
| 697 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/burst/false | 2/6 | True |
| 698 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/burst/false | 3/6 | True |
| 699 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/burst/false | 1/6 | True |
| 700 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/burst/false | 2/6 | True |
| 701 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/burst/false | 3/6 | True |
| 702 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/2 | True |
| 703 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/4 | True |
| 704 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/4 | True |
| 705 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/4 | True |
| 706 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/4 | True |
| 707 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/4 | True |
| 708 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/4 | True |
| 709 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/4 | True |
| 710 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/4 | True |
| 1038 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/burst/false | 1/4 | True |
| 1039 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/4 | True |
| 1040 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/burst/false | 1/6 | True |
| 1041 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/burst/false | 2/6 | True |
| 1042 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/burst/false | 3/6 | True |
| 1828 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_root` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/4 | True |
| 1829 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_root` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/4 | True |
| 1830 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/4 | True |
| 1831 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/4 | True |
| 1832 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/4 | True |
| 1833 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/4 | True |
| 1834 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/4 | True |
| 1835 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/4 | True |
| 1836 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/burst/false | 4/6 | True |
| 1837 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/burst/false | 5/6 | True |
| 1838 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/burst/false | 6/6 | True |
| 1839 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/burst/false | 4/6 | True |
| 1840 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/burst/false | 5/6 | True |
| 1841 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/burst/false | 6/6 | True |
| 1842 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/burst/false | 2/2 | True |
| 1843 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/4 | True |
| 1844 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/4 | True |
| 1845 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/4 | True |
| 1846 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/4 | True |
| 1847 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/4 | True |
| 1848 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/4 | True |
| 1849 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/4 | True |
| 1850 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/4 | True |
| 2178 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/burst/false | 3/4 | True |
| 2179 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/burst/false | 4/4 | True |
| 2180 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/burst/false | 4/6 | True |
| 2181 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/burst/false | 5/6 | True |
| 2182 | `ogryn_rippergun_p1_m3` | `ogryn_rippergun_p1_m3__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/burst/false | 6/6 | True |
| 711 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 712 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 713 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 714 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 715 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 716 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 717 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 718 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 719 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 720 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 721 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 1043 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 1044 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 1851 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1852 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1853 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1854 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1855 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 1856 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 1857 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1858 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1859 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1860 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1861 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 2183 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 2184 | `ogryn_thumper_p1_m1` | `ogryn_thumper_p1_m1__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 722 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_root` | `action_shoot_hip` | 1/1 | projectile/single/false | 1/2 | True |
| 723 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | projectile/single/false | 1/2 | True |
| 724 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | projectile/single/false | 1/2 | True |
| 725 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | projectile/single/false | 1/2 | True |
| 726 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | projectile/single/false | 1/2 | True |
| 727 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | projectile/single/false | 1/2 | True |
| 728 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | projectile/single/false | 1/2 | True |
| 729 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | projectile/single/false | 1/2 | True |
| 730 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | projectile/single/false | 1/2 | True |
| 731 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_hard_override` | `action_shoot_hip` | 1/1 | projectile/single/false | 1/2 | True |
| 732 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | projectile/single/false | 1/4 | True |
| 733 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | projectile/single/false | 2/4 | True |
| 1045 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_mode_transition` | `action_shoot_hip` | 1/1 | projectile/single/false | 1/2 | True |
| 1046 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | projectile/single/false | 1/2 | True |
| 1862 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_root` | `action_shoot_hip` | 1/1 | projectile/single/false | 2/2 | True |
| 1863 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | projectile/single/false | 2/2 | True |
| 1864 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | projectile/single/false | 2/2 | True |
| 1865 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | projectile/single/false | 2/2 | True |
| 1866 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | projectile/single/false | 2/2 | True |
| 1867 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | projectile/single/false | 2/2 | True |
| 1868 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | projectile/single/false | 2/2 | True |
| 1869 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | projectile/single/false | 2/2 | True |
| 1870 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | projectile/single/false | 2/2 | True |
| 1871 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_hard_override` | `action_shoot_hip` | 1/1 | projectile/single/false | 2/2 | True |
| 1872 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | projectile/single/false | 3/4 | True |
| 1873 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | projectile/single/false | 4/4 | True |
| 2185 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_mode_transition` | `action_shoot_hip` | 1/1 | projectile/single/false | 2/2 | True |
| 2186 | `ogryn_thumper_p1_m2` | `ogryn_thumper_p1_m2__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | projectile/single/false | 2/2 | True |
| 734 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_root` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 735 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 736 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 737 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 738 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 1/2 | True |
| 739 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 1/2 | True |
| 740 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 741 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 742 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 743 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_hard_override` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 744 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 1047 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_mode_transition` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 1048 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 1/2 | True |
| 1874 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_root` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 1875 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 1876 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 1877 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 1878 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 2/2 | True |
| 1879 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 2/2 | True |
| 1880 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 1881 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 1882 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 1883 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_hard_override` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 1884 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2187 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_mode_transition` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2188 | `ogryn_thumper_p1_m3` | `ogryn_thumper_p1_m3__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 2/2 | True |
| 745 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 746 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 747 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 748 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 749 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 750 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 751 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 752 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 753 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 754 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 755 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/4 | True |
| 756 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/4 | True |
| 757 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_reload_fire` | `action_shoot_hip_from_reload` | 1/1 | pellets/single/false | 1/2 | True |
| 1051 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 1052 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 1069 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_special_lifecycle` | `action_shoot_hip` | 1/1 | pellets/single/true | 1/2 | True |
| 1885 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1886 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1887 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1888 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1889 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 1890 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 1891 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1892 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1893 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1894 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1895 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 3/4 | True |
| 1896 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 4/4 | True |
| 1897 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_reload_fire` | `action_shoot_hip_from_reload` | 1/1 | pellets/single/false | 2/2 | True |
| 2191 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 2192 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 2209 | `shotgun_p1_m1` | `shotgun_p1_m1__responsive_special_lifecycle` | `action_shoot_hip` | 1/1 | pellets/single/true | 2/2 | True |
| 758 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 759 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 760 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 761 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 762 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 763 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 764 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 765 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 766 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 767 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 768 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/4 | True |
| 769 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/4 | True |
| 770 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_reload_fire` | `action_shoot_hip_from_reload` | 1/1 | pellets/single/false | 1/2 | True |
| 1053 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 1054 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 1070 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_special_lifecycle` | `action_shoot_hip` | 1/1 | pellets/single/true | 1/2 | True |
| 1898 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1899 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1900 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1901 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1902 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 1903 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 1904 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1905 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1906 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1907 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1908 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 3/4 | True |
| 1909 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 4/4 | True |
| 1910 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_reload_fire` | `action_shoot_hip_from_reload` | 1/1 | pellets/single/false | 2/2 | True |
| 2193 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 2194 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 2210 | `shotgun_p1_m2` | `shotgun_p1_m2__responsive_special_lifecycle` | `action_shoot_hip` | 1/1 | pellets/single/true | 2/2 | True |
| 771 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 772 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 773 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 774 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 775 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 776 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 777 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 778 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 779 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 780 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 781 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/4 | True |
| 782 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/4 | True |
| 783 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_reload_fire` | `action_shoot_hip_from_reload` | 1/1 | pellets/single/false | 1/2 | True |
| 1055 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 1056 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 1071 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_special_lifecycle` | `action_shoot_hip` | 1/1 | pellets/single/true | 1/2 | True |
| 1911 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1912 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1913 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1914 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1915 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 1916 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 1917 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1918 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1919 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1920 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1921 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 3/4 | True |
| 1922 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 4/4 | True |
| 1923 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_reload_fire` | `action_shoot_hip_from_reload` | 1/1 | pellets/single/false | 2/2 | True |
| 2195 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 2196 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 2211 | `shotgun_p1_m3` | `shotgun_p1_m3__responsive_special_lifecycle` | `action_shoot_hip` | 1/1 | pellets/single/true | 2/2 | True |
| 784 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 785 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 786 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 787 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 788 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/single/true | 1/2 | True |
| 789 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/single/true | 1/2 | True |
| 790 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 791 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 792 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 793 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 794 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/4 | True |
| 795 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/4 | True |
| 1057 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 1058 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/single/true | 1/2 | True |
| 1924 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1925 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1926 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1927 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1928 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/single/true | 2/2 | True |
| 1929 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/single/true | 2/2 | True |
| 1930 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1931 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1932 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1933 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1934 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 3/4 | True |
| 1935 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 4/4 | True |
| 2197 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 2198 | `shotgun_p2_m1` | `shotgun_p2_m1__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/single/true | 2/2 | True |
| 796 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/true | 1/2 | True |
| 797 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/true | 1/2 | True |
| 798 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/true | 1/2 | True |
| 799 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/true | 1/2 | True |
| 800 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 801 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 802 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 803 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/true | 1/2 | True |
| 804 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/true | 1/2 | True |
| 805 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/true | 1/2 | True |
| 806 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/true | 1/4 | True |
| 807 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/true | 2/4 | True |
| 1059 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/single/true | 1/2 | True |
| 1060 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 1936 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/true | 2/2 | True |
| 1937 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/true | 2/2 | True |
| 1938 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/true | 2/2 | True |
| 1939 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/true | 2/2 | True |
| 1940 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 1941 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 1942 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1943 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/true | 2/2 | True |
| 1944 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/true | 2/2 | True |
| 1945 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/true | 2/2 | True |
| 1946 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/true | 3/4 | True |
| 1947 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/true | 4/4 | True |
| 2199 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/single/true | 2/2 | True |
| 2200 | `shotgun_p2_m3` | `shotgun_p2_m3__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 808 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 809 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 810 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 811 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 812 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 813 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 814 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 815 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 816 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 817 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 818 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/4 | True |
| 819 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/4 | True |
| 820 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_reload_fire` | `action_shoot_hip_from_reload` | 1/1 | pellets/single/false | 1/2 | True |
| 1061 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 1062 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 1948 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1949 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1950 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1951 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1952 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 1953 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 1954 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1955 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1956 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1957 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1958 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 3/4 | True |
| 1959 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 4/4 | True |
| 1960 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_reload_fire` | `action_shoot_hip_from_reload` | 1/1 | pellets/single/false | 2/2 | True |
| 2201 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 2202 | `shotgun_p3_m1` | `shotgun_p3_m1__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 821 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 822 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 823 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 824 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 825 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 826 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 827 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 828 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 829 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 830 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 831 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/4 | True |
| 832 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/4 | True |
| 833 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_reload_fire` | `action_shoot_hip_from_reload` | 1/1 | pellets/single/false | 1/2 | True |
| 1072 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_special_lifecycle` | `action_shoot_hip` | 1/1 | pellets/single/true | 1/2 | True |
| 1961 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1962 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1963 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1964 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1965 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 1966 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 1967 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1968 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1969 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1970 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1971 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 3/4 | True |
| 1972 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 4/4 | True |
| 1973 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_reload_fire` | `action_shoot_hip_from_reload` | 1/1 | pellets/single/false | 2/2 | True |
| 2212 | `shotgun_p4_m1` | `shotgun_p4_m1__responsive_special_lifecycle` | `action_shoot_hip` | 1/1 | pellets/single/true | 2/2 | True |
| 834 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 835 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 836 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 837 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 838 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 839 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 840 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 841 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 842 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 843 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 844 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/4 | True |
| 845 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/4 | True |
| 846 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_reload_fire` | `action_shoot_hip_from_reload` | 1/1 | pellets/single/false | 1/2 | True |
| 1063 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 1064 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 1/2 | True |
| 1073 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_special_lifecycle` | `action_shoot_hip` | 1/1 | pellets/single/true | 1/2 | True |
| 1974 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1975 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1976 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1977 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1978 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 1979 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 1980 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1981 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1982 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1983 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1984 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 3/4 | True |
| 1985 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 4/4 | True |
| 1986 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_reload_fire` | `action_shoot_hip_from_reload` | 1/1 | pellets/single/false | 2/2 | True |
| 2203 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_mode_transition` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 2204 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | pellets/single/false | 2/2 | True |
| 2213 | `shotgun_p4_m2` | `shotgun_p4_m2__responsive_special_lifecycle` | `action_shoot_hip` | 1/1 | pellets/single/true | 2/2 | True |
| 847 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 848 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 849 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 850 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 851 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 852 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 853 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 854 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/2 | True |
| 855 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 1/4 | True |
| 856 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/4 | True |
| 857 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_blocking_fire` | `action_shoot_blocking` | 1/1 | pellets/single/false | 1/2 | True |
| 1987 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_root` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1988 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1989 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1990 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1991 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1992 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1993 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1994 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | pellets/single/false | 2/2 | True |
| 1995 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 3/4 | True |
| 1996 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | pellets/single/false | 4/4 | True |
| 1997 | `shotpistol_shield_p1_m1` | `shotpistol_shield_p1_m1__responsive_blocking_fire` | `action_shoot_blocking` | 1/1 | pellets/single/false | 2/2 | True |
| 858 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_root` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 859 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 860 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 861 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 862 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 1/2 | True |
| 863 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 1/2 | True |
| 864 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 865 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 866 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 867 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 868 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/4 | True |
| 869 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/4 | True |
| 1065 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_mode_transition` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 1066 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 1/2 | True |
| 1998 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_root` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 1999 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2000 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2001 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2002 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 2/2 | True |
| 2003 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 2/2 | True |
| 2004 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2005 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2006 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2007 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2008 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 3/4 | True |
| 2009 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 4/4 | True |
| 2205 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_mode_transition` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2206 | `stubrevolver_p1_m1` | `stubrevolver_p1_m1__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 2/2 | True |
| 870 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_root` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 871 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 872 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 873 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 874 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 1/2 | True |
| 875 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 1/2 | True |
| 876 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 877 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 878 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 879 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_hard_override` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 880 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/4 | True |
| 881 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/4 | True |
| 1067 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_mode_transition` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 1068 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 1/2 | True |
| 2010 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_root` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2011 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2012 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2013 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2014 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 2/2 | True |
| 2015 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 2/2 | True |
| 2016 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2017 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2018 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2019 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_hard_override` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2020 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 3/4 | True |
| 2021 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 4/4 | True |
| 2207 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_mode_transition` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2208 | `stubrevolver_p1_m2` | `stubrevolver_p1_m2__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 2/2 | True |
| 882 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_root` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 883 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 884 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 885 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 886 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 1/2 | True |
| 887 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 1/2 | True |
| 888 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 889 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 890 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 891 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 892 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/4 | True |
| 893 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/4 | True |
| 1000 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_mode_transition` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 1001 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 1/2 | True |
| 2022 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_root` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2023 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2024 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2025 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2026 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 2/2 | True |
| 2027 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 2/2 | True |
| 2028 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2029 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2030 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2031 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_hard_override` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2032 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 3/4 | True |
| 2033 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 4/4 | True |
| 2140 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_mode_transition` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2141 | `needlepistol_p1_m1` | `needlepistol_p1_m1__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 2/2 | True |
| 894 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_root` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 895 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 896 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 897 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 898 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 1/2 | True |
| 899 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 1/2 | True |
| 900 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 901 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 902 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 903 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_hard_override` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 904 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/4 | True |
| 905 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/4 | True |
| 1002 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_mode_transition` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 1003 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 1/2 | True |
| 2034 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_root` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2035 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2036 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2037 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2038 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 2/2 | True |
| 2039 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 2/2 | True |
| 2040 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_resource_depletion` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2041 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2042 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2043 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_hard_override` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2044 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 3/4 | True |
| 2045 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 4/4 | True |
| 2142 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_mode_transition` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2143 | `needlepistol_p1_m2` | `needlepistol_p1_m2__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 2/2 | True |
| 906 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_root` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 907 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 908 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 909 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 910 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 1/2 | True |
| 911 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 1/2 | True |
| 914 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/4 | True |
| 915 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/4 | True |
| 1004 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_mode_transition` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 1005 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 1/2 | True |
| 1006 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 1007 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 1/2 | True |
| 2046 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_root` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2047 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_initial_conflict` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2048 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_active_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2049 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_active_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2050 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_ads_root` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 2/2 | True |
| 2051 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_ads_initial_conflict` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 2/2 | True |
| 2054 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 3/4 | True |
| 2055 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_existing_owner` | `action_shoot_hip` | 1/1 | hitscan/single/false | 4/4 | True |
| 2144 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_mode_transition` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2145 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_mode_transition` | `action_shoot_zoomed` | 1/1 | hitscan/single/false | 2/2 | True |
| 2146 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_active_pending_ray_lost` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |
| 2147 | `needlepistol_p1_m3` | `needlepistol_p1_m3__responsive_active_pending_trigger_disable` | `action_shoot_hip` | 1/1 | hitscan/single/false | 2/2 | True |

## 6. Genuine external blocker: Needle Pistol M3

Registered native M3 template exists and was analyzed independently. It is not evidence of an obtainable item. Exact native registration includes all three marks; UI player item pattern lists only M1/M2; Broker archetype/unlock identifies M1; broker item allowlist M1/M2. Sound aliases are not backend mappings. No literal M3 player-item path is present in the scanned supplied native Lua/JSON files. The minimum external evidence is an authentic current backend item record carrying the actual weapon_template mapping and matching equipped item/slot identity. Until then keep EXTERNALLY_BLOCKED, not source-investigation incomplete, and retain controlled template fixture as distinct from live item proof. Do not invent Laspistol P1 M2 or substitute Needle M1/M2.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_templates.lua:341-343` - registered Needle templates M1/M2/M3
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ui/ui_weapon_pattern_settings.lua:962-979` - Needle UI patterns: only M1/M2 item mappings
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/archetype/archetypes/broker_archetype.lua:133-134` - Broker family item
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/weapon_unlock/weapon_unlock_settings_broker.lua:108-108` - Broker unlock item
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/broker_buff_utils.lua:134-135` - Broker item allowlist M1/M2

Native Lua/JSON text files searched for exact M3 identity: 10554. Matching paths (full line occurrences in JSON):
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/sound/player_character_sound_event_aliases.lua` - 16 occurrences
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_templates.lua` - 1 occurrences
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/needlepistols/needlepistol_p1_m3.lua` - 1 occurrences

## 7. Source provenance and limitations

89 inspected/cited archive-member files independently byte-compared and SHA-256 hashed. Canonical production hash retained, not recomputed. No code execution.

| Exact repository path | Bytes | SHA-256 |
|---|---:|---|
| `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/veteran_accuracy_finish.lua` | 22670 | `f0ceab9daa685976d8334c0e9b0ae701d86792dbc73f12a2f5c895332ba95860` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/ResponsiveTrigger.lua` | 23498 | `0e40e13f1f89db711f5df51054453fcb7ad90aa9c66656d4b2833961905eaa3d` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingConfigurationAndContext.lua` | 50195 | `d419034bae07c6e8b727e978c734e856b5479a3a3af7c621cc124d62ffadb66c` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingDamageAndWeakspots.lua` | 43810 | `040a511822e19ba8501fa82e9d2d56e7259f57ebabe022c9a699c9e575c2aeb6` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput.lua` | 54470 | `b6f96d9a2d0e57c5bd887efd9e15e514db9878b33d75b5de94d44ea974a7a22c` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua` | 86632 | `e989114d1ab0ee62eff1bc2e26cae87b3a951f887985d6b0e2e8809a51ea722c` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetEvaluation.lua` | 101600 | `5b66a6487c57506057dfb8e45630cfd7018283e939b3c446abdf6c3deb4844e1` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetSelection.lua` | 88754 | `d47d837648a77ca1a52fd3b477c2b3b22f061fa41cd2b91ec0d801ab045f7154` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTrackingAndFire.lua` | 40281 | `48563caa6a9e5627bb5d8f10a22bd8ba751ad47744b36ab3be61aa658415c09c` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTriggerAndLedger.lua` | 72196 | `8e7f5c8566f7a2186810bb32672aeda95b423277ef33e9f38ae57f6c13a13c55` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingWeaponAndVisibility.lua` | 56468 | `3fa897c8987d2f37eac30daee54a5f71ecd0bf6f6d1886d3a4e06735d7e4c856` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingWeaponSwitch.lua` | 4328 | `79c73105002c944aff42a31c5d163aa1db5547a618e64ed2c75ec7cb8805737f` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAoEValue.lua` | 31110 | `7ec72a6df0c4b7ceb2d0e81f484f84f33876c343969f16100c7fedaf4128569c` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua` | 53149 | `3f4fbf9473f02c8c6babf0ac23bef5d13f2420417d0e3d43522e7fdaa1b36da1` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartProjectileIntercept.lua` | 38161 | `7f8d901a1730df4eca1b24a010429f3559d2befb2f209a5b7572ee6b1e5f6daa` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartShotgunValue.lua` | 7382 | `3c912c46b9c96c424eec499084489ed400bb4f5de415ab8393e0d1cf10bb0e2e` |
| `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartWeaponProfiles.lua` | 14189 | `83dfb992c3337031602e444861567590fe56f3f7349f5ea4b1645769a2c3541a` |
| `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua` | 100263 | `c3acef350cf1fbb6df39b943f8499209b31e585620a937e13c0ea3b801e06d8d` |
| `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_03.lua` | 23597 | `068d5f86ef31893e4360e228e8cf40d9e6f9351014c499c1bb08bfb72dcb0586` |
| `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua` | 50300 | `3cab88a24e7c3749f6405fde645500c0ef33f30a96a5ce60a3cae66b4cb24a07` |
| `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatPerformanceBudget.lua` | 6444 | `1fc26803815eb840113bfbf125bd78044b309e800dca0743c82ee96c1a916fc4` |
| `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartDamageEvidence44.lua` | 17141 | `02e5bbaacba4d91aef2e7c35a47eb3dbd671511cdbed64c740afc4f45909ed82` |
| `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua` | 257131 | `7d1e496720ca4879024ffbe6c423a08abf4b48b7b4ee249b77150942676720ed` |
| `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeRangedUtility.lua` | 11988 | `b20b34e7b2a028a8993f089fbc6027eadc69fbf4b581909050fb9860aa654e5b` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_ranged_load_special.lua` | 4615 | `245c800d2c19fb20061c3bc0ca82aba3d0e978f5774588430bf09a178b459e06` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot.lua` | 53120 | `079465269ad3014b8fb25174b0c3b75de52523a17c08ed302fdccfb66206b4f7` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot_hit_scan.lua` | 12319 | `7242ee454037ec7f36d2cbb54b504533471e0fc2d6fc6bf2fcc36673894df8dc` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot_pellets.lua` | 37396 | `73abc81d40689abd6941dbc94371e1a7d0ec683ecb92821e97dccb5c15d4a272` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot_projectile.lua` | 4166 | `34cc4485e869485eb11d169f45525cb2ef03f440963baa7eb15d84308a8d7df2` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special.lua` | 3164 | `636b1fd76f3d6ee979a71f9eef97027306add526942f1cfc562d48fb31c36258` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_activate_toggle.lua` | 4402 | `e792eac9d82ce406b00732d8827f5176f2258f6dcca4859e19bbc1f62784b1d5` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_fake_separate_ammo_pool.lua` | 2779 | `d43975b0d57512e0c9ad620515c00e3f4940794180e1ff38cf6f97a98b6c1fe9` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua` | 222227 | `ad839224bf8b7c946f6647a9a2d0927e39daf388ced8ea9f0601c70205d1b50b` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/archetype/archetypes/broker_archetype.lua` | 5953 | `d644c0f955454fc051c95baed793efdcc8f4ea0e98a2acf5feda2fde95d559ab` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/broker_buff_utils.lua` | 7213 | `5438e9a6775cdac58d4dda139cbfc005da62abf1d2b72946a0266883c55019b8` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua` | 105418 | `deea6baa9c848def306ebe5ba96a523f3bb2e9cdb7f2fa432a7f8964a059ac0c` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_weapon_explosion_templates.lua` | 17573 | `ade0e020760627e72d833ad1dd0c9ff4ff19354f212101e11da9a57779dd2fbf` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_action_handler_data.lua` | 34381 | `a234d85fcd0810b64a6ebfac6d8097c7d7e0f806aa1641aaf42008417884cf03` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` | 19497 | `fb765b8205548fd7f5ea793e44b2e094e822e8ffa68e301c669f3d4c1b0de48f` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/base_template_settings.lua` | 12312 | `971db808135ac83fd81e36f5c7f91dd4f04215404343b40b1dd0ab05d8caf89f` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/settings_templates/bolter_damage_profile_templates.lua` | 20906 | `be56818cde575f6a46baa2981615444f5c8c319212ce3779d1c5081fa57c19b0` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/needlepistols/needlepistol_p1_m1.lua` | 22428 | `3dd8828378aeab56578632358e911851b84a3c65ece04d63cf3a11c57e21b53f` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/needlepistols/needlepistol_p1_m2.lua` | 22343 | `60fed53b25d0cdb3e4b47ef16a9a332f998cac57e000f317512e0933fecdced7` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/needlepistols/needlepistol_p1_m3.lua` | 21660 | `159ad09c85a82e820bea04135ca9537ac81df7782f72df604e539c8866399deb` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/needlepistols/settings_templates/needlepistol_damage_profile_templates.lua` | 8617 | `49668016cb89bc8874b115ba8e6ce995e61df1c14bfbd867c137eb1968942adb` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/needlepistols/settings_templates/needlepistol_hitscan_templates.lua` | 1656 | `7d595dea539b398227b3cf861af867f09a666c5303b39eda70c91ff53bbe4e01` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/ogryn_rippergun_p1_m1.lua` | 24190 | `a85098f8a2296a6dd70e3daa523ef9bd4d79c191a9d6d76bd877476b2b2d1c08` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/ogryn_rippergun_p1_m2.lua` | 23568 | `c7f689fd745ddc765d0bdb8bd6cee18714c92672367aedaa1ff6defa6aba3d19` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/ogryn_rippergun_p1_m3.lua` | 23391 | `8f0e226f613a49ea400f06c3b61103da9f87a2bb666eb7c00d16b4158a27cb2b` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/settings_templates/rippergun_damage_profile_templates.lua` | 19725 | `bcc17eecda909dec2476e365a65dfa32ad803cfa6be98623b5d5d28857ebc336` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ripperguns/settings_templates/rippergun_shotshell_templates.lua` | 3842 | `8559f9aeedb3da1e2feb0943dd711af3de0606580f1ba83602ed85a0fca1dc17` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_damage_profile_templates.lua` | 51273 | `b475e9ad0f7f96b1972d4d3e0fdbe8d67fe4c656004b0a49b5dc722648b4a255` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_shotshell_templates.lua` | 12650 | `0c33f9a1c4b29ff9b03519674cb0c935f3ab588fe894c2cfe8650f3f204f91a5` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p1_m1.lua` | 27259 | `f1921a3f13b4a8f23252bc93152962b3375ad901b5722da227b39cd544eb7fbd` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p1_m2.lua` | 27877 | `3f3fada7465653f51479609eecbb8da8d9aff647f213d0b7e934b745ae9ddc0c` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p1_m3.lua` | 28395 | `4a51298e21714d6839659568870411d6abe4e0aab05bbe83665e85b010203a74` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p2_m1.lua` | 29666 | `8baf2833ae97792296f41f3892d3d2e9a82e66a4da17f0c524e9e4a03580ffb1` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p2_m3.lua` | 29599 | `aeeffdd406445b3cd9e24fb3660a4159a032e568bd105711393e0027202261e8` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p3_m1.lua` | 28980 | `a95ad93c6f9c8f30e2a13692491264bbe83ad98dbac9a3aac9cc1e0b1324e5ea` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p4_m1.lua` | 31687 | `0cd71f222f98148e12e1cac2146d331ccab0e680a895c97b852670bcb50103cc` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/shotgun_p4_m2.lua` | 31029 | `2ca4d236cf2b4e9ba0da2303fdb48314254f02355f461424d1dda8969e7f8376` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotpistol_shield/shotpistol_shield_p1_m1.lua` | 42454 | `63f49900cbc2b8cb9ae0141d7ad389bb9375e0222909b9afbd50f1a52bbfbdb0` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/stub_pistols/settings_templates/stub_pistol_damage_profile_templates.lua` | 11974 | `ad387ead2ea2e97c2d5e433b532ab159ec3df59ee2f2f986eecbf5fe64e3db02` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/stub_pistols/settings_templates/stub_pistol_hitscan_templates.lua` | 2218 | `c4a162b26349f898f93a3627ea10e7e7070ea0265c6e81a6faec26642c07d977` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/stub_pistols/stubrevolver_p1_m1.lua` | 26050 | `830752907c452b87bb1d9d51bfb9da63648d9dc813deebc1d21841f62d160f72` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/stub_pistols/stubrevolver_p1_m2.lua` | 23516 | `61c3bd9320d4084833150e4cb84828d05e4e92dbd768d32011c74e3857ad1c79` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/ogryn_thumper_p1_m1.lua` | 21861 | `f2f058e81ab3a54571036018ba850fdc36bfc6987b5c12a592f14d18d1b376b5` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/ogryn_thumper_p1_m2.lua` | 22619 | `a5f9e344f635ed6c4dcc2e80f3910092dedc5a64e378ee4dcfc405b603ff9139` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/ogryn_thumper_p1_m3.lua` | 21839 | `75cd7f7b0afc9d4b30c49365a4cb440dd3674d78eeb1d4979133d7393837e0d6` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/settings_templates/thumper_damage_profile_templates.lua` | 11583 | `0ac420da1792bf038e2ea4656f740398b111962a9accca2a6c9cf09face6a92d` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/settings_templates/thumper_hitscan_templates.lua` | 863 | `f90c33574697a26ede0e44a6cf96de52afc23cf2708627cad2c71c51cd7402fe` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/thumpers/settings_templates/thumper_shotshell_templates.lua` | 1675 | `8686f2e49a96ebbda7e57ddbe100c230ba56668cb0e57ee35b7d4d7b0f5275d7` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_templates.lua` | 16928 | `5694a180ae752a777368cbed441a1dd76fc457a4bfbe8cc1c0e3a760d08f0feb` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/player_projectile_templates.lua` | 41078 | `b79be7cae9786c4abc986da835519b7ddd6e3b3ba717725c73e9b0f525b75f7b` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/shotshell_templates.lua` | 10072 | `57b4d0a72d2a6e4993b467eaa408ff467a8d25ff94535af76cd0a583c88467a8` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/sound/player_character_sound_event_aliases.lua` | 264846 | `4993054913b51be3b3c51c30f00f5bdc940bb43f346835f3f67b9954e1f1c00f` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ui/ui_weapon_pattern_settings.lua` | 46672 | `fa2c9819c5e30a130e15ae13bd5d3f8c4bcd682c62778687432fd245b0e5cc97` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/weapon_unlock/weapon_unlock_settings_broker.lua` | 2525 | `bf06dd7a379111d29a04fd02769a77eb6debf9a604f6f639daa57e9f48dce7d4` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` | 43367 | `8ecb2ff88c784e4988f08b5a85bfb9b818b5b1dd92cf64b0a0c869340f033813` |
| `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_input_hierarchy.lua` | 1291 | `7c69ba230f74dc1afa6648c2b1ed860fa82efb5513ea0250c04e5c958d31aec3` |
| `validation/CURRENT_MATRIX_CASES_143.csv` | 347346 | `3a8878c5d183789f4f0675acbc79ee6291e3795edc5412253ac9e8f42a0a3f23` |
| `validation/NATIVE_FIRE_MODE_MATRIX_143.csv` | 993812 | `7bd76d9c8b02946bc1c9ac41d1570ce5816c763717e4f9956e9829c0448d03e2` |
| `validation/current_acceptance18.py` | 54419 | `580f3822dd382a4a2b2bf1e4893853e558118402b7943bdfd673571c781ed191` |
| `validation/evidence_b18/EXTRA_INVENTORY_143.json` | 2999 | `efebe5318389a96beb4acbb1d741e313a6e6453fe4ba8d1de133206a1e1c1906` |
| `validation/evidence_b18/PENDING_SCOPE_143.json` | 30215 | `f17fdbc6bd252b1ce5bf100d9dba334829e15e6a34b111e7b07cd5a4ebc6a941` |
| `validation/harness/B16_EXPECTED_CASES_143.json` | 423075 | `615a82f9d61b45ecf5797e1a1cd52b9f185aa9223fce33c9f169a43f674f5f4c` |
| `validation/harness/direct.py` | 6243 | `5d1ac16612ee213d7ccfe783d5e441c34471bcf21e309edcef2524faed64d979` |
| `validation/harness/ranged_scope18.py` | 8326 | `c16e8c056fc530068a8881f767f9b27622b8a74aabbb78b0f1e47ee6853e662d` |
| `validation/harness/test_native_ranged143.lua` | 150173 | `43b12c52758c3f813683412b1cab01bacd5ff7c39526b0a945c7669d94e5b907` |

Input artifacts (read as data):

- `SMARTTIDE_B18_FINAL_WEAPON_ABILITY_INVENTORY.csv` `5ff649b631fbad09b2ea9f8359014fee3b5f3041c5f8e9a97a0d93ecd2d65942`
- `SMARTTIDE_B18_FINAL_IMPLEMENTATION_WORK_QUEUE.json` `abb17a96ff4b7b74f3f4f9c5d4997369e5d27113d7335178671fe97c48725ec8`
- `SMARTTIDE_B18_FINAL_STATIC_AUDIT.md` `87eb8533092d62b70a8b60d88ce3b92e3f891d6d2d180909eecb4363e6605d6e`
- `BATCH_RANGED_01_IMPLEMENTATION_UNITS.json` `1e3a4a71e8917c0cad53a4b0a9c434e112bc5e3d725fd5155322fb17ed95e9a6`
- `BATCH_RANGED_01_INVENTORY_DELTA.json` `b7b02c39643eae8eb2a225ac3caf26bcf5e3979af911d61b609fadc3a84fe417`
- `BATCH_RANGED_02_IMPLEMENTATION_UNITS.json` `b7af77abe2903334adc5cc22658f45d24148378ee54bae817541a11384b0f7de`
- `BATCH_RANGED_02_INVENTORY_DELTA.json` `7a69534223be1a9d29316c8d88019ca7f1f6452aef748d63c4bc73b2a4dafaa4`
- `BATCH_RANGED_03_IMPLEMENTATION_UNITS.json` `8cdb4de88b6d7ea4a1ae0e87097a6946dc3179bdc62f8ce774fa61e542d6dcdf`
- `BATCH_RANGED_03_INVENTORY_DELTA.json` `f3a6f622be1c327703165de455407488288ab0bc7d6d3ffa3c1954b8f57b5d4c`

Limitations:
- Static source only. Exact dynamic talent/buff instance values, native server outcomes, compiled limits, runtime performance, and external item mapping not established. No native absence authenticated as executed proof.
- Canonical production fingerprint retained from original FINAL queue; not recomputed. Source-file hashes independently compared against exact ZIP members.
- Disposition closes the focused source question, not production implementation or future validation. Needle M3 remains EXTERNALLY_BLOCKED for obtainable item identity even though supplied template is statically investigated.
- No exhaustive execution of arbitrary talent combinations; only actual supplied native action/conditional/proc contracts, selected modes, current owners and demonstrated gaps claimed.

## 8. Handoff

Latest actual source before each correction; P0 production first. After each coherent production change update CURRENT_SCOPE_143.json and WORK_STATE.md, commit and immediately push to smartfamily-143-b18 before next change. Preserve AGENTS.md rule. Separate acceptance-infrastructure commits. No executable validation. Preserve final private packaging exception and complete install/dependency/native source; no B19/release approval.

Final static counts: assigned=20; inspected=20; resolved=20 (including one external blocker); source_investigation_incomplete=0. Production/acceptance implementation is still pending. No runtime PASS.
