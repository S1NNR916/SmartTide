# SMART FAMILY B18 - RANGED_01 focused static source audit

## 1. Scope, identity and disposition

Archive SHA-256: `22a8dfc0f35ae99295d2bf9e3ca8f6f84207a9c8f2153ba16aeb09725739934e` (independently verified).
Canonical production SHA-256 from original queue: `ef2ae1a193d43c48b8bbca940a179e027a05eb92ba25c9ccc00487b783785356` (not recomputed).
Extracted source/data members byte-verified against ZIP: **81**.

Original CSV positions 1-15 match the assigned names in exact order. All 15 were examined even when the previous classification was implemented. The original source_investigation_omissions array has no RANGED entries; the explicit scope override is the basis of this batch. This delta does not close any melee or F/G omission.

Assigned 15; inspected 15; source dispositions resolved 15; unresolved 0 within the audited contracts. All 15 have a shared production receipt/lifecycle change; this is not 15 independent new weapon defects. Four flashlight-only marks have no newly identified mark-specific offensive special gap. Existing ordinary native cadence is preserved. No executable validation has been performed.

## 2. Individual summary

| # | Native identity | Previous classification | Actual native mode | Special | Matrix mapped/absence/unmapped | Historical rows/groups |
|---:|---|---|---|---|---:|---:|
| 1 | `arc_rifle_p1_m1` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | chain/auto | held_arc | 20/4/0 | 42/13 |
| 2 | `autogun_p1_m1` | IMPLEMENTED_AWAITING_VALIDATION | hitscan/auto | flash | 20/4/0 | 42/13 |
| 3 | `autogun_p1_m2` | IMPLEMENTED_AWAITING_VALIDATION | hitscan/auto | flash | 20/4/0 | 42/13 |
| 4 | `autogun_p1_m3` | IMPLEMENTED_AWAITING_VALIDATION | hitscan/auto | flash | 20/4/0 | 42/13 |
| 5 | `autogun_p2_m1` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | hitscan/auto | direct | 20/4/0 | 42/13 |
| 6 | `autogun_p2_m2` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | hitscan/auto | direct | 20/4/0 | 42/13 |
| 7 | `autogun_p2_m3` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | hitscan/auto | direct | 20/4/0 | 42/13 |
| 8 | `autogun_p3_m1` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | hitscan/burst | held_p3 | 20/4/0 | 76/13 |
| 9 | `autogun_p3_m2` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | hitscan/single | held_p3 | 19/4/1 | 28/13 |
| 10 | `autogun_p3_m3` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | hitscan/burst | held_p3 | 20/4/0 | 52/13 |
| 11 | `autopistol_p1_m1` | IMPLEMENTED_AWAITING_VALIDATION | hitscan/auto | flash | 20/4/0 | 42/13 |
| 12 | `bolter_p1_m1` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | hitscan/auto -> hitscan/single | direct_bolt | 21/3/0 | 48/13 |
| 13 | `bolter_p1_m2` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | hitscan/auto -> hitscan/single | direct_bolt | 21/3/0 | 34/13 |
| 14 | `boltpistol_p1_m1` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | hitscan/single | direct_pistol | 20/4/0 | 28/13 |
| 15 | `boltpistol_p1_m2` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | hitscan/single | direct_pistol | 20/4/0 | 28/13 |

## 3. Shared production/native call-chain adjudication

### 3.1 Native identity, generated actions and mode

BaseTemplateSettings does not create another weapon-specific firing mode. Its action input table, generated unwield conditions and quick-item ability branches supply physical equipment/F/G routes. generate_action_overrides clones a base action and applies named replacements, including NIL removal; generate_wield_chain_actions constructs native unwield and quick ability chains with separate timing. ActionInputHierarchy.add_missing preserves existing destination entries and appends only absent input keys. Thus the original weapon table, not a name-based inference, determines normal fire and special reachability. Native ActionHandler validates used input, current chain time, running action and action conditions, then stamps actual start/context. SmartFireCycle.resolve/effective_action selects the live action and M.describe/live_description uses the actual handling and configuration. It does not need a replacement cadence controller. A P3 M3 name is not its max_shots. Bolter hip and ADS must remain distinct. Autopistol ADS changes the actual scan/profile.

### 3.2 Damage, armor, targeting and spread

_weapon_aim_profile supplies live native mode and profile; _estimate_noncrit_damage reads current attacker/target state, native hit zone, armor, power and range, and compares native calculated noncrit damage. SmartWeaponProfiles provides supplementary preference, not the native damage result. _final_damage_candidates and _select_live_damage_destination compare legal visible body/weakspot alternatives; _evaluate_enemy and _collect_root_candidates retain urgent/priority targets and spread-sensitive choice. SmartAimingZonePolicy stabilizes only viable alternatives; SmartAimingSpreadAdapter uses current family information. This is actual existing production support, not a new specialist calculator for every mark. For split native queries, the current generic center ray is insufficient (R01-HITSCAN-GEOMETRY). For Arc and Bolts, the direct estimate does not include the particular conditional native effects (R01-ARC-VALUE/R01-BOLT-VALUE). Preserve armor, hard disabler and weakspot gates; effect opportunity remains a forecast.

### 3.3 Native resources, continuation and terminal

ActionShoot.start resets num_shots_fired and establishes action generation. Its fixed update prepares, emits, spends actual ammunition and chooses the next native state. _prepare_shooting alone is not dispatch. finish can reset the counter before a later parser sample. Base ammunition_usage is one on these ordinary routes; native no-cost/reduced/doubled spend and critical/talent effects must not be replaced by a universal ammo decrement. ActionReloadState consumes actual selected reload template and state callbacks/refill; native reserve and clip transfers are not firing receipts. Native action, debit, native hit and achievement are different observations. ResponsiveTrigger already routes exact ordinary auto/single/burst and withdraws hold; its finite-prior ACK and sampled first-count path nevertheless leaves the receipt issue detailed in R01-NATIVE-RECEIPT. Keep native cadence and do not create a second writer.

### 3.4 Manual ownership, defense, camera, equipment

_inject_fire routes existing owners before new responsive requests and legacy charged paths. SmartAimingWeaponSwitch retires or transfers only lawful native charge ownership for physical wield; _pause_aim_for_defense146 and Core physical override prevent competing offensive input. _apply_aim retains current camera/native geometry. Preserve physical LMB/RMB, actual aim/zoom/unzoom, native reload, F/G and emergency defense. C01-HOLD is extended for Arc/P3 held special windups, where a false raw HOLD is not a neutral cancellation. Direct sweeps have a separate admission contract; the source does not authorize synthetic Extra merely because a target is close. R01-CONTACT reuses the existing Defense/Core special owner, with actual sweep value distinct from true defense request and no fake threat.

### 3.5 Context/cache and performance

C02 remains the common current world/targeting/owner lifetime correction. Do not retain native actors or retired action components between callbacks. Cache static metadata separately from live action/weapon/resource snapshot; require same world/slot/start/context and mode/fixed generation. S03 extends existing Core cooperative budget for optional target/zone/group comparison. Actual manual/defensive arbitration, first-surface safety, terminal and receipt settlement are not optional jobs. No new scheduler, no stale global cache, no measured 3 ms claim.

### 3.6 Exact shared source references

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/base_template_settings.lua` - action_inputs, generated unwield and ability actions, hierarchy, generate_action_overrides and generate_wield_chain_actions 11-132, 135-320, 323-376.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_input_hierarchy.lua` - add_missing 43-56.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - _start_action, _finish_action, _check_chain_actions, _check_start_actions 214-247, 266-316, 762-909, 936-988.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_reload_state.lua` - start, fixed_update, _start_reload_state, finish, _update_functionality, _handle_state_transition 24-146.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start, finish, allow_chain_actions, fixed_update, _update_sweep, _is_within_damage_window, _process_hit, _do_damage_to_unit, _damage_profile, _damage_type 207-312, 390-440, 464-550, 895-931, 1330-1505, 1730-1764.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` - native handling templates 409-429, 593-677, 723-780.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua` - M.resolve, effective_action, M.describe, live_description, native observation hook 156-264, 266-309, 314-375, 424-581, 585-648, 862-912.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingConfigurationAndContext.lua` - _weapon_aim_profile 760-1000.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartWeaponProfiles.lua` - native profile handling and weapon preferences 84-167, 210-239.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingDamageAndWeakspots.lua` - _damage_type_for, _estimate_noncrit_damage, native headshot guard 137-174, 242-371, 736.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetEvaluation.lua` - _final_damage_candidates, _select_live_damage_destination, _collect_root_candidates, _evaluate_enemy 114-262, 306-581, 706-923, 1083-1661.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetUtility.lua` - weapon target utility and candidate preferences 35-174.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingZonePolicy.lua` - stabilize 37-111.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingSpreadAdapter.lua` - family_info, ray adapter 115-164.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTrackingAndFire.lua` - _apply_aim, _shot_snapshot, _observe_shot 162-529, 550-654.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTriggerAndLedger.lua` - responsive context, _inject_fire 530-663, 717-790, 977-1110.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua` - _pause_aim_for_defense146, special_value137, smartdefense_enemy_hint 417-445, 1114-1212.
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingWeaponSwitch.lua` - M.new 19-103.
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_01.lua` - _is_hard_user_override 5-35.
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua` - parse_input140, physical takeover 439-484, 1095-1203.

## 4. Per-mark native semantics and concrete production changes

All paths are relative to the audited archive. Native source values below are actual declaration and inherited-contract evidence; the precise live rolled values and game outcomes are not statically asserted. The inventory delta carries the complete per-mark input graph, native source blocks, selected handling/profile references, reload state events, 24 original matrix fields and every historical observation.

### 4.1 `arc_rifle_p1_m1`

Original CSV record 73; original work units: R01-CONTACT, A02-FIRE, A05-MATRIX.
Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/arc_rifle/arc_rifle_p1_m1.lua`.
Native mode: **chain/auto**. Timing: 0.385 both; haptic 0.153846... is not cadence. Base ordinary round usage: 1.

Both fire actions deliberately refer to arc_rifle_p1_m1_hitscan, not the separately declared braced scan. Both chain actions refer to arc_rifle_arc_chain_lightning_link_damage, not the separately declared brace damage profile. The brace changes the live chain template (base one vs two jumps), not a guessed ordinary damage multiplier. Chain action is a one-round hitscan, not Psyker stream. Actual post-hit root selection is furthest live valid hit, or fallback from last dead hit. One unbounded false-HOLD light bash at native chain time 0.25; no heavy chain in this windup. Retain the one-lane special and use existing cancel owner.

Native inheritance and exact transitions:
- `action_wield` L287-305: kind = "wield", (L290); total_time = 0.45, (L291).
- `action_shoot_hip` L306-380: ammunition_usage = 1, (L307); kind = "shoot_hit_scan", (L311); start_input = "shoot", (L316); stop_input = "shoot_release", (L317); weapon_chain_lightning_template = "arc_rifle_p1_arc", (L319); weapon_handling_template = "arc_rifle_p1_m1_full_auto", (L320); total_time = math.huge, (L321); hit_scan_template = HitScanTemplates.arc_rifle_p1_m1_hitscan, (L351); damage_type = damage_types.arc_rifle, (L352); damage_profile = DamageProfileTemplates.arc_rifle_arc_chain_lightning_link_damage, (L356); damage_type = damage_types.arc_chain, (L357).
- `action_shoot_braced` L381-460: ammunition_usage = 1, (L382); kind = "shoot_hit_scan", (L386); start_input = "brace_shoot", (L391); stop_input = "shoot_release", (L392); weapon_chain_lightning_template = "arc_rifle_p1_arc_braced", (L394); weapon_handling_template = "arc_rifle_p1_m1_braced", (L395); total_time = math.huge, (L396); hit_scan_template = HitScanTemplates.arc_rifle_p1_m1_hitscan, (L426); damage_type = damage_types.arc_rifle, (L427); damage_profile = DamageProfileTemplates.arc_rifle_arc_chain_lightning_link_damage, (L431); damage_type = damage_types.arc_chain, (L432).
- `action_brace` L461-504: kind = "aim", (L462); start_input = "brace", (L463); total_time = 0.75, (L464).
- `action_unbrace` L505-524: kind = "unaim", (L506); start_input = "brace_release", (L507); total_time = 0.5, (L508).
- `action_reload` L525-616: kind = "reload_state", (L528); start_input = "reload", (L530); total_time = 6, (L532); weapon_handling_template = "time_scale_1", (L533).
- `action_bash_start` L617-683: kind = "windup", (L623); start_input = "special_action_hold", (L626); total_time = math.huge, (L629).
- `action_bash` L684-774: damage_window_end = 0.3, (L689); damage_window_start = 0.13333333333333333, (L690); kind = "sweep", (L695); start_input = nil, (L698); total_time = 1.1, (L700); weapon_handling_template = "time_scale_1", (L702); damage_profile = DamageProfileTemplates.shotgun_weapon_special_bash_light, (L767).
- Input `shoot` L70-78: buffer_time = 0.35, input_sequence = { { input = "action_one_hold", value = true, }, },.
- Input `brace_shoot` L89-98: buffer_time = 0, clear_input_queue = true, input_sequence = { { input = "action_one_hold", value = true, }, },.
- Input `special_action` L150-158: buffer_time = 0.2, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input `special_action_hold` L159-168: buffer_time = 0.2, input_sequence = { { hold_input = "weapon_extra_hold", input = "weapon_extra_hold", value = true, }, },.
- Input `special_action_light` L179-188: buffer_time = 0.3, max_queue = 1, input_sequence = { { input = "weapon_extra_hold", value = false, }, },.
- Input `weapon_special` L1034-1037: header = "weapon_bash", icon = "melee_hand",.
- Input hierarchy L193-282; native merge/generator call sites: L191: table.add_missing(weapon_template.action_inputs, BaseTemplateSettings.action_inputs); L284: ActionInputHierarchy.add_missing(weapon_template.action_input_hierarchy, BaseTemplateSettings.action_input_hierarchy); L299: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L361: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L436: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L483: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L510: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L606: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L665: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L738: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L775: action_inspect = BaseTemplateSettings.generate_inspect_action(),; L776: action_inspect_3p = BaseTemplateSettings.generate_inspect_3p_action(),; L892: table.add_missing(weapon_template.actions, BaseTemplateSettings.actions).
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/arc_rifle/settings_templates/arc_rifle_hitscan_templates.lua` L10-30, `hitscan_templates.arc_rifle_p1_m1_hitscan`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/arc_rifle/settings_templates/arc_rifle_damage_profile_templates.lua` L73-155, `damage_templates.arc_rifle_p1_m1_damage`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/arc_rifle/settings_templates/arc_rifle_damage_profile_templates.lua` L239-344, `damage_templates.arc_rifle_arc_chain_lightning_link_damage`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_damage_profile_templates.lua` L1910-2003, `damage_templates.shotgun_weapon_special_bash_light`. Actual source block retained in delta.
- action_shoot_hip: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L656-670, `arc_rifle_p1_m1_full_auto`.
- action_shoot_braced: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L671-685, `arc_rifle_p1_m1_braced`.
- Reload: template binding L896; `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/reload_templates/arc_rifle_reload_template.lua`; native refill/transition event lines 13, 14, 15, 16, 19, 23, 27, 31, 35, 46, 51, 52, 53, 56, 60, 64, 68, 78, 82, 83, 84, 87, 91, 95, 104, 108, 109, 110, 113, 117, 125. ActionReloadState shared contract in section 3.

**Supported production behavior:** SmartFireCycle.resolve + effective_action + live_description read actual native action/handling; _weapon_aim_profile supplies active mode to _estimate_noncrit_damage, native target armor, spread and priority; ResponsiveTrigger + native parser already implement primary route. See shared path and exact per-record caveats.

**Required implementation:**
- Confirm exact native single-config generation and emission/debit/terminal via R01-NATIVE-RECEIPT; retain existing responsive routing and native cadence.
- Apply C02-CONTEXT and S03-BUDGET shared lifetime/budget changes only at existing owners. No independent scheduler.
- Extend existing R01-CONTACT: exact held_arc route, native parser admission, actual effect timing/armor and opportunity value, shared input owner and cancellation; no competing writer.
- Pass exact active hitscan collision_tests into existing first-surface/safety owner; preserve native range, static blocker, current hostile relation and no guessed hit.
- Add a bounded current chain opportunity to existing AoE owner from live chain settings and eligible native jump edges; preserve primary direct value.

**Acceptance:** 24 original fields; 20 original mapped/registered, 4 native absence proof required, 0 original unmapped. 42 historical positions in 13 matching groups. Exact per-field future assertions and case mapping are in the delta, not counted as current PASS.

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED (shared receipt ownership plus only the specifically applicable changes). Units: R01-NATIVE-RECEIPT, C01-HOLD, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, R01-CONTACT, R01-HITSCAN-GEOMETRY, R01-ARC-VALUE.

### 4.2 `autogun_p1_m1`

Original CSV record 74; original work units: A02-FIRE, A05-MATRIX.
Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p1_m1.lua`.
Native mode: **hitscan/auto**. Timing: 0.14 -> 0.12 both. Base ordinary round usage: 1.

Both auto actions use the same assault damage template with explicit scan power 700; ADS changes native aim/spread/recoil, not base power. The slow handling is independent of M2 and M3. Flashlight toggle is state only; no damaging contact lane, no offensive Extra request. Manual toggle cannot be interpreted as special ammo.

Native inheritance and exact transitions:
- `action_wield` L218-245: kind = "ranged_wield", (L220); total_time = 1, (L221).
- `action_shoot_hip` L246-319: ammunition_usage = 1, (L247); kind = "shoot_hit_scan", (L250); start_input = "shoot", (L253); stop_input = "shoot_release", (L254); weapon_handling_template = "autogun_full_auto_slow", (L256); total_time = math.huge, (L257); hit_scan_template = HitScanTemplates.autogun_p1_m1_bullet, (L292); damage_type = damage_types.auto_bullet, (L293).
- `action_shoot_zoomed` L320-388: ammunition_usage = 1, (L321); kind = "shoot_hit_scan", (L323); start_input = "zoom_shoot", (L325); stop_input = "shoot_release", (L326); weapon_handling_template = "autogun_full_auto_slow", (L327); total_time = math.huge, (L328); hit_scan_template = HitScanTemplates.autogun_p1_m1_bullet, (L363); damage_type = damage_types.auto_bullet, (L364).
- `action_zoom` L389-408: kind = "aim", (L390); start_input = "zoom", (L391); total_time = 0.3, (L392).
- `action_unzoom` L409-426: kind = "unaim", (L410); start_input = "zoom_release", (L411); total_time = 0.2, (L412).
- `action_reload` L427-481: kind = "reload_state", (L430); start_input = "reload", (L432); total_time = 3.3, (L434); weapon_handling_template = "time_scale_1_2", (L435).
- `action_toggle_flashlight` L482-499: activation_time = 0, (L483); kind = "toggle_special", (L486); start_input = "weapon_special", (L488); total_time = 0.2, (L489).
- `action_toggle_flashlight_zoom` L500-519: activation_time = 0, (L501); kind = "toggle_special", (L503); start_input = "zoom_weapon_special", (L505); total_time = 0.2, (L506).
- Input `shoot` L36-44: buffer_time = 0.25, input_sequence = { { input = "action_one_hold", value = true, }, },.
- Input `zoom_shoot` L55-63: buffer_time = 0.12, input_sequence = { { input = "action_one_hold", value = true, }, },.
- Input `weapon_special` L114-122: buffer_time = 0.4, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input `zoom_weapon_special` L123-132: buffer_time = 0.26, max_queue = 2, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input hierarchy L137-213; native merge/generator call sites: L135: table.add_missing(weapon_template.action_inputs, BaseTemplateSettings.action_inputs); L215: ActionInputHierarchy.add_missing(weapon_template.action_input_hierarchy, BaseTemplateSettings.action_input_hierarchy); L231: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L296: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L378: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L398: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L417: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L471: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L491: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L511: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L570: action_inspect_3p = BaseTemplateSettings.generate_inspect_3p_action(nil, "inspect_start"),; L573: table.add_missing(weapon_template.actions, BaseTemplateSettings.actions).
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_hitscan_templates.lua` L27-35, `hitscan_templates.autogun_p1_m1_bullet`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L26-139, `damage_templates.default_autogun_assault`. Actual source block retained in delta.
- action_shoot_hip: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L628-641, `autogun_full_auto_slow`.
- action_shoot_zoomed: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L628-641, `autogun_full_auto_slow`.
- Reload: template binding L581; `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/reload_templates/autogun_reload_template.lua`; native refill/transition event lines 11, 12, 13, 20, 25, 26, 27, 33, 37, 38, 39, 44. ActionReloadState shared contract in section 3.

**Supported production behavior:** SmartFireCycle.resolve + effective_action + live_description read actual native action/handling; _weapon_aim_profile supplies active mode to _estimate_noncrit_damage, native target armor, spread and priority; ResponsiveTrigger + native parser already implement primary route. See shared path and exact per-record caveats.

**Required implementation:**
- Confirm exact native single-config generation and emission/debit/terminal via R01-NATIVE-RECEIPT; retain existing responsive routing and native cadence.
- Apply C02-CONTEXT and S03-BUDGET shared lifetime/budget changes only at existing owners. No independent scheduler.

**Acceptance:** 24 original fields; 20 original mapped/registered, 4 native absence proof required, 0 original unmapped. 42 historical positions in 13 matching groups. Exact per-field future assertions and case mapping are in the delta, not counted as current PASS.

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED (shared receipt ownership plus only the specifically applicable changes). Units: R01-NATIVE-RECEIPT, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX.

### 4.3 `autogun_p1_m2`

Original CSV record 75; original work units: A02-FIRE, A05-MATRIX.
Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p1_m2.lua`.
Native mode: **hitscan/auto**. Timing: 0.085 -> 0.065 both. Base ordinary round usage: 1.

The scan explicitly selects power 385 and autogun_p1_m2, a cloned assault profile with per-armor near/far and other overrides at 520-587. Do not copy M1 damage or slow cadence. Both fire actions use fast handling; the different reload handling time_scale_1_3 remains native. Flashlight is state-only.

