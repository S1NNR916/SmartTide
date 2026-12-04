# SMART FAMILY B18 - MELEE_02 focused static source audit

Checkpoint: `0412-02`; branch: `smartfamily-143-b18`; build: `R9_SMM_143_FIX_B18`.

Archive SHA-256 independently computed: `22a8dfc0f35ae99295d2bf9e3ca8f6f84207a9c8f2153ba16aeb09725739934e`. Canonical production fingerprint from original final queue: `ef2ae1a193d43c48b8bbca940a179e027a05eb92ba25c9ccc00487b783785356` (not recomputed in this focused batch).

No candidate execution, validation, compilation, LuaJIT, benchmarks, profiling, determinism, native DLL/game, GitHub or production changes. Read-only independent Python data extraction and manual source analysis were used. No release approval.

## 1. Assignment and coverage

Original CSV filtered on category=MELEE and closure_status=SOURCE_INVESTIGATION_INCOMPLETE, before any delta; select ordinal 16-30. Cross-referenced every selected key with original final queue source_investigation_omissions, and checked disjointness against MELEE_01. Counts are source-investigation disposition, not implemented fixes or runtime PASS.

| Original unresolved ordinal | CSV record (excluding header) | Identity | Final disposition | New production unit / reused unit |
|---:|---:|---|---|---|
| 16 | 16 | `crowbar_p1_m1` | `CONFIRMED_PRODUCTION_CHANGE_REQUIRED` | MELEE01-STICKY-ADMISSION, MELEE01-CONTACT-FORECAST, MELEE01-SNAPSHOT, MELEE01-ORDERED-BRANCH, MELEE02-CROWBAR-MODE |
| 17 | 17 | `ogryn_combatblade_p1_m1` | `CONFIRMED_PRODUCTION_CHANGE_REQUIRED` | MELEE02-DIRECT-COMPARISON |
| 18 | 18 | `ogryn_combatblade_p1_m2` | `CONFIRMED_PRODUCTION_CHANGE_REQUIRED` | MELEE02-DIRECT-COMPARISON |
| 19 | 19 | `ogryn_combatblade_p1_m3` | `CONFIRMED_PRODUCTION_CHANGE_REQUIRED` | MELEE02-DIRECT-COMPARISON |
| 20 | 20 | `combatknife_p1_m1` | `CONFIRMED_PRODUCTION_CHANGE_REQUIRED` | MELEE02-DIRECT-COMPARISON |
| 21 | 21 | `combatknife_p1_m2` | `CONFIRMED_PRODUCTION_CHANGE_REQUIRED` | MELEE02-DIRECT-COMPARISON |
| 22 | 22 | `combatsword_p1_m1` | `IMPLEMENTED_AWAITING_VALIDATION` |  |
| 23 | 23 | `combatsword_p1_m2` | `IMPLEMENTED_AWAITING_VALIDATION` |  |
| 24 | 24 | `combatsword_p1_m3` | `IMPLEMENTED_AWAITING_VALIDATION` |  |
| 25 | 25 | `combatsword_p2_m1` | `CONFIRMED_PRODUCTION_CHANGE_REQUIRED` | MELEE02-DIRECT-COMPARISON, MELEE02-HIT-MASS |
| 26 | 26 | `combatsword_p2_m2` | `CONFIRMED_PRODUCTION_CHANGE_REQUIRED` | MELEE02-DIRECT-COMPARISON, MELEE02-HIT-MASS |
| 27 | 27 | `combatsword_p2_m3` | `CONFIRMED_PRODUCTION_CHANGE_REQUIRED` | MELEE02-DIRECT-COMPARISON, MELEE02-HIT-MASS |
| 28 | 28 | `combatsword_p3_m1` | `CONFIRMED_PRODUCTION_CHANGE_REQUIRED` | MELEE02-PARRY-PERIL, MELEE01-ORDERED-BRANCH |
| 29 | 29 | `combatsword_p3_m2` | `CONFIRMED_PRODUCTION_CHANGE_REQUIRED` | MELEE02-PARRY-PERIL, MELEE01-ORDERED-BRANCH |
| 30 | 30 | `combatsword_p3_m3` | `CONFIRMED_PRODUCTION_CHANGE_REQUIRED` | MELEE02-PARRY-PERIL, MELEE01-ORDERED-BRANCH |

Exact counts: assigned 15, inspected 15, resolved 15, unresolved 0; production change required 12; implemented awaiting validation 3. 390 acceptance positions = 376 mapped + 14 native absence tagged + 0 unmapped. Four new production units, one acceptance unit, four scoped extensions of existing MELEE01 units. The second group of 15 is resolved only in the sense that the previously named source questions were adjudicated; no whole-mod readiness claim.

## 2. Shared native semantics - source and actual consumers

The default melee input setup describes actual raw inputs: start_attack = action_one_hold, light release = inverse hold within native cutoff, heavy = held until cutoff then released or auto-completed, attack_cancel = action_two_pressed; block = action_two_hold, push = action_one_pressed from block, pushfollow = held primary, special_action = weapon_extra_pressed. Fast/Mid/Slow deep-clone default then alter the light/heavy cutoff (.30/.35/.45), heavy auto-completion 1, push-followup (.25/.30/.40). These are input parser thresholds, not interchangeable with each action chain_time, time_scale or total_time. Source:

- `native_source/Darktide-Source-Code-1.13.4/scripts/foundation/utilities/table.lua:39-54` - `_table_clone / table.clone`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/base_template_settings.lua:323-376` - `generate_action_overrides / generate_wield_chain_actions`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/base_template_settings.lua:110-133,161-320` - `actions.action_unwield and standard actions`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/default_melee_action_input_setup.lua:5-235` - `action_inputs and hierarchy`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua:214-247,762-934,994-1002,1105-1138` - `_finish_action; _check_chain_actions; _validate_chain_action; _valid_action_from_action_input; action_input_is_currently_valid`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/weapon_tweaks.lua:5-49` - `create_new / extract_weapon_tweaks`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/damage_profile_templates.lua:33-83` - `WeaponTweaks.extract_weapon_tweaks / name stamping`

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/melee_action_input_setup_fast.lua:3-17`, `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/melee_action_input_setup_mid.lua:3-17`, `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/melee_action_input_setup_slow.lua:3-17`.

Native table.clone recursively clones tables and preserves function values. generate_action_overrides clones base then changes exact keys, including NIL_VALUE removal; generated wield links include default unwield plus zealot knife/quick flash and combat ability branch with native delay rules, not generic L/H starts. `table.add_missing` adds absent actions without replacing local actions. Native weapon_template source remains authoritative. WeaponTweaks clones parent profile and applies declared nested override paths; preserve exact profile action references and current live item/trait/buff scalar inputs. Animation callbacks that merely choose/stop equip/attack animation do not grant attack admission. Do not interpret animation names as special type.

ActionHandler idle selects start_input by actual priority and condition; running action validates ordered alternatives with raw input, native chain times/time scale, running state and condition. `_check_chain_actions` evaluates valid queued input first, native running-action-state branch second, conditional-state function third; `allow_chain_actions` checked by actual update, not generic action_input_is_currently_valid. Source continuation validated before `_finish_action` callback updates source state. These distinctions underlie Crowbar, parries, and the P3 root callback.

Production ownership:
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua:146-234,307-340` - `legal_root_probe_next22 / profile_features`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:254-300,392-516` - `decision_edges / combo_edge_time18`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua:419-556,622-628` - `native_root_windup146 / native_root_edges146 / native_admission146 / native_condition146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua:78-221,279-333,509-756` - `decision_plan / build_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua:187-406,622-670,772-1420` - `measure_target / Engine.project / eligible / root_jobs35 / Engine.choose`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua:6-125,128-180,354-470` - `special_behavior / action_features / estimate_action_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua:30-323` - `update_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua:474-1395` - `_smart_melee_apply_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua:550-608` - `native guard and windup ownership`

`legal_root_probe_next22` derives reach/geometry from actual source-legal attack; `decision_edges` retains graph topology and start/terminal identifiers; `native_root_edges146` corrects idle root to actual handler selection; root_condition live predicate and native_admission146 check the precise expected action. `Engine.choose` then compares ordinary legal L/H and pushfollow. Existing executor handles charge/hold/guard/ownership and special_input. Native special execution exists but its exact quantitative comparison coverage is narrower, as resolved below. No new input owner, no replacement of the prior P0 shared guard/dodge or camera lifetime fixes.

### 2.1 Direct damaging specials (8 marks)

A special key leading to a `sweep` with actual damage profile is not a persistent activation. Native Ogryn uppercut (real damage/stagger, double_cleave), knife jab (no_cleave, low HP/high control, super armor no damage), P2 sword overhead (killshot/single_cleave then medium-cleave followup) differ. `native_special_class146` and `special_behavior` recognize direct. Existing `special_input`, `note_special_injected`, `direct_post146` provide real native start/context and recovery. Nevertheless `eligible` at Engine:399-406 only accepts light/heavy/push_follow_up. `build_plan:647-699` exact plan normally wins except selected preferred setup or tactical route. `preferred_special_edge` is not a general exact direct selector; its direct-special primer is shock maul-specific. Legacy search and native_chain_tactical_candidate146 provide real fallback; latter uses static utility of terminal action divided by path cost and can miss the value of primer contact/continuation. It is not equivalent to exact ordinary-vs-direct same-frontier projection. `native_root_edges146` only reconstructs observed idle windup. This matters for blades: wield links start right, idle root starts left, and idle special exists but wield has no special chain. Fix only exact native direct root/sequence, no new input writer.

- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponExceptions.lua:46-74` - `native_special_class146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua:6-125,158-360` - `preferred_special_edge / search`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeChainRouting.lua:343-419,1192-1290` - `native_route_search146 / chain_tactical_candidate146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua:274-515` - `special_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua:71-119,182-276,360-374` - `note_special_injected / direct_post146 / special_post_policy`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:6-35` - `direct_special_penalty`

### 2.2 Native parry (P1 and P3)

Parry actions are `block`, not offensive sweeps. Native-only parry parser entry has no physical input sequence. `ActionBlock.running_action_state` returns has_blocked; only actual successful native block can automatically chain into riposte, at .25 P1 or .3 P3. Native block resets has_blocked on start; `Attack.execute` sets it on successful block. ignore_setting_blocked_on_minions disables corresponding minion blackboard flag, not player has_blocked. Perfect block and stamina/cost remain native. Current SmartDefense `_parry_chain_plan` selects exact source-admitted special action; `_can_parry` gates committed incoming intersecting single non-horde threat, existing blockability or native parry-block exception, timing; Core schedules and rechecks, emits one pressed edge, preserves physical special. Existing SmartMelee block suppression means no synthesized offensive key to force riposte. Failed block, physical input or interruption is not proof of riposte. No new P1 production defect established.

- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_block.lua:21-49,73-109` - `ActionBlock.start / running_action_state / finish`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/attack/attack.lua:480-493` - `Attack.execute, successful block state`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/attack/block.lua:17-82,130-234` - `start_block_action / attempt_block_break`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/minion_attack.lua:1178-1195` - `blocked-on-minions flag`
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:734-785,1509-1565,1642-1667` - `_parry_chain_plan / _can_parry / _sd_trace_parry23`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua:413-437,745-782` - `existing parry selection and fallback block/dodge`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1270-1301` - `parse_input140, _parry_request branch`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatContextProvider.lua:175-195` - `api:peril`

P3 class predicates resolve Psyker vs other before native action, distinct power on riposte. Source charge template `.04`, use_charge=false; ActionBlock.finish pays if has_blocked, server only via `_pay_warp_charge_cost_immediate(..., true)`, irrespective ordinary/automatic/cancel finish reason. Native `WarpCharge.increase_immediate` applies current stat buffs and prevention; `add_immediate` clamps and only sets exploding if pre-current >=1 and new>1 without prevention. No invented universal threshold: at .98 a first positive payment clamping to 1 is not itself proof of explosion. `_can_parry` and parse recheck do not examine this cost. At full positive-cost unprotected Peril, safe guard/dodge alternative should win over optional parry. No blanket prohibition if only lawful emergency protection; record residual risk and preserve manual and already-admitted native ownership. Host cost and actual hit remain external evidence.

- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_charge_templates.lua:415-418` - `combatsword_p3_parry_psyker_charge`
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_weapon_base.lua:73-89,274-280,294-310` - `start / _setup_charge_template / _pay_warp_charge_cost_immediate`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/warp_charge.lua:26-49,58-92` - `increase_immediate / check_new_state`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/shared_overheat_and_warp_charge_functions.lua:5-16` - `add_immediate`

### 2.3 Native sticky and hit mass

Crowbar sticky is conditional abort-driven and slot-active-at-start; damage profile inheritance and single rip tick are not a generic additional sweep. Source disallows chain actions during actual sticky, permits dodge and native exit. Reuse earlier MELEE01 sticky admission, contact forecast and snapshot fixes; no consumable decrement, no target-reset. `SweepStickyness.num_damage_instances_this_frame` schedules duration*.9/instances using native fixed step and rounded intervals; `ActionSweep._update_hit_stickyness` uses native default power, target_index=1 and actual charge; a dead/lost target or dodge can change termination, so forecasts never guarantee rip damage.

- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua:464-476,666-716,720-877,1122-1125,1330-1397` - `ActionSweep.allow_chain_actions / _can_start_stickyness / _update_hit_stickyness / _process_hit`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/sweep_stickyness.lua:41-77` - `num_damage_instances_this_frame`

P2 `ActionSweep._process_hit` computes native target mass (including current buffs, weakspot and armor), multiplies action_armor_hit_mass_mod[resolved armor] or 1, adds current accumulated mass, checks max_hit_mass and independently armor/breed abort. Current `Engine.measure_target` uses profile cleave_attack for secondary probability, `Engine.project` scores up to three independently. No production reader of action_armor_hit_mass_mod found in SmartMelee. The same profile but different factors on specific actions demonstrates lost comparative dimension. Fix the projection only with source-backed same-scene mass/armor/order; if real order or collision unavailable, leave uncertainty and do not award synthetic hits. Native mass limit is not HP damage multiplier.

- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua:328-357,1318-1324,1350-1397` - `ActionSweep._calculate_max_hit_mass / _current_max_hit_mass / _process_hit`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/attack/hit_mass.lua:12-59` - `target_hit_mass`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/attack/damage_profile.lua:25-79` - `max_hit_mass`

## 3. Individual source adjudications

For each identity below the graph table gives actual per-action source spans and native link keys. Missing chain_time means native default/other constraints, not proof of zero time. Generated wield links use the shared generator described in section 2. `native_actions` in delta retains all literal chain keys and callback bodies. The row-specific narrative is the semantic disposition; the graph supports it, not a replacement for it.

### 16. `crowbar_p1_m1`

**Native source:** `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/crowbars/crowbar_p1_m1.lua`. **Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

**Actual native behavior and inheritance.** Crowbar uses Mid input cloned at 33-34; start_attack .4 and special_action .35 buffers (82-83). BASE_ACTIONS 177-1067 and BASE_ALLOWED_CHAIN_ACTIONS 1069-1076 are cloned by generate_action_overrides; no Lua execution needed. The base left/right windups choose L1/H1 at 0/.52 and L2/H2 at 0/.45; ordinary L1/L2 use smiter, H1 smiter, H2 tank (301,379,509,587). Additional L3 and L4 (1129-1413) use tank; light-only returns use the actual links rather than a universal alternation. Priority-2 special windups and six base callbacks (640-642,739-741,827-829,876-878,976-978,1064-1066) require slot.special_active. Wield 1079-1110 and continuation arrays choose special first if true, ordinary fallback otherwise. Special L/H windup .44 Heavy and 0 Light (1482-1499). Toggle 1/2 alternates left/right from-activate routes, activates at 0 and deactivates at .1; both return after .5 to the ordered active/normal windups (1414-1481). 1500-1535 deletes start_input on from-activate windups, preserves inherited conditions, sets normal from-activate attacks to 550 and special ones to 550 except H2=600 (base H2=550); they cannot be independently started from idle. Push 1586-1650 chooses action_pushfollow_special first at .3, then action_pushfollow; special pushfollow has active condition 1806-1808, but no sticky settings. Special sweeps have sticky settings 95-176, 733/821/970/1058; light .315 and heavy .55 duration, one rip instance at .9*duration (.2835/.495 seconds after sticky start), min_sticky_time .2 is a fraction for dead target exit, not seconds. Abort+active-at-start+eligible hit zone/breed/actor required; shield excluded. Dodge permitted, separate dodge-exit profile and .05 stamina drain, no forced wait after actual release. Sticky profile lineage: light_crowbar_special from light_crowbar_smiter; light_crowbar_sticky from light_crowbar_tank; heavy_crowbar_special and heavy_crowbar_sticky from heavy_crowbar_tank (545-780 in profile file). set_inactive_func 1832-1841 only clears on native manual_toggle reason; no hit-count spend or target-change reset. Equip crosshair observes flag (1848-1858), not mode proof by itself.

**Confirmed production support.** Persistent flag and manual-off semantics recognized by SmartMeleeSpecialSemantics.native_manual_special_off18/persistent_mode_after_action18 and special_behavior; native root validator chooses actual current windup, attack executor and special transaction already own input. Native toggle, L/H, push, guard and all actual from-activate transitions are available; native callbacks, not synthetic state, choose branch. Do not copy Chain Axe charge-debit semantics.

**Remaining production contract.** Both inactive/active activation frontiers enumerate the same graph and do not resolve native first-valid arrays from projected flag; activation_marginal uses current_action for both sides, not actual toggle node, so generated .5 wait/550/600 variants can be missed. Active Crowbar toggle is classified utility (not an assessed return), preventing source-supported worthwhile explicit mode exit. Sticky branch is also subject to already confirmed MELEE01 admission and contact-forecast omissions. No separate consumable decrement: the flag persists.

**Specific implementation units:** `MELEE01-STICKY-ADMISSION`, `MELEE01-CONTACT-FORECAST`, `MELEE01-SNAPSHOT`, `MELEE01-ORDERED-BRANCH`, `MELEE02-CROWBAR-MODE`, `MELEE02-ACCEPTANCE`.

**Future acceptance:** Both toggle directions, exact slot/context flip and both from-activate directions; same-target ordinary vs active and active vs blunt alternate under a fixed scene; shield/no abort and sticky abort; first rip tick timing, actor death/dodge, no illegal chain or re-toggle on target replacement, 550/600 power override, pushfollow order.

**Exact native action and continuation references**

| Action / source lines | Kind; profile / contact window | Relevant legal continuations (native chain key -> destination @ chain_time) |
|---|---|---|
| `action_wield` 1079-1110 | wield;  | start_attack -> action_melee_start_left_special @default / action_melee_start_left @default; block -> action_block @default; special_action -> action_special_activate_1 @default |
| `action_melee_start_left_2` 1129-1186 | windup;  | light_attack -> action_light_3 @0; heavy_attack -> action_heavy_1 @0.52; block -> action_block @default |
| `action_light_3` 1187-1271 | sweep; light_crowbar_tank; 0.3..0.375 | start_attack -> action_melee_start_right_2 @0.43; special_action -> action_special_activate_2 @0.43; block -> action_block @default |
| `action_melee_start_right_2` 1272-1329 | windup;  | light_attack -> action_light_4 @0; heavy_attack -> action_heavy_2 @0.42; block -> action_block @default |
| `action_light_4` 1330-1413 | sweep; light_crowbar_tank; 0.4083333333333333..0.48333333333333334 | start_attack -> action_melee_start_left @0.57; special_action -> action_special_activate_1 @0.55; block -> action_block @default |
| `action_special_activate_1` 1414-1447 | toggle_special;  | block -> action_block @0.5; start_attack -> action_melee_start_left_special_from_activate @0.5 / action_melee_start_left_from_activate @0.5; special_action -> action_special_activate_2 @0.7 |
| `action_special_activate_2` 1448-1481 | toggle_special;  | block -> action_block @0.5; start_attack -> action_melee_start_right_special_from_activate @0.5 / action_melee_start_right_from_activate @0.5; special_action -> action_special_activate_1 @0.7 |
| `action_block` 1536-1585 | block;  | push -> action_push @default; special_action -> action_special_activate_2 @0.3 |
| `action_push` 1586-1650 | push;  | push_follow_up -> action_pushfollow_special @0.3 / action_pushfollow @0.3; block -> action_block @0.4; start_attack -> action_melee_start_right_special @0.45 / action_melee_start_left @0.45; special_action -> action_special_activate_1 @0.4 |
| `action_pushfollow` 1651-1728 | sweep; light_crowbar_tank; 0.3333333333333333..0.4166666666666667; power 550 | start_attack -> action_melee_start_left_2 @0.55; special_action -> action_special_activate_1 @0.5; block -> action_block @0.55 |
| `action_pushfollow_special` 1729-1809 | sweep; light_crowbar_tank; 0.3333333333333333..0.4166666666666667; power 550 | start_attack -> action_melee_start_left_special @0.55; special_action -> action_special_activate_1 @0.5; block -> action_block @0.55 |

**Resolved generated actions**

| Action | Source / inheritance | Effective behavior |
|---|---|---|
| `action_melee_start_left` | 1111-1117,178-222 BASE_ACTIONS.melee_start_left | light_attack -> action_light_1 @0; heavy_attack -> action_heavy_1 @.52; inherits base chain block/wield;  |
| `action_light_1` | 1118,223-308 BASE_ACTIONS.light_1 | light_crowbar_smiter; ; power 500 |
| `action_heavy_1` | 1119,309-386 BASE_ACTIONS.heavy_1 | heavy_crowbar_smiter; ; power 500 |
| `action_melee_start_right` | 1120-1126,387-431  | light_attack -> action_light_2 @0; heavy_attack -> action_heavy_2 @.45;  |
| `action_light_2` | 1127,432-516  | light_crowbar_smiter; ; power 500 |
| `action_heavy_2` | 1128,517-594  | heavy_crowbar_tank; ; power 500 |
| `action_melee_start_left_special` | 1482-1488,595-643  | light_attack -> action_light_1_special @0; heavy_attack -> action_heavy_1_special @.44; slot.special_active, priority 2 |
| `action_light_1_special` | 1489,644-742  | light_crowbar_special; slot.special_active; sticky light .315 |
| `action_heavy_1_special` | 1490,743-830  | heavy_crowbar_special; slot.special_active; power 500; sticky heavy .55 |
| `action_melee_start_right_special` | 1491-1497,831-879  | light_attack -> action_light_2_special @0; heavy_attack -> action_heavy_2_special @.44; slot.special_active |
| `action_light_2_special` | 1498,880-979  | light_crowbar_special; slot.special_active; power 500; sticky light .315 |
| `action_heavy_2_special` | 1499,980-1066  | heavy_crowbar_special; slot.special_active; power 550; sticky heavy .55 |
| `action_melee_start_left_from_activate` | 1500-1506 BASE_ACTIONS.melee_start_left; start_input removed | light_attack -> action_light_1_from_activate @0; heavy_attack -> action_heavy_1_from_activate @0.52; ordinary fallback |
| `action_light_1_from_activate` | 1507 BASE_ACTIONS.light_1 | inherited profile; ordinary fallback; power 550 |
| `action_heavy_1_from_activate` | 1508 BASE_ACTIONS.heavy_1 | inherited profile; ordinary fallback; power 550 |
| `action_melee_start_right_from_activate` | 1509-1515 BASE_ACTIONS.melee_start_right; start_input removed | light_attack -> action_light_2_from_activate @0; heavy_attack -> action_heavy_2_from_activate @0.45; ordinary fallback |
| `action_light_2_from_activate` | 1516 BASE_ACTIONS.light_2 | inherited profile; ordinary fallback; power 550 |
| `action_heavy_2_from_activate` | 1517 BASE_ACTIONS.heavy_2 | inherited profile; ordinary fallback; power 550 |
| `action_melee_start_left_special_from_activate` | 1518-1524 BASE_ACTIONS.melee_start_left_special; start_input removed | light_attack -> action_light_1_special_from_activate @0; heavy_attack -> action_heavy_1_special_from_activate @0.44; requires slot.special_active |
| `action_light_1_special_from_activate` | 1525 BASE_ACTIONS.light_1_special | inherited profile; requires slot.special_active; power 550 |
| `action_heavy_1_special_from_activate` | 1526 BASE_ACTIONS.heavy_1_special | inherited profile; requires slot.special_active; power 550 |
| `action_melee_start_right_special_from_activate` | 1527-1533 BASE_ACTIONS.melee_start_right_special; start_input removed | light_attack -> action_light_2_special_from_activate @0; heavy_attack -> action_heavy_2_special_from_activate @0.44; requires slot.special_active |
| `action_light_2_special_from_activate` | 1534 BASE_ACTIONS.light_2_special | inherited profile; requires slot.special_active; power 550 |
| `action_heavy_2_special_from_activate` | 1535 BASE_ACTIONS.heavy_2_special | inherited profile; requires slot.special_active; power 600 |

**Native damage profile definitions/lineage:**
- `heavy_crowbar_smiter`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/crowbars/settings_templates/crowbar_damage_profile_templates.lua:363-473`.
- `heavy_crowbar_special`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/crowbars/settings_templates/crowbar_damage_profile_templates.lua:661-722` parent `heavy_crowbar_tank` at 159-277.
- `heavy_crowbar_sticky`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/crowbars/settings_templates/crowbar_damage_profile_templates.lua:723-780` parent `heavy_crowbar_tank` at 159-277.
- `heavy_crowbar_tank`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/crowbars/settings_templates/crowbar_damage_profile_templates.lua:159-277`.
- `light_crowbar_smiter`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/crowbars/settings_templates/crowbar_damage_profile_templates.lua:278-362`.
- `light_crowbar_special`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/crowbars/settings_templates/crowbar_damage_profile_templates.lua:545-602` parent `light_crowbar_smiter` at 278-362.
- `light_crowbar_sticky`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/crowbars/settings_templates/crowbar_damage_profile_templates.lua:603-660` parent `light_crowbar_tank` at 52-158.
- `light_crowbar_tank`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/crowbars/settings_templates/crowbar_damage_profile_templates.lua:52-158`.

**Relevant production functions:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua:146-234,307-340` - `legal_root_probe_next22 / profile_features`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:254-300,392-516` - `decision_edges / combo_edge_time18`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua:419-556,622-628` - `native_root_windup146 / native_root_edges146 / native_admission146 / native_condition146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua:78-221,279-333,509-756` - `decision_plan / build_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua:187-406,622-670,772-1420` - `measure_target / Engine.project / eligible / root_jobs35 / Engine.choose`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua:6-125,128-180,354-470` - `special_behavior / action_features / estimate_action_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua:30-323` - `update_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua:474-1395` - `_smart_melee_apply_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua:550-608` - `native guard and windup ownership`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua:41-86,190-267` - `activation_breakpoint_probe / activation_marginal`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:586-641,713-769` - `normal_moveset_entries / entries_frontier_snapshot / reachable_frontier_snapshot`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua:119-180,360-501` - `note_special_injected / special_post_policy`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua:6-125,158-360` - `preferred_special_edge / search`

**Acceptance fields:** 26/26 mapped, 0 native absence, no unmapped. `special_activation` is applicable for all; `powered_lane` absence only for non-Crowbar. Existing mapped cases preserve exact scope.

| Field | Existing suite / case or native absence |
|---|---|
| `neutral_root` | `test143.lua::native_matrix_melee_crowbar_p1_m1_continuous` |
| `native_light` | `test143.lua::native_matrix_melee_crowbar_p1_m1_light` |
| `native_heavy` | `test143.lua::native_matrix_melee_crowbar_p1_m1_heavy` |
| `hold_release` | `test143.lua::native_matrix_melee_crowbar_p1_m1_hold_release` |
| `damage_window` | `test143.lua::native_matrix_melee_crowbar_p1_m1_continuous` |
| `chain` | `test143.lua::native_matrix_melee_crowbar_p1_m1_continuous` |
| `natural_completion` | `test143.lua::native_matrix_melee_crowbar_p1_m1_natural_completion` |
| `guard` | `test143.lua::native_matrix_melee_crowbar_p1_m1_guard` |
| `guard_terminal` | `test143.lua::native_matrix_melee_crowbar_p1_m1_guard` |
| `guard_exit` | `test143.lua::native_matrix_melee_crowbar_p1_m1_guard` |
| `existing_commitment` | `test143.lua::native_matrix_melee_crowbar_p1_m1_existing_commitment` |
| `special_activation` | `test143.lua::native_matrix_melee_crowbar_p1_m1_special_activation` |
| `powered_lane` | `test143.lua::native_matrix_melee_crowbar_p1_m1_powered_lane` |
| `push` | `test143.lua::native_matrix_melee_crowbar_p1_m1_push` |
| `push_followup` | `test143.lua::native_matrix_melee_crowbar_p1_m1_push_followup` |
| `target_change` | `test_production143.lua::native_matrix_melee_crowbar_p1_m1_target_change` |
| `side_target` | `test_production143.lua::native_matrix_melee_crowbar_p1_m1_side_target` |
| `rear_target` | `test_production143.lua::native_matrix_melee_crowbar_p1_m1_rear_target` |
| `reach_rejection` | `test_production143.lua::native_matrix_melee_crowbar_p1_m1_reach_rejection` |
| `manual_lmb_priority` | `test143.lua::native_matrix_melee_crowbar_p1_m1_manual_lmb_priority` |
| `manual_rmb` | `test143.lua::native_matrix_melee_crowbar_p1_m1_manual_rmb` |
| `manual_takeover` | `test143.lua::native_matrix_melee_crowbar_p1_m1_manual_takeover` |
| `weapon_switch` | `test143.lua::native_matrix_melee_crowbar_p1_m1_equipment` |
| `trigger_disable` | `test143.lua::native_matrix_melee_crowbar_p1_m1_trigger_disable` |
| `cache` | `test143.lua::native_matrix_melee_crowbar_p1_m1_cache` |
| `budget_stop` | `test143.lua::native_matrix_melee_crowbar_p1_m1_budget` |

**Remaining external evidence:** Native collision matrices and hit outcomes, timing under live stats/latency, damage/effect and cancellation must be witnessed on exact candidate. Static native Lua proves the contract, not actual hits, native host result, performance or executable compatibility.

### 17. `ogryn_combatblade_p1_m1`

**Native source:** `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/ogryn_combatblade_p1_m1.lua`. **Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

**Actual native behavior and inheritance.** Slow clone 44-45; 82-92 first sets block .1 then overwrites it with .3; block_release .35 is retained. Other final buffers start/pushfollow/special .5, push .8, wield .3. Idle root left windup 110-160 (L=left_light, H=right_heavy .55) differs from wield->right .1 (319-372; H=left_heavy .5). Three light loop 161-245 -> 373-457 -> 587-670; profiles smiter, linesman, smiter_stab. H pair 246-318/458-532 linesman. Push 799-853 can use direct pushfollow 722-798 or its distinct windup 854-904 H .5 -> heavy_push_combo 905-984 smiter_plus. Special action_special_uppercut 985-1064 is a sweep, not activation: damage .4-.466667, start_attack .6->left, repeat special 1; each source link has its own delay. Wield does not expose a special chain, idle base special is directly admitted via start_input. Native profile special_uppercut_plus (1160 onward) has real attack/impact, double_cleave, uppercut stagger, weakspot stagger resistance .08, sharply reduced super_armor attack; it is not just a push. No persistent special or ammo debit.

**Confirmed production support.** Native L/H chain, push and special press execution exist; native idle root adapter corrects wield vs idle. Direct pending/receipt and recovery are already supported; exact first-hit planner currently favors L/H and tactical fallback may choose special. Preserve exact heavy-after-push branch.

**Remaining production contract.** Direct uppercut excluded from Engine eligible and idle special not added when absent from action_wield; exact normal vs uppercut plus follow-up comparison missing. Weak/control-only or obstructed uppercut must not displace better normal kill.

**Specific implementation units:** `MELEE02-DIRECT-COMPARISON`, `MELEE02-ACCEPTANCE`.

**Future acceptance:** Idle uppercut from actual base resolver, not wield; denied while wielding, post-push heavy branch vs uppercut, armored and unarmored target value; native terminal, no persistent flag or resource claim.

**Exact native action and continuation references**

| Action / source lines | Kind; profile / contact window | Relevant legal continuations (native chain key -> destination @ chain_time) |
|---|---|---|
| `action_wield` 94-109 | wield;  | block -> action_block @default; start_attack -> action_melee_start_right @0.1 |
| `action_melee_start_left` 110-160 | windup;  | light_attack -> action_left_light @default; heavy_attack -> action_right_heavy @0.55; block -> action_block @default |
| `action_left_light` 161-245 | sweep; combat_blade_light_smiter; 0.26666666666666666..0.3333333333333333 | block -> action_block @0.55; start_attack -> action_melee_start_right @0.6; special_action -> action_special_uppercut @0.3 |
| `action_left_heavy` 246-318 | sweep; combat_blade_heavy_linesman; 0.26666666666666666..0.36666666666666664 | start_attack -> action_melee_start_left @0.725; special_action -> action_special_uppercut @0.42; block -> action_block @0.5 |
| `action_melee_start_right` 319-372 | windup;  | light_attack -> action_right_light @default; heavy_attack -> action_left_heavy @0.5; block -> action_block @default |
| `action_right_light` 373-457 | sweep; combat_blade_light_linesman; 0.26666666666666666..0.4 | block -> action_block @0.55; start_attack -> action_melee_start_left_2 @0.6; special_action -> action_special_uppercut @0.3 |
| `action_right_heavy` 458-532 | sweep; combat_blade_heavy_linesman; 0.23333333333333334..0.3 | start_attack -> action_melee_start_right @0.75; special_action -> action_special_uppercut @0.42; block -> action_block @0.65 |
| `action_melee_start_left_2` 533-586 | windup;  | light_attack -> action_left_light_2 @default; heavy_attack -> action_right_heavy @0.55; block -> action_block @default |
| `action_left_light_2` 587-670 | sweep; combat_blade_light_smiter_stab; 0.2..0.3333333333333333 | start_attack -> action_melee_start_left @0.4; special_action -> action_special_uppercut @0.5; block -> action_block @0.5 |
| `action_block` 671-721 | block;  | push -> action_push @0.15; special_action -> action_special_uppercut @0.25 |
| `action_right_light_pushfollow` 722-798 | sweep; combat_blade_light_linesman; 0.23333333333333334..0.3 | start_attack -> action_melee_start_right @0.6; block -> action_block @0.6; special_action -> action_special_uppercut @0.6 |
| `action_push` 799-853 | push;  | push_follow_up -> action_right_light_pushfollow @0.45; block -> action_block @0.5; special_action -> action_special_uppercut @0.45; start_attack -> action_melee_start_push_combo @0.45 |
| `action_melee_start_push_combo` 854-904 | windup;  | light_attack -> action_left_light @default; heavy_attack -> action_heavy_push_combo @0.5; block -> action_block @default |
| `action_heavy_push_combo` 905-984 | sweep; combat_blade_heavy_smiter_plus; 0.23333333333333334..0.3333333333333333; power 550 | start_attack -> action_melee_start_left_2 @0.6; special_action -> action_special_uppercut @0.42; block -> action_block @0.65 |
| `action_special_uppercut` 985-1064 | sweep; special_uppercut_plus; 0.4..0.4666666666666667 | start_attack -> action_melee_start_left @0.6; block -> action_block @0.7; special_action -> action_special_uppercut @1 |

**Native damage profile definitions/lineage:**
- `combat_blade_heavy_linesman`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/settings_templates/combat_blade_damage_profile_templates.lua:812-1018`.
- `combat_blade_heavy_smiter_plus`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/settings_templates/combat_blade_damage_profile_templates.lua:212-385`.
- `combat_blade_light_linesman`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/settings_templates/combat_blade_damage_profile_templates.lua:615-811`.
- `combat_blade_light_smiter`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/settings_templates/combat_blade_damage_profile_templates.lua:386-559`.
- `combat_blade_light_smiter_stab`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/settings_templates/combat_blade_damage_profile_templates.lua:560-614` parent `combat_blade_light_smiter` at 386-559.
- `special_uppercut_plus`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/settings_templates/combat_blade_damage_profile_templates.lua:1160-1286`.

**Relevant production functions:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua:146-234,307-340` - `legal_root_probe_next22 / profile_features`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:254-300,392-516` - `decision_edges / combo_edge_time18`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua:419-556,622-628` - `native_root_windup146 / native_root_edges146 / native_admission146 / native_condition146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua:78-221,279-333,509-756` - `decision_plan / build_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua:187-406,622-670,772-1420` - `measure_target / Engine.project / eligible / root_jobs35 / Engine.choose`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua:6-125,128-180,354-470` - `special_behavior / action_features / estimate_action_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua:30-323` - `update_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua:474-1395` - `_smart_melee_apply_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua:550-608` - `native guard and windup ownership`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponExceptions.lua:46-74` - `native_special_class146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua:6-125,158-360` - `preferred_special_edge / search`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeChainRouting.lua:343-419,1192-1290` - `native_route_search146 / chain_tactical_candidate146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua:274-515` - `special_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua:71-119,182-276,360-374` - `note_special_injected / direct_post146 / special_post_policy`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:6-35` - `direct_special_penalty`

**Acceptance fields:** 25/26 mapped, 1 native absence, no unmapped. `special_activation` is applicable for all; `powered_lane` absence only for non-Crowbar. Existing mapped cases preserve exact scope.

| Field | Existing suite / case or native absence |
|---|---|
| `neutral_root` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_continuous` |
| `native_light` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_light` |
| `native_heavy` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_heavy` |
| `hold_release` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_hold_release` |
| `damage_window` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_continuous` |
| `chain` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_continuous` |
| `natural_completion` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_natural_completion` |
| `guard` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_guard` |
| `guard_terminal` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_guard` |
| `guard_exit` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_guard` |
| `existing_commitment` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_existing_commitment` |
| `special_activation` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_special_activation` |
| `powered_lane` | Authenticated native absence required (no persistent powered lane) |
| `push` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_push` |
| `push_followup` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_push_followup` |
| `target_change` | `test_production143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_target_change` |
| `side_target` | `test_production143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_side_target` |
| `rear_target` | `test_production143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_rear_target` |
| `reach_rejection` | `test_production143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_reach_rejection` |
| `manual_lmb_priority` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_manual_lmb_priority` |
| `manual_rmb` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_manual_rmb` |
| `manual_takeover` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_manual_takeover` |
| `weapon_switch` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_equipment` |
| `trigger_disable` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_trigger_disable` |
| `cache` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_cache` |
| `budget_stop` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m1_budget` |

**Remaining external evidence:** Native collision matrices and hit outcomes, timing under live stats/latency, damage/effect and cancellation must be witnessed on exact candidate. Static native Lua proves the contract, not actual hits, native host result, performance or executable compatibility.

### 18. `ogryn_combatblade_p1_m2`

**Native source:** `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/ogryn_combatblade_p1_m2.lua`. **Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

**Actual native behavior and inheritance.** Slow clone 44-45; 84-89 buffers .3 block, .5 start/pushfollow/special, .8 push, .3 wield. Idle left 107-157 H=right_heavy .65; wield right .1 -> right windup 326-379 H=left_heavy .5. L loop 158-247,380-469,604-688 all linesman; H right 470-549 smiter_plus, H left 248-325 linesman. Unlike M1, pushfollow 740-818 smiter, then .45 -> windup 875-928; L->light_pushfollow_combo 929-1017 smiter_stab, H .5->left_heavy. Push 819-874 normal start left .5. Special 1018-1098 same real uppercut profile/window and return .6 to left, repeat 1; from left_light .23 vs M1 .3, so native link timing cannot be copied. Wield has no special edge; base special is directly startable after idle.

**Confirmed production support.** Same executor and geometry path as M1; actual L and H profile and push-followup-specific light continuation remain distinct.

**Remaining production contract.** Same direct-exact comparison and idle root gap; M2 strong ordinary stab/heavy alternatives must compete on their own timing.

**Specific implementation units:** `MELEE02-DIRECT-COMPARISON`, `MELEE02-ACCEPTANCE`.

**Future acceptance:** Native M2 pushfollow -> light_pushfollow_combo/left_heavy; source-specific .23 uppercut link and final-overlap floor, idle uppercut, exact same-health normal/special comparisons.

**Exact native action and continuation references**

| Action / source lines | Kind; profile / contact window | Relevant legal continuations (native chain key -> destination @ chain_time) |
|---|---|---|
| `action_wield` 91-106 | wield;  | block -> action_block @default; start_attack -> action_melee_start_right @0.1 |
| `action_melee_start_left` 107-157 | windup;  | light_attack -> action_left_light @default; heavy_attack -> action_right_heavy @0.65; block -> action_block @default |
| `action_left_light` 158-247 | sweep; combat_blade_light_linesman; 0.3..0.4666666666666667; power 500 | block -> action_block @0.42; start_attack -> action_melee_start_right @0.65; special_action -> action_special_uppercut @0.23 |
| `action_left_heavy` 248-325 | sweep; combat_blade_heavy_linesman; 0.26666666666666666..0.36666666666666664; power 500 | start_attack -> action_melee_start_left @0.75; special_action -> action_special_uppercut @0.42; block -> action_block @0.5 |
| `action_melee_start_right` 326-379 | windup;  | light_attack -> action_right_light @default; heavy_attack -> action_left_heavy @0.5; block -> action_block @default |
| `action_right_light` 380-469 | sweep; combat_blade_light_linesman; 0.26666666666666666..0.4; power 500 | block -> action_block @0.55; start_attack -> action_melee_start_left_2 @0.6; special_action -> action_special_uppercut @0.3 |
| `action_right_heavy` 470-549 | sweep; combat_blade_heavy_smiter_plus; 0.23333333333333334..0.3333333333333333; power 500 | start_attack -> action_melee_start_right @0.8; special_action -> action_special_uppercut @0.42; block -> action_block @0.65 |
| `action_melee_start_left_2` 550-603 | windup;  | light_attack -> action_left_light_2 @default; heavy_attack -> action_right_heavy @0.55; block -> action_block @default |
| `action_left_light_2` 604-688 | sweep; combat_blade_light_linesman; 0.2..0.3333333333333333; power 500 | start_attack -> action_melee_start_left @0.4; special_action -> action_special_uppercut @0.5; block -> action_block @0.5 |
| `action_block` 689-739 | block;  | push -> action_push @0.15; special_action -> action_special_uppercut @0.25 |
| `action_right_light_pushfollow` 740-818 | sweep; combat_blade_smiter_pushfollow; 0.3..0.36666666666666664; power 450 | start_attack -> action_melee_start_pushfollow_combo @0.45; block -> action_block @0.75; special_action -> action_special_uppercut @0.43 |
| `action_push` 819-874 | push; ; power 500 | push_follow_up -> action_right_light_pushfollow @0.45; block -> action_block @0.5; special_action -> action_special_uppercut @0.45; start_attack -> action_melee_start_left @0.5 |
| `action_melee_start_pushfollow_combo` 875-928 | windup;  | light_attack -> action_light_pushfollow_combo @default; heavy_attack -> action_left_heavy @0.5; block -> action_block @default |
| `action_light_pushfollow_combo` 929-1017 | sweep; combat_blade_light_smiter_stab; 0.2..0.26666666666666666; power 550 | block -> action_block @0.55; start_attack -> action_melee_start_left @0.4; special_action -> action_special_uppercut @0.3 |
| `action_special_uppercut` 1018-1098 | sweep; special_uppercut_plus; 0.4..0.4666666666666667; power 500 | start_attack -> action_melee_start_left @0.6; block -> action_block @0.7; special_action -> action_special_uppercut @1 |

**Native damage profile definitions/lineage:**
- `combat_blade_heavy_linesman`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/settings_templates/combat_blade_damage_profile_templates.lua:812-1018`.
- `combat_blade_heavy_smiter_plus`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/settings_templates/combat_blade_damage_profile_templates.lua:212-385`.
- `combat_blade_light_linesman`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/settings_templates/combat_blade_damage_profile_templates.lua:615-811`.
- `combat_blade_light_smiter_stab`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/settings_templates/combat_blade_damage_profile_templates.lua:560-614` parent `combat_blade_light_smiter` at 386-559.
- `combat_blade_smiter_pushfollow`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/settings_templates/combat_blade_damage_profile_templates.lua:197-211` parent `combat_blade_heavy_smiter` at 23-196.
- `special_uppercut_plus`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/settings_templates/combat_blade_damage_profile_templates.lua:1160-1286`.

**Relevant production functions:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua:146-234,307-340` - `legal_root_probe_next22 / profile_features`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:254-300,392-516` - `decision_edges / combo_edge_time18`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua:419-556,622-628` - `native_root_windup146 / native_root_edges146 / native_admission146 / native_condition146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua:78-221,279-333,509-756` - `decision_plan / build_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua:187-406,622-670,772-1420` - `measure_target / Engine.project / eligible / root_jobs35 / Engine.choose`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua:6-125,128-180,354-470` - `special_behavior / action_features / estimate_action_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua:30-323` - `update_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua:474-1395` - `_smart_melee_apply_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua:550-608` - `native guard and windup ownership`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponExceptions.lua:46-74` - `native_special_class146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua:6-125,158-360` - `preferred_special_edge / search`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeChainRouting.lua:343-419,1192-1290` - `native_route_search146 / chain_tactical_candidate146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua:274-515` - `special_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua:71-119,182-276,360-374` - `note_special_injected / direct_post146 / special_post_policy`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:6-35` - `direct_special_penalty`

**Acceptance fields:** 25/26 mapped, 1 native absence, no unmapped. `special_activation` is applicable for all; `powered_lane` absence only for non-Crowbar. Existing mapped cases preserve exact scope.

