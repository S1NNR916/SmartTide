# SMART FAMILY B18 - MELEE_04 focused static source audit

Checkpoint: 0412-02 | Branch: smartfamily-143-b18 | MODE=FOCUSED_STATIC_SOURCE_AUDIT

Archive SHA-256: `22a8dfc0f35ae99295d2bf9e3ca8f6f84207a9c8f2153ba16aeb09725739934e` (recomputed). Canonical production digest `ef2ae1a193d43c48b8bbca940a179e027a05eb92ba25c9ccc00487b783785356` retained from final queue, not recomputed. 64 cited/inspected archive members compared byte-for-byte with original ZIP. No candidate code, native scripts, syntax checks, LuaJIT, tests, harness, benchmarks, profiling, determinism, GitHub or production modification.

## 1. Scope and closure

Original CSV order and original JSON source_investigation_omissions cross-reference confirmed; MELEE_01-03 excluded. Exactly 13 assigned, 13 inspected, 13 resolved, zero remaining assigned source-investigation omissions. Twelve have confirmed production-change contracts; one has no new demonstrated production gap and awaits validation. This is source investigation closure, not implemented fixes or acceptance PASS.

| Original unresolved ordinal | Identity | Final source disposition | Matrix mapped / absence |
|---:|---|---|---:|
| 46 | `ogryn_pickaxe_2h_p1_m3` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | 25 / 1 |
| 47 | `powermaul_2h_p1_m1` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | 26 / 0 |
| 48 | `powermaul_2h_p1_m2` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | 26 / 0 |
| 49 | `powermaul_p1_m1` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | 25 / 1 |
| 50 | `powermaul_p1_m2` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | 25 / 1 |
| 51 | `powermaul_p2_m1` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | 26 / 0 |
| 52 | `powermaul_p3_m1` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | 26 / 0 |
| 53 | `powersword_p1_m1` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | 26 / 0 |
| 54 | `powersword_p1_m2` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | 26 / 0 |
| 55 | `saw_p1_m1` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | 26 / 0 |
| 56 | `transonic_knife_p1_m1` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | 25 / 1 |
| 57 | `transonic_sword_p1_m1` | IMPLEMENTED_AWAITING_VALIDATION | 25 / 1 |
| 58 | `transonic_sword_transonic_knife_p1_m1` | CONFIRMED_PRODUCTION_CHANGE_REQUIRED | 26 / 0 |

338 assigned positions = 333 mapped + 5 native absence proof; zero unmapped. The 58 original unresolved melee identities are now all assigned across the four batches (15+15+15+13). This batch does not alter prior batch results or any other omission. All 199 inventory positions, 50 requirements, 71 melee marks, 1,846 melee positions and other original denominators remain intact.

## 2. Shared semantic contracts checked

All 13 local action tables have actual native definitions. The generated inputs and base routes are not independent modes. Deep-clone inputs and hierarchy from Fast/Mid/Slow preserve raw sequence semantics; local replacement of a hierarchy entry changes that entry only. Native table.add_missing fills missing keys and does not replace existing local actions. BaseTemplateSettings.generate_wield_chain_actions constructs native wield/default/ability and quick-grenade timing, while inspect generators are utility. No synthetic alternate action name is required. Native ActionHandler selects highest valid priority for start_input (910-934), first valid entry for chain arrays (846-909), and running_action:allow_chain_actions before actual chaining (976-1002). Timing/conditional state and used-input must remain valid; native admission of current edge already exists and must not be weakened. The graph reader/beam projection is the missing contract where specified, not a wholesale replacement of existing executor.

The live production chain is SmartMeleeWeaponCatalog.legal_root_probe_next22 -> SmartMeleeActionTiming.native_root_edges146/native_admission146 -> SmartMeleeNativeActionGraph.decision_edges -> SmartMeleeCombatPlanner.decision_plan/build_plan -> Engine.choose/project -> SmartMeleePlanLifecycle -> SmartMeleeAttackExecutor and the existing special post/input owner. Physical and SmartDefense ownership stay authoritative. Native start snapshot, live slot bit, actual damage-window exit, sticky retirement and resource payment are separate events. The analysis below preserves the existing correct specialist code and extends shared units by exact ID.

Shared source references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/foundation/utilities/table.lua` - _table_clone:38-54; table.add_missing:263+; table.clone later fallback/override:1663+.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_input_hierarchy.lua` - update_hierarchy_entry:5-26.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/base_template_settings.lua` - generate_unwield_action:110-133; standard native actions:161-320; generate_action_overrides:323-339; generate_wield_chain_actions:341-376; effective generate_inspect_action:401-422; generate_inspect_3p_action:424-459.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/default_melee_action_input_setup.lua` - action_inputs and hierarchy:5-245.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - _finish_action:214-247; native start and snapshot:266-326; _check_chain_actions:762-845; _validate_chain_action / _validate_single_chain_action:846-909; _valid_action_from_action_input:910-934; _check_new_actions:976-1002.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua` - legal_root_probe_next22:146-234; chain_entries:268-285; profile_features:307-335.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua` - combo_edge_time18:254-298; decision_edges:392-521; normal_moveset_entries:586-652; moveset_signature / runtime_moveset_signature:653-712.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua` - native_root_windup146:419-442; native_root_edges146:446-499; native_admission146:500-556; native_condition146:622-628.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - decision_plan:78-220; build_plan:509-756.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - measure_target:188-303; project:304-398; eligible:399-405; choose:772-1399.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - special_behavior:51-125; action_features:128-208; estimate_action_damage:354+.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua` - live native admission:415-461; _smart_melee_apply_input:474+; special and L/H input:1032-1150; push continuation:1317-1328.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua` - update_plan:30-323.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua` - physical request and takeover:381-409; native guard and windup ownership:550-608.

## 3. Individual mark-level adjudication

### 46. `ogryn_pickaxe_2h_p1_m3`

Native: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_pickaxes_2h/ogryn_pickaxe_2h_p1_m3.lua` (1962 lines); class: No explicit class in template.
Original CSV data record 48. Original omission verified: native callbacks, inherited/rewritten input and generated routes.

**Actual semantics:** Slow inherits .45 L/H threshold, 1 s heavy auto-completion, .4 push followup; local start_attack hierarchy replacement preserves nested block/wield cancellation. At neutral, priority 2 slide windup (113-172) is legal only when movement_state_component.method == "sliding"; normal priority 1 left is fallback, not another simultaneous root. Slide light goes action_light_1_slide, heavy action_heavy_1 at .85. Hook action_special (1404-1490) is an unmetered sweep, not an activation: power 500, special_pull/ogryn_hook, damage .5-.533333, duration 1.5, block .53, next start_attack .72 -> action_melee_start_cool; that windup selects action_light_5 or action_heavy_3 at .73. Special repeat 1.1. Equip buff ogryn_pick_axe_weapon_special_debuff (1886) is one native increase_damage_taken stack on qualifying wielded item melee weapon-special hit (WB815-830); actual target and progress remain server-owned. Native hooks use current action identity, not a generic target-change reset.

**Supported production:** Current legal_root_probe_next22 and native_admission146 apply native conditions at live root; direct special route and its native receipt already exist. Existing normal chain graph includes the mark-specific cool branch. No new resource or toggle state is required.

**Required implementation:** Extend MELEE02-DIRECT-COMPARISON to compare the actual hook + legal continuation (including conditional native debuff value), not only the first direct hit, against ordinary L/H on the same frontier. Engine.eligible only permits L/H/push-followup in the beam; the separately ranked direct special cannot compete on equivalent multi-step timing. Extend MELEE01-ORDERED-BRANCH to retain the priority-2 slide predicate and ordered fallback in hypothetical roots; no change to the already live-validated root. Do not treat forecasted debuff or pull as a confirmed event.

**Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `MELEE02-DIRECT-COMPARISON`, `MELEE01-ORDERED-BRANCH`, `MELEE04-ACCEPTANCE`.

**Acceptance:** Normal versus sliding L/H; valid cool continuation and same-target hook-vs-normal comparison, no double credit for one debuff, confirmed qualifying native hook, miss/interrupt, guard and takeover; no powered lane. (25 mapped, 1 absence proof).

Native absence scope: No explicit weapon special class, no powered windup or special_active transition; hook is real direct special, not absent special_activation.

Native and production references (in addition to shared call chain):
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_pickaxes_2h/ogryn_pickaxe_2h_p1_m3.lua` - 46-74,113-225,406-457,1404-1495,1883-1888.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua` - ogryn_pick_axe_weapon_special_debuff:815-830.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua` - preferred_special_edge:6-125; search:158-360.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeChainRouting.lua` - native_route_search146:343-419; chain_tactical_candidate146:1192-1290.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua` - direct_special_penalty:6-35.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua` - special_input:274-515.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; direct_post146:182-276; shock_direct_post137:279-338; special_post_policy:360+.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponExceptions.lua` - native_special_class146:46-74.

#### Native ordered graph and conditional source evidence

The following index preserves local native order and actual callback lines. The semantic conclusions above, not the presence of these literals, determine disposition. Generated base wield/inspect entries use the shared native helper described in section 2.

| Native action / lines | Kind / input / timing | Ordered relevant continuations |
|---|---|---|
| `action_wield` 93-112 | kind="wield"; total_time=0.5 | block: action_block; start_attack: action_melee_start_left @0.2; special_action: action_special |
| `action_melee_start_slide` 113-172 | kind="windup"; start_input="start_attack"; action_priority=2; total_time=3 | light_attack: action_light_1_slide; heavy_attack: action_heavy_1 @0.85; block: action_block |
| `action_melee_start_left` 173-225 | kind="windup"; start_input="start_attack"; action_priority=1; total_time=3 | light_attack: action_light_1; heavy_attack: action_heavy_1 @0.68; block: action_block |
| `action_light_1` 226-315 | kind="sweep"; start_input=nil; damage_window_start=0.4; damage_window_end=0.5333333333333333; total_time=1.4 | block: action_block @0.4; start_attack: action_melee_start_right @0.7; special_action: action_special @0.6 |
| `action_light_1_slide` 316-405 | kind="sweep"; start_input=nil; damage_window_start=0.3; damage_window_end=0.43333333333333335; total_time=1.4 | block: action_block @0.4; start_attack: action_melee_start_right_2 @0.65; special_action: action_special @0.6 |
| `action_melee_start_cool` 406-457 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_light_5; heavy_attack: action_heavy_3 @0.73; block: action_block |
| `action_light_5` 458-547 | kind="sweep"; start_input=nil; damage_window_start=0.5666666666666667; damage_window_end=0.7333333333333333; total_time=1.4 | block: action_block @0.4; start_attack: action_melee_start_right_2 @0.7; special_action: action_special @0.6 |
| `action_heavy_3` 548-627 | kind="sweep"; start_input=nil; damage_window_start=0.1; damage_window_end=0.2; total_time=2 | start_attack: action_melee_start_right_2 @0.3; special_action: action_special @0.9; block: action_block @0.61 |
| `action_heavy_1` 628-707 | kind="sweep"; start_input=nil; damage_window_start=0.2; damage_window_end=0.3333333333333333; total_time=2 | start_attack: action_melee_start_right @0.49; special_action: action_special @0.75; block: action_block @0.61 |
| `action_melee_start_right` 708-760 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_light_2; heavy_attack: action_heavy_2 @0.63; block: action_block |
| `action_light_2` 761-850 | kind="sweep"; start_input=nil; damage_window_start=0.4666666666666667; damage_window_end=0.6; total_time=1.4 | block: action_block @0.4; start_attack: action_melee_start_left_2 @0.85; special_action: action_special @0.64 |
| `action_heavy_2` 851-932 | kind="sweep"; start_input=nil; damage_window_start=0.2; damage_window_end=0.31666666666666665; total_time=2 | start_attack: action_melee_start_left_2 @0.55; special_action: action_special @0.6; block: action_block @0.55 |
| `action_melee_start_left_2` 933-988 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_light_3; heavy_attack: action_heavy_1 @0.6; block: action_block |
| `action_light_3` 989-1074 | kind="sweep"; start_input=nil; damage_window_start=0.36666666666666664; damage_window_end=0.5; total_time=1.4 | block: action_block @0.4; start_attack: action_melee_start_right_2 @0.8; special_action: action_special @0.6 |
| `action_melee_start_right_2` 1075-1127 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_light_4; heavy_attack: action_heavy_2 @0.87; block: action_block |
| `action_light_4` 1128-1213 | kind="sweep"; start_input=nil; damage_window_start=0.38333333333333336; damage_window_end=0.48333333333333334; total_time=1.5 | block: action_block @0.4; start_attack: action_melee_start_left @0.86; special_action: action_special @0.7 |
| `action_block` 1214-1264 | kind="block"; start_input="block"; total_time=math.huge | push: action_push @0.25; special_action: action_special @0.25 |
| `action_right_light_pushfollow` 1265-1347 | kind="sweep"; start_input=nil; damage_window_start=0.23333333333333334; damage_window_end=0.4; total_time=1.42 | start_attack: action_melee_start_cool @0.48; block: action_block @0.52; special_action: action_special @0.43 |
| `action_push` 1348-1403 | kind="push"; start_input=nil; total_time=1 | push_follow_up: action_right_light_pushfollow @0.45; block: action_block @0.45; special_action: action_special @0.45; start_attack: action_melee_start_left_2 @0.47 |
| `action_special` 1404-1490 | kind="sweep"; start_input="special_action"; damage_window_start=0.5; damage_window_end=0.5333333333333333; total_time=1.5 | start_attack: action_melee_start_cool @0.72; block: action_block @0.53; special_action: action_special @1.1 |

`action_melee_start_slide.action_condition_func` lines 169-171:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			return condition_func_params.movement_state_component.method == "sliding"
		end,
```

#### Exact field mappings

| Field | Existing scenario | Proof disposition |
|---|---|---|
| neutral_root | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| native_light | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_light` | EXACT_CURRENT_CASE_REQUIRED |
| native_heavy | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_heavy` | EXACT_CURRENT_CASE_REQUIRED |
| hold_release | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_hold_release` | EXACT_CURRENT_CASE_REQUIRED |
| damage_window | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| chain | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| natural_completion | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_natural_completion` | EXACT_CURRENT_CASE_REQUIRED |
| guard | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_terminal | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_exit | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_guard` | EXACT_CURRENT_CASE_REQUIRED |
| existing_commitment | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_existing_commitment` | EXACT_CURRENT_CASE_REQUIRED |
| special_activation | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_special_activation` | EXACT_CURRENT_CASE_REQUIRED |
| powered_lane | `-` | NATIVE_ABSENCE_PROOF_REQUIRED |
| push | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_push` | EXACT_CURRENT_CASE_REQUIRED |
| push_followup | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_push_followup` | EXACT_CURRENT_CASE_REQUIRED |
| target_change | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_target_change` | EXACT_CURRENT_CASE_REQUIRED |
| side_target | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_side_target` | EXACT_CURRENT_CASE_REQUIRED |
| rear_target | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_rear_target` | EXACT_CURRENT_CASE_REQUIRED |
| reach_rejection | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_reach_rejection` | EXACT_CURRENT_CASE_REQUIRED |
| manual_lmb_priority | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_manual_lmb_priority` | EXACT_CURRENT_CASE_REQUIRED |
| manual_rmb | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_manual_rmb` | EXACT_CURRENT_CASE_REQUIRED |
| manual_takeover | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_manual_takeover` | EXACT_CURRENT_CASE_REQUIRED |
| weapon_switch | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_equipment` | EXACT_CURRENT_CASE_REQUIRED |
| trigger_disable | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_trigger_disable` | EXACT_CURRENT_CASE_REQUIRED |
| cache | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_cache` | EXACT_CURRENT_CASE_REQUIRED |
| budget_stop | `native_matrix_melee_ogryn_pickaxe_2h_p1_m3_budget` | EXACT_CURRENT_CASE_REQUIRED |

### 47. `powermaul_2h_p1_m1`

Native: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls_2h/powermaul_2h_p1_m1.lua` (1850 lines); class: WeaponSpecialExplodeOnImpact.
Original CSV data record 49. Original omission verified: native callbacks, inherited/rewritten input and generated routes.

**Actual semantics:** Slow cloned input, no slide priority gate in this mark. Direct left/right/left2/right2 L/H chains keep native chain times. action_weapon_special: activate_special at .3, total 2.6, block .6, attack .7 -> action_melee_start_left. Class WeaponSpecialExplodeOnImpact uses 4 s duration, reactivation allowed, keep sprint/stun/vault, active_on_abort; no refill counter. process_hit requires live target and live slot active, first num_hit_enemies==1 triggers one explosion; at most one extra on armored/super_armor if actual keyword is present and not previously triggered. Uses action_settings.weapon_special_tweak_data or class tweak: both heavies action_left_heavy (348-350) and action_right_heavy (617-619) override to human_heavy_powermaul_activated_impact; other actions use human_powermaul_activated_impact. Effect templates have different interpolated radii and damage/suppression profiles, not a universal radius. Class clears active after hit at window exit/finish and times out when no hits; miss must not be a successful spend. Sweep damage snapshot and live explosion gate differ.

**Supported production:** Native activation admission, powered profile, one forecasted contact, standard special post owner and L/H execution already exist. Do not impose Crusher finite charge rule on M1.

**Required implementation:** MELEE03-IMPACT-EFFECT must include class-level explosion and action override in activation_marginal and actual projected hit, rather than only Action.explosion_template. MELEE01-SNAPSHOT must distinguish powered-at-start damage from live-slot process_hit and settle consumed activation at actual native event, not predicted contact timestamp alone. Preserve resource-free activation and exact action context; model effect utility conservatively from known targets without fake blast receipts.

**Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `MELEE03-IMPACT-EFFECT`, `MELEE01-SNAPSHOT`, `M01-POWER`, `MELEE04-ACCEPTANCE`.

**Acceptance:** M1 ordinary vs activated light vs each heavy override; living first hit vs misses/abort, armor extra once only with keyword; exact effect and rearm at expiry; no finite charge requirement, guard/manual takeover. (26 mapped, 0 absence proof).

Native and production references (in addition to shared call chain):
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls_2h/powermaul_2h_p1_m1.lua` - 35-47,92-156,255-358,521-628,1147-1198,1239-1249.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_explode_on_impact.lua` - fixed_update:40-44; process_hit:51-87; on_special_activation:93-100; on_sweep_action_finish / on_exit_damage_window:110-124.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_explode_on_impact_cooldown.lua` - init:18-40; fixed_update:46-62; process_hit:69-104; on_special_activation:110-120; on_sweep_action_finish / on_exit_damage_window:130-144.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_weapon_explosion_templates.lua` - human_powermaul_activated_impact:221-265; human_heavy_powermaul_activated_impact:266-310; human_powermaul_activated_impact_m2:311-355.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_activate_special.lua` - fixed_update:39-62.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/weapon_special.lua` - update_active:7-27.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/player_unit_weapon_extension.lua` - set_wielded_weapon_weapon_special_active:1149-1246.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - native special_active_at_start:324-326.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start:258-273; finish:403-430; _exit_damage_window:932-946; snapshot-dependent hit profiles:1318-1344.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - native_manual_special_off18 / persistent_mode_after_action18:6-18; native_contact_activations:20-49; runtime_special_state:249-276.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:517-621; decision_plan:114.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - choose:975-989,1043-1076.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - activation_marginal:190-315.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; special_post_policy:360-560.

#### Native ordered graph and conditional source evidence

The following index preserves local native order and actual callback lines. The semantic conclusions above, not the presence of these literals, determine disposition. Generated base wield/inspect entries use the shared native helper described in section 2.

| Native action / lines | Kind / input / timing | Ordered relevant continuations |
|---|---|---|
| `action_wield` 72-91 | kind="wield"; total_time=0.3 | start_attack: action_melee_start_left; block: action_block; special_action: action_weapon_special |
| `action_melee_start_left` 92-156 | kind="windup"; start_input="start_attack"; total_time=3 | light_attack: action_left_down_light; heavy_attack: action_left_heavy @0.53; block: action_block; special_action: action_weapon_special |
| `action_left_down_light` 157-254 | kind="sweep"; start_input=nil; damage_window_start=0.4166666666666667; damage_window_end=0.5333333333333333; total_time=2 | start_attack: action_melee_start_right @0.68; block: action_block @0.53 until 0.2; special_action: action_weapon_special @0.55 |
| `action_left_heavy` 255-358 | kind="sweep"; start_input=nil; damage_window_start=0.3333333333333333; damage_window_end=0.4666666666666667; total_time=1.75 | start_attack: action_melee_start_right @0.68; block: action_block @0.5 until 0.2; special_action: action_weapon_special @0.68 |
| `action_melee_start_right` 359-422 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_right_down_light @0.12; heavy_attack: action_right_heavy @0.35; block: action_block; special_action: action_weapon_special |
| `action_right_down_light` 423-520 | kind="sweep"; start_input=nil; damage_window_start=0.43333333333333335; damage_window_end=0.5; total_time=2 | start_attack: action_melee_start_left_2 @0.62; block: action_block @0.5 until 0.2; special_action: action_weapon_special @0.5 |
| `action_right_heavy` 521-628 | kind="sweep"; start_input=nil; damage_window_start=0.35; damage_window_end=0.5; total_time=1.75 | start_attack: action_melee_start_left_2 @0.58; block: action_block @0.58 until 0.2; special_action: action_weapon_special @0.58 |
| `action_melee_start_left_2` 629-695 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_left_light @0.16; heavy_attack: action_left_heavy @0.45; block: action_block; special_action: action_weapon_special |
| `action_left_light` 696-792 | kind="sweep"; start_input=nil; damage_window_start=0.3; damage_window_end=0.4; total_time=2 | start_attack: action_melee_start_right_2 @0.53; block: action_block @0.52 until 0.2; special_action: action_weapon_special @0.55 |
| `action_melee_start_right_2` 793-856 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_right_light @0.13; heavy_attack: action_right_heavy @0.6; block: action_block; special_action: action_weapon_special |
| `action_right_light` 857-958 | kind="sweep"; start_input=nil; damage_window_start=0.38; damage_window_end=0.5; total_time=2 | start_attack: action_melee_start_left @0.67; block: action_block @0.52 until 0.2; special_action: action_weapon_special @0.6 |
| `action_block` 959-1009 | kind="block"; start_input="block"; total_time=math.huge | push: action_push @0.15; special_action: action_weapon_special @0.68 |
| `action_left_light_pushfollow` 1010-1093 | kind="sweep"; start_input=nil; damage_window_start=0.2; damage_window_end=0.3; total_time=2 | start_attack: action_melee_start_right @0.3; block: action_block @0.35; special_action: action_weapon_special @0.35 |
| `action_push` 1094-1146 | kind="push"; start_input=nil; total_time=1 | push_follow_up: action_left_light_pushfollow @0.3; start_attack: action_melee_start_left @0.3; special_action: action_weapon_special @0.3; block: action_block @0.35 |
| `action_weapon_special` 1147-1193 | kind="activate_special"; start_input="special_action"; activation_time=0.3; total_time=2.6 | start_attack: action_melee_start_left @0.7; block: action_block @0.6 |

#### Exact field mappings

| Field | Existing scenario | Proof disposition |
|---|---|---|
| neutral_root | `native_matrix_melee_powermaul_2h_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| native_light | `native_matrix_melee_powermaul_2h_p1_m1_light` | EXACT_CURRENT_CASE_REQUIRED |
| native_heavy | `native_matrix_melee_powermaul_2h_p1_m1_heavy` | EXACT_CURRENT_CASE_REQUIRED |
| hold_release | `native_matrix_melee_powermaul_2h_p1_m1_hold_release` | EXACT_CURRENT_CASE_REQUIRED |
| damage_window | `native_matrix_melee_powermaul_2h_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| chain | `native_matrix_melee_powermaul_2h_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| natural_completion | `native_matrix_melee_powermaul_2h_p1_m1_natural_completion` | EXACT_CURRENT_CASE_REQUIRED |
| guard | `native_matrix_melee_powermaul_2h_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_terminal | `native_matrix_melee_powermaul_2h_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_exit | `native_matrix_melee_powermaul_2h_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| existing_commitment | `native_matrix_melee_powermaul_2h_p1_m1_existing_commitment` | EXACT_CURRENT_CASE_REQUIRED |
| special_activation | `native_matrix_melee_powermaul_2h_p1_m1_special_activation` | EXACT_CURRENT_CASE_REQUIRED |
| powered_lane | `native_matrix_melee_powermaul_2h_p1_m1_powered_lane` | EXACT_CURRENT_CASE_REQUIRED |
| push | `native_matrix_melee_powermaul_2h_p1_m1_push` | EXACT_CURRENT_CASE_REQUIRED |
| push_followup | `native_matrix_melee_powermaul_2h_p1_m1_push_followup` | EXACT_CURRENT_CASE_REQUIRED |
| target_change | `native_matrix_melee_powermaul_2h_p1_m1_target_change` | EXACT_CURRENT_CASE_REQUIRED |
| side_target | `native_matrix_melee_powermaul_2h_p1_m1_side_target` | EXACT_CURRENT_CASE_REQUIRED |
| rear_target | `native_matrix_melee_powermaul_2h_p1_m1_rear_target` | EXACT_CURRENT_CASE_REQUIRED |
| reach_rejection | `native_matrix_melee_powermaul_2h_p1_m1_reach_rejection` | EXACT_CURRENT_CASE_REQUIRED |
| manual_lmb_priority | `native_matrix_melee_powermaul_2h_p1_m1_manual_lmb_priority` | EXACT_CURRENT_CASE_REQUIRED |
| manual_rmb | `native_matrix_melee_powermaul_2h_p1_m1_manual_rmb` | EXACT_CURRENT_CASE_REQUIRED |
| manual_takeover | `native_matrix_melee_powermaul_2h_p1_m1_manual_takeover` | EXACT_CURRENT_CASE_REQUIRED |
| weapon_switch | `native_matrix_melee_powermaul_2h_p1_m1_equipment` | EXACT_CURRENT_CASE_REQUIRED |
| trigger_disable | `native_matrix_melee_powermaul_2h_p1_m1_trigger_disable` | EXACT_CURRENT_CASE_REQUIRED |
| cache | `native_matrix_melee_powermaul_2h_p1_m1_cache` | EXACT_CURRENT_CASE_REQUIRED |
| budget_stop | `native_matrix_melee_powermaul_2h_p1_m1_budget` | EXACT_CURRENT_CASE_REQUIRED |

### 48. `powermaul_2h_p1_m2`

