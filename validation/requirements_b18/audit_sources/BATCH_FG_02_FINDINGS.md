# SMART FAMILY B18 - FG_02 focused static source audit

## Scope, identity and evidence boundary

- Archive SHA-256: `22a8dfc0f35ae99295d2bf9e3ca8f6f84207a9c8f2153ba16aeb09725739934e` (independently computed).
- Canonical production SHA-256: `ef2ae1a193d43c48b8bbca940a179e027a05eb92ba25c9ccc00487b783785356` (retained; not recomputed).
- 75 cited source/acceptance files matched extracted and ZIP bytes.
- MODE=FOCUSED_STATIC_SOURCE_AUDIT; production writes, executable validation, GitHub, historical baseline and release approval: NO.
- Original FINAL report, all 199 inventory rows, all queue units and source omissions, four RANGED implementation-unit inputs and FG_01 implementation-unit input read; exact 14 historical identities match their original omission records and are disjoint from FG_01. No reassignment.

## Coverage

| Measure | Count |
|---|---:|
| assigned | 14 |
| inspected | 14 |
| resolved | 14 |
| unresolved_source_investigation | 0 |
| confirmed_production_change_records | 14 |
| historical_full_routes | 14 |
| delegated_active_routes | 0 |
| exact_historical_registrations_present | 0 |
| exact_historical_registrations_missing | 14 |
| external_identity_blockers | 0 |
| runtime_pass_claimed | 0 |
| new_production_units | 0 |
| production_unit_extensions | 5 |
| acceptance_unit_extensions | 2 |
| review_only_compatibility_extensions | 2 |

All 14 records contain concrete production changes; source investigation disposition is resolved for the assigned omission. This is not implementation completion or native runtime PASS. Historical route scenario registration is absent for each. The combined FG_01/02 accounting is 28 historical routes and 1 delegated route; 28 resolved, 1 remaining delegated source omission (`cryptic_servo_skull_order`). The other historical routes and delegated identities are outside this batch.

### Original acceptance mapping

| Original inventory record | FG CSV record / physical line | Identity | Exact missing scenario |
|---:|---|---|---|
| 139 | 3 / 4 | `arc_grenade` | `fg18_full_cryptic_grenade_ability_arc_grenade` |
| 145 | 9 / 10 | `adamant_grenade` | `fg18_full_adamant_grenade_ability_adamant_grenade` |
| 146 | 10 / 11 | `adamant_grenade_improved` | `fg18_full_adamant_grenade_ability_adamant_grenade_improved` |
| 147 | 11 / 12 | `adamant_shock_mine` | `fg18_full_adamant_grenade_ability_adamant_shock_mine` |
| 176 | 40 / 41 | `veteran_frag_grenade` | `fg18_full_veteran_grenade_ability_veteran_frag_grenade` |
| 177 | 41 / 42 | `veteran_smoke_grenade` | `fg18_full_veteran_grenade_ability_veteran_smoke_grenade` |
| 178 | 42 / 43 | `veteran_krak_grenade` | `fg18_full_veteran_grenade_ability_veteran_krak_grenade` |
| 179 | 43 / 44 | `zealot_shock_grenade` | `fg18_full_zealot_grenade_ability_zealot_shock_grenade` |
| 180 | 44 / 45 | `zealot_fire_grenade` | `fg18_full_zealot_grenade_ability_zealot_fire_grenade` |
| 185 | 49 / 50 | `ogryn_grenade_box` | `fg18_full_ogryn_grenade_ability_ogryn_grenade_box` |
| 186 | 50 / 51 | `ogryn_grenade_box_cluster` | `fg18_full_ogryn_grenade_ability_ogryn_grenade_box_cluster` |
| 187 | 51 / 52 | `ogryn_grenade_frag` | `fg18_full_ogryn_grenade_ability_ogryn_grenade_frag` |
| 188 | 52 / 53 | `ogryn_grenade_friend_rock` | `fg18_full_ogryn_grenade_ability_ogryn_grenade_friend_rock` |
| 191 | 55 / 56 | `broker_tox_grenade` | `fg18_full_broker_grenade_ability_broker_tox_grenade` |

All original denominators remain unchanged: inventory=199, original_requirements=50, melee_marks=71, melee_matrix=1846, ranged_marks=65, ranged_matrix=1560, historical_fire_observations=2286, historical_full_fg=56, historical_required_offline_gates=19, smm_cases=81, smm_replays=40, direct_measurements=170, equal_work=20, profiling=12, determinism=7, total_inventory_positions=199, original_requirement_groups=50, active_delegated_fg=6, inactive_fg=1, historical_input_contract_rows=4, historical_acceptance_gate_definitions=19.

## Shared actual native and production path

The shared mechanism is traced once; the following fourteen individual records add distinct native definitions, overrides, resource, effect, production gaps and assertions.

### Native Graph

All 14 are item-backed grenade_ability routes, not delegated companion or ordinary ranged actions. Selected ability ID and actual inventory item resolve the native template. The standard generator fills wield/unwield through BaseTemplateSettings and declares ordered overhand/underhand inputs. Overhand action_aim -> action_throw_grenade on aim_released; block_cancel is a stop input. Underhand action_aim_underhand -> action_underhand_throw_grenade via short_hand_throw with RMB retained; releasing RMB ends underhand aim. Handleless and mine generators retain the same edges but have a different release chain delay and set consume_ability_usage_cost on the aim too. That flag is not an at-start debit: ActionWeaponBase.start also requires consume_usage_cost_at_start; ActionAimProjectile only computes aim state. The concrete generated throw settings and native chain/admission must be read from the selected template; do not infer payment or launch from equip/aim.

### Native Dispatch

ActionThrowGrenade.start records _spawn_at_time; fixed_update clears it, calls _spawn_projectile, then invokes ability payment. Only the server creates the actual network unit. Native extra_grenade_throw_chance can create an additional projectile in the same dispatch without a second charge. finish checks whether dispatch was reached before removal; interrupted pre-dispatch and interrupted post-dispatch differ. consume_ability_usage_cost may return zero actual cost under free_ability_use; real pool, actual cost and modifiers are native. Neither local marker nor a charge decrease proves server projectile, hit, delayed effect, or achievement.

### Current Production

Registry -> abilities and native ready/selected pool -> P.candidate and existing camera/trajectory/physical safety -> P.begin -> InputRuntime bind and native action_input_is_currently_valid -> actual aim generation and native clock -> single release -> throw_observation18 -> settle_before_yield18 / P.step -> finish and view/equipment retirement. Existing native graph parsing, release hold timing, native fixed clock, exact aim stamps for automatic aim, real collision checks, safety/forbidden gates, manual/native priority and retained ordinary area anchor are supported. These must stay. No repeated synthetic throws or replacement owner.

### Settlement Gap

InputRuntime stores charge/resource baseline on the G activation edge (236-243); release branch (261-264) stamps only fixed time. resource_spent18 compares any lower value in the same pool, while P.step latches it from any non-press phase (1913-1919). A matching throw marker plus such an earlier debit is sufficient for settle_native_activation18 (1860-1866). There is no exact release-payment attribution, legal free-use receipt, or durable terminal receipt if the running object disappears before the sample. settle_before_yield18 can mark completed on local dispatch before native action terminal. The wait-throw/return-native branches (2324-2343) can mislabel real emission as unconfirmed if sample is missed; timeout is not terminal. Do not equate server success with local discharge.

### Cancellation Gap

grenade_cancel25 retains exact native overhand HOLD and requests block_cancel in permitted paths, including physical previous/quick wield and a narrow dodge handoff. Its new-pending guard rejects many manual/defense/epoch-change cases while Policy.step done clears owned hold flags. A still-live exact overhand aim can interpret false HOLD as legal release rather than cancellation. Existing pending generation comparison (3507-3510) is limited to shields or physical cancel: an ordinary synthetic cancel can continue against same-named replacement aim. InputRuntime release exactness bypass for manual_wielded must not borrow a physical generation without an explicit valid adoption. Preserve existing physical control, do not keep an old HOLD into a new native owner; underhand false RMB is stop, not the LMB release edge.

### Effect Boundary

Existing Effect73.allowed/open/hit/expire is bounded (12 windows, weak target keys, 7s default). It correctly labels local report correlation LOCAL_ONLY and no tactical learning proof. Native mine, smoke, liquid area, cluster children and delayed server stats are distinct. Do not extend lifetime blindly or use timestamp/profile-only correlation as an exact automatic receipt. Separate native local emission and terminal from effect observation and stat progress. Unknown remains UNKNOWN; no fabricated hit or stat.

### Lifetime

world() acquires current level_world in Coordinator; _sa_context_lost clears tx, restore, view, effect windows, economy and retry. Preserve these. All new snapshots/receipts scalar and bounded, scoped to unit, selected identity, slot, handler/action generation, world/clock/simulation, intent. No retaining Actor/PhysicsWorld/native extension outside its immediate validated callback. No new lifetime defect independently attributed to runtime crash.

### Budget

Coordinator gather and candidate calls are repeated for default and penance snapshots; continue_grenade18 has bounded probes. Reuse existing Core cooperative budget for optional family value and repeated scans only, with distinct validity/FOV filtering. Mandatory native release/cancel/terminal and emergency/manual protection never gated by optional budget. Recheck exact live context and release geometry; no measured performance claim.

### Shared native source
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/player_abilities.lua:1-34` - ability registration / resource normalization
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_templates.lua:377-395` - native grenade template registry
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/base_template_settings.lua:11-20,110-135,323-377` - _can_wield_grenade_slot; generate_unwield_action; generate_action_overrides; generate_wield_chain_actions
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua:214-247,266-316,547-590,697-761,846-909,1004-1048,1105-1135` - ActionHandler._finish_action; start_action; stop_action; _validate_action; _validate_chain_action; _update_stop_input; action_input_is_currently_valid
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_throw_grenade.lua:30-71,73-164,166-182` - start; fixed_update; _spawn_projectile; finish
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_weapon_base.lua:81-85` - ActionWeaponBase.start consumption condition
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_aim_projectile.lua:20-94` - ActionAimProjectile.start / fixed_update / finish
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/player_unit_ability_extension.lua:912-1084` - consume_ability_usage_cost; consume_ability_charge; consume_ability_resource
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/projectile_damage/projectile_damage_extension.lua:149-432,433-733,736-806,879-945` - fixed_update; post_update; on_impact; _spawn_cluster; _handle_explosion_achivements; _record_impact_concluded_stats
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/utilities/action_utility.lua:52-88` - ActionUtility.projectile_template; ability_item

### Shared production source
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:122-184,200-270,744-815,1364-1510,1579-1586,1622-1665,1748-1815` - registry; penance_candidate; candidate; candidates; begin
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:441-558,1214-1240,1268-1449,2697-2742` - abilities; throw_template; special_fuse; grenade_aim_owned18; grenade_continuation_anchor18; projectile; continue_grenade18
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPenanceBallistics.lua:51-110` - native_throw_graph; native_action_elapsed; throw_started_after_release
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesInputRuntime.lua:62-141,230-270` - bind: current ability admission, native grenade release and edge stamps
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:2847-2851,2921-3023,3431-3582,4419-4518` - resource_spent18; throw_observation18; settle_before_yield18; effect73_open; finish; grenade_cancel25; observation construction
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:1845-1925,2284-2368` - done; owned_observation18; settle_native_activation18; step
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesResource.lua:8-55,62-109,211-235` - regenerates; renewable_throw_payment; observe; priority_bonus
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesAoE.lua:11-76` - eligible; impact_value; anchors
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesEffect.lua:1-156` - allowed; new/open/hit/expire/reset; LOCAL_ONLY effect correlation
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:308-321,893-1012,3320-3354,3644-3685,3982-3999` - world; gather; _sa_context_lost; _sa_parse_input; optional penance snapshot
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatPerformanceBudget.lua:18-54,56-110,138` - submit_optional51; drain_optional51; begin_optional; finish_optional; reset
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua:200-303,409-503` - capture_attempt; pending attempt progress observation; optimizer runtime
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:20-91,200-270,672-707,1384-1510` - impact_worthy54; boss_grenade_worthy66; direct_impact_worthy14614; penance_links; exact candidate
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:1229-1240,1338-1449,3767-3777,3839-3842,4316-4384,4696` - special_fuse; projectile; early cancel and _sa_parse_input observation
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPenanceBallistics.lua:11-42` - free_flight
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:346-350` - existing _sa_parse_input integration
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua:397-425,472-512,650-707,766-787` - talent mappings; native blitz exclusions and compound rules; setup_requirement_for_definition
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_build_optimizer.lua:145-162,689-780` - native dependency rule; search_tree

## 1. arc_grenade

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED; original omission resolved. Native template: `arc_grenade`; current policy kind: `arc`.