| Field | Existing suite / case or native absence |
|---|---|
| `neutral_root` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_continuous` |
| `native_light` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_light` |
| `native_heavy` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_heavy` |
| `hold_release` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_hold_release` |
| `damage_window` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_continuous` |
| `chain` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_continuous` |
| `natural_completion` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_natural_completion` |
| `guard` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_guard` |
| `guard_terminal` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_guard` |
| `guard_exit` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_guard` |
| `existing_commitment` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_existing_commitment` |
| `special_activation` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_special_activation` |
| `powered_lane` | Authenticated native absence required (no persistent powered lane) |
| `push` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_push` |
| `push_followup` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_push_followup` |
| `target_change` | `test_production143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_target_change` |
| `side_target` | `test_production143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_side_target` |
| `rear_target` | `test_production143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_rear_target` |
| `reach_rejection` | `test_production143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_reach_rejection` |
| `manual_lmb_priority` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_manual_lmb_priority` |
| `manual_rmb` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_manual_rmb` |
| `manual_takeover` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_manual_takeover` |
| `weapon_switch` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_equipment` |
| `trigger_disable` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_trigger_disable` |
| `cache` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_cache` |
| `budget_stop` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m2_budget` |

**Remaining external evidence:** Native collision matrices and hit outcomes, timing under live stats/latency, damage/effect and cancellation must be witnessed on exact candidate. Static native Lua proves the contract, not actual hits, native host result, performance or executable compatibility.

### 19. `ogryn_combatblade_p1_m3`

**Native source:** `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/ogryn_combatblade_p1_m3.lua`. **Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

**Actual native behavior and inheritance.** Slow clone 44-45 and overrides 84-89. Idle left 107-157 and wield-right 376-429 both L->light_1 (484-568 smiter_stab), not a left/right naming inference. H idle right .55 and wield left .5. L1->left2 649-703 -> L2 704-788 smiter_stab -> left3 158-207 -> L3 208-297 linesman -> right. Extra right_2 430-483 takes L3/H left .4; reached specifically after pushfollow 840-917 at .65. H right 569-648 smiter_plus, H left 298-375 linesman; left H goes to left3. Push 918-973 start left .5, pushfollow .45. Uppercut 974-1054 same native profile .4-.466667, start left .6, repeat 1; native ordinary sweep L3 permits special at .23. No stateful special class.

**Confirmed production support.** Graph preserves two separate windups with common L1 and distinct left3/right2 continuation. Existing exact L/H and direct lifecycle are usable without duplicate implementation.

**Remaining production contract.** Same exact direct comparison missing; cannot substitute M1/M2 route for M3 because distinct stab loop and pushfollow branch alter timing and value.

**Specific implementation units:** `MELEE02-DIRECT-COMPARISON`, `MELEE02-ACCEPTANCE`.

**Future acceptance:** Exact M3 two same-L1 roots, L2/L3 and right2 from pushfollow; idle uppercut, compare against fast stab loop; manual and defense interruption; native terminal.

**Exact native action and continuation references**

| Action / source lines | Kind; profile / contact window | Relevant legal continuations (native chain key -> destination @ chain_time) |
|---|---|---|
| `action_wield` 91-106 | wield;  | block -> action_block @default; start_attack -> action_melee_start_right @0.1 |
| `action_melee_start_left` 107-157 | windup;  | light_attack -> action_light_1 @default; heavy_attack -> action_right_heavy @0.55; block -> action_block @default |
| `action_melee_start_left_3` 158-207 | windup;  | light_attack -> action_light_3 @default; heavy_attack -> action_right_heavy @0.55; block -> action_block @default |
| `action_light_3` 208-297 | sweep; combat_blade_light_linesman; 0.3..0.4666666666666667; power 500 | block -> action_block @0.42; start_attack -> action_melee_start_right @0.65; special_action -> action_special_uppercut @0.23 |
| `action_left_heavy` 298-375 | sweep; combat_blade_heavy_linesman; 0.26666666666666666..0.38333333333333336; power 500 | start_attack -> action_melee_start_left_3 @0.75; special_action -> action_special_uppercut @0.42; block -> action_block @0.5 |
| `action_melee_start_right` 376-429 | windup;  | light_attack -> action_light_1 @default; heavy_attack -> action_left_heavy @0.5; block -> action_block @default |
| `action_melee_start_right_2` 430-483 | windup;  | light_attack -> action_light_3 @default; heavy_attack -> action_left_heavy @0.4; block -> action_block @default |
| `action_light_1` 484-568 | sweep; combat_blade_light_smiter_stab; 0.2..0.26666666666666666; power 500 | block -> action_block @0.55; start_attack -> action_melee_start_left_2 @0.5; special_action -> action_special_uppercut @0.3 |
| `action_right_heavy` 569-648 | sweep; combat_blade_heavy_smiter_plus; 0.23333333333333334..0.3333333333333333; power 500 | start_attack -> action_melee_start_right @0.8; special_action -> action_special_uppercut @0.42; block -> action_block @0.65 |
| `action_melee_start_left_2` 649-703 | windup;  | light_attack -> action_light_2 @default; heavy_attack -> action_right_heavy @0.55; block -> action_block @default |
| `action_light_2` 704-788 | sweep; combat_blade_light_smiter_stab; 0.2..0.26666666666666666; power 500 | start_attack -> action_melee_start_left_3 @0.45; special_action -> action_special_uppercut @0.3; block -> action_block @0.5 |
| `action_block` 789-839 | block;  | push -> action_push @0.15; special_action -> action_special_uppercut @0.25 |
| `action_right_light_pushfollow` 840-917 | sweep; combat_blade_light_linesman; 0.23333333333333334..0.3; power 525 | start_attack -> action_melee_start_right_2 @0.65; block -> action_block @0.75; special_action -> action_special_uppercut @0.75 |
| `action_push` 918-973 | push; ; power 500 | push_follow_up -> action_right_light_pushfollow @0.45; block -> action_block @0.5; special_action -> action_special_uppercut @0.45; start_attack -> action_melee_start_left @0.5 |
| `action_special_uppercut` 974-1054 | sweep; special_uppercut_plus; 0.4..0.4666666666666667; power 500 | start_attack -> action_melee_start_left @0.6; block -> action_block @0.7; special_action -> action_special_uppercut @1 |

**Native damage profile definitions/lineage:**
- `combat_blade_heavy_linesman`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/settings_templates/combat_blade_damage_profile_templates.lua:812-1018`.
- `combat_blade_heavy_smiter_plus`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/settings_templates/combat_blade_damage_profile_templates.lua:212-385`.
- `combat_blade_light_linesman`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/settings_templates/combat_blade_damage_profile_templates.lua:615-811`.
- `combat_blade_light_smiter_stab`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/settings_templates/combat_blade_damage_profile_templates.lua:560-614` parent `combat_blade_light_smiter` at 386-559.
- `special_uppercut_plus`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/settings_templates/combat_blade_damage_profile_templates.lua:1160-1286`.

**Relevant production functions:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua:146-234,307-340` - `legal_root_probe_next22 / profile_features`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:254-300,392-516` - `decision_edges / combo_edge_time18`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua:419-556,622-628` - `native_root_windup146 / native_root_edges146 / native_admission146 / native_condition146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua:78-221,279-333,509-756` - `decision_plan / build_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua:187-406,622-670,772-1420` - `measure_target / Engine.project / eligible / root_jobs35 / Engine.choose`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua:6-125,128-180,354-470` - `special_behavior / action_features / estimate_action_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua:30-323` - `update_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua:474-1395` - `_smart_melee_apply_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua:550-608` - `native guard and windup ownership`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponExceptions.lua:46-74` - `native_special_class146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua:6-125,158-360` - `preferred_special_edge / search`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeChainRouting.lua:343-419,1192-1290` - `native_route_search146 / chain_tactical_candidate146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua:274-515` - `special_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua:71-119,182-276,360-374` - `note_special_injected / direct_post146 / special_post_policy`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:6-35` - `direct_special_penalty`

**Acceptance fields:** 25/26 mapped, 1 native absence, no unmapped. `special_activation` is applicable for all; `powered_lane` absence only for non-Crowbar. Existing mapped cases preserve exact scope.

| Field | Existing suite / case or native absence |
|---|---|
| `neutral_root` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_continuous` |
| `native_light` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_light` |
| `native_heavy` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_heavy` |
| `hold_release` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_hold_release` |
| `damage_window` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_continuous` |
| `chain` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_continuous` |
| `natural_completion` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_natural_completion` |
| `guard` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_guard` |
| `guard_terminal` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_guard` |
| `guard_exit` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_guard` |
| `existing_commitment` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_existing_commitment` |
| `special_activation` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_special_activation` |
| `powered_lane` | Authenticated native absence required (no persistent powered lane) |
| `push` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_push` |
| `push_followup` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_push_followup` |
| `target_change` | `test_production143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_target_change` |
| `side_target` | `test_production143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_side_target` |
| `rear_target` | `test_production143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_rear_target` |
| `reach_rejection` | `test_production143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_reach_rejection` |
| `manual_lmb_priority` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_manual_lmb_priority` |
| `manual_rmb` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_manual_rmb` |
| `manual_takeover` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_manual_takeover` |
| `weapon_switch` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_equipment` |
| `trigger_disable` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_trigger_disable` |
| `cache` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_cache` |
| `budget_stop` | `test143.lua::native_matrix_melee_ogryn_combatblade_p1_m3_budget` |

**Remaining external evidence:** Native collision matrices and hit outcomes, timing under live stats/latency, damage/effect and cancellation must be witnessed on exact candidate. Static native Lua proves the contract, not actual hits, native host result, performance or executable compatibility.

### 20. `combatknife_p1_m1`

**Native source:** `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_knives/combatknife_p1_m1.lua`. **Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

**Actual native behavior and inheritance.** Fast clone 41-42; base parser release/hold cutoff .3, auto-completion 1. Root 76-123 L left_light 124-195/H left_heavy .3 196-264. Four light loop via right 265-314, left2 460-510, right2 584-633; left2 stab profile, other lights ninja_fencer; H two medium_ninja_fencer, right/left2 route. Push 832-880 to right or pushfollow at .25, pushfollow 757-831 medium_linesman. Jab 881-957 actual damage .24-.35, jab_special uppercut/no_cleave with very low attack and super_armor no HP damage but nonzero impact (profile 542-620); next start_attack .32 -> windup 958-1005, both L (release, no explicit chain_time) and H (.3) select left_heavy_jab_combo 1006-1074, medium_ninja_fencer. Thus fast L parser can release heavy-profile action; name is not input semantics. No resource/activation flag. Jab repeat .6.

**Confirmed production support.** Normal L/H, jab native press/terminal and legal jab follow-up represented. Existing search can compare relative direct utility on fallback. No need for a new weapon owner.

**Remaining production contract.** Exact engine ignores direct jab as root/future attack; tactical fallback scores terminal action and cost, not jab contact/control followed by actual L/H release path. It can miss favorable nonlethal interruption or short heavy-profile combo; cannot assume jab has high HP damage.

**Specific implementation units:** `MELEE02-DIRECT-COMPARISON`, `MELEE02-ACCEPTANCE`.

**Future acceptance:** Jab alone and jab -> L versus H to same exact native heavy-profile sweep, compare time and control with ordinary L/H, super_armor no body HP, no invented stagger guarantee, native terminal.

**Exact native action and continuation references**

| Action / source lines | Kind; profile / contact window | Relevant legal continuations (native chain key -> destination @ chain_time) |
|---|---|---|
| `action_wield` 56-75 | wield;  | start_attack -> action_melee_start_left @default; block -> action_block @default; special_action -> action_special_jab @default |
| `action_melee_start_left` 76-123 | windup;  | light_attack -> action_left_light @default; heavy_attack -> action_left_heavy @0.3; block -> action_block @default |
| `action_left_light` 124-195 | sweep; light_combat_knife_ninja_fencer; 0.24..0.35 | start_attack -> action_melee_start_right @0.4; special_action -> action_special_jab @0.45; block -> action_block @default |
| `action_left_heavy` 196-264 | sweep; medium_combat_knife_ninja_fencer; 0.3..0.4666666666666667 | start_attack -> action_melee_start_right_2 @0.5; special_action -> action_special_jab @0.55; block -> action_block @default |
| `action_melee_start_right` 265-314 | windup;  | light_attack -> action_right_light @default; heavy_attack -> action_right_heavy @0.3; block -> action_block @default |
| `action_right_light` 315-387 | sweep; light_combat_knife_ninja_fencer; 0.3..0.45 | start_attack -> action_melee_start_left_2 @0.4; special_action -> action_special_jab @0.45; block -> action_block @0 |
| `action_right_heavy` 388-459 | sweep; medium_combat_knife_ninja_fencer; 0.37..0.5 | start_attack -> action_melee_start_left_2 @0.5; special_action -> action_special_jab @0.55; block -> action_block @0.4 |
| `action_melee_start_left_2` 460-510 | windup;  | light_attack -> action_left_light_2 @default; heavy_attack -> action_left_heavy @0.3; block -> action_block @default |
| `action_left_light_2` 511-583 | sweep; light_combat_knife_ninja_fencer_stab; 0.2833333333333333..0.35 | special_action -> action_special_jab @0.5; start_attack -> action_melee_start_right_2 @0.45; block -> action_block @default |
| `action_melee_start_right_2` 584-633 | windup;  | light_attack -> action_right_light_2 @default; heavy_attack -> action_right_heavy @0.3; block -> action_block @default |
| `action_right_light_2` 634-706 | sweep; light_combat_knife_ninja_fencer; 0.3..0.4 | special_action -> action_special_jab @0.6; start_attack -> action_melee_start_left @0.55; block -> action_block @0 |
| `action_block` 707-756 | block;  | push -> action_push @default; special_action -> action_special_jab @0.25 |
| `action_right_light_pushfollow` 757-831 | sweep; medium_combat_knife_linesman; 0.266..0.38 | special_action -> action_special_jab @0.44; start_attack -> action_melee_start_right @0.44; block -> action_block @0.4 |
| `action_push` 832-880 | push;  | start_attack -> action_melee_start_right @0.25; push_follow_up -> action_right_light_pushfollow @0.25; block -> action_block @0.32 |
| `action_special_jab` 881-957 | sweep; jab_special; 0.24..0.35 | start_attack -> action_melee_start_left_jab_combo @0.32; special_action -> action_special_jab @0.6; block -> action_block @0.3 |
| `action_melee_start_left_jab_combo` 958-1005 | windup;  | light_attack -> action_left_heavy_jab_combo @default; heavy_attack -> action_left_heavy_jab_combo @0.3; block -> action_block @default |
| `action_left_heavy_jab_combo` 1006-1074 | sweep; medium_combat_knife_ninja_fencer; 0.3..0.4666666666666667 | start_attack -> action_melee_start_right_2 @0.5; special_action -> action_special_jab @0.4; block -> action_block @default |

**Native damage profile definitions/lineage:**
- `jab_special`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_knives/settings_templates/combat_knife_damage_profile_templates.lua:542-653`.
- `light_combat_knife_ninja_fencer`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_knives/settings_templates/combat_knife_damage_profile_templates.lua:71-178`.
- `light_combat_knife_ninja_fencer_stab`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_knives/settings_templates/combat_knife_damage_profile_templates.lua:179-230` parent `light_combat_knife_ninja_fencer` at 71-178.
- `medium_combat_knife_linesman`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_knives/settings_templates/combat_knife_damage_profile_templates.lua:362-526`.
- `medium_combat_knife_ninja_fencer`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_knives/settings_templates/combat_knife_damage_profile_templates.lua:231-361`.

**Relevant production functions:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua:146-234,307-340` - `legal_root_probe_next22 / profile_features`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:254-300,392-516` - `decision_edges / combo_edge_time18`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua:419-556,622-628` - `native_root_windup146 / native_root_edges146 / native_admission146 / native_condition146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua:78-221,279-333,509-756` - `decision_plan / build_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua:187-406,622-670,772-1420` - `measure_target / Engine.project / eligible / root_jobs35 / Engine.choose`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua:6-125,128-180,354-470` - `special_behavior / action_features / estimate_action_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua:30-323` - `update_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua:474-1395` - `_smart_melee_apply_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua:550-608` - `native guard and windup ownership`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponExceptions.lua:46-74` - `native_special_class146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua:6-125,158-360` - `preferred_special_edge / search`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeChainRouting.lua:343-419,1192-1290` - `native_route_search146 / chain_tactical_candidate146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua:274-515` - `special_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua:71-119,182-276,360-374` - `note_special_injected / direct_post146 / special_post_policy`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:6-35` - `direct_special_penalty`

**Acceptance fields:** 25/26 mapped, 1 native absence, no unmapped. `special_activation` is applicable for all; `powered_lane` absence only for non-Crowbar. Existing mapped cases preserve exact scope.

| Field | Existing suite / case or native absence |
|---|---|
| `neutral_root` | `test143.lua::native_matrix_melee_combatknife_p1_m1_continuous` |
| `native_light` | `test143.lua::native_matrix_melee_combatknife_p1_m1_light` |
| `native_heavy` | `test143.lua::native_matrix_melee_combatknife_p1_m1_heavy` |
| `hold_release` | `test143.lua::native_matrix_melee_combatknife_p1_m1_hold_release` |
| `damage_window` | `test143.lua::native_matrix_melee_combatknife_p1_m1_continuous` |
| `chain` | `test143.lua::native_matrix_melee_combatknife_p1_m1_continuous` |
| `natural_completion` | `test143.lua::native_matrix_melee_combatknife_p1_m1_natural_completion` |
| `guard` | `test143.lua::native_matrix_melee_combatknife_p1_m1_guard` |
| `guard_terminal` | `test143.lua::native_matrix_melee_combatknife_p1_m1_guard` |
| `guard_exit` | `test143.lua::native_matrix_melee_combatknife_p1_m1_guard` |
| `existing_commitment` | `test143.lua::native_matrix_melee_combatknife_p1_m1_existing_commitment` |
| `special_activation` | `test143.lua::native_matrix_melee_combatknife_p1_m1_special_activation` |
| `powered_lane` | Authenticated native absence required (no persistent powered lane) |
| `push` | `test143.lua::native_matrix_melee_combatknife_p1_m1_push` |
| `push_followup` | `test143.lua::native_matrix_melee_combatknife_p1_m1_push_followup` |
| `target_change` | `test_production143.lua::native_matrix_melee_combatknife_p1_m1_target_change` |
| `side_target` | `test_production143.lua::native_matrix_melee_combatknife_p1_m1_side_target` |
| `rear_target` | `test_production143.lua::native_matrix_melee_combatknife_p1_m1_rear_target` |
| `reach_rejection` | `test_production143.lua::native_matrix_melee_combatknife_p1_m1_reach_rejection` |
| `manual_lmb_priority` | `test143.lua::native_matrix_melee_combatknife_p1_m1_manual_lmb_priority` |
| `manual_rmb` | `test143.lua::native_matrix_melee_combatknife_p1_m1_manual_rmb` |
| `manual_takeover` | `test143.lua::native_matrix_melee_combatknife_p1_m1_manual_takeover` |
| `weapon_switch` | `test143.lua::native_matrix_melee_combatknife_p1_m1_equipment` |
| `trigger_disable` | `test143.lua::native_matrix_melee_combatknife_p1_m1_trigger_disable` |
| `cache` | `test143.lua::native_matrix_melee_combatknife_p1_m1_cache` |
| `budget_stop` | `test143.lua::native_matrix_melee_combatknife_p1_m1_budget` |

**Remaining external evidence:** Native collision matrices and hit outcomes, timing under live stats/latency, damage/effect and cancellation must be witnessed on exact candidate. Static native Lua proves the contract, not actual hits, native host result, performance or executable compatibility.

### 21. `combatknife_p1_m2`

**Native source:** `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_knives/combatknife_p1_m2.lua`. **Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

**Actual native behavior and inheritance.** Fast clone 41-42. Root 76-123 as M1; L loop 124-195,315-387,511-583,634-706 all ninja_fencer; first two heavies medium_linesman 196-264/388-459. Left2 windup 460-510 H .3 -> unique heavy_3 707-778 medium_ninja_fencer, then left .53. Push 908-956 and pushfollow 829-907. Jab 957-1032 .24-.35 -> start_attack .32 -> action_melee_start_left_jab_combo 1033 onward, L and H use same action_left_heavy_jab_combo, exact chain timing in table below; returns to native continuation, not a free heavy. Native jab profile same as M1 with actual armor/control distinction; no resource flag.

**Confirmed production support.** Existing planner uses actual damage profile per named sweep and distinct H3 lane; native special executor unchanged.

**Remaining production contract.** Same exact comparison omission, but ordinary M2 H3 and linesman heavies must be compared separately from M1.

**Specific implementation units:** `MELEE02-DIRECT-COMPARISON`, `MELEE02-ACCEPTANCE`.

**Future acceptance:** M2 H3 from left2, both jab follow-up parser branches, different ordinary heavy armor profiles; low/zero HP damage vs useful interruption; exact native action terminal and ownership.

**Exact native action and continuation references**

| Action / source lines | Kind; profile / contact window | Relevant legal continuations (native chain key -> destination @ chain_time) |
|---|---|---|
| `action_wield` 56-75 | wield;  | start_attack -> action_melee_start_left @default; block -> action_block @default; special_action -> action_special_jab @default |
| `action_melee_start_left` 76-123 | windup;  | light_attack -> action_left_light @default; heavy_attack -> action_left_heavy @0.3; block -> action_block @default |
| `action_left_light` 124-195 | sweep; light_combat_knife_ninja_fencer; 0.24..0.35 | start_attack -> action_melee_start_right @0.4; special_action -> action_special_jab @0.45; block -> action_block @default |
| `action_left_heavy` 196-264 | sweep; medium_combat_knife_linesman; 0.3..0.4 | start_attack -> action_melee_start_right @0.5; special_action -> action_special_jab @0.55; block -> action_block @default |
| `action_melee_start_right` 265-314 | windup;  | light_attack -> action_right_light @default; heavy_attack -> action_right_heavy @0.3; block -> action_block @default |
| `action_right_light` 315-387 | sweep; light_combat_knife_ninja_fencer; 0.3..0.39 | start_attack -> action_melee_start_left_2 @0.4; special_action -> action_special_jab @0.45; block -> action_block @0 |
| `action_right_heavy` 388-459 | sweep; medium_combat_knife_linesman; 0.36666666666666664..0.43333333333333335 | start_attack -> action_melee_start_left_2 @0.5; special_action -> action_special_jab @0.55; block -> action_block @0.4 |
| `action_melee_start_left_2` 460-510 | windup;  | light_attack -> action_left_light_2 @default; heavy_attack -> action_heavy_3 @0.3; block -> action_block @default |
| `action_left_light_2` 511-583 | sweep; light_combat_knife_ninja_fencer; 0.29..0.35 | special_action -> action_special_jab @0.5; start_attack -> action_melee_start_right_2 @0.45; block -> action_block @default |
| `action_melee_start_right_2` 584-633 | windup;  | light_attack -> action_right_light_2 @default; heavy_attack -> action_right_heavy @0.3; block -> action_block @default |
| `action_right_light_2` 634-706 | sweep; light_combat_knife_ninja_fencer; 0.3..0.39 | special_action -> action_special_jab @0.6; start_attack -> action_melee_start_left @0.55; block -> action_block @0 |
| `action_heavy_3` 707-778 | sweep; medium_combat_knife_ninja_fencer; 0.3..0.4666666666666667 | start_attack -> action_melee_start_left @0.53; special_action -> action_special_jab @0.55; block -> action_block @0.4 |
| `action_block` 779-828 | block;  | push -> action_push @default; special_action -> action_special_jab @0.25 |
| `action_right_light_pushfollow` 829-907 | sweep; medium_combat_knife_linesman; 0.2833333333333333..0.35 | special_action -> action_special_jab @0.44; start_attack -> action_melee_start_right @0.44; block -> action_block @0.4 |
| `action_push` 908-956 | push;  | start_attack -> action_melee_start_right @0.25; push_follow_up -> action_right_light_pushfollow @0.25; block -> action_block @0.32 |
| `action_special_jab` 957-1032 | sweep; jab_special; 0.24..0.35 | start_attack -> action_melee_start_left_jab_combo @0.32; special_action -> action_special_jab @0.6; block -> action_block @0.3 |
| `action_melee_start_left_jab_combo` 1033-1079 | windup;  | light_attack -> action_left_heavy_jab_combo @default; heavy_attack -> action_left_heavy_jab_combo @0.3; block -> action_block @default |
| `action_left_heavy_jab_combo` 1080-1149 | sweep; medium_combat_knife_ninja_fencer; 0.3..0.4666666666666667; power 400 | start_attack -> action_melee_start_right_2 @0.5; special_action -> action_special_jab @0.85; block -> action_block @default |

**Native damage profile definitions/lineage:**
- `jab_special`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_knives/settings_templates/combat_knife_damage_profile_templates.lua:542-653`.
- `light_combat_knife_ninja_fencer`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_knives/settings_templates/combat_knife_damage_profile_templates.lua:71-178`.
- `medium_combat_knife_linesman`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_knives/settings_templates/combat_knife_damage_profile_templates.lua:362-526`.
- `medium_combat_knife_ninja_fencer`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_knives/settings_templates/combat_knife_damage_profile_templates.lua:231-361`.

**Relevant production functions:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua:146-234,307-340` - `legal_root_probe_next22 / profile_features`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:254-300,392-516` - `decision_edges / combo_edge_time18`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua:419-556,622-628` - `native_root_windup146 / native_root_edges146 / native_admission146 / native_condition146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua:78-221,279-333,509-756` - `decision_plan / build_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua:187-406,622-670,772-1420` - `measure_target / Engine.project / eligible / root_jobs35 / Engine.choose`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua:6-125,128-180,354-470` - `special_behavior / action_features / estimate_action_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua:30-323` - `update_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua:474-1395` - `_smart_melee_apply_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua:550-608` - `native guard and windup ownership`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponExceptions.lua:46-74` - `native_special_class146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua:6-125,158-360` - `preferred_special_edge / search`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeChainRouting.lua:343-419,1192-1290` - `native_route_search146 / chain_tactical_candidate146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua:274-515` - `special_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua:71-119,182-276,360-374` - `note_special_injected / direct_post146 / special_post_policy`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:6-35` - `direct_special_penalty`

**Acceptance fields:** 25/26 mapped, 1 native absence, no unmapped. `special_activation` is applicable for all; `powered_lane` absence only for non-Crowbar. Existing mapped cases preserve exact scope.