Native: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls_2h/powermaul_2h_p1_m2.lua` (1988 lines); class: WeaponSpecialExplodeOnImpactCooldown.
Original CSV data record 50. Original omission verified: native callbacks, inherited/rewritten input and generated routes.

**Actual semantics:** Slow clone plus rewritten start_attack hierarchy. action_melee_start_slide priority 2 is conditional on sliding (247-249); ordinary action_melee_start_1 priority 1. Four ordinary windups and action_melee_start_3_alt retain different L/H successor sets. Special activation .3, total 2.6, .7 to action_melee_start_3, .6 block. Native activation condition at 1430-1443 checks actual slot charge against tweak cost; native callback itself does not test inactive, while production deliberately requires inactive. WeaponSpecialExplodeOnImpactCooldown: max1, costs1 on activation; 4 s active, cooldown8, next recovery t+12 at activation, then recovery update (even unwielded where native template opts in). Exact explosion class process_hit gates and first/extra armor events as M1, but base human_powermaul_activated_impact_m2, no M1 heavy override. A miss does not refund charge; expiry and recovery are separate. Native charge settles on activation, effect after real hit; later replenishment uses native fixed_update, not planner timer.

**Supported production:** Existing is_crusher135 and crusher_special_ready135 (24-27,55-70) require false physical RMB, inactive slot, actual charge and exact native context; build_plan614-621 and special_post_policy518-525 require real same-action activation and charge decrement. Stronger existing owner retained; no competing timer, no reactivation while current automation owns effect.

**Required implementation:** Extend MELEE03-IMPACT-EFFECT for M2 native effect profile; MELEE01-SNAPSHOT for live/snapshot distinction; M01-COOLDOWN extension to value actual finite recharge horizon, not credit unobserved payment or early refund. Ordered projection must retain slide priority and distinct activation successor action_melee_start_3. Do not weaken existing exact Crusher ACK.

**Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `MELEE03-IMPACT-EFFECT`, `MELEE01-SNAPSHOT`, `M01-COOLDOWN`, `MELEE01-ORDERED-BRANCH`, `M01-POWER`, `MELEE04-ACCEPTANCE`.

**Acceptance:** M2 sliding and non-sliding exact roots, activation -> third windup, 1->0 charge with exact native start/context, miss and expiry without refund, refill after 12 s native readback including re-wield, armor extra and actual M2 blast, rejection with no charge. (26 mapped, 0 absence proof).

Native and production references (in addition to shared call chain):
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls_2h/powermaul_2h_p1_m2.lua` - 35-62,117-250,447-510,710-839,1037-1100,1384-1449,1490-1504.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_explode_on_impact.lua` - fixed_update:40-44; process_hit:51-87; on_special_activation:93-100; on_sweep_action_finish / on_exit_damage_window:110-124.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_explode_on_impact_cooldown.lua` - init:18-40; fixed_update:46-62; process_hit:69-104; on_special_activation:110-120; on_sweep_action_finish / on_exit_damage_window:130-144.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_weapon_explosion_templates.lua` - human_powermaul_activated_impact:221-265; human_heavy_powermaul_activated_impact:266-310; human_powermaul_activated_impact_m2:311-355.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_activate_special.lua` - fixed_update:39-62.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/weapon_special.lua` - update_active:7-27.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/player_unit_weapon_extension.lua` - set_wielded_weapon_weapon_special_active:1149-1246.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - native special_active_at_start:324-326.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start:258-273; finish:403-430; _exit_damage_window:932-946; snapshot-dependent hit profiles:1318-1344.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - native_manual_special_off18 / persistent_mode_after_action18:6-18; native_contact_activations:20-49; runtime_special_state:249-276.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:517-621; decision_plan:114.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - choose:975-989,1043-1076.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - activation_marginal:190-315.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; special_post_policy:360-560.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - is_crusher135:24-27; crusher_special_ready135:55-70; same-start/context ACK:518-525.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua` - crusher admission:274-291.

#### Native ordered graph and conditional source evidence

The following index preserves local native order and actual callback lines. The semantic conclusions above, not the presence of these literals, determine disposition. Generated base wield/inspect entries use the shared native helper described in section 2.

| Native action / lines | Kind / input / timing | Ordered relevant continuations |
|---|---|---|
| `action_wield` 97-116 | kind="wield"; total_time=0.3 | start_attack: action_melee_start_1; block: action_block; special_action: action_weapon_special |
| `action_melee_start_1` 117-181 | kind="windup"; start_input="start_attack"; action_priority=1; total_time=3 | light_attack: action_light_1; heavy_attack: action_heavy_1 @0.53; block: action_block; special_action: action_weapon_special |
| `action_melee_start_slide` 182-250 | kind="windup"; start_input="start_attack"; action_priority=2; total_time=3 | light_attack: action_pushfollow; heavy_attack: action_heavy_1 @0.53; block: action_block; special_action: action_weapon_special |
| `action_light_1` 251-345 | kind="sweep"; start_input=nil; damage_window_start=0.4; damage_window_end=0.4666666666666667; total_time=2 | start_attack: action_melee_start_2 @0.68; block: action_block; special_action: action_weapon_special @0.55 |
| `action_heavy_1` 346-446 | kind="sweep"; start_input=nil; damage_window_start=0.36666666666666664; damage_window_end=0.475; total_time=2 | start_attack: action_melee_start_2 @0.68; block: action_block @0.5 until 0.2; special_action: action_weapon_special @0.68 |
| `action_melee_start_2` 447-510 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_light_2 @0.12; heavy_attack: action_heavy_2 @0.35; block: action_block; special_action: action_weapon_special |
| `action_light_2` 511-605 | kind="sweep"; start_input=nil; damage_window_start=0.43333333333333335; damage_window_end=0.5; total_time=2 | start_attack: action_melee_start_3_alt @0.62; block: action_block; special_action: action_weapon_special @0.5 |
| `action_heavy_2` 606-709 | kind="sweep"; start_input=nil; damage_window_start=0.37; damage_window_end=0.46; total_time=2 | start_attack: action_melee_start_3 @0.58; block: action_block @0.58 until 0.2; special_action: action_weapon_special @0.58 |
| `action_melee_start_3` 710-776 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_light_3 @0.16; heavy_attack: action_heavy_3 @0.45; block: action_block; special_action: action_weapon_special |
| `action_melee_start_3_alt` 777-839 | kind="windup"; total_time=3 | light_attack: action_light_3; heavy_attack: action_heavy_1 @0.53; block: action_block; special_action: action_weapon_special |
| `action_light_3` 840-935 | kind="sweep"; start_input=nil; damage_window_start=0.35; damage_window_end=0.425; total_time=2 | start_attack: action_melee_start_4 @0.53; block: action_block; special_action: action_weapon_special @0.55 |
| `action_heavy_3` 936-1036 | kind="sweep"; start_input=nil; damage_window_start=0.36666666666666664; damage_window_end=0.45; total_time=2 | start_attack: action_melee_start_2 @0.68; block: action_block @0.5 until 0.2; special_action: action_weapon_special @0.68 |
| `action_melee_start_4` 1037-1100 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_light_4 @0.13; heavy_attack: action_heavy_2 @0.6; block: action_block; special_action: action_weapon_special |
| `action_light_4` 1101-1196 | kind="sweep"; start_input=nil; damage_window_start=0.38; damage_window_end=0.5; total_time=2 | start_attack: action_melee_start_1 @0.67; block: action_block; special_action: action_weapon_special @0.6 |
| `action_block` 1197-1247 | kind="block"; start_input="block"; total_time=math.huge | push: action_push @0.15; special_action: action_weapon_special @0.68 |
| `action_push` 1248-1300 | kind="push"; start_input=nil; total_time=1 | push_follow_up: action_pushfollow @0.3; start_attack: action_melee_start_1 @0.3; special_action: action_weapon_special @0.3; block: action_block @0.35 |
| `action_pushfollow` 1301-1383 | kind="sweep"; start_input=nil; damage_window_start=0.233; damage_window_end=0.3; total_time=2 | start_attack: action_melee_start_4 @0.3; block: action_block @0.35; special_action: action_weapon_special @0.35 |
| `action_weapon_special` 1384-1444 | kind="activate_special"; start_input="special_action"; activation_time=0.3; total_time=2.6 | start_attack: action_melee_start_3 @0.7; block: action_block @0.6 |

`action_melee_start_slide.action_condition_func` lines 247-249:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			return condition_func_params.movement_state_component.method == "sliding"
		end,
```

`action_weapon_special.action_condition_func` lines 1430-1443:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			local inventory_slot_component = condition_func_params.inventory_slot_component

			if not inventory_slot_component then
				return false
			end

			local weapon_special_tweak_data = weapon_template.weapon_special_tweak_data
			local num_charges_to_consume_on_activation = weapon_special_tweak_data.num_charges_to_consume_on_activation
			local num_special_charges = inventory_slot_component.num_special_charges
			local enough_charges = num_charges_to_consume_on_activation <= num_special_charges

			return enough_charges
		end,
```

#### Exact field mappings

| Field | Existing scenario | Proof disposition |
|---|---|---|
| neutral_root | `native_matrix_melee_powermaul_2h_p1_m2_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| native_light | `native_matrix_melee_powermaul_2h_p1_m2_light` | EXACT_CURRENT_CASE_REQUIRED |
| native_heavy | `native_matrix_melee_powermaul_2h_p1_m2_heavy` | EXACT_CURRENT_CASE_REQUIRED |
| hold_release | `native_matrix_melee_powermaul_2h_p1_m2_hold_release` | EXACT_CURRENT_CASE_REQUIRED |
| damage_window | `native_matrix_melee_powermaul_2h_p1_m2_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| chain | `native_matrix_melee_powermaul_2h_p1_m2_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| natural_completion | `native_matrix_melee_powermaul_2h_p1_m2_natural_completion` | EXACT_CURRENT_CASE_REQUIRED |
| guard | `native_matrix_melee_powermaul_2h_p1_m2_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_terminal | `native_matrix_melee_powermaul_2h_p1_m2_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_exit | `native_matrix_melee_powermaul_2h_p1_m2_guard` | EXACT_CURRENT_CASE_REQUIRED |
| existing_commitment | `native_matrix_melee_powermaul_2h_p1_m2_existing_commitment` | EXACT_CURRENT_CASE_REQUIRED |
| special_activation | `native_matrix_melee_powermaul_2h_p1_m2_special_activation` | EXACT_CURRENT_CASE_REQUIRED |
| powered_lane | `native_matrix_melee_powermaul_2h_p1_m2_powered_lane` | EXACT_CURRENT_CASE_REQUIRED |
| push | `native_matrix_melee_powermaul_2h_p1_m2_push` | EXACT_CURRENT_CASE_REQUIRED |
| push_followup | `native_matrix_melee_powermaul_2h_p1_m2_push_followup` | EXACT_CURRENT_CASE_REQUIRED |
| target_change | `native_matrix_melee_powermaul_2h_p1_m2_target_change` | EXACT_CURRENT_CASE_REQUIRED |
| side_target | `native_matrix_melee_powermaul_2h_p1_m2_side_target` | EXACT_CURRENT_CASE_REQUIRED |
| rear_target | `native_matrix_melee_powermaul_2h_p1_m2_rear_target` | EXACT_CURRENT_CASE_REQUIRED |
| reach_rejection | `native_matrix_melee_powermaul_2h_p1_m2_reach_rejection` | EXACT_CURRENT_CASE_REQUIRED |
| manual_lmb_priority | `native_matrix_melee_powermaul_2h_p1_m2_manual_lmb_priority` | EXACT_CURRENT_CASE_REQUIRED |
| manual_rmb | `native_matrix_melee_powermaul_2h_p1_m2_manual_rmb` | EXACT_CURRENT_CASE_REQUIRED |
| manual_takeover | `native_matrix_melee_powermaul_2h_p1_m2_manual_takeover` | EXACT_CURRENT_CASE_REQUIRED |
| weapon_switch | `native_matrix_melee_powermaul_2h_p1_m2_equipment` | EXACT_CURRENT_CASE_REQUIRED |
| trigger_disable | `native_matrix_melee_powermaul_2h_p1_m2_trigger_disable` | EXACT_CURRENT_CASE_REQUIRED |
| cache | `native_matrix_melee_powermaul_2h_p1_m2_cache` | EXACT_CURRENT_CASE_REQUIRED |
| budget_stop | `native_matrix_melee_powermaul_2h_p1_m2_budget` | EXACT_CURRENT_CASE_REQUIRED |

### 49. `powermaul_p1_m1`

Native: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p1_m1.lua` (1595 lines); class: No explicit class in template.
Original CSV data record 51. Original omission verified: native callbacks, inherited/rewritten input and generated routes.

**Actual semantics:** M1: Mid clone (.35 L/H) with start_attack buffer .4. Native root callback 177-191 checks last_sweep_action_t+.55 <= t, windup and first light finish callbacks 192-202/289-299 save the actual action start timestamp. The mark-specific normal L/H branches remain distinct (full ordered index below). action_special_action 1081-1168 is an unmetered direct sweep, initial profile axe_uppercut, power 30 (stat_power_level 500 is UI/stat only), damage .333333-.666667, total 2.5. Both marks use hit_stickyness_settings_light49-88: always_sticky, shield excluded, duration1, min .2, disallow chain actions, 5 damage instances powermaul_weapon_special, shock_stuck, power_maul_sticky_tick applied by native server callbacks. Actual hit gates and early target death/interruption control number of ticks; never assume all five. Native chain lock may outlast damage-window exit; start_attack -> action_melee_start_left_2 at 1 is subordinate to ActionSweep.allow_chain_actions. No class/finite charge to consume.

**Supported production:** The existing shock direct owner already checks exact native action/context and rearm. direct_primer_special_marginal knows five ticks semantically and values control/priority; legal release and normal chain are not absent. Keep these special-specific heuristic and native handoff paths; do not turn the special into activate_special or add powered counter.

**Required implementation:** The existing estimate scores initial sweep and static primer benefit without time-resolved actual sticky damage, per-instance buff and chain-blocked interval; ordinary-versus-special comparison remains separate from equivalent multi-step beam. Extend MELEE01-STICKY-ADMISSION and MELEE01-CONTACT-FORECAST and MELEE02-DIRECT-COMPARISON using the existing shock owner; project native .55 callback on actual future return-left (MELEE01-ORDERED-BRANCH), not as a global cooldown or rejection of legal right continuations. Preserve manual defense priority.

**Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `MELEE01-STICKY-ADMISSION`, `MELEE01-CONTACT-FORECAST`, `MELEE01-ORDERED-BRANCH`, `MELEE02-DIRECT-COMPARISON`, `MELEE04-ACCEPTANCE`.

**Acceptance:** M1 exact root/continuation, sticky success and no-hit, shield abort, early target death, interruption, distinct five instances and per-tick native effect, chain lock through native retirement, rearm and real direct ACK; native unpowered absence. (25 mapped, 1 absence proof).

Native absence scope: No explicit class, no persistent active or powered windup; real direct sticky special remains present.

Native and production references (in addition to shared call chain):
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p1_m1.lua` - 33-36,49-88,118-203,289-299,1081-1168,1173.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start:258-273; finish:403-430; allow_chain_actions:464-476; _start_hit_stickyness:584-640; _can_start_stickyness:666-714; _update_hit_stickyness:720-877; _exit_damage_window:932-946; _process_hit:1121-1127,1330-1397.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/sweep_stickyness.lua` - num_damage_instances_this_frame:41-77.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua` - power_maul_sticky_tick:793-814; power_maul_shock_hit:619-648.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua` - preferred_special_edge:6-125; search:158-360.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeChainRouting.lua` - native_route_search146:343-419; chain_tactical_candidate146:1192-1290.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua` - direct_special_penalty:6-35.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua` - special_input:274-515.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; direct_post146:182-276; shock_direct_post137:279-338; special_post_policy:360+.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponExceptions.lua` - native_special_class146:46-74.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialResourcePolicy.lua` - direct_primer_special_marginal:52-116.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - is_shock_maul_direct_special:451-458.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua` - preferred_special_edge:70-94.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - shock_direct_post137:279-338.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua` - shock pending/rearm:505-508.

#### Native ordered graph and conditional source evidence

The following index preserves local native order and actual callback lines. The semantic conclusions above, not the presence of these literals, determine disposition. Generated base wield/inspect entries use the shared native helper described in section 2.

| Native action / lines | Kind / input / timing | Ordered relevant continuations |
|---|---|---|
| `action_wield` 91-117 | kind="wield"; total_time=0.43 | start_attack: action_melee_start_left; special_action: action_special_action; block: action_block |
| `action_melee_start_left` 118-203 | kind="windup"; start_input="start_attack"; total_time=3 | light_attack: action_left_light; heavy_attack: action_left_heavy @0.43; special_action: action_special_action; block: action_block |
| `action_left_light` 204-300 | kind="sweep"; start_input=nil; damage_window_start=0.26666666666666666; damage_window_end=0.43333333333333335; total_time=1.4 | start_attack: action_melee_start_right @0.57; block: action_block; special_action: action_special_action @0.57 |
| `action_left_heavy` 301-375 | kind="sweep"; start_input=nil; damage_window_start=0.185; damage_window_end=0.3; total_time=1 | start_attack: action_melee_start_right @0.4; block: action_block @0.45; special_action: action_special_action @0.42 |
| `action_melee_start_right` 376-437 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_right_light; heavy_attack: action_right_heavy @0.51; special_action: action_special_action; block: action_block |
| `action_right_light` 438-527 | kind="sweep"; start_input=nil; damage_window_start=0.32; damage_window_end=0.48; total_time=2 | start_attack: action_melee_start_left_2 @0.56; special_action: action_special_action @0.6; block: action_block @0.1 |
| `action_right_heavy` 528-604 | kind="sweep"; start_input=nil; damage_window_start=0.15; damage_window_end=0.27; total_time=1 | start_attack: action_melee_start_left @0.6; block: action_block @0.45; special_action: action_special_action @0.6 |
| `action_melee_start_left_2` 605-667 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_left_light_2; heavy_attack: action_left_heavy @0.43; block: action_block; special_action: action_special_action |
| `action_left_light_2` 668-756 | kind="sweep"; start_input=nil; damage_window_start=0.28; damage_window_end=0.45; total_time=1.5 | start_attack: action_melee_start_right_2 @0.58; block: action_block; special_action: action_special_action @0.59 |
| `action_melee_start_right_2` 757-817 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_light_4; heavy_attack: action_left_heavy @0.4; block: action_block |
| `action_light_4` 818-899 | kind="sweep"; start_input=nil; damage_window_start=0.28; damage_window_end=0.35; total_time=1.8 | block: action_block @0.4; start_attack: action_melee_start_left @0.69; special_action: action_special_action @0.71 |
| `action_block` 900-949 | kind="block"; start_input="block"; total_time=math.huge | special_action: action_special_action @0.3; push: action_push |
| `action_right_light_pushfollow` 950-1031 | kind="sweep"; start_input=nil; damage_window_start=0.2; damage_window_end=0.3; total_time=1.5 | start_attack: action_melee_start_right @0.34; block: action_block @0.5; special_action: action_special_action @0.33 |
| `action_push` 1032-1080 | kind="push"; start_input=nil; total_time=1 | push_follow_up: action_right_light_pushfollow @0.25; block: action_block @0.4; start_attack: action_melee_start_left @0.4 |
| `action_special_action` 1081-1168 | kind="sweep"; start_input="special_action"; damage_window_start=0.3333333333333333; damage_window_end=0.6666666666666666; total_time=2.5 | start_attack: action_melee_start_left_2 @1; block: action_block @0.8; special_action: action_special_action @0.8 |

`action_melee_start_left.action_condition_func` lines 177-191:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			if not condition_func_params then
				return true
			end

			local weapon_extension = condition_func_params.weapon_extension
			local last_sweep_action_t = weapon_extension.last_sweep_action_t
			local next_allowed_sweep_action_t = last_sweep_action_t + 0.55

			if next_allowed_sweep_action_t <= t then
				return true
			end

			return false
		end,
```

`action_melee_start_left.action_finish_func` lines 192-202:
```lua
action_finish_func = function (reason, data, condition_func_params, t)
			if not condition_func_params then
				return
			end

			local weapon_extension = condition_func_params.weapon_extension
			local weapon_action_component = condition_func_params.weapon_action_component
			local start_t = weapon_action_component.start_t

			weapon_extension.last_sweep_action_t = start_t
		end,
```

`action_left_light.action_finish_func` lines 289-299:
```lua
action_finish_func = function (reason, data, condition_func_params, t)
			if not condition_func_params then
				return
			end

			local weapon_extension = condition_func_params.weapon_extension
			local weapon_action_component = condition_func_params.weapon_action_component
			local start_t = weapon_action_component.start_t

			weapon_extension.last_sweep_action_t = start_t
		end,
```

#### Exact field mappings

| Field | Existing scenario | Proof disposition |
|---|---|---|
| neutral_root | `native_matrix_melee_powermaul_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| native_light | `native_matrix_melee_powermaul_p1_m1_light` | EXACT_CURRENT_CASE_REQUIRED |
| native_heavy | `native_matrix_melee_powermaul_p1_m1_heavy` | EXACT_CURRENT_CASE_REQUIRED |
| hold_release | `native_matrix_melee_powermaul_p1_m1_hold_release` | EXACT_CURRENT_CASE_REQUIRED |
| damage_window | `native_matrix_melee_powermaul_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| chain | `native_matrix_melee_powermaul_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| natural_completion | `native_matrix_melee_powermaul_p1_m1_natural_completion` | EXACT_CURRENT_CASE_REQUIRED |
| guard | `native_matrix_melee_powermaul_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_terminal | `native_matrix_melee_powermaul_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_exit | `native_matrix_melee_powermaul_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| existing_commitment | `native_matrix_melee_powermaul_p1_m1_existing_commitment` | EXACT_CURRENT_CASE_REQUIRED |
| special_activation | `native_matrix_melee_powermaul_p1_m1_special_activation` | EXACT_CURRENT_CASE_REQUIRED |
| powered_lane | `-` | NATIVE_ABSENCE_PROOF_REQUIRED |
| push | `native_matrix_melee_powermaul_p1_m1_push` | EXACT_CURRENT_CASE_REQUIRED |
| push_followup | `native_matrix_melee_powermaul_p1_m1_push_followup` | EXACT_CURRENT_CASE_REQUIRED |
| target_change | `native_matrix_melee_powermaul_p1_m1_target_change` | EXACT_CURRENT_CASE_REQUIRED |
| side_target | `native_matrix_melee_powermaul_p1_m1_side_target` | EXACT_CURRENT_CASE_REQUIRED |
| rear_target | `native_matrix_melee_powermaul_p1_m1_rear_target` | EXACT_CURRENT_CASE_REQUIRED |
| reach_rejection | `native_matrix_melee_powermaul_p1_m1_reach_rejection` | EXACT_CURRENT_CASE_REQUIRED |
| manual_lmb_priority | `native_matrix_melee_powermaul_p1_m1_manual_lmb_priority` | EXACT_CURRENT_CASE_REQUIRED |
| manual_rmb | `native_matrix_melee_powermaul_p1_m1_manual_rmb` | EXACT_CURRENT_CASE_REQUIRED |
| manual_takeover | `native_matrix_melee_powermaul_p1_m1_manual_takeover` | EXACT_CURRENT_CASE_REQUIRED |
| weapon_switch | `native_matrix_melee_powermaul_p1_m1_equipment` | EXACT_CURRENT_CASE_REQUIRED |
| trigger_disable | `native_matrix_melee_powermaul_p1_m1_trigger_disable` | EXACT_CURRENT_CASE_REQUIRED |
| cache | `native_matrix_melee_powermaul_p1_m1_cache` | EXACT_CURRENT_CASE_REQUIRED |
| budget_stop | `native_matrix_melee_powermaul_p1_m1_budget` | EXACT_CURRENT_CASE_REQUIRED |

### 50. `powermaul_p1_m2`

Native: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p1_m2.lua` (1683 lines); class: No explicit class in template.
Original CSV data record 52. Original omission verified: native callbacks, inherited/rewritten input and generated routes.

**Actual semantics:** M2: Mid clone (.35 L/H) with start_attack buffer .4. Native root callback 177-191 checks last_sweep_action_t+.55 <= t, windup and first light finish callbacks 192-202/289-299 save the actual action start timestamp. The mark-specific normal L/H branches remain distinct (full ordered index below). action_special_action 1153-1240 is an unmetered direct sweep, initial profile axe_uppercut, power 30 (stat_power_level 500 is UI/stat only), damage .333333-.666667, total 2.5. Both marks use hit_stickyness_settings_light49-88: always_sticky, shield excluded, duration1, min .2, disallow chain actions, 5 damage instances powermaul_weapon_special, shock_stuck, power_maul_sticky_tick applied by native server callbacks. Actual hit gates and early target death/interruption control number of ticks; never assume all five. Native chain lock may outlast damage-window exit; start_attack -> action_melee_start_right at 1.1 is subordinate to ActionSweep.allow_chain_actions. No class/finite charge to consume.

**Supported production:** The existing shock direct owner already checks exact native action/context and rearm. direct_primer_special_marginal knows five ticks semantically and values control/priority; legal release and normal chain are not absent. Keep these special-specific heuristic and native handoff paths; do not turn the special into activate_special or add powered counter.

**Required implementation:** The existing estimate scores initial sweep and static primer benefit without time-resolved actual sticky damage, per-instance buff and chain-blocked interval; ordinary-versus-special comparison remains separate from equivalent multi-step beam. Extend MELEE01-STICKY-ADMISSION and MELEE01-CONTACT-FORECAST and MELEE02-DIRECT-COMPARISON using the existing shock owner; project native .55 callback on actual future return-left (MELEE01-ORDERED-BRANCH), not as a global cooldown or rejection of legal right continuations. Preserve manual defense priority.

**Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `MELEE01-STICKY-ADMISSION`, `MELEE01-CONTACT-FORECAST`, `MELEE01-ORDERED-BRANCH`, `MELEE02-DIRECT-COMPARISON`, `MELEE04-ACCEPTANCE`.

**Acceptance:** M2 exact root/continuation, sticky success and no-hit, shield abort, early target death, interruption, distinct five instances and per-tick native effect, chain lock through native retirement, rearm and real direct ACK; native unpowered absence. (25 mapped, 1 absence proof).

Native absence scope: No explicit class, no persistent active or powered windup; real direct sticky special remains present.