### Actual inherited / generated native behavior

Finite G charges (base 3); 75 in talent settings is not continuous G regen because the ability definition is only_uses_charges. Elite/special kills with exact arc profiles restore COMBAT_ABILITY_TYPE capacitance (0.04), not another grenade. Standard generator with 0.5 wield override. Timed root explosion has native arc-specific radius 10, targeted effect prioritizes four named breeds, elites then living backup, base 4 roots plus live arc_grenade_extra_arcs. Root and chain damage, separate electrocution buff, and optional brittleness/rending require actual native rule. Malfunction is separate server proc on live target and correct profile, ranged elite stat only. Native callback can retarget and choose fewer roots; no guaranteed hit count.

### Confirmed production support

Policy kind arc, existing rule cryptic_arc_grenade_gives_brittleness, boss synergy, ranged-elite objective and exact trajectory path already present. Keep current finite reserve and manual priorities.

### Demonstrated remaining production gap

Generic radius=3 in abilities/candidate and projectile group cannot model native initial eligible root cohort, capped chain/conditional value. penance branch at POL 1416-1418 only checks active objective and group; applicability ANY_OF currently treats base Arc node as sufficient, despite distinct malfunction talent. Capacitance restoration must not be used as evidence of G refill. Shared exact dispatch/payment and cancel gaps also apply.

### Implementation-ready additive edit

Extend F01 profile for exact live projectile and arc-specific initial radius/eligible capped targets; apply brittleness only live rule, value capacitance side-effect only as a forecast against actual combat pool. Thread same family profile through candidate and final projectile first-contact decision. Require exact malfunction talent or active native buff for arc objective before bonus; leave discharge owner unchanged. Preserve no assumption of exact chain hit order.

### Native objective / progress

Achievement cryptic_weapon_malfunction_on_elite_ranged -> stat cryptic_weapon_malfunction_applied_on_elite_ranged; server callback in cryptic_buff_templates:1333-1358 records for living ranged elite and applicable profiles. Do not credit base Arc or discharge just because selected. Actual native progress only.

### Native references
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/cryptic_abilities.lua:195-208` - arc_grenade
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/arc_grenade.lua:1-13` - arc_grenade generated template and overrides
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua:8-269,271-433` - generate_base_template: action_inputs, hierarchy, wield/aim/throw/stop/unwield
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/player_projectile_templates.lua:1278-1305` - arc_grenade projectile definition
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_cryptic.lua:185-193` - arc_grenade settings
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/cryptic_talents.lua:920-1013` - base, malfunction and brittleness talents
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_grenade_explosion_templates.lua:482-605` - arc targeted_template_effect start/hit/target callbacks
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/fx/effect_templates/arc_chain_lightning_source/arc_grenade_chain_lightning_source.lua:44-206` - _on_chain_node_add_func; _init_chain; effect start/update/stop
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua:2685-2733` - arc_grenade_spread_target; arc_grenade_electrocution
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/cryptic_buff_templates.lua:1302-1364` - capacitance, malfunction and extra arcs
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:7596-7608` - cryptic_weapon_malfunction_applied_on_elite_ranged
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/achievements/achievement_definitions.lua:2284-2296` - cryptic_weapon_malfunction_on_elite_ranged

### Exact production and acceptance ownership

Shared owner and exact function references above; additive units: `C01-HOLD`, `F03-SETTLE`, `F01-ECONOMY`, `S03-BUDGET`, `A03-FG`, `A05-MATRIX`, `N01-PENANCE`, `C02-CONTEXT`, `R01-NATIVE-RECEIPT`.

Original FG CSV row 3, physical line 4; exact required `fg18_full_cryptic_grenade_ability_arc_grenade` in `test_fg16.lua` absent. Shared phase assertions below plus these individual assertions:
- base versus malfunction/brittleness talents, finite charges and combat-pool-only refund
- correct cap and living target cohort; root versus chain and effect stop
- exact native local emission and debit; native server malfunction/progress separate

External evidence: Actual server projectile/child/area/impact/effect, native progress and current runtime outcome require fresh exact-candidate evidence. Static native callback defines semantics, not actual execution. Unknown local visibility of exact server effect does not establish success.

## 2. adamant_grenade

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED; original omission resolved. Native template: `adamant_grenade`; current policy kind: `frag`.

### Actual inherited / generated native behavior

Base has 3 charges, same inventory item and generated template as improved. Wield total 0.5; timed/impact-triggered fuse and impact explosion native profile, radius/damage modifiers are separate talents. Native optional companion-disable replenishment restores G after 45s timer, not continuous pool regeneration. Base talent selects native ability and hack_to_allow_grenades special rules; unlike improved talent it does not install cluster kill tracking buff in this definition.

### Confirmed production support

Existing frag group/soft/weakened prioritization and retained admitted anchor are legitimate ordinary planning. Same native throw ownership as improved, no duplicate executor.

### Demonstrated remaining production gap

Common finite-only resource read ignores native timed replenishment. Generic area evaluation ignores selected projectile radius and talent-dependent effects. Current penance_links and penance_frag branch give high-priority kill-cluster bonus for both base and improved even though improved talent installs actual tracker. Shared release/payment/cancel gaps apply.

### Implementation-ready additive edit

Keep exact base identity and max_charges from native read; use actual active replenishment callback state only if exposed and current. Use native effect profile and live modifiers rather than shared fixed radius. Before granting cluster-objective bonus require actual tracker/passive, not base ID; normal useful base grenade remains eligible. No automatic talent mutation here.

### Native objective / progress

Native tracker counts consecutive qualifying grenade profile kills within .25s, one record per qualifying cluster. Base route only may pursue objective if actual tracker independently present; otherwise optimizer should prefer improved talent and native progress readback. Do not force three predicted contacts into stat.

### Native references
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/adamant_abilities.lua:93-104` - adamant_grenade
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/adamant_grenade.lua:1-11` - adamant_grenade generated template and overrides
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua:8-269,271-433` - generate_base_template: action_inputs, hierarchy, wield/aim/throw/stop/unwield
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/player_projectile_templates.lua:1053-1082` - adamant_grenade projectile definition
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_adamant.lua:95-100,197-204` - base/improved grenade and replenishment settings
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/adamant_talents.lua:377-436,437-468,795-835` - base/improved; damage/radius; disable-companion replenishment
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/adamant_buff_templates.lua:385-423,2155-2252` - cluster kill tracker; timed replenishment
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_grenade_explosion_templates.lua:377-400` - adamant_grenade explosion
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:6711-6722` - adamant_cluster_of_enemies_killed_with_grenade

### Exact production and acceptance ownership

Shared owner and exact function references above; additive units: `C01-HOLD`, `F03-SETTLE`, `F01-ECONOMY`, `S03-BUDGET`, `A03-FG`, `A05-MATRIX`, `N01-PENANCE`, `C02-CONTEXT`, `R01-NATIVE-RECEIPT`.

Original FG CSV row 9, physical line 10; exact required `fg18_full_adamant_grenade_ability_adamant_grenade` in `test_fg16.lua` absent. Shared phase assertions below plus these individual assertions:
- base vs improved identity despite same item/template
- optional live radius/damage and disable-companion timer; no buff -> no objective bonus
- native impact/explosion and actual stat after eligible tracker

External evidence: Actual server projectile/child/area/impact/effect, native progress and current runtime outcome require fresh exact-candidate evidence. Static native callback defines semantics, not actual execution. Unknown local visibility of exact server effect does not establish success.

## 3. adamant_grenade_improved

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED; original omission resolved. Native template: `adamant_grenade`; current policy kind: `frag`.

### Actual inherited / generated native behavior

Improved selects same grenade_adamant and template, native 4 base charges rather than 3; actual max may differ from stat buff. Installs adamant_grenade_cluster_kills_tracking_buff. Separate radius/damage modifiers not implied by improved ID. Kill tracker uses native damage profile names, server on_kill, .25s cluster window and recorded_cluster latch; optional replenishment timer same grenade-specific 45s.

### Confirmed production support

Correct shared native aim/release and useful existing penance preference for soft/weakened cohorts. Do not replace with a mark-specific controller.

### Demonstrated remaining production gap

Actual maximum is read but replenishing timed buff not modeled and native effect value remains generic. Penance candidate treats projected cluster as opportunity; requires real tracker/progress; common settlement can label local dispatch complete before native action terminal.

### Implementation-ready additive edit

Use shared F01 exact selected-id profile and active timer evidence; retain high-value objective only with actual tracker, correct native kill-window and native progress receipt. Separate ability max and debit from base template identity. Extend F03 dispatch/terminal contract once.

### Native objective / progress

adamant_cluster_of_enemies_killed_with_grenade: native tracker (385-423) records one qualifying cluster, not number of contacts; preserve only server progress observation and delayed settlement.

### Native references
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/adamant_abilities.lua:105-116` - adamant_grenade_improved
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/adamant_grenade.lua:1-11` - adamant_grenade generated template and overrides
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua:8-269,271-433` - generate_base_template: action_inputs, hierarchy, wield/aim/throw/stop/unwield
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/player_projectile_templates.lua:1053-1082` - adamant_grenade projectile definition
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_adamant.lua:95-100,197-204` - improved charges and replenish
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/adamant_talents.lua:403-468,795-835` - improved ability/passive and modifiers
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/adamant_buff_templates.lua:385-423,2155-2252` - cluster tracker / timed replenishment
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_grenade_explosion_templates.lua:377-400` - adamant explosion
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:6711-6722` - cluster objective

### Exact production and acceptance ownership

Shared owner and exact function references above; additive units: `C01-HOLD`, `F03-SETTLE`, `F01-ECONOMY`, `S03-BUDGET`, `A03-FG`, `A05-MATRIX`, `N01-PENANCE`, `C02-CONTEXT`, `R01-NATIVE-RECEIPT`.

Original FG CSV row 10, physical line 11; exact required `fg18_full_adamant_grenade_ability_adamant_grenade_improved` in `test_fg16.lua` absent. Shared phase assertions below plus these individual assertions:
- 4 versus 3 native capacity (plus live modifiers), same weapon but exact improved ID
- tracker active and real native kills versus mere hits/misses; no duplicate record
- replenishment buff on/off and exact dispatch/payment/terminal

External evidence: Actual server projectile/child/area/impact/effect, native progress and current runtime outcome require fresh exact-candidate evidence. Static native callback defines semantics, not actual execution. Unknown local visibility of exact server effect does not establish success.

## 4. adamant_shock_mine

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED; original omission resolved. Native template: `shock_mine`; current policy kind: `mine`.

### Actual inherited / generated native behavior

Finite 2 charges by ability definition; optional companion-disable timed refill 90s, not resource slope. Mine generator has handleless-like aim/release contract; actual aim flags do not debit. Root projectile spawns item_deployable_side_relation_projectile; deploy_func registers native job, placement conditional. Job arms for 1s, idle lifetime 150s plus arming, starts 15s active lifetime on first eligible proximity; range3, .2 interval and configured per-trigger target cap; native shuffle and existing electrocuted check. On completed lifetime only, native destruction chooses self-destruct or frag explosion via adamant_mine_explode_on_finish keyword; cancellation distinct. Native stop_func on target buff records rounded time electrocuted, not throw count.

### Confirmed production support

Existing kind mine, native graph, ground contact and safety gates are valid. Current crowd/rescue pressure can identify some genuine mine uses.

### Demonstrated remaining production gap

Planner reuses immediate group counts and no deployed/armed/current coverage, while native mine has distinct delayed zone/job and existing-electrocuted filter. No separate placement/arming/effect evidence in generic throw completion; replenishment timer unmodeled. Penance link for electrocuted duration not present in POL.penance_links.

### Implementation-ready additive edit

Use actual mine profile in same F01/F03 owner: score a credible sustained native eligible group and live zone overlap if observable; do not estimate target selection deterministically from shuffled results. Record separate root local dispatch/debit, observed deployment, arming/active state, terminal/unknown (no retaining job or native handles). Reject a new placement that only duplicates already confirmed coverage unless a real additional benefit. Add stat objective gated by selected mine and actual native buff readback.

### Native objective / progress

adamant_time_enemies_electrocuted_by_shockmine -> hook_adamant_time_enemy_electrocuted_by_shockmine; exact server buff stop and owner player, rounded duration. No duration credit on release or mere deployment.