| Field | Existing suite / case or native absence |
|---|---|
| `neutral_root` | `test143.lua::native_matrix_melee_combatknife_p1_m2_continuous` |
| `native_light` | `test143.lua::native_matrix_melee_combatknife_p1_m2_light` |
| `native_heavy` | `test143.lua::native_matrix_melee_combatknife_p1_m2_heavy` |
| `hold_release` | `test143.lua::native_matrix_melee_combatknife_p1_m2_hold_release` |
| `damage_window` | `test143.lua::native_matrix_melee_combatknife_p1_m2_continuous` |
| `chain` | `test143.lua::native_matrix_melee_combatknife_p1_m2_continuous` |
| `natural_completion` | `test143.lua::native_matrix_melee_combatknife_p1_m2_natural_completion` |
| `guard` | `test143.lua::native_matrix_melee_combatknife_p1_m2_guard` |
| `guard_terminal` | `test143.lua::native_matrix_melee_combatknife_p1_m2_guard` |
| `guard_exit` | `test143.lua::native_matrix_melee_combatknife_p1_m2_guard` |
| `existing_commitment` | `test143.lua::native_matrix_melee_combatknife_p1_m2_existing_commitment` |
| `special_activation` | `test143.lua::native_matrix_melee_combatknife_p1_m2_special_activation` |
| `powered_lane` | Authenticated native absence required (no persistent powered lane) |
| `push` | `test143.lua::native_matrix_melee_combatknife_p1_m2_push` |
| `push_followup` | `test143.lua::native_matrix_melee_combatknife_p1_m2_push_followup` |
| `target_change` | `test_production143.lua::native_matrix_melee_combatknife_p1_m2_target_change` |
| `side_target` | `test_production143.lua::native_matrix_melee_combatknife_p1_m2_side_target` |
| `rear_target` | `test_production143.lua::native_matrix_melee_combatknife_p1_m2_rear_target` |
| `reach_rejection` | `test_production143.lua::native_matrix_melee_combatknife_p1_m2_reach_rejection` |
| `manual_lmb_priority` | `test143.lua::native_matrix_melee_combatknife_p1_m2_manual_lmb_priority` |
| `manual_rmb` | `test143.lua::native_matrix_melee_combatknife_p1_m2_manual_rmb` |
| `manual_takeover` | `test143.lua::native_matrix_melee_combatknife_p1_m2_manual_takeover` |
| `weapon_switch` | `test143.lua::native_matrix_melee_combatknife_p1_m2_equipment` |
| `trigger_disable` | `test143.lua::native_matrix_melee_combatknife_p1_m2_trigger_disable` |
| `cache` | `test143.lua::native_matrix_melee_combatknife_p1_m2_cache` |
| `budget_stop` | `test143.lua::native_matrix_melee_combatknife_p1_m2_budget` |

**Remaining external evidence:** Native collision matrices and hit outcomes, timing under live stats/latency, damage/effect and cancellation must be witnessed on exact candidate. Static native Lua proves the contract, not actual hits, native host result, performance or executable compatibility.

### 22. `combatsword_p1_m1`

**Native source:** `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p1_m1.lua`. **Disposition:** `IMPLEMENTED_AWAITING_VALIDATION`.

**Actual native behavior and inheritance.** Mid cloned input with synthetic-native parry key buffer 0 and no input_sequence, appended to hierarchy. Left root 86-146 H .65, right 314-375 H .54, left2 541-604 H .56, right2 696-757 H .4 -> right_heavy_2 758-833 smiter. L sequence left/right linesman and left2 smiter; right2 returns right_light rather than new L4. Push 1121-1174 followup 1061-1120 at .25 and separate windup 834-896 at .3. Parry block 946-994 (parry_block=true, total1.5) has_blocked maps native parry input .25 -> attack_special 995-1060; ordinary start .2 -> left, repeat special 1.25, block branch from actual source. Riposte damage profile combatsword_parry_special; start_attack .4 -> left2. No stateful activation or Peril charge. Native block/attack owner, not offensive special utility.

**Confirmed production support.** SmartDefense selects actual action_parry_special, validates native chain and incoming blockability, and Core writes one native special edge. Native automatic has_blocked branch performs riposte; melee trigger does not override block with automatic L/H. Native source and existing arbitration support all reviewed branches. No separate new parry owner.

**Remaining production contract.** No isolated production gap for this mark. Existing generic parry time/window verification remains acceptance, including native has_blocked and riposte rather than just block start.

**Specific implementation units:** `MELEE02-ACCEPTANCE`.

**Future acceptance:** Exact block success then automatic riposte with matching context, no synthesized parry input, early ordinary continuation only when actual player/native legal action allows, miss/no-hit/cancel, right_heavy_2 and push combo. Observe native contact separately.

**Exact native action and continuation references**

| Action / source lines | Kind; profile / contact window | Relevant legal continuations (native chain key -> destination @ chain_time) |
|---|---|---|
| `action_wield` 66-85 | wield;  | start_attack -> action_melee_start_left @default; block -> action_block @default; special_action -> action_parry_special @default |
| `action_melee_start_left` 86-146 | windup;  | light_attack -> action_left_light @0; heavy_attack -> action_left_heavy @0.65; block -> action_block @default; special_action -> action_parry_special @default |
| `action_left_light` 147-239 | sweep; light_combatsword_linesman; 0.31..0.4 | start_attack -> action_melee_start_right @0.4; block -> action_block @0; special_action -> action_parry_special @0.4 |
| `action_left_heavy` 240-313 | sweep; heavy_combatsword; 0.08..0.26 | start_attack -> action_melee_start_right @0.4; block -> action_block @0.4; special_action -> action_parry_special @0.4 |
| `action_melee_start_right` 314-375 | windup;  | light_attack -> action_right_light @0; heavy_attack -> action_right_heavy @0.54; block -> action_block @default; special_action -> action_parry_special @default |
| `action_right_light` 376-464 | sweep; light_combatsword_linesman; 0.35..0.48 | start_attack -> action_melee_start_left_2 @0.6; block -> action_block @0; special_action -> action_parry_special @0.45 |
| `action_right_heavy` 465-540 | sweep; heavy_combatsword; 0.1..0.3 | start_attack -> action_melee_start_left_2 @0.5; block -> action_block @0.45; special_action -> action_parry_special @0.5 |
| `action_melee_start_left_2` 541-604 | windup;  | light_attack -> action_left_light_2 @0; heavy_attack -> action_left_heavy @0.56; block -> action_block @default; special_action -> action_parry_special @0.5 |
| `action_left_light_2` 605-695 | sweep; light_combatsword_smiter; 0.3..0.46; power 545 | start_attack -> action_melee_start_right_2 @0.5; block -> action_block @0; special_action -> action_parry_special @0.48 |
| `action_melee_start_right_2` 696-757 | windup;  | light_attack -> action_right_light @0; heavy_attack -> action_right_heavy_2 @0.4; block -> action_block @default; special_action -> action_parry_special @default |
| `action_right_heavy_2` 758-833 | sweep; heavy_combatsword_smiter; 0.2..0.3; power 540 | start_attack -> action_melee_start_left @0.3; block -> action_block @0.45; special_action -> action_parry_special @0.5 |
| `action_melee_start_push_combo` 834-896 | windup;  | light_attack -> action_left_light_2 @0; heavy_attack -> action_left_heavy @0.56; block -> action_block @default; special_action -> action_parry_special @0.5 |
| `action_block` 897-945 | block;  | push -> action_push @default; special_action -> action_parry_special @default |
| `action_parry_special` 946-994 | block;  | parry -> action_attack_special @0.25; start_attack -> action_melee_start_left @0.2; block -> action_block @1.25; special_action -> action_parry_special @1.25 |
| `action_attack_special` 995-1060 | sweep; combatsword_parry_special; 0.15..0.3 | start_attack -> action_melee_start_left_2 @0.4; block -> action_block @0.45; special_action -> action_parry_special @0.45 |
| `action_right_light_pushfollow` 1061-1120 | sweep; light_combatsword_linesman; 0.35..0.45; power 535 | start_attack -> action_melee_start_left_2 @0.4; block -> action_block @0.55; special_action -> action_parry_special @0.45 |
| `action_push` 1121-1174 | push;  | push_follow_up -> action_right_light_pushfollow @0.25; block -> action_block @0.3; start_attack -> action_melee_start_push_combo @0.3; special_action -> action_parry_special @0.3 |

**Native damage profile definitions/lineage:**
- `combatsword_parry_special`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1123-1243`.
- `heavy_combatsword`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1244-1361`.
- `heavy_combatsword_smiter`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1375-1492`.
- `light_combatsword_linesman`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:97-176`.
- `light_combatsword_smiter`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:999-1093`.

**Relevant production functions:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua:146-234,307-340` - `legal_root_probe_next22 / profile_features`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:254-300,392-516` - `decision_edges / combo_edge_time18`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua:419-556,622-628` - `native_root_windup146 / native_root_edges146 / native_admission146 / native_condition146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua:78-221,279-333,509-756` - `decision_plan / build_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua:187-406,622-670,772-1420` - `measure_target / Engine.project / eligible / root_jobs35 / Engine.choose`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua:6-125,128-180,354-470` - `special_behavior / action_features / estimate_action_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua:30-323` - `update_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua:474-1395` - `_smart_melee_apply_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua:550-608` - `native guard and windup ownership`
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:734-785,1509-1565,1642-1667` - `_parry_chain_plan / _can_parry / _sd_trace_parry23`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua:413-437,745-782` - `existing parry selection and fallback block/dodge`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1270-1301` - `parse_input140, _parry_request branch`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatContextProvider.lua:175-195` - `api:peril`

**Acceptance fields:** 25/26 mapped, 1 native absence, no unmapped. `special_activation` is applicable for all; `powered_lane` absence only for non-Crowbar. Existing mapped cases preserve exact scope.

| Field | Existing suite / case or native absence |
|---|---|
| `neutral_root` | `test143.lua::native_matrix_melee_combatsword_p1_m1_continuous` |
| `native_light` | `test143.lua::native_matrix_melee_combatsword_p1_m1_light` |
| `native_heavy` | `test143.lua::native_matrix_melee_combatsword_p1_m1_heavy` |
| `hold_release` | `test143.lua::native_matrix_melee_combatsword_p1_m1_hold_release` |
| `damage_window` | `test143.lua::native_matrix_melee_combatsword_p1_m1_continuous` |
| `chain` | `test143.lua::native_matrix_melee_combatsword_p1_m1_continuous` |
| `natural_completion` | `test143.lua::native_matrix_melee_combatsword_p1_m1_natural_completion` |
| `guard` | `test143.lua::native_matrix_melee_combatsword_p1_m1_guard` |
| `guard_terminal` | `test143.lua::native_matrix_melee_combatsword_p1_m1_guard` |
| `guard_exit` | `test143.lua::native_matrix_melee_combatsword_p1_m1_guard` |
| `existing_commitment` | `test143.lua::native_matrix_melee_combatsword_p1_m1_existing_commitment` |
| `special_activation` | `test143.lua::native_matrix_melee_combatsword_p1_m1_special_activation` |
| `powered_lane` | Authenticated native absence required (no persistent powered lane) |
| `push` | `test143.lua::native_matrix_melee_combatsword_p1_m1_push` |
| `push_followup` | `test143.lua::native_matrix_melee_combatsword_p1_m1_push_followup` |
| `target_change` | `test_production143.lua::native_matrix_melee_combatsword_p1_m1_target_change` |
| `side_target` | `test_production143.lua::native_matrix_melee_combatsword_p1_m1_side_target` |
| `rear_target` | `test_production143.lua::native_matrix_melee_combatsword_p1_m1_rear_target` |
| `reach_rejection` | `test_production143.lua::native_matrix_melee_combatsword_p1_m1_reach_rejection` |
| `manual_lmb_priority` | `test143.lua::native_matrix_melee_combatsword_p1_m1_manual_lmb_priority` |
| `manual_rmb` | `test143.lua::native_matrix_melee_combatsword_p1_m1_manual_rmb` |
| `manual_takeover` | `test143.lua::native_matrix_melee_combatsword_p1_m1_manual_takeover` |
| `weapon_switch` | `test143.lua::native_matrix_melee_combatsword_p1_m1_equipment` |
| `trigger_disable` | `test143.lua::native_matrix_melee_combatsword_p1_m1_trigger_disable` |
| `cache` | `test143.lua::native_matrix_melee_combatsword_p1_m1_cache` |
| `budget_stop` | `test143.lua::native_matrix_melee_combatsword_p1_m1_budget` |

**Remaining external evidence:** Native collision matrices and hit outcomes, timing under live stats/latency, damage/effect and cancellation must be witnessed on exact candidate. Static native Lua proves the contract, not actual hits, native host result, performance or executable compatibility.

### 23. `combatsword_p1_m2`

**Native source:** `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p1_m2.lua`. **Disposition:** `IMPLEMENTED_AWAITING_VALIDATION`.

**Actual native behavior and inheritance.** Mid clone plus native-only parry key. Root 86-146 H .45 smiter left 238-310, right 311-372 H .54 linesman heavy 460-533. Left2 534-597 H .46, right2 686-747 L right_light_2 748-835 and H right .54. Four L linesman loop with .55 return left from L4. Push 943-995 normal .35 left or .25 pushfollow 885-942 smiter. Parry 996-1044 has_blocked -> attack_special 1045-1107 at .25, return left2 .4; same native block semantics as M1, no cost. Actual class and chain state, not special name, controls activation.

**Confirmed production support.** Shared P1 parry ownership and native L/H root handling; preserves M2 quicker H1 and four-L route. No persistent flag required.

**Remaining production contract.** No isolated production gap. Exact native riposte and blocked-on-minion distinction require acceptance, not another controller.

**Specific implementation units:** `MELEE02-ACCEPTANCE`.

**Future acceptance:** Four distinct L positions and fast H1; successful parry, cancellation, no has_blocked => no riposte; context-linked automatic branch; manual interruption and terminal.

**Exact native action and continuation references**

| Action / source lines | Kind; profile / contact window | Relevant legal continuations (native chain key -> destination @ chain_time) |
|---|---|---|
| `action_wield` 66-85 | wield;  | start_attack -> action_melee_start_left @default; block -> action_block @default; special_action -> action_parry_special @default |
| `action_melee_start_left` 86-146 | windup;  | light_attack -> action_left_light @0; heavy_attack -> action_left_heavy @0.45; block -> action_block @default; special_action -> action_parry_special @default |
| `action_left_light` 147-237 | sweep; light_combatsword_linesman; 0.32..0.4 | start_attack -> action_melee_start_right @0.4; block -> action_block @0; special_action -> action_parry_special @0.4 |
| `action_left_heavy` 238-310 | sweep; heavy_combatsword_smiter; 0.1..0.3 | start_attack -> action_melee_start_right @0.4; block -> action_block @0.4; special_action -> action_parry_special @0.4 |
| `action_melee_start_right` 311-372 | windup;  | light_attack -> action_right_light @0; heavy_attack -> action_right_heavy @0.54; block -> action_block @default; special_action -> action_parry_special @default |
| `action_right_light` 373-459 | sweep; light_combatsword_linesman; 0.35..0.48 | start_attack -> action_melee_start_left_2 @0.65; block -> action_block @0; special_action -> action_parry_special @0.45 |
| `action_right_heavy` 460-533 | sweep; heavy_combatsword; 0.1..0.3 | start_attack -> action_melee_start_left_2 @0.3; block -> action_block @0.45; special_action -> action_parry_special @0.5 |
| `action_melee_start_left_2` 534-597 | windup;  | light_attack -> action_left_light_2 @0; heavy_attack -> action_left_heavy @0.46; block -> action_block @default; special_action -> action_parry_special @0.5 |
| `action_left_light_2` 598-685 | sweep; light_combatsword_linesman; 0.3..0.435 | start_attack -> action_melee_start_right_2 @0.45; block -> action_block @0; special_action -> action_parry_special @0.45 |
| `action_melee_start_right_2` 686-747 | windup;  | light_attack -> action_right_light_2 @0; heavy_attack -> action_right_heavy @0.54; block -> action_block @default; special_action -> action_parry_special @default |
| `action_right_light_2` 748-835 | sweep; light_combatsword_linesman; 0.32..0.48; power 550 | start_attack -> action_melee_start_left @0.55; block -> action_block @0; special_action -> action_parry_special @0.45 |
| `action_block` 836-884 | block;  | push -> action_push @default; special_action -> action_parry_special @default |
| `action_right_light_pushfollow` 885-942 | sweep; light_combatsword_smiter; 0.35..0.45 | start_attack -> action_melee_start_left_2 @0.4; block -> action_block @0.55; special_action -> action_parry_special @0.4 |
| `action_push` 943-995 | push;  | push_follow_up -> action_right_light_pushfollow @0.25; block -> action_block @0.3; start_attack -> action_melee_start_left @0.35; special_action -> action_parry_special @0.3 |
| `action_parry_special` 996-1044 | block;  | parry -> action_attack_special @0.25; start_attack -> action_melee_start_left @0.2; block -> action_block @1.25; special_action -> action_parry_special @1.25 |
| `action_attack_special` 1045-1107 | sweep; combatsword_parry_special; 0.15..0.3 | start_attack -> action_melee_start_left_2 @0.4; block -> action_block @0.45; special_action -> action_parry_special @0.45 |

**Native damage profile definitions/lineage:**
- `combatsword_parry_special`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1123-1243`.
- `heavy_combatsword`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1244-1361`.
- `heavy_combatsword_smiter`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1375-1492`.
- `light_combatsword_linesman`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:97-176`.
- `light_combatsword_smiter`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:999-1093`.

**Relevant production functions:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua:146-234,307-340` - `legal_root_probe_next22 / profile_features`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:254-300,392-516` - `decision_edges / combo_edge_time18`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua:419-556,622-628` - `native_root_windup146 / native_root_edges146 / native_admission146 / native_condition146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua:78-221,279-333,509-756` - `decision_plan / build_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua:187-406,622-670,772-1420` - `measure_target / Engine.project / eligible / root_jobs35 / Engine.choose`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua:6-125,128-180,354-470` - `special_behavior / action_features / estimate_action_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua:30-323` - `update_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua:474-1395` - `_smart_melee_apply_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua:550-608` - `native guard and windup ownership`
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:734-785,1509-1565,1642-1667` - `_parry_chain_plan / _can_parry / _sd_trace_parry23`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua:413-437,745-782` - `existing parry selection and fallback block/dodge`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1270-1301` - `parse_input140, _parry_request branch`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatContextProvider.lua:175-195` - `api:peril`

**Acceptance fields:** 25/26 mapped, 1 native absence, no unmapped. `special_activation` is applicable for all; `powered_lane` absence only for non-Crowbar. Existing mapped cases preserve exact scope.

| Field | Existing suite / case or native absence |
|---|---|
| `neutral_root` | `test143.lua::native_matrix_melee_combatsword_p1_m2_continuous` |
| `native_light` | `test143.lua::native_matrix_melee_combatsword_p1_m2_light` |
| `native_heavy` | `test143.lua::native_matrix_melee_combatsword_p1_m2_heavy` |
| `hold_release` | `test143.lua::native_matrix_melee_combatsword_p1_m2_hold_release` |
| `damage_window` | `test143.lua::native_matrix_melee_combatsword_p1_m2_continuous` |
| `chain` | `test143.lua::native_matrix_melee_combatsword_p1_m2_continuous` |
| `natural_completion` | `test143.lua::native_matrix_melee_combatsword_p1_m2_natural_completion` |
| `guard` | `test143.lua::native_matrix_melee_combatsword_p1_m2_guard` |
| `guard_terminal` | `test143.lua::native_matrix_melee_combatsword_p1_m2_guard` |
| `guard_exit` | `test143.lua::native_matrix_melee_combatsword_p1_m2_guard` |
| `existing_commitment` | `test143.lua::native_matrix_melee_combatsword_p1_m2_existing_commitment` |
| `special_activation` | `test143.lua::native_matrix_melee_combatsword_p1_m2_special_activation` |
| `powered_lane` | Authenticated native absence required (no persistent powered lane) |
| `push` | `test143.lua::native_matrix_melee_combatsword_p1_m2_push` |
| `push_followup` | `test143.lua::native_matrix_melee_combatsword_p1_m2_push_followup` |
| `target_change` | `test_production143.lua::native_matrix_melee_combatsword_p1_m2_target_change` |
| `side_target` | `test_production143.lua::native_matrix_melee_combatsword_p1_m2_side_target` |
| `rear_target` | `test_production143.lua::native_matrix_melee_combatsword_p1_m2_rear_target` |
| `reach_rejection` | `test_production143.lua::native_matrix_melee_combatsword_p1_m2_reach_rejection` |
| `manual_lmb_priority` | `test143.lua::native_matrix_melee_combatsword_p1_m2_manual_lmb_priority` |
| `manual_rmb` | `test143.lua::native_matrix_melee_combatsword_p1_m2_manual_rmb` |
| `manual_takeover` | `test143.lua::native_matrix_melee_combatsword_p1_m2_manual_takeover` |
| `weapon_switch` | `test143.lua::native_matrix_melee_combatsword_p1_m2_equipment` |
| `trigger_disable` | `test143.lua::native_matrix_melee_combatsword_p1_m2_trigger_disable` |
| `cache` | `test143.lua::native_matrix_melee_combatsword_p1_m2_cache` |
| `budget_stop` | `test143.lua::native_matrix_melee_combatsword_p1_m2_budget` |

**Remaining external evidence:** Native collision matrices and hit outcomes, timing under live stats/latency, damage/effect and cancellation must be witnessed on exact candidate. Static native Lua proves the contract, not actual hits, native host result, performance or executable compatibility.

### 24. `combatsword_p1_m3`

**Native source:** `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p1_m3.lua`. **Disposition:** `IMPLEMENTED_AWAITING_VALIDATION`.

**Actual native behavior and inheritance.** Mid clone and parser-only parry. Root 87-147 H .65, right 312-373 H .54, left2 536-599 H .56; three L loop returns left .55 from 600-690, right H 461-535 smiter. Parry 740-788 -> attack_special 789-851 at .25 native has_blocked. Unlike M1/M2, riposte start_attack .4 -> action_melee_start_special_combo 852-913; L->right_light_pushfollow 914-978 (smiter_stab), H .4->left_heavy. Push 979-1031 also reaches same pushfollow .25. No cost or persistent state.

**Confirmed production support.** SmartDefense native parry owner and current planner can resume from actual action_attack_special to native special_combo windup; uses actual action graph instead of forcing ordinary left2.

**Remaining production contract.** No isolated production gap. M3 riposte continuation distinct; native block start alone does not establish it.

**Specific implementation units:** `MELEE02-ACCEPTANCE`.

**Future acceptance:** Successful native riposte -> special_combo L/H (including L to pushfollow-named sweep), no phantom guard push required, failed parry no riposte; manual and ordinary return.

**Exact native action and continuation references**

| Action / source lines | Kind; profile / contact window | Relevant legal continuations (native chain key -> destination @ chain_time) |
|---|---|---|
| `action_wield` 67-86 | wield;  | start_attack -> action_melee_start_left @default; block -> action_block @default; special_action -> action_parry_special @default |
| `action_melee_start_left` 87-147 | windup;  | light_attack -> action_left_light @0; heavy_attack -> action_left_heavy @0.65; block -> action_block @default; special_action -> action_parry_special @default |
| `action_left_light` 148-237 | sweep; light_combatsword_linesman; 0.32..0.4 | start_attack -> action_melee_start_right @0.4; block -> action_block @0; special_action -> action_parry_special @0.4 |
| `action_left_heavy` 238-311 | sweep; heavy_combatsword; 0.08..0.26 | start_attack -> action_melee_start_right @0.4; block -> action_block @0.4; special_action -> action_parry_special @0.4 |
| `action_melee_start_right` 312-373 | windup;  | light_attack -> action_right_light @0; heavy_attack -> action_right_heavy @0.54; block -> action_block @default; special_action -> action_parry_special @default |
| `action_right_light` 374-460 | sweep; light_combatsword_linesman; 0.35..0.48 | start_attack -> action_melee_start_left_2 @0.55; block -> action_block @0; special_action -> action_parry_special @0.45 |
| `action_right_heavy` 461-535 | sweep; heavy_combatsword_smiter; 0.2..0.3 | start_attack -> action_melee_start_left_2 @0.3; block -> action_block @0.45; special_action -> action_parry_special @0.5 |
| `action_melee_start_left_2` 536-599 | windup;  | light_attack -> action_left_light_2 @0; heavy_attack -> action_left_heavy @0.56; block -> action_block @default; special_action -> action_parry_special @0.5 |
| `action_left_light_2` 600-690 | sweep; light_combatsword_smiter; 0.3..0.46; power 535 | start_attack -> action_melee_start_left @0.55; block -> action_block @0; special_action -> action_parry_special @0.48 |
| `action_block` 691-739 | block;  | push -> action_push @default; special_action -> action_parry_special @default |
| `action_parry_special` 740-788 | block;  | parry -> action_attack_special @0.25; start_attack -> action_melee_start_left @0.2; block -> action_block @1.25; special_action -> action_parry_special @1.25 |
| `action_attack_special` 789-851 | sweep; combatsword_parry_special; 0.15..0.3 | start_attack -> action_melee_start_special_combo @0.4; block -> action_block @0.45; special_action -> action_parry_special @0.45 |
| `action_melee_start_special_combo` 852-913 | windup;  | light_attack -> action_right_light_pushfollow @0; heavy_attack -> action_left_heavy @0.4; block -> action_block @default; special_action -> action_parry_special @default |
| `action_right_light_pushfollow` 914-978 | sweep; light_combatsword_smiter_stab; 0.26666666666666666..0.36666666666666664; power 525 | start_attack -> action_melee_start_left_2 @0.4; block -> action_block @0.55; special_action -> action_parry_special @0.4 |
| `action_push` 979-1031 | push;  | push_follow_up -> action_right_light_pushfollow @0.25; block -> action_block @0.3; start_attack -> action_melee_start_left @0.35; special_action -> action_parry_special @0.3 |