Native and production references (in addition to shared call chain):
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p1_m2.lua` - 33-36,49-88,118-203,289-299,1153-1240,1245.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start:258-273; finish:403-430; allow_chain_actions:464-476; _start_hit_stickyness:584-640; _can_start_stickyness:666-714; _update_hit_stickyness:720-877; _exit_damage_window:932-946; _process_hit:1121-1127,1330-1397.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/sweep_stickyness.lua` - num_damage_instances_this_frame:41-77.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua` - power_maul_sticky_tick:793-814; power_maul_shock_hit:619-648.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua` - preferred_special_edge:6-125; search:158-360.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeChainRouting.lua` - native_route_search146:343-419; chain_tactical_candidate146:1192-1290.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua` - direct_special_penalty:6-35.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua` - special_input:274-515.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; direct_post146:182-276; shock_direct_post137:279-338; special_post_policy:360+.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponExceptions.lua` - native_special_class146:46-74.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialResourcePolicy.lua` - direct_primer_special_marginal:52-116.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - is_shock_maul_direct_special:451-458.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua` - preferred_special_edge:70-94.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - shock_direct_post137:279-338.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua` - shock pending/rearm:505-508.

#### Native ordered graph and conditional source evidence

The following index preserves local native order and actual callback lines. The semantic conclusions above, not the presence of these literals, determine disposition. Generated base wield/inspect entries use the shared native helper described in section 2.

| Native action / lines | Kind / input / timing | Ordered relevant continuations |
|---|---|---|
| `action_wield` 91-117 | kind="wield"; total_time=0.43 | start_attack: action_melee_start_left; special_action: action_special_action; block: action_block |
| `action_melee_start_left` 118-203 | kind="windup"; start_input="start_attack"; total_time=3 | light_attack: action_left_light; heavy_attack: action_left_heavy @0.44; special_action: action_special_action; block: action_block |
| `action_left_light` 204-300 | kind="sweep"; start_input=nil; damage_window_start=0.3; damage_window_end=0.4; total_time=1.4 | start_attack: action_melee_start_right @0.56; block: action_block; special_action: action_special_action @0.58 |
| `action_left_heavy` 301-376 | kind="sweep"; start_input=nil; damage_window_start=0.1; damage_window_end=0.3; total_time=1 | start_attack: action_melee_start_right_2 @0.54; block: action_block @0.45; special_action: action_special_action @0.57 |
| `action_melee_start_right` 377-438 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_right_light; heavy_attack: action_heavy_2 @0.51; special_action: action_special_action; block: action_block |
| `action_right_light` 439-525 | kind="sweep"; start_input=nil; damage_window_start=0.3333333333333333; damage_window_end=0.43333333333333335; total_time=2 | start_attack: action_melee_start_left_2 @0.65; special_action: action_special_action @0.67; block: action_block @0.1 |
| `action_heavy_2` 526-601 | kind="sweep"; start_input=nil; damage_window_start=0.16666666666666666; damage_window_end=0.3; total_time=1 | start_attack: action_melee_start_left_2 @0.63; block: action_block @0.45; special_action: action_special_action @0.66 |
| `action_melee_start_left_2` 602-662 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_left_light_2; heavy_attack: action_heavy_3 @0.44; block: action_block; special_action: action_special_action |
| `action_left_light_2` 663-751 | kind="sweep"; start_input=nil; damage_window_start=0.275; damage_window_end=0.325; total_time=1.5 | start_attack: action_melee_start_right_2 @0.38; block: action_block; special_action: action_special_action @0.4 |
| `action_heavy_3` 752-827 | kind="sweep"; start_input=nil; damage_window_start=0.2; damage_window_end=0.3; total_time=1 | start_attack: action_melee_start_right @0.66; block: action_block @0.45; special_action: action_special_action @0.69 |
| `action_melee_start_right_2` 828-888 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_light_4; heavy_attack: action_heavy_2 @0.4; block: action_block |
| `action_light_4` 889-972 | kind="sweep"; start_input=nil; damage_window_start=0.3; damage_window_end=0.43333333333333335; total_time=1.8 | block: action_block @0.4; start_attack: action_melee_start_left @0.66; special_action: action_special_action @0.68 |
| `action_block` 973-1022 | kind="block"; start_input="block"; total_time=math.huge | special_action: action_special_action @0.3; push: action_push |
| `action_right_light_pushfollow` 1023-1103 | kind="sweep"; start_input=nil; damage_window_start=0.2; damage_window_end=0.3333333333333333; total_time=1.5 | start_attack: action_melee_start_right_2 @0.38; block: action_block @0.5; special_action: action_special_action @0.33 |
| `action_push` 1104-1152 | kind="push"; start_input=nil; total_time=1 | push_follow_up: action_right_light_pushfollow @0.25; block: action_block @0.4; start_attack: action_melee_start_right @0.4 |
| `action_special_action` 1153-1240 | kind="sweep"; start_input="special_action"; damage_window_start=0.3333333333333333; damage_window_end=0.6666666666666666; total_time=2.5 | start_attack: action_melee_start_right @1.1; block: action_block @0.8; special_action: action_special_action @0.8 |

`action_melee_start_left.action_condition_func` lines 177-191:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			if not condition_func_params then
				return true
			end

			local weapon_extension = condition_func_params.weapon_extension
			local last_sweep_action_t = weapon_extension.last_sweep_action_t
			local next_allowed_sweep_action_t = last_sweep_action_t + 0.55

			if next_allowed_sweep_action_t <= t then
				return true
			end

			return false
		end,
```

`action_melee_start_left.action_finish_func` lines 192-202:
```lua
action_finish_func = function (reason, data, condition_func_params, t)
			if not condition_func_params then
				return
			end

			local weapon_extension = condition_func_params.weapon_extension
			local weapon_action_component = condition_func_params.weapon_action_component
			local start_t = weapon_action_component.start_t

			weapon_extension.last_sweep_action_t = start_t
		end,
```

`action_left_light.action_finish_func` lines 289-299:
```lua
action_finish_func = function (reason, data, condition_func_params, t)
			if not condition_func_params then
				return
			end

			local weapon_extension = condition_func_params.weapon_extension
			local weapon_action_component = condition_func_params.weapon_action_component
			local start_t = weapon_action_component.start_t

			weapon_extension.last_sweep_action_t = start_t
		end,
```

#### Exact field mappings

| Field | Existing scenario | Proof disposition |
|---|---|---|
| neutral_root | `native_matrix_melee_powermaul_p1_m2_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| native_light | `native_matrix_melee_powermaul_p1_m2_light` | EXACT_CURRENT_CASE_REQUIRED |
| native_heavy | `native_matrix_melee_powermaul_p1_m2_heavy` | EXACT_CURRENT_CASE_REQUIRED |
| hold_release | `native_matrix_melee_powermaul_p1_m2_hold_release` | EXACT_CURRENT_CASE_REQUIRED |
| damage_window | `native_matrix_melee_powermaul_p1_m2_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| chain | `native_matrix_melee_powermaul_p1_m2_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| natural_completion | `native_matrix_melee_powermaul_p1_m2_natural_completion` | EXACT_CURRENT_CASE_REQUIRED |
| guard | `native_matrix_melee_powermaul_p1_m2_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_terminal | `native_matrix_melee_powermaul_p1_m2_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_exit | `native_matrix_melee_powermaul_p1_m2_guard` | EXACT_CURRENT_CASE_REQUIRED |
| existing_commitment | `native_matrix_melee_powermaul_p1_m2_existing_commitment` | EXACT_CURRENT_CASE_REQUIRED |
| special_activation | `native_matrix_melee_powermaul_p1_m2_special_activation` | EXACT_CURRENT_CASE_REQUIRED |
| powered_lane | `-` | NATIVE_ABSENCE_PROOF_REQUIRED |
| push | `native_matrix_melee_powermaul_p1_m2_push` | EXACT_CURRENT_CASE_REQUIRED |
| push_followup | `native_matrix_melee_powermaul_p1_m2_push_followup` | EXACT_CURRENT_CASE_REQUIRED |
| target_change | `native_matrix_melee_powermaul_p1_m2_target_change` | EXACT_CURRENT_CASE_REQUIRED |
| side_target | `native_matrix_melee_powermaul_p1_m2_side_target` | EXACT_CURRENT_CASE_REQUIRED |
| rear_target | `native_matrix_melee_powermaul_p1_m2_rear_target` | EXACT_CURRENT_CASE_REQUIRED |
| reach_rejection | `native_matrix_melee_powermaul_p1_m2_reach_rejection` | EXACT_CURRENT_CASE_REQUIRED |
| manual_lmb_priority | `native_matrix_melee_powermaul_p1_m2_manual_lmb_priority` | EXACT_CURRENT_CASE_REQUIRED |
| manual_rmb | `native_matrix_melee_powermaul_p1_m2_manual_rmb` | EXACT_CURRENT_CASE_REQUIRED |
| manual_takeover | `native_matrix_melee_powermaul_p1_m2_manual_takeover` | EXACT_CURRENT_CASE_REQUIRED |
| weapon_switch | `native_matrix_melee_powermaul_p1_m2_equipment` | EXACT_CURRENT_CASE_REQUIRED |
| trigger_disable | `native_matrix_melee_powermaul_p1_m2_trigger_disable` | EXACT_CURRENT_CASE_REQUIRED |
| cache | `native_matrix_melee_powermaul_p1_m2_cache` | EXACT_CURRENT_CASE_REQUIRED |
| budget_stop | `native_matrix_melee_powermaul_p1_m2_budget` | EXACT_CURRENT_CASE_REQUIRED |

### 51. `powermaul_p2_m1`

Native: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p2_m1.lua` (2195 lines); class: No explicit class in template.
Original CSV data record 53. Original omission verified: native callbacks, inherited/rewritten input and generated routes.

**Actual semantics:** P2 replaces the whole action_inputs table, retains/replaces Mid hierarchy; start_attack hold/threshold and special press use local declarations, not P1 clone. Root uses same last_sweep_action_t+.55 gate (313-338,426-436). Four action_light_special_1..4 are real direct sweeps, first raw start_input=special_action; continuations select actual next index via their native chain. Every special sweep sets activate_special_during_sweep=true. ActionSweep.start sets live slot active and special_active_at_start true; finish clears it, no special class. Equip power_maul_shock_hit and power_maul_p2_special_hit_primer: native wielded melee on_hit, server and living target required; active primer observes actual target electrocuted keyword and applies extra 3.5 s interval effect or basic .1 s. Extra interval is randomized by native callback, not deterministic planned hits. Ordinary light/heavy do not inherit persistent special from this transient flag.

**Supported production:** Existing direct primer selection reads native electrocuted state and rejects wasteful first hit, preserves actual direct special and recovery. No charged lane or activation controller needed. Exact native powered per-sweep flag already honored by game.

**Required implementation:** Extend MELEE01-SNAPSHOT/CONTACT-FORECAST and MELEE02-DIRECT-COMPARISON: carry transient active state only during the specific native sweep; score known ordinary-vs-primer effect/continuation against observed target state, do not assume future randomized effect or synthetic permanent charge. Extend ordered branch for .55 callback. Keep existing direct-primer policy and exact physical/defense release checks.

**Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `MELEE01-SNAPSHOT`, `MELEE01-CONTACT-FORECAST`, `MELEE01-ORDERED-BRANCH`, `MELEE02-DIRECT-COMPARISON`, `MELEE04-ACCEPTANCE`.

**Acceptance:** Four distinct direct special chain indices and per-action damage windows; already-electrocuted vs not, actual buff readback, misses/shield, native transient active-on-start and off-on-finish, abort/normal next sweep not powered; keep mapped powered_lane field despite no class. (26 mapped, 0 absence proof).

Native and production references (in addition to shared call chain):
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p2_m1.lua` - 35-214,255-339,426-436,1361-1447,1448-1538,1539-1628,1629-1718,2129-2135.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/weapon_special.lua` - update_active:7-27.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/player_unit_weapon_extension.lua` - set_wielded_weapon_weapon_special_active:1149-1246.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - native special_active_at_start:324-326.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start:258-273; finish:403-430; _exit_damage_window:932-946; snapshot-dependent hit profiles:1318-1344.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua` - power_maul_shock_hit:619-648; power_maul_p2_special_hit_primer:649-699; activated_stun_extra/basic:700-792.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua` - preferred_special_edge:6-125; search:158-360.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeChainRouting.lua` - native_route_search146:343-419; chain_tactical_candidate146:1192-1290.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua` - direct_special_penalty:6-35.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua` - special_input:274-515.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; direct_post146:182-276; shock_direct_post137:279-338; special_post_policy:360+.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponExceptions.lua` - native_special_class146:46-74.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialResourcePolicy.lua` - direct_primer_special_marginal:52-116.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - is_shock_maul_direct_special:451-458.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua` - preferred_special_edge:70-94.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - shock_direct_post137:279-338.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua` - shock pending/rearm:505-508.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - native_manual_special_off18 / persistent_mode_after_action18:6-18; native_contact_activations:20-49; runtime_special_state:249-276.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:517-621; decision_plan:114.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - choose:975-989,1043-1076.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - activation_marginal:190-315.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; special_post_policy:360-560.

#### Native ordered graph and conditional source evidence

The following index preserves local native order and actual callback lines. The semantic conclusions above, not the presence of these literals, determine disposition. Generated base wield/inspect entries use the shared native helper described in section 2.

| Native action / lines | Kind / input / timing | Ordered relevant continuations |
|---|---|---|
| `action_wield` 228-254 | kind="wield"; total_time=0.35 | start_attack: action_melee_start_left; special_action: action_light_special_1; block: action_block |
| `action_melee_start_left` 255-339 | kind="windup"; start_input="start_attack"; total_time=2 | light_attack: action_light_1; heavy_attack: action_heavy_1 @0.43; block: action_block |
| `action_light_1` 340-437 | kind="sweep"; start_input=nil; damage_window_start=0.2833333333333333; damage_window_end=0.38333333333333336; total_time=1.5 | start_attack: action_melee_start_right @0.5; block: action_block; special_action: action_light_special_2 @0.5 |
| `action_heavy_1` 438-515 | kind="sweep"; start_input=nil; damage_window_start=0.18333333333333332; damage_window_end=0.26666666666666666; total_time=1.5 | start_attack: action_melee_start_right @0.4; block: action_block @0.4; special_action: action_light_special_2 @0.4 |
| `action_melee_start_right` 516-574 | kind="windup"; start_input=nil; total_time=2 | light_attack: action_light_2; heavy_attack: action_heavy_2 @0.51; block: action_block |
| `action_light_2` 575-665 | kind="sweep"; start_input=nil; damage_window_start=0.3333333333333333; damage_window_end=0.45; total_time=1.5 | start_attack: action_melee_start_left_2 @0.56; special_action: action_light_special_3 @0.56; block: action_block @0.1 |
| `action_heavy_2` 666-743 | kind="sweep"; start_input=nil; damage_window_start=0.13333333333333333; damage_window_end=0.2833333333333333; total_time=1.5 | start_attack: action_melee_start_left_2 @0.5; block: action_block @0.45; special_action: action_light_special_3 @0.5 |
| `action_melee_start_left_2` 744-804 | kind="windup"; start_input=nil; total_time=2 | light_attack: action_light_3; heavy_attack: action_heavy_1 @0.43; block: action_block |
| `action_light_3` 805-895 | kind="sweep"; start_input=nil; damage_window_start=0.25; damage_window_end=0.36666666666666664; total_time=1.5 | start_attack: action_melee_start_right_2 @0.5; block: action_block; special_action: action_light_special_4 @0.5 |
| `action_melee_start_right_2` 896-956 | kind="windup"; start_input=nil; total_time=2 | light_attack: action_light_4; heavy_attack: action_heavy_2 @0.4; block: action_block |
| `action_light_4` 957-1041 | kind="sweep"; start_input=nil; damage_window_start=0.44166666666666665; damage_window_end=0.55; total_time=1.5 | block: action_block @0.1; start_attack: action_melee_start_left @0.69; special_action: action_light_special_1 @0.69 |
| `action_block` 1042-1087 | kind="block"; start_input="block"; total_time=math.huge | push: action_push |
| `action_push` 1088-1140 | kind="push"; start_input=nil; total_time=1 | push_follow_up: action_pushfollow @0.25; block: action_block @0.3; start_attack: action_melee_start_left @0.3; special_action: action_light_special_2 @0.3 |
| `action_pushfollow` 1141-1225 | kind="sweep"; start_input=nil; damage_window_start=0.35833333333333334; damage_window_end=0.43333333333333335; total_time=1.5 | start_attack: action_melee_start_pushfollow_combo @0.5; block: action_block @0.5; special_action: action_light_special_3 @0.5 |
| `action_melee_start_pushfollow_combo` 1226-1282 | kind="windup"; start_input=nil; total_time=2 | light_attack: action_light_3; heavy_attack: action_heavy_pushfollow_combo @0.35; block: action_block |
| `action_heavy_pushfollow_combo` 1283-1360 | kind="sweep"; start_input=nil; damage_window_start=0.13333333333333333; damage_window_end=0.2833333333333333; total_time=1.5 | start_attack: action_melee_start_right_2 @0.4; block: action_block @0.4; special_action: action_light_special_4 @0.4 |
| `action_light_special_1` 1361-1447 | kind="sweep"; start_input="special_action"; damage_window_start=0.2833333333333333; damage_window_end=0.38333333333333336; total_time=1.5 | start_attack: action_melee_start_right @0.5; block: action_block; special_action: action_light_special_2 @0.5 |
| `action_light_special_2` 1448-1538 | kind="sweep"; start_input=nil; damage_window_start=0.3333333333333333; damage_window_end=0.45; total_time=1.5 | start_attack: action_melee_start_left_2 @0.56; special_action: action_light_special_3 @0.56; block: action_block @0.1 |
| `action_light_special_3` 1539-1628 | kind="sweep"; start_input=nil; damage_window_start=0.25; damage_window_end=0.36666666666666664; total_time=1.5 | start_attack: action_melee_start_right_2 @0.5; block: action_block; special_action: action_light_special_4 @0.5 |
| `action_light_special_4` 1629-1713 | kind="sweep"; start_input=nil; damage_window_start=0.44166666666666665; damage_window_end=0.55; total_time=1.5 | block: action_block @0.1; start_attack: action_melee_start_left @0.69; special_action: action_light_special_1 @0.71 |

`action_melee_start_left.action_condition_func` lines 313-327:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			if not condition_func_params then
				return true
			end

			local weapon_extension = condition_func_params.weapon_extension
			local last_sweep_action_t = weapon_extension.last_sweep_action_t
			local next_allowed_sweep_action_t = last_sweep_action_t + 0.6

			if next_allowed_sweep_action_t <= t then
				return true
			end

			return false
		end,
```

`action_melee_start_left.action_finish_func` lines 328-338:
```lua
action_finish_func = function (reason, data, condition_func_params, t)
			if not condition_func_params then
				return
			end

			local weapon_extension = condition_func_params.weapon_extension
			local weapon_action_component = condition_func_params.weapon_action_component
			local start_t = weapon_action_component.start_t

			weapon_extension.last_sweep_action_t = start_t
		end,
```

`action_light_1.action_finish_func` lines 426-436:
```lua
action_finish_func = function (reason, data, condition_func_params, t)
			if not condition_func_params then
				return
			end

			local weapon_extension = condition_func_params.weapon_extension
			local weapon_action_component = condition_func_params.weapon_action_component
			local start_t = weapon_action_component.start_t

			weapon_extension.last_sweep_action_t = start_t
		end,
```

#### Exact field mappings

| Field | Existing scenario | Proof disposition |
|---|---|---|
| neutral_root | `native_matrix_melee_powermaul_p2_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| native_light | `native_matrix_melee_powermaul_p2_m1_light` | EXACT_CURRENT_CASE_REQUIRED |
| native_heavy | `native_matrix_melee_powermaul_p2_m1_heavy` | EXACT_CURRENT_CASE_REQUIRED |
| hold_release | `native_matrix_melee_powermaul_p2_m1_hold_release` | EXACT_CURRENT_CASE_REQUIRED |
| damage_window | `native_matrix_melee_powermaul_p2_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| chain | `native_matrix_melee_powermaul_p2_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| natural_completion | `native_matrix_melee_powermaul_p2_m1_natural_completion` | EXACT_CURRENT_CASE_REQUIRED |
| guard | `native_matrix_melee_powermaul_p2_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_terminal | `native_matrix_melee_powermaul_p2_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_exit | `native_matrix_melee_powermaul_p2_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| existing_commitment | `native_matrix_melee_powermaul_p2_m1_existing_commitment` | EXACT_CURRENT_CASE_REQUIRED |
| special_activation | `native_matrix_melee_powermaul_p2_m1_special_activation` | EXACT_CURRENT_CASE_REQUIRED |
| powered_lane | `native_matrix_melee_powermaul_p2_m1_powered_lane` | EXACT_CURRENT_CASE_REQUIRED |
| push | `native_matrix_melee_powermaul_p2_m1_push` | EXACT_CURRENT_CASE_REQUIRED |
| push_followup | `native_matrix_melee_powermaul_p2_m1_push_followup` | EXACT_CURRENT_CASE_REQUIRED |
| target_change | `native_matrix_melee_powermaul_p2_m1_target_change` | EXACT_CURRENT_CASE_REQUIRED |
| side_target | `native_matrix_melee_powermaul_p2_m1_side_target` | EXACT_CURRENT_CASE_REQUIRED |
| rear_target | `native_matrix_melee_powermaul_p2_m1_rear_target` | EXACT_CURRENT_CASE_REQUIRED |
| reach_rejection | `native_matrix_melee_powermaul_p2_m1_reach_rejection` | EXACT_CURRENT_CASE_REQUIRED |
| manual_lmb_priority | `native_matrix_melee_powermaul_p2_m1_manual_lmb_priority` | EXACT_CURRENT_CASE_REQUIRED |
| manual_rmb | `native_matrix_melee_powermaul_p2_m1_manual_rmb` | EXACT_CURRENT_CASE_REQUIRED |
| manual_takeover | `native_matrix_melee_powermaul_p2_m1_manual_takeover` | EXACT_CURRENT_CASE_REQUIRED |
| weapon_switch | `native_matrix_melee_powermaul_p2_m1_equipment` | EXACT_CURRENT_CASE_REQUIRED |
| trigger_disable | `native_matrix_melee_powermaul_p2_m1_trigger_disable` | EXACT_CURRENT_CASE_REQUIRED |
| cache | `native_matrix_melee_powermaul_p2_m1_cache` | EXACT_CURRENT_CASE_REQUIRED |
| budget_stop | `native_matrix_melee_powermaul_p2_m1_budget` | EXACT_CURRENT_CASE_REQUIRED |

### 52. `powermaul_p3_m1`

Native: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p3_m1.lua` (2701 lines); class: WeaponSpecialHitCharges.
Original CSV data record 54. Original omission verified: native callbacks, inherited/rewritten input and generated routes.

**Actual semantics:** Mid clone with local input and start_attack hierarchy; 8 action_activate_special_* nodes keep their own left/right/alt/push continuation and .55 toggle frame. All eight native action conditions require actual charge >= num_charges_to_activate; ActionToggleWeaponSpecial uses the snapshotted active flag to select direction; native class WeaponSpecialHitCharges computes 40/8=5 activate threshold, no activation debit/clear; passive +1/2.5 s and +1 per eligible inactive hit (wielded primary), no fictitious combat acquisition. Active damaging sweep debits 5 once at damage-window exit if num_hit_enemies>0; misses retain charge. Native push has ordered push_follow_up [action_pushfollow_special, action_pushfollow], both .25; first is conditional on active, kind weapon_shout, native shout_at_time .1, total1, block .65, uninterruptible. It debits five at _start_shout even with no target; native finish deactivates if remaining <5. Actual cone template range7, dot angle .6, close_radius4 shapes broadphase stepping; native CLOSE_RANGE=9 is squared-distance check, not a 9 m extra radius. _update_shout dispatches torso, native dropoff and speed=range/shout_time*4, not a sweep matrix. Native sweep chain settings support chain effect; ActionWeaponShout itself does not execute the ActionSweep chain-lightning setup, so presence of chain fields alone does not establish extra shout hits. set_inactive_func permits off on not_enough_charges/manual_toggle/unwield, retains charge; target replacement is not an off event.

**Supported production:** Correct native floor(charge/5) and equal-cost shout flag exist in native_contact_activations20-38, class-specific activation/reserve in arc_activation_charge_policy and SmartMeleeArcModeEconomyNext19. Engine.choose recognizes shout debit lane. estimate_action_damage already uses native shout attack_type, torso, target index0; preserve those. Current exact input owner and arc manual off are present. Do not rewrite economy or add second resource owner.

**Required implementation:** The ordered branch beam still explores both powered shout and ordinary pushfollow even when only first valid branch can fire; extend MELEE01-ORDERED-BRANCH with active slot projection. Engine.project/measure_target and action_features currently use sweep-like reach/geometry and generic hit_delay for weapon_shout, no native shout-specific .1 dispatch/travel or cone; extend existing projection with MELEE04-SHOUT-PROJECTION, not a new executor. MELEE01-SNAPSHOT distinguishes spend at actual shout dispatch versus damaging sweep terminal; existing correct five-charge arithmetic retained. Do not grant chain-link damage on the shout solely from declared chain settings or unconditional credit for targets outside native cone.

**Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `MELEE01-ORDERED-BRANCH`, `MELEE01-SNAPSHOT`, `MELEE04-SHOUT-PROJECTION`, `MELEE04-ACCEPTANCE`.

**Acceptance:** 5/40 thresholds, inactive acquisition and real same-slot readback, active 5->0 sweep hit vs miss, powered push-followup first-valid vs fallback, shout empty vs populated and actual dispatch/debit, distance/cone/close edge, block duration, interrupted before .1, return/off ownership and target change preservation. (26 mapped, 0 absence proof).

Native and production references (in addition to shared call chain):
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p3_m1.lua` - 51-79,1293-1318,1388-1478,1479-1553,1554-2137,2155-2220.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_hit_charges.lua` - fixed_update:27-44; on_sweep_action_finish:57-72; on_weapon_shout_action_finish:73-82; process_hit:83-104; on_exit_damage_window:109-123.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_weapon_shout.lua` - init:15-45; start:46-70; fixed_update:71-97; finish:98-120; _start_shout:121-162; _update_shout:163-199; _collect_targets:200-281.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_shout_templates.lua` - powermaul_p3_pushfollow:30-41.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - chain setup:111-119; actual chain guard:1456+.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_activate_toggle.lua` - fixed_update:29-50; activation/deactivation and sweep callbacks:51-102.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special.lua` - start:18-38; fixed_update:40-52; finish:54-62.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special_with_block.lua` - start / fixed_update / finish:16-46.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/weapon_special.lua` - update_active:7-27.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/player_unit_weapon_extension.lua` - set_wielded_weapon_weapon_special_active:1149-1246.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - native special_active_at_start:324-326.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start:258-273; finish:403-430; _exit_damage_window:932-946; snapshot-dependent hit profiles:1318-1344.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - native_manual_special_off18 / persistent_mode_after_action18:6-18; native_contact_activations:20-49; runtime_special_state:249-276.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:517-621; decision_plan:114.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - choose:975-989,1043-1076.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - activation_marginal:190-315.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; special_post_policy:360-560.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialResourcePolicy.lua` - arc_activation_charge_policy:6-50.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeArcModeEconomyNext19.lua` - existing Arc native charge/reserve policy module.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua` - action_reach:114-130; is_arc_maul_template:439-444.

#### Native ordered graph and conditional source evidence

The following index preserves local native order and actual callback lines. The semantic conclusions above, not the presence of these literals, determine disposition. Generated base wield/inspect entries use the shared native helper described in section 2.