### Native references
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/adamant_abilities.lua:135-146` - adamant_shock_mine
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/shock_mine.lua:1-12` - shock_mine generated template and overrides
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/mine_weapon_template_generator.lua:8-269,271-433` - generate_base_template: action_inputs, hierarchy, wield/aim/throw/stop/unwield
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/player_projectile_templates.lua:1083-1148` - shock_mine projectile definition
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_adamant.lua:84-87,197-204` - mine radius/duration and refill
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/adamant_talents.lua:469-500,795-835` - mine selection and replenishment
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/adamant_buff_templates.lua:2155-2252` - adamant_grenade_replenishment
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/proximity/side_relation_gameplay_logic/proximity_shock_mine.lua:20-223` - ProximityShockMine.init/update/_apply_buffs/_handle_end_of_lifetime_triggers/start_job/is_job_completed/cancel_job
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua:475-537` - shock_mine_interval start/interval/stop
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:6683-6697` - adamant_time_enemies_electrocuted_by_shockmine

### Exact production and acceptance ownership

Shared owner and exact function references above; additive units: `C01-HOLD`, `F03-SETTLE`, `F01-ECONOMY`, `S03-BUDGET`, `A03-FG`, `A05-MATRIX`, `N01-PENANCE`, `C02-CONTEXT`, `R01-NATIVE-RECEIPT`.

Original FG CSV row 11, physical line 12; exact required `fg18_full_adamant_grenade_ability_adamant_shock_mine` in `test_fg16.lua` absent. Shared phase assertions below plus these individual assertions:
- native mine graph release after correct chain, no aim debit
- server deployed/armed/active/expired and canceled alternatives; already-electrocuted eligibility
- timed refill on/off; native rounded duration stat and optional final explosion

External evidence: Actual server projectile/child/area/impact/effect, native progress and current runtime outcome require fresh exact-candidate evidence. Static native callback defines semantics, not actual execution. Unknown local visibility of exact server effect does not establish success.

## 5. veteran_frag_grenade

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED; original omission resolved. Native template: `frag_grenade`; current policy kind: `frag`.

### Actual inherited / generated native behavior

Finite 3 base charges; veteran replenishment buff restores selected frag after 60s when missing; coherency kill-based restoration conditional on its actual buff/proc and not guaranteed. Standard unmodified throw graph, distinct timed 1.7 fuse and native frag explosion profile. Native extra_grenade_throw_chance can produce extra projectile within same root payment. Native direct unlock for unbounced grenade requires frag OR krak item template, no _has_impacted, at least five entries in actual explosion hit-unit table, not a local count of kills.

### Confirmed production support

Existing airburst-specific special_fuse/trajectory admission and native first contact checks, baseline ordinary cluster and penance priority. Keep exact conditional no-contact route and do not weaken safety.

### Demonstrated remaining production gap

Fixed 3-radius generic ordinary group ignores actual explosion effect radius/modifiers; only_uses_charges suppresses timed replenish. Native achievement supports Krak too, but applicability/optimizer explicitly exclude it and policy only offers frag. Common exact receipt gap for extra projectile/charge and early terminal.

### Implementation-ready additive edit

Use actual frag projectile profile and currently observed effect radius; keep verified airburst as separate native no-impact proof. Reuse active timer evidence for economy; do not assume future random replenishment. Adjust N01 native eligibility to include Krak as legally qualifying (separate plan admission; no automatic unproven geometry). Keep one root release/debit even when extra projectiles created.

### Native objective / progress

veteran_2_unbounced_grenade_kills is direct unlock, not normal incremental kill stat; use actual achievement progress/completion. Five candidate units only forecast. Native code does not require five actual kills in this pin.

### Native references
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua:27-38` - veteran_frag_grenade
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/frag_grenade.lua:1-10` - frag_grenade generated template and overrides
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua:8-269,271-433` - generate_base_template: action_inputs, hierarchy, wield/aim/throw/stop/unwield
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/player_projectile_templates.lua:258-285` - frag_grenade projectile definition
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_veteran.lua:9-11,140-147` - grenade capacity/replenish times
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/veteran_buff_templates.lua:1812-1935,2055-2110` - veteran_grenade_replenishment and coherency kill restore
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_grenade_explosion_templates.lua:25-44` - frag_grenade explosion
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/projectile_damage/projectile_damage_extension.lua:904-922` - _handle_explosion_achivements
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/achievements/achievement_definitions.lua:2671-2676` - veteran_2_unbounced_grenade_kills

### Exact production and acceptance ownership

Shared owner and exact function references above; additive units: `C01-HOLD`, `F03-SETTLE`, `F01-ECONOMY`, `S03-BUDGET`, `A03-FG`, `A05-MATRIX`, `N01-PENANCE`, `C02-CONTEXT`, `R01-NATIVE-RECEIPT`.

Original FG CSV row 40, physical line 41; exact required `fg18_full_veteran_grenade_ability_veteran_frag_grenade` in `test_fg16.lua` absent. Shared phase assertions below plus these individual assertions:
- ordinary fuse path vs no-prior-impact unlock
- extra projectile talent: one cost, distinct child IDs
- 60s timer and conditional kill restore; no credit without native effect/achievement

External evidence: Actual server projectile/child/area/impact/effect, native progress and current runtime outcome require fresh exact-candidate evidence. Static native callback defines semantics, not actual execution. Unknown local visibility of exact server effect does not establish success.

## 6. veteran_smoke_grenade

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED; original omission resolved. Native template: `smoke_grenade`; current policy kind: `smoke`.

### Actual inherited / generated native behavior

Finite 3 base charges; selected smoke timer 60s only when native replenish buff active. Generated wield override aim chain .5/.2, same throw inputs. Native fuse creates explosion plus smoke_fog network unit, separate inner/outer geometry, duration affected by smoke_fog_duration_modifier and LOS flag. Native fog tracks actual units affected, exit cleanup, records unique affected count on destroy. Not equivalent to generic damage cluster or a confirmed shield.

### Confirmed production support

Existing kind smoke prioritizes shooters plus pressure, and uses real trajectory and committed camera rules. Native fog lifetime is not weapon hold.

### Demonstrated remaining production gap

Smoke candidate uses group.shooters and toughness/ally pressure only; final group radius3 ignores native fog coverage and whether a useful LOS obstruction already exists. Effect73 profile matcher cannot establish fog application. Existing applicability maps smoke objective but no policy penance link. Common release/payment/terminal gap.

### Implementation-ready additive edit

Read exact smoke template spawn parameters and active native fog occupancy/LOS only when exposed in current valid world; otherwise coverage unknown. Rank useful protection opportunities by credible affected shooters/allies and existing verified coverage, not generic damage value. Keep observed fog spawn/expiry and native engulfed stat separate from local throw; add native smoke objective link, no new owner or fog creation.

### Native objective / progress

veteran_smoke_grenade_engulfed: native smoke destroy hook increments actual count, not expected shooter count. Preserve stat readback after fog lifetime; avoid retry while matching effect remains valid.

### Native references
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua:39-50` - veteran_smoke_grenade
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/smoke_grenade.lua:1-22` - smoke_grenade generated template and overrides
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua:8-269,271-433` - generate_base_template: action_inputs, hierarchy, wield/aim/throw/stop/unwield
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/player_projectile_templates.lua:734-776` - smoke_grenade projectile definition
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_veteran.lua:140-147` - smoke replenish time
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/veteran_buff_templates.lua:1812-1935,2055-2110` - timed and conditional restoration
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_grenade_explosion_templates.lua:258-281` - smoke_grenade explosion
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/smoke_fog/smoke_fog_extension.lua:12-110,112-226` - SmokeFogExtension.init/destroy/is_unit_inside/on_unit_enter/on_unit_exit/on_unit_engulfed_by_fog
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:4586-4599` - veteran_smoke_grenade_engulfed

### Exact production and acceptance ownership

Shared owner and exact function references above; additive units: `C01-HOLD`, `F03-SETTLE`, `F01-ECONOMY`, `S03-BUDGET`, `A03-FG`, `A05-MATRIX`, `N01-PENANCE`, `C02-CONTEXT`, `R01-NATIVE-RECEIPT`.

Original FG CSV row 41, physical line 42; exact required `fg18_full_veteran_grenade_ability_veteran_smoke_grenade` in `test_fg16.lua` absent. Shared phase assertions below plus these individual assertions:
- native fog spawn and expiry; duration modifier and overlapping known fog
- same ordinary release with smoke-specific value, unknown coverage safe fallback
- actual engulfed counter from native destroy and same-owner stat

External evidence: Actual server projectile/child/area/impact/effect, native progress and current runtime outcome require fresh exact-candidate evidence. Static native callback defines semantics, not actual execution. Unknown local visibility of exact server effect does not establish success.

## 7. veteran_krak_grenade

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED; original omission resolved. Native template: `krak_grenade`; current policy kind: `krak`.

### Actual inherited / generated native behavior

Finite 3 base charges; selected timed restore 90s if veteran replenish buff active. Handleless generator with aim flags and release chain .8; no aim debit. Native projectile sticks to resistant/armored/super_armor via actual impact and armor branch; impact-triggered / sticky fuse and max lifetime differ from frag. Native direct impact and blast are distinct profiles; boss modifier and close blast source differ. Native unbounced unlock also accepts this item template when actual no-impact explosion meets hit count. In ProjectileDamageExtension.fixed_update:262-279,321-340, a no-impact projectile starts the fuse after max_lifetime=2 and resets lifetime, then detonates at fuse_time=1 plus native lag compensation. The no-impact horizon is therefore at least 3s, not 1s; the current SB.free_flight upper bound is 2.5s (11-25) and special_fuse rejects it.

### Confirmed production support

Exact Actor.unit matching in projectile and direct_impact_worthy14614 for live worthy armored/boss targets. Keep direct contact branch, actual native eligibility and separate normal ground forecast where native fuse/effect supports it.

### Demonstrated remaining production gap

Generic shared group and hard flags do not distinguish actual sticky armor/effect scope; timed refill absent. Penance policy lacks krak-kill objective and eligibility erroneously excludes Krak from native unbounced achievement. Existing special_fuse hardcoded frag cannot prove Krak no-impact route; do not simply swap fuse value. Common local dispatch vs exact payment/terminal gap.

### Implementation-ready additive edit

Use exact native armor/sticky versus nonsticky impact branch and actual effect profile in existing candidate and final contact evaluation; never treat first contact as actual sticky or detonation. Add Krak armor-kill objective and correct eligibility for unbounced; only offer automatic unbounced Krak when existing solver can prove native no-impact fuse/terminal from selected template, otherwise keep conservative ordinary use and record solver limitation. Preserve native admission, no universal fuse. Correct native eligibility now. Keep the existing automatic airburst lane restricted to proven Frag; if enabling Krak, extend only special_fuse and SB.free_flight with the exact selected no-impact phase contract and native lag horizon, finite bounded subdivisions retaining collision coverage and budget. Never remove the existing conservative 2.5s guard globally or substitute a 1s forecast. In this pin no authoritative future lag/geometry evidence is available; preserve the safe Krak automatic-airburst exclusion until the independent witness demonstrates the full horizon. This is a conservative feature boundary, not a remaining source question.

### Native objective / progress

veteran_krak_grenade_kills: hook_kill with native armor_breeds and weapon_template_name == krak_grenade. Direct unbounced unlock separate actual explosion table; no synthetic progress.

### Native references
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua:51-62` - veteran_krak_grenade
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/krak_grenade.lua:1-10` - krak_grenade generated template and overrides
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_handleless_weapon_template_generator.lua:8-269,271-433` - generate_base_template: action_inputs, hierarchy, wield/aim/throw/stop/unwield
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/player_projectile_templates.lua:348-412` - krak_grenade projectile definition
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_veteran.lua:140-147` - Krak timed replenish
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/veteran_buff_templates.lua:1812-1935,2055-2110` - timed and conditional restoration
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_grenade_explosion_templates.lua:225-244` - Krak explosion / armor and boss modifier
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/projectile_damage/projectile_damage_extension.lua:433-733,904-922` - on_impact sticky/impact fuse; direct unbounced unlock
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:4563-4585` - veteran_krak_grenade_kills
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/achievements/achievement_definitions.lua:2671-2676` - unbounced achievement

### Exact production and acceptance ownership

Shared owner and exact function references above; additive units: `C01-HOLD`, `F03-SETTLE`, `F01-ECONOMY`, `S03-BUDGET`, `A03-FG`, `A05-MATRIX`, `N01-PENANCE`, `C02-CONTEXT`, `R01-NATIVE-RECEIPT`.

Original FG CSV row 42, physical line 43; exact required `fg18_full_veteran_grenade_ability_veteran_krak_grenade` in `test_fg16.lua` absent. Shared phase assertions below plus these individual assertions:
- actual handleless aim/release; native sticky vs nonsticky armor
- Krak kill exact breed/template and no-impact unlock eligible, no generic airburst proof
- native cost and replenish 90s with active buff
- no-impact max_lifetime=2 then fuse_time=1+native lag, existing 2.5s solver refuses; no silent automatic admission

External evidence: Actual server projectile/child/area/impact/effect, native progress and current runtime outcome require fresh exact-candidate evidence. Static native callback defines semantics, not actual execution. Unknown local visibility of exact server effect does not establish success.