**Native damage profile definitions/lineage:**
- `combatsword_parry_special`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1123-1243`.
- `heavy_combatsword`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1244-1361`.
- `heavy_combatsword_smiter`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1375-1492`.
- `light_combatsword_linesman`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:97-176`.
- `light_combatsword_smiter`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:999-1093`.
- `light_combatsword_smiter_stab`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1094-1122` parent `light_combatsword_smiter` at 999-1093.

**Relevant production functions:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua:146-234,307-340` - `legal_root_probe_next22 / profile_features`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:254-300,392-516` - `decision_edges / combo_edge_time18`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua:419-556,622-628` - `native_root_windup146 / native_root_edges146 / native_admission146 / native_condition146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua:78-221,279-333,509-756` - `decision_plan / build_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua:187-406,622-670,772-1420` - `measure_target / Engine.project / eligible / root_jobs35 / Engine.choose`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua:6-125,128-180,354-470` - `special_behavior / action_features / estimate_action_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua:30-323` - `update_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua:474-1395` - `_smart_melee_apply_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua:550-608` - `native guard and windup ownership`
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:734-785,1509-1565,1642-1667` - `_parry_chain_plan / _can_parry / _sd_trace_parry23`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua:413-437,745-782` - `existing parry selection and fallback block/dodge`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1270-1301` - `parse_input140, _parry_request branch`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatContextProvider.lua:175-195` - `api:peril`

**Acceptance fields:** 25/26 mapped, 1 native absence, no unmapped. `special_activation` is applicable for all; `powered_lane` absence only for non-Crowbar. Existing mapped cases preserve exact scope.

| Field | Existing suite / case or native absence |
|---|---|
| `neutral_root` | `test143.lua::native_matrix_melee_combatsword_p1_m3_continuous` |
| `native_light` | `test143.lua::native_matrix_melee_combatsword_p1_m3_light` |
| `native_heavy` | `test143.lua::native_matrix_melee_combatsword_p1_m3_heavy` |
| `hold_release` | `test143.lua::native_matrix_melee_combatsword_p1_m3_hold_release` |
| `damage_window` | `test143.lua::native_matrix_melee_combatsword_p1_m3_continuous` |
| `chain` | `test143.lua::native_matrix_melee_combatsword_p1_m3_continuous` |
| `natural_completion` | `test143.lua::native_matrix_melee_combatsword_p1_m3_natural_completion` |
| `guard` | `test143.lua::native_matrix_melee_combatsword_p1_m3_guard` |
| `guard_terminal` | `test143.lua::native_matrix_melee_combatsword_p1_m3_guard` |
| `guard_exit` | `test143.lua::native_matrix_melee_combatsword_p1_m3_guard` |
| `existing_commitment` | `test143.lua::native_matrix_melee_combatsword_p1_m3_existing_commitment` |
| `special_activation` | `test143.lua::native_matrix_melee_combatsword_p1_m3_special_activation` |
| `powered_lane` | Authenticated native absence required (no persistent powered lane) |
| `push` | `test143.lua::native_matrix_melee_combatsword_p1_m3_push` |
| `push_followup` | `test143.lua::native_matrix_melee_combatsword_p1_m3_push_followup` |
| `target_change` | `test_production143.lua::native_matrix_melee_combatsword_p1_m3_target_change` |
| `side_target` | `test_production143.lua::native_matrix_melee_combatsword_p1_m3_side_target` |
| `rear_target` | `test_production143.lua::native_matrix_melee_combatsword_p1_m3_rear_target` |
| `reach_rejection` | `test_production143.lua::native_matrix_melee_combatsword_p1_m3_reach_rejection` |
| `manual_lmb_priority` | `test143.lua::native_matrix_melee_combatsword_p1_m3_manual_lmb_priority` |
| `manual_rmb` | `test143.lua::native_matrix_melee_combatsword_p1_m3_manual_rmb` |
| `manual_takeover` | `test143.lua::native_matrix_melee_combatsword_p1_m3_manual_takeover` |
| `weapon_switch` | `test143.lua::native_matrix_melee_combatsword_p1_m3_equipment` |
| `trigger_disable` | `test143.lua::native_matrix_melee_combatsword_p1_m3_trigger_disable` |
| `cache` | `test143.lua::native_matrix_melee_combatsword_p1_m3_cache` |
| `budget_stop` | `test143.lua::native_matrix_melee_combatsword_p1_m3_budget` |

**Remaining external evidence:** Native collision matrices and hit outcomes, timing under live stats/latency, damage/effect and cancellation must be witnessed on exact candidate. Static native Lua proves the contract, not actual hits, native host result, performance or executable compatibility.

### 25. `combatsword_p2_m1`

**Native source:** `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p2_m1.lua`. **Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

**Actual native behavior and inheritance.** Mid clone plus parry key with nil input_sequence; unlike P1, no parry block or state mapping. Root 144-204 L=left_light H .6 left_heavy. Right 372-433 H .4, left2 600-663 H .56, right2 754-815 H .54; L1/L2 tank profile 205-299/434-524 but distinct action mass factors .25/.1 and .5/.1 (armored/super_armor); L3/L4 linesman. H1 smiter, H2 smiter_up. Push 1248-1300 .25 pushfollow 1177-1247 smiter, .3 -> right2. Direct action_attack_special 952-1015 damage .691667-.766667; single_cleave killshot profile, no special class. .8 -> action_melee_start_special 1016-1079 L at 0 -> attack_special_2 1080-1176 damage .18-.3 medium_cleave; H .4 -> left_heavy. Follow-up super_armor mass .75; can repeat special .65. Profile special and followup are distinct, no power-up or counter; use native action and power rather than profile name.

**Confirmed production support.** Direct special lifecycle, native L/H and exact damage profiles present; no automatic parry route. Legal second hit is represented as ordinary L after special, not synthetic second extra press.

**Remaining production contract.** Direct sweep excluded from exact sequence engine; native mass factor not read by planner despite differing L1/L2 profiles being identical. Both omissions can misrank ordinary and special routes; do not make a per-mark hardcoded combo.

**Specific implementation units:** `MELEE02-DIRECT-COMPARISON`, `MELEE02-HIT-MASS`, `MELEE02-ACCEPTANCE`.

**Future acceptance:** Direct overhead -> exact L followup and H alternate, first hit plus subsequent cleave; armored .25 vs .5, super_armor .1 ordinary/.75 followup; native armor abort remains separate, no collision proof from score.

**Exact native action and continuation references**

| Action / source lines | Kind; profile / contact window | Relevant legal continuations (native chain key -> destination @ chain_time) |
|---|---|---|
| `action_wield` 124-143 | wield;  | start_attack -> action_melee_start_left @default; block -> action_block @default; special_action -> action_attack_special @default |
| `action_melee_start_left` 144-204 | windup;  | light_attack -> action_left_light @0; heavy_attack -> action_left_heavy @0.6; block -> action_block @default; special_action -> action_attack_special @default |
| `action_left_light` 205-299 | sweep; light_combatsword_linesman_tank_p2; 0.3333333333333333..0.43333333333333335 | start_attack -> action_melee_start_right @0.42; block -> action_block @0; special_action -> action_attack_special @0.48 |
| `action_left_heavy` 300-371 | sweep; heavy_combatsword_p2_smiter; 0.18333333333333332..0.30833333333333335 | start_attack -> action_melee_start_right @0.44; block -> action_block @0.4; special_action -> action_attack_special @0.4 |
| `action_melee_start_right` 372-433 | windup;  | light_attack -> action_right_light @0; heavy_attack -> action_right_heavy @0.4; block -> action_block @default; special_action -> action_attack_special @default |
| `action_right_light` 434-524 | sweep; light_combatsword_linesman_tank_p2; 0.3333333333333333..0.43333333333333335 | start_attack -> action_melee_start_left_2 @0.67; block -> action_block @0; special_action -> action_attack_special @0.5 |
| `action_right_heavy` 525-599 | sweep; heavy_combatsword_p2_smiter_up; 0.275..0.3333333333333333 | start_attack -> action_melee_start_left_2 @0.6; block -> action_block @0.45; special_action -> action_attack_special @0.7 |
| `action_melee_start_left_2` 600-663 | windup;  | light_attack -> action_left_light_2 @0; heavy_attack -> action_left_heavy @0.56; block -> action_block @default; special_action -> action_attack_special @0.5 |
| `action_left_light_2` 664-753 | sweep; light_combatsword_linesman_p2; 0.3..0.4 | start_attack -> action_melee_start_right_2 @0.37; block -> action_block @0; special_action -> action_attack_special @default |
| `action_melee_start_right_2` 754-815 | windup;  | light_attack -> action_right_light_2 @0; heavy_attack -> action_right_heavy @0.54; block -> action_block @default; special_action -> action_attack_special @default |
| `action_right_light_2` 816-902 | sweep; light_combatsword_linesman_p2; 0.3..0.5 | start_attack -> action_melee_start_left @0.63; block -> action_block @0; special_action -> action_attack_special @0.45 |
| `action_block` 903-951 | block;  | push -> action_push @default; special_action -> action_attack_special @default |
| `action_attack_special` 952-1015 | sweep; light_combatsword_p2_special; 0.6916666666666667..0.7666666666666667; power 500 | start_attack -> action_melee_start_special @0.8; special_action -> action_attack_special @1; block -> action_block @0.3 |
| `action_melee_start_special` 1016-1079 | windup;  | light_attack -> action_attack_special_2 @0; heavy_attack -> action_left_heavy @0.4; block -> action_block @default; special_action -> action_attack_special @0.5 |
| `action_attack_special_2` 1080-1176 | sweep; light_combatsword_p2_special_followup; 0.18..0.3; power 500 | start_attack -> action_melee_start_right @0.4; block -> action_block @0.4; special_action -> action_attack_special @0.65 |
| `action_right_light_pushfollow` 1177-1247 | sweep; light_combatsword_smiter; 0.3..0.42 | start_attack -> action_melee_start_right @0.4; block -> action_block @0.5; special_action -> action_attack_special @0.5 |
| `action_push` 1248-1300 | push;  | push_follow_up -> action_right_light_pushfollow @0.25; block -> action_block @0.3; start_attack -> action_melee_start_right_2 @0.3; special_action -> action_attack_special @0.3 |

**Native damage profile definitions/lineage:**
- `heavy_combatsword_p2_smiter`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:460-544`.
- `heavy_combatsword_p2_smiter_up`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:545-629`.
- `light_combatsword_linesman_p2`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:177-275`.
- `light_combatsword_linesman_tank_p2`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:276-378`.
- `light_combatsword_p2_special`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:906-998`.
- `light_combatsword_p2_special_followup`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:379-459`.
- `light_combatsword_smiter`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:999-1093`.

**Relevant production functions:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua:146-234,307-340` - `legal_root_probe_next22 / profile_features`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:254-300,392-516` - `decision_edges / combo_edge_time18`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua:419-556,622-628` - `native_root_windup146 / native_root_edges146 / native_admission146 / native_condition146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua:78-221,279-333,509-756` - `decision_plan / build_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua:187-406,622-670,772-1420` - `measure_target / Engine.project / eligible / root_jobs35 / Engine.choose`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua:6-125,128-180,354-470` - `special_behavior / action_features / estimate_action_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua:30-323` - `update_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua:474-1395` - `_smart_melee_apply_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua:550-608` - `native guard and windup ownership`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponExceptions.lua:46-74` - `native_special_class146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua:6-125,158-360` - `preferred_special_edge / search`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeChainRouting.lua:343-419,1192-1290` - `native_route_search146 / chain_tactical_candidate146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua:274-515` - `special_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua:71-119,182-276,360-374` - `note_special_injected / direct_post146 / special_post_policy`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:6-35` - `direct_special_penalty`

**Acceptance fields:** 25/26 mapped, 1 native absence, no unmapped. `special_activation` is applicable for all; `powered_lane` absence only for non-Crowbar. Existing mapped cases preserve exact scope.

| Field | Existing suite / case or native absence |
|---|---|
| `neutral_root` | `test143.lua::native_matrix_melee_combatsword_p2_m1_continuous` |
| `native_light` | `test143.lua::native_matrix_melee_combatsword_p2_m1_light` |
| `native_heavy` | `test143.lua::native_matrix_melee_combatsword_p2_m1_heavy` |
| `hold_release` | `test143.lua::native_matrix_melee_combatsword_p2_m1_hold_release` |
| `damage_window` | `test143.lua::native_matrix_melee_combatsword_p2_m1_continuous` |
| `chain` | `test143.lua::native_matrix_melee_combatsword_p2_m1_continuous` |
| `natural_completion` | `test143.lua::native_matrix_melee_combatsword_p2_m1_natural_completion` |
| `guard` | `test143.lua::native_matrix_melee_combatsword_p2_m1_guard` |
| `guard_terminal` | `test143.lua::native_matrix_melee_combatsword_p2_m1_guard` |
| `guard_exit` | `test143.lua::native_matrix_melee_combatsword_p2_m1_guard` |
| `existing_commitment` | `test143.lua::native_matrix_melee_combatsword_p2_m1_existing_commitment` |
| `special_activation` | `test143.lua::native_matrix_melee_combatsword_p2_m1_special_activation` |
| `powered_lane` | Authenticated native absence required (no persistent powered lane) |
| `push` | `test143.lua::native_matrix_melee_combatsword_p2_m1_push` |
| `push_followup` | `test143.lua::native_matrix_melee_combatsword_p2_m1_push_followup` |
| `target_change` | `test_production143.lua::native_matrix_melee_combatsword_p2_m1_target_change` |
| `side_target` | `test_production143.lua::native_matrix_melee_combatsword_p2_m1_side_target` |
| `rear_target` | `test_production143.lua::native_matrix_melee_combatsword_p2_m1_rear_target` |
| `reach_rejection` | `test_production143.lua::native_matrix_melee_combatsword_p2_m1_reach_rejection` |
| `manual_lmb_priority` | `test143.lua::native_matrix_melee_combatsword_p2_m1_manual_lmb_priority` |
| `manual_rmb` | `test143.lua::native_matrix_melee_combatsword_p2_m1_manual_rmb` |
| `manual_takeover` | `test143.lua::native_matrix_melee_combatsword_p2_m1_manual_takeover` |
| `weapon_switch` | `test143.lua::native_matrix_melee_combatsword_p2_m1_equipment` |
| `trigger_disable` | `test143.lua::native_matrix_melee_combatsword_p2_m1_trigger_disable` |
| `cache` | `test143.lua::native_matrix_melee_combatsword_p2_m1_cache` |
| `budget_stop` | `test143.lua::native_matrix_melee_combatsword_p2_m1_budget` |

**Remaining external evidence:** Native collision matrices and hit outcomes, timing under live stats/latency, damage/effect and cancellation must be witnessed on exact candidate. Static native Lua proves the contract, not actual hits, native host result, performance or executable compatibility.

### 26. `combatsword_p2_m2`

**Native source:** `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p2_m2.lua`. **Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

**Actual native behavior and inheritance.** Mid clone plus unconsumed native-only parry key. Root 144-204 H .6 left_heavy smiter_up; right 369-430 H .54 smiter; left2 596-659 H .56, right2 750-811 H .54. L1/L4 linesman; L2 431-521 tank mass armored .5/super .1, L3 660-749 tank .25/.1. Push 1232-1284 L pushfollow 1173-1231 smiter_stab and start left, both .25. Special 948-1011 -> windup 1012-1075 -> L attack_special_2 1076-1172 or H left_heavy .4; special timing same .691667-.766667 and .8 before windup; follow-up .18-.3, .75 super armor. Shared profile source; not same ordinary tank ordering as M1.

**Confirmed production support.** Native route and direct receipt existing; ordinary strong H/L alternatives preserved through template-specific graph.

**Remaining production contract.** Same exact direct comparison and mass omission. L2/L3 mass difference must remain per action rather than family-wide multiplier.

**Specific implementation units:** `MELEE02-DIRECT-COMPARISON`, `MELEE02-HIT-MASS`, `MELEE02-ACCEPTANCE`.

**Future acceptance:** M2 L2 vs L3 same-profile different mass, stab pushfollow; exact special first/second and H alternative, native terminal and separate armor abort.

**Exact native action and continuation references**

| Action / source lines | Kind; profile / contact window | Relevant legal continuations (native chain key -> destination @ chain_time) |
|---|---|---|
| `action_wield` 124-143 | wield;  | start_attack -> action_melee_start_left @default; block -> action_block @default; special_action -> action_attack_special @default |
| `action_melee_start_left` 144-204 | windup;  | light_attack -> action_left_light @0; heavy_attack -> action_left_heavy @0.6; block -> action_block @default; special_action -> action_attack_special @default |
| `action_left_light` 205-295 | sweep; light_combatsword_linesman_p2; 0.3..0.4 | start_attack -> action_melee_start_right @0.52; block -> action_block @0; special_action -> action_attack_special @0.48 |
| `action_left_heavy` 296-368 | sweep; heavy_combatsword_p2_smiter_up; 0.14166666666666666..0.23333333333333334 | start_attack -> action_melee_start_right @0.54; block -> action_block @0.5; special_action -> action_attack_special @0.5 |
| `action_melee_start_right` 369-430 | windup;  | light_attack -> action_right_light @0; heavy_attack -> action_right_heavy @0.54; block -> action_block @default; special_action -> action_attack_special @default |
| `action_right_light` 431-521 | sweep; light_combatsword_linesman_tank_p2; 0.3333333333333333..0.43333333333333335 | start_attack -> action_melee_start_left_2 @0.42; block -> action_block @0; special_action -> action_attack_special @0.5 |
| `action_right_heavy` 522-595 | sweep; heavy_combatsword_p2_smiter; 0.20833333333333334..0.3 | start_attack -> action_melee_start_left_2 @0.5; block -> action_block @0.45; special_action -> action_attack_special @0.55 |
| `action_melee_start_left_2` 596-659 | windup;  | light_attack -> action_left_light_2 @0; heavy_attack -> action_left_heavy @0.56; block -> action_block @default; special_action -> action_attack_special @0.5 |
| `action_left_light_2` 660-749 | sweep; light_combatsword_linesman_tank_p2; 0.3333333333333333..0.43333333333333335 | start_attack -> action_melee_start_right_2 @0.52; block -> action_block @0; special_action -> action_attack_special @default |
| `action_melee_start_right_2` 750-811 | windup;  | light_attack -> action_right_light_2 @0; heavy_attack -> action_right_heavy @0.54; block -> action_block @default; special_action -> action_attack_special @default |
| `action_right_light_2` 812-898 | sweep; light_combatsword_linesman_p2; 0.35..0.48 | start_attack -> action_melee_start_left @0.73; block -> action_block @0; special_action -> action_attack_special @0.45 |
| `action_block` 899-947 | block;  | push -> action_push @default; special_action -> action_attack_special @default |
| `action_attack_special` 948-1011 | sweep; light_combatsword_p2_special; 0.6916666666666667..0.7666666666666667; power 500 | start_attack -> action_melee_start_special @0.8; special_action -> action_attack_special @1; block -> action_block @0.3 |
| `action_melee_start_special` 1012-1075 | windup;  | light_attack -> action_attack_special_2 @0; heavy_attack -> action_left_heavy @0.4; block -> action_block @default; special_action -> action_attack_special @0.5 |
| `action_attack_special_2` 1076-1172 | sweep; light_combatsword_p2_special_followup; 0.18..0.3; power 500 | start_attack -> action_melee_start_right @0.4; block -> action_block @0.4; special_action -> action_attack_special @0.65 |
| `action_right_light_pushfollow` 1173-1231 | sweep; light_combatsword_smiter_stab; 0.3..0.35 | start_attack -> action_melee_start_right @0.4; block -> action_block @0.5; special_action -> action_attack_special @0.5 |
| `action_push` 1232-1284 | push;  | push_follow_up -> action_right_light_pushfollow @0.25; block -> action_block @0.3; start_attack -> action_melee_start_left @0.25; special_action -> action_attack_special @0.25 |

**Native damage profile definitions/lineage:**
- `heavy_combatsword_p2_smiter`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:460-544`.
- `heavy_combatsword_p2_smiter_up`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:545-629`.
- `light_combatsword_linesman_p2`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:177-275`.
- `light_combatsword_linesman_tank_p2`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:276-378`.
- `light_combatsword_p2_special`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:906-998`.
- `light_combatsword_p2_special_followup`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:379-459`.
- `light_combatsword_smiter_stab`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1094-1122` parent `light_combatsword_smiter` at 999-1093.

**Relevant production functions:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua:146-234,307-340` - `legal_root_probe_next22 / profile_features`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:254-300,392-516` - `decision_edges / combo_edge_time18`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua:419-556,622-628` - `native_root_windup146 / native_root_edges146 / native_admission146 / native_condition146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua:78-221,279-333,509-756` - `decision_plan / build_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua:187-406,622-670,772-1420` - `measure_target / Engine.project / eligible / root_jobs35 / Engine.choose`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua:6-125,128-180,354-470` - `special_behavior / action_features / estimate_action_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua:30-323` - `update_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua:474-1395` - `_smart_melee_apply_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua:550-608` - `native guard and windup ownership`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponExceptions.lua:46-74` - `native_special_class146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua:6-125,158-360` - `preferred_special_edge / search`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeChainRouting.lua:343-419,1192-1290` - `native_route_search146 / chain_tactical_candidate146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua:274-515` - `special_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua:71-119,182-276,360-374` - `note_special_injected / direct_post146 / special_post_policy`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:6-35` - `direct_special_penalty`

**Acceptance fields:** 25/26 mapped, 1 native absence, no unmapped. `special_activation` is applicable for all; `powered_lane` absence only for non-Crowbar. Existing mapped cases preserve exact scope.

| Field | Existing suite / case or native absence |
|---|---|
| `neutral_root` | `test143.lua::native_matrix_melee_combatsword_p2_m2_continuous` |
| `native_light` | `test143.lua::native_matrix_melee_combatsword_p2_m2_light` |
| `native_heavy` | `test143.lua::native_matrix_melee_combatsword_p2_m2_heavy` |
| `hold_release` | `test143.lua::native_matrix_melee_combatsword_p2_m2_hold_release` |
| `damage_window` | `test143.lua::native_matrix_melee_combatsword_p2_m2_continuous` |
| `chain` | `test143.lua::native_matrix_melee_combatsword_p2_m2_continuous` |
| `natural_completion` | `test143.lua::native_matrix_melee_combatsword_p2_m2_natural_completion` |
| `guard` | `test143.lua::native_matrix_melee_combatsword_p2_m2_guard` |
| `guard_terminal` | `test143.lua::native_matrix_melee_combatsword_p2_m2_guard` |
| `guard_exit` | `test143.lua::native_matrix_melee_combatsword_p2_m2_guard` |
| `existing_commitment` | `test143.lua::native_matrix_melee_combatsword_p2_m2_existing_commitment` |
| `special_activation` | `test143.lua::native_matrix_melee_combatsword_p2_m2_special_activation` |
| `powered_lane` | Authenticated native absence required (no persistent powered lane) |
| `push` | `test143.lua::native_matrix_melee_combatsword_p2_m2_push` |
| `push_followup` | `test143.lua::native_matrix_melee_combatsword_p2_m2_push_followup` |
| `target_change` | `test_production143.lua::native_matrix_melee_combatsword_p2_m2_target_change` |
| `side_target` | `test_production143.lua::native_matrix_melee_combatsword_p2_m2_side_target` |
| `rear_target` | `test_production143.lua::native_matrix_melee_combatsword_p2_m2_rear_target` |
| `reach_rejection` | `test_production143.lua::native_matrix_melee_combatsword_p2_m2_reach_rejection` |
| `manual_lmb_priority` | `test143.lua::native_matrix_melee_combatsword_p2_m2_manual_lmb_priority` |
| `manual_rmb` | `test143.lua::native_matrix_melee_combatsword_p2_m2_manual_rmb` |
| `manual_takeover` | `test143.lua::native_matrix_melee_combatsword_p2_m2_manual_takeover` |
| `weapon_switch` | `test143.lua::native_matrix_melee_combatsword_p2_m2_equipment` |
| `trigger_disable` | `test143.lua::native_matrix_melee_combatsword_p2_m2_trigger_disable` |
| `cache` | `test143.lua::native_matrix_melee_combatsword_p2_m2_cache` |
| `budget_stop` | `test143.lua::native_matrix_melee_combatsword_p2_m2_budget` |