| Native action / lines | Kind / input / timing | Ordered relevant continuations |
|---|---|---|
| `action_wield` 107-133 | kind="wield"; total_time=0.43 | start_attack: action_melee_start_left; special_action: action_activate_special_1; block: action_block |
| `action_melee_start_left` 134-193 | kind="windup"; start_input="start_attack"; total_time=3 | light_attack: action_light_1; heavy_attack: action_heavy_1 @0.475; special_action: action_activate_special_1; block: action_block |
| `action_light_1` 194-289 | kind="sweep"; start_input=nil; damage_window_start=0.25; damage_window_end=0.3333333333333333; total_time=1.5 | start_attack: action_melee_start_right @0.57; block: action_block; special_action: action_activate_special_2 @0.57 |
| `action_heavy_1` 290-374 | kind="sweep"; start_input=nil; damage_window_start=0.21666666666666667; damage_window_end=0.275; total_time=2 | start_attack: action_melee_start_right_alt @0.48; block: action_block @0.48; special_action: action_activate_special_2_alt @0.48 |
| `action_melee_start_right` 375-434 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_light_2; heavy_attack: action_heavy_4 @0.4; special_action: action_activate_special_2; block: action_block |
| `action_melee_start_right_alt` 435-494 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_light_2; heavy_attack: action_heavy_2 @0.51; special_action: action_activate_special_2_alt; block: action_block |
| `action_light_2` 495-590 | kind="sweep"; start_input=nil; damage_window_start=0.3266666666666667; damage_window_end=0.4; total_time=1.5 | start_attack: action_melee_start_left_2 @0.56; special_action: action_activate_special_3 @0.6; block: action_block |
| `action_heavy_2` 591-677 | kind="sweep"; start_input=nil; damage_window_start=0.23333333333333334; damage_window_end=0.30833333333333335; total_time=2 | start_attack: action_melee_start_left_2 @0.4; block: action_block @0.4; special_action: action_activate_special_3 @0.45 |
| `action_melee_start_left_2` 678-737 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_light_3; heavy_attack: action_heavy_3 @0.43; block: action_block; special_action: action_activate_special_3 |
| `action_light_3` 738-834 | kind="sweep"; start_input=nil; damage_window_start=0.4166666666666667; damage_window_end=0.48333333333333334; total_time=1.5 | start_attack: action_melee_start_right_2_alt @0.58; block: action_block; special_action: action_activate_special_4_alt @0.59 |
| `action_melee_start_right_2_alt` 835-894 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_light_4; heavy_attack: action_heavy_2 @0.51; special_action: action_activate_special_4; block: action_block |
| `action_heavy_3` 895-979 | kind="sweep"; start_input=nil; damage_window_start=0.15833333333333333; damage_window_end=0.2833333333333333; total_time=2 | start_attack: action_melee_start_right_2 @0.4; block: action_block @0.45; special_action: action_activate_special_4 @0.42 |
| `action_melee_start_right_2` 980-1039 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_light_4; heavy_attack: action_heavy_4 @0.4; special_action: action_activate_special_4; block: action_block |
| `action_light_4` 1040-1130 | kind="sweep"; start_input=nil; damage_window_start=0.36666666666666664; damage_window_end=0.4166666666666667; total_time=1.5 | block: action_block; start_attack: action_melee_start_left @0.6; special_action: action_activate_special_1 @0.6 |
| `action_heavy_4` 1131-1217 | kind="sweep"; start_input=nil; damage_window_start=0.13333333333333333; damage_window_end=0.24166666666666667; total_time=2 | start_attack: action_melee_start_left_2 @0.6; block: action_block @0.45; special_action: action_activate_special_3 @0.5 |
| `action_block` 1218-1267 | kind="block"; start_input="block"; total_time=math.huge | special_action: action_activate_special_1 @0.3; push: action_push |
| `action_push` 1268-1326 | kind="push"; start_input=nil; total_time=0.75 | push_follow_up: action_pushfollow_special @0.25 > action_pushfollow @0.25; block: action_block @0.4; start_attack: action_melee_start_push_combo @0.4; special_action: action_activate_special_push @0.4 |
| `action_melee_start_push_combo` 1327-1387 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_light_2; heavy_attack: action_heavy_4 @0.4; special_action: action_activate_special_push; block: action_block |
| `action_pushfollow` 1388-1478 | kind="sweep"; start_input=nil; action_priority=1; damage_window_start=0.375; damage_window_end=0.45; total_time=1.5 | start_attack: action_melee_start_left @0.45; block: action_block @0.5; special_action: action_activate_special_pushfollow @0.525 |
| `action_pushfollow_special` 1479-1553 | kind="weapon_shout"; start_input=nil; action_priority=2; shout_at_time=0.1; total_time=1 | start_attack: action_melee_start_right_2_alt @0.6; block: action_block @0.65; special_action: action_activate_special_4_alt @0.7 |
| `action_activate_special_1` 1554-1626 | kind="toggle_special"; start_input="special_action"; activation_time=0.55; total_time=1.3 | start_attack: action_melee_start_left @0.65; block: action_block @0.6; special_action: action_activate_special_1 @0.9 |
| `action_activate_special_2` 1627-1699 | kind="toggle_special"; start_input=nil; activation_time=0.55; total_time=1.3 | start_attack: action_melee_start_right @0.65; block: action_block @0.6; special_action: action_activate_special_2 @0.9 |
| `action_activate_special_2_alt` 1700-1772 | kind="toggle_special"; start_input=nil; activation_time=0.55; total_time=1.3 | start_attack: action_melee_start_right_alt @0.65; block: action_block @0.6; special_action: action_activate_special_2_alt @0.9 |
| `action_activate_special_3` 1773-1845 | kind="toggle_special"; start_input=nil; activation_time=0.55; total_time=1.3 | start_attack: action_melee_start_left_2 @0.65; block: action_block @0.6; special_action: action_activate_special_3 @0.9 |
| `action_activate_special_4` 1846-1918 | kind="toggle_special"; start_input=nil; activation_time=0.55; total_time=1.3 | start_attack: action_melee_start_right_2 @0.65; block: action_block @0.6; special_action: action_activate_special_4 @0.9 |
| `action_activate_special_4_alt` 1919-1991 | kind="toggle_special"; start_input=nil; activation_time=0.55; total_time=1.3 | start_attack: action_melee_start_right_2_alt @0.65; block: action_block @0.6; special_action: action_activate_special_4_alt @0.9 |
| `action_activate_special_push` 1992-2064 | kind="toggle_special"; start_input=nil; activation_time=0.55; total_time=1.3 | start_attack: action_melee_start_push_combo @0.65; block: action_block @0.6; special_action: action_activate_special_push @0.9 |
| `action_activate_special_pushfollow` 2065-2137 | kind="toggle_special"; start_input=nil; activation_time=0.55; total_time=1.3 | start_attack: action_melee_start_left @0.65; block: action_block @0.6; special_action: action_activate_special_pushfollow @0.9 |

`action_pushfollow_special.action_condition_func` lines 1550-1552:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			return condition_func_params.inventory_slot_component.special_active
		end,
```

`action_activate_special_1.action_condition_func` lines 1612-1625:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			local inventory_slot_component = condition_func_params.inventory_slot_component

			if not inventory_slot_component then
				return false
			end

			local weapon_special_tweak_data = weapon_template.weapon_special_tweak_data
			local num_charges_to_activate = weapon_special_tweak_data.num_charges_to_activate
			local num_special_charges = inventory_slot_component.num_special_charges
			local enough_charges = num_charges_to_activate <= num_special_charges

			return enough_charges
		end,
```

`action_activate_special_2.action_condition_func` lines 1685-1698:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			local inventory_slot_component = condition_func_params.inventory_slot_component

			if not inventory_slot_component then
				return false
			end

			local weapon_special_tweak_data = weapon_template.weapon_special_tweak_data
			local num_charges_to_activate = weapon_special_tweak_data.num_charges_to_activate
			local num_special_charges = inventory_slot_component.num_special_charges
			local enough_charges = num_charges_to_activate <= num_special_charges

			return enough_charges
		end,
```

`action_activate_special_2_alt.action_condition_func` lines 1758-1771:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			local inventory_slot_component = condition_func_params.inventory_slot_component

			if not inventory_slot_component then
				return false
			end

			local weapon_special_tweak_data = weapon_template.weapon_special_tweak_data
			local num_charges_to_activate = weapon_special_tweak_data.num_charges_to_activate
			local num_special_charges = inventory_slot_component.num_special_charges
			local enough_charges = num_charges_to_activate <= num_special_charges

			return enough_charges
		end,
```

`action_activate_special_3.action_condition_func` lines 1831-1844:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			local inventory_slot_component = condition_func_params.inventory_slot_component

			if not inventory_slot_component then
				return false
			end

			local weapon_special_tweak_data = weapon_template.weapon_special_tweak_data
			local num_charges_to_activate = weapon_special_tweak_data.num_charges_to_activate
			local num_special_charges = inventory_slot_component.num_special_charges
			local enough_charges = num_charges_to_activate <= num_special_charges

			return enough_charges
		end,
```

`action_activate_special_4.action_condition_func` lines 1904-1917:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			local inventory_slot_component = condition_func_params.inventory_slot_component

			if not inventory_slot_component then
				return false
			end

			local weapon_special_tweak_data = weapon_template.weapon_special_tweak_data
			local num_charges_to_activate = weapon_special_tweak_data.num_charges_to_activate
			local num_special_charges = inventory_slot_component.num_special_charges
			local enough_charges = num_charges_to_activate <= num_special_charges

			return enough_charges
		end,
```

`action_activate_special_4_alt.action_condition_func` lines 1977-1990:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			local inventory_slot_component = condition_func_params.inventory_slot_component

			if not inventory_slot_component then
				return false
			end

			local weapon_special_tweak_data = weapon_template.weapon_special_tweak_data
			local num_charges_to_activate = weapon_special_tweak_data.num_charges_to_activate
			local num_special_charges = inventory_slot_component.num_special_charges
			local enough_charges = num_charges_to_activate <= num_special_charges

			return enough_charges
		end,
```

`action_activate_special_push.action_condition_func` lines 2050-2063:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			local inventory_slot_component = condition_func_params.inventory_slot_component

			if not inventory_slot_component then
				return false
			end

			local weapon_special_tweak_data = weapon_template.weapon_special_tweak_data
			local num_charges_to_activate = weapon_special_tweak_data.num_charges_to_activate
			local num_special_charges = inventory_slot_component.num_special_charges
			local enough_charges = num_charges_to_activate <= num_special_charges

			return enough_charges
		end,
```

`action_activate_special_pushfollow.action_condition_func` lines 2123-2136:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			local inventory_slot_component = condition_func_params.inventory_slot_component

			if not inventory_slot_component then
				return false
			end

			local weapon_special_tweak_data = weapon_template.weapon_special_tweak_data
			local num_charges_to_activate = weapon_special_tweak_data.num_charges_to_activate
			local num_special_charges = inventory_slot_component.num_special_charges
			local enough_charges = num_charges_to_activate <= num_special_charges

			return enough_charges
		end,
```

#### Exact field mappings

| Field | Existing scenario | Proof disposition |
|---|---|---|
| neutral_root | `native_matrix_melee_powermaul_p3_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| native_light | `native_matrix_melee_powermaul_p3_m1_light` | EXACT_CURRENT_CASE_REQUIRED |
| native_heavy | `native_matrix_melee_powermaul_p3_m1_heavy` | EXACT_CURRENT_CASE_REQUIRED |
| hold_release | `native_matrix_melee_powermaul_p3_m1_hold_release` | EXACT_CURRENT_CASE_REQUIRED |
| damage_window | `native_matrix_melee_powermaul_p3_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| chain | `native_matrix_melee_powermaul_p3_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| natural_completion | `native_matrix_melee_powermaul_p3_m1_natural_completion` | EXACT_CURRENT_CASE_REQUIRED |
| guard | `native_matrix_melee_powermaul_p3_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_terminal | `native_matrix_melee_powermaul_p3_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_exit | `native_matrix_melee_powermaul_p3_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| existing_commitment | `native_matrix_melee_powermaul_p3_m1_existing_commitment` | EXACT_CURRENT_CASE_REQUIRED |
| special_activation | `native_matrix_melee_powermaul_p3_m1_special_activation` | EXACT_CURRENT_CASE_REQUIRED |
| powered_lane | `native_matrix_melee_powermaul_p3_m1_powered_lane` | EXACT_CURRENT_CASE_REQUIRED |
| push | `native_matrix_melee_powermaul_p3_m1_push` | EXACT_CURRENT_CASE_REQUIRED |
| push_followup | `native_matrix_melee_powermaul_p3_m1_push_followup` | EXACT_CURRENT_CASE_REQUIRED |
| target_change | `native_matrix_melee_powermaul_p3_m1_target_change` | EXACT_CURRENT_CASE_REQUIRED |
| side_target | `native_matrix_melee_powermaul_p3_m1_side_target` | EXACT_CURRENT_CASE_REQUIRED |
| rear_target | `native_matrix_melee_powermaul_p3_m1_rear_target` | EXACT_CURRENT_CASE_REQUIRED |
| reach_rejection | `native_matrix_melee_powermaul_p3_m1_reach_rejection` | EXACT_CURRENT_CASE_REQUIRED |
| manual_lmb_priority | `native_matrix_melee_powermaul_p3_m1_manual_lmb_priority` | EXACT_CURRENT_CASE_REQUIRED |
| manual_rmb | `native_matrix_melee_powermaul_p3_m1_manual_rmb` | EXACT_CURRENT_CASE_REQUIRED |
| manual_takeover | `native_matrix_melee_powermaul_p3_m1_manual_takeover` | EXACT_CURRENT_CASE_REQUIRED |
| weapon_switch | `native_matrix_melee_powermaul_p3_m1_equipment` | EXACT_CURRENT_CASE_REQUIRED |
| trigger_disable | `native_matrix_melee_powermaul_p3_m1_trigger_disable` | EXACT_CURRENT_CASE_REQUIRED |
| cache | `native_matrix_melee_powermaul_p3_m1_cache` | EXACT_CURRENT_CASE_REQUIRED |
| budget_stop | `native_matrix_melee_powermaul_p3_m1_budget` | EXACT_CURRENT_CASE_REQUIRED |

### 53. `powersword_p1_m1`

Native: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_swords/powersword_p1_m1.lua` (1446 lines); class: WeaponSpecialDeactivateAfterNumActivations.
Original CSV data record 59. Original omission verified: native callbacks, inherited/rewritten input and generated routes.

**Actual semantics:** M1 Mid clone, no inherited heat/charge-action model. Native action_activate_special_left 848-902, right 903-958; activation time .35, actual successor graph rather than a universal follow-up. M1 has separate left/right/left2 ordinary windups; preserve mark-specific activation continuation and L/H branch order. WeaponSpecialDeactivateAfterNumActivations, duration3, base1 + live weapon_special_max_activations, reactivation allowed; ActionActivateSpecial clears activation count on actual activation when required. Native process_hit refreshes live special_active_start_t on living contact; on_exit_damage_window increments used count and renews time when hit count>0 OR aborted; WeaponSpecial.update_active uses actual count/time and live extra buff. Native sweep snapshot established when action starts; active may end before impact without changing the snapshotted damage profile. Actual resource debit uses live flag and terminal, not the snapshot alone.

**Supported production:** native_contact_activations already computes base+buff-used, ctx expiry from fixed-clock age, native exact activation and special profile choice, ordinary/active frontier and charge owner are present. These are not Mechanicus heat/charged variants; preserve current per-mark graph and admission.

**Required implementation:** MELEE01-SNAPSHOT precise extension: Engine.choose currently tests expiry at projected impact, not action start, and decrements/renews per projected impact. Track action start for snapshotted damage, live slot at terminal for count, qualifying hit OR aborted and expiry refresh; unknown hit/abort/expired state must stay forecast/unknown. Preserve correct live base+extra count and no-reset-on-target behavior. M2 right-special path evaluated by actual graph, not suffix or M1 lane.

**Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `MELEE01-SNAPSHOT`, `M01-POWER`, `MELEE04-ACCEPTANCE`.

**Acceptance:** M1 actual left/right activation frame and successor, base one and native buff multi-count, activation refresh, native snapshot start-before-expiry impact-after-expiry, hit/abort/miss and terminal, charge reset/reactivation, target replacement and physical guard. M2 right special windup/right-heavy_2 separately. (26 mapped, 0 absence proof).

Native and production references (in addition to shared call chain):
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_swords/powersword_p1_m1.lua` - 28-29,848-902,903-958,963,978-986.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_deactivate_after_num_activations.lua` - fixed_update:25-28; process_hit:53-57; on_exit_damage_window:63-76.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_activate_special.lua` - fixed_update:39-62.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/weapon_special.lua` - update_active:7-27.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/player_unit_weapon_extension.lua` - set_wielded_weapon_weapon_special_active:1149-1246.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - native special_active_at_start:324-326.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start:258-273; finish:403-430; _exit_damage_window:932-946; snapshot-dependent hit profiles:1318-1344.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - native_manual_special_off18 / persistent_mode_after_action18:6-18; native_contact_activations:20-49; runtime_special_state:249-276.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:517-621; decision_plan:114.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - choose:975-989,1043-1076.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - activation_marginal:190-315.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; special_post_policy:360-560.

#### Native ordered graph and conditional source evidence

The following index preserves local native order and actual callback lines. The semantic conclusions above, not the presence of these literals, determine disposition. Generated base wield/inspect entries use the shared native helper described in section 2.

| Native action / lines | Kind / input / timing | Ordered relevant continuations |
|---|---|---|
| `action_wield` 38-57 | kind="wield"; total_time=0.1 | start_attack: action_melee_start_left; block: action_block; special_action: action_activate_special_left |
| `action_melee_start_left` 58-118 | kind="windup"; start_input="start_attack"; total_time=3 | light_attack: action_left_light; heavy_attack: action_left_heavy @0.5; block: action_block; special_action: action_activate_special_left |
| `action_left_light` 119-212 | kind="sweep"; start_input=nil; damage_window_start=0.325; damage_window_end=0.4; total_time=2 | start_attack: action_melee_start_right @0.5; block: action_block @0.5 until 0.05; special_action: action_activate_special_right @0.5 |
| `action_left_heavy` 213-287 | kind="sweep"; start_input=nil; damage_window_start=0.2; damage_window_end=0.3333333333333333; total_time=1 | start_attack: action_melee_start_right @0.3; block: action_block @0.3 until 0.1; special_action: action_activate_special_right @0.3 |
| `action_melee_start_right` 288-348 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_right_light @0; heavy_attack: action_right_heavy @0.55; block: action_block; special_action: action_activate_special_right |
| `action_right_light` 349-437 | kind="sweep"; start_input=nil; damage_window_start=0.35; damage_window_end=0.4666666666666667; total_time=2 | start_attack: action_melee_start_left_2 @0.5; block: action_block @0.5 until 0.25; special_action: action_activate_special_left @0.5 |
| `action_right_heavy` 438-513 | kind="sweep"; start_input=nil; damage_window_start=0.2; damage_window_end=0.3333333333333333; total_time=1 | start_attack: action_melee_start_left @0.375; block: action_block @0.35 until 0.05; special_action: action_activate_special_left @0.35 |
| `action_melee_start_left_2` 514-574 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_left_light_2; heavy_attack: action_left_heavy @0.5; block: action_block; special_action: action_activate_special_left |
| `action_left_light_2` 575-668 | kind="sweep"; start_input=nil; damage_window_start=0.325; damage_window_end=0.4; total_time=2 | start_attack: action_melee_start_right @0.7; block: action_block @0.5 until 0.05; special_action: action_activate_special_right @0.5 |
| `action_block` 669-717 | kind="block"; start_input="block"; total_time=math.huge | push: action_push; special_action: action_activate_special_left |
| `action_right_light_pushfollow` 718-793 | kind="sweep"; start_input=nil; damage_window_start=0.35; damage_window_end=0.45; total_time=2 | start_attack: action_melee_start_left @0.5; block: action_block @0.65; special_action: action_activate_special_left @0.65 |
| `action_push` 794-847 | kind="push"; start_input=nil; total_time=1 | start_attack: action_melee_start_right @0.45; push_follow_up: action_right_light_pushfollow @0.25; block: action_block @0.4; special_action: action_activate_special_left @0.4 |
| `action_activate_special_left` 848-902 | kind="activate_special"; start_input="special_action"; activation_time=0.35; total_time=1.25 | start_attack: action_melee_start_left @0.65; block: action_block @0.6 |
| `action_activate_special_right` 903-958 | kind="activate_special"; start_input=nil; activation_time=0.35; total_time=1.25 | start_attack: action_melee_start_right @0.65; block: action_block @0.6 |

#### Exact field mappings

| Field | Existing scenario | Proof disposition |
|---|---|---|
| neutral_root | `native_matrix_melee_powersword_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| native_light | `native_matrix_melee_powersword_p1_m1_light` | EXACT_CURRENT_CASE_REQUIRED |
| native_heavy | `native_matrix_melee_powersword_p1_m1_heavy` | EXACT_CURRENT_CASE_REQUIRED |
| hold_release | `native_matrix_melee_powersword_p1_m1_hold_release` | EXACT_CURRENT_CASE_REQUIRED |
| damage_window | `native_matrix_melee_powersword_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| chain | `native_matrix_melee_powersword_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| natural_completion | `native_matrix_melee_powersword_p1_m1_natural_completion` | EXACT_CURRENT_CASE_REQUIRED |
| guard | `native_matrix_melee_powersword_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_terminal | `native_matrix_melee_powersword_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_exit | `native_matrix_melee_powersword_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| existing_commitment | `native_matrix_melee_powersword_p1_m1_existing_commitment` | EXACT_CURRENT_CASE_REQUIRED |
| special_activation | `native_matrix_melee_powersword_p1_m1_special_activation` | EXACT_CURRENT_CASE_REQUIRED |
| powered_lane | `native_matrix_melee_powersword_p1_m1_powered_lane` | EXACT_CURRENT_CASE_REQUIRED |
| push | `native_matrix_melee_powersword_p1_m1_push` | EXACT_CURRENT_CASE_REQUIRED |
| push_followup | `native_matrix_melee_powersword_p1_m1_push_followup` | EXACT_CURRENT_CASE_REQUIRED |
| target_change | `native_matrix_melee_powersword_p1_m1_target_change` | EXACT_CURRENT_CASE_REQUIRED |
| side_target | `native_matrix_melee_powersword_p1_m1_side_target` | EXACT_CURRENT_CASE_REQUIRED |
| rear_target | `native_matrix_melee_powersword_p1_m1_rear_target` | EXACT_CURRENT_CASE_REQUIRED |
| reach_rejection | `native_matrix_melee_powersword_p1_m1_reach_rejection` | EXACT_CURRENT_CASE_REQUIRED |
| manual_lmb_priority | `native_matrix_melee_powersword_p1_m1_manual_lmb_priority` | EXACT_CURRENT_CASE_REQUIRED |
| manual_rmb | `native_matrix_melee_powersword_p1_m1_manual_rmb` | EXACT_CURRENT_CASE_REQUIRED |
| manual_takeover | `native_matrix_melee_powersword_p1_m1_manual_takeover` | EXACT_CURRENT_CASE_REQUIRED |
| weapon_switch | `native_matrix_melee_powersword_p1_m1_equipment` | EXACT_CURRENT_CASE_REQUIRED |
| trigger_disable | `native_matrix_melee_powersword_p1_m1_trigger_disable` | EXACT_CURRENT_CASE_REQUIRED |
| cache | `native_matrix_melee_powersword_p1_m1_cache` | EXACT_CURRENT_CASE_REQUIRED |
| budget_stop | `native_matrix_melee_powersword_p1_m1_budget` | EXACT_CURRENT_CASE_REQUIRED |

### 54. `powersword_p1_m2`

Native: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_swords/powersword_p1_m2.lua` (1689 lines); class: WeaponSpecialDeactivateAfterNumActivations.
Original CSV data record 60. Original omission verified: native callbacks, inherited/rewritten input and generated routes.

**Actual semantics:** M2 Mid clone, no inherited heat/charge-action model. Native action_activate_special_left 1018-1073, right 1074-1129; activation time .3, actual successor graph rather than a universal follow-up. M2 right activation leads to action_melee_start_right_special (1130-1190), native right-heavy_2 (1191-1270); do not substitute M1 ordinary right windup. WeaponSpecialDeactivateAfterNumActivations, duration3, base1 + live weapon_special_max_activations, reactivation allowed; ActionActivateSpecial clears activation count on actual activation when required. Native process_hit refreshes live special_active_start_t on living contact; on_exit_damage_window increments used count and renews time when hit count>0 OR aborted; WeaponSpecial.update_active uses actual count/time and live extra buff. Native sweep snapshot established when action starts; active may end before impact without changing the snapshotted damage profile. Actual resource debit uses live flag and terminal, not the snapshot alone.

**Supported production:** native_contact_activations already computes base+buff-used, ctx expiry from fixed-clock age, native exact activation and special profile choice, ordinary/active frontier and charge owner are present. These are not Mechanicus heat/charged variants; preserve current per-mark graph and admission.

**Required implementation:** MELEE01-SNAPSHOT precise extension: Engine.choose currently tests expiry at projected impact, not action start, and decrements/renews per projected impact. Track action start for snapshotted damage, live slot at terminal for count, qualifying hit OR aborted and expiry refresh; unknown hit/abort/expired state must stay forecast/unknown. Preserve correct live base+extra count and no-reset-on-target behavior. M2 right-special path evaluated by actual graph, not suffix or M1 lane.

**Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `MELEE01-SNAPSHOT`, `M01-POWER`, `MELEE04-ACCEPTANCE`.

**Acceptance:** M2 actual left/right activation frame and successor, base one and native buff multi-count, activation refresh, native snapshot start-before-expiry impact-after-expiry, hit/abort/miss and terminal, charge reset/reactivation, target replacement and physical guard. M2 right special windup/right-heavy_2 separately. (26 mapped, 0 absence proof).