## 8. zealot_shock_grenade

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED; original omission resolved. Native template: `shock_grenade`; current policy kind: `stun`.

### Actual inherited / generated native behavior

Finite charge-only G, actual max from maniac grenade settings; no continuous regen established. Handleless aim with .8 release chain, same legal over/underhand edges; timed 1.5 fuse, native shock explosion on-hit buff and interval control/damage. Initial effect, ongoing native electrocution and exact sniper distance stat differ. Do not use a fixed effect duration for all targets or count initial predicted contacts as stagger.

### Confirmed production support

Existing stun policy values unstaggered cohorts, safety and long sniper native special_fuse path; preserve current exact native distance/LOS and target confirmation.

### Demonstrated remaining production gap

Generic group radius and current controlled flag do not model native shock cohort and existing native effect; common release evidence and generic debit gap. Objective name implies stagger but actual native stat is maximum hook_damage_dealt distance for renegade_sniper and shock_grenade, not local aim distance.

### Implementation-ready additive edit

Extend F01 with exact shock effect family and live controlled/affected exclusions. Keep long sniper branch only when native strategy admission, no current duplicate control and exact native geometry; do not replace distance stat with computed position. Retain finite reserve and only use confirmed stat progress for objective.

### Native objective / progress

zealot_2_stagger_sniper_with_grenade_distance uses max_zealot_2_stagger_sniper_with_grenade_distance; source hook_damage_dealt requires sniper + weapon. Observe native actual stat; no projected effect success.

### Native references
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua:94-105` - zealot_shock_grenade
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/shock_grenade.lua:1-10` - shock_grenade generated template and overrides
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_handleless_weapon_template_generator.lua:8-269,271-433` - generate_base_template: action_inputs, hierarchy, wield/aim/throw/stop/unwield
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/player_projectile_templates.lua:413-440` - shock_grenade projectile definition
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_zealot.lua:319-322,452-455` - native grenade talent settings
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_grenade_explosion_templates.lua:66-90` - shock_grenade explosion and on_hit buff
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua:413-474` - shock_grenade_interval
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:4844-4865` - max_zealot_2_stagger_sniper_with_grenade_distance
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/achievements/achievement_definitions.lua:2738-2746` - zealot distance achievement

### Exact production and acceptance ownership

Shared owner and exact function references above; additive units: `C01-HOLD`, `F03-SETTLE`, `F01-ECONOMY`, `S03-BUDGET`, `A03-FG`, `A05-MATRIX`, `N01-PENANCE`, `C02-CONTEXT`, `R01-NATIVE-RECEIPT`.

Original FG CSV row 43, physical line 44; exact required `fg18_full_zealot_grenade_ability_zealot_shock_grenade` in `test_fg16.lua` absent. Shared phase assertions below plus these individual assertions:
- handleless cost at dispatch not aim; cancel before and after
- native shock effect/controlled targets and actual distance stat
- no synthetic success from group or aim

External evidence: Actual server projectile/child/area/impact/effect, native progress and current runtime outcome require fresh exact-candidate evidence. Static native callback defines semantics, not actual execution. Unknown local visibility of exact server effect does not establish success.

## 9. zealot_fire_grenade

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED; original omission resolved. Native template: `fire_grenade`; current policy kind: `fire`.

### Actual inherited / generated native behavior

Finite charge-only G from preacher grenade settings. Wield chain override .5/.2. Timed 1.7 fuse, initial impact/explosion separate from fire liquid area native lifetime15, enemy-only in-liquid and leaving burning effects. Native proc opens ten-second tracking buff and counts unique units with allowed fire damage profiles, then emits hook_zealot_engulfed_enemies; stat name kills is misleading. Actual flow grid and damage ticks server-owned.

### Confirmed production support

Existing fire policy, native current geometry, effect correlation LOCAL_ONLY and manual priority. Keep them.

### Demonstrated remaining production gap

Generic fire/tox group and fixed radius cannot distinguish lingering area occupancy and incremental damage/control; no live area duplication gate or fire objective policy link. Current profile matcher cannot certify actual engulfed window. Common dispatch/payment/terminal gap.

### Implementation-ready additive edit

Use actual fire liquid template plus current compatible position/occupancy evidence if available to score credible sustained effect separately from initial explosion; unknown area extent not fabricated. Reuse same family assessment at final native contact, preserve safety. Add fire objective link with active selected talent and native progress readback, not number of predicted kills.

### Native objective / progress

zealot_kills_with_fire_grenade increments by unique engulfed enemies recorded on stop of native 10s buff, not death count. Preserve native allowed profile names and delayed readback.

### Native references
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua:106-117` - zealot_fire_grenade
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/fire_grenade.lua:1-22` - fire_grenade generated template and overrides
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua:8-269,271-433` - generate_base_template: action_inputs, hierarchy, wield/aim/throw/stop/unwield
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/player_projectile_templates.lua:286-314` - fire_grenade projectile definition
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_zealot.lua:319-322,452-455` - native grenade settings
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_grenade_explosion_templates.lua:102-122` - fire_grenade initial explosion
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/liquid_area/liquid_area_templates/player_liquid_area_templates.lua:5-22` - fire_grenade liquid area
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/liquid_area/liquid_area_extension.lua:900-939` - actual liquid entering buff and stat observation
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/zealot_buff_templates.lua:1390-1439` - grenade trigger / zealot_enemies_engulfed_by_flames
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:5223-5237` - zealot_kills_with_fire_grenade
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/achievements/achievement_definitions.lua:749-759` - fire grenade achievement

### Exact production and acceptance ownership

Shared owner and exact function references above; additive units: `C01-HOLD`, `F03-SETTLE`, `F01-ECONOMY`, `S03-BUDGET`, `A03-FG`, `A05-MATRIX`, `N01-PENANCE`, `C02-CONTEXT`, `R01-NATIVE-RECEIPT`.

Original FG CSV row 44, physical line 45; exact required `fg18_full_zealot_grenade_ability_zealot_fire_grenade` in `test_fg16.lua` absent. Shared phase assertions below plus these individual assertions:
- initial hit vs liquid field / exit burn; known overlap or unknown
- native 10s unique target counter (duplicate ticks not duplicate target), correct owner
- one release and exact resource, manual cancellation

External evidence: Actual server projectile/child/area/impact/effect, native progress and current runtime outcome require fresh exact-candidate evidence. Static native callback defines semantics, not actual execution. Unknown local visibility of exact server effect does not establish success.

## 10. ogryn_grenade_box

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED; original omission resolved. Native template: `ogryn_grenade_box`; current policy kind: `rock`.

### Actual inherited / generated native behavior

Finite 3 base charges. Native standard wield total .7 and both release chain .9. Plain root delete_on_impact and direct profile, no normal explosion. conditional_cluster references cluster data but actual callback requires ogryn_basic_box_spawns_cluster keyword; distinct super-armored branch only if corresponding damage_settings and keyword exist. Child spawn is server-owned; root cost not multiplied by children. Actual root impact stats distinct from blast/child effects.

### Confirmed production support

Existing kind rock direct selected Actor check and high-value specialist selection appropriate for direct-only mode. Keep native controls and actual root timing.

### Demonstrated remaining production gap

Both box and rock share kind rock and ground group can be accepted by generic valuable / impact_worthy54 even if native selected plain box has no area effect. Cluster variant may be rejected or scored only as direct despite active cluster. Current reserve helper and urgent-last-rock are keyed kind rather than exact Rock ID. No active box streak/corruptor policy link. Common receipt gap.

### Implementation-ready additive edit

Within F01 build exact box profile from live weapon template and actual owner keyword; require actual selected direct actor for plain box, forbid ground-only credit. Conditional cluster uses bounded expected area only when native branch enabled; do not guarantee child outcomes. Restrict renewable/urgent Rock exception to exact native friend rock identity (ordinary valuable direct emergencies remain available via ordinary rules). Extend N01 for actual box projectile streak and eligible native mission object only when normal manual-object/mission safety allows.

### Native objective / progress

ogryn_2_killed_corruptor_with_grenade_impact requires corruptor_body and box/cluster weapon on native hook_kill. Streak stat at ST6522 counts concluded root projectile elite/special impact, four consecutive at difficulty4 and resets on miss, not kills despite name. Preserve native mission/difficulty gating and actual progress.

### Native references
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua:140-151` - ogryn_grenade_box
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_box.lua:1-18` - ogryn_grenade_box generated template and overrides
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua:8-269,271-433` - generate_base_template: action_inputs, hierarchy, wield/aim/throw/stop/unwield
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/player_projectile_templates.lua:470-498,1043` - ogryn_grenade_box projectile definition
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/player_projectile_templates.lua:973-1043` - conditional_cluster shared data
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/projectile_damage/projectile_damage_extension.lua:665-733,736-806,924-945` - on_impact cluster branches; _spawn_cluster; concluded stats
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/ogryn_buff_templates.lua:3150-3175` - cluster amount modifiers
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:6096-6120,6522-6573` - corruptor and consecutive elite/special root hit stats
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/achievements/achievement_definitions.lua:1188-1206` - box streak objective
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/achievements/achievement_definitions.lua:2913-2919` - ogryn_2_killed_corruptor_with_grenade_impact

### Exact production and acceptance ownership

Shared owner and exact function references above; additive units: `C01-HOLD`, `F03-SETTLE`, `F01-ECONOMY`, `S03-BUDGET`, `A03-FG`, `A05-MATRIX`, `N01-PENANCE`, `C02-CONTEXT`, `R01-NATIVE-RECEIPT`.

Original FG CSV row 49, physical line 50; exact required `fg18_full_ogryn_grenade_ability_ogryn_grenade_box` in `test_fg16.lua` absent. Shared phase assertions below plus these individual assertions:
- plain no-cluster ground rejection; exact actor direct
- keyword off/on conditional child creation; no new charge for children
- native root hit streak and miss reset, corruptor stat, no generic ground benefit

External evidence: Actual server projectile/child/area/impact/effect, native progress and current runtime outcome require fresh exact-candidate evidence. Static native callback defines semantics, not actual execution. Unknown local visibility of exact server effect does not establish success.

## 11. ogryn_grenade_box_cluster

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED; original omission resolved. Native template: `ogryn_grenade_box_cluster`; current policy kind: `rock`.

### Actual inherited / generated native behavior

Finite 3 charges, standard generated throw with .7 wield and .9 release chains, own inventory and template. Root direct impact has cluster field independent of basic-box keyword; native cluster count base6 plus live stat modifier, optional ogryn_box_of_surprise randomized child templates, server position/timing and actual impact callback. Root hit and child effects must not be merged as one native hit. Ground vs unit contact and delete flags follow actual native callbacks, not generic rock assumptions.

### Confirmed production support

Shared native throw admission, selected contact check, finite reserve and camera ownership. No separate input writer needed.

### Demonstrated remaining production gap

Shared rock policy ignores guaranteed cluster branch and actual child effect class; using generic group/direct-only valuation does not compare the extra native effect. Root streak may not be satisfied by child hits. Current effect window recognizes only selected profile aliases and remains local-only. Shared payment and terminal gap.

### Implementation-ready additive edit

Add exact cluster branch profile to F01, shared with base conditional cluster when enabled; compare actual root direct plus conservative child-effect opportunity without simulating random placements or treating randomized child effect as certain. Keep separate root versus child evidence and one exact payment. Restrict Rock-only renewable/urgent rules. Add same native streak/corruptor links with proper root contract.

### Native objective / progress

Both box native stats match either weapon/template; root projectile concluded elite/special impact is necessary for streak. Do not credit child explosions or charge consumption as root hit. Native stat readback only.

### Native references
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua:152-163` - ogryn_grenade_box_cluster
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_box_cluster.lua:1-18` - ogryn_grenade_box_cluster generated template and overrides
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua:8-269,271-433` - generate_base_template: action_inputs, hierarchy, wield/aim/throw/stop/unwield
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/player_projectile_templates.lua:973-1043` - ogryn_grenade_box_cluster projectile definition
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/player_projectile_templates.lua:441-469` - ogryn_grenade_box_cluster_grenade child
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/projectile_damage/projectile_damage_extension.lua:665-733,736-806,924-945` - actual cluster impact and child spawning; root stats
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_grenade_explosion_templates.lua:336-359` - cluster child explosion
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/ogryn_buff_templates.lua:3150-3175` - cluster count modifiers
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:6096-6120,6522-6573` - box streak/corruptor
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/achievements/achievement_definitions.lua:2913-2919` - ogryn_2_killed_corruptor_with_grenade_impact

### Exact production and acceptance ownership