**Remaining external evidence:** Native collision matrices and hit outcomes, timing under live stats/latency, damage/effect and cancellation must be witnessed on exact candidate. Static native Lua proves the contract, not actual hits, native host result, performance or executable compatibility.

### 27. `combatsword_p2_m3`

**Native source:** `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p2_m3.lua`. **Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

**Actual native behavior and inheritance.** Mid clone plus inert parry key. Root 144-204 H .55 left_heavy; right 440-501 H .54; unique left2 windup 667-732 H .56 -> left_heavy_2 368-439 heavy_combatsword, not left_heavy 296-367. L1/L2/L3 linesman; L4 882-973 tank .25 armored/.1 super_armor, then left .73. Push 1308-1360 same .25 left or smiter_stab pushfollow 1249-1307. Direct special 1023-1087 -> windup 1088-1151 .8 -> L attack_special_2 1152-1248 or H left_heavy .4. Followup .75 super armor. Neither special nor follow-up uses persistent charges; actual armors/collision remain conditional.

**Confirmed production support.** Distinct H left2 and L4 routes already selected from native source; existing special input/terminal ownership can be reused.

**Remaining production contract.** Same exact direct comparison and hit-mass gap; one tank L4 differs from two tank lights in M1/M2. H2 variant must not be silently collapsed.

**Specific implementation units:** `MELEE02-DIRECT-COMPARISON`, `MELEE02-HIT-MASS`, `MELEE02-ACCEPTANCE`.

**Future acceptance:** Unique left_heavy_2 route; L4 mass, .75 follow-up, first-hit and second-hit value and manual/defense cancellation; no generic power state proof.

**Exact native action and continuation references**

| Action / source lines | Kind; profile / contact window | Relevant legal continuations (native chain key -> destination @ chain_time) |
|---|---|---|
| `action_wield` 124-143 | wield;  | start_attack -> action_melee_start_left @default; block -> action_block @default; special_action -> action_attack_special @default |
| `action_melee_start_left` 144-204 | windup;  | light_attack -> action_left_light @0; heavy_attack -> action_left_heavy @0.55; block -> action_block @default; special_action -> action_attack_special @default |
| `action_left_light` 205-295 | sweep; light_combatsword_linesman_p2; 0.3..0.4 | start_attack -> action_melee_start_right @0.52; block -> action_block @0; special_action -> action_attack_special @0.48 |
| `action_left_heavy` 296-367 | sweep; heavy_combatsword_p2_smiter; 0.13333333333333333..0.23333333333333334 | start_attack -> action_melee_start_right @0.54; block -> action_block @0.35; special_action -> action_attack_special @0.5 |
| `action_left_heavy_2` 368-439 | sweep; heavy_combatsword; 0.13333333333333333..0.26666666666666666 | start_attack -> action_melee_start_right @0.54; block -> action_block @0.5; special_action -> action_attack_special @0.5 |
| `action_melee_start_right` 440-501 | windup;  | light_attack -> action_right_light @0; heavy_attack -> action_right_heavy @0.54; block -> action_block @default; special_action -> action_attack_special @default |
| `action_right_light` 502-592 | sweep; light_combatsword_linesman_p2; 0.3333333333333333..0.43333333333333335 | start_attack -> action_melee_start_left_2 @0.45; block -> action_block @0; special_action -> action_attack_special @0.5 |
| `action_right_heavy` 593-666 | sweep; heavy_combatsword; 0.13333333333333333..0.2 | start_attack -> action_melee_start_left_2 @0.3; block -> action_block @0.3; special_action -> action_attack_special @0.4 |
| `action_melee_start_left_2` 667-732 | windup;  | light_attack -> action_left_light_2 @0; heavy_attack -> action_left_heavy_2 @0.56; block -> action_block @default; special_action -> action_attack_special @0.5 |
| `action_left_light_2` 733-819 | sweep; light_combatsword_linesman_p2; 0.25833333333333336..0.35 | start_attack -> action_melee_start_right_2 @0.52; block -> action_block @0; special_action -> action_attack_special @0.5 |
| `action_melee_start_right_2` 820-881 | windup;  | light_attack -> action_right_light_2 @0; heavy_attack -> action_right_heavy @0.54; block -> action_block @default; special_action -> action_attack_special @default |
| `action_right_light_2` 882-973 | sweep; light_combatsword_linesman_tank_p2; 0.3333333333333333..0.43333333333333335; power 550 | start_attack -> action_melee_start_left @0.73; block -> action_block @0; special_action -> action_attack_special @0.45 |
| `action_block` 974-1022 | block;  | push -> action_push @default; special_action -> action_attack_special @default |
| `action_attack_special` 1023-1087 | sweep; light_combatsword_p2_special; 0.6916666666666667..0.7666666666666667; power 500 | start_attack -> action_melee_start_special @0.8; special_action -> action_attack_special @1; block -> action_block @0.3 |
| `action_melee_start_special` 1088-1151 | windup;  | light_attack -> action_attack_special_2 @0; heavy_attack -> action_left_heavy @0.4; block -> action_block @default; special_action -> action_attack_special @0.5 |
| `action_attack_special_2` 1152-1248 | sweep; light_combatsword_p2_special_followup; 0.18..0.3; power 500 | start_attack -> action_melee_start_right @0.4; block -> action_block @0.4; special_action -> action_attack_special @0.65 |
| `action_right_light_pushfollow` 1249-1307 | sweep; light_combatsword_smiter_stab; 0.3..0.35 | start_attack -> action_melee_start_right @0.4; block -> action_block @0.5; special_action -> action_attack_special @0.5 |
| `action_push` 1308-1360 | push;  | push_follow_up -> action_right_light_pushfollow @0.25; block -> action_block @0.3; start_attack -> action_melee_start_left @0.25; special_action -> action_attack_special @0.25 |

**Native damage profile definitions/lineage:**
- `heavy_combatsword`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1244-1361`.
- `heavy_combatsword_p2_smiter`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:460-544`.
- `light_combatsword_linesman_p2`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:177-275`.
- `light_combatsword_linesman_tank_p2`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:276-378`.
- `light_combatsword_p2_special`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:906-998`.
- `light_combatsword_p2_special_followup`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:379-459`.
- `light_combatsword_smiter_stab`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1094-1122` parent `light_combatsword_smiter` at 999-1093.

**Relevant production functions:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua:146-234,307-340` - `legal_root_probe_next22 / profile_features`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:254-300,392-516` - `decision_edges / combo_edge_time18`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua:419-556,622-628` - `native_root_windup146 / native_root_edges146 / native_admission146 / native_condition146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua:78-221,279-333,509-756` - `decision_plan / build_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua:187-406,622-670,772-1420` - `measure_target / Engine.project / eligible / root_jobs35 / Engine.choose`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua:6-125,128-180,354-470` - `special_behavior / action_features / estimate_action_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua:30-323` - `update_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua:474-1395` - `_smart_melee_apply_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua:550-608` - `native guard and windup ownership`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponExceptions.lua:46-74` - `native_special_class146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua:6-125,158-360` - `preferred_special_edge / search`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeChainRouting.lua:343-419,1192-1290` - `native_route_search146 / chain_tactical_candidate146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua:274-515` - `special_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua:71-119,182-276,360-374` - `note_special_injected / direct_post146 / special_post_policy`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:6-35` - `direct_special_penalty`

**Acceptance fields:** 25/26 mapped, 1 native absence, no unmapped. `special_activation` is applicable for all; `powered_lane` absence only for non-Crowbar. Existing mapped cases preserve exact scope.

| Field | Existing suite / case or native absence |
|---|---|
| `neutral_root` | `test143.lua::native_matrix_melee_combatsword_p2_m3_continuous` |
| `native_light` | `test143.lua::native_matrix_melee_combatsword_p2_m3_light` |
| `native_heavy` | `test143.lua::native_matrix_melee_combatsword_p2_m3_heavy` |
| `hold_release` | `test143.lua::native_matrix_melee_combatsword_p2_m3_hold_release` |
| `damage_window` | `test143.lua::native_matrix_melee_combatsword_p2_m3_continuous` |
| `chain` | `test143.lua::native_matrix_melee_combatsword_p2_m3_continuous` |
| `natural_completion` | `test143.lua::native_matrix_melee_combatsword_p2_m3_natural_completion` |
| `guard` | `test143.lua::native_matrix_melee_combatsword_p2_m3_guard` |
| `guard_terminal` | `test143.lua::native_matrix_melee_combatsword_p2_m3_guard` |
| `guard_exit` | `test143.lua::native_matrix_melee_combatsword_p2_m3_guard` |
| `existing_commitment` | `test143.lua::native_matrix_melee_combatsword_p2_m3_existing_commitment` |
| `special_activation` | `test143.lua::native_matrix_melee_combatsword_p2_m3_special_activation` |
| `powered_lane` | Authenticated native absence required (no persistent powered lane) |
| `push` | `test143.lua::native_matrix_melee_combatsword_p2_m3_push` |
| `push_followup` | `test143.lua::native_matrix_melee_combatsword_p2_m3_push_followup` |
| `target_change` | `test_production143.lua::native_matrix_melee_combatsword_p2_m3_target_change` |
| `side_target` | `test_production143.lua::native_matrix_melee_combatsword_p2_m3_side_target` |
| `rear_target` | `test_production143.lua::native_matrix_melee_combatsword_p2_m3_rear_target` |
| `reach_rejection` | `test_production143.lua::native_matrix_melee_combatsword_p2_m3_reach_rejection` |
| `manual_lmb_priority` | `test143.lua::native_matrix_melee_combatsword_p2_m3_manual_lmb_priority` |
| `manual_rmb` | `test143.lua::native_matrix_melee_combatsword_p2_m3_manual_rmb` |
| `manual_takeover` | `test143.lua::native_matrix_melee_combatsword_p2_m3_manual_takeover` |
| `weapon_switch` | `test143.lua::native_matrix_melee_combatsword_p2_m3_equipment` |
| `trigger_disable` | `test143.lua::native_matrix_melee_combatsword_p2_m3_trigger_disable` |
| `cache` | `test143.lua::native_matrix_melee_combatsword_p2_m3_cache` |
| `budget_stop` | `test143.lua::native_matrix_melee_combatsword_p2_m3_budget` |

**Remaining external evidence:** Native collision matrices and hit outcomes, timing under live stats/latency, damage/effect and cancellation must be witnessed on exact candidate. Static native Lua proves the contract, not actual hits, native host result, performance or executable compatibility.

### 28. `combatsword_p3_m1`

**Native source:** `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p3_m1.lua`. **Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

**Actual native behavior and inheritance.** Fast clone 33-46; idle left condition at 155-169 reads weapon_extension.last_sweep_action_t+.5; 170-180/280-290 finish callbacks set prior start_t on left windup and first light. L1 182-291 -> right .4, L2 438-535 -> left2 .3, L3 682-779 -> right2 .4, L4 846-943 -> left .5; H1 .5 windup -> smiter_stab, H2 .375 -> linesman. Push 1299-1357 -> left .5 or .25 pushfollow 1236-1298. Normal parry 998-1060 condition not psyker (priority 1); Psyker 1061-1124 (priority2, explicit charge template); chain order Psyker first, predicate gates. Native has_blocked .3 -> riposte 1125-1179/1180-1235, block_duration .2, damage .18333-.291667, Psyker power650 versus no explicit ordinary override. Both parries can exit to right2 .4, block/repeat .9. Shared profile combatsword_p3_parry_special, native-only parry key. No flag-based persistent lane. Cost on successful block finish only, native class distinction retained.

**Confirmed production support.** Existing SmartDefense actual native branch selection and Core writer, no fake parry input. Existing live root validator checks the half-second condition; actual native callback is authoritative. Four-L chain and distinct ordinary/Psyker riposte available.

**Remaining production contract.** Psyker branch can be selected automatically at full Peril with positive native charge cost and without psychic_fortress; no resource test in _can_parry or final parser check. This can cause native exploding at successful block finish. Conditional root projection is not a new unconditional runtime defect: projected branch must respect timestamp when explored, actual legal root already rechecked.

**Specific implementation units:** `MELEE02-PARRY-PERIL`, `MELEE01-ORDERED-BRANCH`, `MELEE02-ACCEPTANCE`.

**Future acceptance:** Class-specific action and power, no cast on failed block, host-only exact cost/readback and full Peril safe alternative; .5 callback timing including early finish and input order; 4-L loop, right2 parry exit.

**Exact native action and continuation references**

| Action / source lines | Kind; profile / contact window | Relevant legal continuations (native chain key -> destination @ chain_time) |
|---|---|---|
| `action_wield` 65-89 | wield;  | start_attack -> action_melee_start_left @default; block -> action_block @default; special_action -> action_parry_special_psyker @default / action_parry_special @default |
| `action_melee_start_left` 90-181 | windup;  | light_attack -> action_left_light @0; heavy_attack -> action_left_heavy @0.5; block -> action_block @default; special_action -> action_parry_special_psyker @default / action_parry_special @default |
| `action_left_light` 182-291 | sweep; light_combatsword_linesman_p3; 0.24166666666666667..0.31666666666666665 | start_attack -> action_melee_start_right @0.4; block -> action_block @0; special_action -> action_parry_special_psyker @0.4 / action_parry_special @0.4 |
| `action_left_heavy` 292-371 | sweep; heavy_combatsword_p3_smiter_stab; 0.1..0.15; power 500 | start_attack -> action_melee_start_right @0.24; block -> action_block @0.3; special_action -> action_parry_special_psyker @0.24 / action_parry_special @0.24 |
| `action_melee_start_right` 372-437 | windup;  | light_attack -> action_right_light @0; heavy_attack -> action_right_heavy @0.375; block -> action_block @default; special_action -> action_parry_special_psyker @default / action_parry_special @default |
| `action_right_light` 438-535 | sweep; light_combatsword_linesman_p3; 0.19..0.29 | start_attack -> action_melee_start_left_2 @0.3; block -> action_block @0; special_action -> action_parry_special_psyker @0.3 / action_parry_special @0.3 |
| `action_right_heavy` 536-615 | sweep; heavy_combatsword_linesman_p3; 0.19..0.24; power 500 | start_attack -> action_melee_start_left_2 @0.4; block -> action_block @0.3; special_action -> action_parry_special_psyker @0.4 / action_parry_special @0.4 |
| `action_melee_start_left_2` 616-681 | windup;  | light_attack -> action_left_light_2 @0; heavy_attack -> action_left_heavy @0.5; block -> action_block @default; special_action -> action_parry_special_psyker @default / action_parry_special @default |
| `action_left_light_2` 682-779 | sweep; light_combatsword_linesman_p3; 0.16666666666666666..0.23333333333333334 | start_attack -> action_melee_start_right_2 @0.4; block -> action_block @0; special_action -> action_parry_special_psyker @0.4 / action_parry_special @0.4 |
| `action_melee_start_right_2` 780-845 | windup;  | light_attack -> action_right_light_2 @0; heavy_attack -> action_right_heavy @0.375; block -> action_block @default; special_action -> action_parry_special_psyker @default / action_parry_special @default |
| `action_right_light_2` 846-943 | sweep; light_combatsword_linesman_p3; 0.23..0.3 | start_attack -> action_melee_start_left @0.5; block -> action_block @0; special_action -> action_parry_special_psyker @0.5 / action_parry_special @0.5 |
| `action_block` 944-997 | block;  | push -> action_push @default; special_action -> action_parry_special_psyker @default / action_parry_special @default |
| `action_parry_special` 998-1060 | block;  | parry -> action_attack_special_riposte @0.3; start_attack -> action_melee_start_right_2 @0.4; block -> action_block @0.9; special_action -> action_parry_special_psyker @0.9 / action_parry_special @0.9 |
| `action_parry_special_psyker` 1061-1124 | block;  | parry -> action_attack_special_riposte_psyker @0.3; start_attack -> action_melee_start_right_2 @0.4; block -> action_block @0.9; special_action -> action_parry_special_psyker @0.9 / action_parry_special @0.9 |
| `action_attack_special_riposte` 1125-1179 | sweep; combatsword_p3_parry_special; 0.18333333333333332..0.2916666666666667 | start_attack -> action_melee_start_left_2 @0.4; block -> action_block @0.45 |
| `action_attack_special_riposte_psyker` 1180-1235 | sweep; combatsword_p3_parry_special; 0.18333333333333332..0.2916666666666667; power 650 | start_attack -> action_melee_start_left_2 @0.4; block -> action_block @0.45 |
| `action_right_light_pushfollow` 1236-1298 | sweep; light_combatsword_pushfollowup_linesman_p3; 0.20833333333333334..0.2833333333333333 | start_attack -> action_melee_start_left_2 @0.4; block -> action_block @0.55; special_action -> action_parry_special_psyker @0.4 / action_parry_special @0.4 |
| `action_push` 1299-1357 | push;  | push_follow_up -> action_right_light_pushfollow @0.25; start_attack -> action_melee_start_left @0.5; block -> action_block @0.3; special_action -> action_parry_special_psyker @0.45 / action_parry_special @0.45 |