Native and production references (in addition to shared call chain):
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_swords/powersword_p1_m2.lua` - 28-29,1018-1073,1074-1129,1272,1287-1295.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_deactivate_after_num_activations.lua` - fixed_update:25-28; process_hit:53-57; on_exit_damage_window:63-76.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_activate_special.lua` - fixed_update:39-62.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/weapon_special.lua` - update_active:7-27.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/player_unit_weapon_extension.lua` - set_wielded_weapon_weapon_special_active:1149-1246.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - native special_active_at_start:324-326.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start:258-273; finish:403-430; _exit_damage_window:932-946; snapshot-dependent hit profiles:1318-1344.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - native_manual_special_off18 / persistent_mode_after_action18:6-18; native_contact_activations:20-49; runtime_special_state:249-276.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:517-621; decision_plan:114.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - choose:975-989,1043-1076.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - activation_marginal:190-315.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; special_post_policy:360-560.

#### Native ordered graph and conditional source evidence

The following index preserves local native order and actual callback lines. The semantic conclusions above, not the presence of these literals, determine disposition. Generated base wield/inspect entries use the shared native helper described in section 2.

| Native action / lines | Kind / input / timing | Ordered relevant continuations |
|---|---|---|
| `action_wield` 38-57 | kind="wield"; total_time=0.1 | start_attack: action_melee_start_left; block: action_block; special_action: action_activate_special_left |
| `action_melee_start_left` 58-118 | kind="windup"; start_input="start_attack"; total_time=3 | light_attack: action_left_light; heavy_attack: action_left_heavy @0.5; block: action_block; special_action: action_activate_special_left |
| `action_left_light` 119-217 | kind="sweep"; start_input=nil; damage_window_start=0.3; damage_window_end=0.4; total_time=2 | start_attack: action_melee_start_right @0.55; block: action_block @0.5 until 0.05; special_action: action_activate_special_right @0.5 |
| `action_left_heavy` 218-297 | kind="sweep"; start_input=nil; damage_window_start=0.18333333333333332; damage_window_end=0.3; total_time=1 | start_attack: action_melee_start_right @0.3; block: action_block @0.3 until 0.1; special_action: action_activate_special_right @0.3 |
| `action_melee_start_right` 298-359 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_right_light @0; heavy_attack: action_right_heavy @0.55; block: action_block; special_action: action_activate_special_right |
| `action_right_light` 360-449 | kind="sweep"; start_input=nil; damage_window_start=0.3; damage_window_end=0.4; total_time=2 | start_attack: action_melee_start_left_2 @0.57; block: action_block @0.5 until 0.25; special_action: action_activate_special_left @0.5 |
| `action_right_heavy` 450-526 | kind="sweep"; start_input=nil; damage_window_start=0.26666666666666666; damage_window_end=0.43333333333333335; total_time=1 | start_attack: action_melee_start_left @0.45; block: action_block @0.35 until 0.05; special_action: action_activate_special_left @0.35 |
| `action_melee_start_left_2` 527-589 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_left_light_2 @0; heavy_attack: action_left_heavy @0.56; block: action_block; special_action: action_activate_special_left @0.5 |
| `action_left_light_2` 590-677 | kind="sweep"; start_input=nil; damage_window_start=0.325; damage_window_end=0.4; total_time=2 | start_attack: action_melee_start_right_2 @0.56; block: action_block @0; special_action: action_activate_special_right @0.5 |
| `action_melee_start_right_2` 678-738 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_right_light_2 @0; heavy_attack: action_right_heavy @0.54; block: action_block; special_action: action_activate_special_right |
| `action_right_light_2` 739-832 | kind="sweep"; start_input=nil; damage_window_start=0.35; damage_window_end=0.45; total_time=2 | start_attack: action_melee_start_left @0.61; block: action_block @0.5 until 0.25; special_action: action_activate_special_left @0.6 |
| `action_block` 833-881 | kind="block"; start_input="block"; total_time=math.huge | push: action_push; special_action: action_activate_special_left |
| `action_right_light_pushfollow` 882-963 | kind="sweep"; start_input=nil; damage_window_start=0.13; damage_window_end=0.2; total_time=1 | start_attack: action_melee_start_right_2 @0.4; block: action_block @0.43; special_action: action_activate_special_left @0.43 |
| `action_push` 964-1017 | kind="push"; start_input=nil; total_time=1 | start_attack: action_melee_start_right @0.45; push_follow_up: action_right_light_pushfollow @0.25; block: action_block @0.4; special_action: action_activate_special_left @0.4 |
| `action_activate_special_left` 1018-1073 | kind="activate_special"; start_input="special_action"; activation_time=0.3; total_time=1.25 | start_attack: action_melee_start_left @0.7; block: action_block @0.5 |
| `action_activate_special_right` 1074-1129 | kind="activate_special"; start_input=nil; activation_time=0.3; total_time=1.25 | start_attack: action_melee_start_right_special @0.7; block: action_block @0.5 |
| `action_melee_start_right_special` 1130-1190 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_right_light @0; heavy_attack: action_right_heavy_2 @0.54; block: action_block; special_action: action_activate_special_right |
| `action_right_heavy_2` 1191-1267 | kind="sweep"; start_input=nil; damage_window_start=0.16666666666666666; damage_window_end=0.3; total_time=1 | start_attack: action_melee_start_left @0.45; block: action_block @0.35 until 0.05; special_action: action_activate_special_left @0.35 |

#### Exact field mappings

| Field | Existing scenario | Proof disposition |
|---|---|---|
| neutral_root | `native_matrix_melee_powersword_p1_m2_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| native_light | `native_matrix_melee_powersword_p1_m2_light` | EXACT_CURRENT_CASE_REQUIRED |
| native_heavy | `native_matrix_melee_powersword_p1_m2_heavy` | EXACT_CURRENT_CASE_REQUIRED |
| hold_release | `native_matrix_melee_powersword_p1_m2_hold_release` | EXACT_CURRENT_CASE_REQUIRED |
| damage_window | `native_matrix_melee_powersword_p1_m2_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| chain | `native_matrix_melee_powersword_p1_m2_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| natural_completion | `native_matrix_melee_powersword_p1_m2_natural_completion` | EXACT_CURRENT_CASE_REQUIRED |
| guard | `native_matrix_melee_powersword_p1_m2_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_terminal | `native_matrix_melee_powersword_p1_m2_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_exit | `native_matrix_melee_powersword_p1_m2_guard` | EXACT_CURRENT_CASE_REQUIRED |
| existing_commitment | `native_matrix_melee_powersword_p1_m2_existing_commitment` | EXACT_CURRENT_CASE_REQUIRED |
| special_activation | `native_matrix_melee_powersword_p1_m2_special_activation` | EXACT_CURRENT_CASE_REQUIRED |
| powered_lane | `native_matrix_melee_powersword_p1_m2_powered_lane` | EXACT_CURRENT_CASE_REQUIRED |
| push | `native_matrix_melee_powersword_p1_m2_push` | EXACT_CURRENT_CASE_REQUIRED |
| push_followup | `native_matrix_melee_powersword_p1_m2_push_followup` | EXACT_CURRENT_CASE_REQUIRED |
| target_change | `native_matrix_melee_powersword_p1_m2_target_change` | EXACT_CURRENT_CASE_REQUIRED |
| side_target | `native_matrix_melee_powersword_p1_m2_side_target` | EXACT_CURRENT_CASE_REQUIRED |
| rear_target | `native_matrix_melee_powersword_p1_m2_rear_target` | EXACT_CURRENT_CASE_REQUIRED |
| reach_rejection | `native_matrix_melee_powersword_p1_m2_reach_rejection` | EXACT_CURRENT_CASE_REQUIRED |
| manual_lmb_priority | `native_matrix_melee_powersword_p1_m2_manual_lmb_priority` | EXACT_CURRENT_CASE_REQUIRED |
| manual_rmb | `native_matrix_melee_powersword_p1_m2_manual_rmb` | EXACT_CURRENT_CASE_REQUIRED |
| manual_takeover | `native_matrix_melee_powersword_p1_m2_manual_takeover` | EXACT_CURRENT_CASE_REQUIRED |
| weapon_switch | `native_matrix_melee_powersword_p1_m2_equipment` | EXACT_CURRENT_CASE_REQUIRED |
| trigger_disable | `native_matrix_melee_powersword_p1_m2_trigger_disable` | EXACT_CURRENT_CASE_REQUIRED |
| cache | `native_matrix_melee_powersword_p1_m2_cache` | EXACT_CURRENT_CASE_REQUIRED |
| budget_stop | `native_matrix_melee_powersword_p1_m2_budget` | EXACT_CURRENT_CASE_REQUIRED |

### 55. `saw_p1_m1`

Native: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/saws/saw_p1_m1.lua` (1897 lines); class: WeaponSpecialActivateToggle.
Original CSV data record 64. Original omission verified: native callbacks, inherited/rewritten input and generated routes.

**Actual semantics:** Mid clone with local special buffer and hierarchy; native start-left gate uses last_sweep_action_t+.55 (244-270; 365-375 saves action start). Normal and AP damage profiles differ on same L/H names. action_heavy_1 and action_heavy_push_combo use both sticky tables: always_sticky, shield excluded, .425 duration, one rip instance (saw_heavy_sticky_rip vs saw_heavy_sticky_ap_rip), disallow chains, dodge allowed with native .35 stamina drain. action_special_coating_toggle is toggle_special .85 on/off, duration1.3, L/H or block after .875; WeaponSpecialActivateToggle persists through attacks and only manual_toggle clears in native set_inactive_func. Equip saw_p1_coating_poison_brittleness: server and living target, wielded on_hit melee nonshield and on_damage_dealt sticky; actual slot state selects inactive one neurotoxin_interval_buff3 or active three saw_rending_debuff stacks, crit+1, weakspot+0. Rending duration5 max15 with native rending_multiplier +.025 per stack; toxin duration2.6, .35 interval, max30, stack removal and stack_count/30*500 damage power. These are target/effect transitions, not a permanent damage multiplier on every future target.

**Supported production:** native_manual_special_off18 and persistent_mode_after_action18 already preserve Saw mode, current active damage profiles and native toggle input/ACK exist. No reset on target change. Sticky admission/forecast shared with other marks; preserve live physical dodge and native stamina behavior.

**Required implementation:** Current special_behavior returns utility when active Saw so existing activation comparison is one-way; activation_marginal/action_features compare immediate profile without native coating proc and sticky rip. Extend MELEE02-CROWBAR-MODE to compare both legal persistent coating directions using native observed slot state, action-specific effect evidence, target buff cap and remaining duration, true transition time; no arbitrary automatic off, never reset because target changed. Extend MELEE01-STICKY-ADMISSION/CONTACT-FORECAST for both rip tables, live slot buff vs snapshotted profile, conditional additional sticky proc. Extend ordered branch for .55 re-entry. No fake toxin/rending stacks or unobserved DoT hit receipts.

**Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `MELEE02-CROWBAR-MODE`, `MELEE01-STICKY-ADMISSION`, `MELEE01-CONTACT-FORECAST`, `MELEE01-ORDERED-BRANCH`, `MELEE04-ACCEPTANCE`.

**Acceptance:** Both coating directions and same-name L/H profiles, current buff stack/expiry, nonshield vs shield, actual sticky rip and dodge cost/interrupt, crit stack bonus, no target-reset, exact native slot flip and ownership, failed transition no ACK. (26 mapped, 0 absence proof).

Native and production references (in addition to shared call chain):
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/saws/saw_p1_m1.lua` - 30-64,82-165,187-270,365-375,445-446,1424-1425,1436-1463,1478-1491,1514-1518.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_activate_toggle.lua` - fixed_update:29-50; activation/deactivation and sweep callbacks:51-102.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special.lua` - start:18-38; fixed_update:40-52; finish:54-62.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special_with_block.lua` - start / fixed_update / finish:16-46.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start:258-273; finish:403-430; allow_chain_actions:464-476; _start_hit_stickyness:584-640; _can_start_stickyness:666-714; _update_hit_stickyness:720-877; _exit_damage_window:932-946; _process_hit:1121-1127,1330-1397.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/sweep_stickyness.lua` - num_damage_instances_this_frame:41-77.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua` - saw_rending_debuff:398-412; neurotoxin_interval_buff3:1493-1523; saw_p1_coating_poison_brittleness:1867-1951.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - transonic_alternate_entries:316-334; transonic_runtime_mode:336-346; transonic_desired_mode:348-362; transonic_edge_matches_transition:364-378; mode_switch_context_bonus:380-449.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua` - normal_moveset_entries:586-652; runtime_moveset_signature:666-712; entries_frontier_snapshot:713-747.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; mode_toggle ACK:460-503; final ACK:526+.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - decision_plan:114; build_plan:551-621.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - native_manual_special_off18 / persistent_mode_after_action18:6-18; native_contact_activations:20-49; runtime_special_state:249-276.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:517-621; decision_plan:114.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - choose:975-989,1043-1076.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - activation_marginal:190-315.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; special_post_policy:360-560.

#### Native ordered graph and conditional source evidence

The following index preserves local native order and actual callback lines. The semantic conclusions above, not the presence of these literals, determine disposition. Generated base wield/inspect entries use the shared native helper described in section 2.

| Native action / lines | Kind / input / timing | Ordered relevant continuations |
|---|---|---|
| `action_wield` 167-186 | kind="wield"; total_time=0.5 | start_attack: action_melee_start_left; block: action_block; special_action: action_special_coating_toggle |
| `action_melee_start_left` 187-270 | kind="windup"; start_input="start_attack"; total_time=3 | light_attack: action_light_1 @0; heavy_attack: action_heavy_1 @0.55; block: action_block |
| `action_light_1` 271-376 | kind="sweep"; start_input=nil; damage_window_start=0.33; damage_window_end=0.4; total_time=2 | start_attack: action_melee_start_right @0.55; block: action_block @0; special_action: action_special_coating_toggle @0.65 |
| `action_heavy_1` 377-456 | kind="sweep"; start_input=nil; damage_window_start=0.23; damage_window_end=0.34; total_time=1.5 | start_attack: action_melee_start_right @0.5; block: action_block @0.6 until 0.1; special_action: action_special_coating_toggle @0.65 |
| `action_melee_start_right` 457-515 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_light_2 @0; heavy_attack: action_heavy_2 @0.54; block: action_block |
| `action_light_2` 516-606 | kind="sweep"; start_input=nil; damage_window_start=0.27; damage_window_end=0.36; total_time=2 | start_attack: action_melee_start_left_2 @0.55; block: action_block @0; special_action: action_special_coating_toggle @0.65 |
| `action_heavy_2` 607-684 | kind="sweep"; start_input=nil; damage_window_start=0.21; damage_window_end=0.32; total_time=1.5 | start_attack: action_melee_start_left @0.55; block: action_block @0.45 until 0.05; special_action: action_special_coating_toggle @0.65 |
| `action_melee_start_left_2` 685-744 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_light_3 @0; heavy_attack: action_heavy_1 @0.56; block: action_block |
| `action_light_3` 745-836 | kind="sweep"; start_input=nil; damage_window_start=0.36; damage_window_end=0.48; total_time=2 | start_attack: action_melee_start_right_2 @0.55; block: action_block @0; special_action: action_special_coating_toggle @0.6 |
| `action_melee_start_right_2` 837-894 | kind="windup"; total_time=3 | light_attack: action_light_4 @0; heavy_attack: action_heavy_2 @0.5; block: action_block |
| `action_light_4` 895-986 | kind="sweep"; start_input=nil; damage_window_start=0.42; damage_window_end=0.5; total_time=2 | start_attack: action_melee_start_pushfollow_combo @0.6; block: action_block @0; special_action: action_special_coating_toggle @0.65 |
| `action_block` 987-1036 | kind="block"; start_input="block"; total_time=math.huge | push: action_push; special_action: action_special_coating_toggle @0.2 |
| `action_push` 1037-1090 | kind="push"; start_input=nil; total_time=1 | push_follow_up: action_pushfollow @0.25; block: action_block @0.3; start_attack: action_melee_start_push_combo @0.25; special_action: action_special_coating_toggle @0.45 |
| `action_pushfollow` 1091-1154 | kind="sweep"; start_input=nil; damage_window_start=0.18333333333333332; damage_window_end=0.2916666666666667; total_time=2 | start_attack: action_melee_start_pushfollow_combo @0.5; block: action_block @0.5; special_action: action_special_coating_toggle @0.6 |
| `action_melee_start_pushfollow_combo` 1155-1215 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_light_1 @0; heavy_attack: action_heavy_pushfollow_combo @0.56; block: action_block |
| `action_heavy_pushfollow_combo` 1216-1294 | kind="sweep"; start_input=nil; damage_window_start=0.19; damage_window_end=0.325; total_time=1.5 | start_attack: action_melee_start_right @0.5; block: action_block @0.45 until 0.05; special_action: action_special_coating_toggle @0.6 |
| `action_melee_start_push_combo` 1295-1354 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_light_2 @0; heavy_attack: action_heavy_push_combo @0.55; block: action_block |
| `action_heavy_push_combo` 1355-1435 | kind="sweep"; start_input=nil; damage_window_start=0.235; damage_window_end=0.36; total_time=1.5 | start_attack: action_melee_start_left_2 @0.5; block: action_block @0.6 until 0.05; special_action: action_special_coating_toggle @0.65 |
| `action_special_coating_toggle` 1436-1458 | kind="toggle_special"; start_input="special_action"; activation_time=0.85; deactivation_time=0.85; total_time=1.3 | start_attack: action_melee_start_left @0.875; block: action_block @0.875 |

`action_melee_start_left.action_condition_func` lines 244-258:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			if not condition_func_params then
				return true
			end

			local weapon_extension = condition_func_params.weapon_extension
			local last_sweep_action_t = weapon_extension.last_sweep_action_t
			local next_allowed_sweep_action_t = last_sweep_action_t + 0.55

			if next_allowed_sweep_action_t <= t then
				return true
			end

			return false
		end,
```

`action_melee_start_left.action_finish_func` lines 259-269:
```lua
action_finish_func = function (reason, data, condition_func_params, t)
			if not condition_func_params then
				return
			end

			local weapon_extension = condition_func_params.weapon_extension
			local weapon_action_component = condition_func_params.weapon_action_component
			local start_t = weapon_action_component.start_t

			weapon_extension.last_sweep_action_t = start_t
		end,
```

`action_light_1.action_finish_func` lines 365-375:
```lua
action_finish_func = function (reason, data, condition_func_params, t)
			if not condition_func_params then
				return
			end

			local weapon_extension = condition_func_params.weapon_extension
			local weapon_action_component = condition_func_params.weapon_action_component
			local start_t = weapon_action_component.start_t

			weapon_extension.last_sweep_action_t = start_t
		end,
```

#### Exact field mappings

| Field | Existing scenario | Proof disposition |
|---|---|---|
| neutral_root | `native_matrix_melee_saw_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| native_light | `native_matrix_melee_saw_p1_m1_light` | EXACT_CURRENT_CASE_REQUIRED |
| native_heavy | `native_matrix_melee_saw_p1_m1_heavy` | EXACT_CURRENT_CASE_REQUIRED |
| hold_release | `native_matrix_melee_saw_p1_m1_hold_release` | EXACT_CURRENT_CASE_REQUIRED |
| damage_window | `native_matrix_melee_saw_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| chain | `native_matrix_melee_saw_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| natural_completion | `native_matrix_melee_saw_p1_m1_natural_completion` | EXACT_CURRENT_CASE_REQUIRED |
| guard | `native_matrix_melee_saw_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_terminal | `native_matrix_melee_saw_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_exit | `native_matrix_melee_saw_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| existing_commitment | `native_matrix_melee_saw_p1_m1_existing_commitment` | EXACT_CURRENT_CASE_REQUIRED |
| special_activation | `native_matrix_melee_saw_p1_m1_special_activation` | EXACT_CURRENT_CASE_REQUIRED |
| powered_lane | `native_matrix_melee_saw_p1_m1_powered_lane` | EXACT_CURRENT_CASE_REQUIRED |
| push | `native_matrix_melee_saw_p1_m1_push` | EXACT_CURRENT_CASE_REQUIRED |
| push_followup | `native_matrix_melee_saw_p1_m1_push_followup` | EXACT_CURRENT_CASE_REQUIRED |
| target_change | `native_matrix_melee_saw_p1_m1_target_change` | EXACT_CURRENT_CASE_REQUIRED |
| side_target | `native_matrix_melee_saw_p1_m1_side_target` | EXACT_CURRENT_CASE_REQUIRED |
| rear_target | `native_matrix_melee_saw_p1_m1_rear_target` | EXACT_CURRENT_CASE_REQUIRED |
| reach_rejection | `native_matrix_melee_saw_p1_m1_reach_rejection` | EXACT_CURRENT_CASE_REQUIRED |
| manual_lmb_priority | `native_matrix_melee_saw_p1_m1_manual_lmb_priority` | EXACT_CURRENT_CASE_REQUIRED |
| manual_rmb | `native_matrix_melee_saw_p1_m1_manual_rmb` | EXACT_CURRENT_CASE_REQUIRED |
| manual_takeover | `native_matrix_melee_saw_p1_m1_manual_takeover` | EXACT_CURRENT_CASE_REQUIRED |
| weapon_switch | `native_matrix_melee_saw_p1_m1_equipment` | EXACT_CURRENT_CASE_REQUIRED |
| trigger_disable | `native_matrix_melee_saw_p1_m1_trigger_disable` | EXACT_CURRENT_CASE_REQUIRED |
| cache | `native_matrix_melee_saw_p1_m1_cache` | EXACT_CURRENT_CASE_REQUIRED |
| budget_stop | `native_matrix_melee_saw_p1_m1_budget` | EXACT_CURRENT_CASE_REQUIRED |

### 56. `transonic_knife_p1_m1`

Native: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/transonic_knife/transonic_knife_p1_m1.lua` (1663 lines); class: No explicit class in template.
Original CSV data record 67. Original omission verified: native callbacks, inherited/rewritten input and generated routes.

**Actual semantics:** Fast clone .3 L/H, 1 heavy auto-complete, .25 push follow-up. Four normal windups/mark-specific graph. action_special_jab881-957 direct unmetered sweep, jab_special/punch, .24-.35 damage, total2.33, range_mod1.25, block .3, repeat .6, start_attack .32 -> action_melee_start_left_jab_combo958-1005; both L release and H at .3 converge to action_left_heavy_jab_combo1006-1074 with its actual profile and recovery. That is a native combo with one direct jab, not a timed stance or resource. Native special and normal action have separate action identity; no class, no active state to reset.

**Supported production:** Existing direct special classification, native direct receipt and graph continuation are present. Standalone knife is not paired-transonic mode: is_transonic_mode_template recognizes combined identity only.

**Required implementation:** MELEE02-DIRECT-COMPARISON extension: direct special comparator currently ranks first special separately from exact legal L/H beam; compare jab + same legal successor (both input forms reach the same action, no double value) on the current target frontier and true .32/charge timing. Keep native blocking and cancellation; no new controller or buff model.

**Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `MELEE02-DIRECT-COMPARISON`, `MELEE04-ACCEPTANCE`.

**Acceptance:** Jab-versus-ordinary lethal and nonlethal/control, L and H forms of jab combo produce same native action but different timing, block .3, repeat .6, miss and real native receipt. No powered lane. (25 mapped, 1 absence proof).

Native absence scope: No special class or powered state/conditional powered L/H lane. Direct jab and combo are present.

Native and production references (in addition to shared call chain):
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/transonic_knife/transonic_knife_p1_m1.lua` - 41-42,76-123,265-314,460-510,584-633,881-957,958-1005,1006-1074,1079.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua` - preferred_special_edge:6-125; search:158-360.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeChainRouting.lua` - native_route_search146:343-419; chain_tactical_candidate146:1192-1290.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua` - direct_special_penalty:6-35.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua` - special_input:274-515.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; direct_post146:182-276; shock_direct_post137:279-338; special_post_policy:360+.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponExceptions.lua` - native_special_class146:46-74.

#### Native ordered graph and conditional source evidence

The following index preserves local native order and actual callback lines. The semantic conclusions above, not the presence of these literals, determine disposition. Generated base wield/inspect entries use the shared native helper described in section 2.

| Native action / lines | Kind / input / timing | Ordered relevant continuations |
|---|---|---|
| `action_wield` 56-75 | kind="wield"; total_time=0.1 | start_attack: action_melee_start_left; block: action_block; special_action: action_special_jab |
| `action_melee_start_left` 76-123 | kind="windup"; start_input="start_attack"; total_time=3 | light_attack: action_left_light; heavy_attack: action_left_heavy @0.3; block: action_block |
| `action_left_light` 124-195 | kind="sweep"; start_input=nil; damage_window_start=0.24; damage_window_end=0.35; total_time=2 | start_attack: action_melee_start_right @0.4; special_action: action_special_jab @0.45; block: action_block |
| `action_left_heavy` 196-264 | kind="sweep"; start_input=nil; damage_window_start=0.3; damage_window_end=0.4666666666666667; total_time=1 | start_attack: action_melee_start_right_2 @0.5; special_action: action_special_jab @0.55; block: action_block |
| `action_melee_start_right` 265-314 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_right_light; heavy_attack: action_right_heavy @0.3; block: action_block |
| `action_right_light` 315-387 | kind="sweep"; start_input=nil; damage_window_start=0.3; damage_window_end=0.45; total_time=2 | start_attack: action_melee_start_left_2 @0.4; special_action: action_special_jab @0.45; block: action_block @0 |
| `action_right_heavy` 388-459 | kind="sweep"; start_input=nil; damage_window_start=0.37; damage_window_end=0.5; total_time=1 | start_attack: action_melee_start_left_2 @0.5; special_action: action_special_jab @0.55; block: action_block @0.4 |
| `action_melee_start_left_2` 460-510 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_left_light_2; heavy_attack: action_left_heavy @0.3; block: action_block |
| `action_left_light_2` 511-583 | kind="sweep"; start_input=nil; damage_window_start=0.2833333333333333; damage_window_end=0.35; total_time=2 | special_action: action_special_jab @0.5; start_attack: action_melee_start_right_2 @0.45; block: action_block |
| `action_melee_start_right_2` 584-633 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_right_light_2; heavy_attack: action_right_heavy @0.3; block: action_block |
| `action_right_light_2` 634-706 | kind="sweep"; start_input=nil; damage_window_start=0.3; damage_window_end=0.4; total_time=2 | special_action: action_special_jab @0.6; start_attack: action_melee_start_left @0.55; block: action_block @0 |
| `action_block` 707-756 | kind="block"; start_input="block"; total_time=math.huge | push: action_push; special_action: action_special_jab @0.25 |
| `action_right_light_pushfollow` 757-831 | kind="sweep"; start_input=nil; damage_window_start=0.266; damage_window_end=0.38; total_time=1.33 | special_action: action_special_jab @0.44; start_attack: action_melee_start_right @0.44; block: action_block @0.4 |
| `action_push` 832-880 | kind="push"; start_input=nil; total_time=1 | start_attack: action_melee_start_right @0.25; push_follow_up: action_right_light_pushfollow @0.25; block: action_block @0.32 |
| `action_special_jab` 881-957 | kind="sweep"; start_input="special_action"; damage_window_start=0.24; damage_window_end=0.35; total_time=2.33 | start_attack: action_melee_start_left_jab_combo @0.32; special_action: action_special_jab @0.6; block: action_block @0.3 |
| `action_melee_start_left_jab_combo` 958-1005 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_left_heavy_jab_combo; heavy_attack: action_left_heavy_jab_combo @0.3; block: action_block |
| `action_left_heavy_jab_combo` 1006-1074 | kind="sweep"; start_input=nil; damage_window_start=0.3; damage_window_end=0.4666666666666667; total_time=1 | start_attack: action_melee_start_right_2 @0.5; special_action: action_special_jab @0.4; block: action_block |

#### Exact field mappings

| Field | Existing scenario | Proof disposition |
|---|---|---|
| neutral_root | `native_matrix_melee_transonic_knife_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| native_light | `native_matrix_melee_transonic_knife_p1_m1_light` | EXACT_CURRENT_CASE_REQUIRED |
| native_heavy | `native_matrix_melee_transonic_knife_p1_m1_heavy` | EXACT_CURRENT_CASE_REQUIRED |
| hold_release | `native_matrix_melee_transonic_knife_p1_m1_hold_release` | EXACT_CURRENT_CASE_REQUIRED |
| damage_window | `native_matrix_melee_transonic_knife_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| chain | `native_matrix_melee_transonic_knife_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| natural_completion | `native_matrix_melee_transonic_knife_p1_m1_natural_completion` | EXACT_CURRENT_CASE_REQUIRED |
| guard | `native_matrix_melee_transonic_knife_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_terminal | `native_matrix_melee_transonic_knife_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_exit | `native_matrix_melee_transonic_knife_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| existing_commitment | `native_matrix_melee_transonic_knife_p1_m1_existing_commitment` | EXACT_CURRENT_CASE_REQUIRED |
| special_activation | `native_matrix_melee_transonic_knife_p1_m1_special_activation` | EXACT_CURRENT_CASE_REQUIRED |
| powered_lane | `-` | NATIVE_ABSENCE_PROOF_REQUIRED |
| push | `native_matrix_melee_transonic_knife_p1_m1_push` | EXACT_CURRENT_CASE_REQUIRED |
| push_followup | `native_matrix_melee_transonic_knife_p1_m1_push_followup` | EXACT_CURRENT_CASE_REQUIRED |
| target_change | `native_matrix_melee_transonic_knife_p1_m1_target_change` | EXACT_CURRENT_CASE_REQUIRED |
| side_target | `native_matrix_melee_transonic_knife_p1_m1_side_target` | EXACT_CURRENT_CASE_REQUIRED |
| rear_target | `native_matrix_melee_transonic_knife_p1_m1_rear_target` | EXACT_CURRENT_CASE_REQUIRED |
| reach_rejection | `native_matrix_melee_transonic_knife_p1_m1_reach_rejection` | EXACT_CURRENT_CASE_REQUIRED |
| manual_lmb_priority | `native_matrix_melee_transonic_knife_p1_m1_manual_lmb_priority` | EXACT_CURRENT_CASE_REQUIRED |
| manual_rmb | `native_matrix_melee_transonic_knife_p1_m1_manual_rmb` | EXACT_CURRENT_CASE_REQUIRED |
| manual_takeover | `native_matrix_melee_transonic_knife_p1_m1_manual_takeover` | EXACT_CURRENT_CASE_REQUIRED |
| weapon_switch | `native_matrix_melee_transonic_knife_p1_m1_equipment` | EXACT_CURRENT_CASE_REQUIRED |
| trigger_disable | `native_matrix_melee_transonic_knife_p1_m1_trigger_disable` | EXACT_CURRENT_CASE_REQUIRED |
| cache | `native_matrix_melee_transonic_knife_p1_m1_cache` | EXACT_CURRENT_CASE_REQUIRED |
| budget_stop | `native_matrix_melee_transonic_knife_p1_m1_budget` | EXACT_CURRENT_CASE_REQUIRED |