Shared owner and exact function references above; additive units: `C01-HOLD`, `F03-SETTLE`, `F01-ECONOMY`, `S03-BUDGET`, `A03-FG`, `A05-MATRIX`, `N01-PENANCE`, `C02-CONTEXT`, `R01-NATIVE-RECEIPT`.

Original FG CSV row 50, physical line 51; exact required `fg18_full_ogryn_grenade_ability_ogryn_grenade_box_cluster` in `test_fg16.lua` absent. Shared phase assertions below plus these individual assertions:
- unconditional cluster vs base conditional; live cluster stat/randomized keyword
- root direct and separate child evidence; one charge regardless child count
- root streak and native miss reset at actual difficulty

External evidence: Actual server projectile/child/area/impact/effect, native progress and current runtime outcome require fresh exact-candidate evidence. Static native callback defines semantics, not actual execution. Unknown local visibility of exact server effect does not establish success.

## 12. ogryn_grenade_frag

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED; original omission resolved. Native template: `ogryn_grenade_frag`; current policy kind: `big_frag`.

### Actual inherited / generated native behavior

Finite 1 base charge (actual extra-max stat may alter); standard throw wield total1, release chain .6. Native fuse time2, impact-triggered .9, min lifetime .6, distinct impact vs native explosion radius16. Native on_grenade_thrown opens 5s kill tracker; only actual on_minion_death damage_type grenade_frag counted; stop emits if >=25. Do not infer this statistic from all root damage profiles or a small group.

### Confirmed production support

Existing kind big_frag and conservative last-charge/crowd preference; valid exact native release graph. Penance link exists minimum_cluster7, which is an opportunity rule, not native stat requirement.

### Demonstrated remaining production gap

Generic 3-radius cluster and reserve can miss or misprice actual large native effect; 7 minimum_cluster does not establish 25 qualifying deaths and should not be portrayed as exact penance threshold. Native effect/kill window distinct from root payment. Shared receipt/cancel gap.

### Implementation-ready additive edit

Use actual effect footprint and conservative eligible kill-value forecast for big_frag, never guarantee kills. For explicit penance bonus use native 25 threshold as evidence target and distinguish predicted potential from actual five-second count, without changing ordinary resource safety. Preserve finite last-charge rule; only actual native opportunity can justify reserve exception.

### Native objective / progress

ogryn_grenade_frag_group_of_enemies achievement uses stat ogryn_grenade_frag_group_of_enemies_killed, actual native five-second buff stop >=25 matching death events. No stat from generic group seven or estimated damage.

### Native references
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua:128-139` - ogryn_grenade_frag
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_frag.lua:1-17` - ogryn_grenade_frag generated template and overrides
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua:8-269,271-433` - generate_base_template: action_inputs, hierarchy, wield/aim/throw/stop/unwield
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/player_projectile_templates.lua:144-174` - ogryn_grenade_frag projectile definition
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_grenade_explosion_templates.lua:291-315` - ogryn_grenade_frag native explosion
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/ogryn_buff_templates.lua:1265-1300` - on_grenade_thrown and ogyrn kill-window buff
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:6311-6325` - ogryn_grenade_frag_group_of_enemies_killed
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/achievements/achievement_definitions.lua:1230-1241` - ogryn_grenade_frag_group_of_enemies

### Exact production and acceptance ownership

Shared owner and exact function references above; additive units: `C01-HOLD`, `F03-SETTLE`, `F01-ECONOMY`, `S03-BUDGET`, `A03-FG`, `A05-MATRIX`, `N01-PENANCE`, `C02-CONTEXT`, `R01-NATIVE-RECEIPT`.

Original FG CSV row 51, physical line 52; exact required `fg18_full_ogryn_grenade_ability_ogryn_grenade_frag` in `test_fg16.lua` absent. Shared phase assertions below plus these individual assertions:
- finite last charge; actual distinct native impact/fuse and effect scope
- native 5s kill window and 25 qualifying deaths vs mere hits
- actual resource/terminal and delayed effect separate

External evidence: Actual server projectile/child/area/impact/effect, native progress and current runtime outcome require fresh exact-candidate evidence. Static native callback defines semantics, not actual execution. Unknown local visibility of exact server effect does not establish success.

## 13. ogryn_grenade_friend_rock

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED; original omission resolved. Native template: `ogryn_grenade_friend_rock`; current policy kind: `rock`.

### Actual inherited / generated native behavior

Native resource regenerates: base 4 charges, cost45 resource per charge, 1 resource/sec, cooldown45. Actual native pause, max, modifier and pool must come from live ability extension. Standard wield .5, aim chains .01 and release .4; projectile direct delete_on_impact, no native ground blast. Exact friendly rock impact profile and real actor contact. Native kill stat matches elite/special and exact weapon. The native friend_grenade_replenishment buff is a HUD/ready indicator, not a second restore mechanism (1173-1263). Optional ogryn_replenish_rock_on_miss is a cooldown-gated server proc on on_player_projectile_finished: exact Rock only; rejects hit with zero weakspot hits, otherwise restores one charge. Thus miss OR weakspot hit can restore, not every hit. No intentionally missed throw is justified.

### Confirmed production support

Resource142.renewable_throw_payment / replenishes_after_use already use native cost and modifiers; Policy.replenishing_rock_target checks a bounded nearly-replenished reserve exception. Existing direct-impact and confirmed urgent sniper logic are useful; keep them. No need universal grenade timing.

### Demonstrated remaining production gap

Only last charge near-refill has a dedicated replacement-aware path; full renewable pool receives modest generic priority but candidate kind rock still shares plain box/cluster rules and ordinary ground branch can award nonexistent area damage when not in replenishing strategy. Also common receipt/debit gap can miss debit masked by regeneration or zero-cost native use.

### Implementation-ready additive edit

Require selected native rock direct actor for all strategies, not only replenishing_rock. Preserve existing live direct and urgent threat checks. At full/capped pool or naturally recoverable next charge, use existing Resource.observe/priority_bonus to distinguish opportunity cost for already worthy direct contact; do not spend on negligible benefit or invent fixed interval. Restrict Rock exceptions by exact ID and native live resource. Exact cost observation independent from regeneration. Account for actual cooldown/talent and confirmed projectile-finished restore as a separate event; do not assume refund in admission, do not misclassify net-zero resource as no dispatch, and do not propose intentional misses.

### Native objective / progress

ogryn_grenade_rock_elites_or_specialists native hook_kill with eligible breed and exact template. Existing link preserved; do not infer kill from local contact or resource mutation.

### Native references
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua:164-177` - ogryn_grenade_friend_rock
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_friend_rock.lua:1-20` - ogryn_grenade_friend_rock generated template and overrides
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua:8-269,271-433` - generate_base_template: action_inputs, hierarchy, wield/aim/throw/stop/unwield
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/player_projectile_templates.lua:499-528` - ogryn_grenade_friend_rock projectile definition
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:6288-6310` - ogryn_grenade_rock_elites_or_specialists
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/projectile_damage/projectile_damage_extension.lua:433-733,924-945` - direct impact and concluded projectile stats
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/ogryn_talents.lua:219-246,1931-1954` - ogryn_grenade_friend_rock and replenish-on-miss talent
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/ogryn_buff_templates.lua:1173-1263,2632-2681` - HUD charge indicator versus actual projectile-finished restore proc

### Exact production and acceptance ownership

Shared owner and exact function references above; additive units: `C01-HOLD`, `F03-SETTLE`, `F01-ECONOMY`, `S03-BUDGET`, `A03-FG`, `A05-MATRIX`, `N01-PENANCE`, `C02-CONTEXT`, `R01-NATIVE-RECEIPT`.

Original FG CSV row 52, physical line 53; exact required `fg18_full_ogryn_grenade_ability_ogryn_grenade_friend_rock` in `test_fg16.lua` absent. Shared phase assertions below plus these individual assertions:
- capped, partial, last near-refill and pause/unknown modifier; only real eligible contact
- native direct hit vs ground reject in every strategy
- actual root dispatch and cost even same-frame regen/free use; stat on true kill
- refund talent absent/present, cooldown, ordinary hit with no weakspot vs miss/weakspot; actual restore not inferred from hit forecast

External evidence: Actual server projectile/child/area/impact/effect, native progress and current runtime outcome require fresh exact-candidate evidence. Static native callback defines semantics, not actual execution. Unknown local visibility of exact server effect does not establish success.

## 14. broker_tox_grenade

**Disposition:** CONFIRMED_PRODUCTION_CHANGE_REQUIRED; original omission resolved. Native template: `tox_grenade`; current policy kind: `tox`.

### Actual inherited / generated native behavior

Finite base2, inventory grenade_tox -> native weapon tox_grenade -> projectile broker_tox_grenade. Wield aim chain .5/.2. Native impact-triggered fuse and separate kill lifetime, skip_fuse_reset, explosion then liquid field lifetime15. Tox in-liquid interval adds or refreshes actual neurotoxin_interval_buff3/toxin_death_explosion/hit_mass_reduction_debuff according to native current stacks; native hit-mass multiplier affects melee. Fire and Tox do not share effect contract. Actual area entering buff stat records owner and exact area name, not damage tick count.

### Confirmed production support

Existing kind tox and native geometry; current Effect73 recognizes broker_tox_grenade profile only as LOCAL_ONLY. No need competing chemical controller.

### Demonstrated remaining production gap

Current common fire/tox candidate and AoE impact_value use group counts rather than incremental effect against actual stack/area state; effect receipt cannot prove field entry or native tox buff. Active chem bomb achievements not linked in Policy.penance_links. Common local dispatch and payment/terminal gap.

### Implementation-ready additive edit

Use same F01 family evaluator with exact tox area and known active stacks/buff evidence when observable; value distinct native benefits and avoid redundant coverage, treat unknown conservatively. Do not copy Needle Pistol modes or create new chemical observation hook. Reuse existing native progress owner for chem_bomb_1/2 and correct shared stat; record effect evidence independently of throw.

### Native objective / progress

broker_enemies_affected_by_chem_bomb_1/2 share broker_enemies_affected_by_chem_bomb, native hook_liquid_area_entering_buff_added_on_enemy and exact area_template_name broker_tox_grenade. No synthetic increments or treating predicted field size as actual entrants.

### Native references
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua:243-254` - broker_tox_grenade
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/tox_grenade.lua:1-27` - tox_grenade generated template and overrides
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua:8-269,271-433` - generate_base_template: action_inputs, hierarchy, wield/aim/throw/stop/unwield
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/player_projectile_templates.lua:315-347` - tox_grenade projectile definition
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_broker.lua:198-201` - tox grenade charge and stack settings
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/broker_talents.lua:668-703` - broker_blitz_tox_grenade
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_grenade_explosion_templates.lua:160-186` - broker_tox_grenade explosion
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/liquid_area/liquid_area_templates/player_liquid_area_templates.lua:23-41` - broker_tox_grenade liquid area
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua:1524-1571` - broker_tox_grenade_in_liquid_buff; hit_mass_reduction_debuff
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/liquid_area/liquid_area_extension.lua:907-939` - liquid entering buff stat
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:7114-7132` - broker_enemies_affected_by_chem_bomb
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/achievements/achievement_definitions.lua:1842-1869` - chem bomb achievements 1/2

### Exact production and acceptance ownership

Shared owner and exact function references above; additive units: `C01-HOLD`, `F03-SETTLE`, `F01-ECONOMY`, `S03-BUDGET`, `A03-FG`, `A05-MATRIX`, `N01-PENANCE`, `C02-CONTEXT`, `R01-NATIVE-RECEIPT`.

Original FG CSV row 55, physical line 56; exact required `fg18_full_broker_grenade_ability_broker_tox_grenade` in `test_fg16.lua` absent. Shared phase assertions below plus these individual assertions:
- exact item/template/projectile aliases, delayed effect versus contact
- native entering buff and existing stack/refresh, melee synergy distinct from fire
- both achievement IDs same native stat, no duplicate progress attribution

External evidence: Actual server projectile/child/area/impact/effect, native progress and current runtime outcome require fresh exact-candidate evidence. Static native callback defines semantics, not actual execution. Unknown local visibility of exact server effect does not establish success.

## Additive implementation units

No new standalone production or acceptance controller. All nine extensions keep parent priority and dependencies; C02 and R01 are review-only compatibility constraints.

### C01-HOLD (P0) - FG_02 exact throwable cancellation ownership

grenade_cancel25 retains exact native overhand HOLD and requests block_cancel in permitted paths, including physical previous/quick wield and a narrow dodge handoff. Its new-pending guard rejects many manual/defense/epoch-change cases while Policy.step done clears owned hold flags. A still-live exact overhand aim can interpret false HOLD as legal release rather than cancellation. Existing pending generation comparison (3507-3510) is limited to shields or physical cancel: an ordinary synthetic cancel can continue against same-named replacement aim. InputRuntime release exactness bypass for manual_wielded must not borrow a physical generation without an explicit valid adoption. Preserve existing physical control, do not keep an old HOLD into a new native owner; underhand false RMB is stop, not the LMB release edge.