Native inheritance and exact transitions:
- `action_wield` L217-244: kind = "ranged_wield", (L219); total_time = 1, (L220).
- `action_shoot_hip` L245-318: ammunition_usage = 1, (L246); kind = "shoot_hit_scan", (L249); start_input = "shoot", (L252); stop_input = "shoot_release", (L253); weapon_handling_template = "autogun_full_auto_fast", (L255); total_time = math.huge, (L256); hit_scan_template = HitScanTemplates.autogun_p1_m2_bullet, (L291); damage_type = damage_types.auto_bullet, (L292).
- `action_shoot_zoomed` L319-387: ammunition_usage = 1, (L320); kind = "shoot_hit_scan", (L322); start_input = "zoom_shoot", (L324); stop_input = "shoot_release", (L325); weapon_handling_template = "autogun_full_auto_fast", (L326); total_time = math.huge, (L327); hit_scan_template = HitScanTemplates.autogun_p1_m2_bullet, (L362); damage_type = damage_types.auto_bullet, (L363).
- `action_zoom` L388-407: kind = "aim", (L389); start_input = "zoom", (L390); total_time = 0.3, (L391).
- `action_unzoom` L408-425: kind = "unaim", (L409); start_input = "zoom_release", (L410); total_time = 0.2, (L411).
- `action_reload` L426-479: kind = "reload_state", (L428); start_input = "reload", (L430); total_time = 3.3, (L432); weapon_handling_template = "time_scale_1_3", (L433).
- `action_toggle_flashlight` L480-497: activation_time = 0, (L481); kind = "toggle_special", (L484); start_input = "weapon_special", (L486); total_time = 0.2, (L487).
- `action_toggle_flashlight_zoom` L498-517: activation_time = 0, (L499); kind = "toggle_special", (L501); start_input = "zoom_weapon_special", (L503); total_time = 0.2, (L504).
- Input `shoot` L35-43: buffer_time = 0.25, input_sequence = { { input = "action_one_hold", value = true, }, },.
- Input `zoom_shoot` L54-62: buffer_time = 0.12, input_sequence = { { input = "action_one_hold", value = true, }, },.
- Input `weapon_special` L113-121: buffer_time = 0.4, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input `zoom_weapon_special` L122-131: buffer_time = 0.26, max_queue = 2, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input hierarchy L136-212; native merge/generator call sites: L134: table.add_missing(weapon_template.action_inputs, BaseTemplateSettings.action_inputs); L214: ActionInputHierarchy.add_missing(weapon_template.action_input_hierarchy, BaseTemplateSettings.action_input_hierarchy); L230: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L295: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L377: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L397: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L416: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L469: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L489: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L509: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L568: action_inspect_3p = BaseTemplateSettings.generate_inspect_3p_action(nil, "inspect_start"),; L571: table.add_missing(weapon_template.actions, BaseTemplateSettings.actions).
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_hitscan_templates.lua` L18-26, `hitscan_templates.autogun_p1_m2_bullet`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L520-587, `overrides.autogun_p1_m2`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L26-139, `damage_templates.default_autogun_assault`. Actual source block retained in delta.
- action_shoot_hip: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L642-655, `autogun_full_auto_fast`.
- action_shoot_zoomed: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L642-655, `autogun_full_auto_fast`.
- Reload: template binding L579; `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/reload_templates/autogun_reload_template.lua`; native refill/transition event lines 11, 12, 13, 20, 25, 26, 27, 33, 37, 38, 39, 44. ActionReloadState shared contract in section 3.

**Supported production behavior:** SmartFireCycle.resolve + effective_action + live_description read actual native action/handling; _weapon_aim_profile supplies active mode to _estimate_noncrit_damage, native target armor, spread and priority; ResponsiveTrigger + native parser already implement primary route. See shared path and exact per-record caveats.

**Required implementation:**
- Confirm exact native single-config generation and emission/debit/terminal via R01-NATIVE-RECEIPT; retain existing responsive routing and native cadence.
- Apply C02-CONTEXT and S03-BUDGET shared lifetime/budget changes only at existing owners. No independent scheduler.

**Acceptance:** 24 original fields; 20 original mapped/registered, 4 native absence proof required, 0 original unmapped. 42 historical positions in 13 matching groups. Exact per-field future assertions and case mapping are in the delta, not counted as current PASS.

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED (shared receipt ownership plus only the specifically applicable changes). Units: R01-NATIVE-RECEIPT, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX.

### 4.4 `autogun_p1_m3`

Original CSV record 76; original work units: A02-FIRE, A05-MATRIX.
Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p1_m3.lua`.
Native mode: **hitscan/auto**. Timing: 0.11 -> 0.09 both. Base ordinary round usage: 1.

Uses default_autogun_bullet and default_autogun_assault, without the explicit 700/385 scan overrides. Action.power_level resolves the default native power. Intermediate auto rate, same scan in both modes. Keep both physical flashlight transitions; no contact policy to add.

Native inheritance and exact transitions:
- `action_wield` L217-244: kind = "ranged_wield", (L219); total_time = 1, (L220).
- `action_shoot_hip` L245-318: ammunition_usage = 1, (L246); kind = "shoot_hit_scan", (L249); start_input = "shoot", (L252); stop_input = "shoot_release", (L253); weapon_handling_template = "autogun_full_auto", (L255); total_time = math.huge, (L256); hit_scan_template = HitScanTemplates.default_autogun_bullet, (L291); damage_type = damage_types.auto_bullet, (L292).
- `action_shoot_zoomed` L319-387: ammunition_usage = 1, (L320); kind = "shoot_hit_scan", (L322); start_input = "zoom_shoot", (L324); stop_input = "shoot_release", (L325); weapon_handling_template = "autogun_full_auto", (L326); total_time = math.huge, (L327); hit_scan_template = HitScanTemplates.default_autogun_bullet, (L362); damage_type = damage_types.auto_bullet, (L363).
- `action_zoom` L388-407: kind = "aim", (L389); start_input = "zoom", (L390); total_time = 0.3, (L391).
- `action_unzoom` L408-425: kind = "unaim", (L409); start_input = "zoom_release", (L410); total_time = 0.2, (L411).
- `action_reload` L426-480: kind = "reload_state", (L429); start_input = "reload", (L431); total_time = 3.3, (L433); weapon_handling_template = "time_scale_1_2", (L434).
- `action_toggle_flashlight` L481-498: activation_time = 0, (L482); kind = "toggle_special", (L485); start_input = "weapon_special", (L487); total_time = 0.2, (L488).
- `action_toggle_flashlight_zoom` L499-518: activation_time = 0, (L500); kind = "toggle_special", (L502); start_input = "zoom_weapon_special", (L504); total_time = 0.2, (L505).
- Input `shoot` L35-43: buffer_time = 0.25, input_sequence = { { input = "action_one_hold", value = true, }, },.
- Input `zoom_shoot` L54-62: buffer_time = 0.12, input_sequence = { { input = "action_one_hold", value = true, }, },.
- Input `weapon_special` L113-121: buffer_time = 0.4, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input `zoom_weapon_special` L122-131: buffer_time = 0.26, max_queue = 2, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input hierarchy L136-212; native merge/generator call sites: L134: table.add_missing(weapon_template.action_inputs, BaseTemplateSettings.action_inputs); L214: ActionInputHierarchy.add_missing(weapon_template.action_input_hierarchy, BaseTemplateSettings.action_input_hierarchy); L230: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L295: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L377: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L397: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L416: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L470: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L490: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L510: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L569: action_inspect_3p = BaseTemplateSettings.generate_inspect_3p_action(nil, "inspect_start"),; L572: table.add_missing(weapon_template.actions, BaseTemplateSettings.actions).
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_hitscan_templates.lua` L10-17, `hitscan_templates.default_autogun_bullet`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L26-139, `damage_templates.default_autogun_assault`. Actual source block retained in delta.
- action_shoot_hip: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L614-627, `autogun_full_auto`.
- action_shoot_zoomed: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L614-627, `autogun_full_auto`.
- Reload: template binding L580; `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/reload_templates/autogun_reload_template.lua`; native refill/transition event lines 11, 12, 13, 20, 25, 26, 27, 33, 37, 38, 39, 44. ActionReloadState shared contract in section 3.

**Supported production behavior:** SmartFireCycle.resolve + effective_action + live_description read actual native action/handling; _weapon_aim_profile supplies active mode to _estimate_noncrit_damage, native target armor, spread and priority; ResponsiveTrigger + native parser already implement primary route. See shared path and exact per-record caveats.

**Required implementation:**
- Confirm exact native single-config generation and emission/debit/terminal via R01-NATIVE-RECEIPT; retain existing responsive routing and native cadence.
- Apply C02-CONTEXT and S03-BUDGET shared lifetime/budget changes only at existing owners. No independent scheduler.

**Acceptance:** 24 original fields; 20 original mapped/registered, 4 native absence proof required, 0 original unmapped. 42 historical positions in 13 matching groups. Exact per-field future assertions and case mapping are in the delta, not counted as current PASS.

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED (shared receipt ownership plus only the specifically applicable changes). Units: R01-NATIVE-RECEIPT, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX.

### 4.5 `autogun_p2_m1`

Original CSV record 77; original work units: R01-CONTACT, A02-FIRE, A05-MATRIX.
Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p2_m1.lua`.
Native mode: **hitscan/auto**. Timing: 0.10 -> 0.08 both. Base ordinary round usage: 1.

The damage profile clones default_autogun_snp and overrides mark fields; brace/zoom and hip both use its own p2_m1 handling. Native action_push is a damaging sweep with is_push semantics, not ActionPush alone. The firing ADS branch has a special chain gate; no early release past native permission. Compare admitted sweep with current ordinary opportunity, not a fictional free repeated push.

Native inheritance and exact transitions:
- `action_wield` L209-240: kind = "ranged_wield", (L211); total_time = 1, (L212).
- `action_shoot_hip` L241-309: ammunition_usage = 1, (L242); kind = "shoot_hit_scan", (L245); start_input = "shoot", (L248); stop_input = "shoot_release", (L249); weapon_handling_template = "autogun_p2_m1", (L250); total_time = math.huge, (L251); hit_scan_template = HitScanTemplates.autogun_p2_m1_bullet, (L286); damage_type = damage_types.auto_bullet, (L287).
- `action_shoot_zoomed` L310-382: ammunition_usage = 1, (L311); kind = "shoot_hit_scan", (L312); start_input = "zoom_shoot", (L315); stop_input = "shoot_release", (L316); weapon_handling_template = "autogun_p2_m1", (L318); total_time = math.huge, (L319); hit_scan_template = HitScanTemplates.autogun_p2_m1_bullet, (L361); damage_type = damage_types.auto_bullet, (L362).
- `action_zoom` L383-403: kind = "aim", (L384); start_input = "zoom", (L385); total_time = 0.5, (L386).
- `action_unzoom` L404-417: kind = "unaim", (L405); start_input = "zoom_release", (L406); total_time = 0.2, (L407).
- `action_reload` L418-480: kind = "reload_state", (L421); start_input = "reload", (L423); total_time = 3.2, (L425).
- `action_push` L481-575: damage_window_end = 0.3, (L486); damage_window_start = 0.13333333333333333, (L487); kind = "sweep", (L492); start_input = "special_action", (L495); total_time = 1.1, (L497); weapon_handling_template = "time_scale_1_1", (L499); damage_profile = DamageProfileTemplates.autogun_weapon_special_bash, (L568).
- Input `shoot` L33-41: buffer_time = 0.25, input_sequence = { { input = "action_one_hold", value = true, }, },.
- Input `zoom_shoot` L52-60: buffer_time = 0.26, input_sequence = { { input = "action_one_hold", value = true, }, },.
- Input `special_action` L111-119: buffer_time = 0.2, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input `weapon_special` L875-878: header = "weapon_bash", icon = "melee_hand",.
- Input hierarchy L124-204; native merge/generator call sites: L122: table.add_missing(weapon_template.action_inputs, BaseTemplateSettings.action_inputs); L206: ActionInputHierarchy.add_missing(weapon_template.action_input_hierarchy, BaseTemplateSettings.action_input_hierarchy); L222: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L290: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L365: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L391: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L412: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L461: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L535: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L626: action_inspect_3p = BaseTemplateSettings.generate_inspect_3p_action(nil, "inspect_start"),; L629: table.add_missing(weapon_template.actions, BaseTemplateSettings.actions).
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_hitscan_templates.lua` L69-76, `hitscan_templates.autogun_p2_m1_bullet`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L588-622, `overrides.autogun_p2_m1`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L238-322, `damage_templates.default_autogun_snp`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L891-935, `damage_templates.autogun_weapon_special_bash`. Actual source block retained in delta.
- action_shoot_hip: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L723-736, `autogun_p2_m1`.
- action_shoot_zoomed: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L723-736, `autogun_p2_m1`.
- Reload: template binding L637; `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/reload_templates/autogun_ak_reload_template.lua`; native refill/transition event lines 11, 12, 13, 20, 25, 26, 27, 33, 37, 38, 39, 44. ActionReloadState shared contract in section 3.

**Supported production behavior:** SmartFireCycle.resolve + effective_action + live_description read actual native action/handling; _weapon_aim_profile supplies active mode to _estimate_noncrit_damage, native target armor, spread and priority; ResponsiveTrigger + native parser already implement primary route. See shared path and exact per-record caveats.

**Required implementation:**
- Confirm exact native single-config generation and emission/debit/terminal via R01-NATIVE-RECEIPT; retain existing responsive routing and native cadence.
- Apply C02-CONTEXT and S03-BUDGET shared lifetime/budget changes only at existing owners. No independent scheduler.
- Extend existing R01-CONTACT: exact direct route, native parser admission, actual effect timing/armor and opportunity value, shared input owner and cancellation; no competing writer.

**Acceptance:** 24 original fields; 20 original mapped/registered, 4 native absence proof required, 0 original unmapped. 42 historical positions in 13 matching groups. Exact per-field future assertions and case mapping are in the delta, not counted as current PASS.

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED (shared receipt ownership plus only the specifically applicable changes). Units: R01-NATIVE-RECEIPT, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, R01-CONTACT.

### 4.6 `autogun_p2_m2`

Original CSV record 78; original work units: R01-CONTACT, A02-FIRE, A05-MATRIX.
Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p2_m2.lua`.
Native mode: **hitscan/auto**. Timing: hip 0.10 -> 0.08; ADS 0.08 -> 0.06. Base ordinary round usage: 1.

Own SNP-derived profile and p2_m2_hip versus p2_m2 handling: genuine faster ADS cadence. Unlike M1/M3, the zoomed firing action does not provide the same direct special edge; native parser/chain must prove the boundary after stopping. Do not synthesize zoom release or grant a contact while current action rejects it. Sweep has its own recovery and timing.

Native inheritance and exact transitions:
- `action_wield` L210-237: kind = "ranged_wield", (L212); total_time = 1, (L213).
- `action_shoot_hip` L238-306: ammunition_usage = 1, (L239); kind = "shoot_hit_scan", (L242); start_input = "shoot", (L245); stop_input = "shoot_release", (L246); weapon_handling_template = "autogun_p2_m2_hip", (L247); total_time = math.huge, (L248); hit_scan_template = HitScanTemplates.autogun_p2_m2_bullet, (L283); damage_type = damage_types.auto_bullet, (L284).
- `action_shoot_zoomed` L307-371: ammunition_usage = 1, (L308); kind = "shoot_hit_scan", (L309); start_input = "zoom_shoot", (L312); stop_input = "shoot_release", (L313); weapon_handling_template = "autogun_p2_m2", (L315); total_time = math.huge, (L316); hit_scan_template = HitScanTemplates.autogun_p2_m2_bullet, (L354); damage_type = damage_types.auto_bullet, (L355).
- `action_zoom` L372-392: kind = "aim", (L373); start_input = "zoom", (L374); total_time = 0.5, (L375).
- `action_unzoom` L393-406: kind = "unaim", (L394); start_input = "zoom_release", (L395); total_time = 0.2, (L396).
- `action_reload` L407-466: kind = "reload_state", (L408); start_input = "reload", (L409); total_time = 3.2, (L411).
- `action_push` L467-561: damage_window_end = 0.3, (L472); damage_window_start = 0.13333333333333333, (L473); kind = "sweep", (L478); start_input = "special_action", (L481); total_time = 1.1, (L483); weapon_handling_template = "time_scale_1_1", (L485); damage_profile = DamageProfileTemplates.autogun_weapon_special_bash, (L554).
- Input `shoot` L35-43: buffer_time = 0.25, input_sequence = { { input = "action_one_hold", value = true, }, },.
- Input `zoom_shoot` L54-62: buffer_time = 0.26, input_sequence = { { input = "action_one_hold", value = true, }, },.
- Input `special_action` L112-120: buffer_time = 0.2, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input `weapon_special` L918-921: header = "weapon_bash", icon = "melee_hand",.
- Input hierarchy L125-205; native merge/generator call sites: L123: table.add_missing(weapon_template.action_inputs, BaseTemplateSettings.action_inputs); L207: ActionInputHierarchy.add_missing(weapon_template.action_input_hierarchy, BaseTemplateSettings.action_input_hierarchy); L223: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L287: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L358: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L380: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L401: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L447: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L521: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L612: action_inspect_3p = BaseTemplateSettings.generate_inspect_3p_action(nil, "inspect_start"),; L615: table.add_missing(weapon_template.actions, BaseTemplateSettings.actions).
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_hitscan_templates.lua` L77-84, `hitscan_templates.autogun_p2_m2_bullet`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L623-657, `overrides.autogun_p2_m2`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L238-322, `damage_templates.default_autogun_snp`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L891-935, `damage_templates.autogun_weapon_special_bash`. Actual source block retained in delta.
- action_shoot_hip: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L751-764, `autogun_p2_m2_hip`.
- action_shoot_zoomed: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L737-750, `autogun_p2_m2`.
- Reload: template binding L623; `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/reload_templates/autogun_ak_reload_template.lua`; native refill/transition event lines 11, 12, 13, 20, 25, 26, 27, 33, 37, 38, 39, 44. ActionReloadState shared contract in section 3.

**Supported production behavior:** SmartFireCycle.resolve + effective_action + live_description read actual native action/handling; _weapon_aim_profile supplies active mode to _estimate_noncrit_damage, native target armor, spread and priority; ResponsiveTrigger + native parser already implement primary route. See shared path and exact per-record caveats.

**Required implementation:**
- Confirm exact native single-config generation and emission/debit/terminal via R01-NATIVE-RECEIPT; retain existing responsive routing and native cadence.
- Apply C02-CONTEXT and S03-BUDGET shared lifetime/budget changes only at existing owners. No independent scheduler.
- Extend existing R01-CONTACT: exact direct route, native parser admission, actual effect timing/armor and opportunity value, shared input owner and cancellation; no competing writer.

**Acceptance:** 24 original fields; 20 original mapped/registered, 4 native absence proof required, 0 original unmapped. 42 historical positions in 13 matching groups. Exact per-field future assertions and case mapping are in the delta, not counted as current PASS.

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED (shared receipt ownership plus only the specifically applicable changes). Units: R01-NATIVE-RECEIPT, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, R01-CONTACT.

### 4.7 `autogun_p2_m3`

Original CSV record 79; original work units: R01-CONTACT, A02-FIRE, A05-MATRIX.
Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p2_m3.lua`.
Native mode: **hitscan/auto**. Timing: 0.13 -> 0.11 both. Base ordinary round usage: 1.

SNP-derived M3 profile and slow p2_m3 handling; preserve separate per-mark near/far damage and suppression. Same damaging sweep contract as M1, including ADS chain timing; use current handler/native branch, not family-wide cooldown.

Native inheritance and exact transitions:
- `action_wield` L209-240: kind = "ranged_wield", (L211); total_time = 1, (L212).
- `action_shoot_hip` L241-309: ammunition_usage = 1, (L242); kind = "shoot_hit_scan", (L245); start_input = "shoot", (L248); stop_input = "shoot_release", (L249); weapon_handling_template = "autogun_p2_m3", (L250); total_time = math.huge, (L251); hit_scan_template = HitScanTemplates.autogun_p2_m3_bullet, (L286); damage_type = damage_types.auto_bullet, (L287).
- `action_shoot_zoomed` L310-382: ammunition_usage = 1, (L311); kind = "shoot_hit_scan", (L312); start_input = "zoom_shoot", (L315); stop_input = "shoot_release", (L316); weapon_handling_template = "autogun_p2_m3", (L318); total_time = math.huge, (L319); hit_scan_template = HitScanTemplates.autogun_p2_m3_bullet, (L361); damage_type = damage_types.auto_bullet, (L362).
- `action_zoom` L383-403: kind = "aim", (L384); start_input = "zoom", (L385); total_time = 0.5, (L386).
- `action_unzoom` L404-417: kind = "unaim", (L405); start_input = "zoom_release", (L406); total_time = 0.2, (L407).
- `action_reload` L418-480: kind = "reload_state", (L421); start_input = "reload", (L423); total_time = 3.2, (L425).
- `action_push` L481-575: damage_window_end = 0.3, (L486); damage_window_start = 0.13333333333333333, (L487); kind = "sweep", (L492); start_input = "special_action", (L495); total_time = 1.1, (L497); weapon_handling_template = "time_scale_1_1", (L499); damage_profile = DamageProfileTemplates.autogun_weapon_special_bash, (L568).
- Input `shoot` L33-41: buffer_time = 0.25, input_sequence = { { input = "action_one_hold", value = true, }, },.
- Input `zoom_shoot` L52-60: buffer_time = 0.26, input_sequence = { { input = "action_one_hold", value = true, }, },.
- Input `special_action` L111-119: buffer_time = 0.2, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input `weapon_special` L872-875: header = "weapon_bash", icon = "melee_hand",.
- Input hierarchy L124-204; native merge/generator call sites: L122: table.add_missing(weapon_template.action_inputs, BaseTemplateSettings.action_inputs); L206: ActionInputHierarchy.add_missing(weapon_template.action_input_hierarchy, BaseTemplateSettings.action_input_hierarchy); L222: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L290: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L365: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L391: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L412: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L461: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L535: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L626: action_inspect_3p = BaseTemplateSettings.generate_inspect_3p_action(nil, "inspect_start"),; L629: table.add_missing(weapon_template.actions, BaseTemplateSettings.actions).
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_hitscan_templates.lua` L85-92, `hitscan_templates.autogun_p2_m3_bullet`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L658-696, `overrides.autogun_p2_m3`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L238-322, `damage_templates.default_autogun_snp`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L891-935, `damage_templates.autogun_weapon_special_bash`. Actual source block retained in delta.
- action_shoot_hip: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L765-778, `autogun_p2_m3`.
- action_shoot_zoomed: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L765-778, `autogun_p2_m3`.
- Reload: template binding L637; `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/reload_templates/autogun_ak_reload_template.lua`; native refill/transition event lines 11, 12, 13, 20, 25, 26, 27, 33, 37, 38, 39, 44. ActionReloadState shared contract in section 3.

**Supported production behavior:** SmartFireCycle.resolve + effective_action + live_description read actual native action/handling; _weapon_aim_profile supplies active mode to _estimate_noncrit_damage, native target armor, spread and priority; ResponsiveTrigger + native parser already implement primary route. See shared path and exact per-record caveats.

**Required implementation:**
- Confirm exact native single-config generation and emission/debit/terminal via R01-NATIVE-RECEIPT; retain existing responsive routing and native cadence.
- Apply C02-CONTEXT and S03-BUDGET shared lifetime/budget changes only at existing owners. No independent scheduler.
- Extend existing R01-CONTACT: exact direct route, native parser admission, actual effect timing/armor and opportunity value, shared input owner and cancellation; no competing writer.

**Acceptance:** 24 original fields; 20 original mapped/registered, 4 native absence proof required, 0 original unmapped. 42 historical positions in 13 matching groups. Exact per-field future assertions and case mapping are in the delta, not counted as current PASS.

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED (shared receipt ownership plus only the specifically applicable changes). Units: R01-NATIVE-RECEIPT, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, R01-CONTACT.

### 4.8 `autogun_p3_m1`

Original CSV record 80; original work units: R01-CONTACT, A02-FIRE, A05-MATRIX.
Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p3_m1.lua`.
Native mode: **hitscan/burst**. Timing: 3 shots, 0.10 interval; self-chain 0.45. Base ordinary round usage: 1.

Pressed raw input starts exactly three native emissions, then terminal shot; no synthetic hold as a substitute for another burst. Native dynamic sphere radius 0.035. Light uses false HOLD within 0.25 and immediate chain; heavy requires true HOLD duration 0.25 then false in 1.5 window and chain_time 0.35. Separate heavy profile and handling. Existing special_sweep controlled route cannot establish both release lanes.