**Native damage profile definitions/lineage:**
- `combatsword_p3_parry_special`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1756-1875`.
- `heavy_combatsword_linesman_p3`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1362-1374` parent `heavy_combatsword` at 1244-1361.
- `heavy_combatsword_p3_smiter_stab`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1633-1755`.
- `light_combatsword_linesman_p3`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:654-731`.
- `light_combatsword_pushfollowup_linesman_p3`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:732-790` parent `light_combatsword_linesman_p3` at 654-731.

**Relevant production functions:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua:146-234,307-340` - `legal_root_probe_next22 / profile_features`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:254-300,392-516` - `decision_edges / combo_edge_time18`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua:419-556,622-628` - `native_root_windup146 / native_root_edges146 / native_admission146 / native_condition146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua:78-221,279-333,509-756` - `decision_plan / build_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua:187-406,622-670,772-1420` - `measure_target / Engine.project / eligible / root_jobs35 / Engine.choose`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua:6-125,128-180,354-470` - `special_behavior / action_features / estimate_action_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua:30-323` - `update_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua:474-1395` - `_smart_melee_apply_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua:550-608` - `native guard and windup ownership`
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:734-785,1509-1565,1642-1667` - `_parry_chain_plan / _can_parry / _sd_trace_parry23`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua:413-437,745-782` - `existing parry selection and fallback block/dodge`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1270-1301` - `parse_input140, _parry_request branch`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatContextProvider.lua:175-195` - `api:peril`

**Acceptance fields:** 25/26 mapped, 1 native absence, no unmapped. `special_activation` is applicable for all; `powered_lane` absence only for non-Crowbar. Existing mapped cases preserve exact scope.

| Field | Existing suite / case or native absence |
|---|---|
| `neutral_root` | `test143.lua::native_matrix_melee_combatsword_p3_m1_continuous` |
| `native_light` | `test143.lua::native_matrix_melee_combatsword_p3_m1_light` |
| `native_heavy` | `test143.lua::native_matrix_melee_combatsword_p3_m1_heavy` |
| `hold_release` | `test143.lua::native_matrix_melee_combatsword_p3_m1_hold_release` |
| `damage_window` | `test143.lua::native_matrix_melee_combatsword_p3_m1_continuous` |
| `chain` | `test143.lua::native_matrix_melee_combatsword_p3_m1_continuous` |
| `natural_completion` | `test143.lua::native_matrix_melee_combatsword_p3_m1_natural_completion` |
| `guard` | `test143.lua::native_matrix_melee_combatsword_p3_m1_guard` |
| `guard_terminal` | `test143.lua::native_matrix_melee_combatsword_p3_m1_guard` |
| `guard_exit` | `test143.lua::native_matrix_melee_combatsword_p3_m1_guard` |
| `existing_commitment` | `test143.lua::native_matrix_melee_combatsword_p3_m1_existing_commitment` |
| `special_activation` | `test143.lua::native_matrix_melee_combatsword_p3_m1_special_activation` |
| `powered_lane` | Authenticated native absence required (no persistent powered lane) |
| `push` | `test143.lua::native_matrix_melee_combatsword_p3_m1_push` |
| `push_followup` | `test143.lua::native_matrix_melee_combatsword_p3_m1_push_followup` |
| `target_change` | `test_production143.lua::native_matrix_melee_combatsword_p3_m1_target_change` |
| `side_target` | `test_production143.lua::native_matrix_melee_combatsword_p3_m1_side_target` |
| `rear_target` | `test_production143.lua::native_matrix_melee_combatsword_p3_m1_rear_target` |
| `reach_rejection` | `test_production143.lua::native_matrix_melee_combatsword_p3_m1_reach_rejection` |
| `manual_lmb_priority` | `test143.lua::native_matrix_melee_combatsword_p3_m1_manual_lmb_priority` |
| `manual_rmb` | `test143.lua::native_matrix_melee_combatsword_p3_m1_manual_rmb` |
| `manual_takeover` | `test143.lua::native_matrix_melee_combatsword_p3_m1_manual_takeover` |
| `weapon_switch` | `test143.lua::native_matrix_melee_combatsword_p3_m1_equipment` |
| `trigger_disable` | `test143.lua::native_matrix_melee_combatsword_p3_m1_trigger_disable` |
| `cache` | `test143.lua::native_matrix_melee_combatsword_p3_m1_cache` |
| `budget_stop` | `test143.lua::native_matrix_melee_combatsword_p3_m1_budget` |

**Remaining external evidence:** Native collision matrices and hit outcomes, timing under live stats/latency, damage/effect and cancellation must be witnessed on exact candidate. Static native Lua proves the contract, not actual hits, native host result, performance or executable compatibility.

### 29. `combatsword_p3_m2`

**Native source:** `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p3_m2.lua`. **Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

**Actual native behavior and inheritance.** Fast clone and same callback at 155-180/279-289. L1 182-290 -> right .34, L2 437-530 -> left2 .33, L3 680-773 -> right .52, not left. H1 and H2 both smiter_stab (291-370/531-612) but distinct windup .5/.375; left2 H .46. Push 1121-1179 -> left .5 or pushfollow .25; followup -> left2 .4. Normal parry 828-880 has_blocked .3 -> 945-999 and start left .4/block .85; unlike M1 it has no repeated special chain. Psyker 881-944 -> 1000-1055, start left .4, block/repeat .9; class gates 1/2; Psyker650. Ripostes share P3 profile .18333-.291667, return left2 .4. Cost only successful block finish. Native re-entry gate also applies to parry exit left; actual fixed t and previous start timestamp matter.

**Confirmed production support.** Existing native selection and block owner; class-specific gate and different ordinary repeat behavior preserved. Root and release are native checked.

**Remaining production contract.** Same full-Peril automatic selection hole; timestamp callback must be modeled only on actual projected return, not blanket cooldown or forced synthetic parry.

**Specific implementation units:** `MELEE02-PARRY-PERIL`, `MELEE01-ORDERED-BRANCH`, `MELEE02-ACCEPTANCE`.

**Future acceptance:** M2 ordinary no repeat vs Psyker repeat, parry->left with .5 gate, 3-light return-right, exact host resource cost/terminal and safe alternatives.

**Exact native action and continuation references**

| Action / source lines | Kind; profile / contact window | Relevant legal continuations (native chain key -> destination @ chain_time) |
|---|---|---|
| `action_wield` 65-89 | wield;  | start_attack -> action_melee_start_left @default; block -> action_block @default; special_action -> action_parry_special_psyker @default / action_parry_special @default |
| `action_melee_start_left` 90-181 | windup;  | light_attack -> action_left_light @0; heavy_attack -> action_left_heavy @0.5; block -> action_block @default; special_action -> action_parry_special_psyker @default / action_parry_special @default |
| `action_left_light` 182-290 | sweep; light_combatsword_linesman_p3; 0.16666666666666666..0.23333333333333334 | start_attack -> action_melee_start_right @0.34; block -> action_block @0; special_action -> action_parry_special_psyker @0.34 / action_parry_special @0.34 |
| `action_left_heavy` 291-370 | sweep; heavy_combatsword_p3_smiter_stab; 0.1..0.15; power 500 | start_attack -> action_melee_start_right @0.24; block -> action_block @0.4; special_action -> action_parry_special_psyker @0.24 / action_parry_special @0.24 |
| `action_melee_start_right` 371-436 | windup;  | light_attack -> action_right_light @0; heavy_attack -> action_right_heavy @0.375; block -> action_block @default; special_action -> action_parry_special_psyker @default / action_parry_special @default |
| `action_right_light` 437-530 | sweep; light_combatsword_linesman_p3; 0.20833333333333334..0.2833333333333333 | start_attack -> action_melee_start_left_2 @0.33; block -> action_block @0; special_action -> action_parry_special_psyker @0.33 / action_parry_special @0.33 |
| `action_right_heavy` 531-612 | sweep; heavy_combatsword_p3_smiter_stab; 0.1..0.15; power 500 | start_attack -> action_melee_start_left_2 @0.4; block -> action_block @0.45; special_action -> action_parry_special_psyker @0.4 / action_parry_special @0.4 |
| `action_melee_start_left_2` 613-679 | windup;  | light_attack -> action_left_light_2 @0; heavy_attack -> action_left_heavy @0.46; block -> action_block @default; special_action -> action_parry_special_psyker @default / action_parry_special @default |
| `action_left_light_2` 680-773 | sweep; light_combatsword_linesman_p3; 0.24166666666666667..0.31666666666666665 | start_attack -> action_melee_start_right @0.52; block -> action_block @0; special_action -> action_parry_special_psyker @0.52 / action_parry_special @0.52 |
| `action_block` 774-827 | block;  | push -> action_push @default; special_action -> action_parry_special_psyker @default / action_parry_special @default |
| `action_parry_special` 828-880 | block;  | parry -> action_attack_special_riposte @0.3; start_attack -> action_melee_start_left @0.4; block -> action_block @0.85 |
| `action_parry_special_psyker` 881-944 | block;  | parry -> action_attack_special_riposte_psyker @0.3; start_attack -> action_melee_start_left @0.4; block -> action_block @0.9; special_action -> action_parry_special_psyker @0.9 / action_parry_special @0.9 |
| `action_attack_special_riposte` 945-999 | sweep; combatsword_p3_parry_special; 0.18333333333333332..0.2916666666666667 | start_attack -> action_melee_start_left_2 @0.4; block -> action_block @0.45 |
| `action_attack_special_riposte_psyker` 1000-1055 | sweep; combatsword_p3_parry_special; 0.18333333333333332..0.2916666666666667; power 650 | start_attack -> action_melee_start_left_2 @0.4; block -> action_block @0.45 |
| `action_right_light_pushfollow` 1056-1120 | sweep; light_combatsword_pushfollowup_linesman_p3; 0.19166666666666668..0.26666666666666666 | start_attack -> action_melee_start_left_2 @0.4; block -> action_block @0.55; special_action -> action_parry_special_psyker @0.4 / action_parry_special @0.4 |
| `action_push` 1121-1179 | push;  | push_follow_up -> action_right_light_pushfollow @0.25; start_attack -> action_melee_start_left @0.5; block -> action_block @0.3; special_action -> action_parry_special_psyker @0.5 / action_parry_special @0.5 |

**Native damage profile definitions/lineage:**
- `combatsword_p3_parry_special`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1756-1875`.
- `heavy_combatsword_p3_smiter_stab`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1633-1755`.
- `light_combatsword_linesman_p3`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:654-731`.
- `light_combatsword_pushfollowup_linesman_p3`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:732-790` parent `light_combatsword_linesman_p3` at 654-731.

**Relevant production functions:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua:146-234,307-340` - `legal_root_probe_next22 / profile_features`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:254-300,392-516` - `decision_edges / combo_edge_time18`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua:419-556,622-628` - `native_root_windup146 / native_root_edges146 / native_admission146 / native_condition146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua:78-221,279-333,509-756` - `decision_plan / build_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua:187-406,622-670,772-1420` - `measure_target / Engine.project / eligible / root_jobs35 / Engine.choose`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua:6-125,128-180,354-470` - `special_behavior / action_features / estimate_action_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua:30-323` - `update_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua:474-1395` - `_smart_melee_apply_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua:550-608` - `native guard and windup ownership`
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:734-785,1509-1565,1642-1667` - `_parry_chain_plan / _can_parry / _sd_trace_parry23`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua:413-437,745-782` - `existing parry selection and fallback block/dodge`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1270-1301` - `parse_input140, _parry_request branch`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatContextProvider.lua:175-195` - `api:peril`

**Acceptance fields:** 25/26 mapped, 1 native absence, no unmapped. `special_activation` is applicable for all; `powered_lane` absence only for non-Crowbar. Existing mapped cases preserve exact scope.

| Field | Existing suite / case or native absence |
|---|---|
| `neutral_root` | `test143.lua::native_matrix_melee_combatsword_p3_m2_continuous` |
| `native_light` | `test143.lua::native_matrix_melee_combatsword_p3_m2_light` |
| `native_heavy` | `test143.lua::native_matrix_melee_combatsword_p3_m2_heavy` |
| `hold_release` | `test143.lua::native_matrix_melee_combatsword_p3_m2_hold_release` |
| `damage_window` | `test143.lua::native_matrix_melee_combatsword_p3_m2_continuous` |
| `chain` | `test143.lua::native_matrix_melee_combatsword_p3_m2_continuous` |
| `natural_completion` | `test143.lua::native_matrix_melee_combatsword_p3_m2_natural_completion` |
| `guard` | `test143.lua::native_matrix_melee_combatsword_p3_m2_guard` |
| `guard_terminal` | `test143.lua::native_matrix_melee_combatsword_p3_m2_guard` |
| `guard_exit` | `test143.lua::native_matrix_melee_combatsword_p3_m2_guard` |
| `existing_commitment` | `test143.lua::native_matrix_melee_combatsword_p3_m2_existing_commitment` |
| `special_activation` | `test143.lua::native_matrix_melee_combatsword_p3_m2_special_activation` |
| `powered_lane` | Authenticated native absence required (no persistent powered lane) |
| `push` | `test143.lua::native_matrix_melee_combatsword_p3_m2_push` |
| `push_followup` | `test143.lua::native_matrix_melee_combatsword_p3_m2_push_followup` |
| `target_change` | `test_production143.lua::native_matrix_melee_combatsword_p3_m2_target_change` |
| `side_target` | `test_production143.lua::native_matrix_melee_combatsword_p3_m2_side_target` |
| `rear_target` | `test_production143.lua::native_matrix_melee_combatsword_p3_m2_rear_target` |
| `reach_rejection` | `test_production143.lua::native_matrix_melee_combatsword_p3_m2_reach_rejection` |
| `manual_lmb_priority` | `test143.lua::native_matrix_melee_combatsword_p3_m2_manual_lmb_priority` |
| `manual_rmb` | `test143.lua::native_matrix_melee_combatsword_p3_m2_manual_rmb` |
| `manual_takeover` | `test143.lua::native_matrix_melee_combatsword_p3_m2_manual_takeover` |
| `weapon_switch` | `test143.lua::native_matrix_melee_combatsword_p3_m2_equipment` |
| `trigger_disable` | `test143.lua::native_matrix_melee_combatsword_p3_m2_trigger_disable` |
| `cache` | `test143.lua::native_matrix_melee_combatsword_p3_m2_cache` |
| `budget_stop` | `test143.lua::native_matrix_melee_combatsword_p3_m2_budget` |

**Remaining external evidence:** Native collision matrices and hit outcomes, timing under live stats/latency, damage/effect and cancellation must be witnessed on exact candidate. Static native Lua proves the contract, not actual hits, native host result, performance or executable compatibility.

### 30. `combatsword_p3_m3`

**Native source:** `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p3_m3.lua`. **Disposition:** `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`.

**Actual native behavior and inheritance.** Fast clone; left guard 156-181 and first light callback 278-288. L1 183-289 -> right .33, L2 435-532 -> left2 .31, L3 682-780 smiter -> left .51. H1/H2 smiter 290-368/533-612 not stab; left H .5, right .35, left2 .56. Push 1126-1184 -> left .5, followup 1063-1125 -> right .4. Normal parry 835-886 -> riposte 951-1006 .3; start left .4/block .85, no repeated special. Psyker 887-950 -> 1007-1062, start left .4, block/repeat .9. Profile combatsword_p3_m3_parry_special clones P3 parent via overrides 1876 onward (first-target armored multiplier .9 and other declared override paths); ordinary power550 vs Psyker700, native riposte block_duration .2. This changes per-action damage and mass; not an invented buff. Same .04 Peril payment on successful Psyker block finish.

**Confirmed production support.** Actual native conditional branch and profile are used; P3 M3 has distinct third-light return and damage profile; existing defense owner intact.

**Remaining production contract.** Same resource-aware admission hole, and any projected return left must observe timestamp; do not misclassify current native root gate as absent.

**Specific implementation units:** `MELEE02-PARRY-PERIL`, `MELEE01-ORDERED-BRANCH`, `MELEE02-ACCEPTANCE`.

**Future acceptance:** M3 distinct profile and 550/700 power, L3 -> left with fixed-clock predicate and fast/slow native scale, normal no repeat vs Psyker repeat, Peril and cancellation/native receipt.

**Exact native action and continuation references**

| Action / source lines | Kind; profile / contact window | Relevant legal continuations (native chain key -> destination @ chain_time) |
|---|---|---|
| `action_wield` 64-88 | wield;  | start_attack -> action_melee_start_left @default; block -> action_block @default; special_action -> action_parry_special_psyker @default / action_parry_special @default |
| `action_melee_start_left` 89-182 | windup;  | light_attack -> action_left_light @0; heavy_attack -> action_left_heavy @0.5; block -> action_block @default; special_action -> action_parry_special_psyker @default / action_parry_special @default |
| `action_left_light` 183-289 | sweep; light_combatsword_linesman_p3; 0.175..0.23333333333333334 | start_attack -> action_melee_start_right @0.33; block -> action_block @0; special_action -> action_parry_special_psyker @0.33 / action_parry_special @0.33 |
| `action_left_heavy` 290-368 | sweep; heavy_combatsword_p3_smiter; 0.18333333333333332..0.23333333333333334; power 500 | start_attack -> action_melee_start_right @0.24; block -> action_block @0.2; special_action -> action_parry_special_psyker @0.24 / action_parry_special @0.24 |
| `action_melee_start_right` 369-434 | windup;  | light_attack -> action_right_light @0; heavy_attack -> action_right_heavy @0.35; block -> action_block @default; special_action -> action_parry_special_psyker @default / action_parry_special @default |
| `action_right_light` 435-532 | sweep; light_combatsword_linesman_p3; 0.19166666666666668..0.26666666666666666 | start_attack -> action_melee_start_left_2 @0.31; block -> action_block @0; special_action -> action_parry_special_psyker @0.31 / action_parry_special @0.31 |
| `action_right_heavy` 533-612 | sweep; heavy_combatsword_p3_smiter; 0.18333333333333332..0.23333333333333334; power 500 | start_attack -> action_melee_start_left_2 @0.4; block -> action_block @0.3; special_action -> action_parry_special_psyker @0.4 / action_parry_special @0.4 |
| `action_melee_start_left_2` 613-681 | windup;  | light_attack -> action_left_light_2 @0; heavy_attack -> action_left_heavy @0.56; block -> action_block @default; special_action -> action_parry_special_psyker @default / action_parry_special @default |
| `action_left_light_2` 682-780 | sweep; light_combatsword_smiter; 0.25..0.3333333333333333; power 500 | start_attack -> action_melee_start_left @0.51; block -> action_block @0; special_action -> action_parry_special_psyker @0.51 / action_parry_special @0.51 |
| `action_block` 781-834 | block;  | push -> action_push @default; special_action -> action_parry_special_psyker @default / action_parry_special @default |
| `action_parry_special` 835-886 | block;  | parry -> action_attack_special_riposte @0.3; start_attack -> action_melee_start_left @0.4; block -> action_block @0.85 |
| `action_parry_special_psyker` 887-950 | block;  | parry -> action_attack_special_riposte_psyker @0.3; start_attack -> action_melee_start_left @0.4; block -> action_block @0.9; special_action -> action_parry_special_psyker @0.9 / action_parry_special @0.9 |
| `action_attack_special_riposte` 951-1006 | sweep; combatsword_p3_m3_parry_special; 0.18333333333333332..0.2916666666666667; power 550 | start_attack -> action_melee_start_left_2 @0.4; block -> action_block @0.45 |
| `action_attack_special_riposte_psyker` 1007-1062 | sweep; combatsword_p3_m3_parry_special; 0.18333333333333332..0.2916666666666667; power 700 | start_attack -> action_melee_start_left_2 @0.4; block -> action_block @0.45 |
| `action_right_light_pushfollow` 1063-1125 | sweep; light_combatsword_pushfollowup_linesman_p3; 0.24166666666666667..0.31666666666666665 | start_attack -> action_melee_start_right @0.4; block -> action_block @0.55; special_action -> action_parry_special_psyker @0.4 / action_parry_special @0.4 |
| `action_push` 1126-1184 | push;  | push_follow_up -> action_right_light_pushfollow @0.25; start_attack -> action_melee_start_left @0.5; block -> action_block @0.3; special_action -> action_parry_special_psyker @0.5 / action_parry_special @0.5 |

**Native damage profile definitions/lineage:**
- `combatsword_p3_m3_parry_special`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1876-1888` parent `combatsword_p3_parry_special` at 1756-1875.
- `heavy_combatsword_p3_smiter`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:1571-1632` parent `heavy_combatsword_smiter` at 1375-1492.
- `light_combatsword_linesman_p3`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:654-731`.
- `light_combatsword_pushfollowup_linesman_p3`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:732-790` parent `light_combatsword_linesman_p3` at 654-731.
- `light_combatsword_smiter`: `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:999-1093`.

**Relevant production functions:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua:146-234,307-340` - `legal_root_probe_next22 / profile_features`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:254-300,392-516` - `decision_edges / combo_edge_time18`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua:419-556,622-628` - `native_root_windup146 / native_root_edges146 / native_admission146 / native_condition146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua:78-221,279-333,509-756` - `decision_plan / build_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua:187-406,622-670,772-1420` - `measure_target / Engine.project / eligible / root_jobs35 / Engine.choose`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua:6-125,128-180,354-470` - `special_behavior / action_features / estimate_action_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua:30-323` - `update_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua:474-1395` - `_smart_melee_apply_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua:550-608` - `native guard and windup ownership`
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:734-785,1509-1565,1642-1667` - `_parry_chain_plan / _can_parry / _sd_trace_parry23`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua:413-437,745-782` - `existing parry selection and fallback block/dodge`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1270-1301` - `parse_input140, _parry_request branch`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatContextProvider.lua:175-195` - `api:peril`

**Acceptance fields:** 25/26 mapped, 1 native absence, no unmapped. `special_activation` is applicable for all; `powered_lane` absence only for non-Crowbar. Existing mapped cases preserve exact scope.

| Field | Existing suite / case or native absence |
|---|---|
| `neutral_root` | `test143.lua::native_matrix_melee_combatsword_p3_m3_continuous` |
| `native_light` | `test143.lua::native_matrix_melee_combatsword_p3_m3_light` |
| `native_heavy` | `test143.lua::native_matrix_melee_combatsword_p3_m3_heavy` |
| `hold_release` | `test143.lua::native_matrix_melee_combatsword_p3_m3_hold_release` |
| `damage_window` | `test143.lua::native_matrix_melee_combatsword_p3_m3_continuous` |
| `chain` | `test143.lua::native_matrix_melee_combatsword_p3_m3_continuous` |
| `natural_completion` | `test143.lua::native_matrix_melee_combatsword_p3_m3_natural_completion` |
| `guard` | `test143.lua::native_matrix_melee_combatsword_p3_m3_guard` |
| `guard_terminal` | `test143.lua::native_matrix_melee_combatsword_p3_m3_guard` |
| `guard_exit` | `test143.lua::native_matrix_melee_combatsword_p3_m3_guard` |
| `existing_commitment` | `test143.lua::native_matrix_melee_combatsword_p3_m3_existing_commitment` |
| `special_activation` | `test143.lua::native_matrix_melee_combatsword_p3_m3_special_activation` |
| `powered_lane` | Authenticated native absence required (no persistent powered lane) |
| `push` | `test143.lua::native_matrix_melee_combatsword_p3_m3_push` |
| `push_followup` | `test143.lua::native_matrix_melee_combatsword_p3_m3_push_followup` |
| `target_change` | `test_production143.lua::native_matrix_melee_combatsword_p3_m3_target_change` |
| `side_target` | `test_production143.lua::native_matrix_melee_combatsword_p3_m3_side_target` |
| `rear_target` | `test_production143.lua::native_matrix_melee_combatsword_p3_m3_rear_target` |
| `reach_rejection` | `test_production143.lua::native_matrix_melee_combatsword_p3_m3_reach_rejection` |
| `manual_lmb_priority` | `test143.lua::native_matrix_melee_combatsword_p3_m3_manual_lmb_priority` |
| `manual_rmb` | `test143.lua::native_matrix_melee_combatsword_p3_m3_manual_rmb` |
| `manual_takeover` | `test143.lua::native_matrix_melee_combatsword_p3_m3_manual_takeover` |
| `weapon_switch` | `test143.lua::native_matrix_melee_combatsword_p3_m3_equipment` |
| `trigger_disable` | `test143.lua::native_matrix_melee_combatsword_p3_m3_trigger_disable` |
| `cache` | `test143.lua::native_matrix_melee_combatsword_p3_m3_cache` |
| `budget_stop` | `test143.lua::native_matrix_melee_combatsword_p3_m3_budget` |

**Remaining external evidence:** Native collision matrices and hit outcomes, timing under live stats/latency, damage/effect and cancellation must be witnessed on exact candidate. Static native Lua proves the contract, not actual hits, native host result, performance or executable compatibility.

## 4. Implementation-ready changes (dependency order)

All units start with latest actual repo inspection; retain newer fixes, update original scope and work state, commit and immediately push after each coherent production change. No validation before/after commits. Separate acceptance commits. Existing private packaging exception only, no B19/release.

### MELEE02-PARRY-PERIL - P0 / PRODUCTION

**Affected marks:** `combatsword_p3_m1`, `combatsword_p3_m2`, `combatsword_p3_m3`

**Dependencies:** C01-HOLD, C02-CONTEXT

**Confirmed cause:** Native class-dependent parry has a real successful-block finish Peril debit. _can_parry selects actual legal class action but no resource or overload gate. At observed current_percentage >= 1, positive cost, and no prevent_explosion/psychic_fortress, native SharedFunctions.add_immediate can set exploding. This is a deterministic source condition, not evidence that a specific live parry caused Perils.

**Production/acceptance functions:**
- `install/mods/SmartDefense/scripts/mods/SmartDefense/SmartDefenseCombatDecisions.lua:734-785,1509-1565,1642-1667` - `_parry_chain_plan / _can_parry / _sd_trace_parry23`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputArbitration.lua:413-437,745-782` - `existing parry selection and fallback block/dodge`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:1270-1301` - `parse_input140, _parry_request branch`
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatContextProvider.lua:175-195` - `api:peril`

**Native contract:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_handling_templates/weapon_charge_templates.lua:415-418` - `combatsword_p3_parry_psyker_charge`
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_weapon_base.lua:73-89,274-280,294-310` - `start / _setup_charge_template / _pay_warp_charge_cost_immediate`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/warp_charge.lua:26-49,58-92` - `increase_immediate / check_new_state`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/shared_overheat_and_warp_charge_functions.lua:5-16` - `add_immediate`
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_block.lua:21-49,73-109` - `ActionBlock.start / running_action_state / finish`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/attack/attack.lua:480-493` - `Attack.execute, successful block state`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/attack/block.lua:17-82,130-234` - `start_block_action / attempt_block_break`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/minion_attack.lua:1178-1195` - `blocked-on-minions flag`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p3_m1.lua:1061-1124,1180-1235` - `action_parry_special_psyker / action_attack_special_riposte_psyker`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p3_m2.lua:881-944,1000-1055` - `action_parry_special_psyker / action_attack_special_riposte_psyker`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p3_m3.lua:887-950,1007-1062` - `action_parry_special_psyker / action_attack_special_riposte_psyker`

**Existing state:**
- ws.template.actions selected parry settings
- _parry_request, _parry_target146, _parry_template146, _parry_request_t
- native unit_data warp_charge current_percentage/state; current buff stat_buffs; psychic_fortress
- native charge template, successful block has_blocked; native parser input
- existing _block_plan and dodge selection

**Required edits and caller changes:**
1. In SmartDefense _parry_chain_plan keep native class-aware admission and return selected settings. For selected parry with charge_template=combatsword_p3_parry_psyker_charge, calculate resource safety from CURRENT local unit and native charge settings (.04, use_charge=false); read live finite warp_charge.current_percentage/state and buff stats warp_charge_amount*warp_charge_immediate_amount, and psychic_fortress (or native delay_explosion_to_finish if actually declared; these marks do not declare it). Derive exactly native immediate overload condition current>=1 AND current+cost>1 without prevention. No invented 90%/95% threshold; below 100% a clamped first payment is not by itself explosion proof.
2. In _can_parry before returning admitted optional parry, compare that unsafe or unknown cost with current lawful protective alternative. For available ordinary _block_plan/_can_block_threat or existing dodge response, prefer that protection rather than costly special. No universal rejection of emergency protection or of a free/non-Psyker route. If no comparable protection exists, preserve existing defensive decision, explicitly distinguish emergency residual risk from safe automatic spending. Do not create another input owner; do not cancel a successful native parry to avoid cost because ActionBlock.finish pays on any finish after has_blocked.
3. Use the same resource decision at Core parse_input140 _parry_request revalidation (1270-1301). Recompute current native selected plan and live Peril/stat/buff proof; on newly unsafe optional request, retire pending special and preserve/run existing proven guard/dodge fallback in that frame. Do not merely clear _auto_block_required or return before fallback. Physical weapon_extra_pressed stays untouched. Preserve exact threat, template, action, epoch and deadline checks.
4. Apply only to class-gated charge route; no edit to native parry, no synthetic resource writes or invented payment receipts. Keep existing block and native riposte after actual has_blocked, distinguish admission from settlement. If resource data unavailable, treat as unknown, prefer equally lawful protection if possible; no fake zero cost.

**State invariants:**
- No additional special press or parry input
- Manual input untouched; no universal cooldown
- Native has_blocked and host finish own debit; native receipt not inferred from forecast
- No loss of existing guard/dodge protection on optional rejection
- No claim that 96% + .04 explodes; actual immediate gate is current>=1 and positive overflow

**Development completion criteria:**
- Psyker optional parry at full positive-cost unprotected Peril chooses lawful safer response; non-Psyker or actual zero/prevented cost follows existing parry
- Final writer revalidates same resource contract and preserves protection
- No second owner, no forced cancellation of admitted native block

**Future independent acceptance:**
- All three exact class branches, low/full Peril, positive/zero cost, psychic_fortress, no block vs blocked, interruption and native finish, alternative guard/dodge and no feasible alternative, manual input. Native/host resource settlement separately witnessed; no current PASS.

### MELEE02-DIRECT-COMPARISON - P2 / PRODUCTION

**Affected marks:** `ogryn_combatblade_p1_m1`, `ogryn_combatblade_p1_m2`, `ogryn_combatblade_p1_m3`, `combatknife_p1_m1`, `combatknife_p1_m2`, `combatsword_p2_m1`, `combatsword_p2_m2`, `combatsword_p2_m3`

**Dependencies:** C01-HOLD, C02-CONTEXT, MELEE01-ORDERED-BRANCH, S03-BUDGET

**Confirmed cause:** Engine.eligible excludes kind=special even for genuine direct damaging sweep; exact root and future sequence exclude eight assigned native specials. Fallback search and chain_tactical_candidate146 are real but terminal/static utility, not exact first contact plus native continuation. Ogryn blade wield lacks special_action despite idle direct special start_input. Root adapter only restores observed windup, not direct special. The gap is comparison/admission representation, not absent native execution.

**Production/acceptance functions:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua:146-234,307-340` - `legal_root_probe_next22 / profile_features`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:254-300,392-516` - `decision_edges / combo_edge_time18`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua:419-556,622-628` - `native_root_windup146 / native_root_edges146 / native_admission146 / native_condition146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua:78-221,279-333,509-756` - `decision_plan / build_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua:187-406,622-670,772-1420` - `measure_target / Engine.project / eligible / root_jobs35 / Engine.choose`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua:6-125,128-180,354-470` - `special_behavior / action_features / estimate_action_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua:30-323` - `update_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua:474-1395` - `_smart_melee_apply_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua:550-608` - `native guard and windup ownership`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponExceptions.lua:46-74` - `native_special_class146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua:6-125,158-360` - `preferred_special_edge / search`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeChainRouting.lua:343-419,1192-1290` - `native_route_search146 / chain_tactical_candidate146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialInputTransactions.lua:274-515` - `special_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua:71-119,182-276,360-374` - `note_special_injected / direct_post146 / special_post_policy`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:6-35` - `direct_special_penalty`