**Dependencies:** C02-CONTEXT.

**Required edits**
- Capture the exact currently owned native aim generation before advancing intent/epoch or clearing tx; retain only the necessary existing synthetic overhand cancellation hold through same-generation native stop/retirement. Reuse grenade_cancel25, not a separate writer.
- In grenade_cancel25 apply the existing pending generation equality guard to all ordinary throwables too, not only shield/physical cases. Fail closed if exact native owner no longer matches. Distinguish underhand RMB stop from overhand false HOLD release.
- In _sa_parse_input and Policy.step route live owned overhand cancellation before generic done/clearing in defense/manual/UI/physical takeover branches where still valid; deliver actual physical commands unchanged, do not block genuine player release or native interruption. For manual_wielded require explicit current-owner adoption before using automatic release predicate.
- Retire uncommitted request immediately if no matching live owned aim. Cancel pending on actual generation/slot/context replacement; do not extend stale hold or restore wrong previous owner.

**Caller changes**
- Existing Core integration and coordinator -> InputRuntime; P.step must not unconditionally drop live owned hold before native cancel arbitration.

**State invariants**
- One writer; manual priority; no false HOLD release from abort; exact current owner only; never retain hold through invalid world or another generation.

**Preserve**
- Current guard/dodge/emergency protections, over/underhand edges and native return path.

**Risk**
- Suppressing a real physical release, carrying hold into replacement aim, accidental extra throw.

**Development completion**
- All same-owner and replacement-owner early exits route through exact existing cancellation owner; no new writer; preserve prior shield-pistol and melee contracts.

**Future independent acceptance**
- Rejected admission, reload/interact/defense/previous and quick wield, death/disable, replacement same name, underhand stop, physical LMB/RMB/G overlap; raw held input and native terminal must agree.

**Exact existing source / acceptance functions**
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:3431-3582` - grenade_cancel25
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:2284-2368` - step / done
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesInputRuntime.lua:62-141,230-270` - bind native release/cancel
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:3767-3777,3839-3842,4316-4384,4696` - manual and defense early exits; _sa_parse_input
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:346-350` - existing input integration

### F03-SETTLE (P2) - FG_02 throwable dispatch/payment/terminal extension

InputRuntime stores charge/resource baseline on the G activation edge (236-243); release branch (261-264) stamps only fixed time. resource_spent18 compares any lower value in the same pool, while P.step latches it from any non-press phase (1913-1919). A matching throw marker plus such an earlier debit is sufficient for settle_native_activation18 (1860-1866). There is no exact release-payment attribution, legal free-use receipt, or durable terminal receipt if the running object disappears before the sample. settle_before_yield18 can mark completed on local dispatch before native action terminal. The wait-throw/return-native branches (2324-2343) can mislabel real emission as unconfirmed if sample is missed; timeout is not terminal. Do not equate server success with local discharge.

**Dependencies:** C01-HOLD, C02-CONTEXT, F02-ASSAIL, R01-NATIVE-RECEIPT.

**Required edits**
- At exact final release, verify selected native item/pool and exact admitted aim. Capture release-specific baseline and action-context linkage separately from G/equip baseline. Preserve same active anchor and actual native action_input_is_currently_valid; never allow a duplicate release edge.
- Extend existing throw_observation18 with separate admission, local dispatch and terminal observations. Keep exact native expected throw action/context and running object checks; store scalar receipt while live. If the running object disappears before a sample, record terminal from the existing action observation boundary before retirement (ActionHandler._finish_action / stop_action path); extend existing observer where necessary, not a second hook. If exact native transition unavailable, leave unknown.
- Observe actual consume_ability_usage_cost in the same local native dispatch/ability pool with actual return and pre/post state when available; distinguish zero-cost free_ability_use from rejection, independent restore/regen from payment, and extra child dispatch from extra cost. Never infer payment from any earlier decrease or another pool. Keep actual server projectile identity/effect separate from local _spawn_at_time clearing.
- Restrict throwable path in resource_spent18, owned_observation18, settle_native_activation18, settle_before_yield18, P.step wait-throw/return-native and finish to exact linked receipts. Latch admission, release, emitted, paid/free, terminal, cancelled/unknown separately. Do not equate timeouts, animation name or local dispatch with complete effect or terminal. On manual takeover retire input now, retain only bounded passive scalar receipt if context remains valid; no restore against replacement.
- Open effect73 window for confirmed local dispatch only, not action start. Keep its bounded LOCAL_ONLY semantics and native stat readback; use actual separate deployment/fog/area/child or effect evidence when native observation is available. If absent record UNKNOWN rather than fabricate server proof. No guessed TTL extension or target native handle retention.

**Caller changes**
- InputRuntime -> coordinator observation -> existing P.step and finish/bridge; ordinary and dedicated non-throwable paths unchanged; coordinate C01 hold before retirement; use shared R01 receipt vocabulary only, not shooting_status for G.

**State invariants**
- Same generation and selected pool, one dispatch root and one payment event, actual free use separate; terminal and effects separate; no receipt reuse, no fake progress; cancellation before vs after dispatch distinguished.

**Preserve**
- FG01 dedicated buff and shield settlement, Assail, Missile Launcher, ordinary F, manual throw and native return; no new hooks/ledgers.

**Risk**
- False failure from same-frame refund, double charge for extra projectile, false completion after earlier unrelated debit, retaining stale action.

**Development completion**
- All 14 item routes use same corrected exact native throwable settlement with per-family effect requirements; no generic debit/name-only terminal; all negative outcomes explicit.

**Future independent acceptance**
- Same-pool unrelated debit, free-use, extra projectile, same-frame replenish, rejected release, pre/post dispatch cancel, late native terminal, unknown server field, repeated input, exact current generation.

**Exact existing source / acceptance functions**
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesInputRuntime.lua:101-141,230-270` - bind native aim and release, edge baseline
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:2847-2851,2921-3023,4316-4384,4419-4518` - resource_spent18; throw_observation18; settle_before_yield18; effect73_open; finish; _sa_parse_input
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:1845-1925,2284-2368` - done; owned_observation18; settle_native_activation18; step
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesEffect.lua:1-156` - existing local effect ledger

### F01-ECONOMY (P3) - FG_02 selected native effect and replenishment value

Shared generic grenade candidate and fixed group footprint do not account for actual conditional area/direct/utility effect or selected native replenishment; see individual records.

**Dependencies:** F02-ASSAIL, F03-SETTLE.

**Required edits**
- In abilities resolve exact selected native projectile using existing native template/ActionUtility contract. Carry scalar profile based on actual root, enabled conditional effect, native effect/area parameters, live owner buff/stat and resource mode. Unknown disables additional value, not mandatory safety. Do not assume identical ability name and projectile.
- Thread same profile through candidate, M.impact_worthy54/boss_grenade_worthy66/direct_impact_worthy14614, projectile final group evaluation and continue_grenade18; use current native effect family rather than fixed generic radius. Keep existing conservative geometry/FOV/rescue/forbidden gates and retained target/anchor. No exact server target/damage forecast.
- Extend existing AoE value/anchors and candidate only for eligible native area families. Plain box and Rock are direct-only unless exact enabled conditional cluster branch; cluster value only when actually native-enabled. Separate arc initial root/capped chain, native mine job, smoke fog, fire and tox persistent fields, Krak sticky vs actual fuse, ordinary frag and large frag. No blanket threshold or generic group credit. Use known current area/control/coverage if observable, unknown otherwise.
- In ability_regen18 and Resource.observe distinguish actual native continuous pool (Rock) from charge-only timed talent callbacks (Veteran/Adamant); use exact selected live active buff/timer only when observable. Never count unrelated capacitance, random kill proc or future refund as guaranteed grenade replenishment. Keep measured native pause/modifiers/current max, finite reserves and existing direct urgent checks. Restrict Rock-specific renewable exception to exact native friend rock.
- For Krak native no-impact eligibility distinguish source 2+1s plus native lag versus existing 2.5s forecast bound; retain conservative unsupported auto airburst route until exact full-horizon evidence, not global cap change. Preserve supported Frag and sniper strategy.
- Individual required edits are normative scoped extensions in INVENTORY_DELTA.records; all 14 use existing shared owner, not one controller per family.

**Caller changes**
- Current policy candidate -> existing AoE/planner -> projectile and continue_grenade18; Resource current snapshot; N01 objective bonus uses actual qualifying native effect, not generic type.

**State invariants**
- No additional unsafe admission; no imaginary area or credit; no guessed regen; preserve finite scarce reserves and real renewable capacity; no manual camera takeover.

**Preserve**
- Current exact native action graph, retained anchor/retry and safety/manual gates; existing Rock direct and urgent threat logic; prior FG01 economics.

**Risk**
- Overestimating persistent/child effect, unverified native effect footprint, excessive rays or treating future random refill as certain.

**Development completion**
- Every record-specific edit implemented against one existing evaluator; root/direct/conditional/area values distinct; no universal cooldown or threat count; unknown safe.

**Future independent acceptance**
- Actual selected talent on/off, finite vs timed vs continuous native refill, pause, capped pool, conditional cluster, direct ground rejection, persistent field overlap, native effects and ordinary vs special cases; measured performance later.

**Exact existing source / acceptance functions**
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:441-558,1214-1240,1268-1449,2697-2742` - ability_regen18; abilities; throw_template; projectile; continue_grenade18
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:20-91,744-815,1364-1510` - impact_worthy54; boss_grenade_worthy66; direct_impact_worthy14614; candidate
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesAoE.lua:11-76` - eligible; impact_value; anchors
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesResource.lua:8-55,62-109,211-235` - regenerates; renewable_throw_payment; observe; priority_bonus
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPenanceBallistics.lua:11-42` - free_flight

### N01-PENANCE (P3) - FG_02 exact native objective eligibility and readback

Current links omit specific native grenade objectives or use base talent/incorrect Blitz eligibility; generic contact/payment cannot establish native progress.

**Dependencies:** F03-SETTLE, F04-DISCHARGE, F04-DOCTRINE, F04-WHISTLE, F04-BASE-SKULL, FG01-SKULL-ORDER.

**Required edits**
- Apply all per-record exact objective predicates from inventory delta, not generic grenade kind. Arc malfunction requires actual relevant passive (or independent discharge owner), Adamant cluster requires actual tracker, mine duration requires native buff stop, smoke uses native engulfed counter, Krak actual armor-breed kills, Fire native unique engulfed targets, box root streak/corruptor and Rock actual kill, large Frag native 25-death window, Tox actual area entry.
- In applicability and smart_build_optimizer correct Veteran unbounced native eligibility: exclude Smoke, not Krak; retain native setup scope, direct unlock. Keep Krak automated unbounced geometry unsupported unless exact full-horizon native contract can be witnessed. Do not grant unrelated active-build or talent score merely by selected generic ID.
- Add missing exact achievement/stat IDs only from actual native definitions and correct live talent/mission/difficulty predicates. Existing direct/field or group policy supplies opportunity, not completion. Preserve existing qualifying thresholds and native stat definition. Link to existing F03 exact transaction attempt, capture current progress baseline and matching selected ability/owner.
- In existing smart_auto_penance process_attempts and effect-active path distinguish delayed native stat result from local dispatch/terminal. Observe actual stat/achievement and retain bounded pending attempt only while relevant; timeout/unknown does not increment progress or authorize duplicate speculative retry. No artificial stat, no competing progress writer.

**Caller changes**
- Existing applicability/optimizer -> native current objective selection -> P.penance_links/candidate -> current attempt/readback owner; F03 receipt is attempt, not native achievement.

**State invariants**
- Actual native stat/achievement only; correct owner/mission/talent/difficulty; no duplicate progress for child projectiles, no generic cast success; no new build mutation.

**Preserve**
- Existing managed preset, opt-in and native stats; prior FG01 and delegated companion objective rules.

**Risk**
- Wrong achievement ID, synthetic counts, overconservative blocking legitimate ordinary use, indefinite pending attempt.

**Development completion**
- All assigned native applicable objective links and setup corrections source-supported; unknown effects remain not verified; no repeated intent while current native pending result valid.

**Future independent acceptance**
- Native objective progress before/after, wrong talent/class/difficulty/mode, direct unlock vs incremental stat, negative/retry/timeout, multiple child events and unique target semantics.