Native inheritance and exact transitions:
- `action_wield` L239-266: kind = "ranged_wield", (L241); total_time = 1, (L242).
- `action_shoot_hip` L267-352: ammunition_usage = 1, (L270); kind = "shoot_hit_scan", (L273); start_input = "shoot", (L277); total_time = 0.75, (L278); weapon_handling_template = "autogun_triple_burst", (L280); hit_scan_template = HitScanTemplates.autogun_p3_m1_bullet, (L323); damage_type = damage_types.auto_bullet, (L324).
- `action_shoot_zoomed` L353-416: ammunition_usage = 1, (L354); kind = "shoot_hit_scan", (L355); start_input = "zoom_shoot", (L358); total_time = 0.75, (L359); weapon_handling_template = "autogun_triple_burst", (L360); hit_scan_template = HitScanTemplates.autogun_p3_m1_bullet, (L391); damage_type = damage_types.auto_bullet, (L392).
- `action_zoom` L417-435: kind = "aim", (L418); start_input = "zoom", (L419); total_time = 0.3, (L420).
- `action_unzoom` L436-450: kind = "unaim", (L437); start_input = "zoom_release", (L438); total_time = 0.2, (L439).
- `action_reload` L451-509: kind = "reload_state", (L452); start_input = "reload", (L453); total_time = 3.3, (L455).
- `action_bash_start` L510-582: kind = "windup", (L515); start_input = "special_action_hold", (L518); total_time = math.huge, (L521).
- `action_bash` L583-676: damage_window_end = 0.3, (L587); damage_window_start = 0.13333333333333333, (L588); kind = "sweep", (L593); start_input = nil, (L596); total_time = 1.1, (L598); weapon_handling_template = "time_scale_1_2", (L600); damage_profile = DamageProfileTemplates.autogun_weapon_special_bash, (L669).
- `action_bash_heavy` L677-770: damage_window_end = 0.3, (L681); damage_window_start = 0.2, (L682); kind = "sweep", (L687); start_input = nil, (L690); total_time = 1.1, (L692); weapon_handling_template = "time_scale_1_3", (L694); damage_profile = DamageProfileTemplates.autogun_weapon_special_bash_heavy, (L763).
- Input `shoot` L35-44: buffer_time = 0.25, max_queue = 1, input_sequence = { { input = "action_one_pressed", value = true, }, },.
- Input `zoom_shoot` L55-64: buffer_time = 0.12, max_queue = 1, input_sequence = { { input = "action_one_pressed", value = true, }, },.
- Input `special_action` L114-122: buffer_time = 0.2, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input `special_action_hold` L123-132: buffer_time = 0.2, input_sequence = { { hold_input = "weapon_extra_hold", input = "weapon_extra_hold", value = true, }, },.
- Input `special_action_light` L143-153: buffer_time = 0.3, max_queue = 1, input_sequence = { { input = "weapon_extra_hold", time_window = 0.25, value = false, }, },.
- Input `special_action_heavy` L154-170: buffer_time = 0.5, max_queue = 1, input_sequence = { { duration = 0.25, input = "weapon_extra_hold", value = true, }, { auto_complete = false, input = "weapon_extra_hold", time_window = 1.5, value = false, }, },.
- Input `weapon_special` L1170-1173: header = "weapon_bash", icon = "melee_hand",.
- Input hierarchy L175-234; native merge/generator call sites: L173: table.add_missing(weapon_template.action_inputs, BaseTemplateSettings.action_inputs); L236: ActionInputHierarchy.add_missing(weapon_template.action_input_hierarchy, BaseTemplateSettings.action_input_hierarchy); L252: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L327: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L406: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L425: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L444: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L491: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L557: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L636: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L730: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L821: action_inspect_3p = BaseTemplateSettings.generate_inspect_3p_action(nil, "inspect_start"),; L824: table.add_missing(weapon_template.actions, BaseTemplateSettings.actions).
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_hitscan_templates.lua` L93-113, `hitscan_templates.autogun_p3_m1_bullet`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L697-739, `overrides.autogun_p3_m1`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L421-519, `damage_templates.autogun_p3_burst_shot`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L891-935, `damage_templates.autogun_weapon_special_bash`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L936-968, `overrides.autogun_weapon_special_bash_heavy`. Actual source block retained in delta.
- action_shoot_hip: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L593-599, `autogun_triple_burst`.
- action_shoot_zoomed: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L593-599, `autogun_triple_burst`.
- Reload: template binding L832; `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/reload_templates/autogun_ak_reload_template.lua`; native refill/transition event lines 11, 12, 13, 20, 25, 26, 27, 33, 37, 38, 39, 44. ActionReloadState shared contract in section 3.

**Supported production behavior:** SmartFireCycle.resolve + effective_action + live_description read actual native action/handling; _weapon_aim_profile supplies active mode to _estimate_noncrit_damage, native target armor, spread and priority; ResponsiveTrigger + native parser already implement primary route. See shared path and exact per-record caveats.

**Required implementation:**
- Confirm exact native single-config generation and emission/debit/terminal via R01-NATIVE-RECEIPT; retain existing responsive routing and native cadence.
- Apply C02-CONTEXT and S03-BUDGET shared lifetime/budget changes only at existing owners. No independent scheduler.
- Extend existing R01-CONTACT: exact held_p3 route, native parser admission, actual effect timing/armor and opportunity value, shared input owner and cancellation; no competing writer.
- Pass exact active hitscan collision_tests into existing first-surface/safety owner; preserve native range, static blocker, current hostile relation and no guessed hit.

**Acceptance:** 24 original fields; 20 original mapped/registered, 4 native absence proof required, 0 original unmapped. 76 historical positions in 13 matching groups. Exact per-field future assertions and case mapping are in the delta, not counted as current PASS.

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED (shared receipt ownership plus only the specifically applicable changes). Units: R01-NATIVE-RECEIPT, C01-HOLD, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, R01-CONTACT, R01-HITSCAN-GEOMETRY.

### 4.9 `autogun_p3_m2`

Original CSV record 81; original work units: R01-CONTACT, A02-FIRE, A05-MATRIX.
Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p3_m2.lua`.
Native mode: **hitscan/single**. Timing: max_shots=1; firerate local 0.25 self-chain. Base ordinary round usage: 1.

Despite burst-derived damage profile, native max_shots=1, with local firerate=0.25 and distinct zoomed duration. Dynamic sphere radius 0.02. Flashlight action declarations and input keys exist at 115-133 and 539-573, but 195-254 hierarchy contains neither flashlight key; base hierarchy add_missing does not introduce them. No flashlight-specific reachable route is established by this pin. Correct the earlier loose description: actual ordinary parser special is held bash, both light and heavy. Do not add a toggle or alter native tables. The special matrix mapping is blank; existing ranged_scope18.execution_case proposes held-special case but direct.inventory lacks it.

Native inheritance and exact transitions:
- `action_wield` L261-288: kind = "ranged_wield", (L263); total_time = 1, (L264).
- `action_shoot_hip` L289-372: ammunition_usage = 1, (L292); kind = "shoot_hit_scan", (L295); start_input = "shoot", (L299); total_time = 0.25, (L300); weapon_handling_template = "autogun_single_shot", (L301); hit_scan_template = HitScanTemplates.autogun_p3_m2_bullet, (L344); damage_type = damage_types.auto_bullet, (L345).
- `action_shoot_zoomed` L373-438: ammunition_usage = 1, (L375); kind = "shoot_hit_scan", (L377); start_input = "zoom_shoot", (L380); total_time = 0.325, (L381); weapon_handling_template = "autogun_single_shot", (L382); hit_scan_template = HitScanTemplates.autogun_p3_m2_bullet, (L413); damage_type = damage_types.auto_bullet, (L414).
- `action_zoom` L439-458: kind = "aim", (L440); start_input = "zoom", (L441); total_time = 0.3, (L442).
- `action_unzoom` L459-476: kind = "unaim", (L460); start_input = "zoom_release", (L461); total_time = 0.2, (L462).
- `action_reload` L477-538: kind = "reload_state", (L480); start_input = "reload", (L482); total_time = 3.3, (L484).
- `action_toggle_flashlight` L539-554: activation_time = 0, (L540); kind = "toggle_special", (L541); start_input = "weapon_special", (L542); total_time = 0.2, (L543).
- `action_toggle_flashlight_zoom` L555-573: activation_time = 0, (L556); kind = "toggle_special", (L557); start_input = "zoom_weapon_special", (L558); total_time = 0.2, (L559).
- `action_bash_start` L574-646: kind = "windup", (L579); start_input = "special_action_hold", (L582); total_time = math.huge, (L585).
- `action_bash` L647-740: damage_window_end = 0.3, (L651); damage_window_start = 0.13333333333333333, (L652); kind = "sweep", (L657); start_input = nil, (L660); total_time = 1.1, (L662); weapon_handling_template = "time_scale_1_2", (L664); damage_profile = DamageProfileTemplates.autogun_weapon_special_bash, (L733).
- `action_bash_heavy` L741-834: damage_window_end = 0.3, (L745); damage_window_start = 0.2, (L746); kind = "sweep", (L751); start_input = nil, (L754); total_time = 1.1, (L756); weapon_handling_template = "time_scale_1_3", (L758); damage_profile = DamageProfileTemplates.autogun_weapon_special_bash_heavy, (L827).
- Input `shoot` L35-44: buffer_time = 0.25, max_queue = 1, input_sequence = { { input = "action_one_pressed", value = true, }, },.
- Input `zoom_shoot` L55-64: buffer_time = 0.12, max_queue = 1, input_sequence = { { input = "action_one_pressed", value = true, }, },.
- Input `special_action` L134-142: buffer_time = 0.2, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input `special_action_hold` L143-152: buffer_time = 0.2, input_sequence = { { hold_input = "weapon_extra_hold", input = "weapon_extra_hold", value = true, }, },.
- Input `special_action_light` L163-173: buffer_time = 0.3, max_queue = 1, input_sequence = { { input = "weapon_extra_hold", time_window = 0.25, value = false, }, },.
- Input `special_action_heavy` L174-190: buffer_time = 0.5, max_queue = 1, input_sequence = { { duration = 0.25, input = "weapon_extra_hold", value = true, }, { auto_complete = false, input = "weapon_extra_hold", time_window = 1.5, value = false, }, },.
- Input `weapon_special` L115-123: buffer_time = 0.4, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input `zoom_weapon_special` L124-133: buffer_time = 0.26, max_queue = 2, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input hierarchy L195-254; native merge/generator call sites: L193: table.add_missing(weapon_template.action_inputs, BaseTemplateSettings.action_inputs); L258: ActionInputHierarchy.add_missing(weapon_template.action_input_hierarchy, BaseTemplateSettings.action_input_hierarchy); L274: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L348: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L428: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L448: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L467: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L520: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L545: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L564: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L621: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L700: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L794: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L885: action_inspect_3p = BaseTemplateSettings.generate_inspect_3p_action(nil, "inspect_start"),; L888: table.add_missing(weapon_template.actions, BaseTemplateSettings.actions).
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_hitscan_templates.lua` L114-134, `hitscan_templates.autogun_p3_m2_bullet`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L740-794, `overrides.autogun_p3_m2`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L421-519, `damage_templates.autogun_p3_burst_shot`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L891-935, `damage_templates.autogun_weapon_special_bash`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L936-968, `overrides.autogun_weapon_special_bash_heavy`. Actual source block retained in delta.
- action_shoot_hip: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L586-592, `autogun_single_shot`.
- action_shoot_zoomed: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L586-592, `autogun_single_shot`.
- Reload: template binding L896; `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/reload_templates/autogun_ak_reload_template.lua`; native refill/transition event lines 11, 12, 13, 20, 25, 26, 27, 33, 37, 38, 39, 44. ActionReloadState shared contract in section 3.

**Supported production behavior:** SmartFireCycle.resolve + effective_action + live_description read actual native action/handling; _weapon_aim_profile supplies active mode to _estimate_noncrit_damage, native target armor, spread and priority; ResponsiveTrigger + native parser already implement primary route. See shared path and exact per-record caveats.

**Required implementation:**
- Confirm exact native single-config generation and emission/debit/terminal via R01-NATIVE-RECEIPT; retain existing responsive routing and native cadence.
- Apply C02-CONTEXT and S03-BUDGET shared lifetime/budget changes only at existing owners. No independent scheduler.
- Extend existing R01-CONTACT: exact held_p3 route, native parser admission, actual effect timing/armor and opportunity value, shared input owner and cancellation; no competing writer.
- Pass exact active hitscan collision_tests into existing first-surface/safety owner; preserve native range, static blocker, current hostile relation and no guessed hit.

**Acceptance:** 24 original fields; 19 original mapped/registered, 4 native absence proof required, 1 original unmapped. 28 historical positions in 13 matching groups. Exact per-field future assertions and case mapping are in the delta, not counted as current PASS.

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED (shared receipt ownership plus only the specifically applicable changes). Units: R01-NATIVE-RECEIPT, C01-HOLD, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, R01-CONTACT, R01-HITSCAN-GEOMETRY.

### 4.10 `autogun_p3_m3`

Original CSV record 82; original work units: R01-CONTACT, A02-FIRE, A05-MATRIX.
Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p3_m3.lua`.
Native mode: **hitscan/burst**. Timing: 2 shots, 0.08 interval; self-chain 0.40, not four shots. Base ordinary round usage: 1.

The handling name autogun_quad_burst is historical nomenclature: native max_shots=2 and interval 0.08. Own P3 burst-derived damage profile, radius 0.03. Do not dispatch four or re-press before native terminal. Same two-step heavy branch as M1/M2, but exact current timings and action identity remain per mark.

Native inheritance and exact transitions:
- `action_wield` L240-267: kind = "ranged_wield", (L242); total_time = 1, (L243).
- `action_shoot_hip` L268-353: ammunition_usage = 1, (L271); kind = "shoot_hit_scan", (L274); start_input = "shoot", (L278); total_time = 0.75, (L279); weapon_handling_template = "autogun_quad_burst", (L281); hit_scan_template = HitScanTemplates.autogun_p3_m3_bullet, (L324); damage_type = damage_types.auto_bullet, (L325).
- `action_shoot_zoomed` L354-418: ammunition_usage = 1, (L355); kind = "shoot_hit_scan", (L357); start_input = "zoom_shoot", (L360); total_time = 0.75, (L361); weapon_handling_template = "autogun_quad_burst", (L362); hit_scan_template = HitScanTemplates.autogun_p3_m3_bullet, (L393); damage_type = damage_types.auto_bullet, (L394).
- `action_zoom` L419-438: kind = "aim", (L420); start_input = "zoom", (L421); total_time = 0.3, (L422).
- `action_unzoom` L439-456: kind = "unaim", (L440); start_input = "zoom_release", (L441); total_time = 0.2, (L442).
- `action_reload` L457-518: kind = "reload_state", (L460); start_input = "reload", (L462); total_time = 3.3, (L464).
- `action_bash_start` L519-591: kind = "windup", (L524); start_input = "special_action_hold", (L527); total_time = math.huge, (L530).
- `action_bash` L592-685: damage_window_end = 0.3, (L596); damage_window_start = 0.13333333333333333, (L597); kind = "sweep", (L602); start_input = nil, (L605); total_time = 1.1, (L607); weapon_handling_template = "time_scale_1_2", (L609); damage_profile = DamageProfileTemplates.autogun_weapon_special_bash, (L678).
- `action_bash_heavy` L686-779: damage_window_end = 0.3, (L690); damage_window_start = 0.2, (L691); kind = "sweep", (L696); start_input = nil, (L699); total_time = 1.1, (L701); weapon_handling_template = "time_scale_1_3", (L703); damage_profile = DamageProfileTemplates.autogun_weapon_special_bash_heavy, (L772).
- Input `shoot` L35-44: buffer_time = 0.25, max_queue = 1, input_sequence = { { input = "action_one_pressed", value = true, }, },.
- Input `zoom_shoot` L55-64: buffer_time = 0.12, max_queue = 1, input_sequence = { { input = "action_one_pressed", value = true, }, },.
- Input `special_action` L115-123: buffer_time = 0.2, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input `special_action_hold` L124-133: buffer_time = 0.2, input_sequence = { { hold_input = "weapon_extra_hold", input = "weapon_extra_hold", value = true, }, },.
- Input `special_action_light` L144-154: buffer_time = 0.3, max_queue = 1, input_sequence = { { input = "weapon_extra_hold", time_window = 0.25, value = false, }, },.
- Input `special_action_heavy` L155-171: buffer_time = 0.5, max_queue = 1, input_sequence = { { duration = 0.25, input = "weapon_extra_hold", value = true, }, { auto_complete = false, input = "weapon_extra_hold", time_window = 1.5, value = false, }, },.
- Input `weapon_special` L1178-1181: header = "weapon_bash", icon = "melee_hand",.
- Input hierarchy L176-235; native merge/generator call sites: L174: table.add_missing(weapon_template.action_inputs, BaseTemplateSettings.action_inputs); L237: ActionInputHierarchy.add_missing(weapon_template.action_input_hierarchy, BaseTemplateSettings.action_input_hierarchy); L253: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L328: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L408: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L428: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L447: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L500: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L566: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L645: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L739: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L830: action_inspect_3p = BaseTemplateSettings.generate_inspect_3p_action(nil, "inspect_start"),; L833: table.add_missing(weapon_template.actions, BaseTemplateSettings.actions).
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_hitscan_templates.lua` L135-155, `hitscan_templates.autogun_p3_m3_bullet`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L795-848, `overrides.autogun_p3_m3`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L421-519, `damage_templates.autogun_p3_burst_shot`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L891-935, `damage_templates.autogun_weapon_special_bash`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L936-968, `overrides.autogun_weapon_special_bash_heavy`. Actual source block retained in delta.
- action_shoot_hip: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L600-606, `autogun_quad_burst`.
- action_shoot_zoomed: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L600-606, `autogun_quad_burst`.
- Reload: template binding L841; `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/reload_templates/autogun_ak_reload_template.lua`; native refill/transition event lines 11, 12, 13, 20, 25, 26, 27, 33, 37, 38, 39, 44. ActionReloadState shared contract in section 3.

**Supported production behavior:** SmartFireCycle.resolve + effective_action + live_description read actual native action/handling; _weapon_aim_profile supplies active mode to _estimate_noncrit_damage, native target armor, spread and priority; ResponsiveTrigger + native parser already implement primary route. See shared path and exact per-record caveats.

**Required implementation:**
- Confirm exact native single-config generation and emission/debit/terminal via R01-NATIVE-RECEIPT; retain existing responsive routing and native cadence.
- Apply C02-CONTEXT and S03-BUDGET shared lifetime/budget changes only at existing owners. No independent scheduler.
- Extend existing R01-CONTACT: exact held_p3 route, native parser admission, actual effect timing/armor and opportunity value, shared input owner and cancellation; no competing writer.
- Pass exact active hitscan collision_tests into existing first-surface/safety owner; preserve native range, static blocker, current hostile relation and no guessed hit.

**Acceptance:** 24 original fields; 20 original mapped/registered, 4 native absence proof required, 0 original unmapped. 52 historical positions in 13 matching groups. Exact per-field future assertions and case mapping are in the delta, not counted as current PASS.

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED (shared receipt ownership plus only the specifically applicable changes). Units: R01-NATIVE-RECEIPT, C01-HOLD, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, R01-CONTACT, R01-HITSCAN-GEOMETRY.

### 4.11 `autopistol_p1_m1`

Original CSV record 83; original work units: A02-FIRE, A05-MATRIX.
Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autopistols/autopistol_p1_m1.lua`.
Native mode: **hitscan/auto**. Timing: 0.085 -> 0.065 both. Base ordinary round usage: 1.

Unlike P1 rifles, ADS fire uses snp_autopistol_bullet, a cloned default_autopistol_bullet overriding damage.impact.damage_profile with default_autopistol_snp. Hip profile default_autopistol_assault remains distinct. Auto handling is shared fast rate, not identical damage or spread. Preserve state-only flashlight and valid ADS profile transition; no contact lane.

Native inheritance and exact transitions:
- `action_wield` L214-241: kind = "ranged_wield", (L216); total_time = 0.4, (L217).
- `action_shoot_hip` L242-311: ammunition_usage = 1, (L244); kind = "shoot_hit_scan", (L246); start_input = "shoot", (L250); stop_input = "shoot_release", (L251); weapon_handling_template = "autogun_full_auto_fast", (L253); total_time = math.huge, (L254); hit_scan_template = HitScanTemplates.default_autopistol_bullet, (L288); damage_type = damage_types.auto_bullet, (L289).
- `action_shoot_zoomed` L312-418: ammunition_usage = 1, (L313); kind = "shoot_hit_scan", (L315); start_input = "zoom_shoot", (L320); stop_input = "shoot_release", (L321); weapon_handling_template = "autogun_full_auto_fast", (L323); total_time = math.huge, (L324); hit_scan_template = HitScanTemplates.snp_autopistol_bullet, (L398); damage_type = damage_types.auto_bullet, (L399).
- `action_zoom` L419-443: kind = "aim", (L420); start_input = "zoom", (L421); total_time = 0.5, (L422).
- `action_unzoom` L444-463: kind = "unaim", (L445); start_input = "zoom_release", (L446); total_time = 0.2, (L447).
- `action_reload` L464-521: kind = "reload_state", (L467); start_input = "reload", (L469); total_time = 2.15, (L471).
- `action_toggle_flashlight` L522-539: activation_time = 0, (L523); kind = "toggle_special", (L526); start_input = "weapon_special", (L528); total_time = 0.2, (L529).
- `action_toggle_flashlight_zoom` L540-556: activation_time = 0, (L541); kind = "toggle_special", (L543); start_input = "zoom_weapon_special", (L545); total_time = 0.2, (L546).
- Input `shoot` L31-39: buffer_time = 0.25, input_sequence = { { input = "action_one_hold", value = true, }, },.
- Input `zoom_shoot` L50-58: buffer_time = 0.26, input_sequence = { { input = "action_one_hold", value = true, }, },.
- Input `weapon_special` L110-118: buffer_time = 0.4, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input `zoom_weapon_special` L119-128: buffer_time = 0.26, max_queue = 2, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input hierarchy L133-209; native merge/generator call sites: L131: table.add_missing(weapon_template.action_inputs, BaseTemplateSettings.action_inputs); L211: ActionInputHierarchy.add_missing(weapon_template.action_input_hierarchy, BaseTemplateSettings.action_input_hierarchy); L227: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L292: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L405: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L428: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L452: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L507: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L531: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L548: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L557: action_inspect = BaseTemplateSettings.generate_inspect_action(),; L558: action_inspect_3p = BaseTemplateSettings.generate_inspect_3p_action(),; L561: table.add_missing(weapon_template.actions, BaseTemplateSettings.actions).
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autopistols/settings_templates/autopistol_hitscan_templates.lua` L10-17, `hitscan_templates.default_autopistol_bullet`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autopistols/settings_templates/autopistol_hitscan_templates.lua` L18-28, `overrides.snp_autopistol_bullet`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autopistols/settings_templates/autopistol_damage_profile_templates.lua` L22-130, `damage_templates.default_autopistol_assault`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autopistols/settings_templates/autopistol_damage_profile_templates.lua` L131-239, `damage_templates.default_autopistol_snp`. Actual source block retained in delta.
- action_shoot_hip: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L642-655, `autogun_full_auto_fast`.
- action_shoot_zoomed: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L642-655, `autogun_full_auto_fast`.
- Reload: template binding L570; `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/reload_templates/autopistol_reload_template.lua`; native refill/transition event lines 11, 12, 13, 20, 25, 26, 27, 33, 37, 38, 39, 44. ActionReloadState shared contract in section 3.

**Supported production behavior:** SmartFireCycle.resolve + effective_action + live_description read actual native action/handling; _weapon_aim_profile supplies active mode to _estimate_noncrit_damage, native target armor, spread and priority; ResponsiveTrigger + native parser already implement primary route. See shared path and exact per-record caveats.