**Native contract:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/ogryn_combatblade_p1_m1.lua:985-1064` - `action_special_uppercut`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/ogryn_combatblade_p1_m2.lua:1018-1098` - `action_special_uppercut`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/ogryn_combatblade_p1_m3.lua:974-1054` - `action_special_uppercut`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_knives/combatknife_p1_m1.lua:881-1074` - `action_special_jab / action_melee_start_left_jab_combo / action_left_heavy_jab_combo`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_knives/combatknife_p1_m2.lua:957-1149` - `action_special_jab / action_melee_start_left_jab_combo / action_left_heavy_jab_combo`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p2_m1.lua:952-1176` - `action_attack_special / action_melee_start_special / action_attack_special_2`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p2_m2.lua:948-1172` - `action_attack_special / action_melee_start_special / action_attack_special_2`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p2_m3.lua:1023-1248` - `action_attack_special / action_melee_start_special / action_attack_special_2`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_blades/settings_templates/combat_blade_damage_profile_templates.lua:1160-1269` - `special_uppercut_plus`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_knives/settings_templates/combat_knife_damage_profile_templates.lua:542-638` - `jab_special`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/settings_templates/combatsword_damage_profile_templates.lua:906-995,379-456` - `light_combatsword_p2_special / light_combatsword_p2_special_followup`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua:846-934` - `_valid_action_from_action_input / _validate_chain_action`

**Existing state:**
- Engine root_jobs35 / path / projected health and contact probabilities
- decision_edges topology, chain entries, _sms_special_behavior
- existing ctx.status.action_geometry22, native_reach, current target/epoch and plan budget
- native exact selected branch; _smart_melee_direct_pending146 / _smart_melee_direct_recovery146

**Required edits and caller changes:**
1. Extend existing SmartMeleeDecisionEngine eligible and root_jobs35 narrowly for source-proven direct special (edge.kind==special, actual action.kind==sweep, native_special_class146==direct and special_behavior==direct). Exclude block/parry, toggle, special-windup, projectile, utility and unknown. Check suppression, force-normal, resource/commitment and safety, not new broad admission. Label the copied edge _sms_special_behavior=direct, use source entry and actual native parser raw key. Root fairness still evaluates ordinary L/H before discretionary duplicate variants.
2. In SmartMeleeActionTiming.native_root_edges146 and SmartMeleeCombatPlanner.decision_plan include idle direct special only if actual current handler has no running action, action_input_is_currently_valid AND _valid_action_from_action_input resolve exact sweep for special_action. This is necessary for blade templates whose action_wield omits special but idle base action exposes it. Do not invent a wield link; while wielding, only actual running native chain is legal. Use existing native_admission146 at input boundary for exact action. For later chain use projected source key, ordered native alternatives and actual start/chain deadlines, not live validator for fictional future.
3. Extend existing legal_root_probe_next22/decision_plan root geometry to validate exact direct sweep for same target and native profile/envelope; do not widen ordinary reach or create a separate target selector. Use Engine.project native scalar damage and existing action_features/attack_utility/safety with direct_special_penalty constraints. Preserve weak/control-only penalty; if body damage is zero and impact uncertain, do not claim kill or guaranteed stagger. Allow demonstrated native impact/control to enter comparable bounded utility, not an unconditional HP bonus.
4. After selected direct sweep use Engine.choose existing path health/time update and decision_edges actual continuation. For knife jab, score jab first contact and both release alternatives at actual timing (same heavy-profile action, distinct input/timing); for P2 overhead score first hit then L special_2 or H ordinary; for each blade uppercut use its actual return. Account for final sweep overlap floor and native time scaling; avoid counting terminal utility without initial contact or counting first hit twice. Do not claim a predicted hit is confirmed. Rebuild on actual new action generation.
5. In build_plan keep fallback search and native_chain_tactical_candidate146 only for genuinely unrepresented routes or when exact native evidence unavailable. Do not let terminal-only heuristic override a fully compared direct sequence or issue duplicate special. _smart_melee_apply_input routes selected direct to existing special_input and note_special_injected/direct_post146. Revalidate exact action/start/context/raw and current manual/guard owner; no extra synthetic LMB or direct native call. Preserve current direct recovery and no repeated pending special.

**State invariants:**
- One writer, one selected legal branch, exact native start/terminal; no independent direct-special scheduler
- No guard/parry/toggle auto-off introduced; no default pressure/spam threshold
- Same target, health, pose, current simulation/epoch and bounded shared budget
- Native damage and impact estimates separate from hit receipt; no hit invented
- No release before final overlap or admission on replaced context

**Development completion criteria:**
- All eight direct specials enter exact comparable path when natively admitted; blade idle and wield distinguished; first and continuation contacts compare to ordinary routes under same budget
- Existing weak direct special rejection and ordinary native paths remain
- Native executor uses existing direct transaction and parser; no extra owner or duplicate special request

**Future independent acceptance:**
- Each of eight marks: low-value normal wins; useful direct high-value case and exact native parser start; occlusion, guard, manual, no premature chain, terminal; blade idle and per-mark push; knife L vs H same profile; P2 two contacts and exact next input. Future controlled and live evidence as appropriate.

### MELEE02-HIT-MASS - P2 / PRODUCTION

**Affected marks:** `combatsword_p2_m1`, `combatsword_p2_m2`, `combatsword_p2_m3`

**Dependencies:** MELEE02-DIRECT-COMPARISON, S03-BUDGET

**Confirmed cause:** Native ActionSweep applies action_armor_hit_mass_mod per hit using resolved armor. Engine.measure_target scales secondary geometric probability by profile cleave only and Engine.project independently scores up to three victims; no action_armor_hit_mass_mod consumer exists in SmartMelee production. Thus two same-profile native actions with different armor mass modifiers are not compared on correct carry-through; a real remaining modeling gap, not evidence of actual extra hits.

**Production/acceptance functions:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua:187-395` - `measure_target / Engine.project`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua:128-180,354-470` - `action_features / estimate_action_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeDamageCache.lua:113-240` - `decision_native_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua:78-221,279-333` - `decision_plan / api.project`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTargetGeometry.lua:69-170,234-324` - `ordered target geometry / secondary candidates`

**Native contract:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua:328-357,1318-1324,1350-1397` - `ActionSweep._calculate_max_hit_mass / _current_max_hit_mass / _process_hit`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/attack/hit_mass.lua:12-59` - `target_hit_mass`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/attack/damage_profile.lua:25-79` - `max_hit_mass`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p2_m1.lua:290-293,515-518,1168-1170` - `action_armor_hit_mass_mod`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p2_m2.lua:512-515,740-743,1164-1166` - `action_armor_hit_mass_mod`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_swords/combatsword_p2_m3.lua:964-967,1240-1242` - `action_armor_hit_mass_mod`

**Existing state:**
- existing ctx.native_inputs50 per-decision target snapshot; selected action/charge/power/crit, armor/zone
- Engine.project target_damage, target_variance_next18, original indices and scene cache
- native DamageProfile.max_hit_mass, HitMass.target_hit_mass and armor abort

**Required edits and caller changes:**
1. Use existing native action damage/profile selection and source-backed scalar state; add per-action/target mass projection inside existing Engine.project via decision_plan API, not global cache. Native ActionSweep._calculate_max_hit_mass uses max(DamageProfile.max_hit_mass attack, impact), lerp, power, charge, buffs and crit/infinite-cleave gates; preserve semantics. Read actual target_hit_mass and resolved armor for same known zone and weakspot hypothesis; multiply by action.action_armor_hit_mass_mod[armor] or 1. Use only currently valid unit/extension snapshot and finite values; known native infinite cleave is distinct from missing.
2. For ordered/known possible contact sequence, accumulate consumed mass. Current hit remains included when threshold crossed; stop subsequent projected contacts when accumulated >= native max OR armor/breed abort applies, independent of mass. Apply native abort profile selection from existing contact-forecast correction if available. Preserve native damage target indices, distinct body/head hypotheses and conservative estimates where actual overlap order unknown. If order/zone/crit cannot be established, retain bounded uncertainty, no artificial extra hit or unconditional drop based on distance order. Do not confuse mass multiplier with damage multiplier.
3. For P2 M1 use actual action_left_light .25 armored/.1 super and action_right_light .5/.1; M2 action_right_light .5/.1, action_left_light_2 .25/.1; M3 action_right_light_2 .25/.1. All three special_2 .75 super only. Derive fields from action object, not weapon table of constants; no global armor override. Keep same native reach/LOS and existing duplicate-unit exclusion.
4. Ensure memo key includes selected action and resolved charge/zone/armor/buff snapshot; bounded optional budget, conservative existing fallback on absent mass evidence. Do not call native Attack.execute or retain live references across callbacks.

**State invariants:**
- No multiplier applied to HP damage directly
- No guaranteed cleave through armor, shields, or unobserved hit order
- Current victim can take hit even if it terminates chain; only subsequent victims excluded
- Preserve actual native source profile and target index; no synthetic hit evidence

**Development completion criteria:**
- Different mass factors can affect ranked carry-through for otherwise identical native profiles when current valid snapshot supports that conclusion
- Unknown actual contacts remain forecasts and existing defense geometry remains authoritative
- No duplicate native model or unbounded extra ray/target scans

**Future independent acceptance:**
- Per mark controlled scalar mass fixtures around threshold, same-profile action differences, super armor .75 followup, armor abort separate, weakspot/crit and no-known-order/unknown data; later native ordered contacts and damage receipts.

### MELEE02-CROWBAR-MODE - P2 / PRODUCTION

**Affected marks:** `crowbar_p1_m1`

**Dependencies:** MELEE01-STICKY-ADMISSION, MELEE01-CONTACT-FORECAST, MELEE01-SNAPSHOT, MELEE01-ORDERED-BRANCH, S03-BUDGET

**Confirmed cause:** Crowbar has two persistent modes with generated different actions, not a one-shot damage profile switch. Current activation_marginal compares same source frontier false/true, ignores actual toggle node and inherited conditional priority; active persistent toggle returns utility. Missing source-backed two-direction marginal and exact post-toggle graph, in addition to prior shared sticky gaps.

**Production/acceptance functions:**
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActivationPolicy.lua:41-86,190-267` - `activation_breakpoint_probe / activation_marginal`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:586-641,713-769` - `normal_moveset_entries / entries_frontier_snapshot / reachable_frontier_snapshot`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialPostState.lua:119-180,360-501` - `note_special_injected / special_post_policy`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua:6-125,158-360` - `preferred_special_edge / search`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponCatalog.lua:146-234,307-340` - `legal_root_probe_next22 / profile_features`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeActionGraph.lua:254-300,392-516` - `decision_edges / combo_edge_time18`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming.lua:419-556,622-628` - `native_root_windup146 / native_root_edges146 / native_admission146 / native_condition146`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua:78-221,279-333,509-756` - `decision_plan / build_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeDecisionEngine.lua:187-406,622-670,772-1420` - `measure_target / Engine.project / eligible / root_jobs35 / Engine.choose`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeSpecialSemantics.lua:6-125,128-180,354-470` - `special_behavior / action_features / estimate_action_damage`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua:30-323` - `update_plan`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeAttackExecutor.lua:474-1395` - `_smart_melee_apply_input`
- `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeTrigger.lua:550-608` - `native guard and windup ownership`

**Native contract:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/crowbars/crowbar_p1_m1.lua:95-176,177-1076,1079-1535,1586-1650,1806-1808,1832-1841` - `BASE_ACTIONS / BASE_ALLOWED_CHAIN_ACTIONS / generated actions`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/crowbars/settings_templates/crowbar_damage_profile_templates.lua:545-780` - `light/heavy special and sticky overrides`
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_toggle_weapon_special.lua:15-66` - `ActionToggleWeaponSpecial.start/fixed_update`
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/special_classes/weapon_special_activate_toggle.lua:51-100` - `set_active / set_inactive / process_hit`
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua:464-476,666-716,720-877,1122-1125,1330-1397` - `ActionSweep.allow_chain_actions / _can_start_stickyness / _update_hit_stickyness / _process_hit`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/sweep_stickyness.lua:41-77` - `num_damage_instances_this_frame`

**Existing state:**
- native slot special_active and special_active_at_start
- activation_cache keyed by root/activation, reachable_frontier_snapshot, existing stance/mode transaction
- actual generated from-activate action links and inherited predicates
- native manual_toggle, no debit counter

**Required edits and caller changes:**
1. Extend existing MELEE01-ORDERED-BRANCH implementation to Crowbar: in normal_moveset_entries, entries_frontier_snapshot, reachable_frontier_snapshot and Engine.choose resolve first-valid native ordered alternatives against projected flag; current root actual priority resolver, future guarded links evaluate slot-special predicate from projected scalars. Mode-dependent source conditions cannot be bypassed by selecting unconditional shadowed normal edge. Preserve native link times and final overlap, idle base vs chain-only generated actions. Never execute arbitrary future callbacks on live data.
2. In special_behavior/ preferred_special_edge narrowly recognize Crowbar both directions using native toggle and native flag, not animation text. Use activation_marginal and activation_breakpoint_probe with actual current mode and target alternate mode; compare no-toggle from current node versus toggle from actual selected action_special_activate_1 or 2, using its .5 follow-up and corresponding from-activate generated actions with their actual power. Apply native toggle activation 0 / deactivation .1 and time_scale/chain admission, not universal activation delay. Mode value includes sticky conditional follow-up and commitment via previous shared contact-forecast unit, not assumed all hits sticky.
3. Preserve existing safety and hysteresis for optional activation/mode changes; only choose a switch for current proven useful opportunity, including ordinary mode when its route materially wins. Never turn off merely because target changes, quiet travel, kill or weapon switch; native set_inactive_func only recognizes manual_toggle, synthetic real native special input invokes that reason if valid. No charge debit for this class. Keep exact normal path if evidence unknown or budget exhausted.
4. In note_special_injected/special_post_policy correlate mode_toggle to same native toggle action, action start/context/generation/template/slot and required observed flag transition from pre_active to intended opposite mode. For Crowbar, do not accept unrelated graph/hash change or time as native ACK. Continuation after native flag transition follows its actual from-activate action graph; use existing special_input and _smart_melee_apply_input; cancel only existing pending owner on manual/context/defense invalidation. Do not auto-toggle twice or re-energize on target change.

**State invariants:**
- Native mode survives hit/abort/target switch; only actual native toggle changes flag
- No charge debit or reset invented; snapshot-at-start separate from live flag
- Sticky native hold/abort gates reused; no unconditional wait if no sticky
- Both alternate mode graphs and generated 550/600 overrides respected; one owner
- No fake native action or condition

**Development completion criteria:**
- Both directions evaluated with actual generated continuation; branch projection filters native ordered alternatives from real mode
- Explicit worthwhile return to blunt is possible, no gratuitous off/retoggle
- Exact native slot flip and native action context required; no acceptance via graph alone

**Future independent acceptance:**
- Native ordered clone links, toggle1/2 active/inactive, from-activate L/H power, pushfollow branches, no-change on target switch, blocked/abort/no-sticky, single rip damage/terminal and dodge escape, low-value no-toggle and high-value bidirectional choice.

### MELEE02-ACCEPTANCE - P7 / ACCEPTANCE_INFRASTRUCTURE

**Affected marks:** `crowbar_p1_m1`, `ogryn_combatblade_p1_m1`, `ogryn_combatblade_p1_m2`, `ogryn_combatblade_p1_m3`, `combatknife_p1_m1`, `combatknife_p1_m2`, `combatsword_p1_m1`, `combatsword_p1_m2`, `combatsword_p1_m3`, `combatsword_p2_m1`, `combatsword_p2_m2`, `combatsword_p2_m3`, `combatsword_p3_m1`, `combatsword_p3_m2`, `combatsword_p3_m3`

**Dependencies:** MELEE02-PARRY-PERIL, MELEE02-DIRECT-COMPARISON, MELEE02-HIT-MASS, MELEE02-CROWBAR-MODE, MELEE01-ORDERED-BRANCH, MELEE01-ACCEPTANCE, A05-MATRIX, A04-JIT

**Confirmed cause:** All 390 matrix positions already mapped or explicitly absence-tagged: 376 mapped and 14 native-absence powered_lane. Native special_activation fixture manual direct branch (test143.lua:2090-2147) observes no-hit sweep terminal or special block start/end, not automatic comparative choice or successful parry riposte. Generic planned special branch after 2170 requires special_active==true, which is not the native contract for direct sweep or parry. Crowbar powered_lane requires flag and native sweep but does not prove ordered clone mode, sticky or actual return. Exact receipt/absence ingestion remains A05-MATRIX.

**Production/acceptance functions:**
- `validation/harness/test143.lua:972-1209,1930-2260,3104-3119` - `native_axe_pipeline: special activation/direct block/direct sweep/powered followup`
- `validation/harness/test_production143.lua:1103-1115` - `native_matrix_melee camera/target branches`
- `validation/current_acceptance18.py:456-470,592-593` - `report matrix field accounting`
- `validation/CURRENT_MATRIX_CASES_143.csv:all assigned rows` - `existing 26 fields per mark`

**Native contract:**
- `native_source/Darktide-Source-Code-1.13.4/scripts/foundation/utilities/table.lua:39-54` - `_table_clone / table.clone`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/base_template_settings.lua:323-376` - `generate_action_overrides / generate_wield_chain_actions`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/base_template_settings.lua:110-133,161-320` - `actions.action_unwield and standard actions`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/default_melee_action_input_setup.lua:5-235` - `action_inputs and hierarchy`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua:214-247,762-934,994-1002,1105-1138` - `_finish_action; _check_chain_actions; _validate_chain_action; _valid_action_from_action_input; action_input_is_currently_valid`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/weapon_tweaks.lua:5-49` - `create_new / extract_weapon_tweaks`
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/damage/damage_profile_templates.lua:33-83` - `WeaponTweaks.extract_weapon_tweaks / name stamping`
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_block.lua:21-49,73-109` - `ActionBlock.start / running_action_state / finish`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/attack/attack.lua:480-493` - `Attack.execute, successful block state`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/attack/block.lua:17-82,130-234` - `start_block_action / attempt_block_break`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/minion_attack.lua:1178-1195` - `blocked-on-minions flag`
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua:464-476,666-716,720-877,1122-1125,1330-1397` - `ActionSweep.allow_chain_actions / _can_start_stickyness / _update_hit_stickyness / _process_hit`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/sweep_stickyness.lua:41-77` - `num_damage_instances_this_frame`
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_sweep.lua:328-357,1318-1324,1350-1397` - `ActionSweep._calculate_max_hit_mass / _current_max_hit_mass / _process_hit`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/attack/hit_mass.lua:12-59` - `target_hit_mass`
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/attack/damage_profile.lua:25-79` - `max_hit_mass`

**Existing state:**
- native_actions.starts/finishes/sweep_terminals; started; context/start/raw; block.is_blocking/has_blocked
- current matrix fields and absence tags; exact candidate source/harness identity
- controlled native Lua no-hit vs live native effect proof

**Required edits and caller changes:**
1. Keep 390 assigned positions, 1846 overall melee, 1560 ranged, all other historical denominator and gate definitions. Extend same test143 native_axe_pipeline special_activation to distinguish planner-selected direct and physical direct paths before generic special_active requirement. Both must show one correct native start/context/raw, exact terminal, actual special flag unchanged, and no duplicate owner. Add high/low comparative and exact continuation assertions in existing fixture branches for eight direct routes; do not turn manual special into automatic selection PASS.
2. For all six parry marks use actual native block/riposte callback path. Assert has_blocked event from correct native block generation, parser automatic parry, right class riposte and native end; no has_blocked -> no riposte; manual priority/cancel. P3 actual native host payment and full-Peril alternative tested separately; if real host/effect not modeled, NOT_VERIFIED with scope rather than invented hit/stat. Preserve no-hit direct block terminal result but do not use it as full riposte proof.
3. Crowbar fixture covers native two directions, exact native flag flip/start/context, mode-dependent clone link and .5 timing; sticky admission/contact/exit separately in existing MELEE01 adapter. Do not demand a consumable decrement. Add P2 action mass controlled scalar/native profile cases per exact field and use existing shared native hit witnesses for actual collision. Ordinary continuous/hold_release/guard/target cases stay in place.
4. Authenticate 14 powered_lane native absences: no persistent powered special class/activation or powered L/H lane in 3 blades, 2 knives, 9 swords; class-gated parry/riposte and Peril cost is not persistent powered mode. Do not mark special_activation absent. Crowbar powered_lane applicable. A05-MATRIX exact-field evaluator must preserve native absence provenance and not substitute generic PASS or inferred absence. Keep 376 mapped positions; no historical gate changes or new framework.

**State invariants:**
- Existing case IDs and 26 fields per mark retained
- No controlled no-hit proof promoted to actual live damage or comparative merit
- Native absence is authenticated per exact candidate, not an ignored row
- No execution during development; current candidate receipts only

**Development completion criteria:**
- Exact assigned coverage, direct/parry/activation field contracts and native absence accounting are encoded; no weakened assertions
- All future test registration and result intake use existing harness/report only

**Future independent acceptance:**
- Separately authorized exact-candidate LuaJIT2.1, controlled fixtures, native/live effect, timing and memory witnesses; no test execution in this batch.

## 5. Amend prior units, do not duplicate them

- **MELEE01-STICKY-ADMISSION**: crowbar_p1_m1. Crowbar 95-176 sets disallow_chain_actions=true in both sticky profiles; apply same native allow_chain_actions/is_sticky check. Native dodge remains allowed, so do not forbid emergency dodge.
- **MELEE01-CONTACT-FORECAST**: crowbar_p1_m1. Crowbar light/heavy rip instances 1 at .9*.315=.2835 / .9*.55=.495 after sticky start; native fixed clock, default power, selected native charge/profile, conditional dodge exit and .05 stamina. Use actual hit_stickyness_settings even though special sweep has base damage_profile and separate action predicate; pushfollow_special does not have sticky. Native abort, active-at-start, actor/zone eligibility and alive exit required; no invented damage.
- **MELEE01-SNAPSHOT**: crowbar_p1_m1. Reuse separate native special_active_at_start snapshot for sweep/abort/sticky selection. No activation-count debit or automatic expiry for Crowbar; class custom set_inactive only on manual_toggle. Do not transplant one-hit class behavior.
- **MELEE01-ORDERED-BRANCH**: crowbar_p1_m1, combatsword_p3_m1, combatsword_p3_m2, combatsword_p3_m3. Crowbar generated branch arrays and actual toggle nodes as above. P3 each action_melee_start_left callback reads last_sweep_action_t + .5 <= native t; both first windup and first light finish stamp their own start_t, even on interruption, and native validates candidate before finishing previous action (ActionHandler 214-247,762-845). Where bounded lookahead actually revisits left root, carry the current observed weapon-extension scalar and projected start/finish callback stamp; validate at projected candidate t before applying source finish stamp. Never invoke finish callbacks on live state or create global cooldown. For P3 M1 return from L4, M2 no ordinary L3 return to left (L3 -> right), M3 L3 return to left, push and parry exits per template. Existing live root check already present; no claim that current real ordinary chains violate .5. If future path cannot reach gate within horizon, no added delay. Exact live admission remains authoritative.

## 6. Exact closure and limitations

The assigned 15 original omissions have specific source-supported dispositions. The P1 parry marks have no newly isolated production defect, only exact acceptance requirements. The P3 half-second callback is resolved as a native timestamp gate, not evidence of an unconditional execution defect: apply the existing ordered-branch forecast correction only for a reachable projected return; ordinary root revalidation already exists. The other 12 require the identified production changes. No claims are made about actual compiled LuaJIT limits, engine collision results, server-side damage, effective buff stats, actual overload incident, native timing under game load, or performance. The source does not prove these runtime outcomes. Native generated data are inspected statically, not executed. The supplied archive is the only source checkpoint reviewed; newer repository state remains outside this batch. No global inventory or scope rewritten.

Remaining source-investigation omissions in this assigned batch: 0. Remaining acceptance: all 390 positions require exact-candidate applicable receipts or authenticated absence. Other original unresolved records, including subsequent MELEE batches, remain unchanged. Preserve all prior valid findings.