### 57. `transonic_sword_p1_m1`

Native: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/transonic_sword/transonic_sword_p1_m1.lua` (1708 lines); class: No explicit class in template.
Original CSV data record 68. Original omission verified: native callbacks, inherited/rewritten input and generated routes.

**Actual semantics:** Mid clone plus parry action input with buffer0 and input_sequence=nil, hierarchy entry transition base. Native action_parry_special952-1000 kind block, parry_block=true, special_action input, duration1.5; successful block state has_blocked produces native parry action input (not a raw key to inject). Native chain at .25 selects action_attack_special1001-1067; riposte is sweep, block .5, damage .15-.3, combatsword_parry_special/transonic, total1, native next left2 .4, block/repeat .45. Before successful block, normal attack left .2, block or repeat1.25. No Psyker-only alternate or charge_template, no special class; do not inherit P3 Psyker Peril cost. ActionBlock.running_action_state returns has_blocked only for actual block flag; native ActionHandler consumes conditional state route and checks actual timings.

**Supported production:** SmartDefense _parry_chain_plan/_can_parry admit exact legal native action for incoming melee and guard; Core parse_input140 owns input; _sd_trace_parry23 distinguishes native context and has_blocked. SmartMelee classifies guard utility, does not independently inject a riposte. Generic normal L/H graph, manual and defense handoff use same existing production path. No new demonstrated specialist production gap in this identity after conditional-source review.

**Required implementation:** None demonstrated for this assigned specialist contract. Preserve current SmartDefense parry owner.

**Disposition:** `IMPLEMENTED_AWAITING_VALIDATION`. Units: `MELEE04-ACCEPTANCE`.

**Acceptance:** Witness native successful block versus failed/missed parry, automatic conditional riposte only after has_blocked and .25 gate; ordinary vs riposte, correct block duration and next chain, actual native context/terminal, manual takeover/disable. Verify no fabricated resource cost or powered lane. (25 mapped, 1 absence proof).

Native absence scope: No persistent power/special class; conditional parry/riposte is real and is not a powered L/H lane.

Native and production references (in addition to shared call chain):
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/transonic_sword/transonic_sword_p1_m1.lua` - 31-50,86-146,952-1000,1001-1067,1187.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_block.lua` - start:18-50; running_action_state:73-79; finish:81-109.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - _check_chain_actions:762-845; _validate_chain_action:846-909.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/attack/attack.lua` - successful block state:480-493.
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua` - _sd_trace_parry23:734-785; _parry_chain_plan:1509-1565; _can_parry:1642-1667.
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua` - parry selection and fallback block/dodge:413-437,745-782.
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua` - parse_input140, _parry_request branch:1270-1301.

#### Native ordered graph and conditional source evidence

The following index preserves local native order and actual callback lines. The semantic conclusions above, not the presence of these literals, determine disposition. Generated base wield/inspect entries use the shared native helper described in section 2.

| Native action / lines | Kind / input / timing | Ordered relevant continuations |
|---|---|---|
| `action_wield` 66-85 | kind="wield"; total_time=0.1 | start_attack: action_melee_start_left; block: action_block; special_action: action_parry_special |
| `action_melee_start_left` 86-146 | kind="windup"; start_input="start_attack"; total_time=3 | light_attack: action_left_light @0; heavy_attack: action_left_heavy @0.65; block: action_block; special_action: action_parry_special |
| `action_left_light` 147-240 | kind="sweep"; start_input=nil; damage_window_start=0.31; damage_window_end=0.4; total_time=2 | start_attack: action_melee_start_right @0.4; block: action_block @0; special_action: action_parry_special @0.4 |
| `action_left_heavy` 241-315 | kind="sweep"; start_input=nil; damage_window_start=0.08; damage_window_end=0.26; total_time=1 | start_attack: action_melee_start_right @0.4; block: action_block @0.4 until 0.1; special_action: action_parry_special @0.4 |
| `action_melee_start_right` 316-377 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_right_light @0; heavy_attack: action_right_heavy @0.54; block: action_block; special_action: action_parry_special |
| `action_right_light` 378-467 | kind="sweep"; start_input=nil; damage_window_start=0.35; damage_window_end=0.48; total_time=2 | start_attack: action_melee_start_left_2 @0.6; block: action_block @0; special_action: action_parry_special @0.45 |
| `action_right_heavy` 468-544 | kind="sweep"; start_input=nil; damage_window_start=0.1; damage_window_end=0.3; total_time=1 | start_attack: action_melee_start_left_2 @0.5; block: action_block @0.45 until 0.05; special_action: action_parry_special @0.5 |
| `action_melee_start_left_2` 545-608 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_left_light_2 @0; heavy_attack: action_left_heavy @0.56; block: action_block; special_action: action_parry_special @0.5 |
| `action_left_light_2` 609-700 | kind="sweep"; start_input=nil; damage_window_start=0.3; damage_window_end=0.46; total_time=2 | start_attack: action_melee_start_right_2 @0.5; block: action_block @0; special_action: action_parry_special @0.48 |
| `action_melee_start_right_2` 701-762 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_right_light @0; heavy_attack: action_right_heavy_2 @0.4; block: action_block; special_action: action_parry_special |
| `action_right_heavy_2` 763-839 | kind="sweep"; start_input=nil; damage_window_start=0.2; damage_window_end=0.3; total_time=1 | start_attack: action_melee_start_left @0.3; block: action_block @0.45 until 0.05; special_action: action_parry_special @0.5 |
| `action_melee_start_push_combo` 840-902 | kind="windup"; start_input=nil; total_time=3 | light_attack: action_left_light_2 @0; heavy_attack: action_left_heavy @0.56; block: action_block; special_action: action_parry_special @0.5 |
| `action_block` 903-951 | kind="block"; start_input="block"; total_time=math.huge | push: action_push; special_action: action_parry_special |
| `action_parry_special` 952-1000 | kind="block"; start_input="special_action"; total_time=1.5 | parry: action_attack_special @0.25; start_attack: action_melee_start_left @0.2; block: action_block @1.25; special_action: action_parry_special @1.25 |
| `action_attack_special` 1001-1067 | kind="sweep"; start_input=nil; damage_window_start=0.15; damage_window_end=0.3; total_time=1 | start_attack: action_melee_start_left_2 @0.4; block: action_block @0.45; special_action: action_parry_special @0.45 |
| `action_right_light_pushfollow` 1068-1128 | kind="sweep"; start_input=nil; damage_window_start=0.35; damage_window_end=0.45; total_time=2 | start_attack: action_melee_start_left_2 @0.4; block: action_block @0.55; special_action: action_parry_special @0.45 |
| `action_push` 1129-1182 | kind="push"; start_input=nil; total_time=1 | push_follow_up: action_right_light_pushfollow @0.25; block: action_block @0.3; start_attack: action_melee_start_push_combo @0.3; special_action: action_parry_special @0.3 |

#### Exact field mappings

| Field | Existing scenario | Proof disposition |
|---|---|---|
| neutral_root | `native_matrix_melee_transonic_sword_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| native_light | `native_matrix_melee_transonic_sword_p1_m1_light` | EXACT_CURRENT_CASE_REQUIRED |
| native_heavy | `native_matrix_melee_transonic_sword_p1_m1_heavy` | EXACT_CURRENT_CASE_REQUIRED |
| hold_release | `native_matrix_melee_transonic_sword_p1_m1_hold_release` | EXACT_CURRENT_CASE_REQUIRED |
| damage_window | `native_matrix_melee_transonic_sword_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| chain | `native_matrix_melee_transonic_sword_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| natural_completion | `native_matrix_melee_transonic_sword_p1_m1_natural_completion` | EXACT_CURRENT_CASE_REQUIRED |
| guard | `native_matrix_melee_transonic_sword_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_terminal | `native_matrix_melee_transonic_sword_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_exit | `native_matrix_melee_transonic_sword_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| existing_commitment | `native_matrix_melee_transonic_sword_p1_m1_existing_commitment` | EXACT_CURRENT_CASE_REQUIRED |
| special_activation | `native_matrix_melee_transonic_sword_p1_m1_special_activation` | EXACT_CURRENT_CASE_REQUIRED |
| powered_lane | `-` | NATIVE_ABSENCE_PROOF_REQUIRED |
| push | `native_matrix_melee_transonic_sword_p1_m1_push` | EXACT_CURRENT_CASE_REQUIRED |
| push_followup | `native_matrix_melee_transonic_sword_p1_m1_push_followup` | EXACT_CURRENT_CASE_REQUIRED |
| target_change | `native_matrix_melee_transonic_sword_p1_m1_target_change` | EXACT_CURRENT_CASE_REQUIRED |
| side_target | `native_matrix_melee_transonic_sword_p1_m1_side_target` | EXACT_CURRENT_CASE_REQUIRED |
| rear_target | `native_matrix_melee_transonic_sword_p1_m1_rear_target` | EXACT_CURRENT_CASE_REQUIRED |
| reach_rejection | `native_matrix_melee_transonic_sword_p1_m1_reach_rejection` | EXACT_CURRENT_CASE_REQUIRED |
| manual_lmb_priority | `native_matrix_melee_transonic_sword_p1_m1_manual_lmb_priority` | EXACT_CURRENT_CASE_REQUIRED |
| manual_rmb | `native_matrix_melee_transonic_sword_p1_m1_manual_rmb` | EXACT_CURRENT_CASE_REQUIRED |
| manual_takeover | `native_matrix_melee_transonic_sword_p1_m1_manual_takeover` | EXACT_CURRENT_CASE_REQUIRED |
| weapon_switch | `native_matrix_melee_transonic_sword_p1_m1_equipment` | EXACT_CURRENT_CASE_REQUIRED |
| trigger_disable | `native_matrix_melee_transonic_sword_p1_m1_trigger_disable` | EXACT_CURRENT_CASE_REQUIRED |
| cache | `native_matrix_melee_transonic_sword_p1_m1_cache` | EXACT_CURRENT_CASE_REQUIRED |
| budget_stop | `native_matrix_melee_transonic_sword_p1_m1_budget` | EXACT_CURRENT_CASE_REQUIRED |

### 58. `transonic_sword_transonic_knife_p1_m1`

Native: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/transonic_sword_transonic_knife/transonic_sword_transonic_knife_p1_m1.lua` (3250 lines); class: WeaponSpecialActivateToggle.
Original CSV data record 69. Original omission verified: native callbacks, inherited/rewritten input and generated routes.

**Actual semantics:** Combined template clones Mid then rewrites raw special-release hold .25 + false within .55, cancel hold+action_two_pressed, hierarchy start/special/block; L/H threshold .25. Wield chain ordered [action_start_1_special, action_start_wield] at 385-409; special windup priority2, native active flag and last_sweep_action_t+.5; ordinary neutral action_start_1 priority1 and same fixed-clock .5 gate; wield fallback priority3 only via chain, start_input nil. Native graph asymmetric: normal wield-only light/heavy, actual ordinary L/H nodes and distinct Dueller special L/H nodes incl action_start_4_special, pushfollow, transition-specific nodes, not bijective by suffix. Standalone raw action_special_activate_default_start1940-2001 toggles .53, total .575, dummy release .54; its native direction depends on special_active_at_start, not name. action_special_activate2011-2083 toggles with block at .45, attack branch .525 -> action_special_start_activate then transition L/H sweeps2111-2228. action_special_deactivate2229-2304 toggles at .5, condition current active, own start_deactivate and L/H sweeps2332-2445. Actual block windows and conditional chains preserved (see index). Native WeaponSpecialActivateToggle set_inactive_func3164-3173 only manual_toggle. Native slot bit is truth; no charge debit, no reset on target change. Separate action_armor_hit_mass_mod on 20 sweeps including wield, ordinary, active, pushfollow and transition paths (exact tables below), multiplied by native HitMass.target_hit_mass before cumulative cleave gate, not static cleave percent.

**Supported production:** Existing stance policy and mode/scene preference, native class selection, live admission, exact input owner, native toggling and actual mark-specific damage profiles are present. Preserve current stance strategy and defense priority; do not create new stance scheduler. Existing cache invalidation detects slot flip but cached graph still includes conditional alternatives.

**Required implementation:** Confirmed source defect: normal_moveset_entries follows all L/H branches regardless of native predicates, runtime_moveset_signature caches that mixed graph; transonic_runtime_mode treats presence of *_special as Dueller. Wield can therefore report Dueller while inactive. transonic_alternate_entries suffix mapping drops asymmetric and explicit transition routes; decision_plan overwrites runtime_special_active with damage-scoring flag at114. mode ACK accepts graph_changed OR native_slot_changed and can call stance18:ack before final native_seen gate. Extend MELEE02-CROWBAR-MODE (shared persistent-state owner) and MELEE01-ORDERED-BRANCH: use actual same-slot bool for mode, keep separate damage variant, legal current/alternate graph projected using exact mode and ordered conditions, generic toggle direction from pre_active, exact native matching start/context and slot flip before ACK. Extend MELEE02-HIT-MASS for these 20 action-specific native tables. No forced reset or fictitious resource. Native explicit transition sweep timing and effect included, not guessed by suffix.

**Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `MELEE02-CROWBAR-MODE`, `MELEE01-ORDERED-BRANCH`, `MELEE02-HIT-MASS`, `MELEE04-ACCEPTANCE`.

**Acceptance:** Inactive mixed wield graph -> Slayer, active -> Dueller, actual default generic toggle both directions, release/cancel, blocked activate/deactivate and their L/H transition sweeps, .5 clock and priority, exact native context slot flip before ACK, stale graph/manual changes rejected, target replacement persists mode; action-specific armor hit mass with ordinary/active/transition cohorts. (26 mapped, 0 absence proof).

Native and production references (in addition to shared call chain):
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/transonic_sword_transonic_knife/transonic_sword_transonic_knife_p1_m1.lua` - 29-168,385-465,614-669,1017-1073,1074-1489,1769-1939,1940-2110,2111-2228,2229-2454,2509,3160-3173.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_activate_toggle.lua` - fixed_update:29-50; activation/deactivation and sweep callbacks:51-102.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special.lua` - start:18-38; fixed_update:40-52; finish:54-62.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special_with_block.lua` - start / fixed_update / finish:16-46.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/weapon_special.lua` - update_active:7-27.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/player_unit_weapon_extension.lua` - set_wielded_weapon_weapon_special_active:1149-1246.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - native special_active_at_start:324-326.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start:258-273; finish:403-430; _exit_damage_window:932-946; snapshot-dependent hit profiles:1318-1344.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - _calculate_max_hit_mass:328-357; _current_max_hit_mass:1318-1324; _process_hit:1330-1397.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/attack/hit_mass.lua` - target_hit_mass:12-59.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - transonic_alternate_entries:316-334; transonic_runtime_mode:336-346; transonic_desired_mode:348-362; transonic_edge_matches_transition:364-378; mode_switch_context_bonus:380-449.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua` - normal_moveset_entries:586-652; runtime_moveset_signature:666-712; entries_frontier_snapshot:713-747.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; mode_toggle ACK:460-503; final ACK:526+.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - decision_plan:114; build_plan:551-621.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - native_manual_special_off18 / persistent_mode_after_action18:6-18; native_contact_activations:20-49; runtime_special_state:249-276.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:517-621; decision_plan:114.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - choose:975-989,1043-1076.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - activation_marginal:190-315.
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; special_post_policy:360-560.

#### Native ordered graph and conditional source evidence

The following index preserves local native order and actual callback lines. The semantic conclusions above, not the presence of these literals, determine disposition. Generated base wield/inspect entries use the shared native helper described in section 2.

| Native action / lines | Kind / input / timing | Ordered relevant continuations |
|---|---|---|
| `action_wield` 371-409 | kind="wield"; total_time=0.45 | start_attack: action_start_1_special > action_start_wield; block: action_block; special_action: action_special_deactivate @0.1 > action_special_activate @0.1 |
| `action_start_wield` 410-464 | kind="windup"; start_input=nil; action_priority=3; total_time=2 | light_attack: action_light_wield; heavy_attack: action_heavy_wield @0.4; block: action_block |
| `action_light_wield` 465-528 | kind="sweep"; start_input=nil; damage_window_start=0.385; damage_window_end=0.4666666666666667; total_time=1.5 | start_attack: action_start_3 @0.55; special_action: action_special_activate @0.6; block: action_block |
| `action_heavy_wield` 529-585 | kind="sweep"; start_input=nil; damage_window_start=0.20833333333333334; damage_window_end=0.3333333333333333; total_time=1.5 | start_attack: action_start_wield_combo @0.52; special_action: action_special_activate @0.45; block: action_block @0.4 |
| `action_start_wield_combo` 586-613 | kind="windup"; start_input=nil; total_time=2 | light_attack: action_light_1; heavy_attack: action_heavy_1 @0.575; block: action_block |
| `action_start_1` 614-669 | kind="windup"; start_input="start_attack"; action_priority=1; total_time=2 | light_attack: action_light_1; heavy_attack: action_heavy_1 @0.575; block: action_block |
| `action_light_1` 670-733 | kind="sweep"; start_input=nil; damage_window_start=0.325; damage_window_end=0.4083333333333333; total_time=1.5 | start_attack: action_start_2 @0.45; special_action: action_special_activate @0.55; block: action_block |
| `action_heavy_1` 734-789 | kind="sweep"; start_input=nil; damage_window_start=0.18333333333333332; damage_window_end=0.3; total_time=1.5 | start_attack: action_start_2 @0.5; special_action: action_special_activate @0.5; block: action_block @0.4 |
| `action_start_2` 790-816 | kind="windup"; start_input=nil; total_time=2 | light_attack: action_light_2; heavy_attack: action_heavy_2 @0.6; block: action_block |
| `action_light_2` 817-869 | kind="sweep"; start_input=nil; damage_window_start=0.385; damage_window_end=0.4666666666666667; total_time=1.5 | start_attack: action_start_3 @0.55; special_action: action_special_activate @0.6; block: action_block |
| `action_heavy_2` 870-936 | kind="sweep"; start_input=nil; damage_window_start=0.25; damage_window_end=0.3; total_time=1.5 | start_attack: action_start_3 @0.45; special_action: action_special_activate @0.45; block: action_block @0.4 |
| `action_start_3` 937-963 | kind="windup"; start_input=nil; total_time=2 | light_attack: action_light_3; heavy_attack: action_heavy_1 @0.575; block: action_block |
| `action_light_3` 964-1016 | kind="sweep"; start_input=nil; damage_window_start=0.4166666666666667; damage_window_end=0.48333333333333334; total_time=1.5 | start_attack: action_start_1 @0.46; special_action: action_special_activate @0.46; block: action_block |
| `action_start_1_special` 1017-1073 | kind="windup"; start_input="start_attack"; action_priority=2; total_time=2 | light_attack: action_light_1_special; heavy_attack: action_heavy_1_special @0.525; block: action_block |
| `action_light_1_special` 1074-1149 | kind="sweep"; start_input=nil; damage_window_start=0.13333333333333333; damage_window_end=0.175; total_time=1.5 | start_attack: action_start_2_special @0.375; special_action: action_special_deactivate @0.375; block: action_block |
| `action_heavy_1_special` 1150-1218 | kind="sweep"; start_input=nil; damage_window_start=0.2; damage_window_end=0.25; total_time=1.5 | start_attack: action_start_2_special @0.5; special_action: action_special_deactivate @0.55; block: action_block @0.45 |
| `action_start_2_special` 1219-1248 | kind="windup"; start_input=nil; total_time=2 | light_attack: action_light_2_special; heavy_attack: action_heavy_2_special @0.51; block: action_block |
| `action_light_2_special` 1249-1308 | kind="sweep"; start_input=nil; damage_window_start=0.425; damage_window_end=0.5; total_time=1.5 | start_attack: action_start_3_special @0.55; special_action: action_special_deactivate @0.6; block: action_block |
| `action_heavy_2_special` 1309-1368 | kind="sweep"; start_input=nil; damage_window_start=0.225; damage_window_end=0.2916666666666667; total_time=1.5 | start_attack: action_start_1_special @0.55; special_action: action_special_deactivate @0.6; block: action_block @0.45 |
| `action_start_3_special` 1369-1400 | kind="windup"; start_input=nil; action_priority=1; total_time=2 | light_attack: action_light_3_special; heavy_attack: action_heavy_1_special @0.525; block: action_block |
| `action_light_3_special` 1401-1459 | kind="sweep"; start_input=nil; damage_window_start=0.35; damage_window_end=0.425; total_time=1.5 | start_attack: action_start_4_special @0.55; special_action: action_special_deactivate @0.6; block: action_block |
| `action_start_4_special` 1460-1489 | kind="windup"; start_input=nil; action_priority=1; total_time=2 | light_attack: action_light_1_special; heavy_attack: action_heavy_2_special @0.51; block: action_block |
| `action_block` 1490-1536 | kind="block"; start_input="block"; total_time=math.huge | push: action_push |
| `action_push` 1537-1607 | kind="push"; start_input=nil; total_time=1 | push_follow_up: action_pushfollow_special @0.3 > action_pushfollow @0.3; block: action_block @0.3; start_attack: action_start_1_special @0.45 > action_start_1 @0.45; special_action: action_special_deactivate @0.45 > action_special_activate @0.45 |
| `action_pushfollow` 1608-1685 | kind="sweep"; start_input=nil; damage_window_start=0.425; damage_window_end=0.5083333333333333; total_time=1.5 | start_attack: action_start_pushfollow_combo @0.6; special_action: action_special_activate @0.6; block: action_block @0.55 |
| `action_start_pushfollow_combo` 1686-1713 | kind="windup"; start_input=nil; total_time=2 | light_attack: action_light_pushfollow_combo; heavy_attack: action_heavy_2 @0.6; block: action_block |
| `action_light_pushfollow_combo` 1714-1768 | kind="sweep"; start_input=nil; damage_window_start=0.35; damage_window_end=0.425; total_time=1.5 | start_attack: action_start_3 @0.55; special_action: action_special_activate @0.6; block: action_block |
| `action_pushfollow_special` 1769-1849 | kind="sweep"; start_input=nil; damage_window_start=0.3358333333333333; damage_window_end=0.38333333333333336; total_time=1.5 | start_attack: action_start_pushfollow_special_combo @0.6; special_action: action_special_deactivate @0.6; block: action_block @0.6 |
| `action_start_pushfollow_special_combo` 1850-1879 | kind="windup"; start_input=nil; total_time=2 | light_attack: action_light_pushfollow_special_combo; heavy_attack: action_heavy_2_special @0.51; block: action_block |
| `action_light_pushfollow_special_combo` 1880-1939 | kind="sweep"; start_input=nil; damage_window_start=0.325; damage_window_end=0.4083333333333333; total_time=1.5 | start_attack: action_start_3_special @0.45; special_action: action_special_deactivate @0.55; block: action_block |
| `action_special_activate_default_start` 1940-2001 | kind="toggle_special"; start_input="special_action"; activation_time=0.53; deactivation_time=0.53; total_time=0.575 | block: action_block @0.55; special_action_release: action_special_activate_default_end @0.54 |
| `action_special_activate_default_end` 2002-2010 | kind="dummy"; start_input=nil; total_time=0.005 | Native helper / no offensive continuation |
| `action_special_activate` 2011-2083 | kind="toggle_special_with_block"; start_input=nil; activation_time=0.45; deactivation_time=0.45; total_time=1 | block: action_block @0.525; start_attack: action_special_start_activate @0.525; special_action_release: action_special_end @0.99 |
| `action_special_start_activate` 2084-2110 | kind="windup"; start_input=nil; total_time=2 | light_attack: action_special_sweep_activate_light; heavy_attack: action_special_sweep_activate_heavy @0.25; block: action_block |
| `action_special_sweep_activate_light` 2111-2169 | kind="sweep"; start_input=nil; damage_window_start=0.275; damage_window_end=0.35; total_time=1.5 | start_attack: action_start_2_special @0.45; special_action: action_special_deactivate @0.45; block: action_block @0.4 |
| `action_special_sweep_activate_heavy` 2170-2228 | kind="sweep"; start_input=nil; damage_window_start=0.06666666666666667; damage_window_end=0.15; total_time=1.5 | start_attack: action_start_2_special @0.45; special_action: action_special_deactivate @0.45; block: action_block @0.4 |
| `action_special_deactivate` 2229-2304 | kind="toggle_special_with_block"; start_input=nil; activation_time=0.5; deactivation_time=0.5; total_time=1 | block: action_block @0.575; start_attack: action_special_start_deactivate @0.575; special_action_release: action_special_end @0.99 |
| `action_special_start_deactivate` 2305-2331 | kind="windup"; start_input=nil; total_time=2 | light_attack: action_special_sweep_deactivate_light; heavy_attack: action_special_sweep_deactivate_heavy @0.25; block: action_block |
| `action_special_sweep_deactivate_light` 2332-2388 | kind="sweep"; start_input=nil; damage_window_start=0.26666666666666666; damage_window_end=0.36666666666666664; total_time=1.5 | start_attack: action_start_3 @0.45; special_action: action_special_activate @0.45; block: action_block @0.4 |
| `action_special_sweep_deactivate_heavy` 2389-2445 | kind="sweep"; start_input=nil; damage_window_start=0.13333333333333333; damage_window_end=0.23333333333333334; total_time=1.5 | start_attack: action_start_3 @0.45; special_action: action_special_activate @0.45; block: action_block @0.4 |
| `action_special_end` 2446-2454 | kind="dummy"; start_input=nil; total_time=0.005 | Native helper / no offensive continuation |
| `action_inspect` 2455-2482 | kind="inspect"; start_input="inspect_start"; total_time=math.huge | inspect_alt_start: action_inspect_alt @0.75; inspect_3p_start: action_inspect_3p @0.75 |
| `action_inspect_alt` 2483-2505 | kind="inspect"; total_time=math.huge | inspect_alt_stop: action_inspect @1.1 |

`action_start_wield.action_condition_func` lines 438-452:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			if not condition_func_params then
				return true
			end

			local weapon_extension = condition_func_params.weapon_extension
			local last_sweep_action_t = weapon_extension.last_sweep_action_t
			local next_allowed_sweep_action_t = last_sweep_action_t + 0.5

			if next_allowed_sweep_action_t <= t then
				return true
			end

			return false
		end,
```

`action_start_wield.action_finish_func` lines 453-463:
```lua
action_finish_func = function (reason, data, condition_func_params, t)
			if not condition_func_params then
				return
			end

			local weapon_extension = condition_func_params.weapon_extension
			local weapon_action_component = condition_func_params.weapon_action_component
			local start_t = weapon_action_component.start_t

			weapon_extension.last_sweep_action_t = start_t
		end,
```

`action_light_wield.action_finish_func` lines 517-527:
```lua
action_finish_func = function (reason, data, condition_func_params, t)
			if not condition_func_params then
				return
			end

			local weapon_extension = condition_func_params.weapon_extension
			local weapon_action_component = condition_func_params.weapon_action_component
			local start_t = weapon_action_component.start_t

			weapon_extension.last_sweep_action_t = start_t
		end,