**Required implementation:**
- Confirm exact native single-config generation and emission/debit/terminal via R01-NATIVE-RECEIPT; retain existing responsive routing and native cadence.
- Apply C02-CONTEXT and S03-BUDGET shared lifetime/budget changes only at existing owners. No independent scheduler.

**Acceptance:** 24 original fields; 20 original mapped/registered, 4 native absence proof required, 0 original unmapped. 42 historical positions in 13 matching groups. Exact per-field future assertions and case mapping are in the delta, not counted as current PASS.

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED (shared receipt ownership plus only the specifically applicable changes). Units: R01-NATIVE-RECEIPT, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX.

### 4.12 `bolter_p1_m1`

Original CSV record 84; original work units: R01-CONTACT, A02-FIRE, A05-MATRIX.
Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/bolter_p1_m1.lua`.
Native mode: **hitscan/auto -> hitscan/single**. Timing: hip 0.15; ADS max_shots=1 (immediate_single_shot). Base ordinary round usage: 1.

The key shoot_pressed actually maps to raw action_one_hold; do not infer press from its name. Hip is continuous and ADS is pressed single. Both use default_bolter_boltshell, dynamic sphere 0.1, arming base 5, penetration depth 0.75, target_index_increase=2. Direct damage type is boltshell_non_armed below scaled arming threshold and boltshell at/above it. Kill/stop explosion depends on native hitmass/attack_result; world penetration stop is separate. Bash direct sweep has its own damage/recovery. Do not call bolt a projectile or a shell pellet action.

Native inheritance and exact transitions:
- `action_wield` L191-219: kind = "ranged_wield", (L193); total_time = 1.9, (L194); weapon_handling_template = "time_scale_1_2", (L196).
- `action_shoot_hip` L220-295: ammunition_usage = 1, (L221); kind = "shoot_hit_scan", (L223); start_input = "shoot_pressed", (L227); stop_input = "shoot_release", (L228); weapon_handling_template = "bolter_full_auto", (L229); total_time = math.huge, (L230); hit_scan_template = HitScanTemplates.default_bolter_boltshell, (L268); damage_type_explode = damage_types.boltshell, (L269); damage_type = damage_types.boltshell_non_armed, (L270).
- `action_shoot_zoomed` L296-371: ammunition_usage = 1, (L297); kind = "shoot_hit_scan", (L299); start_input = "zoom_shoot", (L301); total_time = 1, (L302); weapon_handling_template = "immediate_single_shot", (L303); hit_scan_template = HitScanTemplates.default_bolter_boltshell, (L344); damage_type_explode = damage_types.boltshell, (L345); damage_type = damage_types.boltshell_non_armed, (L346).
- `action_zoom` L372-391: kind = "aim", (L373); start_input = "zoom", (L374); total_time = 0.5, (L375); weapon_handling_template = "time_scale_2_5", (L376).
- `action_unzoom` L392-405: kind = "unaim", (L393); start_input = "zoom_release", (L394); total_time = 0.2, (L395).
- `action_reload` L406-449: kind = "reload_state", (L409); start_input = "reload", (L411); total_time = 6, (L413); weapon_handling_template = "time_scale_1", (L414).
- `action_push` L450-541: damage_window_end = 0.3, (L454); damage_window_start = 0.13333333333333333, (L455); kind = "sweep", (L457); start_input = "special_action", (L460); total_time = 1.1, (L462); weapon_handling_template = "time_scale_1_1", (L464); damage_profile = DamageProfileTemplates.autogun_weapon_special_bash, (L534).
- Input `shoot_pressed` L34-42: buffer_time = 0.25, input_sequence = { { input = "action_one_hold", value = true, }, },.
- Input `zoom_shoot` L53-62: buffer_time = 0.26, max_queue = 2, input_sequence = { { input = "action_one_pressed", value = true, }, },.
- Input `special_action` L114-122: buffer_time = 0.2, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input `weapon_special` L810-813: header = "weapon_bash", icon = "melee_hand",.
- Input hierarchy L127-186; native merge/generator call sites: L125: table.add_missing(weapon_template.action_inputs, BaseTemplateSettings.action_inputs); L188: ActionInputHierarchy.add_missing(weapon_template.action_input_hierarchy, BaseTemplateSettings.action_input_hierarchy); L205: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L273: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L349: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L382: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L400: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L434: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L500: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L542: action_inspect = BaseTemplateSettings.generate_inspect_action(),; L543: action_inspect_3p = BaseTemplateSettings.generate_inspect_3p_action(),; L658: table.add_missing(weapon_template.actions, BaseTemplateSettings.actions).
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/settings_templates/bolter_hitscan_templates.lua` L11-41, `hitscan_templates.default_bolter_boltshell`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/settings_templates/bolter_damage_profile_templates.lua` L24-113, `damage_templates.default_bolter_killshot`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L891-935, `damage_templates.autogun_weapon_special_bash`. Actual source block retained in delta.
- action_shoot_hip: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L409-418, `bolter_full_auto`.
- action_shoot_zoomed: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L271-280, `immediate_single_shot`.
- Reload: template binding L666; `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/reload_templates/bolter_reload_template.lua`; native refill/transition event lines 11, 12, 13, 20, 25, 26, 27, 33, 37, 38, 39, 44. ActionReloadState shared contract in section 3.

**Supported production behavior:** SmartFireCycle.resolve + effective_action + live_description read actual native action/handling; _weapon_aim_profile supplies active mode to _estimate_noncrit_damage, native target armor, spread and priority; ResponsiveTrigger + native parser already implement primary route. See shared path and exact per-record caveats.

**Required implementation:**
- Confirm exact native single-config generation and emission/debit/terminal via R01-NATIVE-RECEIPT; retain existing responsive routing and native cadence.
- Apply C02-CONTEXT and S03-BUDGET shared lifetime/budget changes only at existing owners. No independent scheduler.
- Extend existing R01-CONTACT: exact direct_bolt route, native parser admission, actual effect timing/armor and opportunity value, shared input owner and cancellation; no competing writer.
- Pass exact active hitscan collision_tests into existing first-surface/safety owner; preserve native range, static blocker, current hostile relation and no guessed hit.
- Select actual armed/nonarmed direct damage type, then conservative separate hitmass/world-stop explosion opportunity; exclude unknown conditional-effect receipts from exact accuracy auto admission until N02 proves eligibility.

**Acceptance:** 24 original fields; 21 original mapped/registered, 3 native absence proof required, 0 original unmapped. 48 historical positions in 13 matching groups. Exact per-field future assertions and case mapping are in the delta, not counted as current PASS.

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED (shared receipt ownership plus only the specifically applicable changes). Units: R01-NATIVE-RECEIPT, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, R01-CONTACT, R01-HITSCAN-GEOMETRY, R01-BOLT-VALUE, N02-ACCURACY.

### 4.13 `bolter_p1_m2`

Original CSV record 85; original work units: R01-CONTACT, A02-FIRE, A05-MATRIX.
Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/bolter_p1_m2.lua`.
Native mode: **hitscan/auto -> hitscan/single**. Timing: hip 0.36 -> 0.26; ADS max_shots=1. Base ordinary round usage: 1.

Same native input topology as M1 but slower hip handling and shorter ADS action (0.54 nominal). Mark-specific bolter_m2_boltshell, arming 3, penetration 0.1, distinct kill/stop templates and damage profile; do not copy M1. Self-chain is not proof of actual next legal start after native action ends: respect actual end_t and fresh hierarchy legality. Direct damaging bash. No charge/burst alternate config.

Native inheritance and exact transitions:
- `action_wield` L191-219: kind = "ranged_wield", (L193); total_time = 1.9, (L194); weapon_handling_template = "time_scale_1_2", (L196).
- `action_shoot_hip` L220-293: ammunition_usage = 1, (L221); kind = "shoot_hit_scan", (L223); start_input = "shoot_pressed", (L226); stop_input = "shoot_release", (L227); weapon_handling_template = "bolter_m2_full_auto", (L228); total_time = math.huge, (L229); hit_scan_template = HitScanTemplates.bolter_m2_boltshell, (L267); damage_type_explode = damage_types.boltshell_big, (L268); damage_type = damage_types.boltshell_non_armed, (L269).
- `action_shoot_zoomed` L294-368: ammunition_usage = 1, (L295); kind = "shoot_hit_scan", (L297); start_input = "zoom_shoot", (L299); total_time = 0.54, (L300); weapon_handling_template = "immediate_single_shot", (L301); hit_scan_template = HitScanTemplates.bolter_m2_boltshell, (L342); damage_type_explode = damage_types.boltshell_big, (L343); damage_type = damage_types.boltshell_non_armed, (L344).
- `action_zoom` L369-388: kind = "aim", (L370); start_input = "zoom", (L371); total_time = 0.3, (L372); weapon_handling_template = "time_scale_2_5", (L373).
- `action_unzoom` L389-402: kind = "unaim", (L390); start_input = "zoom_release", (L391); total_time = 0.2, (L392).
- `action_reload` L403-446: kind = "reload_state", (L406); start_input = "reload", (L408); total_time = 6, (L410); weapon_handling_template = "time_scale_1_1", (L411).
- `action_push` L447-538: damage_window_end = 0.3, (L451); damage_window_start = 0.13333333333333333, (L452); kind = "sweep", (L454); start_input = "special_action", (L457); total_time = 1.1, (L459); weapon_handling_template = "time_scale_1_1", (L461); damage_profile = DamageProfileTemplates.autogun_weapon_special_bash, (L531).
- Input `shoot_pressed` L34-42: buffer_time = 0.2, input_sequence = { { input = "action_one_hold", value = true, }, },.
- Input `zoom_shoot` L53-62: buffer_time = 0.26, max_queue = 2, input_sequence = { { input = "action_one_pressed", value = true, }, },.
- Input `special_action` L114-122: buffer_time = 0.2, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input `weapon_special` L805-808: header = "weapon_bash", icon = "melee_hand",.
- Input hierarchy L127-186; native merge/generator call sites: L125: table.add_missing(weapon_template.action_inputs, BaseTemplateSettings.action_inputs); L188: ActionInputHierarchy.add_missing(weapon_template.action_input_hierarchy, BaseTemplateSettings.action_input_hierarchy); L205: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L272: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L347: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L379: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L397: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L431: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L497: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L539: action_inspect = BaseTemplateSettings.generate_inspect_action(),; L540: action_inspect_3p = BaseTemplateSettings.generate_inspect_3p_action(),; L655: table.add_missing(weapon_template.actions, BaseTemplateSettings.actions).
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/settings_templates/bolter_hitscan_templates.lua` L42-72, `hitscan_templates.bolter_m2_boltshell`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/settings_templates/bolter_damage_profile_templates.lua` L114-203, `damage_templates.bolter_m2_killshot`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` L891-935, `damage_templates.autogun_weapon_special_bash`. Actual source block retained in delta.
- action_shoot_hip: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L419-428, `bolter_m2_full_auto`.
- action_shoot_zoomed: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L271-280, `immediate_single_shot`.
- Reload: template binding L663; `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/reload_templates/bolter_reload_template.lua`; native refill/transition event lines 11, 12, 13, 20, 25, 26, 27, 33, 37, 38, 39, 44. ActionReloadState shared contract in section 3.

**Supported production behavior:** SmartFireCycle.resolve + effective_action + live_description read actual native action/handling; _weapon_aim_profile supplies active mode to _estimate_noncrit_damage, native target armor, spread and priority; ResponsiveTrigger + native parser already implement primary route. See shared path and exact per-record caveats.

**Required implementation:**
- Confirm exact native single-config generation and emission/debit/terminal via R01-NATIVE-RECEIPT; retain existing responsive routing and native cadence.
- Apply C02-CONTEXT and S03-BUDGET shared lifetime/budget changes only at existing owners. No independent scheduler.
- Extend existing R01-CONTACT: exact direct_bolt route, native parser admission, actual effect timing/armor and opportunity value, shared input owner and cancellation; no competing writer.
- Pass exact active hitscan collision_tests into existing first-surface/safety owner; preserve native range, static blocker, current hostile relation and no guessed hit.
- Select actual armed/nonarmed direct damage type, then conservative separate hitmass/world-stop explosion opportunity; exclude unknown conditional-effect receipts from exact accuracy auto admission until N02 proves eligibility.

**Acceptance:** 24 original fields; 21 original mapped/registered, 3 native absence proof required, 0 original unmapped. 34 historical positions in 13 matching groups. Exact per-field future assertions and case mapping are in the delta, not counted as current PASS.

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED (shared receipt ownership plus only the specifically applicable changes). Units: R01-NATIVE-RECEIPT, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, R01-CONTACT, R01-HITSCAN-GEOMETRY, R01-BOLT-VALUE, N02-ACCURACY.

### 4.14 `boltpistol_p1_m1`

Original CSV record 86; original work units: R01-CONTACT, A02-FIRE, A05-MATRIX.
Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/boltpistol_p1_m1.lua`.
Native mode: **hitscan/single**. Timing: hip self-chain 0.6; ADS 0.45; max_shots=1. Base ordinary round usage: 1.

Both fire actions are single pressed hitscan. Native wield reload callback at 173 chooses reload animation from current inventory state, not permission to shoot early. Range 75, sphere 0.1, arming 5, penetration depth 0.75, M1 pistol explosion templates. Contact sweep is later/narrower window 0.2-0.233333 with boltpistol_weapon_special, not rifle bash. Preserve pistol cadence and resource transfer.