**Exact existing source / acceptance functions**
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:200-270,672-707,1384-1436` - penance_links; penance_candidate; candidate objective branches
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:1229-1240,1338-1363,1622-1665,3295-3354,3982-3999` - special_fuse; projectile; active objective selection; context; penance snapshot
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua:397-425,472-512,650-707,766-787` - native setup and any-of mappings
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_build_optimizer.lua:145-162,689-780` - native exclusions; search_tree
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua:200-303,409-503` - API.capture_attempt; API.note_attempt; attempt_effect_active; process_attempts; progress readback

### S03-BUDGET (P3) - FG_02 optional native family forecast work

Coordinator gather and candidate calls are repeated for default and penance snapshots; continue_grenade18 has bounded probes. Reuse existing Core cooperative budget for optional family value and repeated scans only, with distinct validity/FOV filtering. Mandatory native release/cancel/terminal and emergency/manual protection never gated by optional budget. Recheck exact live context and release geometry; no measured performance claim.

**Dependencies:** C02-CONTEXT, M01-POWER, F02-ASSAIL.

**Required edits**
- Use existing cooperative budget for added optional per-family candidate work and repeated default/penance geometry; reuse valid scalar group/profile evidence only with matching context/FOV/selection. Preserve bounded native collision sampling; do not silently reduce coverage of mandatory release/cancel checks.
- If budget exhausted, skip optional new decision or fallback to already verified ordinary decision, not a forced release. No independent scheduler or performance target change.

**Caller changes**
- Coordinator gather -> Policy.candidate -> existing Core begin_optional/finish_optional; existing mandatory path unaffected.

**State invariants**
- Critical native input/receipt/defense never starved; no stale snapshot; no measured compliance claim.

**Preserve**
- Existing 3ms objective and all other budget parents.

**Risk**
- Starvation, stale geometry, duplicate native scans.

**Development completion**
- No second budget; optional paths share owner and preserve native release checks.

**Future independent acceptance**
- Future equivalent-work, dense scenes, rays, tail cost and emergency/manual acceptance using existing 170/20/12 evidence.

**Exact existing source / acceptance functions**
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:893-1012,1268-1449,2697-2742,3982-3999` - gather; projectile; continue_grenade18; optional penance snapshot
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:1364-1510` - candidate
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesAoE.lua:11-76` - anchors and value
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatPerformanceBudget.lua:18-54,56-110,138` - existing optional cooperative budget

### C02-CONTEXT (P0) - FG_02 lifecycle compatibility constraint

No new independent context defect isolated; new throwable receipt and area observations must honor existing native owner lifetime.

**Dependencies:** none added.

**Required edits**
- Retain only bounded scalar native observation identity and effect readback scoped to current owner; use existing context reset/disable/unload cleanup and immediate world acquisition. No cross-callback Actor/World/extension retention. Retire on death/respawn, owner/item/world replacement.

**Caller changes**
- F03 observation and F01 optional scalar profiles use existing lifecycle boundaries.

**State invariants**
- No native call after context retirement; no new global/native cache.

**Preserve**
- All prior C02 fixes and lifecycle teardown.

**Risk**
- Native stale reference or resurrected receipt.

**Development completion**
- New fields have explicit retirement; no new native cache or writer.

**Future independent acceptance**
- World replacement, disable, unload, respawn, late callback and valid reentry.

**Exact existing source / acceptance functions**
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:308-321,3320-3354,3644-3685` - world; _sa_context_lost; _sa_parse_input
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesEffect.lua:1-156` - bounded effect ledger

### R01-NATIVE-RECEIPT (P1) - FG_02 compatibility with exact ranged receipt owner

Review-only boundary: grenade dispatch must not be conflated with ordinary ranged shooting statistics or create duplicate observers.

**Dependencies:** C02-CONTEXT, C01-HOLD.

**Required edits**
- Do not add G to ordinary ammo or shot-cardinality ledger. Reuse native action/owner identity contract and existing observation boundary where applicable; F03 owns exact G debit/dispatch/terminal, existing native stats owns effects. Extra grenade/child effects are not additional ordinary shots.

**Caller changes**
- Shared observer if required by F03, not second hook; preserve SmartAbilities release writer.

**State invariants**
- Distinct resource pools, generation and receipt domains; no cross-credit.

**Preserve**
- All RANGED_01-04 contracts, no new input writer.

**Risk**
- Cross-credit, duplicate native hook.

**Development completion**
- No ordinary ammo assumption or generic receipt reuse in G routes.

**Future independent acceptance**
- G while ordinary weapon is active, physical/manual handoff, no false ranged shot.

**Exact existing source / acceptance functions**
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:2921-2954,4419-4518` - throw_observation18 and current receipt intake
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesInputRuntime.lua:230-270` - release edge

### A03-FG (P4) - FG_02 fourteen exact missing historical full-route registrations

All 14 exact historical fg18_full_* keys absent in current direct inventory; generic cancel/admitted-location cases are not full routes.

**Dependencies:** F03-SETTLE, N01-PENANCE, A02-FIRE, A04-JIT, F04-DISCHARGE, F04-DOCTRINE, F04-WHISTLE, F04-BASE-SKULL, FG01-SKULL-ORDER.

**Required edits**
- Register each exact scenario ID in existing direct inventory and actual test_fg16.lua dispatcher; reuse shared native throw adapter and existing admitted-location/cancel scenarios but extend with exact per-record assertions and fresh raw evidence. Use actual selected native identity even when item/template shared.
- Each exact case must exercise preflight, actual native admission, retained location/target, actual one release, exact pool payment/free, native local dispatch, effect-specific evidence/unknown, camera settlement, physical previous-weapon cancel and terminal. Include distinct negative assertions (wrong generation, predispatch cancel, wrong pool, no false progress, duplicate release, late receipt).
- Update current report to consume exact current authenticated phase evidence and case result, never generic partial fixture PASS. Keep native/server-only evidence separate with NOT_VERIFIED if unavailable. Preserve existing 56 denominator, 4 separate input contracts, 6 delegated and inactive separately. No historical PASS reuse.

**Caller changes**
- Existing harness and current report only; no new suite/framework. A05 exact-field intake consumes raw route receipts.

**State invariants**
- Each unique route ID and phase evidence; no fixture duplication as proof; no denominator expansion; no runtime validation executed.

**Preserve**
- All prior A03 FG01 and delegated cases, historical definitions.

**Risk**
- Generic fixture renamed full route, incorrectly passing missing server effect, losing original rows.

**Development completion**
- All 14 exact keys reachable with complete native route assertions and exact evidence schema; no false PASS.

**Future independent acceptance**
- Future authorized exact-candidate native/live witness per phase, negative cases; exact selected talent and actual native outcome for each variant.

**Exact existing source / acceptance functions**
- `validation/FG_LIFECYCLE_143.csv:1-61` - 56 historical route records plus 4 separate input contracts
- `validation/evidence_b18/PENDING_SCOPE_143.json:all` - fg original 56
- `validation/harness/direct.py:41-73` - inventory
- `validation/harness/B16_EXPECTED_CASES_143.json:all` - core/controllers/added registration
- `validation/evidence_b18/EXTRA_INVENTORY_143.json:all` - extra registration
- `validation/harness/test_fg16.lua:237-261,335-451` - fg18_grenade_admitted_location; exact production cancel adapter; fg18_native_overhand_camera_cancel; fg16 cancel scenarios
- `validation/current_acceptance18.py:492-498,552,596` - report exact fg18_full key; historical separate contract inventory

### A05-MATRIX (P4) - FG_02 exact route phase proof intake

Do not count a registered scenario or local throw as proof of all original FG lifecycle columns; no new ranged/melee matrix rows.

**Dependencies:** A02-FIRE, A04-JIT, A03-FG, R01-CONTACT, R01-NATIVE-RECEIPT, R01-HITSCAN-GEOMETRY, R02-STAFF, R03-PLASMA-PLAN, R03-PHOSPHOR-VALUE, R01-CHEM, R04-SHELL-STATE, R04-THUMPER-VALUE.

**Required edits**
- Apply existing exact-field authenticated evidence evaluator to FG route phases; admission, release, payment, effect and terminal have distinct identities and provenance. Preserve all original columns and append exact route evidence in existing framework without changing original denominators.
- Missing registration/assertion, incomplete native proof and external live server result stay distinct. Keep raw current identity, action context, native selected ID, source/hash, occurrence; no transfer of old PASS.

**Caller changes**
- A03 exact route case -> current_acceptance18 report and existing witness intake.

**State invariants**
- No generic PASS, no fabricated native absence, no adding 14 to ranged/melee denominator.

**Preserve**
- All prior A02/A05 range, melee, absence and gate contracts.

**Risk**
- False complete row from partial proof, denominator corruption.

**Development completion**
- 14 rows mapped exactly, original four contract rows separate, no changes to historical matrix counts.

**Future independent acceptance**
- Future raw authenticated exact current case, missing/duplicate/wrong phase receipts and current native evidence.

**Exact existing source / acceptance functions**
- `validation/FG_LIFECYCLE_143.csv:1-61` - 56 historical route records plus 4 separate input contracts
- `validation/evidence_b18/PENDING_SCOPE_143.json:all` - fg original 56
- `validation/harness/direct.py:41-73` - inventory
- `validation/harness/B16_EXPECTED_CASES_143.json:all` - core/controllers/added registration
- `validation/evidence_b18/EXTRA_INVENTORY_143.json:all` - extra registration
- `validation/harness/test_fg16.lua:237-261,335-451` - fg18_grenade_admitted_location; exact production cancel adapter; fg18_native_overhand_camera_cancel; fg16 cancel scenarios
- `validation/current_acceptance18.py:492-498,552,596` - report exact fg18_full key; historical separate contract inventory

## Acceptance requirements

Existing partial fixtures may supply shared adapters only; do not rename a partial case to full route. Every mapped exact scenario needs all shared and individual assertions, authenticated fresh current receipts and independent native effect evidence where observable.
- Selected native identity and current ability item/pool, actual preflight; reject wrong identity or generation.
- Exact native input/wield/aim start and ordered legal overhand or underhand continuation; physical/manual ownership.
- Retained admitted target/location and native current geometry; no unintended release on cancellation.
- One release edge with native action start/context; local dispatch separate from server creation, exact same-pool native payment/free-use and independent restore.
- Native terminal vs timeout, before/after dispatch cancellation, physical previous-weapon and camera settlement; no repeated synthetic input.
- Native effect-specific evidence and actual progress readback separate; unknown remains NOT_VERIFIED, no fixture claim of server effect without witness.

### Existing framework references
- `validation/FG_LIFECYCLE_143.csv:1-61` - 56 historical route records plus 4 separate input contracts
- `validation/evidence_b18/PENDING_SCOPE_143.json:all` - fg original 56
- `validation/harness/direct.py:41-73` - inventory
- `validation/harness/B16_EXPECTED_CASES_143.json:all` - core/controllers/added registration
- `validation/evidence_b18/EXTRA_INVENTORY_143.json:all` - extra registration
- `validation/harness/test_fg16.lua:237-261,335-451` - fg18_grenade_admitted_location; exact production cancel adapter; fg18_native_overhand_camera_cancel; fg16 cancel scenarios
- `validation/current_acceptance18.py:492-498,552,596` - report exact fg18_full key; historical separate contract inventory

## Source-file SHA-256 provenance

Each listed relative path was independently hashed and matched its exact original ZIP member. No production tree modified.

| SHA-256 | Source path |
|---|---|
| `40c3449bc7bb581086bd601cc8f52ed37737e2366532e77dac1473613f661090` | `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua` |
| `18f5c9c3d1e07e0dcc2ae3826092ab6ca28f9ca5ea6786f8ec5afdb2d5eb7ef7` | `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua` |
| `d968919cecb90daf5755e7358cc2f1a2157377cc03e87f0da8f453a8db626b30` | `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_build_optimizer.lua` |
| `5ed4c9e5dec238d19b7c449006ff3987609f897a3fa592364be2ce4e29411517` | `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua` |
| `54dfed19c8522f665f32318287fb7c17657d53b22e8484ced376db1f061db8bc` | `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesAoE.lua` |
| `78d52036456a2c7dc7b12179e6d9c1ddbff75d863f89511e46d9f63aa9f8c877` | `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesEffect.lua` |
| `3a882031e58bd686031c09ce10437334d78a98e9a1cfd6068e89ad426052ba56` | `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesInputRuntime.lua` |
| `02e0956210bdc3c638b584a477b84b7da13974cef1840470d32341e13a5b62a1` | `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPenanceBallistics.lua` |
| `a9cb61bf5adf3101edbe489b4f91af518cfc051d392ea00be1cd6b7213f88b61` | `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua` |
| `8912299c153efbe517b19f125c6cf12da3812aca86f6cd779428d5d519b3688a` | `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesResource.lua` |
| `c3acef350cf1fbb6df39b943f8499209b31e585620a937e13c0ea3b801e06d8d` | `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua` |
| `1fc26803815eb840113bfbf125bd78044b309e800dca0743c82ee96c1a916fc4` | `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatPerformanceBudget.lua` |
| `b8e6b79cab0165579754770781167ff8cf360965e2aabc12e6447bfca14fb7ff` | `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/player_unit_ability_extension.lua` |
| `beeeb32b08b23250808ae1f90ead92e32893d3722c1a5495a4eb6ffa7905210a` | `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/liquid_area/liquid_area_extension.lua` |
| `8a167808e125a3d40a4c4e23aae678be8e642126308ea6794e3eb7a4323094e5` | `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/projectile_damage/projectile_damage_extension.lua` |
| `26bdc34c7421f5921c880ada97aeb8872afa071028e91051a600ec29acc1d82f` | `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/proximity/side_relation_gameplay_logic/proximity_shock_mine.lua` |
| `b0ddab5a3d009e754f437d35d59c18b6f3240f7a9d4d147fbda6755b333dd4a2` | `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/smoke_fog/smoke_fog_extension.lua` |
| `ec9f6a1e46f44b69404500fc346a0ee3baa793430d819cbf8fb29628b5f51d60` | `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_aim_projectile.lua` |
| `1680c8325017f22c404b7bfddcd6a008e26a7464d36c88ea43c7d66b39d5f266` | `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_throw_grenade.lua` |
| `5c4ed203e3d1a910d1fb1eef629211e68ec3464c71d7e368aab7b5c180efa85d` | `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_weapon_base.lua` |
| `d4275a73cbc66937f58a7f96fb0e75fa0c4150b49b8f7cee8e02526e871a54c3` | `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/utilities/action_utility.lua` |
| `e597c9fc3f143a6182c04d9ec2c07bc987ac53deb638f42140570662a278cdfe` | `native_source/Darktide-Source-Code-1.13.4/scripts/managers/achievements/achievement_definitions.lua` |
| `ad839224bf8b7c946f6647a9a2d0927e39daf388ced8ea9f0601c70205d1b50b` | `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua` |
| `31c014d2ab60956b0c830b144a823be81b377f7c000d1f9efe3c101a592efc55` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/adamant_talents.lua` |
| `984fa9c5dbcf47626fa3b35f776005ede4cd47486f57d5f5b435861b41909b38` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/broker_talents.lua` |
| `ab6f14ac95f75237d4cccf6dfd1ff0ee5b99dac73567202a09a81972a4338be8` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/cryptic_talents.lua` |
| `55d14253a43538c42dd18e8b91a34128018ed65c33e3a47de2a9586b7b387415` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/ogryn_talents.lua` |
| `15963eab95d75edf83db5e4e1107a95f273f6d7cbac7db5c8ce463a49fc1b6cb` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/adamant_abilities.lua` |
| `c8141bd2ab9ee7589e48d5118d5993f2c5845a732477e1236e633fab0a0204af` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua` |
| `2b51e2ddc3ac59765ac4644387bf91c90d08fe176e09e1a2674dcba9065033c4` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/cryptic_abilities.lua` |
| `fc228bbd2f5b800d051e5f315c3af3122c7d1cd9b1b75d85dea3c072d87845cc` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua` |
| `d03f2e226d982cf3d94829a3529fca96a2383b07ee0551eaaf0a5bc8f140aa94` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua` |
| `ef5e95ca1435c89850188b856f4457c347cfd222ceb829a733aebdda1da6a6b8` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua` |
| `4e29f25ea10aa83b5c6e0c5dd2cc05a46769478276d144f1a5c80a9d7c1d20e4` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/player_abilities.lua` |
| `60125e9440e62aa88994ef1e051160bd9a7b1b7269ed9620bea564113c346782` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/adamant_buff_templates.lua` |
| `a2d7a4c6b2d4761f5b7b245f4bf104db6d2cbc816a0cb5d49149aa162041431c` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/cryptic_buff_templates.lua` |
| `1bae197e4b5e56bd69f02a9f4bd5d261363597ae3f595d4628360100d95a1529` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/ogryn_buff_templates.lua` |
| `09fddc8a751e4aaeeb48d67162c9cbda5db7b5d1e5c5389cbf72593147c4ed25` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/veteran_buff_templates.lua` |
| `4e856b8ae7d3121fe53ba96de3b9d72b1ab64118e7dd646df0ba9e1cc5b12f61` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/zealot_buff_templates.lua` |
| `deea6baa9c848def306ebe5ba96a523f3bb2e9cdb7f2fa432a7f8964a059ac0c` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/weapon_buff_templates.lua` |
| `c06303de15741c0c2b6bc3cd68e624895790194c7ba0b06124f03addee6907d6` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/explosion_templates/player_grenade_explosion_templates.lua` |
| `971db808135ac83fd81e36f5c7f91dd4f04215404343b40b1dd0ab05d8caf89f` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/base_template_settings.lua` |
| `ace4729483b00af07790ec36c7b6ae2d1b555fd6e806ebed4e26fad736c0e99e` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/adamant_grenade.lua` |
| `1e646200638df31c3604d8c326a275c75798331b51608d3f579cc767705cf553` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/arc_grenade.lua` |
| `60ebbea9a6cb97e82edd7ac886b5a257f5e239c33a1e9c5b525ce065ba41decb` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/fire_grenade.lua` |
| `ffb1d9ac3ee988a6cdcdcf4bcab86d4b1838e43b57d87220adf1fa137aaf3ced` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/frag_grenade.lua` |
| `9fd5e672ac8a6d8d722e8e00921662812c821d3da7b7335733627368859a8531` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/krak_grenade.lua` |
| `3eda9aaac9f3d9641da0e5470e841f1efc3fb1aaf4b8d944ccaa53332466fb56` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_box.lua` |
| `d74abbe381b4a4a3dec4ee8ba6a2ce47cadb5454ba3f3bba15fdd3679f86daaf` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_box_cluster.lua` |
| `25584403fada9540ce050ba41fb921e11ef167f4fcd2ec31b334de3d98b6b299` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_frag.lua` |
| `7da74bc08e4f13b1725e50e8d2fe11816456cf1e018b67827664a6f64dbeed16` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/ogryn_grenade_friend_rock.lua` |
| `bf0c845ce2d9f26ee77dd650f1d7c2dd4b38b2f074ccfa92dff9f881d58f0fab` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/shock_grenade.lua` |
| `419010ecf4d1f41fad32e9ebd24e9181820f46b19260836e06de16ec0e72bd3e` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/shock_mine.lua` |
| `29b335b27a8589ccff51eb1da67b68c97c58fc062ead8a602dec929bb4dbc0ef` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/smoke_grenade.lua` |
| `28678e88e6ef868a7f4a94fadd19a027937bf986c0034a7be86d65f63480962f` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/grenades/tox_grenade.lua` |
| `fa9f873a9079edb2d0558d0be3fa0e4e6a6a3b840551b04fe568c784ddd635bc` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_handleless_weapon_template_generator.lua` |
| `6d3a3b4ce5d4cf417d183dfcf72c7272ae102c87d476c2b8c05982136cc8e38d` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua` |
| `475882bbfbabe2b8d69b87af8682d49a533c76bafdea56b31399e133ff985d39` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/mine_weapon_template_generator.lua` |
| `5694a180ae752a777368cbed441a1dd76fc457a4bfbe8cc1c0e3a760d08f0feb` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_templates.lua` |
| `09549223759a5c758da5ce700b86840042849808e9cacb4367d041954efde69b` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/fx/effect_templates/arc_chain_lightning_source/arc_grenade_chain_lightning_source.lua` |
| `56803d86814b9d0acabe27c34eed315bda1c07fcf55affa572ed731b6bc7f0b7` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/liquid_area/liquid_area_templates/player_liquid_area_templates.lua` |
| `b79be7cae9786c4abc986da835519b7ddd6e3b3ba717725c73e9b0f525b75f7b` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/projectile/player_projectile_templates.lua` |
| `64c3ee944eb151f794f991dadf2ba1ba55d8d4675bde6d616d475ae602420611` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_adamant.lua` |
| `851f6f9a3161d22a18044825133e084829c969c0b423565798b34ad0d5fb99a6` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_broker.lua` |
| `231fce8f6e310b55b0961f2d94738a9be931e25f79b184a85099867b74ab460b` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_cryptic.lua` |
| `689ea3f1e6f90a3fbc44aaf848c316efea96648ea57bc9a9a2bf9d7d742a7568` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_veteran.lua` |
| `69927aece161d9804c5fd27a1ecc370663fca71f5f6357fd8c38ca0dbd8599ee` | `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_zealot.lua` |
| `8ecb2ff88c784e4988f08b5a85bfb9b818b5b1dd92cf64b0a0c869340f033813` | `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` |
| `dbb0c85fb46c71125cb9e89e9daf7041d0b2da1bc29bbacb28f57629400b6a53` | `validation/FG_LIFECYCLE_143.csv` |
| `580f3822dd382a4a2b2bf1e4893853e558118402b7943bdfd673571c781ed191` | `validation/current_acceptance18.py` |
| `efebe5318389a96beb4acbb1d741e313a6e6453fe4ba8d1de133206a1e1c1906` | `validation/evidence_b18/EXTRA_INVENTORY_143.json` |
| `f17fdbc6bd252b1ce5bf100d9dba334829e15e6a34b111e7b07cd5a4ebc6a941` | `validation/evidence_b18/PENDING_SCOPE_143.json` |
| `615a82f9d61b45ecf5797e1a1cd52b9f185aa9223fce33c9f169a43f674f5f4c` | `validation/harness/B16_EXPECTED_CASES_143.json` |
| `5d1ac16612ee213d7ccfe783d5e441c34471bcf21e309edcef2524faed64d979` | `validation/harness/direct.py` |
| `6fda874645aeba0d5c9ce8c162b45fd09af2898c3363454ca2aedf0087b5c812` | `validation/harness/test_fg16.lua` |