```

`action_light_wield` native armor hit mass table:
```lua
[armor_types.armored] = 1.15,
			[armor_types.resistant] = 1.15,
			[armor_types.super_armor] = 1.15,
```

`action_heavy_wield` native armor hit mass table:
```lua
[armor_types.armored] = 1.15,
			[armor_types.resistant] = 1.15,
			[armor_types.super_armor] = 1.15,
```

`action_start_1.action_condition_func` lines 643-657:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			if not condition_func_params then
				return true
			end

			local weapon_extension = condition_func_params.weapon_extension
			local last_sweep_action_t = weapon_extension.last_sweep_action_t
			local next_allowed_sweep_action_t = last_sweep_action_t + 0.5

			if next_allowed_sweep_action_t <= t then
				return true
			end

			return false
		end,
```

`action_start_1.action_finish_func` lines 658-668:
```lua
action_finish_func = function (reason, data, condition_func_params, t)
			if not condition_func_params then
				return
			end

			local weapon_extension = condition_func_params.weapon_extension
			local weapon_action_component = condition_func_params.weapon_action_component
			local start_t = weapon_action_component.start_t

			weapon_extension.last_sweep_action_t = start_t
		end,
```

`action_light_1.action_finish_func` lines 722-732:
```lua
action_finish_func = function (reason, data, condition_func_params, t)
			if not condition_func_params then
				return
			end

			local weapon_extension = condition_func_params.weapon_extension
			local weapon_action_component = condition_func_params.weapon_action_component
			local start_t = weapon_action_component.start_t

			weapon_extension.last_sweep_action_t = start_t
		end,
```

`action_light_1` native armor hit mass table:
```lua
[armor_types.armored] = 1.15,
			[armor_types.resistant] = 1.15,
			[armor_types.super_armor] = 1.15,
```

`action_heavy_1` native armor hit mass table:
```lua
[armor_types.armored] = 1.15,
			[armor_types.resistant] = 1.15,
			[armor_types.super_armor] = 1.15,
```

`action_light_2` native armor hit mass table:
```lua
[armor_types.armored] = 1.15,
			[armor_types.resistant] = 1.15,
			[armor_types.super_armor] = 1.15,
```

`action_heavy_2` native armor hit mass table:
```lua
[armor_types.armored] = 1.15,
			[armor_types.resistant] = 1.15,
			[armor_types.super_armor] = 1.15,
```

`action_light_3` native armor hit mass table:
```lua
[armor_types.armored] = 1.15,
			[armor_types.resistant] = 1.15,
			[armor_types.super_armor] = 1.15,
```

`action_start_1_special.action_condition_func` lines 1047-1061:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			if not condition_func_params then
				return true
			end

			local weapon_extension = condition_func_params.weapon_extension
			local last_sweep_action_t = weapon_extension.last_sweep_action_t
			local next_allowed_sweep_action_t = last_sweep_action_t + 0.5

			if next_allowed_sweep_action_t <= t and condition_func_params.inventory_slot_component.special_active then
				return true
			end

			return false
		end,
```

`action_start_1_special.action_finish_func` lines 1062-1072:
```lua
action_finish_func = function (reason, data, condition_func_params, t)
			if not condition_func_params then
				return
			end

			local weapon_extension = condition_func_params.weapon_extension
			local weapon_action_component = condition_func_params.weapon_action_component
			local start_t = weapon_action_component.start_t

			weapon_extension.last_sweep_action_t = start_t
		end,
```

`action_light_1_special.action_condition_func` lines 1135-1137:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			return condition_func_params.inventory_slot_component.special_active
		end,
```

`action_light_1_special.action_finish_func` lines 1138-1148:
```lua
action_finish_func = function (reason, data, condition_func_params, t)
			if not condition_func_params then
				return
			end

			local weapon_extension = condition_func_params.weapon_extension
			local weapon_action_component = condition_func_params.weapon_action_component
			local start_t = weapon_action_component.start_t

			weapon_extension.last_sweep_action_t = start_t
		end,
```

`action_light_1_special` native armor hit mass table:
```lua
[armor_types.unarmored] = 1.75,
			[armor_types.berserker] = 1.75,
			[armor_types.disgustingly_resilient] = 1.75,
```

`action_heavy_1_special.action_condition_func` lines 1215-1217:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			return condition_func_params.inventory_slot_component.special_active
		end,
```

`action_heavy_1_special` native armor hit mass table:
```lua
[armor_types.unarmored] = 1.75,
			[armor_types.berserker] = 1.75,
			[armor_types.disgustingly_resilient] = 1.75,
```

`action_start_2_special.action_condition_func` lines 1245-1247:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			return condition_func_params.inventory_slot_component.special_active
		end,
```

`action_light_2_special.action_condition_func` lines 1305-1307:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			return condition_func_params.inventory_slot_component.special_active
		end,
```

`action_light_2_special` native armor hit mass table:
```lua
[armor_types.unarmored] = 1.75,
			[armor_types.berserker] = 1.75,
			[armor_types.disgustingly_resilient] = 1.75,
```

`action_heavy_2_special.action_condition_func` lines 1365-1367:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			return condition_func_params.inventory_slot_component.special_active
		end,
```

`action_heavy_2_special` native armor hit mass table:
```lua
[armor_types.unarmored] = 1.75,
			[armor_types.berserker] = 1.75,
			[armor_types.disgustingly_resilient] = 1.75,
```

`action_start_3_special.action_condition_func` lines 1397-1399:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			return condition_func_params.inventory_slot_component.special_active
		end,
```

`action_light_3_special.action_condition_func` lines 1456-1458:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			return condition_func_params.inventory_slot_component.special_active
		end,
```

`action_light_3_special` native armor hit mass table:
```lua
[armor_types.unarmored] = 1.75,
			[armor_types.berserker] = 1.75,
			[armor_types.disgustingly_resilient] = 1.75,
```

`action_start_4_special.action_condition_func` lines 1486-1488:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			return condition_func_params.inventory_slot_component.special_active
		end,
```

`action_pushfollow` native armor hit mass table:
```lua
[armor_types.armored] = 1.15,
			[armor_types.resistant] = 1.15,
			[armor_types.super_armor] = 1.15,
```

`action_light_pushfollow_combo` native armor hit mass table:
```lua
[armor_types.armored] = 1.15,
			[armor_types.resistant] = 1.15,
			[armor_types.super_armor] = 1.15,
```

`action_pushfollow_special.action_condition_func` lines 1846-1848:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			return condition_func_params.inventory_slot_component.special_active
		end,
```

`action_pushfollow_special` native armor hit mass table:
```lua
[armor_types.unarmored] = 1.75,
			[armor_types.berserker] = 1.75,
			[armor_types.disgustingly_resilient] = 1.75,
```

`action_start_pushfollow_special_combo.action_condition_func` lines 1876-1878:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			return condition_func_params.inventory_slot_component.special_active
		end,
```

`action_light_pushfollow_special_combo.action_condition_func` lines 1936-1938:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			return condition_func_params.inventory_slot_component.special_active
		end,
```

`action_light_pushfollow_special_combo` native armor hit mass table:
```lua
[armor_types.unarmored] = 1.75,
			[armor_types.berserker] = 1.75,
			[armor_types.disgustingly_resilient] = 1.75,
```

`action_special_sweep_activate_light` native armor hit mass table:
```lua
[armor_types.unarmored] = 1.75,
			[armor_types.berserker] = 1.75,
			[armor_types.disgustingly_resilient] = 1.75,
```

`action_special_sweep_activate_heavy` native armor hit mass table:
```lua
[armor_types.unarmored] = 1.75,
			[armor_types.berserker] = 1.75,
			[armor_types.disgustingly_resilient] = 1.75,
```

`action_special_deactivate.action_condition_func` lines 2301-2303:
```lua
action_condition_func = function (action_settings, condition_func_params, used_input, t, time_in_action)
			return condition_func_params.inventory_slot_component.special_active
		end,
```

`action_special_sweep_deactivate_light` native armor hit mass table:
```lua
[armor_types.armored] = 1.15,
			[armor_types.resistant] = 1.15,
			[armor_types.super_armor] = 1.15,
```

`action_special_sweep_deactivate_heavy` native armor hit mass table:
```lua
[armor_types.armored] = 1.15,
			[armor_types.resistant] = 1.15,
			[armor_types.super_armor] = 1.15,
```

#### Exact field mappings

| Field | Existing scenario | Proof disposition |
|---|---|---|
| neutral_root | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| native_light | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_light` | EXACT_CURRENT_CASE_REQUIRED |
| native_heavy | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_heavy` | EXACT_CURRENT_CASE_REQUIRED |
| hold_release | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_hold_release` | EXACT_CURRENT_CASE_REQUIRED |
| damage_window | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| chain | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_continuous` | EXACT_CURRENT_CASE_REQUIRED |
| natural_completion | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_natural_completion` | EXACT_CURRENT_CASE_REQUIRED |
| guard | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_terminal | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| guard_exit | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_guard` | EXACT_CURRENT_CASE_REQUIRED |
| existing_commitment | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_existing_commitment` | EXACT_CURRENT_CASE_REQUIRED |
| special_activation | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_special_activation` | EXACT_CURRENT_CASE_REQUIRED |
| powered_lane | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_powered_lane` | EXACT_CURRENT_CASE_REQUIRED |
| push | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_push` | EXACT_CURRENT_CASE_REQUIRED |
| push_followup | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_push_followup` | EXACT_CURRENT_CASE_REQUIRED |
| target_change | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_target_change` | EXACT_CURRENT_CASE_REQUIRED |
| side_target | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_side_target` | EXACT_CURRENT_CASE_REQUIRED |
| rear_target | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_rear_target` | EXACT_CURRENT_CASE_REQUIRED |
| reach_rejection | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_reach_rejection` | EXACT_CURRENT_CASE_REQUIRED |
| manual_lmb_priority | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_manual_lmb_priority` | EXACT_CURRENT_CASE_REQUIRED |
| manual_rmb | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_manual_rmb` | EXACT_CURRENT_CASE_REQUIRED |
| manual_takeover | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_manual_takeover` | EXACT_CURRENT_CASE_REQUIRED |
| weapon_switch | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_equipment` | EXACT_CURRENT_CASE_REQUIRED |
| trigger_disable | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_trigger_disable` | EXACT_CURRENT_CASE_REQUIRED |
| cache | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_cache` | EXACT_CURRENT_CASE_REQUIRED |
| budget_stop | `native_matrix_melee_transonic_sword_transonic_knife_p1_m1_budget` | EXACT_CURRENT_CASE_REQUIRED |

## 4. Implementation queue delta

10 extensions to existing units; 1 new independently completable production projection unit and 1 batch acceptance unit. Apply prior P0 first; use latest actual code before each edit, and do not reset repository. Extensions are precise additions, not replacements.


### Extend `MELEE01-STICKY-ADMISSION`

Additional identities: `powermaul_p1_m1`, `powermaul_p1_m2`, `saw_p1_m1`.

Required changes:
- Use current native action_sweep_component.is_sticky and snapshotted special variant to select correct hit_stickyness_settings. Both P1 shock specials always_sticky for 1 s; Saw normal/AP heavy and heavy push combo always_sticky .425. Native ActionHandler._check_new_actions calls running_action:allow_chain_actions before _check_chain_actions; generic chain_time test alone is insufficient. Sticky start exits damage window before actual attachment ends.
- Extend the existing shared live admission check, not the native table. Deny only automated offensive continuation while native disallow_chain_actions is true; preserve lawful native emergency/manual dodge/block/unwield and actual action finish. Saw explicitly allows dodging with .35 stamina drain, not an automation veto or extra drain. Unknown native state is not a positive offensive admission.

Exact files / functions:
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua` - native_admission146:500-556
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeChainRouting.lua` - native_route_search146:343-419
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua` - live native admission:415-461
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - shock_direct_post137:279-338
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua` - update_plan:30-323

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start:258-273; finish:403-430; allow_chain_actions:464-476; _start_hit_stickyness:584-640; _can_start_stickyness:666-714; _update_hit_stickyness:720-877; _exit_damage_window:932-946; _process_hit:1121-1127,1330-1397
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/sweep_stickyness.lua` - num_damage_instances_this_frame:41-77
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p1_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p1_m2.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/saws/saw_p1_m1.lua` - mark-specific exact native actions/callbacks in inventory record

Caller changes:
- Use same live guard at root, continuation and final executor; retain shock direct transaction through native sticky retirement. Replan only from fresh native action/generation.

State invariants:
- No synthetic input stealing manual/defense; no chained attack before actual native unlock; no fake terminal at damage-window exit.

Development completion:
- Both P1 marks and both Saw heavy lanes share exact native live predicate; no independent timer or second owner.

Future acceptance:
- Native sticky start/end, early death/abort, dodge and guard, physical takeover; missing or replaced action component fails closed.

Dependencies: C01-HOLD, C02-CONTEXT.

### Extend `MELEE01-CONTACT-FORECAST`

Additional identities: `powermaul_p1_m1`, `powermaul_p1_m2`, `powermaul_p2_m1`, `saw_p1_m1`.

Required changes:
- Extend existing bounded contact forecast to P1 initial power30 profile plus five native conditional sticky tick instances and per-tick power_maul_sticky_tick; use actual native settings/scale and tick order, distinguish first contact and actual chain-unlock time. Model shield exclusion, abort, alive/target continuation, no guaranteed five hits.
- Saw adds one rip instance using normal/AP sticky table at actual snapshot; observed live coating determines native proc at event time (not only profile snapshot). Preserve sticky dodge cost and early break.
- P2 has four transient activate_special_during_sweep actions; no sticky assumption. Native primer target buff only on actual living server on_hit with live active slot; value observed electrocuted versus not, separate certain profile damage from estimated control, do not fabricate randomized interval hits.

Exact files / functions:
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua` - legal_root_probe_next22:146-234; chain_entries:268-285; profile_features:307-335
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua` - combo_edge_time18:254-298; decision_edges:392-521; normal_moveset_entries:586-652; moveset_signature / runtime_moveset_signature:653-712
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua` - native_root_windup146:419-442; native_root_edges146:446-499; native_admission146:500-556; native_condition146:622-628
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - decision_plan:78-220; build_plan:509-756
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - measure_target:188-303; project:304-398; eligible:399-405; choose:772-1399
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - special_behavior:51-125; action_features:128-208; estimate_action_damage:354+
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialResourcePolicy.lua` - direct_primer_special_marginal:52-116
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - activation_marginal:190-315

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start:258-273; finish:403-430; allow_chain_actions:464-476; _start_hit_stickyness:584-640; _can_start_stickyness:666-714; _update_hit_stickyness:720-877; _exit_damage_window:932-946; _process_hit:1121-1127,1330-1397
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/sweep_stickyness.lua` - num_damage_instances_this_frame:41-77
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua` - P2 shock and primer:619-792; power_maul_sticky_tick:793-814; Saw coating callbacks:1867-1951
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p1_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p1_m2.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p2_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/saws/saw_p1_m1.lua` - mark-specific exact native actions/callbacks in inventory record

Caller changes:
- Engine.project uses existing damage estimator with exact selected damage profile/power and conditional timing; pass scalar staged outcomes and native lock time to Engine.choose; compare same frontier in direct_primer_special_marginal and direct special comparator. Keep bounded work under S03-BUDGET.

State invariants:
- No predicted tick is receipt; no overkill beyond living target or invented buff stacks; first contact remains separate; no bypass of existing safe admission.

Development completion:
- All three actual native effect families represented individually with correct time and profile; ordinary vs special compares effective damage/control and real occupancy; native fallback preserved on unknown.

Future acceptance:
- P1 five potential ticks, interruption/early death; Saw rip both modes, crit and no shield proc; P2 exact four actions and basic/extra observed buff; external native hit evidence.

Dependencies: MELEE01-STICKY-ADMISSION, M01-POWER, S03-BUDGET.

### Extend `MELEE01-SNAPSHOT`

Additional identities: `powermaul_2h_p1_m1`, `powermaul_2h_p1_m2`, `powermaul_p2_m1`, `powermaul_p3_m1`, `powersword_p1_m1`, `powersword_p1_m2`.

Required changes:
- Keep two distinct quantities in existing beam state: projected live slot special_active and action-start snapshot of damage variant. Determine future action-start from actual chain/scale, not state.elapsed+impact. Use fixed-clock native special_active_start_t and observed charge/activation count; current build_plan has expiry only when contact count present, and choose979-982 checks at impact. Retain prior batch state transition additions.
- PowerSword M1/M2: class process_hit refreshes only living contact, on_exit_damage_window increments on hit OR aborted and refreshes expiry if slot live; expiry can occur after action start but before impact. Keep base+actual buff-used. Do not credit counter or refresh before actual terminal in forecast.
- Powermaul2h M1/M2: powered sweep damage uses snapshot; class process_hit checks live active, explosion only qualifying hit, activation retires with actual hit count at window exit/finish. M2 activation debit and refill handled by existing cooldown owner, separate from hit effect.
- P2 shock has transient native activate_special_during_sweep, active at start and cleared at finish; preserve per-action special profile and live target primer, no persistent resource.
- Arc preserves floor(charge/5), threshold and existing cost flag. Separate active sweep debit (hit count>0 at native damage-window exit) from shout debit at native _start_shout even no target; no debit before real dispatch in execution; speculative miss/abort branch never authorizes another powered contact.

Exact files / functions:
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - native_manual_special_off18 / persistent_mode_after_action18:6-18; native_contact_activations:20-49; runtime_special_state:249-276
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:517-621; decision_plan:114
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - choose:975-989,1043-1076
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - activation_marginal:190-315
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; special_post_policy:360-560
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua` - combo_edge_time18:254-298

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/weapon_special.lua` - update_active:7-27
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/player_unit_weapon_extension.lua` - set_wielded_weapon_weapon_special_active:1149-1246
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - native special_active_at_start:324-326
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start:258-273; finish:403-430; _exit_damage_window:932-946; snapshot-dependent hit profiles:1318-1344
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_explode_on_impact.lua` - fixed_update:40-44; process_hit:51-87; on_special_activation:93-100; on_sweep_action_finish / on_exit_damage_window:110-124
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_explode_on_impact_cooldown.lua` - init:18-40; fixed_update:46-62; process_hit:69-104; on_special_activation:110-120; on_sweep_action_finish / on_exit_damage_window:130-144
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_weapon_explosion_templates.lua` - human_powermaul_activated_impact:221-265; human_heavy_powermaul_activated_impact:266-310; human_powermaul_activated_impact_m2:311-355
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_activate_special.lua` - fixed_update:39-62
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_deactivate_after_num_activations.lua` - fixed_update:25-28; process_hit:53-57; on_exit_damage_window:63-76
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_hit_charges.lua` - fixed_update:27-44; on_sweep_action_finish:57-72; on_weapon_shout_action_finish:73-82; process_hit:83-104; on_exit_damage_window:109-123
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_weapon_shout.lua` - init:15-45; start:46-70; fixed_update:71-97; finish:98-120; _start_shout:121-162; _update_shout:163-199; _collect_targets:200-281
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_shout_templates.lua` - powermaul_p3_pushfollow:30-41
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - chain setup:111-119; actual chain guard:1456+
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_activate_toggle.lua` - fixed_update:29-50; activation/deactivation and sweep callbacks:51-102
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special.lua` - start:18-38; fixed_update:40-52; finish:54-62
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special_with_block.lua` - start / fixed_update / finish:16-46
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls_2h/powermaul_2h_p1_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls_2h/powermaul_2h_p1_m2.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p2_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p3_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_swords/powersword_p1_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_swords/powersword_p1_m2.lua` - mark-specific exact native actions/callbacks in inventory record

Caller changes:
- build_plan supplies exact current native state and per-class scalar contract; decision_plan forwards it unchanged; Engine.choose uses action-specific start/terminal timing, not a generic decrement at first impact. Preserve receipt and live executor gate in SpecialPostState.

State invariants:
- Action snapshot is not live slot proof; forecasts never mutate native slot or receipt; stale/unknown generation fails closed; no target-based reset; same finite capacity, native debit and actual missed/aborted semantics.

Development completion:
- Both PowerSword variants, both mauls, P2 direct transient and Arc mapped to their actual callback transitions; no separate resource planner.

Future acceptance:
- Start-before-expiry/impact-after-expiry; live flag difference, aborted/missed/hit, real multi-count buff, Arc empty shout, exact resource/terminal and manual/guard transitions.

Dependencies: M01-POWER, MELEE01-CONTACT-FORECAST.

### Extend `MELEE01-ORDERED-BRANCH`

Additional identities: `ogryn_pickaxe_2h_p1_m3`, `powermaul_2h_p1_m2`, `powermaul_p1_m1`, `powermaul_p1_m2`, `powermaul_p2_m1`, `powermaul_p3_m1`, `saw_p1_m1`, `transonic_sword_transonic_knife_p1_m1`.

Required changes:
- Keep native ordered alternatives in decision_edges grouped by raw action input and intermediate windup. Native idle chooses highest valid priority; chain chooses first valid, not score-max over impossible siblings. In future roots only project source-supported predicates from current bounded state; do not call live native callbacks with fabricated ScriptUnit components. Live native admission remains authoritative.
- Pickaxe M3 and Crusher M2 slide priority2 iff native movement_state_component.method==sliding, ordinary priority1 fallback. Unknown future movement => do not promise slide route.
- P1/P2 Shock and Saw return-left gate last_sweep_action_t+.55, updated from native action start in finish callbacks; combined Transonic ordinary/wield/active gate .5. Project prior action start timestamps only for those callbacks. No universal cooldown.
- Arc push_follow_up selects powered weapon_shout first iff projected mode active, otherwise ordinary sweep. Native charge cost and live slot validity are separate.
- Combined Transonic: wield first active windup then ordinary fallback; neutral priority2 conditional active vs priority1 normal; preserve conditional deactivate/activate chains, explicit transition L/H and raw cancel/hold. Never enumerate both modes as simultaneously legal; mode-specific frontier/cache keyed by actual slot and graph generation.

Exact files / functions:
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua` - legal_root_probe_next22:146-234; chain_entries:268-285; profile_features:307-335
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua` - combo_edge_time18:254-298; decision_edges:392-521; normal_moveset_entries:586-652; moveset_signature / runtime_moveset_signature:653-712
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua` - native_root_windup146:419-442; native_root_edges146:446-499; native_admission146:500-556; native_condition146:622-628
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - decision_plan:78-220; build_plan:509-756
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - measure_target:188-303; project:304-398; eligible:399-405; choose:772-1399
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - transonic_alternate_entries:316-334; transonic_runtime_mode:336-346; transonic_desired_mode:348-362; transonic_edge_matches_transition:364-378; mode_switch_context_bonus:380-449
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua` - normal_moveset_entries:586-652; runtime_moveset_signature:666-712; entries_frontier_snapshot:713-747

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/foundation/utilities/table.lua` - _table_clone:38-54; table.add_missing:263+; table.clone later fallback/override:1663+
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_input_hierarchy.lua` - update_hierarchy_entry:5-26
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/base_template_settings.lua` - generate_unwield_action:110-133; standard native actions:161-320; generate_action_overrides:323-339; generate_wield_chain_actions:341-376; effective generate_inspect_action:401-422; generate_inspect_3p_action:424-459
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/default_melee_action_input_setup.lua` - action_inputs and hierarchy:5-245
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - _finish_action:214-247; native start and snapshot:266-326; _check_chain_actions:762-845; _validate_chain_action / _validate_single_chain_action:846-909; _valid_action_from_action_input:910-934; _check_new_actions:976-1002
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_weapon_shout.lua` - start and actual dispatch:46-97,121-162
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_pickaxes_2h/ogryn_pickaxe_2h_p1_m3.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls_2h/powermaul_2h_p1_m2.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p1_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p1_m2.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p2_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p3_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/saws/saw_p1_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/transonic_sword_transonic_knife/transonic_sword_transonic_knife_p1_m1.lua` - mark-specific exact native actions/callbacks in inventory record

Caller changes:
- decision_edges/normal_moveset_entries/entries_frontier_snapshot retain predicate/ordered group; decision_plan API edges and Engine.choose resolve projected groups at branch time; final native_admission146 validates exact legal edge. All root/frontier callers use same representation; no duplicate graph.

State invariants:
- No invented future movement or buff evidence; exact native priority and first-valid; no side effects on native conditions; when unresolved, conservative stop/replan; maintain shared budget.

Development completion:
- Every named mark retains individual graph and native timing; paired stance graph no mixed-mode suffix inference.

Future acceptance:
- Slide true/false, .55/.5 callback boundary with native timestamps, active/inactive pushfollow and paired wield mode, interrupted conditional transition and real final gate.

Dependencies: MELEE01-SNAPSHOT, MELEE01-CONTACT-FORECAST, S03-BUDGET.

### Extend `MELEE02-DIRECT-COMPARISON`

Additional identities: `ogryn_pickaxe_2h_p1_m3`, `powermaul_p1_m1`, `powermaul_p1_m2`, `powermaul_p2_m1`, `transonic_knife_p1_m1`.

Required changes:
- Use existing Engine.choose/chain_tactical_candidate146 and existing direct owner to compare directly damaging special plus native legal continuation on same frontier as ordinary L/H, not special-only first-hit bonus. Admit only direct damage action classification; do not add setup/guard/utility to offensive beam.
- Pickaxe M3 hook -> cool L5/H3 at native .72/.73, native single debuff application as conditional forecast. Knife jab -> same heavy_jab_combo via L/H at distinct timing, not two contacts.
- Shock P1 use staged sticky damage/lock from MELEE01-CONTACT-FORECAST and existing shock_direct_post137; P2 use actual four transient sweeps and conditional primer effect, preserve existing direct_primer_special_marginal/rearm and target safety. No charge or permanent stance added.

Exact files / functions:
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua` - legal_root_probe_next22:146-234; chain_entries:268-285; profile_features:307-335
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua` - combo_edge_time18:254-298; decision_edges:392-521; normal_moveset_entries:586-652; moveset_signature / runtime_moveset_signature:653-712
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua` - native_root_windup146:419-442; native_root_edges146:446-499; native_admission146:500-556; native_condition146:622-628
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - decision_plan:78-220; build_plan:509-756
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - measure_target:188-303; project:304-398; eligible:399-405; choose:772-1399
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - special_behavior:51-125; action_features:128-208; estimate_action_damage:354+
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua` - preferred_special_edge:6-125; search:158-360
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeChainRouting.lua` - native_route_search146:343-419; chain_tactical_candidate146:1192-1290
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua` - direct_special_penalty:6-35
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua` - special_input:274-515
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; direct_post146:182-276; shock_direct_post137:279-338; special_post_policy:360+
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponExceptions.lua` - native_special_class146:46-74
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialResourcePolicy.lua` - direct_primer_special_marginal:52-116

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start:258-273; finish:403-430; allow_chain_actions:464-476; _start_hit_stickyness:584-640; _can_start_stickyness:666-714; _update_hit_stickyness:720-877; _exit_damage_window:932-946; _process_hit:1121-1127,1330-1397
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/sweep_stickyness.lua` - num_damage_instances_this_frame:41-77
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua` - pickaxe debuff:815-830; P2 primer:649-792
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_pickaxes_2h/ogryn_pickaxe_2h_p1_m3.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p1_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p1_m2.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p2_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/transonic_knife/transonic_knife_p1_m1.lua` - mark-specific exact native actions/callbacks in inventory record

Caller changes:
- Pass bounded native direct edge and exact successor to existing decision comparator; keep same final special_input / direct_post146 / shock_direct_post137 ownership and legal admission. Use existing target/damage snapshot and shared budget.

State invariants:
- One input writer; no speculative hit/debuff receipt; direct attack must win useful legal comparison; protection/manual always wins; no spend of absent resource.

Development completion:
- All five direct marks compared with ordinary attack using same horizon and actual legal chain. Existing special policies not replaced.

Future acceptance:
- Lethal ordinary vs meaningful special, nonlethal/control, exact successor timing, native hit/miss/interrupt, wrong slot or target and manual input.

Dependencies: MELEE01-CONTACT-FORECAST, MELEE01-ORDERED-BRANCH.

### Extend `MELEE03-IMPACT-EFFECT`

Additional identities: `powermaul_2h_p1_m1`, `powermaul_2h_p1_m2`.

Required changes:
- Extend class-level resolver to WeaponSpecialExplodeOnImpact and WeaponSpecialExplodeOnImpactCooldown. Native process_hit reads action_settings.weapon_special_tweak_data OR template tweak, not Action.explosion_template. M1 two heavies override to human_heavy_powermaul_activated_impact, ordinary uses human_powermaul_activated_impact; M2 uses human_powermaul_activated_impact_m2. Read current actual registered/tweaked effect data and valid bounded target snapshot.
- Represent live-slot gate, living first qualifying num_hit_enemies==1 and one keyword-gated armor extra per activation. Separate blast center and current bounded nearby cohort; uncertain radius/power/LOS/armor remains bounded opportunity, not guaranteed damage. Respect native explosion profile/range interpolation and do not duplicate initial melee hit or existing action explosion.
- Activation comparison must use actual legal post-activation successor and effect, not merely same ordinary profile with powered flag. Use M1 left vs M2 third windup; finite M2 cost through M01-COOLDOWN, no charge imposed on M1.

Exact files / functions:
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - native_manual_special_off18 / persistent_mode_after_action18:6-18; native_contact_activations:20-49; runtime_special_state:249-276
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:517-621; decision_plan:114
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - choose:975-989,1043-1076
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - activation_marginal:190-315
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; special_post_policy:360-560
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - project:304-398
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - action_features:128-208; estimate_action_damage:354+

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_explode_on_impact.lua` - fixed_update:40-44; process_hit:51-87; on_special_activation:93-100; on_sweep_action_finish / on_exit_damage_window:110-124
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_explode_on_impact_cooldown.lua` - init:18-40; fixed_update:46-62; process_hit:69-104; on_special_activation:110-120; on_sweep_action_finish / on_exit_damage_window:130-144
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_weapon_explosion_templates.lua` - human_powermaul_activated_impact:221-265; human_heavy_powermaul_activated_impact:266-310; human_powermaul_activated_impact_m2:311-355
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_activate_special.lua` - fixed_update:39-62
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/weapon_special.lua` - update_active:7-27
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/player_unit_weapon_extension.lua` - set_wielded_weapon_weapon_special_active:1149-1246
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - native special_active_at_start:324-326
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start:258-273; finish:403-430; _exit_damage_window:932-946; snapshot-dependent hit profiles:1318-1344
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls_2h/powermaul_2h_p1_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls_2h/powermaul_2h_p1_m2.lua` - mark-specific exact native actions/callbacks in inventory record