Native inheritance and exact transitions:
- `action_wield` L166-207: kind = "ranged_wield", (L168); total_time = 0.65, (L169).
- `action_shoot_hip` L208-289: ammunition_usage = 1, (L209); kind = "shoot_hit_scan", (L211); start_input = "shoot_pressed", (L214); total_time = 1.2, (L215); weapon_handling_template = "immediate_single_shot", (L216); hit_scan_template = HitScanTemplates.default_boltpistol_hitscan, (L254); damage_type_explode = damage_types.boltshell_small, (L255); damage_type = damage_types.boltshell_non_armed, (L256).
- `action_shoot_zoomed` L290-370: ammunition_usage = 1, (L291); kind = "shoot_hit_scan", (L293); start_input = "zoom_shoot", (L295); total_time = 1, (L296); weapon_handling_template = "immediate_single_shot", (L297); hit_scan_template = HitScanTemplates.default_boltpistol_hitscan, (L338); damage_type_explode = damage_types.boltshell_small, (L339); damage_type = damage_types.boltshell_non_armed, (L340).
- `action_zoom` L371-390: kind = "aim", (L372); start_input = "zoom", (L373); total_time = 0.5, (L374); weapon_handling_template = "time_scale_2_5", (L375).
- `action_unzoom` L391-404: kind = "unaim", (L392); start_input = "zoom_release", (L393); total_time = 0.2, (L394).
- `action_reload` L405-453: kind = "reload_state", (L408); start_input = "reload", (L410); total_time = 2.6, (L412); weapon_handling_template = "time_scale_1", (L413).
- `action_push` L454-547: damage_window_end = 0.23333333333333334, (L457); damage_window_start = 0.2, (L458); kind = "sweep", (L462); start_input = "special_action", (L465); total_time = 1.1, (L467); weapon_handling_template = "time_scale_1", (L469); damage_profile = DamageProfileTemplates.boltpistol_weapon_special, (L541).
- Input `shoot_pressed` L35-43: buffer_time = 0.2, input_sequence = { { input = "action_one_pressed", value = true, }, },.
- Input `zoom_shoot` L54-63: buffer_time = 0.26, max_queue = 2, input_sequence = { { input = "action_one_pressed", value = true, }, },.
- Input `special_action` L106-114: buffer_time = 0.2, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input `weapon_special` L820-823: header = "weapon_bash", icon = "melee_hand",.
- Input hierarchy L119-161; native merge/generator call sites: L117: table.add_missing(weapon_template.action_inputs, BaseTemplateSettings.action_inputs); L163: ActionInputHierarchy.add_missing(weapon_template.action_input_hierarchy, BaseTemplateSettings.action_input_hierarchy); L189: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L259: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L343: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L381: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L399: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L433: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L505: wield = BaseTemplateSettings.generate_wield_chain_actions({; L548: action_inspect = BaseTemplateSettings.generate_inspect_action(),; L549: action_inspect_3p = BaseTemplateSettings.generate_inspect_3p_action(),; L664: table.add_missing(weapon_template.actions, BaseTemplateSettings.actions).
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/settings_templates/boltpistol_hitscan_templates.lua` L11-41, `hitscan_templates.default_boltpistol_hitscan`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/settings_templates/boltpistol_damage_profile_templates.lua` L25-113, `damage_templates.default_boltpistol_damage`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/settings_templates/boltpistol_damage_profile_templates.lua` L203-239, `damage_templates.boltpistol_weapon_special`. Actual source block retained in delta.
- action_shoot_hip: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L271-280, `immediate_single_shot`.
- action_shoot_zoomed: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L271-280, `immediate_single_shot`.
- Reload: template binding L672; `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/reload_templates/boltpistol_reload_template.lua`; native refill/transition event lines 11, 12, 13, 29, 34, 35, 36, 50, 54, 55, 56, 69. ActionReloadState shared contract in section 3.

**Supported production behavior:** SmartFireCycle.resolve + effective_action + live_description read actual native action/handling; _weapon_aim_profile supplies active mode to _estimate_noncrit_damage, native target armor, spread and priority; ResponsiveTrigger + native parser already implement primary route. See shared path and exact per-record caveats.

**Required implementation:**
- Confirm exact native single-config generation and emission/debit/terminal via R01-NATIVE-RECEIPT; retain existing responsive routing and native cadence.
- Apply C02-CONTEXT and S03-BUDGET shared lifetime/budget changes only at existing owners. No independent scheduler.
- Extend existing R01-CONTACT: exact direct_pistol route, native parser admission, actual effect timing/armor and opportunity value, shared input owner and cancellation; no competing writer.
- Pass exact active hitscan collision_tests into existing first-surface/safety owner; preserve native range, static blocker, current hostile relation and no guessed hit.
- Select actual armed/nonarmed direct damage type, then conservative separate hitmass/world-stop explosion opportunity; exclude unknown conditional-effect receipts from exact accuracy auto admission until N02 proves eligibility.

**Acceptance:** 24 original fields; 20 original mapped/registered, 4 native absence proof required, 0 original unmapped. 28 historical positions in 13 matching groups. Exact per-field future assertions and case mapping are in the delta, not counted as current PASS.

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED (shared receipt ownership plus only the specifically applicable changes). Units: R01-NATIVE-RECEIPT, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, R01-CONTACT, R01-HITSCAN-GEOMETRY, R01-BOLT-VALUE, N02-ACCURACY.

### 4.15 `boltpistol_p1_m2`

Original CSV record 87; original work units: R01-CONTACT, A02-FIRE, A05-MATRIX.
Native template: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/boltpistol_p1_m2.lua`.
Native mode: **hitscan/single**. Timing: hip self-chain 0.6; ADS 0.45; max_shots=1. Base ordinary round usage: 1.

Both single pressed hitscan, same input/wield/reload skeleton as M1, but distinct boltpistol_m2_damage and hitmass explosions, arming 3, depth 0.1, range75. Use current active mode and mark; do not transfer M1 armed thresholds or blast damage. Same native pistol sweep timing/profile.

Native inheritance and exact transitions:
- `action_wield` L166-207: kind = "ranged_wield", (L168); total_time = 0.65, (L169).
- `action_shoot_hip` L208-289: ammunition_usage = 1, (L209); kind = "shoot_hit_scan", (L211); start_input = "shoot_pressed", (L214); total_time = 1.2, (L215); weapon_handling_template = "immediate_single_shot", (L216); hit_scan_template = HitScanTemplates.boltpistol_m2_hitscan, (L254); damage_type_explode = damage_types.boltshell_small, (L255); damage_type = damage_types.boltshell_non_armed, (L256).
- `action_shoot_zoomed` L290-370: ammunition_usage = 1, (L291); kind = "shoot_hit_scan", (L293); start_input = "zoom_shoot", (L295); total_time = 1, (L296); weapon_handling_template = "immediate_single_shot", (L297); hit_scan_template = HitScanTemplates.boltpistol_m2_hitscan, (L338); damage_type_explode = damage_types.boltshell_small, (L339); damage_type = damage_types.boltshell_non_armed, (L340).
- `action_zoom` L371-390: kind = "aim", (L372); start_input = "zoom", (L373); total_time = 0.5, (L374); weapon_handling_template = "time_scale_2_5", (L375).
- `action_unzoom` L391-404: kind = "unaim", (L392); start_input = "zoom_release", (L393); total_time = 0.2, (L394).
- `action_reload` L405-453: kind = "reload_state", (L408); start_input = "reload", (L410); total_time = 2.6, (L412); weapon_handling_template = "time_scale_1", (L413).
- `action_push` L454-547: damage_window_end = 0.23333333333333334, (L457); damage_window_start = 0.2, (L458); kind = "sweep", (L462); start_input = "special_action", (L465); total_time = 1.1, (L467); weapon_handling_template = "time_scale_1", (L469); damage_profile = DamageProfileTemplates.boltpistol_weapon_special, (L541).
- Input `shoot_pressed` L35-43: buffer_time = 0.2, input_sequence = { { input = "action_one_pressed", value = true, }, },.
- Input `zoom_shoot` L54-63: buffer_time = 0.26, max_queue = 2, input_sequence = { { input = "action_one_pressed", value = true, }, },.
- Input `special_action` L106-114: buffer_time = 0.2, input_sequence = { { input = "weapon_extra_pressed", value = true, }, },.
- Input `weapon_special` L820-823: header = "weapon_bash", icon = "melee_hand",.
- Input hierarchy L119-161; native merge/generator call sites: L117: table.add_missing(weapon_template.action_inputs, BaseTemplateSettings.action_inputs); L163: ActionInputHierarchy.add_missing(weapon_template.action_input_hierarchy, BaseTemplateSettings.action_input_hierarchy); L189: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L259: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L343: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L381: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L399: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L433: wield = BaseTemplateSettings.generate_wield_chain_actions(),; L505: wield = BaseTemplateSettings.generate_wield_chain_actions({; L548: action_inspect = BaseTemplateSettings.generate_inspect_action(),; L549: action_inspect_3p = BaseTemplateSettings.generate_inspect_3p_action(),; L664: table.add_missing(weapon_template.actions, BaseTemplateSettings.actions).
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/settings_templates/boltpistol_hitscan_templates.lua` L42-72, `hitscan_templates.boltpistol_m2_hitscan`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/settings_templates/boltpistol_damage_profile_templates.lua` L114-202, `damage_templates.boltpistol_m2_damage`. Actual source block retained in delta.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/settings_templates/boltpistol_damage_profile_templates.lua` L203-239, `damage_templates.boltpistol_weapon_special`. Actual source block retained in delta.
- action_shoot_hip: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L271-280, `immediate_single_shot`.
- action_shoot_zoomed: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_handling_templates.lua` L271-280, `immediate_single_shot`.
- Reload: template binding L672; `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/reload_templates/boltpistol_reload_template.lua`; native refill/transition event lines 11, 12, 13, 29, 34, 35, 36, 50, 54, 55, 56, 69. ActionReloadState shared contract in section 3.

**Supported production behavior:** SmartFireCycle.resolve + effective_action + live_description read actual native action/handling; _weapon_aim_profile supplies active mode to _estimate_noncrit_damage, native target armor, spread and priority; ResponsiveTrigger + native parser already implement primary route. See shared path and exact per-record caveats.

**Required implementation:**
- Confirm exact native single-config generation and emission/debit/terminal via R01-NATIVE-RECEIPT; retain existing responsive routing and native cadence.
- Apply C02-CONTEXT and S03-BUDGET shared lifetime/budget changes only at existing owners. No independent scheduler.
- Extend existing R01-CONTACT: exact direct_pistol route, native parser admission, actual effect timing/armor and opportunity value, shared input owner and cancellation; no competing writer.
- Pass exact active hitscan collision_tests into existing first-surface/safety owner; preserve native range, static blocker, current hostile relation and no guessed hit.
- Select actual armed/nonarmed direct damage type, then conservative separate hitmass/world-stop explosion opportunity; exclude unknown conditional-effect receipts from exact accuracy auto admission until N02 proves eligibility.

**Acceptance:** 24 original fields; 20 original mapped/registered, 4 native absence proof required, 0 original unmapped. 28 historical positions in 13 matching groups. Exact per-field future assertions and case mapping are in the delta, not counted as current PASS.

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED (shared receipt ownership plus only the specifically applicable changes). Units: R01-NATIVE-RECEIPT, C02-CONTEXT, S03-BUDGET, A02-FIRE, A05-MATRIX, R01-CONTACT, R01-HITSCAN-GEOMETRY, R01-BOLT-VALUE, N02-ACCURACY.

## 5. Acceptance map and historical observation identity

Assigned matrix: 360 (15 x 24), 301 original mapped registered cases, 58 native absence proof positions, one unmapped `autogun_p3_m2` special field. All 360 have individual rows in the delta; the latter needs the existing held-special adapter registered, not a new framework. P3 M1/M3 also need both exact lanes, and Arc needs its one-lane special explicitly covered. An unreachable flashlight declaration in P3 M2 is not a third legal native lane. Absence proof is distinct from PASS.

Historical fire-mode positions: 630 in 195 join groups, maximum multiplicity 8; every scenario is registered. Preserve 2286 historical positions globally and consume distinct current emission observations per group, with actual action generation/config/ordinal and terminal linkage. Current receipts are absent because no validation was run. Historical context/time values are reference data only.

| Original matrix record | Mark | Field | Existing scenario | Required additional scenario |
|---:|---|---|---|---|
| 1848 | `arc_rifle_p1_m1` | idle | arc_rifle_p1_m1__responsive_ads_initial_conflict | - |
| 1849 | `arc_rifle_p1_m1` | ready | arc_rifle_p1_m1__responsive_ads_initial_conflict | - |
| 1850 | `arc_rifle_p1_m1` | native_primary_start | arc_rifle_p1_m1__responsive_ads_initial_conflict | - |
| 1851 | `arc_rifle_p1_m1` | native_auto | arc_rifle_p1_m1__responsive_ads_initial_conflict | - |
| 1852 | `arc_rifle_p1_m1` | native_single | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1853 | `arc_rifle_p1_m1` | native_burst | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1854 | `arc_rifle_p1_m1` | charge_release | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1855 | `arc_rifle_p1_m1` | ads | arc_rifle_p1_m1__responsive_ads_initial_conflict | - |
| 1856 | `arc_rifle_p1_m1` | mode_transition | arc_rifle_p1_m1__responsive_mode_transition | - |
| 1857 | `arc_rifle_p1_m1` | special | arc_rifle_p1_m1__responsive_special_sweep | - |
| 1858 | `arc_rifle_p1_m1` | resource_depletion | arc_rifle_p1_m1__responsive_resource_depletion | - |
| 1859 | `arc_rifle_p1_m1` | reload | arc_rifle_p1_m1__responsive_reload_lifecycle | - |
| 1860 | `arc_rifle_p1_m1` | vent | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1861 | `arc_rifle_p1_m1` | routing | arc_rifle_p1_m1__responsive_ads_initial_conflict | - |
| 1862 | `arc_rifle_p1_m1` | existing_owner | arc_rifle_p1_m1__responsive_existing_owner | - |
| 1863 | `arc_rifle_p1_m1` | manual_lmb_priority | arc_rifle_p1_m1__responsive_ads_initial_conflict | - |
| 1864 | `arc_rifle_p1_m1` | hard_override | arc_rifle_p1_m1__responsive_hard_override | - |
| 1865 | `arc_rifle_p1_m1` | target_switch | native_matrix_ranged_arc_rifle_p1_m1_target_switch | - |
| 1866 | `arc_rifle_p1_m1` | side_rear | native_matrix_ranged_arc_rifle_p1_m1_side_rear | - |
| 1867 | `arc_rifle_p1_m1` | native_ray_lost | arc_rifle_p1_m1__responsive_active_pending_ray_lost | - |
| 1868 | `arc_rifle_p1_m1` | empty_ammo | arc_rifle_p1_m1__responsive_empty_ammo | - |
| 1869 | `arc_rifle_p1_m1` | native_generation | arc_rifle_p1_m1__responsive_native_generation | - |
| 1870 | `arc_rifle_p1_m1` | terminal | arc_rifle_p1_m1__responsive_ads_initial_conflict | - |
| 1871 | `arc_rifle_p1_m1` | trigger_disable | arc_rifle_p1_m1__responsive_active_pending_trigger_disable | - |
| 1872 | `autogun_p1_m1` | idle | autogun_p1_m1__responsive_ads_initial_conflict | - |
| 1873 | `autogun_p1_m1` | ready | autogun_p1_m1__responsive_ads_initial_conflict | - |
| 1874 | `autogun_p1_m1` | native_primary_start | autogun_p1_m1__responsive_ads_initial_conflict | - |
| 1875 | `autogun_p1_m1` | native_auto | autogun_p1_m1__responsive_ads_initial_conflict | - |
| 1876 | `autogun_p1_m1` | native_single | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1877 | `autogun_p1_m1` | native_burst | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1878 | `autogun_p1_m1` | charge_release | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1879 | `autogun_p1_m1` | ads | autogun_p1_m1__responsive_ads_initial_conflict | - |
| 1880 | `autogun_p1_m1` | mode_transition | autogun_p1_m1__responsive_mode_transition | - |
| 1881 | `autogun_p1_m1` | special | autogun_p1_m1__responsive_special_lifecycle | - |
| 1882 | `autogun_p1_m1` | resource_depletion | autogun_p1_m1__responsive_resource_depletion | - |
| 1883 | `autogun_p1_m1` | reload | autogun_p1_m1__responsive_reload_lifecycle | - |
| 1884 | `autogun_p1_m1` | vent | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1885 | `autogun_p1_m1` | routing | autogun_p1_m1__responsive_ads_initial_conflict | - |
| 1886 | `autogun_p1_m1` | existing_owner | autogun_p1_m1__responsive_existing_owner | - |
| 1887 | `autogun_p1_m1` | manual_lmb_priority | autogun_p1_m1__responsive_ads_initial_conflict | - |
| 1888 | `autogun_p1_m1` | hard_override | autogun_p1_m1__responsive_hard_override | - |
| 1889 | `autogun_p1_m1` | target_switch | native_matrix_ranged_autogun_p1_m1_target_switch | - |
| 1890 | `autogun_p1_m1` | side_rear | native_matrix_ranged_autogun_p1_m1_side_rear | - |
| 1891 | `autogun_p1_m1` | native_ray_lost | autogun_p1_m1__responsive_active_pending_ray_lost | - |
| 1892 | `autogun_p1_m1` | empty_ammo | autogun_p1_m1__responsive_empty_ammo | - |
| 1893 | `autogun_p1_m1` | native_generation | autogun_p1_m1__responsive_native_generation | - |
| 1894 | `autogun_p1_m1` | terminal | autogun_p1_m1__responsive_ads_initial_conflict | - |
| 1895 | `autogun_p1_m1` | trigger_disable | autogun_p1_m1__responsive_active_pending_trigger_disable | - |
| 1896 | `autogun_p1_m2` | idle | autogun_p1_m2__responsive_ads_initial_conflict | - |
| 1897 | `autogun_p1_m2` | ready | autogun_p1_m2__responsive_ads_initial_conflict | - |
| 1898 | `autogun_p1_m2` | native_primary_start | autogun_p1_m2__responsive_ads_initial_conflict | - |
| 1899 | `autogun_p1_m2` | native_auto | autogun_p1_m2__responsive_ads_initial_conflict | - |
| 1900 | `autogun_p1_m2` | native_single | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1901 | `autogun_p1_m2` | native_burst | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1902 | `autogun_p1_m2` | charge_release | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1903 | `autogun_p1_m2` | ads | autogun_p1_m2__responsive_ads_initial_conflict | - |
| 1904 | `autogun_p1_m2` | mode_transition | autogun_p1_m2__responsive_mode_transition | - |
| 1905 | `autogun_p1_m2` | special | autogun_p1_m2__responsive_special_lifecycle | - |
| 1906 | `autogun_p1_m2` | resource_depletion | autogun_p1_m2__responsive_resource_depletion | - |
| 1907 | `autogun_p1_m2` | reload | autogun_p1_m2__responsive_reload_lifecycle | - |
| 1908 | `autogun_p1_m2` | vent | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1909 | `autogun_p1_m2` | routing | autogun_p1_m2__responsive_ads_initial_conflict | - |
| 1910 | `autogun_p1_m2` | existing_owner | autogun_p1_m2__responsive_existing_owner | - |
| 1911 | `autogun_p1_m2` | manual_lmb_priority | autogun_p1_m2__responsive_ads_initial_conflict | - |
| 1912 | `autogun_p1_m2` | hard_override | autogun_p1_m2__responsive_hard_override | - |
| 1913 | `autogun_p1_m2` | target_switch | native_matrix_ranged_autogun_p1_m2_target_switch | - |
| 1914 | `autogun_p1_m2` | side_rear | native_matrix_ranged_autogun_p1_m2_side_rear | - |
| 1915 | `autogun_p1_m2` | native_ray_lost | autogun_p1_m2__responsive_active_pending_ray_lost | - |
| 1916 | `autogun_p1_m2` | empty_ammo | autogun_p1_m2__responsive_empty_ammo | - |
| 1917 | `autogun_p1_m2` | native_generation | autogun_p1_m2__responsive_native_generation | - |
| 1918 | `autogun_p1_m2` | terminal | autogun_p1_m2__responsive_ads_initial_conflict | - |
| 1919 | `autogun_p1_m2` | trigger_disable | autogun_p1_m2__responsive_active_pending_trigger_disable | - |
| 1920 | `autogun_p1_m3` | idle | autogun_p1_m3__responsive_ads_initial_conflict | - |
| 1921 | `autogun_p1_m3` | ready | autogun_p1_m3__responsive_ads_initial_conflict | - |
| 1922 | `autogun_p1_m3` | native_primary_start | autogun_p1_m3__responsive_ads_initial_conflict | - |
| 1923 | `autogun_p1_m3` | native_auto | autogun_p1_m3__responsive_ads_initial_conflict | - |
| 1924 | `autogun_p1_m3` | native_single | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1925 | `autogun_p1_m3` | native_burst | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1926 | `autogun_p1_m3` | charge_release | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1927 | `autogun_p1_m3` | ads | autogun_p1_m3__responsive_ads_initial_conflict | - |
| 1928 | `autogun_p1_m3` | mode_transition | autogun_p1_m3__responsive_mode_transition | - |
| 1929 | `autogun_p1_m3` | special | autogun_p1_m3__responsive_special_lifecycle | - |
| 1930 | `autogun_p1_m3` | resource_depletion | autogun_p1_m3__responsive_resource_depletion | - |
| 1931 | `autogun_p1_m3` | reload | autogun_p1_m3__responsive_reload_lifecycle | - |
| 1932 | `autogun_p1_m3` | vent | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1933 | `autogun_p1_m3` | routing | autogun_p1_m3__responsive_ads_initial_conflict | - |
| 1934 | `autogun_p1_m3` | existing_owner | autogun_p1_m3__responsive_existing_owner | - |
| 1935 | `autogun_p1_m3` | manual_lmb_priority | autogun_p1_m3__responsive_ads_initial_conflict | - |
| 1936 | `autogun_p1_m3` | hard_override | autogun_p1_m3__responsive_hard_override | - |
| 1937 | `autogun_p1_m3` | target_switch | native_matrix_ranged_autogun_p1_m3_target_switch | - |
| 1938 | `autogun_p1_m3` | side_rear | native_matrix_ranged_autogun_p1_m3_side_rear | - |
| 1939 | `autogun_p1_m3` | native_ray_lost | autogun_p1_m3__responsive_active_pending_ray_lost | - |
| 1940 | `autogun_p1_m3` | empty_ammo | autogun_p1_m3__responsive_empty_ammo | - |
| 1941 | `autogun_p1_m3` | native_generation | autogun_p1_m3__responsive_native_generation | - |
| 1942 | `autogun_p1_m3` | terminal | autogun_p1_m3__responsive_ads_initial_conflict | - |
| 1943 | `autogun_p1_m3` | trigger_disable | autogun_p1_m3__responsive_active_pending_trigger_disable | - |
| 1944 | `autogun_p2_m1` | idle | autogun_p2_m1__responsive_ads_initial_conflict | - |
| 1945 | `autogun_p2_m1` | ready | autogun_p2_m1__responsive_ads_initial_conflict | - |
| 1946 | `autogun_p2_m1` | native_primary_start | autogun_p2_m1__responsive_ads_initial_conflict | - |
| 1947 | `autogun_p2_m1` | native_auto | autogun_p2_m1__responsive_ads_initial_conflict | - |
| 1948 | `autogun_p2_m1` | native_single | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1949 | `autogun_p2_m1` | native_burst | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1950 | `autogun_p2_m1` | charge_release | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1951 | `autogun_p2_m1` | ads | autogun_p2_m1__responsive_ads_initial_conflict | - |
| 1952 | `autogun_p2_m1` | mode_transition | autogun_p2_m1__responsive_mode_transition | - |
| 1953 | `autogun_p2_m1` | special | autogun_p2_m1__responsive_special_sweep | - |
| 1954 | `autogun_p2_m1` | resource_depletion | autogun_p2_m1__responsive_resource_depletion | - |
| 1955 | `autogun_p2_m1` | reload | autogun_p2_m1__responsive_reload_lifecycle | - |
| 1956 | `autogun_p2_m1` | vent | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1957 | `autogun_p2_m1` | routing | autogun_p2_m1__responsive_ads_initial_conflict | - |
| 1958 | `autogun_p2_m1` | existing_owner | autogun_p2_m1__responsive_existing_owner | - |
| 1959 | `autogun_p2_m1` | manual_lmb_priority | autogun_p2_m1__responsive_ads_initial_conflict | - |
| 1960 | `autogun_p2_m1` | hard_override | autogun_p2_m1__responsive_hard_override | - |
| 1961 | `autogun_p2_m1` | target_switch | native_matrix_ranged_autogun_p2_m1_target_switch | - |
| 1962 | `autogun_p2_m1` | side_rear | native_matrix_ranged_autogun_p2_m1_side_rear | - |
| 1963 | `autogun_p2_m1` | native_ray_lost | autogun_p2_m1__responsive_active_pending_ray_lost | - |
| 1964 | `autogun_p2_m1` | empty_ammo | autogun_p2_m1__responsive_empty_ammo | - |
| 1965 | `autogun_p2_m1` | native_generation | autogun_p2_m1__responsive_native_generation | - |
| 1966 | `autogun_p2_m1` | terminal | autogun_p2_m1__responsive_ads_initial_conflict | - |
| 1967 | `autogun_p2_m1` | trigger_disable | autogun_p2_m1__responsive_active_pending_trigger_disable | - |
| 1968 | `autogun_p2_m2` | idle | autogun_p2_m2__responsive_ads_initial_conflict | - |
| 1969 | `autogun_p2_m2` | ready | autogun_p2_m2__responsive_ads_initial_conflict | - |
| 1970 | `autogun_p2_m2` | native_primary_start | autogun_p2_m2__responsive_ads_initial_conflict | - |
| 1971 | `autogun_p2_m2` | native_auto | autogun_p2_m2__responsive_ads_initial_conflict | - |
| 1972 | `autogun_p2_m2` | native_single | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1973 | `autogun_p2_m2` | native_burst | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1974 | `autogun_p2_m2` | charge_release | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1975 | `autogun_p2_m2` | ads | autogun_p2_m2__responsive_ads_initial_conflict | - |
| 1976 | `autogun_p2_m2` | mode_transition | autogun_p2_m2__responsive_mode_transition | - |
| 1977 | `autogun_p2_m2` | special | autogun_p2_m2__responsive_special_sweep | - |
| 1978 | `autogun_p2_m2` | resource_depletion | autogun_p2_m2__responsive_resource_depletion | - |
| 1979 | `autogun_p2_m2` | reload | autogun_p2_m2__responsive_reload_lifecycle | - |
| 1980 | `autogun_p2_m2` | vent | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1981 | `autogun_p2_m2` | routing | autogun_p2_m2__responsive_ads_initial_conflict | - |
| 1982 | `autogun_p2_m2` | existing_owner | autogun_p2_m2__responsive_existing_owner | - |
| 1983 | `autogun_p2_m2` | manual_lmb_priority | autogun_p2_m2__responsive_ads_initial_conflict | - |
| 1984 | `autogun_p2_m2` | hard_override | autogun_p2_m2__responsive_hard_override | - |
| 1985 | `autogun_p2_m2` | target_switch | native_matrix_ranged_autogun_p2_m2_target_switch | - |
| 1986 | `autogun_p2_m2` | side_rear | native_matrix_ranged_autogun_p2_m2_side_rear | - |
| 1987 | `autogun_p2_m2` | native_ray_lost | autogun_p2_m2__responsive_active_pending_ray_lost | - |
| 1988 | `autogun_p2_m2` | empty_ammo | autogun_p2_m2__responsive_empty_ammo | - |
| 1989 | `autogun_p2_m2` | native_generation | autogun_p2_m2__responsive_native_generation | - |
| 1990 | `autogun_p2_m2` | terminal | autogun_p2_m2__responsive_ads_initial_conflict | - |
| 1991 | `autogun_p2_m2` | trigger_disable | autogun_p2_m2__responsive_active_pending_trigger_disable | - |
| 1992 | `autogun_p2_m3` | idle | autogun_p2_m3__responsive_ads_initial_conflict | - |
| 1993 | `autogun_p2_m3` | ready | autogun_p2_m3__responsive_ads_initial_conflict | - |
| 1994 | `autogun_p2_m3` | native_primary_start | autogun_p2_m3__responsive_ads_initial_conflict | - |
| 1995 | `autogun_p2_m3` | native_auto | autogun_p2_m3__responsive_ads_initial_conflict | - |
| 1996 | `autogun_p2_m3` | native_single | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1997 | `autogun_p2_m3` | native_burst | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1998 | `autogun_p2_m3` | charge_release | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 1999 | `autogun_p2_m3` | ads | autogun_p2_m3__responsive_ads_initial_conflict | - |
| 2000 | `autogun_p2_m3` | mode_transition | autogun_p2_m3__responsive_mode_transition | - |
| 2001 | `autogun_p2_m3` | special | autogun_p2_m3__responsive_special_sweep | - |
| 2002 | `autogun_p2_m3` | resource_depletion | autogun_p2_m3__responsive_resource_depletion | - |
| 2003 | `autogun_p2_m3` | reload | autogun_p2_m3__responsive_reload_lifecycle | - |
| 2004 | `autogun_p2_m3` | vent | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2005 | `autogun_p2_m3` | routing | autogun_p2_m3__responsive_ads_initial_conflict | - |
| 2006 | `autogun_p2_m3` | existing_owner | autogun_p2_m3__responsive_existing_owner | - |
| 2007 | `autogun_p2_m3` | manual_lmb_priority | autogun_p2_m3__responsive_ads_initial_conflict | - |
| 2008 | `autogun_p2_m3` | hard_override | autogun_p2_m3__responsive_hard_override | - |
| 2009 | `autogun_p2_m3` | target_switch | native_matrix_ranged_autogun_p2_m3_target_switch | - |
| 2010 | `autogun_p2_m3` | side_rear | native_matrix_ranged_autogun_p2_m3_side_rear | - |
| 2011 | `autogun_p2_m3` | native_ray_lost | autogun_p2_m3__responsive_active_pending_ray_lost | - |
| 2012 | `autogun_p2_m3` | empty_ammo | autogun_p2_m3__responsive_empty_ammo | - |
| 2013 | `autogun_p2_m3` | native_generation | autogun_p2_m3__responsive_native_generation | - |
| 2014 | `autogun_p2_m3` | terminal | autogun_p2_m3__responsive_ads_initial_conflict | - |
| 2015 | `autogun_p2_m3` | trigger_disable | autogun_p2_m3__responsive_active_pending_trigger_disable | - |
| 2016 | `autogun_p3_m1` | idle | autogun_p3_m1__responsive_ads_initial_conflict | - |
| 2017 | `autogun_p3_m1` | ready | autogun_p3_m1__responsive_ads_initial_conflict | - |
| 2018 | `autogun_p3_m1` | native_primary_start | autogun_p3_m1__responsive_ads_initial_conflict | - |
| 2019 | `autogun_p3_m1` | native_auto | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2020 | `autogun_p3_m1` | native_single | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2021 | `autogun_p3_m1` | native_burst | autogun_p3_m1__responsive_ads_initial_conflict | - |
| 2022 | `autogun_p3_m1` | charge_release | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2023 | `autogun_p3_m1` | ads | autogun_p3_m1__responsive_ads_initial_conflict | - |
| 2024 | `autogun_p3_m1` | mode_transition | autogun_p3_m1__responsive_mode_transition | - |
| 2025 | `autogun_p3_m1` | special | autogun_p3_m1__responsive_special_sweep | autogun_p3_m1__responsive_special_hold_sweep |
| 2026 | `autogun_p3_m1` | resource_depletion | autogun_p3_m1__responsive_resource_depletion | - |
| 2027 | `autogun_p3_m1` | reload | autogun_p3_m1__responsive_reload_lifecycle | - |
| 2028 | `autogun_p3_m1` | vent | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2029 | `autogun_p3_m1` | routing | autogun_p3_m1__responsive_ads_initial_conflict | - |
| 2030 | `autogun_p3_m1` | existing_owner | autogun_p3_m1__responsive_existing_owner | - |
| 2031 | `autogun_p3_m1` | manual_lmb_priority | autogun_p3_m1__responsive_ads_initial_conflict | - |
| 2032 | `autogun_p3_m1` | hard_override | autogun_p3_m1__responsive_hard_override | - |
| 2033 | `autogun_p3_m1` | target_switch | native_matrix_ranged_autogun_p3_m1_target_switch | - |
| 2034 | `autogun_p3_m1` | side_rear | native_matrix_ranged_autogun_p3_m1_side_rear | - |
| 2035 | `autogun_p3_m1` | native_ray_lost | autogun_p3_m1__responsive_active_pending_ray_lost | - |
| 2036 | `autogun_p3_m1` | empty_ammo | autogun_p3_m1__responsive_empty_ammo | - |
| 2037 | `autogun_p3_m1` | native_generation | autogun_p3_m1__responsive_native_generation | - |
| 2038 | `autogun_p3_m1` | terminal | autogun_p3_m1__responsive_ads_initial_conflict | - |
| 2039 | `autogun_p3_m1` | trigger_disable | autogun_p3_m1__responsive_active_pending_trigger_disable | - |
| 2040 | `autogun_p3_m2` | idle | autogun_p3_m2__responsive_ads_initial_conflict | - |
| 2041 | `autogun_p3_m2` | ready | autogun_p3_m2__responsive_ads_initial_conflict | - |
| 2042 | `autogun_p3_m2` | native_primary_start | autogun_p3_m2__responsive_ads_initial_conflict | - |
| 2043 | `autogun_p3_m2` | native_auto | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2044 | `autogun_p3_m2` | native_single | autogun_p3_m2__responsive_ads_initial_conflict | - |
| 2045 | `autogun_p3_m2` | native_burst | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2046 | `autogun_p3_m2` | charge_release | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2047 | `autogun_p3_m2` | ads | autogun_p3_m2__responsive_ads_initial_conflict | - |
| 2048 | `autogun_p3_m2` | mode_transition | autogun_p3_m2__responsive_mode_transition | - |
| 2049 | `autogun_p3_m2` | special | UNMAPPED | autogun_p3_m2__responsive_special_hold_sweep |
| 2050 | `autogun_p3_m2` | resource_depletion | autogun_p3_m2__responsive_resource_depletion | - |
| 2051 | `autogun_p3_m2` | reload | autogun_p3_m2__responsive_reload_lifecycle | - |
| 2052 | `autogun_p3_m2` | vent | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2053 | `autogun_p3_m2` | routing | autogun_p3_m2__responsive_ads_initial_conflict | - |
| 2054 | `autogun_p3_m2` | existing_owner | autogun_p3_m2__responsive_existing_owner | - |
| 2055 | `autogun_p3_m2` | manual_lmb_priority | autogun_p3_m2__responsive_ads_initial_conflict | - |
| 2056 | `autogun_p3_m2` | hard_override | autogun_p3_m2__responsive_hard_override | - |
| 2057 | `autogun_p3_m2` | target_switch | native_matrix_ranged_autogun_p3_m2_target_switch | - |
| 2058 | `autogun_p3_m2` | side_rear | native_matrix_ranged_autogun_p3_m2_side_rear | - |
| 2059 | `autogun_p3_m2` | native_ray_lost | autogun_p3_m2__responsive_active_pending_ray_lost | - |
| 2060 | `autogun_p3_m2` | empty_ammo | autogun_p3_m2__responsive_empty_ammo | - |
| 2061 | `autogun_p3_m2` | native_generation | autogun_p3_m2__responsive_native_generation | - |
| 2062 | `autogun_p3_m2` | terminal | autogun_p3_m2__responsive_ads_initial_conflict | - |
| 2063 | `autogun_p3_m2` | trigger_disable | autogun_p3_m2__responsive_active_pending_trigger_disable | - |
| 2064 | `autogun_p3_m3` | idle | autogun_p3_m3__responsive_ads_initial_conflict | - |
| 2065 | `autogun_p3_m3` | ready | autogun_p3_m3__responsive_ads_initial_conflict | - |
| 2066 | `autogun_p3_m3` | native_primary_start | autogun_p3_m3__responsive_ads_initial_conflict | - |
| 2067 | `autogun_p3_m3` | native_auto | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2068 | `autogun_p3_m3` | native_single | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2069 | `autogun_p3_m3` | native_burst | autogun_p3_m3__responsive_ads_initial_conflict | - |
| 2070 | `autogun_p3_m3` | charge_release | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2071 | `autogun_p3_m3` | ads | autogun_p3_m3__responsive_ads_initial_conflict | - |
| 2072 | `autogun_p3_m3` | mode_transition | autogun_p3_m3__responsive_mode_transition | - |
| 2073 | `autogun_p3_m3` | special | autogun_p3_m3__responsive_special_sweep | autogun_p3_m3__responsive_special_hold_sweep |
| 2074 | `autogun_p3_m3` | resource_depletion | autogun_p3_m3__responsive_resource_depletion | - |
| 2075 | `autogun_p3_m3` | reload | autogun_p3_m3__responsive_reload_lifecycle | - |
| 2076 | `autogun_p3_m3` | vent | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2077 | `autogun_p3_m3` | routing | autogun_p3_m3__responsive_ads_initial_conflict | - |
| 2078 | `autogun_p3_m3` | existing_owner | autogun_p3_m3__responsive_existing_owner | - |
| 2079 | `autogun_p3_m3` | manual_lmb_priority | autogun_p3_m3__responsive_ads_initial_conflict | - |
| 2080 | `autogun_p3_m3` | hard_override | autogun_p3_m3__responsive_hard_override | - |
| 2081 | `autogun_p3_m3` | target_switch | native_matrix_ranged_autogun_p3_m3_target_switch | - |
| 2082 | `autogun_p3_m3` | side_rear | native_matrix_ranged_autogun_p3_m3_side_rear | - |
| 2083 | `autogun_p3_m3` | native_ray_lost | autogun_p3_m3__responsive_active_pending_ray_lost | - |
| 2084 | `autogun_p3_m3` | empty_ammo | autogun_p3_m3__responsive_empty_ammo | - |
| 2085 | `autogun_p3_m3` | native_generation | autogun_p3_m3__responsive_native_generation | - |
| 2086 | `autogun_p3_m3` | terminal | autogun_p3_m3__responsive_ads_initial_conflict | - |
| 2087 | `autogun_p3_m3` | trigger_disable | autogun_p3_m3__responsive_active_pending_trigger_disable | - |
| 2088 | `autopistol_p1_m1` | idle | autopistol_p1_m1__responsive_ads_initial_conflict | - |
| 2089 | `autopistol_p1_m1` | ready | autopistol_p1_m1__responsive_ads_initial_conflict | - |
| 2090 | `autopistol_p1_m1` | native_primary_start | autopistol_p1_m1__responsive_ads_initial_conflict | - |
| 2091 | `autopistol_p1_m1` | native_auto | autopistol_p1_m1__responsive_ads_initial_conflict | - |
| 2092 | `autopistol_p1_m1` | native_single | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2093 | `autopistol_p1_m1` | native_burst | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2094 | `autopistol_p1_m1` | charge_release | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2095 | `autopistol_p1_m1` | ads | autopistol_p1_m1__responsive_ads_initial_conflict | - |
| 2096 | `autopistol_p1_m1` | mode_transition | autopistol_p1_m1__responsive_mode_transition | - |
| 2097 | `autopistol_p1_m1` | special | autopistol_p1_m1__responsive_special_lifecycle | - |
| 2098 | `autopistol_p1_m1` | resource_depletion | autopistol_p1_m1__responsive_resource_depletion | - |
| 2099 | `autopistol_p1_m1` | reload | autopistol_p1_m1__responsive_reload_lifecycle | - |
| 2100 | `autopistol_p1_m1` | vent | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2101 | `autopistol_p1_m1` | routing | autopistol_p1_m1__responsive_ads_initial_conflict | - |
| 2102 | `autopistol_p1_m1` | existing_owner | autopistol_p1_m1__responsive_existing_owner | - |
| 2103 | `autopistol_p1_m1` | manual_lmb_priority | autopistol_p1_m1__responsive_ads_initial_conflict | - |
| 2104 | `autopistol_p1_m1` | hard_override | autopistol_p1_m1__responsive_hard_override | - |
| 2105 | `autopistol_p1_m1` | target_switch | native_matrix_ranged_autopistol_p1_m1_target_switch | - |
| 2106 | `autopistol_p1_m1` | side_rear | native_matrix_ranged_autopistol_p1_m1_side_rear | - |
| 2107 | `autopistol_p1_m1` | native_ray_lost | autopistol_p1_m1__responsive_active_pending_ray_lost | - |
| 2108 | `autopistol_p1_m1` | empty_ammo | autopistol_p1_m1__responsive_empty_ammo | - |
| 2109 | `autopistol_p1_m1` | native_generation | autopistol_p1_m1__responsive_native_generation | - |
| 2110 | `autopistol_p1_m1` | terminal | autopistol_p1_m1__responsive_ads_initial_conflict | - |
| 2111 | `autopistol_p1_m1` | trigger_disable | autopistol_p1_m1__responsive_active_pending_trigger_disable | - |
| 2112 | `bolter_p1_m1` | idle | bolter_p1_m1__responsive_ads_initial_conflict | - |
| 2113 | `bolter_p1_m1` | ready | bolter_p1_m1__responsive_ads_initial_conflict | - |
| 2114 | `bolter_p1_m1` | native_primary_start | bolter_p1_m1__responsive_ads_initial_conflict | - |
| 2115 | `bolter_p1_m1` | native_auto | bolter_p1_m1__responsive_initial_conflict | - |
| 2116 | `bolter_p1_m1` | native_single | bolter_p1_m1__responsive_ads_initial_conflict | - |
| 2117 | `bolter_p1_m1` | native_burst | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2118 | `bolter_p1_m1` | charge_release | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2119 | `bolter_p1_m1` | ads | bolter_p1_m1__responsive_ads_initial_conflict | - |
| 2120 | `bolter_p1_m1` | mode_transition | bolter_p1_m1__responsive_mode_transition | - |
| 2121 | `bolter_p1_m1` | special | bolter_p1_m1__responsive_special_sweep | - |
| 2122 | `bolter_p1_m1` | resource_depletion | bolter_p1_m1__responsive_resource_depletion | - |
| 2123 | `bolter_p1_m1` | reload | bolter_p1_m1__responsive_reload_lifecycle | - |
| 2124 | `bolter_p1_m1` | vent | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2125 | `bolter_p1_m1` | routing | bolter_p1_m1__responsive_ads_initial_conflict | - |
| 2126 | `bolter_p1_m1` | existing_owner | bolter_p1_m1__responsive_existing_owner | - |
| 2127 | `bolter_p1_m1` | manual_lmb_priority | bolter_p1_m1__responsive_ads_initial_conflict | - |
| 2128 | `bolter_p1_m1` | hard_override | bolter_p1_m1__responsive_hard_override | - |
| 2129 | `bolter_p1_m1` | target_switch | native_matrix_ranged_bolter_p1_m1_target_switch | - |
| 2130 | `bolter_p1_m1` | side_rear | native_matrix_ranged_bolter_p1_m1_side_rear | - |
| 2131 | `bolter_p1_m1` | native_ray_lost | bolter_p1_m1__responsive_active_pending_ray_lost | - |
| 2132 | `bolter_p1_m1` | empty_ammo | bolter_p1_m1__responsive_empty_ammo | - |
| 2133 | `bolter_p1_m1` | native_generation | bolter_p1_m1__responsive_native_generation | - |
| 2134 | `bolter_p1_m1` | terminal | bolter_p1_m1__responsive_ads_initial_conflict | - |
| 2135 | `bolter_p1_m1` | trigger_disable | bolter_p1_m1__responsive_active_pending_trigger_disable | - |
| 2136 | `bolter_p1_m2` | idle | bolter_p1_m2__responsive_ads_initial_conflict | - |
| 2137 | `bolter_p1_m2` | ready | bolter_p1_m2__responsive_ads_initial_conflict | - |
| 2138 | `bolter_p1_m2` | native_primary_start | bolter_p1_m2__responsive_ads_initial_conflict | - |
| 2139 | `bolter_p1_m2` | native_auto | bolter_p1_m2__responsive_initial_conflict | - |
| 2140 | `bolter_p1_m2` | native_single | bolter_p1_m2__responsive_ads_initial_conflict | - |
| 2141 | `bolter_p1_m2` | native_burst | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2142 | `bolter_p1_m2` | charge_release | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2143 | `bolter_p1_m2` | ads | bolter_p1_m2__responsive_ads_initial_conflict | - |
| 2144 | `bolter_p1_m2` | mode_transition | bolter_p1_m2__responsive_mode_transition | - |
| 2145 | `bolter_p1_m2` | special | bolter_p1_m2__responsive_special_sweep | - |
| 2146 | `bolter_p1_m2` | resource_depletion | bolter_p1_m2__responsive_resource_depletion | - |
| 2147 | `bolter_p1_m2` | reload | bolter_p1_m2__responsive_reload_lifecycle | - |
| 2148 | `bolter_p1_m2` | vent | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2149 | `bolter_p1_m2` | routing | bolter_p1_m2__responsive_ads_initial_conflict | - |
| 2150 | `bolter_p1_m2` | existing_owner | bolter_p1_m2__responsive_existing_owner | - |
| 2151 | `bolter_p1_m2` | manual_lmb_priority | bolter_p1_m2__responsive_ads_initial_conflict | - |
| 2152 | `bolter_p1_m2` | hard_override | bolter_p1_m2__responsive_hard_override | - |
| 2153 | `bolter_p1_m2` | target_switch | native_matrix_ranged_bolter_p1_m2_target_switch | - |
| 2154 | `bolter_p1_m2` | side_rear | native_matrix_ranged_bolter_p1_m2_side_rear | - |
| 2155 | `bolter_p1_m2` | native_ray_lost | bolter_p1_m2__responsive_active_pending_ray_lost | - |
| 2156 | `bolter_p1_m2` | empty_ammo | bolter_p1_m2__responsive_empty_ammo | - |
| 2157 | `bolter_p1_m2` | native_generation | bolter_p1_m2__responsive_native_generation | - |
| 2158 | `bolter_p1_m2` | terminal | bolter_p1_m2__responsive_ads_initial_conflict | - |
| 2159 | `bolter_p1_m2` | trigger_disable | bolter_p1_m2__responsive_active_pending_trigger_disable | - |
| 2160 | `boltpistol_p1_m1` | idle | boltpistol_p1_m1__responsive_ads_initial_conflict | - |
| 2161 | `boltpistol_p1_m1` | ready | boltpistol_p1_m1__responsive_ads_initial_conflict | - |
| 2162 | `boltpistol_p1_m1` | native_primary_start | boltpistol_p1_m1__responsive_ads_initial_conflict | - |
| 2163 | `boltpistol_p1_m1` | native_auto | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2164 | `boltpistol_p1_m1` | native_single | boltpistol_p1_m1__responsive_ads_initial_conflict | - |
| 2165 | `boltpistol_p1_m1` | native_burst | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2166 | `boltpistol_p1_m1` | charge_release | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2167 | `boltpistol_p1_m1` | ads | boltpistol_p1_m1__responsive_ads_initial_conflict | - |
| 2168 | `boltpistol_p1_m1` | mode_transition | boltpistol_p1_m1__responsive_mode_transition | - |
| 2169 | `boltpistol_p1_m1` | special | boltpistol_p1_m1__responsive_special_sweep | - |
| 2170 | `boltpistol_p1_m1` | resource_depletion | boltpistol_p1_m1__responsive_resource_depletion | - |
| 2171 | `boltpistol_p1_m1` | reload | boltpistol_p1_m1__responsive_reload_lifecycle | - |
| 2172 | `boltpistol_p1_m1` | vent | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2173 | `boltpistol_p1_m1` | routing | boltpistol_p1_m1__responsive_ads_initial_conflict | - |
| 2174 | `boltpistol_p1_m1` | existing_owner | boltpistol_p1_m1__responsive_existing_owner | - |
| 2175 | `boltpistol_p1_m1` | manual_lmb_priority | boltpistol_p1_m1__responsive_ads_initial_conflict | - |
| 2176 | `boltpistol_p1_m1` | hard_override | boltpistol_p1_m1__responsive_hard_override | - |
| 2177 | `boltpistol_p1_m1` | target_switch | native_matrix_ranged_boltpistol_p1_m1_target_switch | - |
| 2178 | `boltpistol_p1_m1` | side_rear | native_matrix_ranged_boltpistol_p1_m1_side_rear | - |
| 2179 | `boltpistol_p1_m1` | native_ray_lost | boltpistol_p1_m1__responsive_active_pending_ray_lost | - |
| 2180 | `boltpistol_p1_m1` | empty_ammo | boltpistol_p1_m1__responsive_empty_ammo | - |
| 2181 | `boltpistol_p1_m1` | native_generation | boltpistol_p1_m1__responsive_native_generation | - |
| 2182 | `boltpistol_p1_m1` | terminal | boltpistol_p1_m1__responsive_ads_initial_conflict | - |
| 2183 | `boltpistol_p1_m1` | trigger_disable | boltpistol_p1_m1__responsive_active_pending_trigger_disable | - |
| 2184 | `boltpistol_p1_m2` | idle | boltpistol_p1_m2__responsive_ads_initial_conflict | - |
| 2185 | `boltpistol_p1_m2` | ready | boltpistol_p1_m2__responsive_ads_initial_conflict | - |
| 2186 | `boltpistol_p1_m2` | native_primary_start | boltpistol_p1_m2__responsive_ads_initial_conflict | - |
| 2187 | `boltpistol_p1_m2` | native_auto | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2188 | `boltpistol_p1_m2` | native_single | boltpistol_p1_m2__responsive_ads_initial_conflict | - |
| 2189 | `boltpistol_p1_m2` | native_burst | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2190 | `boltpistol_p1_m2` | charge_release | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2191 | `boltpistol_p1_m2` | ads | boltpistol_p1_m2__responsive_ads_initial_conflict | - |
| 2192 | `boltpistol_p1_m2` | mode_transition | boltpistol_p1_m2__responsive_mode_transition | - |
| 2193 | `boltpistol_p1_m2` | special | boltpistol_p1_m2__responsive_special_sweep | - |
| 2194 | `boltpistol_p1_m2` | resource_depletion | boltpistol_p1_m2__responsive_resource_depletion | - |
| 2195 | `boltpistol_p1_m2` | reload | boltpistol_p1_m2__responsive_reload_lifecycle | - |
| 2196 | `boltpistol_p1_m2` | vent | NATIVE_ABSENCE_PROOF_REQUIRED | - |
| 2197 | `boltpistol_p1_m2` | routing | boltpistol_p1_m2__responsive_ads_initial_conflict | - |
| 2198 | `boltpistol_p1_m2` | existing_owner | boltpistol_p1_m2__responsive_existing_owner | - |
| 2199 | `boltpistol_p1_m2` | manual_lmb_priority | boltpistol_p1_m2__responsive_ads_initial_conflict | - |
| 2200 | `boltpistol_p1_m2` | hard_override | boltpistol_p1_m2__responsive_hard_override | - |
| 2201 | `boltpistol_p1_m2` | target_switch | native_matrix_ranged_boltpistol_p1_m2_target_switch | - |
| 2202 | `boltpistol_p1_m2` | side_rear | native_matrix_ranged_boltpistol_p1_m2_side_rear | - |
| 2203 | `boltpistol_p1_m2` | native_ray_lost | boltpistol_p1_m2__responsive_active_pending_ray_lost | - |
| 2204 | `boltpistol_p1_m2` | empty_ammo | boltpistol_p1_m2__responsive_empty_ammo | - |
| 2205 | `boltpistol_p1_m2` | native_generation | boltpistol_p1_m2__responsive_native_generation | - |
| 2206 | `boltpistol_p1_m2` | terminal | boltpistol_p1_m2__responsive_ads_initial_conflict | - |
| 2207 | `boltpistol_p1_m2` | trigger_disable | boltpistol_p1_m2__responsive_active_pending_trigger_disable | - |

## 6. Implementation units - ordered dependencies, no duplicate owner

The JSON is the authoritative structured delta. The following complete function-level changes are provided for direct implementation. The unit IDs extend existing units where present; they do not replace earlier batches or unrelated requirements. Every unit starts with a focused latest-source check.

### C01-HOLD - P0 / EXTEND_EXISTING_UNIT

Prior physical override/false-HOLD bug applies to exact Arc and P3 windups. The P3 two-step heavy release makes false HOLD after the short light window potentially an unintended different offensive action. Arc has only one unbounded light release, so a dropped HOLD is never a neutral cancel there either.

Original requirements: 21, 22, 23, 24, 27. Assigned marks: arc_rifle_p1_m1, autogun_p3_m1, autogun_p3_m2, autogun_p3_m3.

**Owning functions:**
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua` - ranged_push_owned25, retire_ranged_push25, _cancel_ranged_push25, parse_input140 40-100, 439-484, 1095-1203
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua` - _ranged_special_timing25, _ranged_push_timing 1853-1985

**Native contract:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - _validate_chain_action, _check_chain_actions 762-909
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/arc_rifle/arc_rifle_p1_m1.lua` - special input/windup/contact [617, 683], [684, 774]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p3_m1.lua` - special input/windup/contact [510, 582], [583, 676], [677, 770]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p3_m2.lua` - special input/windup/contact [574, 646], [647, 740], [741, 834]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p3_m3.lua` - special input/windup/contact [519, 591], [592, 685], [686, 779]

**Existing state:** Existing _ranged_push_context25, stage hold/cancel, handler/template/slot, intent epoch, source and observed native start/context, fixed clock generation; native input parser owns duration and hierarchy.

**Function-level changes:**

- Retain the exact already-admitted native windup cancellation obligation through hard physical override before intent epoch invalidation. Do not retain an unadmitted request or arm another contact. On Arc, preserve HOLD while exact original native windup remains and relinquish only at legitimate native interruption or physical special takeover. On P3, preserve cancellation even after light expires and before/after heavy duration becomes legal. Do not emit a false HOLD to cancel.
- Reuse existing native wield/dodge/physical interruption and native currentness checks. Require real observation that the old owner is gone; if same handler action but context/start changed, retire without writing. Never preserve synthetic hold into a different generation.

**Caller changes:**

- Extend the existing hard override path and cancel branch only; R01-CONTACT shares this exact owner. Preserve physical reload/interact/F/G/wield and special inputs.

**State invariants:**

- One native generation and one synthetic owner. Cancellation never synthesizes light or heavy contact. Physical special takeover wins. Real equipment change or generation invalidation retires old owner.

**Preserve:**

- Current emergency guard/dodge and manual primary/RMB paths. Existing special routes of other weapons.

**Development completion:**

- Source path from hard takeover no longer drops an owned native HOLD solely because request/epoch changed; all four held-special marks share the same retirement invariant.

**Future independent acceptance:**

- Controlled exact Arc one-lane and P3 two-lane cancel before/after duration, physical reload/F/G/wield, native dodge and rejection, no unintended contact; live exact native terminal.

**Regression risks:**

- Do not delay real user input to finish automation. Do not make cancel HOLD a persistent orphan.

Dependencies: none beyond existing ownership.

### C02-CONTEXT - P0 / EXTEND_EXISTING_UNIT

Prior stale targeting/world root defect applies to all assigned ray, camera and firing paths. Additionally _trigger49_profile caches a full live snapshot by unit/template/action name/special for 0.05 s; same-name generation, component, world and native slot changes are not in its key. Actual responsive context obtains a fresh _weapon_aim_profile at line 545, so this is not evidence that every emitted shot uses stale cached ammo; cached route/cross-callback selection still lacks ownership proof.

Original requirements: 27, 44, 45, 46. Assigned marks: arc_rifle_p1_m1, autogun_p1_m1, autogun_p1_m2, autogun_p1_m3, autogun_p2_m1, autogun_p2_m2, autogun_p2_m3, autogun_p3_m1, autogun_p3_m2, autogun_p3_m3, autopistol_p1_m1, bolter_p1_m1, bolter_p1_m2, boltpistol_p1_m1, boltpistol_p1_m2.

**Owning functions:**
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingConfigurationAndContext.lua` - _capture_smart_targeting, _direct_local_context, _stock_targeting_context, _weapon_aim_profile 316-376, 760-1000
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingWeaponAndVisibility.lua` - _physics_world, _shot_first_hit 522-532, 664-821
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTriggerAndLedger.lua` - mod._trigger49_profile, mod._trigger64_mode, responsive context 482-505, 530-663
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua` - _reset_runtime, on_disabled, on_unload 129-185, 1365-1387
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingWeaponSwitch.lua` - M.new; s:reset/active/observe 24-103

**Native contract:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/smart_targeting/player_unit_smart_targeting_extension.lua` - init/destroy context 13-105
- `native_source/Darktide-Source-Code-1.13.4/scripts/foundation/managers/world/world_manager.lua` - world removal 69-106
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - start/finish, native action context 266-316, 547-607

**Existing state:** Existing cached player/targeting/unit references, trigger49 cached profile and timing/key, live wa, slot, handler, native mode; C02 and S03 are existing owners.

**Function-level changes:**

- Keep static immutable template metadata cache separate from live snapshot. If _trigger49_profile remains cached, only reuse within a proven same owner/action generation/slot/world/fixed-step and selected native config; never treat prior resource, native due or actual aim state as current. Clear this root in existing reset, owner invalidation, weapon switch, disable/unload. Reuse the fresh profile produced by responsive context for same-step routing rather than obtaining a second stale route hint.
- Before any _physics_world or native vector/actor use, enforce C02 authoritative current unit/targeting registration and world identity; acquire for that callback and discard. Keep Psykhanium valid fallback.

**Caller changes:**

- _trigger64_mode/_trigger49_selected and _inject_fire must not make a competing route from a stale cached snapshot; consume same current mode where feasible. R01-HITSCAN-GEOMETRY reads exact current profile only.

**State invariants:**

- A static template can survive actions; an action snapshot cannot survive handler/start/context, slot, world, player, fixed generation or mode/config invalidation. No native handle retained after owner loss.

**Preserve:**

- Fresh profile at responsive context 545, native active config selection, physical weapon switch and legacy charged controller handoff.

**Development completion:**

- All cache readers explicitly prove current generation or use live data; stale context cannot feed new ray or input admission.

**Future independent acceptance:**

- Same-name native restart, swap same template, reload state changed without name change, alternate fire boundary, disable/re-enable, world replacement; no stale ray or owner.

**Regression risks:**

- Do not claim historical shutdown/heap attribution. Avoid recaching unsafe references under a larger key.

Dependencies: none beyond existing ownership.

### R01-NATIVE-RECEIPT - P1 / ADD_COHERENT_IMPLEMENTATION_UNIT

ResponsiveTrigger.requested_start143 finite-prior branch enforces component/context/raw only when all three pre-fields are nonnil, otherwise accepts name/time. On first acknowledgement s:tick records current num_shots_fired as baseline (248-255) even if an actual first shot has occurred since input parsing; ActionShoot.start resets it to zero (174) and finish resets (707). Later native delta and advanced() OR timestamp/ammo decrease are not exact same-generation emission receipts. This can undercount the first emission, accept a resource change as a shot, or discard a terminal before attribution. Existing native fire cadence remains authoritative and does not need replacement. Mission telemetry certificate uses time-window authorization, not an exact input receipt, and is diagnostic only.

Original requirements: 03, 07, 21, 22, 23, 24, 27, 31, 45, 50. Assigned marks: arc_rifle_p1_m1, autogun_p1_m1, autogun_p1_m2, autogun_p1_m3, autogun_p2_m1, autogun_p2_m2, autogun_p2_m3, autogun_p3_m1, autogun_p3_m2, autogun_p3_m3, autopistol_p1_m1, bolter_p1_m1, bolter_p1_m2, boltpistol_p1_m1, boltpistol_p1_m2.

**Owning functions:**
- `install/mods/SmartAiming/scripts/mods/SmartAiming/ResponsiveTrigger.lua` - M.requested_start143, advanced, s:tick, stop/cancel 37-65, 86-116, 117-376
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTriggerAndLedger.lua` - responsive context, shot_observed, burst_observed, hold/release, mod._trigger49_stop 530-663, 717-790
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTrackingAndFire.lua` - _shot_snapshot, _observe_shot, _stop_fire_simulation 550-681
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua` - M.install existing _prepare_shooting hook 862-912
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartWeaponMissionHooks.lua` - certificate, origin, shooting, _spend_ammunition hook 175-190, 505-560

**Native contract:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot.lua` - start; fixed_update; _prepare_shooting; _spend_ammunition; _next_fire_state; finish; _handle_shot_concluded_stats 100-232, 244-374, 402-567, 653-713, 1168-1230
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - _start_action, _update_action, _finish_action 136-184, 266-316, 547-607

**Existing state:** Pending request p with before_action/component/context/start/raw, native_seen, native_start_t/native_context146, native_component/count/first_count, p.before, native_shots_in_generation, current _shot_auto_authorization13; exact native action_shoot component and fire_last_t; existing scoped native observer hooks and Core telemetry.

**Function-level changes:**

- For production strict requests require all handler/unit/slot/template/action component/context/start/raw/fixed generation prerequisites; do not allow finite previous-start to bypass missing identity. Bind one admission token before actual raw write; no token for rejected/unknown input. During physical conflict record exact physical admission; never infer origin from a timer.
- Extend existing native observation path (SmartFireCycle.install and existing Core shooting/ammo hook integration, not another input writer) with a compact exact emission record for local non-resim ActionShoot generation: handler/component identities, slot/template, native action start/context, used_input, current fire_configuration/index, monotonic per-generation ordinal, actual post-native _shoot and matching _spend_ammunition/shot-concluded boundary. Observe _prepare_shooting only as preparation; counter increment alone is not dispatch. Keep one bounded outstanding generation receipt/consumer, clear on terminal/retirement; no retaining world or action-object graph. If Core telemetry is disabled, exact control receipt must still work via the existing Aiming observation owner; do not depend on opt-in mission metrics.
- Use ActionShoot.start reset as a verified reset boundary, not a sampled positive first baseline. In s:tick consume each verified emission once, including first shot before first parser ACK, and accept real terminal even if component has reset. If no exact first/terminal proof, retain unknown, do not manufacture delta or renew authorization from unrelated snapshot. Snapshot time/ammo remains diagnostics/fallback for non-exact legacy paths only, not a strict receipt.
- Use actual resource readback paired with that emission; native no-cost/crit/reduced/double ammo proc may cause zero/different debit, so no universal one-round delta assertion for live buffs. Record actual amount; controlled base fixtures expect one round. Native data_valid and ranged attack concluded are separate from dispatch; server hit/accuracy remain separate.
- At shot_observed/burst_observed pass the exact observed generation and count (not one callback per arbitrary sample). Preserve real terminal even for shortened burst. At native auto stop or hard handoff, settle only already-owned receipts, stop writing immediately on lost owner, no next trigger until current terminal/handoff confirmed.

**Caller changes:**

- Update responsive context and M.requested_start143 callers to supply exact request and current native identity; replace strict advanced(snapshot,p.before) credit with consumed native emission record; feed same count to existing learning and Veteran offer settlement without inventing target hit. Keep _shot_auto_authorization13 as presentation/diagnostic unless exact generation linked. Extend existing A02 controlled observer rather than building duplicate test framework.

**State invariants:**

- One input admission -> at most one action generation, one emitted shot ordinal counted once; prepare != emission != ammo debit != confirmed hit != terminal. Only same exact owner can settle a receipt. Physical takeover, resim or replacement never credits old action. Native ActionShoot controls cadence and early termination.

**Preserve:**

- Exact idle/ADS root rule and accepted continuation, native max_shots, manual input arbitration, native release and controller exclusivity; no changes to native _shoot calls or game damage.

**Development completion:**

- First actual shot is accounted once when ACK is late; unrelated ammo transfer/previous generation never credited; exact current terminal survives counter reset. All assigned ordinary fire lanes use the same receipt contract.

**Future independent acceptance:**

- First-frame and delayed ACK for single/burst/auto; P3 M1=3 and M3=2, short burst; same action new context, physical same-frame input, no-cost/reduced/double debit, last round, reload/weapon switch, resim, terminal before next sample. Live native stat accuracy remains external.

**Regression risks:**

- Do not double-hook or call native emission function twice; no extra per-shot broadphase or unbounded telemetry. Do not change cadence to make receipts easier.

Dependencies: C02-CONTEXT.

### R01-CONTACT - P2 / EXTEND_EXISTING_UNIT

Existing shell-only offensive special_value137 returns nil for non-shell contact; current _ranged_push_worthwhile/_request_ranged_push requires committed intersecting threat. It is an actual defense implementation, not proactive comparison with ordinary damage. native_special_routes25 accepts only one-step false raw, so P3 heavy two-step branch is not described; existing direct and light routes must not be rewritten. Arc one-lane, P2 direct, P3 two-lane, Bolter and pistol direct sweep are distinct contracts.

Original requirements: 03, 04, 08, 21, 22, 23, 24. Assigned marks: arc_rifle_p1_m1, autogun_p2_m1, autogun_p2_m2, autogun_p2_m3, autogun_p3_m1, autogun_p3_m2, autogun_p3_m3, bolter_p1_m1, bolter_p1_m2, boltpistol_p1_m1, boltpistol_p1_m2.

**Owning functions:**
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput.lua` - raw_step, M.native_special_routes25, M.parser_allows, live_validator/native_admission146 190-309, 318-419
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingRuntimeAndLifecycle.lua` - special_value137, mod.smartdefense_enemy_hint 1114-1212
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua` - _ranged_push_action_settings, _ranged_special_timing25, _ranged_push_timing, _ranged_push_geometry25, _ranged_push_worthwhile, _ranged_push_attack_current25, _request_ranged_push 1779-2055, 3411-3490, 3565-3620
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua` - ranged_push_source_current25, ranged_push_owned25, parse_input140 40-100, 1095-1203

**Native contract:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - _check_chain_actions and _validate_chain_action 762-909
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - native sweep window/actual effect source action damage_window_start/end and actual fixed_update
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/arc_rifle/arc_rifle_p1_m1.lua` - assigned action_push/action_bash*/input branches [[617, 683], [684, 774]]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p2_m1.lua` - assigned action_push/action_bash*/input branches [[481, 575]]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p2_m2.lua` - assigned action_push/action_bash*/input branches [[467, 561]]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p2_m3.lua` - assigned action_push/action_bash*/input branches [[481, 575]]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p3_m1.lua` - assigned action_push/action_bash*/input branches [[510, 582], [583, 676], [677, 770]]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p3_m2.lua` - assigned action_push/action_bash*/input branches [[574, 646], [647, 740], [741, 834]]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p3_m3.lua` - assigned action_push/action_bash*/input branches [[519, 591], [592, 685], [686, 779]]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/bolter_p1_m1.lua` - assigned action_push/action_bash*/input branches [[450, 541]]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/bolter_p1_m2.lua` - assigned action_push/action_bash*/input branches [[447, 538]]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/boltpistol_p1_m1.lua` - assigned action_push/action_bash*/input branches [[454, 547]]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/boltpistol_p1_m2.lua` - assigned action_push/action_bash*/input branches [[454, 547]]
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start, finish, allow_chain_actions, fixed_update, _update_sweep, _is_within_damage_window, _process_hit, _do_damage_to_unit, _damage_profile, _damage_type 207-312, 390-440, 464-550, 895-931, 1330-1505, 1730-1764
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/shotguns/settings_templates/shotgun_damage_profile_templates.lua` - damage_templates.shotgun_weapon_special_bash_light [1910, 2003]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` - damage_templates.autogun_weapon_special_bash [891, 935]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_damage_profile_templates.lua` - overrides.autogun_weapon_special_bash_heavy [936, 968]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/settings_templates/boltpistol_damage_profile_templates.lua` - damage_templates.boltpistol_weapon_special [203, 239]

**Existing state:** Existing source route descriptor (start_action/settings, contact_action/settings, native_chain_time_s, first_contact_s, follow_*), Defense timing/geometry and Core _ranged_push_context25 transaction; existing SmartAiming target ordinary native damage/shot interval and normal context/age snapshot in smartdefense_enemy_hint.

**Function-level changes:**

- Extend the current route descriptor only for the exact native two-step P3 heavy sequence: first true weapon_extra_hold with native duration, second false weapon_extra_hold, no auto-completion, finite native release window. Keep raw_step conservative for unrelated inputs. Describe duration and follow chain gate separately; do not conflate main time, scaled native windup time and parser duration. For Arc preserve the existing one-step unbounded light release; for direct sweeps preserve pressed Extra.
- In _ranged_special_timing25/_ranged_push_timing, choose exact legal start or continuation by route, not pairs order or shared weapon family. Native handler time scale applies separately to windup/contact; duration/window must obey native parser and fixed time. For heavy, hold until actual chain admission of that specific key; for light, release only in its actual window. For P2 M2, no assumed ADS firing special chain. Recheck geometry/current owner and native parser on release, not just at initial offer.
- Extend existing ordinary-vs-special scoring path alongside shell-specific special_value137, not inside shell fields. Produce a scalar contact opportunity for same live target, validated current native action/slot, reach/sweep contact, own damage profile/armor/stagger, time to first useful effect, recovery and ordinary shot availability/cost. Use native damage calculator with correct sweep damage type and scaled contact; missing exact reach or effect stays unknown. Preserve hard disabler, defensive veto, weakspot exposure and current weapon ordinary comparison. Do not give a bash an unconditional win because of zero ammo cost.
- Extend the existing Defense/Core request record with an explicitly distinct offensive opportunity scope (new field in existing record, not another owner). Keep _ranged_push_attack_current25 and its TTI/burster gate unchanged for defensive requests. For an offensive request, require fresh same-target ordinary/special comparison, actual hostile unit, current geometry and current safe offense window; do not fabricate rec.committed/intersects or fake TTI. Use existing request timing, generation, input writer and exact cancellation; existing genuine defense preempts. Reevaluate the chosen lane at each commit boundary, not change a held route to a different generation/branch.
- When native contact starts, observe its new exact context and actual sweep window/terminal, debit only actual resource (these sweeps do not spend a normal round). Input delivery or elapsed time does not certify damage. Reuse existing recovery/physical handoff and C01-HOLD.
- Do not infer a heavy damage profile from the light profile. autogun_weapon_special_bash_heavy is a native override of autogun_weapon_special_bash: attack distribution 50-150 vs 25-75, own resistance and ragdoll overrides; preserve inherited is_push and armor coefficients. boltpistol_weapon_special has its own attack/impact and stagger override. Arc uses shotgun_weapon_special_bash_light. Evaluate actual damage/contact using current mark, armor, action time scale and native damage profile; do not copy this static distribution as final damage.

**Caller changes:**

- mod.smartdefense_enemy_hint supplies current scalar contact offer to existing _request_ranged_push decision owner, alongside existing shell comparator. _request_ranged_push and parse_input140 consume explicitly scoped defense vs offense records; do not weaken true defense path. Add native heavy descriptor only to existing route consumer; no additional Aiming input writer.

**State invariants:**

- Direct press is not HOLD. Light is not heavy. No fake committed threat or TTI. No release on a retired generation. Existing manual/defense owner wins. No synthetic fire/contact overlap; actual native recovery controls new offense.

**Preserve:**

- Existing shell-specific comparator and alternate shell rules; Arc light route; P2/Bolt direct sweep; existing emergency special requests; P1/Autopistol flashlight untouched. No native source modification.

**Development completion:**

- All 11 assigned contact identities have route-specific value and exact legal native execution/settlement through one existing owner; P3 heavy and Arc one-lane proof are explicit.

**Future independent acceptance:**

- Direct and held route native admission, armor-dependent nonlethal/lethal/interrupt value, unarmed/armed ordinary comparison, ADS interruption and recovery, P3 light/late/qualified heavy, held cancel at each phase, no ammo loss or extra input; live actual contact/damage separate.

**Regression risks:**

- Never treat pure defensive push, state-only utility or unreachable native action declaration as damaging opportunity. Optional value must not starve protection.

Dependencies: C01-HOLD, C02-CONTEXT, R01-NATIVE-RECEIPT.

### R01-HITSCAN-GEOMETRY - P2 / ADD_COHERENT_IMPLEMENTATION_UNIT

SmartAimingWeaponAndVisibility._shot_first_hit always invokes a generic HitScan.raycast both/filter at 674-675. Eight assigned templates use native separate statics ray + dynamics sphere queries. Native ActionShootHitScan._shoot merges/sorts configured collision results. A generic center ray can omit an earlier native sphere actor; direct targeting/weakspot/safety can disagree with native first surface. Default-ray seven assigned marks do not need a different geometry path.

Original requirements: 03, 04, 06, 07, 08, 21, 24, 27, 44. Assigned marks: arc_rifle_p1_m1, autogun_p3_m1, autogun_p3_m2, autogun_p3_m3, bolter_p1_m1, bolter_p1_m2, boltpistol_p1_m1, boltpistol_p1_m2.

**Owning functions:**
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingWeaponAndVisibility.lua` - _shot_first_hit, _ray_first_hit, _target_los_admission146, _current_center_first_hits 664-934
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTriggerAndLedger.lua` - _direct_enemy19, _direct_trigger_candidate19 265-365
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetEvaluation.lua` - _final_damage_candidates, mod._evaluate_forced_head, _evaluate_enemy 114-262, 927-1036, 1083-1661
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingDamageAndWeakspots.lua` - native spread/headshot guard ray consumer source _shot_first_hit call at 736
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingSpreadAdapter.lua` - family_info and ray adapter 115-164

**Native contract:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot_hit_scan.lua` - _shoot 145-200
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/attack/hit_scan.lua` - raycast, sphere_sweep, process_hits tuple 27-53, 94-114
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/arc_rifle/settings_templates/arc_rifle_hitscan_templates.lua` - hitscan_templates.arc_rifle_p1_m1_hitscan [10, 30]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_hitscan_templates.lua` - hitscan_templates.autogun_p3_m1_bullet [93, 113]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_hitscan_templates.lua` - hitscan_templates.autogun_p3_m2_bullet [114, 134]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/settings_templates/autogun_hitscan_templates.lua` - hitscan_templates.autogun_p3_m3_bullet [135, 155]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/settings_templates/bolter_hitscan_templates.lua` - hitscan_templates.default_bolter_boltshell [11, 41]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/settings_templates/bolter_hitscan_templates.lua` - hitscan_templates.bolter_m2_boltshell [42, 72]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/settings_templates/boltpistol_hitscan_templates.lua` - hitscan_templates.default_boltpistol_hitscan [11, 41]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/settings_templates/boltpistol_hitscan_templates.lua` - hitscan_templates.boltpistol_m2_hitscan [42, 72]

**Existing state:** Current profile.mode.configuration.hit_scan_template, native collision_tests list, existing _physics_world authoritative acquisition (C02), existing hit tuple/zone/blocker classification and target admission.

**Function-level changes:**

- Extend _shot_first_hit with optional exact current shot profile/config argument for weapon fire callers. If no collision_tests, keep native default both ray. If configured, validate finite range and exact supported test/against/filter/radius values; call read-only HitScan.raycast and HitScan.sphere_sweep exactly according to live config (local rewind=0); merge local result tuples and order by finite hit distance, fail closed on invalid/missing result. Handle named or tuple fields like native hit_scan.lua. Do not call process_hits or attack APIs, never cache native hits across callbacks.
- Reuse existing actor/health/hostility/shield classification and first-surface acceptance after merging. Unknown/static blockers remain blockers. On equal distance prefer conservative blocker; do not claim exact server hit or bypass cover based on penetration forecast. Limit native calls to configured finite list (these eight have exactly two). Retire stale world via C02.
- Propagate exact profile through ranged direct admission, ranged candidate ray/LOS, ranged spread adapter and current center check. Leave generic melee/manual mission-object/solid-wall ray behavior unchanged unless that caller explicitly asks for a real ranged fire configuration. Native reach clamp and primary target safety are mandatory; extra AoE work is optional.

**Caller changes:**

- Pass live profile at _direct_enemy19 line 299; _evaluate_enemy/forced-head candidate calls at 931,1101 and downstream LOS; spread guard at DamageAndWeakspots line736 and SpreadAdapter line160; current center and refresh callers retain same verified owner. Unknown active config fails closed for automated shooting. Corruptor/manual-object generic ray remains as its own existing path.

**State invariants:**

- Native configured first-surface forecast is read-only and uses current generation; static walls, shield/first dynamic blocker cannot be ignored. No cross-world cached native actor. No speculative multi-target result from a geometry query.

**Preserve:**

- Default-ray P1/P2/Autopistol paths; rear preview requires front admission; manual mission objects, projectile interception, current native range and weakspot priority.

**Development completion:**

- Eight assigned split-query configurations use actual selected native collision geometry on all relevant ranged admission/aim paths; default marks still use old exact ray.

**Future independent acceptance:**

- Static wall nearer than dynamic sphere, off-center first actor, friendly/hostile/shield actor, initial overlap, malformed/native nil tuples, current/retired world, distinct P3 radii and Arc/Bolt .1, unchanged default-ray marks; actual game result not inferred.

**Regression risks:**

- No native side effects; no ray count explosion; do not conflate sphere position with certified weakspot without zone proof.

Dependencies: C02-CONTEXT.

### R01-ARC-VALUE - P3 / ADD_COHERENT_IMPLEMENTATION_UNIT

SmartFireCycle.describe correctly labels native chain/auto and direct damage, but SmartAoEValue.native_profile and profile have no Arc hitscan-chain path. Existing Staff chain footprint is not the Arc mechanism. Target selection can rank the direct shot but ignores source-proven additional chain opportunity and its hip/braced differences.

Original requirements: 03, 04, 06, 08, 47. Assigned marks: arc_rifle_p1_m1.

**Owning functions:**
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua` - M.describe, M.live_description 333-375, 452-581
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingConfigurationAndContext.lua` - _weapon_aim_profile 760-1000
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAoEValue.lua` - native_profile, M.profile, M.choose, factor_for 33-95, 127-151, 211-423
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetEvaluation.lua` - _evaluate_enemy, mod._retire_aoe_scan18 1056-1082, 1128-1155, 1409-1448, 1539-1570

**Native contract:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/arc_rifle/arc_rifle_p1_m1.lua` - action_shoot_hip / action_shoot_braced 306-460
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_chain_lightning_templates.lua` - arc_rifle_p1_arc / _braced 30-71
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot_hit_scan.lua` - init, _try_make_chain_from_shoot, _try_find_furthest_alive_minion_hit, _try_find_closest_enemy_to_furthest_dead_enemy_hit 30-135, 145-204
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/utilities/chain_lightning_action.lua` - make_chain_from_target, _find_new_targets, _find_new_chain_targets, _deal_chain_lightning_damage 79-104, 190-284
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/chain_lightning.lua` - JUMP_VALIDATION, jump, is_valid_target, max_targets, targeting_parameters 139-152, 172-235, 342-407, 408-497, 538-564

**Existing state:** Exact live fire action, chain_settings and live weapon_chain_lightning_template from native weapon tweak, current stat_buffs, current bounded enemy snapshot and direct hit geometry; existing AoE arena/retire path.

**Function-level changes:**

- In _weapon_aim_profile expose current selected action chain template and resolved native live chain parameters only when selected action identity is verified. For non-active mode use exact selected weapon tweak; never substitute unrelated currently active chain. Base max_jumps one hip/two brace, max_targets one, radius/angle live interpolation and buff modifiers via read-only ChainLightning.targeting_parameters. Preserve same direct scan/profile on both; chain link profile from actual action.chain_damage_settings.
- In existing SmartAoEValue.native_profile/profile add explicit native Arc chain opportunity (distinct from stream and Staff). Reuse bounded existing target snapshot. Forecast only plausible eligible live nodes with native current side, alive, untargetable/electrocuted target-or-source gate, radius, angle, vertical/LOS conditions; no native ChainLightning.jump/make_chain execution. Respect unique targets, max jumps and current trait modifiers. Native root may differ after actual hit or death; if root or required geometry/buff unknown, keep direct value only or conservative opportunity label, never guaranteed chain hit.
- Score collateral control/damage using actual link profile and conservative known eligible targets, not direct hit damage repeated at each target. Do not use generic AoE circle as all targets hit. Keep exact direct priority and hard disabler/safety veto; no group score can create new primary admission. Reuse existing S03 budget and temporary arena; retire at callback/owner change.

**Caller changes:**

- Pass only current action-local scalar chain parameters into AoE profile/choose and existing _evaluate_enemy bounded candidate path. Preserve normal direct estimate and native shot receipt family chain/auto.

**State invariants:**

- One native round may cause separate server chain effects. Estimated eligible jumps are not receipts; no guaranteed root or damage from snapshot. No universal extra jump, no invented braced direct power.

**Preserve:**

- Native full-auto cadence, current aim/brace transition, direct armor/weakspot value, actual native stat and effect accounting, hard safety priority.

**Development completion:**

- Arc direct vs eligible chain opportunity modeled from exact hip/braced native contracts with conservative unknown fallback and existing budget.

**Future independent acceptance:**

- One vs two base jumps, talent/trait changes, source or target electrocuted, blocked nearest/visible eligible, dead root fallback, brace transition and actual native server hit results independently; 630 history positions are unchanged.

**Regression risks:**

- Do not force side/rear target switch for speculative chain. Do not invoke server effects or mutate native chain graph.

Dependencies: R01-HITSCAN-GEOMETRY, R01-NATIVE-RECEIPT, S03-BUDGET.

### R01-BOLT-VALUE - P3 / ADD_COHERENT_IMPLEMENTATION_UNIT

Native HitScan.process_hits selects damage_type_explode vs damage_type at actual distance with explosion_arming_distance_multiplier (104-108,377-400). _damage_type_for always prioritizes fc.damage_type and ignores distance/armed variant. Additionally SmartFireCycle.describe.explosive considers shell/projectile only and SmartAoEValue.native_profile has no Bolt conditional hitmass/penetration contract. Therefore armed direct type and conditional group effect opportunity are not represented. Native single/auto cadence is correct; do not convert hitscan to projectile/shell.

Original requirements: 03, 04, 06, 08, 31, 47. Assigned marks: bolter_p1_m1, bolter_p1_m2, boltpistol_p1_m1, boltpistol_p1_m2.

**Owning functions:**
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingDamageAndWeakspots.lua` - _damage_type_for, _estimate_noncrit_damage 137-174, 242-371
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua` - M.describe, M.live_description 333-375, 452-581
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAoEValue.lua` - native_profile, M.profile, factor_for, M.choose 33-95, 127-151, 211-423
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetEvaluation.lua` - _evaluate_enemy 1128-1155, 1409-1448, 1539-1570
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/veteran_accuracy_finish.lua` - API.primary_offer 324-370

**Native contract:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/attack/hit_scan.lua` - process_hits, _fetch_damage_type 53-112, 217-326, 377-400
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/ranged_action.lua` - target_index, explosion_arming_distance, armor_explosion, hitmass_explosion 12-139
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/attack/hit_mass.lua` - target_hit_mass, consume_hit_mass, hit_mass_limit_reached, stopped_attack 12-112
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/settings_templates/bolter_hitscan_templates.lua` - hitscan_templates.default_bolter_boltshell [11, 41]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/settings_templates/bolter_hitscan_templates.lua` - hitscan_templates.bolter_m2_boltshell [42, 72]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/settings_templates/boltpistol_hitscan_templates.lua` - hitscan_templates.default_boltpistol_hitscan [11, 41]
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/settings_templates/boltpistol_hitscan_templates.lua` - hitscan_templates.boltpistol_m2_hitscan [42, 72]

**Existing state:** Current configuration.damage_type, damage_type_explode and hit_scan_template.damage; target actual hit distance/zone/armor and live attacker stat_buffs; existing native damage estimate and AoE shortlist, penetration/conditional explosion templates, existing Veteran opt-in filter.

**Function-level changes:**

- Extend _damage_type_for caller contract with current actual candidate hit distance and validated live attacker stat_buffs (already read in _estimate_noncrit_damage); for active shoot_hit_scan with native arming configuration follow _fetch_damage_type noncrit branch and scaled threshold exactly. At boundary select native armed type; if distance/buff/type unavailable, do not substitute a guaranteed armed effect. Preserve charged/profile selection and native noncrit behavior. Compare direct damage using actual direct profile, not explosion profile.
- Represent explicit conditional hitscan effect metadata in current mode separately from cadence/family/prediction; bind to exact config. Use native hitmass_consumed_explosion kill/stop templates and penetration.stop_explosion_template, hitmass/armor/attack-result and scaled arming gates. Do not simply mark all armed shots as unconditional circle damage. Mode.explosive and N02 eligibility must distinguish conditional effects; preserve intentional exclusion until exact native accuracy accounting shown.
- Extend existing SmartAoEValue native conditional line/effect valuation with exact Bolt source data. For credible first contact, use native noncrit hitmass budget and consume/stop read-only contract; no native attacks. Only forecast kill vs stop when known noncrit outcome/health and depleted budget justify that branch, with actual explosion profile and radius/LOS; otherwise no guaranteed collateral. World penetration stop depends actual surface and penetration; no wall bypass, no fabricated second hit. M1 vs M2 use exact depth, range, scaled arming, target_index increase and own profiles. Do not blindly reuse Plasma armor-specific unconditional approximation.
- Evaluate direct and conditional opportunity on same current bounded snapshot and shared S03 deadline, preserving first-hit safety and direct weakspot/torso comparison. Carry exact actual shot identity for native receipt separately from damage forecast.

**Caller changes:**

- Update _estimate_noncrit_damage call to _damage_type_for with already-read distance/stat buffs; keep other callers compatible. _weapon_aim_profile/M.describe expose exact selected effect metadata; SmartAoEValue.profile and _evaluate_enemy consume it only in supported modes. N02-ACCURACY extension below controls any eligibility change, no extra trigger.

**State invariants:**

- Armed type requires exact native distance/buff. Explosion depends native result, hitmass and stop, not every hit. No guaranteed penetration or hit receipt. Single-config native cadence and one-round base resource are unchanged.

**Preserve:**

- Actual Bolt hip auto/ADS single and pistol single, native aim/camera, existing Plasma/pellet handling, manual controls, noncrit direct damage and native safety.

**Development completion:**

- All four assigned Bolt marks compare direct native armed/nonarmed type and source-proven conditional effect with unknown fallback; no unconditional explosion credit.

**Future independent acceptance:**

- Below/at/above scaled arming, M1 vs M2, current armor/head/torso, kill vs stop vs dodge, insufficient hitmass depletion, world-stop versus no penetration, native actual hit and explosion outcomes separately; mode/cadence and manual recovery unchanged.

**Regression risks:**

- No new native damage calls. Do not regress direct lethal comparisons or count explosion as multiple ranged attacks.

Dependencies: R01-HITSCAN-GEOMETRY, R01-NATIVE-RECEIPT, S03-BUDGET.

### N02-ACCURACY - P4 / EXTEND_EXISTING_UNIT

Existing primary_offer excludes mode.explosive but current hitscan Bolt effects are not exposed by M.describe.explosive. All four Bolt marks can have conditional blast and are family hitscan. The native _handle_shot_concluded_stats records one native ranged attack if shot_result.data_valid; neither blast victims nor modeled geometry prove the exact hit/stat settlement. This is an eligibility gap relative to existing conservative contract, not evidence that every Bolt shot fails the penance.

Original requirements: 31. Assigned marks: bolter_p1_m1, bolter_p1_m2, boltpistol_p1_m1, boltpistol_p1_m2.

**Owning functions:**
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/veteran_accuracy_finish.lua` - API.primary_offer, primary_observed and pending settlement 324-405, 417-467
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua` - M.describe 333-375
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTriggerAndLedger.lua` - responsive offer admission, shot_observed, burst_observed 557-576, 717-740

**Native contract:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot.lua` - _handle_shot_concluded_stats, _spend_ammunition 481-567, 1168-1180
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua` - whole mission Veteran accuracy predicate 4412-4433
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/ranged_action.lua` - hitmass_explosion 86-139

**Existing state:** Existing explicit opt-in, offer ammo/action/context, native whole-mission accuracy and shot budget, pending/settling owner.

**Function-level changes:**

- Preserve conservative exclusion of explosive/unknown configurations by consuming exact conditional hitscan effect metadata from R01-BOLT-VALUE. Do not admit Bolt just because current legacy explosive=false. If later independently established native stat semantics allow exact single direct Bolt shot, extend only that demonstrated route using same current stat readback; do not count explosion recipients as trigger/hit.
- Pair each observed native emission with exact resource and native stat evidence through R01-NATIVE-RECEIPT. No second trigger, no invented hit evidence, no changed native mission success/remaining ammo rule.

**Caller changes:**

- API.primary_offer uses current active config effect descriptor and existing safe veto; responsive owner remains sole writer.

**State invariants:**

- Explicit opt-in and whole-mission native accuracy/zero ammo/success preserved. Unknown effect/native stat does not create admission.

**Preserve:**

- Current ordinary single, supported finite hitscan burst/auto stop, shell and advisory paths.

**Development completion:**

- Conditional bolt effect cannot bypass existing conservative mode eligibility because of metadata omission; exact native accounting remains external.

**Future independent acceptance:**

- Opt-in/advisory, armed/unarmed branch, one native stat event, actual ammo consumption, last round/mission win and failure, no area-hit fabrication.

**Regression risks:**


Dependencies: R01-BOLT-VALUE, R01-NATIVE-RECEIPT.

### S03-BUDGET - P6 / EXTEND_EXISTING_UNIT

Existing Aiming native damage/zone/root/aoe paths bound local work but do not consume Core begin_optional deadline. Shared budget owner already exists; new configured rays and conditional group comparisons must not add another independent scheduler. No measured 3 ms compliance claimed.

Original requirements: 03, 04, 06, 07, 47. Assigned marks: arc_rifle_p1_m1, autogun_p1_m1, autogun_p1_m2, autogun_p1_m3, autogun_p2_m1, autogun_p2_m2, autogun_p2_m3, autogun_p3_m1, autogun_p3_m2, autogun_p3_m3, autopistol_p1_m1, bolter_p1_m1, bolter_p1_m2, boltpistol_p1_m1, boltpistol_p1_m2.

**Owning functions:**
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetEvaluation.lua` - _evaluate_enemy, mod._retire_aoe_scan18 1056-1082, 1128-1155, 1409-1448, 1539-1661
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAimingTargetSelection.lua` - _choose_candidate, _refresh_locked_candidate 700-1086, 1119-1379
- `install/mods/SmartAiming/scripts/mods/SmartAiming/SmartAoEValue.lua` - M.choose, scratch arena 179-210, 273-423
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatPerformanceBudget.lua` - tick, begin_optional, finish_optional, reset 56-108, 138
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatFeatureBridge.lua` - runtime, solver_limits, aim_scan_interval, optional jobs 26-28, 96-104, 156-162

**Native contract:**

**Existing state:** Existing core.smart_api:runtime().budget, current bounded target snapshot and Aiming scratch arena/zone cache, current mandatory direct ray and physical/native owner checks.

**Function-level changes:**

- Extend existing S03 shared cooperative owner, not a new budget. Pass one current frame deadline/remaining budget into optional extra candidate zones, nonurgent challengers and Arc/Bolt group work. Reuse same validated snapshot only within current owner/geometry/armor/mode frame; release scratch on normal/error/cancel. Use begin_optional/finish_optional on existing runtime budget (or compatible extension of existing API).
- Mandatory current primary safety/first-hit, defensive/manual and native receipt settlement are not optional budget jobs. If optional budget unavailable, keep safe direct candidate/unknown effect, not stale target or weaker protection. Avoid re-query of identical configured ray within the same proven callback, but not across world/slot/action generation.

**Caller changes:**

- Use Core existing runtime budget from SmartAiming owner; optional choice and new R01 group evaluators consume same deadline, not nested independently additive grants.

**State invariants:**

- No starvation of defense, manual input, native terminal or required safety checks. Optional work stops at shared deadline. No retained native references from canceled jobs.

**Preserve:**

- Current local caps, spread checks, priority target safety, current-only measured performance requirements.

**Development completion:**

- Single existing cooperative budget used for new optional range value, with explicit safe fallback and no additional scheduler.

**Future independent acceptance:**

- Equal-work comparison, dense scene, actual ray/damage counts, 3 ms shared objective and tail latency, 170+20+12 measurements and determinism only when authorized.

**Regression risks:**

- Avoid creating dependency cycle: S03 implementation before optional value callers; R01-ARC/BOLT consume its API.

Dependencies: C02-CONTEXT.

### A02-FIRE - P7 / EXTEND_EXISTING_UNIT

630 assigned historical rows in 195 selected join groups, maximum multiplicity 8; global 2286 positions preserved. current_acceptance18.report reuses each matching marker for every historical row. Current controlled fixture emits identity tokens, not actual server hit receipts. Exact current cardinality must consume independently identified observations.

Original requirements: 03, 07, 50. Assigned marks: arc_rifle_p1_m1, autogun_p1_m1, autogun_p1_m2, autogun_p1_m3, autogun_p2_m1, autogun_p2_m2, autogun_p2_m3, autogun_p3_m1, autogun_p3_m2, autogun_p3_m3, autopistol_p1_m1, bolter_p1_m1, bolter_p1_m2, boltpistol_p1_m1, boltpistol_p1_m2.

**Owning functions:**
- `validation/current_acceptance18.py` - report 471-491, 573-619
- `validation/harness/test_native_ranged143.lua` - observed_identities, native shooting fixture / run_responsive_case 297, 534, 621-635, 1393-1945
- `validation/harness/direct.py` - inventory 42-73

**Native contract:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_shoot.lua` - native start, emission, spend, terminal 100-232, 244-374, 481-567, 653-713

**Existing state:** Existing raw marker parsing, current candidate/source/harness/execution identity, historical key fields, per-case raw output and sha256, current direct fixtures.

**Function-level changes:**

- Use inventory delta historical_fire_observations with original row, exact group key and occurrence. Preserve all 2286 historical positions; compare required cardinality to distinct current receipt identities. In existing fixture extend native emission marker with per-action ordinal, actual fire config/index, start/context, native terminal and same-generation ammo settlement; preserve legacy format as historical input only. Do not count duplicate same generation/ordinal or invalid terminal; keep raw receipt and reason.
- In report parse every actual current marker occurrence (not generic PASS), validate exact execution identity/hash and case status, consume each distinct valid current observation once per compatible key. Historical start/context are historical, not equality keys; fresh timestamps/generation are proof of distinctness. Wrong mode or wrong scenario cannot fill another row. Retain surplus/unmatched/current applicable modes and failures.

**Caller changes:**

- Reuse current report and native fixture; all 195 group counts and 630 original rows are in delta. Preserve A04-JIT prerequisite and current-only exact candidate provenance.

**State invariants:**

- No historical PASS transfer; one current observation cannot satisfy two required distinct observations. Multiple same-generation rounds need distinct emission ordinals, not merely same start/context. No fabricated server hits.

**Preserve:**

- All 2286 historical records, current raw markers, existing fixture case IDs, all 19 gate definitions.

**Development completion:**

- Assigned 630 historical rows each have independently consumable current requirement; entire report preserves original denominator and explicit unresolved/missing/duplicate evidence.

**Future independent acceptance:**

- Later authorized test of one marker against six required -> one; eight distinct valid markers -> eight; duplicated ordinal, incorrect mode, failed fixture, stale source, missing terminal or payment fail.

**Regression risks:**


Dependencies: R01-NATIVE-RECEIPT, A04-JIT.

### A05-MATRIX - P7 / EXTEND_EXISTING_UNIT

Assigned 360 field positions: 301 original mapped registered cases, 58 native-absence proof positions, one unmapped P3 M2 special. Prior report direct PASS bypasses field normalization; generic P3 special_sweep only observes one lane and arc held-special fixture assumes two lanes for any action_bash_start. Existing proposed P3 M2 route in ranged_scope18 is not registered. All old fields must remain.

Original requirements: 03, 04, 06, 07, 08, 24, 27, 50. Assigned marks: arc_rifle_p1_m1, autogun_p1_m1, autogun_p1_m2, autogun_p1_m3, autogun_p2_m1, autogun_p2_m2, autogun_p2_m3, autogun_p3_m1, autogun_p3_m2, autogun_p3_m3, autopistol_p1_m1, bolter_p1_m1, bolter_p1_m2, boltpistol_p1_m1, boltpistol_p1_m2.

**Owning functions:**
- `validation/current_acceptance18.py` - report 446-491, 583-619
- `validation/harness/ranged_scope18.py` - execution_case, run 21-67, 75-138
- `validation/harness/direct.py` - inventory 42-73
- `validation/harness/test_native_ranged143.lua` - source_ranged_lifecycle, run_responsive_case 1037-1242, 1393-1945
- `validation/CURRENT_MATRIX_CASES_143.csv` - assigned 360 rows see inventory delta exact record ordinals

**Native contract:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/arc_rifle/arc_rifle_p1_m1.lua` - actual fire + special hierarchy see per-record native action and hierarchy spans
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p1_m1.lua` - actual fire + special hierarchy see per-record native action and hierarchy spans
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p1_m2.lua` - actual fire + special hierarchy see per-record native action and hierarchy spans
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p1_m3.lua` - actual fire + special hierarchy see per-record native action and hierarchy spans
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p2_m1.lua` - actual fire + special hierarchy see per-record native action and hierarchy spans
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p2_m2.lua` - actual fire + special hierarchy see per-record native action and hierarchy spans
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p2_m3.lua` - actual fire + special hierarchy see per-record native action and hierarchy spans
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p3_m1.lua` - actual fire + special hierarchy see per-record native action and hierarchy spans
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p3_m2.lua` - actual fire + special hierarchy see per-record native action and hierarchy spans
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autoguns/autogun_p3_m3.lua` - actual fire + special hierarchy see per-record native action and hierarchy spans
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/autopistols/autopistol_p1_m1.lua` - actual fire + special hierarchy see per-record native action and hierarchy spans
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/bolter_p1_m1.lua` - actual fire + special hierarchy see per-record native action and hierarchy spans
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolters/bolter_p1_m2.lua` - actual fire + special hierarchy see per-record native action and hierarchy spans
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/boltpistol_p1_m1.lua` - actual fire + special hierarchy see per-record native action and hierarchy spans
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/bolt_pistols/boltpistol_p1_m2.lua` - actual fire + special hierarchy see per-record native action and hierarchy spans

**Existing state:** Existing exact case maps, direct inventory/registration, native prefix fixture and current-only proof ingestion, current_field normalization.

**Function-level changes:**

- Register autogun_p3_m2__responsive_special_hold_sweep via existing direct.inventory or existing supplemental registry (one registration only). Also require same existing held-route adapter for P3 M1/M3 as additional case, retaining original responsive_special_sweep registrations; use explicit source lane count, not action_bash_start=>2. Arc has exactly one native light lane. Keep original special_sweep case and supplement exact one-lane synthetic/cancel witness; do not replace original denominator or claim phantom heavy.
- Extend source_ranged_lifecycle held-special branch to validate each actual parser sequence and per-lane terminal/resource. Existing physical fixture proves native input lifecycle only; add exact actual Defense/Core automatic owner request/hold/release/cancel and ordinary-vs-special comparison assertions through existing test_production143.lua integration paths, not a second framework. For direct sweeps assert actual window/context and no ammo debit; state-only flashlight fixture assert real toggle activation/deactivation and no synthetic fire.
- Apply same exact-field normalization to verified direct and ranged results. Use field-specific assertions in delta; direct root PASS cannot establish ADS, burst, special, native generation or terminal unless exact evidence. Bolter auto hip and single ADS must be distinct; where historical existing map points one ADS case for both, require explicit hip root controlled marker for native_auto and ADS single marker for native_single without removing original mapped case.
- Add authenticated current native absence ingestion for all 58 tagged rows. Prove from current pinned weapon graph + actual native handling, not source name or blank case. Absence of burst/single/auto corresponds to actual mode; charge_release/vent absence excludes inherited F/G paths and held melee special. Keep absence distinct from PASS and unknown.

**Caller changes:**

- Use delta matrix_positions for every field. Add proposed specific cases in existing registry; execute only through existing current-only path after separate authorization. A02 handles fire observation cardinality, A04 actual LuaJIT prerequisite.

**State invariants:**

- 360 rows retain identities and denominator; whole 1560 unchanged. Missing native proof stays unresolved, not NOT_APPLICABLE by assumption. Generic receipt not enough for unrelated field; multiple fields may share one fixture only with separate field proof.

**Preserve:**

- Original 301 mappings and all historical fixture definitions, 19 required gates, 65 marks, 2286 fire observations, exact current native/live separation.

**Development completion:**

- One missing mapping resolved by actual registration, three P3 heavy/light branches covered, 58 absence positions ingested with exact authenticated proof, every assigned field exact assertions and no fake PASS.

**Future independent acceptance:**

- Authorized current candidate controlled native fields, failed/incomplete/wrong case, exact absence vs unknown, actual native hit/damage separate, all relevant live ownership and performance.

**Regression risks:**


Dependencies: A04-JIT, A02-FIRE, R01-CONTACT, R01-NATIVE-RECEIPT, R01-HITSCAN-GEOMETRY.

## 7. Evidence boundaries and workflow

- Scope is exactly original RANGED positions 1-15; existing original queue omissions contain no RANGED rows. Scope override reopens all 15 prior dispositions. No other inventory positions or original requirements are closed or replaced.
- Source-level disposition concerns the inspected native action/ownership/effect contracts; no runtime hit, exact live item roll, arbitrary talent/trait combination, measured time, server result or compiled compatibility is certified. The source-pinned literal values are not final live damage or cadence. Native dynamic callbacks and gameplay owner state require future exact-candidate witnesses.
- Historical canonical production and harness identities are carried from the final queue; no fresh whole-install or whole-harness fingerprint is claimed. Archive hash and byte identity of referenced extracted files were independently verified.
- No executable validation, no production edits, no GitHub, no baseline, no release. Matrix map is a source-backed implementation and future evidence plan; no case is credited PASS.

- Use latest actual branch and recover committed/pushed/uncommitted work, not a reset to 0412-02. Check exact cited functions before each change. P0 first; dependencies before consumers.
- After EVERY coherent completed production change update CURRENT_SCOPE_143.json and WORK_STATE.md, commit and immediately push to smartfamily-143-b18 before next change. Preserve in AGENTS.md. Keep acceptance infrastructure in separate commits; no executable validation before or after.
- Preserve all original gates, denominators, dependency bytes, existing settings and unrelated behavior. Retain authorized final private B18 packaging exception, not validation or release approval. No B19.

## 8. Final static accounting

```text
MODE=FOCUSED_STATIC_SOURCE_AUDIT
BATCH=RANGED_01
ASSIGNED=15
INSPECTED=15
RESOLVED=15
UNRESOLVED=0
RANGED_MATRIX=360/360
ORIGINAL_MAPPED=301
NATIVE_ABSENCE_PROOF_REQUIRED=58
ORIGINAL_UNMAPPED=1
HISTORICAL_FIRE_POSITIONS=630
HISTORICAL_JOIN_GROUPS=195
NEW_PRODUCTION_UNITS=4
EXISTING_PRODUCTION_EXTENSIONS=5
EXISTING_ACCEPTANCE_EXTENSIONS=2
PRODUCTION_MODIFIED=NO
CANDIDATE_CODE_EXECUTED=NO
EXECUTABLE_VALIDATION=NO
GITHUB_ACCESSED=NO
RELEASE_APPROVED=NO
```