## Input artifact identities

| SHA-256 | File |
|---|---|
| `abb17a96ff4b7b74f3f4f9c5d4997369e5d27113d7335178671fe97c48725ec8` | `SMARTTIDE_B18_FINAL_IMPLEMENTATION_WORK_QUEUE.json` |
| `5ff649b631fbad09b2ea9f8359014fee3b5f3041c5f8e9a97a0d93ecd2d65942` | `SMARTTIDE_B18_FINAL_WEAPON_ABILITY_INVENTORY.csv` |
| `87eb8533092d62b70a8b60d88ce3b92e3f891d6d2d180909eecb4363e6605d6e` | `SMARTTIDE_B18_FINAL_STATIC_AUDIT.md` |
| `1e3a4a71e8917c0cad53a4b0a9c434e112bc5e3d725fd5155322fb17ed95e9a6` | `BATCH_RANGED_01_IMPLEMENTATION_UNITS.json` |
| `b7af77abe2903334adc5cc22658f45d24148378ee54bae817541a11384b0f7de` | `BATCH_RANGED_02_IMPLEMENTATION_UNITS.json` |
| `8cdb4de88b6d7ea4a1ae0e87097a6946dc3179bdc62f8ce774fa61e542d6dcdf` | `BATCH_RANGED_03_IMPLEMENTATION_UNITS.json` |
| `0c822bccb1f4fad8ed0de53b0c8a77966c35035206a57f2aef7c14014c73f6f7` | `BATCH_RANGED_04_IMPLEMENTATION_UNITS.json` |
| `340f4db1224efadb4862ad91b6737981f097774223cbe0a7ad44bb63a1e04945` | `BATCH_FG_01_IMPLEMENTATION_UNITS.json` |

## Limitations and workflow

- Static source inspection of supplied 0412-02 only; no candidate execution, LuaJIT, tests, performance or live native results. Canonical production hash inherited from FINAL queue, not recomputed. Source-file provenance verifies exact cited bytes, not Git ancestry.
- Exact native server outcome, actual talent/buff at runtime, external native stat/live observations, current compiled LuaJIT and measured performance remain external evidence. Scope closure refers to assigned source omissions and known source contracts, not actual runtime behavior.
- Krak native direct-unlock eligibility corrected in guidance; current automated no-impact solver remains conservatively excluded because native 3s plus lag horizon exceeds current proven bound. No claim of actual airburst or geometry success.
- FG_01 delegated cryptic_servo_skull_order remains SOURCE_INVESTIGATION_INCOMPLETE; this batch does not reopen it or other historical routes. F02-ASSAIL and FG01-only new units unchanged. No production modification or new standalone unit.

Latest actual B18 state first. P0 production corrections first. After each coherent production change update CURRENT_SCOPE_143.json and WORK_STATE.md, commit and immediately push to smartfamily-143-b18 before next change. Preserve AGENTS.md rule. Separate acceptance infrastructure commits. No executable validation before or after commits/push. Existing final authorized private packaging exception only, no release approval or B19.

No candidate execution or executable validation performed. No runtime PASS claimed.