Caller changes:
- Extend activation_marginal and Engine.project shared effect forecast; pass exact action/tweak and observed native slot/buff context, preserve executor and native class receipt.

State invariants:
- Native effect owner alone executes explosions; count first and optional extra only once; no assumed current hit, no duplicate damage, no synthetic resource credit.

Development completion:
- M1 light vs both heavy overrides and M2 base effect valued with correct current slot state; no extra owner or unconditional blast.

Future acceptance:
- Native first hit, armor extra keyword on/off, blast radius/profile actual witness, miss/expiry/interrupt, ordinary alternative and same-slot debit.

Dependencies: MELEE01-SNAPSHOT, M01-COOLDOWN.

### Extend `M01-COOLDOWN`

Additional identities: `powermaul_2h_p1_m2`.

Required changes:
- Existing Crusher exact source is stronger than generic activation. Preserve is_crusher135, crusher_special_ready135 and special_post_policy518-525. Native one charge and cost1, refill schedule t+active_duration4+cooldown8, actual live fixed_update readback even unwielded. Do not implement countdown as proof of regained charge. Distinguish forecasted availability from actual charge admission; activation spends once, miss/expired effect does not refund.

Exact files / functions:
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - native_manual_special_off18 / persistent_mode_after_action18:6-18; native_contact_activations:20-49; runtime_special_state:249-276
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:517-621; decision_plan:114
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - choose:975-989,1043-1076
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - activation_marginal:190-315
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; special_post_policy:360-560
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - is_crusher135:24-27; crusher_special_ready135:55-70; exact ACK:518-525
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua` - crusher preflight:274-291

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_explode_on_impact.lua` - fixed_update:40-44; process_hit:51-87; on_special_activation:93-100; on_sweep_action_finish / on_exit_damage_window:110-124
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_explode_on_impact_cooldown.lua` - init:18-40; fixed_update:46-62; process_hit:69-104; on_special_activation:110-120; on_sweep_action_finish / on_exit_damage_window:130-144
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_weapon_explosion_templates.lua` - human_powermaul_activated_impact:221-265; human_heavy_powermaul_activated_impact:266-310; human_powermaul_activated_impact_m2:311-355
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_activate_special.lua` - fixed_update:39-62
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/weapon_special.lua` - update_active:7-27
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/player_unit_weapon_extension.lua` - set_wielded_weapon_weapon_special_active:1149-1246
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - native special_active_at_start:324-326
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start:258-273; finish:403-430; _exit_damage_window:932-946; snapshot-dependent hit profiles:1318-1344
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls_2h/powermaul_2h_p1_m2.lua` - mark-specific exact native actions/callbacks in inventory record

Caller changes:
- Use existing build_plan/activation_marginal resource opportunity and exact ACK; future projected refill remains hypothetical until native readback, no new input path.

State invariants:
- No activation if active, wrong context, manual RMB, or missing actual charge; no double debit or early refund; native owner remains sole counter.

Development completion:
- One native cooldown state per actual slot, not generic timer; previous Ogryn Power Maul extension retained.

Future acceptance:
- One->zero actual activation, missed effect/expire, no refund, exact re-wield and native refill timing, same action/context.

Dependencies: M01-POWER, C01-HOLD, C02-CONTEXT.

### Extend `MELEE02-CROWBAR-MODE`

Additional identities: `saw_p1_m1`, `transonic_sword_transonic_knife_p1_m1`.

Required changes:
- Extend existing persistent mode projection rather than competing toggle controller. Saw: special_behavior51-71 currently classifies active toggle as utility, activation_marginal only immediate profiles; allow both directions only if native legal and evaluated advantage after actual .85/1.3 cost. Compare ordinary/AP profiles plus native coating effects against current buff stack and expiry, correct slot state at proc, preserve no target-reset and manual-only native off reason.
- Paired Transonic: transonic_runtime_mode336-346 must read current known slot bool (false Slayer/true Dueller) scoped to exact slot/template/action generation; unknown => no automatic transition, not graph-suffix guess. decision_plan114 must not overwrite live mode with scoring_special_active=false. Use distinct context field for damage variant versus slot mode, existing runtime_special_active retained.
- Replace transonic_alternate_entries316-334 suffix matching with source-conditioned graph traversal using actual projected opposite slot bit. In mode_switch_context_bonus380-449 compare legal current and alternate roots and explicit transition L/H branches, exact native timing and block window; cache key includes actual mode, slot/action graph and relevant native timing. Keep existing stance scene preferences and cost vetoes.
- transonic_edge_matches_transition364-378 distinguish explicit activate/deactivate actions by actual native condition and pre_active; action_special_activate_default_start is a bidirectional generic toggle despite name. For note_special_injected record pre_active and desired direction. special_post_policy460-503 require tx.native_seen146, same actual start/context/slot/template generation and expected observed slot flip before stance18:ack or useful_state; no graph_changed-only or pre-native ACK. Saw same toggle native ACK, not solely changed graph. Keep real block/cancel/release and manual priority.

Exact files / functions:
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - transonic_alternate_entries:316-334; transonic_runtime_mode:336-346; transonic_desired_mode:348-362; transonic_edge_matches_transition:364-378; mode_switch_context_bonus:380-449
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua` - normal_moveset_entries:586-652; runtime_moveset_signature:666-712; entries_frontier_snapshot:713-747
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; mode_toggle ACK:460-503; final ACK:526+
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - decision_plan:114; build_plan:551-621
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - native_manual_special_off18 / persistent_mode_after_action18:6-18; native_contact_activations:20-49; runtime_special_state:249-276
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:517-621; decision_plan:114
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - choose:975-989,1043-1076
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - activation_marginal:190-315
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; special_post_policy:360-560
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua` - preferred_special_edge:6-125
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua` - special input ownership:274-515

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_activate_toggle.lua` - fixed_update:29-50; activation/deactivation and sweep callbacks:51-102
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special.lua` - start:18-38; fixed_update:40-52; finish:54-62
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special_with_block.lua` - start / fixed_update / finish:16-46
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua` - Saw native coating callbacks and caps:398-412,1493-1523,1867-1951
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/saws/saw_p1_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/transonic_sword_transonic_knife/transonic_sword_transonic_knife_p1_m1.lua` - mark-specific exact native actions/callbacks in inventory record

Caller changes:
- build_plan passes live mode through decision_plan, native graph, mode_switch_context_bonus, preferred_special_edge and special post owner; no unrelated suffix-cache state. Use existing stance18 only after exact ACK; extend MELEE01-ORDERED-BRANCH graph traversal.

State invariants:
- No toggle on target replacement, no global reset; one owner, one expected state transition; no ACK for graph alone, manual buff, unrelated slot or stale context; native manual_toggle reason preserved.

Development completion:
- Saw bidirectional source-supported comparison and paired explicit mode/transition paths; previous Crowbar work retained; native slot flag governs current mode and post receipt.

Future acceptance:
- Both directions and interruption; inactive mixed graph, generic toggle off despite activate name; explicit transition L/H, buff/stack caps, native same-context readback, actual manual override, no repeat while pending.

Dependencies: MELEE01-ORDERED-BRANCH, MELEE01-CONTACT-FORECAST.

### Extend `MELEE02-HIT-MASS`

Additional identities: `transonic_sword_transonic_knife_p1_m1`.

Required changes:
- Use existing action-specific hit mass correction from MELEE02. Paired Transonic contains 20 action_armor_hit_mass_mod tables across ordinary/active/transition/wield/pushfollow sweeps at lines508,576,713,780,860,927,1007,1126,1206,1296,1356,1447,1676,1759,1837,1927,2160,2219,2379,2436. Native ActionSweep._process_hit multiplies each actual target mass by action-specific armor modifier before accumulating; no family-wide scalar or mode label substituted. The per-action maps are in delta. Preserve native armor, weakspot, crit and abort gates.

Exact files / functions:
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - measure_target:188-303; project:304-398
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - action_features:128-208; estimate_action_damage:354+

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - _calculate_max_hit_mass:328-357; _current_max_hit_mass:1318-1324; _process_hit:1330-1397
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/attack/hit_mass.lua` - target_hit_mass:12-59
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/transonic_sword_transonic_knife/transonic_sword_transonic_knife_p1_m1.lua` - mark-specific exact native actions/callbacks in inventory record

Caller changes:
- Existing per-target frontier calls shared native hit mass evaluator with exact selected action and armor, projected remaining mass in order; mode comparison uses same evaluator.

State invariants:
- Do not award uncertain later cleave; actual hit order and mode-specific table retained, no duplicate target credit, no synthetic native hit.

Development completion:
- All 20 native maps accounted for through shared existing extension; unlisted armor modifier defaults to native 1.

Future acceptance:
- Compare ordinary/active/transition sweeps against mixed armor cohorts, actual hit ordering and mass exhaustion, crit/weakspot evidence; preserve bounded geometry.

Dependencies: MELEE02-CROWBAR-MODE.

### Extend `M01-POWER`

Additional identities: `powermaul_2h_p1_m1`, `powermaul_2h_p1_m2`, `powersword_p1_m1`, `powersword_p1_m2`, `powermaul_p2_m1`, `powermaul_p3_m1`, `saw_p1_m1`, `transonic_sword_transonic_knife_p1_m1`.

Required changes:
- Register the exact class/action-specific additions above under existing umbrella. M1/M2 2h maul explosion and finite M2 cooldown, original P1 count PowerSword, transient P2 shock, Arc actual shout dispatch, persistent Saw and combined Transonic are different contracts. Do not replace original M01-SHIELD/HEAT/WAVE/HAMMER or introduce competing generic special controller. Retain already-correct Arc economy, Crusher ACK, native count bonuses, persistent states and prior batch changes.

Exact files / functions:
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - native_manual_special_off18 / persistent_mode_after_action18:6-18; native_contact_activations:20-49; runtime_special_state:249-276
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - build_plan:517-621; decision_plan:114
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - choose:975-989,1043-1076
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - activation_marginal:190-315
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; special_post_policy:360-560
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua` - transonic_alternate_entries:316-334; transonic_runtime_mode:336-346; transonic_desired_mode:348-362; transonic_edge_matches_transition:364-378; mode_switch_context_bonus:380-449
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua` - normal_moveset_entries:586-652; runtime_moveset_signature:666-712; entries_frontier_snapshot:713-747
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua` - note_special_injected:71-175; mode_toggle ACK:460-503; final ACK:526+
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - decision_plan:114; build_plan:551-621

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_explode_on_impact.lua` - fixed_update:40-44; process_hit:51-87; on_special_activation:93-100; on_sweep_action_finish / on_exit_damage_window:110-124
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_explode_on_impact_cooldown.lua` - init:18-40; fixed_update:46-62; process_hit:69-104; on_special_activation:110-120; on_sweep_action_finish / on_exit_damage_window:130-144
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_weapon_explosion_templates.lua` - human_powermaul_activated_impact:221-265; human_heavy_powermaul_activated_impact:266-310; human_powermaul_activated_impact_m2:311-355
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_activate_special.lua` - fixed_update:39-62
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/weapon_special.lua` - update_active:7-27
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/player_unit_weapon_extension.lua` - set_wielded_weapon_weapon_special_active:1149-1246
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - native special_active_at_start:324-326
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start:258-273; finish:403-430; _exit_damage_window:932-946; snapshot-dependent hit profiles:1318-1344
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_deactivate_after_num_activations.lua` - fixed_update:25-28; process_hit:53-57; on_exit_damage_window:63-76
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_hit_charges.lua` - fixed_update:27-44; on_sweep_action_finish:57-72; on_weapon_shout_action_finish:73-82; process_hit:83-104; on_exit_damage_window:109-123
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_weapon_shout.lua` - init:15-45; start:46-70; fixed_update:71-97; finish:98-120; _start_shout:121-162; _update_shout:163-199; _collect_targets:200-281
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_shout_templates.lua` - powermaul_p3_pushfollow:30-41
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - chain setup:111-119; actual chain guard:1456+
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_activate_toggle.lua` - fixed_update:29-50; activation/deactivation and sweep callbacks:51-102
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special.lua` - start:18-38; fixed_update:40-52; finish:54-62
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special_with_block.lua` - start / fixed_update / finish:16-46
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls_2h/powermaul_2h_p1_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls_2h/powermaul_2h_p1_m2.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_swords/powersword_p1_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_swords/powersword_p1_m2.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p2_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p3_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/saws/saw_p1_m1.lua` - mark-specific exact native actions/callbacks in inventory record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/transonic_sword_transonic_knife/transonic_sword_transonic_knife_p1_m1.lua` - mark-specific exact native actions/callbacks in inventory record

Caller changes:
- Use shared changes in MELEE01-SNAPSHOT/ORDERED-BRANCH/CONTACT-FORECAST, MELEE03-IMPACT-EFFECT, M01-COOLDOWN, MELEE02-CROWBAR-MODE/HIT-MASS and MELEE04-SHOUT-PROJECTION.

State invariants:
- No invented charge, universal timeout, target reset, or duplicate input owner.

Development completion:
- Specific additions integrated under existing project ledger; no separate implementation of already-complete specialist behavior.

Future acceptance:
- All exact mark-specific future witnesses in inventory delta.

Dependencies: .

### New `MELEE04-SHOUT-PROJECTION` - PRODUCTION

Native Arc weapon_shout dispatch/geometry differs from sweep; Engine.project and measure_target use ordinary action reach, trajectory, cleave and generic damage timing despite estimate_action_damage already having correct shout attack_type/torso/index0. Native ActionWeaponShout.start/collect/update and action settings establish actual dispatch .1, cone and distance-travel effect, block and charge semantics. ActionSweep chain-lightning path is not a proof of extra shout links.

Existing state: Existing ctx.weapon_template, native_inputs50, bounded ctx.targets, action_features and native damage cache, special_contact_shout, Arc resource owner and current native graph.

Required edits:
- Add a narrow weapon_shout branch inside existing projection for exact native action and resolved current shout template. Use range/dot and squared close test from actual ActionWeaponShout._collect_targets, not swept hitbox/cleave/reticle; broadphase stepping and current visible living cohort remain uncertain estimates, never server hit proof. Use native torso and attack_type already implemented; preserve safety visibility vetoes and actual target deduplication. No global cache.
- Use actual shout_at_time and native travel speed range/(shout_time or total_time)*4 for conservative per-target estimated delivery; keep separate action dispatch for spend and action chain clock/block_duration, no generic .3 hit delay. Native per-target dropoff uses target_index for lerp but Attack.execute omits target_index, preserve that actual distinction; if current effective template or geometry is not available, return conservative existing non-exact result rather than fabricated reach/damage.
- Do not project chain-link damage solely from declared chain_damage_settings in shout action; native ActionWeaponShout does not run ActionSweep chain setup. Keep actual supported chain valuation for sweeps and actual native observed effect receipts. Reuse snapshot and ordered branch extensions for charge/spend; do not change Arc activation reserve.

Exact files / functions:
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua` - action_reach:114-130; profile_features:307-335
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua` - action_features:128-208; estimate_action_damage:354-424
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua` - measure_target:188-303; project:304-398; choose:975-1076
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` - decision_plan:78-220; build_plan:509-756

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_hit_charges.lua` - fixed_update:27-44; on_sweep_action_finish:57-72; on_weapon_shout_action_finish:73-82; process_hit:83-104; on_exit_damage_window:109-123
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_weapon_shout.lua` - init:15-45; start:46-70; fixed_update:71-97; finish:98-120; _start_shout:121-162; _update_shout:163-199; _collect_targets:200-281
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_shout_templates.lua` - powermaul_p3_pushfollow:30-41
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - chain setup:111-119; actual chain guard:1456+
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_activate_toggle.lua` - fixed_update:29-50; activation/deactivation and sweep callbacks:51-102
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special.lua` - start:18-38; fixed_update:40-52; finish:54-62
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special_with_block.lua` - start / fixed_update / finish:16-46
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/weapon_special.lua` - update_active:7-27
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/player_unit_weapon_extension.lua` - set_wielded_weapon_weapon_special_active:1149-1246
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - native special_active_at_start:324-326
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua` - start:258-273; finish:403-430; _exit_damage_window:932-946; snapshot-dependent hit profiles:1318-1344
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p3_m1.lua` - mark-specific native definition and action index in corresponding record

Caller changes:
- Engine.project passes action-specific timing/effect through existing api.safe and Engine.choose; measure_target or narrow per-kind branch uses native shout parameters, existing damage helper receives correct target/index/dropoff. Build_plan only provides current scalar context from valid current owner; use existing budget. No new executor.

State invariants:
- One native dispatch, one five-charge debit on actual dispatch even if no target; no pre-dispatch debit, no repeated charge spend; no synthetic hit claim, no chain links inferred; native block/defense and input owner unchanged.

Development completion:
- Existing weapon_shout candidate uses native route geometry and timing with exact current template; ordinary pushfollow comparator remains native ordered; no extra query scheduler or speculative world reference.

Future acceptance:
- Native effective range and angle boundary, actual close threshold, empty/occupied and interrupt-before-.1, target-specific travel/dropoff, debit/terminal, exact block and manual handoff; sweep-chain effect separate.

Dependencies: MELEE01-ORDERED-BRANCH, MELEE01-SNAPSHOT, S03-BUDGET, C02-CONTEXT.

### New `MELEE04-ACCEPTANCE` - ACCEPTANCE_INFRASTRUCTURE

333 of 338 exact field positions have mapped scenario IDs; five powered_lane positions need authenticated native absence. Existing generic native_matrix fixtures do not by themselves prove the new exact staged resource/mode/geometry semantics. No runtime PASS follows from static registration.

Existing state: Existing current-only matrix, exact case IDs, field-specific receipts, native-absence proof path to be repaired by A05-MATRIX. Prior MELEE01-03 acceptance extensions retained.

Required edits:
- Preserve all 338 assigned positions and global 1846 denominator. The five absence rows are powered_lane only (Pickaxe M3, Shock P1 M1/M2, standalone Transonic Knife/Sword); each real direct special/parry stays applicable. Do not create absence for P2 temporary per-sweep active or remove any mapped special.
- Map future additional assertions through existing test143.lua native_axe_pipeline and exact current matrix scenario IDs; use existing specialized fixture adapters and add exact named subcase only if existing case cannot express the source-proven variant. See each of 338 records and each individual required acceptance string; no whole-case PASS propagated to unrelated field.
- A05-MATRIX authenticated native absence must use actual current native source/tweak/action graph and exact identity/field; not absence from missing class alone. Preserve A02-FIRE and A04-JIT prerequisites, raw receipts, historical gate definitions and no current proof from old PASS.

Exact files / functions:
- `validation/CURRENT_MATRIX_CASES_143.csv` - 338 existing assigned positions; exact field rows preserved in delta
- `validation/harness/test143.lua` - native_axe_pipeline:972+; native binding:1209+; special branch:1930-2007; matrix registration:3090-3118; existing specialized special routes:3130+,3297+,3366+,3392+,3419+
- `validation/current_acceptance18.py` - main and report; A05-MATRIX exact field/absence intake
- `validation/harness/direct.py` - inventory:41-72

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/foundation/utilities/table.lua` - _table_clone:38-54; table.add_missing:263+; table.clone later fallback/override:1663+
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_input_hierarchy.lua` - update_hierarchy_entry:5-26
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/base_template_settings.lua` - generate_unwield_action:110-133; standard native actions:161-320; generate_action_overrides:323-339; generate_wield_chain_actions:341-376; effective generate_inspect_action:401-422; generate_inspect_3p_action:424-459
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/default_melee_action_input_setup.lua` - action_inputs and hierarchy:5-245
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` - _finish_action:214-247; native start and snapshot:266-326; _check_chain_actions:762-845; _validate_chain_action / _validate_single_chain_action:846-909; _valid_action_from_action_input:910-934; _check_new_actions:976-1002
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/ogryn_pickaxes_2h/ogryn_pickaxe_2h_p1_m3.lua` - mark-specific native definition and action index in corresponding record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls_2h/powermaul_2h_p1_m1.lua` - mark-specific native definition and action index in corresponding record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls_2h/powermaul_2h_p1_m2.lua` - mark-specific native definition and action index in corresponding record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p1_m1.lua` - mark-specific native definition and action index in corresponding record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p1_m2.lua` - mark-specific native definition and action index in corresponding record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p2_m1.lua` - mark-specific native definition and action index in corresponding record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_mauls/powermaul_p3_m1.lua` - mark-specific native definition and action index in corresponding record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_swords/powersword_p1_m1.lua` - mark-specific native definition and action index in corresponding record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/power_swords/powersword_p1_m2.lua` - mark-specific native definition and action index in corresponding record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/saws/saw_p1_m1.lua` - mark-specific native definition and action index in corresponding record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/transonic_knife/transonic_knife_p1_m1.lua` - mark-specific native definition and action index in corresponding record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/transonic_sword/transonic_sword_p1_m1.lua` - mark-specific native definition and action index in corresponding record
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/transonic_sword_transonic_knife/transonic_sword_transonic_knife_p1_m1.lua` - mark-specific native definition and action index in corresponding record

Caller changes:
- Extend current_acceptance18 report field evaluator and existing harness cases only; no second framework. Maintain precise original ID/field matching, separate proof and execution receipts.

State invariants:
- No execution during development; no assertion weakening, no fake native absence, no deleted denominator, no speculative hit or resource receipt.

Development completion:
- All 338 positions retain exact scenario/absence obligations, relevant production unit assertions attached, 333 mapped and 5 proof positions, no unmapped.

Future acceptance:
- Only later authorized exact-candidate LuaJIT 2.1, field-specific cases, native/live effect and receipt witnesses; preserve every original gate and evidence count.

Dependencies: A02-FIRE, A04-JIT, A05-MATRIX, MELEE01-ACCEPTANCE, MELEE02-ACCEPTANCE, MELEE03-ACCEPTANCE, MELEE04-SHOUT-PROJECTION, M01-COOLDOWN, M01-POWER, MELEE01-CONTACT-FORECAST, MELEE01-ORDERED-BRANCH, MELEE01-SNAPSHOT, MELEE01-STICKY-ADMISSION, MELEE02-CROWBAR-MODE, MELEE02-DIRECT-COMPARISON, MELEE02-HIT-MASS, MELEE03-IMPACT-EFFECT.

## 5. Acceptance and evidence boundary

No fixture execution, no native absence PASS. Preserve five exact powered_lane proof slots: `ogryn_pickaxe_2h_p1_m3`, `powermaul_p1_m1`, `powermaul_p1_m2`, `transonic_knife_p1_m1`, `transonic_sword_p1_m1`. The real special/guard/direct routes remain present. Existing test143.lua native_axe_pipeline and matrix registration at3090-3118 are the current harness family; preserve exact mapped IDs and add assertions for the proven differences as described above. Source-level closure does not establish actual runtime hit order, actual server buff/charge receipts, per-item native tweak interpolation, talent state or whole-install LuaJIT compatibility. No unavailable external evidence is converted to a production defect. No remaining source-resolvable omission identified for the assigned contracts; no claim about unrelated marks.

All original requirement IDs and acceptance counts remain unchanged. Preserve existing P0 ownership corrections, AGENTS.md workflow, separate production and acceptance commits, no executable validation, authorized final private packaging exception, no B19, no release approval. After each coherent production change, update CURRENT_SCOPE_143.json and WORK_STATE.md, commit and immediately push to smartfamily-143-b18 before next change.

## 6. Closure receipt

```text
ASSIGNED=13
INSPECTED=13
RESOLVED=13
UNRESOLVED=0
CONFIRMED_PRODUCTION_CHANGE_REQUIRED=12
IMPLEMENTED_AWAITING_VALIDATION=1
ACCEPTANCE_POSITIONS=338
MAPPED_ACCEPTANCE_POSITIONS=333
NATIVE_ABSENCE_POSITIONS=5
UNMAPPED_ACCEPTANCE_POSITIONS=0
PRODUCTION_UNITS=1
ACCEPTANCE_UNITS=1
EXTENSIONS_TO_EXISTING_UNITS=10
PRODUCTION_MODIFIED=NO
CANDIDATE_CODE_EXECUTED=NO
EXECUTABLE_VALIDATION_EXECUTED=NO
GITHUB_ACCESSED=NO
HISTORICAL_BASELINE_USED=NO
RELEASE_APPROVED=NO
```
