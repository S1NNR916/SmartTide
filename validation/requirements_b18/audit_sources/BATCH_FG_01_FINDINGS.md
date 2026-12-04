# SMART FAMILY B18 - FG_01 focused static source audit

## 1. Scope and provenance

Archive SHA-256: `22a8dfc0f35ae99295d2bf9e3ca8f6f84207a9c8f2153ba16aeb09725739934e`. Canonical production SHA-256 retained from FINAL queue: `ef2ae1a193d43c48b8bbca940a179e027a05eb92ba25c9ccc00487b783785356` (not recomputed). 81 cited source and acceptance files byte-compared with original ZIP; all matched. Inputs and exact file digests are in section 7 and both JSON files.

Assigned 15; inspected 15; source-resolved 14; incomplete static source investigation 1 (upgraded Servo Skull); confirmed production changes 15; historical routes 14; delegated active 1. No external identity blocker. No executable validation or candidate code execution.

| Original CSV record | Identity | Category | Historical CSV line | Disposition |
|---:|---|---|---:|---|
| 138 | `cryptic_force_field` | FG_HISTORICAL | 3 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| 148 | `veteran_combat_ability_stance` | FG_HISTORICAL | 13 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| 149 | `veteran_combat_ability_stance_improved` | FG_HISTORICAL | 14 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| 151 | `veteran_combat_ability_stealth` | FG_HISTORICAL | 16 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| 155 | `zealot_invisibility` | FG_HISTORICAL | 20 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| 156 | `zealot_invisibility_improved` | FG_HISTORICAL | 21 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| 160 | `psyker_overcharge_stance` | FG_HISTORICAL | 25 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| 161 | `psyker_force_field` | FG_HISTORICAL | 26 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| 162 | `psyker_force_field_improved` | FG_HISTORICAL | 27 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| 163 | `psyker_force_field_dome` | FG_HISTORICAL | 28 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| 170 | `ogryn_ranged_stance` | FG_HISTORICAL | 35 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| 171 | `broker_ability_focus` | FG_HISTORICAL | 36 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| 172 | `broker_ability_focus_improved` | FG_HISTORICAL | 37 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| 173 | `broker_ability_punk_rage` | FG_HISTORICAL | 38 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| 197 | `cryptic_servo_skull_order` | FG_DELEGATED | separate | SOURCE_INVESTIGATION_INCOMPLETE |

## 2. Shared native/production ownership, corrections to prior findings

Native ability readiness is not admission. `PlayerUnitAbilityExtension.can_use_ability` checks enabled/equipped, native free keyword, exact target pool/cost, active lock and weapon inventory; `ActionHandler` evaluates ordered inputs and conditional action branches, stamps actual context/start/used_input. `ActionAbilityBase.start/finish` debits at the configured point and pauses native cooldown. Native buff application, actual resource payment, action terminal and actual effect expiry are distinct. A generic time window cannot prove any of those.

SmartCombatCore `parse_input140` invokes the existing SmartAbilities coordinator. `abilities` and `base_snapshot` acquire current native resource/template and action/weapon facts; `gather` uses bounded verified candidates; `Policy.candidate` ranks; `InputRuntime` checks actual action admission and stamps the committed edge and pool. `ordinary_native_started24` requires new context/start and a cost-bearing action. The existing stronger ordinary gate is real: `Policy.step` generic delay excludes `stamped.ordinary`; do not claim all ordinary routes use the weak delay. The actual gaps are exact effect/payment semantics, and the unlisted item-shield fallback. `settle_before_yield18` must use the same exact route-specific witness as normal parse. `finish` already distinguishes tactical effect uncertainty; retain that.

Critical new finding: `BuffExtensionBase._add_buff` only inserts in `_stacking_buffs` if template.max_stacks exists. `buff_start_time` reads that table only; `has_buff_using_buff_template` iterates all buffs. Cryptic external force-field buff is nonstacking, so the existing Boolean and start can disagree. Use current `buffs()` -> live `template()/instance_id()/start_time()/duration()` scalar observation. Punk Rage is stackable; do not attribute its historical missing completions to absent API. `ordinary_native_started24` applied gate excludes activate_force_shield and finish-paid stances. Never extend hold for effect duration.

Native field placement owner is distinct from ability action owner: exact `_placed_unit` is a server-side stronger witness only for current exact action; cost and placement must both be established; current force_field_system owner registration may corroborate newly created entity, but any pre-existing owner field cannot prove the request. Native manual instant placement cannot be attributed to synthetic normal aim.

Input ownership/lifecycle: retain native guards, manual F/G and physical LMB/RMB, exact native cancel while committed aim, current camera owner and equipment restoration. C01/C02 additions are invariants required for receipt changes, not claims of new independent defects in all paths. Use existing Core optional budget and valid snapshot, no new scheduler; native preflight/cancellation/receipt work critical and not starved by optional valuation. No source measurement of 3 ms compliance.

Shared source references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/player_unit_ability_extension.lua:615-679,771-905,1035-1124,1209-1262,1367-1445,1605-1625` - can_use_ability, _update_ability_resources, consume_ability_resource, pause/resume, get_target_ability_resource_pool, native cost and consumption proc.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua:215-247,266-316,697-709,762-905,910-973,1105-1122` - finish/start action, used_input/context, ordered chain validity.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_ability_base.lua:25-65` - ActionAbilityBase.start/finish; pay at start or finish; cooldown pause.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/buff/buff_extension_base.lua:434-488,605-621,764-794,938-940` - _add_buff, buff_start_time, has_buff_using_buff_template, buffs.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/buff/buffs/buff.lua:366-370,518-537,615-622` - instance_id, duration, start_time.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/actions/action_stance_change.lua:36-206` - start/finish, native wield, buff, reload, refill, vent, action blocks.
- `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua:124-158,346-350` - parse_input140, dispatch _sa_parse_input.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:416-455,458-557` - active_cast_buff18, ability_regen18, abilities.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:600-795,893-956` - base_snapshot, gather; native start/parallel, weapons, threat sampling.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:744-819,1512-1568,1622-1640,1735-1760` - candidate, candidates, activation_input24.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesInputRuntime.lua:28-144,170-205,231-260` - M.bind returned input writer, stage validation, committed input/pool stamp.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:2743-2816,2847-2851,2940-2954,2961-3025` - capture_native24, ordinary_native_started24, resource_spent18, settle_before_yield18, finish.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:1845-1878,2244-2266` - done, owned_observation18, settle_native_activation18, step observe.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:3172-3201,3644-3690,4419-4479,4512-4582` - _sa_reset, _sa_parse_input and route observations.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesResource.lua:8-61,62-109,114-176,177-194` - renewal, scrier_start_peril, observe, assess, proactive.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesEffect.lua:36-65,128-148` - supported/new/open/expire/summary; separate tactical evidence.

## 3. Individual source-contract closure

### 3.1 `cryptic_force_field`

Original CSV record 138; FG_HISTORICAL; previous status `SOURCE_INVESTIGATION_INCOMPLETE`; disposition `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `F03-SETTLE`, `F01-ECONOMY`, `N01-PENANCE`, `C02-CONTEXT`, `A03-FG`.

**Native definition and generated/inherited behavior.** G press aim_pressed selects mutually exclusive action_activate (8 s) or increased-duration (12 s) with native talent rule. Both pay at start; 75 resource per charge, max 3 plus live extra-charge buff, 1/s regen. Server spawns owner-attached field immediately, start explosion, externally controlled active buff; optional half-time explosion, warp-grab/consumed interruption, finish marks expired and if alive final explosion/conditional liquid area and buff removal. The native cost helper has an optional empty-capacitance branch but neither generated action supplies capacitance_cost_when_empty; do not enable it from a talent-tooltip value. Actual hit protection, capacitance restoration and arcs come from health/field callbacks, not pressing G.

**Current supported production behavior.** Existing policy uses nearby visible pressure, emergency and live capacitor talent, same native can_use gate, current active buff. Correct not to write combat resource or synthesize placement. Native ordinary stamp and matching pool already exist; do not route through Psyker item placement.

**Confirmed gap.** ordinary_native_started24:2812-2816 excludes kind activate_force_shield; normal 8/12 s action exceeds observe timeout 2.8 s: a real applied field can be reported unconfirmed. Conversely animation terminal + payment is accepted by generic ordinary settlement without actual field evidence. active_cast_buff18 calls stacking-only buff_start_time for nonstacking external field buff; has_buff can be true while start is nil (native _add_buff:441,480-484 and buff_start_time:611-615). Resource.assess excludes grenade slot even when this exact pool renews; full charges get no field-specific cap/next-charge pressure.

**Required implementation.** Extend F03 shared receipt to exact activate_force_shield and current owner field/buff instance; read scalar instance ID/start via live buffs() not stacking helper alone; match input/handler/epoch and native payment. Close input transaction at proven application, not 8/12 s elapsed; separately observe expiration/cancel and native hit evidence. Extend F01 only for this known renewable G, not finite grenades: use current resource cap, expected next charge, talent-selected 8/12 window and fresh ranged/contact pressure, retain reserve and danger vetoes. No speculative capacitance payment.

**Penance.** Existing Policy:231 links cryptic_force_field_ranged_attacks_protection; native achievement uses cryptic_force_field_ranged_attacks_blocked, hook_crytic_force_field_hit requires ranged/count_as_ranged_attack. Count only native stat readback, not number of attackers or cap restore.

**Acceptance.** fg18_full_cryptic_grenade_ability_cryptic_force_field; MISSING_EXACT_REGISTRATION. Both ordered branches and exact G raw input; reject no charges without native free contract; same-pool debit, field/buff creation not merely start; warp grab and death, normal expiry vs cancellation; half-explosion and native qualifying hits separately; manual G before/after request; wrong owner and stale buff negative.

**Evidence boundary.** Exact-candidate native/live server effect, damage/progress and interrupted/expired results; no runtime claim from static source.

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/cryptic_abilities.lua:169-194` - cryptic_force_field.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/cryptic_talents.lua:780-805` - cryptic_grenade_ability_force_field.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_force_field.lua:8-55` - aim_pressed / action_activate / action_activate_increased_duration.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_cryptic.lua:164-184` - force_field.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/actions/action_activate_force_shield.lua:25-141` - _consume_ability_usage_cost, start, fixed_update, finish.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/cryptic_buff_templates.lua:1251-1301` - cryptic_grenade_ability_force_field_active and extra charges.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/health/cryptic_personal_force_field_unit_health_extension.lua:60-162` - damage, send_stat_data, kill and conditional arc generation.
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:7734-7752` - cryptic_force_field_ranged_attacks_blocked.

Production references (shared chain in section 2 also applies where relevant):
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:832-848,2246-2266` - candidate field, observe.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:420-439,2774-2816,4464-4468` - active_cast_buff18, ordinary_native_started24, parse.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesResource.lua:114-117,163-176` - assess slot restriction.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:200-239,241-265,670-681` - penance_links, penance_candidate, penance_focus_wanted.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua:200-303,409-503` - native stat/buff mapping, pending attempts, progress readback.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua:400-461,530-560,615-670,1036-1041,1187-1295` - talent applicability and mission restrictions.

### 3.2 `veteran_combat_ability_stance`

Original CSV record 148; FG_HISTORICAL; previous status `SOURCE_INVESTIGATION_INCOMPLETE`; disposition `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `F03-SETTLE`, `F01-ECONOMY`, `N01-PENANCE`, `R01-NATIVE-RECEIPT`, `A03-FG`.

**Native definition and generated/inherited behavior.** Base stance clones base_ability; volley_fire_stance group, ranger class tag, secondary wield. 30-cost regenerating combat pool, native stat extra charges. Aim/immediate native hierarchy, release chain to action_veteran_combat_ability with payment at start. Actual ranger rule selects master or increased-duration master buff, 6/9 s from live talent, not suffix; ranged damage/weakspot + spread/recoil/sway benefits, native outline/certain kills refresh time. Native optional secondary reload interrupts reload and transfers reserve/reset, not free ammo.

**Current supported production behavior.** Real native admission and action stamp; already ranks visible front enemies, disabler/sniper role, cap pressure; native empty clip + reserve reload forecast exists. Master and increased-duration buff names included; ADS physical role and native parallel check preserved.

**Confirmed gap.** Shared ordinary confirmation accepts terminal + generic same-pool decrease without proving selected master buff. Current opportunity is enemy count/dot and clip presence; it does not compare the equipped weapon native setup/attack/cadence and actual usable 6/9-second window or projected native reload benefit. It unconditionally rejects reload/busy even if native parallel admission and exact reload talent can replace a reload; do not assume every active action legal.

**Required implementation.** Extend F03 for fresh exact selected master instance and cost-at-start; preserve native action terminal and active effect separately including native refresh. Extend F01 veteran_stance_window14614 with existing weapon/profile/forecast inputs and native talent-selected duration, actual usable fire window and available ammo after verified native reload; allow replacement only if native preflight explicitly true, physical LMB/RMB and protection remain authoritative. Pass same assessment into candidate and press recheck; do not synthetic-wield a secondary from manual melee.

**Penance.** Policy:202-203 links Veteran weakspot objectives, native stat requires qualifying ranged weakspot/alternate-fire conditions; existing Advisor stats remain authoritative. Native outlined-kill/extended-duration hooks are separate from accepted F. No synthetic shots or kill claims.

**Acceptance.** fg18_full_veteran_combat_ability_veteran_combat_ability_stance; MISSING_EXACT_REGISTRATION. Exact variant identity with inherited template; actual selected master buff (both duration rules independently), at-start pool debit, aim/immediate path, native reload talent on/off with empty and partial clip, actual ammo/shot receipt, refresh and expiry, physical F and ADS/guard precedence, no completion on wrong variant or no buff.

**Evidence boundary.** Exact-candidate native/live server effect, damage/progress and interrupted/expired results; no runtime claim from static source.

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua:7-25,65-72` - exact registered ability and inherited fields.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/veteran_talents.lua:229-237,320-350` - native talent player_ability mapping and variant rules.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/veteran_combat_ability.lua:8-108` - action inputs/hierarchy and native action settings.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/veteran_buff_templates.lua:85-219` - selected buff start/proc/update/stop and variant.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_veteran.lua:78-101` - native duration/cost/effect settings.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/actions/action_veteran_combat_ability.lua:91-215` - start/finish; auto wield, native reload, selected proc/master buff.

Production references (shared chain in section 2 also applies where relevant):
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:319-362,1231-1238,1521-1527` - veteran_stance_window14614, candidate.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:420-438,783-789,4524-4529` - active_cast_buff18, reload forecast, recheck.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:200-239,241-265,670-681` - penance_links, penance_candidate, penance_focus_wanted.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua:200-303,409-503` - native stat/buff mapping, pending attempts, progress readback.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua:400-461,530-560,615-670,1036-1041,1187-1295` - talent applicability and mission restrictions.

### 3.3 `veteran_combat_ability_stance_improved`

Original CSV record 149; FG_HISTORICAL; previous status `SOURCE_INVESTIGATION_INCOMPLETE`; disposition `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `F03-SETTLE`, `F01-ECONOMY`, `N01-PENANCE`, `R01-NATIVE-RECEIPT`, `A03-FG`.

**Native definition and generated/inherited behavior.** Improved identity clones the stance (same volley_fire_stance group, ranger class tag, secondary wield); HUD icon differs. 30-cost regenerating combat pool, native stat extra charges. Aim/immediate native hierarchy, release chain to action_veteran_combat_ability with payment at start. Actual ranger rule selects master or increased-duration master buff, 6/9 s from live talent, not suffix; ranged damage/weakspot + spread/recoil/sway benefits, native outline/certain kills refresh time. Native optional secondary reload interrupts reload and transfers reserve/reset, not free ammo.

**Current supported production behavior.** Real native admission and action stamp; already ranks visible front enemies, disabler/sniper role, cap pressure; native empty clip + reserve reload forecast exists. Master and increased-duration buff names included; ADS physical role and native parallel check preserved.

**Confirmed gap.** Shared ordinary confirmation accepts terminal + generic same-pool decrease without proving selected master buff. Current opportunity is enemy count/dot and clip presence; it does not compare the equipped weapon native setup/attack/cadence and actual usable 6/9-second window or projected native reload benefit. It unconditionally rejects reload/busy even if native parallel admission and exact reload talent can replace a reload; do not assume every active action legal.

**Required implementation.** Extend F03 for fresh exact selected master instance and cost-at-start; preserve native action terminal and active effect separately including native refresh. Extend F01 veteran_stance_window14614 with existing weapon/profile/forecast inputs and native talent-selected duration, actual usable fire window and available ammo after verified native reload; allow replacement only if native preflight explicitly true, physical LMB/RMB and protection remain authoritative. Pass same assessment into candidate and press recheck; do not synthetic-wield a secondary from manual melee.

**Penance.** Policy:202-203 links Veteran weakspot objectives, native stat requires qualifying ranged weakspot/alternate-fire conditions; existing Advisor stats remain authoritative. Native outlined-kill/extended-duration hooks are separate from accepted F. No synthetic shots or kill claims.

**Acceptance.** fg18_full_veteran_combat_ability_veteran_combat_ability_stance_improved; MISSING_EXACT_REGISTRATION. Exact variant identity with inherited template; actual selected master buff (both duration rules independently), at-start pool debit, aim/immediate path, native reload talent on/off with empty and partial clip, actual ammo/shot receipt, refresh and expiry, physical F and ADS/guard precedence, no completion on wrong variant or no buff.

**Evidence boundary.** Exact-candidate native/live server effect, damage/progress and interrupted/expired results; no runtime claim from static source.

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua:7-25,65-72` - exact registered ability and inherited fields.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/veteran_talents.lua:229-237,320-350` - native talent player_ability mapping and variant rules.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/veteran_combat_ability.lua:8-108` - action inputs/hierarchy and native action settings.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/veteran_buff_templates.lua:85-219` - selected buff start/proc/update/stop and variant.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_veteran.lua:78-101` - native duration/cost/effect settings.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/actions/action_veteran_combat_ability.lua:91-215` - start/finish; auto wield, native reload, selected proc/master buff.

Production references (shared chain in section 2 also applies where relevant):
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:319-362,1231-1238,1521-1527` - veteran_stance_window14614, candidate.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:420-438,783-789,4524-4529` - active_cast_buff18, reload forecast, recheck.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:200-239,241-265,670-681` - penance_links, penance_candidate, penance_focus_wanted.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua:200-303,409-503` - native stat/buff mapping, pending attempts, progress readback.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua:400-461,530-560,615-670,1036-1041,1187-1295` - talent applicability and mission restrictions.

### 3.4 `veteran_combat_ability_stealth`

Original CSV record 151; FG_HISTORICAL; previous status `SOURCE_INVESTIGATION_INCOMPLETE`; disposition `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `F03-SETTLE`, `F01-ECONOMY`, `N01-PENANCE`, `C01-HOLD`, `A03-FG`.

**Native definition and generated/inherited behavior.** Inherited base switches group/template/class tag to veteran_stealth/veteran_stealth_combat_ability/shock_trooper, removes ranged requirement. Resource cost/cooldown 40, extra-charge stat, live regen. Native aim/immediate and release activation; native action emits on_combat_ability proc -> veteran_invisibility (8 s), movement/stealth effects, start/end stagger; on own attack/grenade/assisting exits according to native grace and exceptions. Selected talent changes start/end benefits, no guarantee every activation supplies a useful suppression/rescue window.

**Current supported production behavior.** Existing rescue and proactive branches, native preflight and active_cast_buff18 recognizes veteran_invisibility. Physical input, native exit and manual ability are left to native code.

**Confirmed gap.** Generic stealth rescue conditions and proactive elite-nearby rule do not account for actual stealth-break action and distinct infiltration value; current targetless press recheck can remain true after original crisis passed. Generic terminal can succeed without correct proc-applied buff. No demonstrated wrong forced native exit; absence of a shared effect window means synthetic offensive activity can be scheduled without comparing immediate break cost.

**Required implementation.** Extend F01 with distinct Veteran utility (valid rescue/relocation, native suppress/end opportunity, useful legal attack if intended to break) and re-evaluate before first edge via same candidate/assess. Communicate live effect window and intent to existing Core offensive admission; never suppress physical attack or native rescue interaction; no auto retiming/ending manual buff. F03 match actual proc-applied buff/identity/paid activation, track independent exit, no success from action terminal alone.

**Penance.** Policy:204 veteran_infiltrate_supress; require native start/end qualifying suppression readback, not invisibility start. No expansion into automatic movement/interaction.

**Acceptance.** fg18_full_veteran_combat_ability_veteran_combat_ability_stealth; MISSING_EXACT_REGISTRATION. Both native activation input paths; no ranged requirement; correct on_combat_ability buff application, cost at start, grace, own attacks/grenade/aid end behavior and native exceptions, manual takeover before/after application, actual suppression stat not inferred.

**Evidence boundary.** Exact-candidate native/live server effect, damage/progress and interrupted/expired results; no runtime claim from static source.

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua:7-25,73-80` - exact registered ability and inherited fields.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/veteran_talents.lua:2054-2107` - native talent player_ability mapping and variant rules.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/veteran_stealth_combat_ability.lua:8-108` - action inputs/hierarchy and native action settings.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/veteran_buff_templates.lua:1114-1285` - selected buff start/proc/update/stop and variant.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_veteran.lua:196-201` - native duration/cost/effect settings.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/actions/action_veteran_combat_ability.lua:91-215` - start/finish; auto wield, native reload, selected proc/master buff.

Production references (shared chain in section 2 also applies where relevant):
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:1239-1249,1516-1519` - candidate stealth and proactive fallback.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesResource.lua:143-147,163-176` - assess stealth.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:420-438,4522-4529` - active_cast_buff18 and press opportunity.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:200-239,241-265,670-681` - penance_links, penance_candidate, penance_focus_wanted.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua:200-303,409-503` - native stat/buff mapping, pending attempts, progress readback.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua:400-461,530-560,615-670,1036-1041,1187-1295` - talent applicability and mission restrictions.

### 3.5 `zealot_invisibility`

Original CSV record 155; FG_HISTORICAL; previous status `SOURCE_INVESTIGATION_INCOMPLETE`; disposition `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `F03-SETTLE`, `F01-ECONOMY`, `N01-PENANCE`, `C01-HOLD`, `A03-FG`.

**Native definition and generated/inherited behavior.** Base identity selects zealot_invisibility, 3 s. Both cost 30 from one regenerating combat charge; native stance_pressed action_stance_change .1 s, pay on finish, apply exact buff on start. Native stealth carries melee crit/finesse/flanking/backstab and rending conditions, grace then own attack/grenade/assistance break; native selected talent can give toughness on use/end, threat changes and qualifying one-per-buff cooldown refund. No fixed lock duration or forced exit by automation.

**Current supported production behavior.** Existing native action admission, correct buff_to_add, current rescue/pressure path. Never manipulate native cooldown or invisibility directly. Same input/handler as other stances but different payment point.

**Confirmed gap.** ordinary_native_started24 requires consume_usage_cost_at_start for applied branch, so this exact finish-paid stance cannot use existing qualifying-buff acknowledgment. Terminal/debit alone can mark activation without actual fresh selected buff. Generic stealth policy is shared with Veteran and does not value immediate melee-finisher vs preserving 3/5 s benefit; no pre-edge opportunity recheck for targetless request. Policy lacks explicit Zealot Shroudfield penance link even though applicability maps it.

**Required implementation.** Extend F03 split buff applied and finish-paid receipt, including short action between polls, no false completion before payment. F01 distinguish exact selected 3/5 s window, known melee plan and rescue utility; do not auto break stealth without a justified planned action, keep player control/defense. Use actual native predicate and native stat for penance link (N01), not projected kills. Preserve all conditional exit/refund effects.

**Penance.** Native achievement zealot_elite_or_special_kills_with_shroudfield (achievement_definitions:699-704; stat_definitions:5073+); native active buff/qualifying enemy event and actual readback. Applicability:407 has zealot_stealth; Policy:200-239 lacks a direct rule for this objective. Add only exact identity binding and eligible existing melee opportunity; no fabricated damage or forced invisibility release.

**Acceptance.** fg18_full_zealot_combat_ability_zealot_invisibility; MISSING_EXACT_REGISTRATION. Exact variant buff and finish debit, short-action captured across fixed polls, actual effect onset, break/normal expiration/interrupt, start/end talents and refund, rejected F then manual F, wrong variant false positive, qualifying actual elite/special kill only.

**Evidence boundary.** Exact-candidate native/live server effect, damage/progress and interrupted/expired results; no runtime claim from static source.

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua:60-76` - exact registered ability and inherited fields.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/zealot_talents.lua:323-327` - native talent player_ability mapping and variant rules.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/zealot_invisibility.lua:5-51` - action inputs/hierarchy and native action settings.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/zealot_buff_templates.lua:4165-4335` - selected buff start/proc/update/stop and variant.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_zealot.lua:157-170,305-318` - native duration/cost/effect settings.

Production references (shared chain in section 2 also applies where relevant):
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:1239-1249,1516-1519` - stealth selection.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesResource.lua:143-147` - stealth proactive.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:420-439,2774-2816,4522-4529` - active buff, ordinary settlement, opportunity.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:200-239,241-265,670-681` - penance_links, penance_candidate, penance_focus_wanted.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua:200-303,409-503` - native stat/buff mapping, pending attempts, progress readback.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua:400-461,530-560,615-670,1036-1041,1187-1295` - talent applicability and mission restrictions.

### 3.6 `zealot_invisibility_improved`

Original CSV record 156; FG_HISTORICAL; previous status `SOURCE_INVESTIGATION_INCOMPLETE`; disposition `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `F03-SETTLE`, `F01-ECONOMY`, `N01-PENANCE`, `C01-HOLD`, `A03-FG`.

**Native definition and generated/inherited behavior.** Improved identity selects zealot_invisibility_increased_duration (clone of base, 5 s instead of 3). Both cost 30 from one regenerating combat charge; native stance_pressed action_stance_change .1 s, pay on finish, apply exact buff on start. Native stealth carries melee crit/finesse/flanking/backstab and rending conditions, grace then own attack/grenade/assistance break; native selected talent can give toughness on use/end, threat changes and qualifying one-per-buff cooldown refund. No fixed lock duration or forced exit by automation.

**Current supported production behavior.** Existing native action admission, correct buff_to_add, current rescue/pressure path. Never manipulate native cooldown or invisibility directly. Same input/handler as other stances but different payment point.

**Confirmed gap.** ordinary_native_started24 requires consume_usage_cost_at_start for applied branch, so this exact finish-paid stance cannot use existing qualifying-buff acknowledgment. Terminal/debit alone can mark activation without actual fresh selected buff. Generic stealth policy is shared with Veteran and does not value immediate melee-finisher vs preserving 3/5 s benefit; no pre-edge opportunity recheck for targetless request. Policy lacks explicit Zealot Shroudfield penance link even though applicability maps it.

**Required implementation.** Extend F03 split buff applied and finish-paid receipt, including short action between polls, no false completion before payment. F01 distinguish exact selected 3/5 s window, known melee plan and rescue utility; do not auto break stealth without a justified planned action, keep player control/defense. Use actual native predicate and native stat for penance link (N01), not projected kills. Preserve all conditional exit/refund effects.

**Penance.** Native achievement zealot_elite_or_special_kills_with_shroudfield (achievement_definitions:699-704; stat_definitions:5073+); native active buff/qualifying enemy event and actual readback. Applicability:407 has zealot_stealth; Policy:200-239 lacks a direct rule for this objective. Add only exact identity binding and eligible existing melee opportunity; no fabricated damage or forced invisibility release.

**Acceptance.** fg18_full_zealot_combat_ability_zealot_invisibility_improved; MISSING_EXACT_REGISTRATION. Exact variant buff and finish debit, short-action captured across fixed polls, actual effect onset, break/normal expiration/interrupt, start/end talents and refund, rejected F then manual F, wrong variant false positive, qualifying actual elite/special kill only.

**Evidence boundary.** Exact-candidate native/live server effect, damage/progress and interrupted/expired results; no runtime claim from static source.

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua:77-93` - exact registered ability and inherited fields.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/zealot_talents.lua:505-505` - native talent player_ability mapping and variant rules.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/zealot_invisibility.lua:5-51` - action inputs/hierarchy and native action settings.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/zealot_buff_templates.lua:4165-4335` - selected buff start/proc/update/stop and variant.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_zealot.lua:157-170,305-318` - native duration/cost/effect settings.

Production references (shared chain in section 2 also applies where relevant):
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:1239-1249,1516-1519` - stealth selection.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesResource.lua:143-147` - stealth proactive.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:420-439,2774-2816,4522-4529` - active buff, ordinary settlement, opportunity.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:200-239,241-265,670-681` - penance_links, penance_candidate, penance_focus_wanted.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua:200-303,409-503` - native stat/buff mapping, pending attempts, progress readback.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua:400-461,530-560,615-670,1036-1041,1187-1295` - talent applicability and mission restrictions.

### 3.7 `psyker_overcharge_stance`

Original CSV record 160; FG_HISTORICAL; previous status `SOURCE_INVESTIGATION_INCOMPLETE`; disposition `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `F03-SETTLE`, `F01-ECONOMY`, `R02-STAFF`, `N01-PENANCE`, `C02-CONTEXT`, `S03-BUDGET`, `A03-FG`.

**Native definition and generated/inherited behavior.** Scrier has one 25-cost combat charge and cooldown pauses while exact overcharge buff active. Stance change 1 s pays at start, block_weapon_actions=false, may be allowed during explode by native. Actual vent .5 only with psyker_overcharge_stance_quell_peril. Native buff grants base damage/crit and increasing stacks, applies timed passive WarpCharge increases with time/kill adjustments; weakspot talents and infinite-casting/cooloff/post-buff paths use native events and end when native Peril/state dictates, not fixed duration.

**Current supported production behavior.** Live Peril and vent special rule already read; scrier_start_peril predicts vent and never writes Peril; actual native safety and Staff controller retained. Active buff/regen pause prevents duplicates.

**Confirmed gap.** Both candidate and Resource.assess use a universal for-this-family fixed .58 projected entry Peril and toughness>=.25, without comparing the actual legal equipped attack cost, passive native Peril growth and available useful buff time. This can save a useful native low-cost attack window or value a costly attack wrongly; do not replace safety with a permissive constant. Targetless opportunity not re-evaluated at commit. Generic ordinary confirmation is not enough to prove live buff/vent.

**Required implementation.** Extend F01 existing scrier_start_peril and candidate with per-attack native headroom forecast and passive ramp from live buff/talent state; read existing Staff/Ranged/Melee scalar estimates only when same owner/generation; bounded conservative estimate, missing values keep current conservative fallback. Re-run before committed input. Keep actual Peril safety and no auto cast in an unsafe explode state. F03 separate exact activation, observed vent only when supported, active buff and native exit/post buff.

**Penance.** Policy:207 and Advisor:227 link psyker_kills_during_overcharge_stance; native stat_definitions:5829-5862 counts native active-window kills/max. No count from start, estimated damage or post-stance damage without native eligibility.

**Acceptance.** fg18_full_psyker_combat_ability_psyker_overcharge_stance; MISSING_EXACT_REGISTRATION. Talent vent off/on, actual vs forecast Peril, low/high cost attacks and interrupted prep, active regeneration pause/resume, buff stack/kill/weakspot/cooloff/infinite casting branch evidence, manual F/Staff owner, no invented fixed charge or Peril write.

**Evidence boundary.** Exact-candidate native/live server effect, damage/progress and interrupted/expired results; no runtime claim from static source.

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua:78-105` - exact registered ability and inherited fields.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/psyker_talents.lua:72-110` - native talent player_ability mapping and variant rules.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/psyker_overcharge_stance.lua:5-51` - action inputs/hierarchy and native action settings.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/psyker_buff_templates.lua:1024-1225` - selected buff start/proc/update/stop and variant.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_psyker.lua:5-15` - native duration/cost/effect settings.

Production references (shared chain in section 2 also applies where relevant):
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:1295-1306,1516-1519` - candidate peril_stance.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesResource.lua:57-61,139-142` - scrier_start_peril, assess.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:517-525,420-439,4522-4529` - live vent talent, buff, press check.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:200-239,241-265,670-681` - penance_links, penance_candidate, penance_focus_wanted.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua:200-303,409-503` - native stat/buff mapping, pending attempts, progress readback.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua:400-461,530-560,615-670,1036-1041,1187-1295` - talent applicability and mission restrictions.

### 3.8 `psyker_force_field`

Original CSV record 161; FG_HISTORICAL; previous status `SOURCE_INVESTIGATION_INCOMPLETE`; disposition `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `F03-SETTLE`, `F01-ECONOMY`, `C01-HOLD`, `C02-CONTEXT`, `N01-PENANCE`, `A03-FG`.

**Native definition and generated/inherited behavior.** Base wall psyker_shield, rotatable generated wall, 40 cost, 17.5 s native duration. All combat ability charge pool with live extra-charge modifier and 1/s regen; generated F hold aim, false hold placement, RMB cancel, previous slot return, native instant aim/place clones. Normal placement .05 trigger/.6 total at native time scale, actual spend and spawn in _place_unit; finish proc carries unit, position/rotation and charges. Shape/duration/owner/current native health govern field survival, damage stat and ally protection. No field exists on equip alone.

**Current supported production behavior.** Existing exact owned aim start/context, native can_place and legal place input, forbidden-zone gates, wall direction/plane or dome pressure, bounded hold/restore and native RMB cancel; preserve normal and manual placement. _placed_unit is stronger than action name and already used in normal release observation.

**Confirmed gap.** wall_opportunity only tests infinite-plane side and shooter counts; does not price current owned valid wall remaining_life and actual finite native width/placement/ally coverage; redundant placements possible. shield_release_observed18 returns true on _placed_unit without own debit, or action seen + debit without actual spawn. confirmed_activation18 omits shield; generic nonordinary observe may finish on action + elapsed. Input release stamp lacks complete aim owner/position identity; generic normal aim/place only excludes native instant branch; manual instant must not be attributed to automation. settle_before_yield18 also omits exact shield placement.

**Required implementation.** Extend F03 exact selected item/ability, current aim and committed position/rotation, fixed release/handler identity, native actual placement + same pool payment (or authenticated native free cost), independent native return/terminal and field life. Use current action _placed_unit only while exact running owner verified; use existing current force_field_system owner lookup or existing native observation for correlated new field/proc, never treat any old owned field as new. Do not retain native refs across callbacks. Preserve and extend C01-HOLD only for demonstrated same-owner false F-hold cancellation; existing grenade_cancel25 for aim/rejected release, no competing input writer. F01 compare existing finite field and prospective protection before press/release, distinguish wall plane from sphere/ally benefit; retain native checks and no speculative protection.

**Penance.** Policy:206 already includes this identity. PsykerForceFieldUnitHealthExtension.send_stat_data records hook_psyker_shield_damage_taken with actual total; native stat_definitions:5912, not placement count. Keep actual field effect/terminal separate.

**Acceptance.** fg18_full_psyker_combat_ability_psyker_force_field; MISSING_EXACT_REGISTRATION. Exact selected identity/item and shape, normal F aim/hold and legal release, native instant branch as manual non-attributed route, position/rotation and camera, rejected placement no payment/success, exact spawn and own debit/proc, previous slot/manual takeover, expiry/destruction and actual damage/ally effect; wrong field owner/old field and stale action rejected.

**Evidence boundary.** Exact-candidate native/live server effect, damage/progress and interrupted/expired results; no runtime claim from static source.

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua:27-43` - exact selected shield ability.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/psyker_talents.lua:148-152` - selected shield talent mapping.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_abilities/psyker_force_field.lua:3-9` - generator wall, rotation allowed.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/force_field_weapon_template_generator.lua:9-121,122-206,207-301` - ordered aim, rotation, cancel, place, cloned instant place, unwield.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_place_force_field.lua:10-88` - _calculate_placement_data, _place_unit, finish.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/force_field/force_field_system.lua:88-143` - on_remove_extension, get_extensions_by_owner_unit.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/force_field/psyker_force_field_unit_extension.lua:29-143,187-209,318-334,362-450` - init shape/duration/owner, lifetime, remaining_life, enter/exit/death.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/health/psyker_force_field_unit_health_extension.lua:90-110` - send_stat_data.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_psyker.lua:267-281` - protectorate wall/sphere duration/cost/health.
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:5900-5930` - Psyker shield damage statistic.

Production references (shared chain in section 2 also applies where relevant):
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:698-742,1981-1994,2244-2266` - dome_live_opportunity135, wall_opportunity, item-wield, observe.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:3355-3403,3431-3515,4340-4343,4427-4468,4572-4582` - fresh_shield_action18, shield_aim_owned18, shield_placement18, shield_release_observed18, grenade_cancel25, parse.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesInputRuntime.lua:147-205,236-246` - exact aim release, commit stamp.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:200-239,241-265,670-681` - penance_links, penance_candidate, penance_focus_wanted.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua:200-303,409-503` - native stat/buff mapping, pending attempts, progress readback.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua:400-461,530-560,615-670,1036-1041,1187-1295` - talent applicability and mission restrictions.

### 3.9 `psyker_force_field_improved`

Original CSV record 162; FG_HISTORICAL; previous status `SOURCE_INVESTIGATION_INCOMPLETE`; disposition `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `F03-SETTLE`, `F01-ECONOMY`, `C01-HOLD`, `C02-CONTEXT`, `N01-PENANCE`, `A03-FG`.

**Native definition and generated/inherited behavior.** Improved wall uses same psyker_shield item and rotatable wall generator; cooldown_reduced and base cooldown both 40 in pinned settings, do not invent shorter numerical cooldown. All combat ability charge pool with live extra-charge modifier and 1/s regen; generated F hold aim, false hold placement, RMB cancel, previous slot return, native instant aim/place clones. Normal placement .05 trigger/.6 total at native time scale, actual spend and spawn in _place_unit; finish proc carries unit, position/rotation and charges. Shape/duration/owner/current native health govern field survival, damage stat and ally protection. No field exists on equip alone.

**Current supported production behavior.** Existing exact owned aim start/context, native can_place and legal place input, forbidden-zone gates, wall direction/plane or dome pressure, bounded hold/restore and native RMB cancel; preserve normal and manual placement. _placed_unit is stronger than action name and already used in normal release observation.

**Confirmed gap.** wall_opportunity only tests infinite-plane side and shooter counts; does not price current owned valid wall remaining_life and actual finite native width/placement/ally coverage; redundant placements possible. shield_release_observed18 returns true on _placed_unit without own debit, or action seen + debit without actual spawn. confirmed_activation18 omits shield; generic nonordinary observe may finish on action + elapsed. Input release stamp lacks complete aim owner/position identity; generic normal aim/place only excludes native instant branch; manual instant must not be attributed to automation. settle_before_yield18 also omits exact shield placement.

**Required implementation.** Extend F03 exact selected item/ability, current aim and committed position/rotation, fixed release/handler identity, native actual placement + same pool payment (or authenticated native free cost), independent native return/terminal and field life. Use current action _placed_unit only while exact running owner verified; use existing current force_field_system owner lookup or existing native observation for correlated new field/proc, never treat any old owned field as new. Do not retain native refs across callbacks. Preserve and extend C01-HOLD only for demonstrated same-owner false F-hold cancellation; existing grenade_cancel25 for aim/rejected release, no competing input writer. F01 compare existing finite field and prospective protection before press/release, distinguish wall plane from sphere/ally benefit; retain native checks and no speculative protection.

**Penance.** Policy:206 lacks psyker_force_field_improved while existing native shared wall counted damage is the same owner stat; add improved exact ID after confirming active Advisor applicability. PsykerForceFieldUnitHealthExtension.send_stat_data records hook_psyker_shield_damage_taken with actual total; native stat_definitions:5912, not placement count. Keep actual field effect/terminal separate.

**Acceptance.** fg18_full_psyker_combat_ability_psyker_force_field_improved; MISSING_EXACT_REGISTRATION. Exact selected identity/item and shape, normal F aim/hold and legal release, native instant branch as manual non-attributed route, position/rotation and camera, rejected placement no payment/success, exact spawn and own debit/proc, previous slot/manual takeover, expiry/destruction and actual damage/ally effect; wrong field owner/old field and stale action rejected.

**Evidence boundary.** Exact-candidate native/live server effect, damage/progress and interrupted/expired results; no runtime claim from static source.

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua:44-60` - exact selected shield ability.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/psyker_talents.lua:1926-1926` - selected shield talent mapping.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_abilities/psyker_force_field.lua:3-9` - generator wall, rotation allowed.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/force_field_weapon_template_generator.lua:9-121,122-206,207-301` - ordered aim, rotation, cancel, place, cloned instant place, unwield.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_place_force_field.lua:10-88` - _calculate_placement_data, _place_unit, finish.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/force_field/force_field_system.lua:88-143` - on_remove_extension, get_extensions_by_owner_unit.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/force_field/psyker_force_field_unit_extension.lua:29-143,187-209,318-334,362-450` - init shape/duration/owner, lifetime, remaining_life, enter/exit/death.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/health/psyker_force_field_unit_health_extension.lua:90-110` - send_stat_data.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_psyker.lua:267-281` - protectorate wall/sphere duration/cost/health.
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:5900-5930` - Psyker shield damage statistic.

Production references (shared chain in section 2 also applies where relevant):
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:698-742,1981-1994,2244-2266` - dome_live_opportunity135, wall_opportunity, item-wield, observe.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:3355-3403,3431-3515,4340-4343,4427-4468,4572-4582` - fresh_shield_action18, shield_aim_owned18, shield_placement18, shield_release_observed18, grenade_cancel25, parse.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesInputRuntime.lua:147-205,236-246` - exact aim release, commit stamp.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:200-239,241-265,670-681` - penance_links, penance_candidate, penance_focus_wanted.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua:200-303,409-503` - native stat/buff mapping, pending attempts, progress readback.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua:400-461,530-560,615-670,1036-1041,1187-1295` - talent applicability and mission restrictions.

### 3.10 `psyker_force_field_dome`

Original CSV record 163; FG_HISTORICAL; previous status `SOURCE_INVESTIGATION_INCOMPLETE`; disposition `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `F03-SETTLE`, `F01-ECONOMY`, `C01-HOLD`, `C02-CONTEXT`, `N01-PENANCE`, `A03-FG`.

**Native definition and generated/inherited behavior.** Dome uses separate item psyker_shield_dome and sphere functional/visual unit, no rotation; 60 cost, 25 s native duration, owner sphere rule and conditional ally in-field/end buff. All combat ability charge pool with live extra-charge modifier and 1/s regen; generated F hold aim, false hold placement, RMB cancel, previous slot return, native instant aim/place clones. Normal placement .05 trigger/.6 total at native time scale, actual spend and spawn in _place_unit; finish proc carries unit, position/rotation and charges. Shape/duration/owner/current native health govern field survival, damage stat and ally protection. No field exists on equip alone.

**Current supported production behavior.** Existing exact owned aim start/context, native can_place and legal place input, forbidden-zone gates, wall direction/plane or dome pressure, bounded hold/restore and native RMB cancel; preserve normal and manual placement. _placed_unit is stronger than action name and already used in normal release observation.

**Confirmed gap.** Dome candidate and later live gate can disagree and lacks current owned sphere coverage/life and actual ally buff opportunity. shield_release_observed18 returns true on _placed_unit without own debit, or action seen + debit without actual spawn. confirmed_activation18 omits shield; generic nonordinary observe may finish on action + elapsed. Input release stamp lacks complete aim owner/position identity; generic normal aim/place only excludes native instant branch; manual instant must not be attributed to automation. settle_before_yield18 also omits exact shield placement.

**Required implementation.** Extend F03 exact selected item/ability, current aim and committed position/rotation, fixed release/handler identity, native actual placement + same pool payment (or authenticated native free cost), independent native return/terminal and field life. Use current action _placed_unit only while exact running owner verified; use existing current force_field_system owner lookup or existing native observation for correlated new field/proc, never treat any old owned field as new. Do not retain native refs across callbacks. Preserve and extend C01-HOLD only for demonstrated same-owner false F-hold cancellation; existing grenade_cancel25 for aim/rejected release, no competing input writer. F01 compare existing finite field and prospective protection before press/release, distinguish wall plane from sphere/ally benefit; retain native checks and no speculative protection.

**Penance.** Policy:206 already includes this identity. PsykerForceFieldUnitHealthExtension.send_stat_data records hook_psyker_shield_damage_taken with actual total; native stat_definitions:5912, not placement count. Keep actual field effect/terminal separate.

**Acceptance.** fg18_full_psyker_combat_ability_psyker_force_field_dome; MISSING_EXACT_REGISTRATION. Exact selected identity/item and shape, normal F aim/hold and legal release, native instant branch as manual non-attributed route, position/rotation and camera, rejected placement no payment/success, exact spawn and own debit/proc, previous slot/manual takeover, expiry/destruction and actual damage/ally effect; wrong field owner/old field and stale action rejected.

**Evidence boundary.** Exact-candidate native/live server effect, damage/progress and interrupted/expired results; no runtime claim from static source.

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua:61-77` - exact selected shield ability.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/psyker_talents.lua:1950-1950` - selected shield talent mapping.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/force_field_weapon_template_generator.lua:9-121,122-206,207-301` - ordered aim, rotation, cancel, place, cloned instant place, unwield.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_place_force_field.lua:10-88` - _calculate_placement_data, _place_unit, finish.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/force_field/force_field_system.lua:88-143` - on_remove_extension, get_extensions_by_owner_unit.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/force_field/psyker_force_field_unit_extension.lua:29-143,187-209,318-334,362-450` - init shape/duration/owner, lifetime, remaining_life, enter/exit/death.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/health/psyker_force_field_unit_health_extension.lua:90-110` - send_stat_data.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_psyker.lua:267-281` - protectorate wall/sphere duration/cost/health.
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:5900-5930` - Psyker shield damage statistic.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_abilities/psyker_force_field_dome.lua:3-9` - generator sphere, rotation disabled.

Production references (shared chain in section 2 also applies where relevant):
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:698-742,1981-1994,2244-2266` - dome_live_opportunity135, wall_opportunity, item-wield, observe.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:3355-3403,3431-3515,4340-4343,4427-4468,4572-4582` - fresh_shield_action18, shield_aim_owned18, shield_placement18, shield_release_observed18, grenade_cancel25, parse.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesInputRuntime.lua:147-205,236-246` - exact aim release, commit stamp.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:200-239,241-265,670-681` - penance_links, penance_candidate, penance_focus_wanted.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua:200-303,409-503` - native stat/buff mapping, pending attempts, progress readback.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua:400-461,530-560,615-670,1036-1041,1187-1295` - talent applicability and mission restrictions.

### 3.11 `ogryn_ranged_stance`

Original CSV record 170; FG_HISTORICAL; previous status `SOURCE_INVESTIGATION_INCOMPLETE`; disposition `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `F03-SETTLE`, `F01-ECONOMY`, `R01-NATIVE-RECEIPT`, `N01-PENANCE`, `A03-FG`.

**Native definition and generated/inherited behavior.** Gunlugger native one 60-cost regenerating combat charge, 12 s barrage, ranged weapon requirement. F stance_pressed, action_stance_change total_time=0, payment at finish, native auto-wield secondary, stop_current_action, reload_secondary; native reserve transfer or special ogryn_free_reload_after_ability with exact buff, reload reset. Buff attack speed +.25, reload +.65, on_ammo_consumed and ammo-return at end, conditional incendiary/rending/movement/toughness talents and 25-kill native end stat. No assumption one emission equals one ammo.

**Current supported production behavior.** Current native preflight, live ranged slot, verified LOS/real threat window, native resource/active observation and manual priority. Existing native fire controller must continue current configuration, not manufacture extra edges.

**Confirmed gap.** nonveteran_stance_window14614:379-384 rejects empty clip and all busy/reload regardless of actual reload benefit. Native can refill empty clip from reserve or exact free-reload talent. Zero-time finish-paid action excluded from applied witness (requires at-start pay); terminal + debit does not prove actual buff/native reload. No useful-window comparison of current weapon cadence, actual ammo and remaining barrage.

**Required implementation.** Extend F01 to derive verified post-native reload availability from existing ammo snapshot, native template flags, exact live free reload buff. Only permit if actual native preflight and manual-safe window; preserve weapon/defense ownership. Use current fire configuration/time-to-use and 12 s native duration; no universal clip floor. F03 observe zero-time action, selected buff, finish payment, actual ammo change and independent effect exit; R01-NATIVE-RECEIPT continues to own native fire facts, no second ammo ledger.

**Penance.** Policy:214 and Advisor:226; native hook_ogryn_barrage_end, stat_definitions:6076,6376 and native buff 1934+; observe actual qualifying kills/end, no success from activation.

**Acceptance.** fg18_full_ogryn_combat_ability_ogryn_ranged_stance; MISSING_EXACT_REGISTRATION. Zero-time native action, finish debit and fresh barrage buff; empty clip+reserve, no reserve/no free buff, exact free buff; interruption/reload and physical fire/ADS, on_ammo_consumed/returned ammo independent of attack cardinality; actual native barrage end and qualifying kills.

**Evidence boundary.** Exact-candidate native/live server effect, damage/progress and interrupted/expired results; no runtime claim from static source.

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua:93-110` - exact registered ability and inherited fields.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/ogryn_talents.lua:338-355` - native talent player_ability mapping and variant rules.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/ogryn_gunlugger_stance.lua:5-51` - action inputs/hierarchy and native action settings.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/ogryn_buff_templates.lua:1853-1934,2305-2340` - selected buff start/proc/update/stop and variant.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_ogryn.lua:195-202` - native duration/cost/effect settings.

Production references (shared chain in section 2 also applies where relevant):
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:370-429,1231-1238` - nonveteran_stance_window14614, candidate.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:783-789,4524-4529` - ammo forecast, press recheck.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:200-239,241-265,670-681` - penance_links, penance_candidate, penance_focus_wanted.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua:200-303,409-503` - native stat/buff mapping, pending attempts, progress readback.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua:400-461,530-560,615-670,1036-1041,1187-1295` - talent applicability and mission restrictions.

### 3.12 `broker_ability_focus`

Original CSV record 171; FG_HISTORICAL; previous status `SOURCE_INVESTIGATION_INCOMPLETE`; disposition `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `F03-SETTLE`, `F01-ECONOMY`, `R01-NATIVE-RECEIPT`, `N01-PENANCE`, `A03-FG`.

**Native definition and generated/inherited behavior.** Base ability selects broker_focus_stance; no assumption of improved talent. 45-cost one combat charge, regen paused until exact buff gone. F stance change 1 s, at-start payment, native secondary wield/stop_current_action, full toughness, weapon actions not blocked. Native buff start moves clip to reserve, enables free_ammunition_transfer and sets clip to max, even with no reserve. Native on_reload; base 10 s, extension/cooldown/rending/noclip/outline interactions from actual talents. Native stop disables free transfer, restores clip from reserve, retires outlines. No synthetic reserve credit.

**Current supported production behavior.** Native readiness, physical ADS and real visible target window already supported. active_cast_buff18 uses exact tweak name. Existing native damage receipt and input writer retained; native buff changes ammo, not a shot emission.

**Confirmed gap.** Common nonveteran gate at 379-384 requires clip>=1 and rejects reloading. Focus native free-ammo buff permits genuinely useful empty-clip activation (even with no reserve); generic clip heuristic is concretely wrong. Shared ordinary terminal/debit can acknowledge without fresh exact buff. Current scoring does not account for native full toughness, ranged dodge protection and actual 10 s/conditional extension, ammo changes not native shots.

**Required implementation.** Extend F01 with distinct exact Focus native activation payload: known compatible secondary, current actual ammo template/capacity, potential full clip/free transfer and toughness/defense benefit; validate native admission at press, retain actual useful visible shooting window and manual/guard veto, no assumed free mode on non-Focus. F03 match exact fresh selected buff, own payment and separate native reload/active/exit. Extend R01-NATIVE-RECEIPT to exclude Focus start/reload/stop ammo transfer and refunds from shot counts.

**Penance.** Policy:220-221 and Advisor:222-223 link Focus kill/dodge objectives; native stat_definitions:7133-7171 actual keyword-qualified kills/dodges. Do not equate suppression immunity or count_as_dodge_vs_ranged with an actual recorded dodge.

**Acceptance.** fg18_full_broker_combat_ability_broker_ability_focus; MISSING_EXACT_REGISTRATION. Exact selected base/improved buff, actual at-start payment, empty clip/reserve=0 native fill and native free transfer; physical/manual activation not auto-owned; actual native shots, talent-conditioned extension/rending/dodge and stop/restore; no duplicate debit from ammo changes; wrong improved buff fails.

**Evidence boundary.** Exact-candidate native/live server effect, damage/progress and interrupted/expired results; no runtime claim from static source.

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua:7-36` - exact registered ability and inherited fields.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/broker_talents.lua:101-101` - native talent player_ability mapping and variant rules.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/broker_focus.lua:5-51` - action inputs/hierarchy and native action settings.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/broker_buff_templates.lua:319-465` - selected buff start/proc/update/stop and variant.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_broker.lua:119-141` - native duration/cost/effect settings.

Production references (shared chain in section 2 also applies where relevant):
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:370-429,1231-1238` - nonveteran_stance_window14614, candidate.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:420-439,783-789,4524-4529` - live buff, ammo read, native recheck.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:200-239,241-265,670-681` - penance_links, penance_candidate, penance_focus_wanted.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua:200-303,409-503` - native stat/buff mapping, pending attempts, progress readback.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua:400-461,530-560,615-670,1036-1041,1187-1295` - talent applicability and mission restrictions.

### 3.13 `broker_ability_focus_improved`

Original CSV record 172; FG_HISTORICAL; previous status `SOURCE_INVESTIGATION_INCOMPLETE`; disposition `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `F03-SETTLE`, `F01-ECONOMY`, `R01-NATIVE-RECEIPT`, `N01-PENANCE`, `A03-FG`.

**Native definition and generated/inherited behavior.** Improved ability selects broker_focus_stance_improved, clone of base with icon change, live broker_focus_improved rule adds conditional outline/extension effects. 45-cost one combat charge, regen paused until exact buff gone. F stance change 1 s, at-start payment, native secondary wield/stop_current_action, full toughness, weapon actions not blocked. Native buff start moves clip to reserve, enables free_ammunition_transfer and sets clip to max, even with no reserve. Native on_reload; base 10 s, extension/cooldown/rending/noclip/outline interactions from actual talents. Native stop disables free transfer, restores clip from reserve, retires outlines. No synthetic reserve credit.

**Current supported production behavior.** Native readiness, physical ADS and real visible target window already supported. active_cast_buff18 uses exact tweak name. Existing native damage receipt and input writer retained; native buff changes ammo, not a shot emission.

**Confirmed gap.** Common nonveteran gate at 379-384 requires clip>=1 and rejects reloading. Focus native free-ammo buff permits genuinely useful empty-clip activation (even with no reserve); generic clip heuristic is concretely wrong. Shared ordinary terminal/debit can acknowledge without fresh exact buff. Current scoring does not account for native full toughness, ranged dodge protection and actual 10 s/conditional extension, ammo changes not native shots.

**Required implementation.** Extend F01 with distinct exact Focus native activation payload: known compatible secondary, current actual ammo template/capacity, potential full clip/free transfer and toughness/defense benefit; validate native admission at press, retain actual useful visible shooting window and manual/guard veto, no assumed free mode on non-Focus. F03 match exact fresh selected buff, own payment and separate native reload/active/exit. Extend R01-NATIVE-RECEIPT to exclude Focus start/reload/stop ammo transfer and refunds from shot counts.

**Penance.** Policy:220-221 and Advisor:222-223 link Focus kill/dodge objectives; native stat_definitions:7133-7171 actual keyword-qualified kills/dodges. Do not equate suppression immunity or count_as_dodge_vs_ranged with an actual recorded dodge.

**Acceptance.** fg18_full_broker_combat_ability_broker_ability_focus_improved; MISSING_EXACT_REGISTRATION. Exact selected base/improved buff, actual at-start payment, empty clip/reserve=0 native fill and native free transfer; physical/manual activation not auto-owned; actual native shots, talent-conditioned extension/rending/dodge and stop/restore; no duplicate debit from ammo changes; wrong improved buff fails.

**Evidence boundary.** Exact-candidate native/live server effect, damage/progress and interrupted/expired results; no runtime claim from static source.

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua:37-66` - exact registered ability and inherited fields.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/broker_talents.lua:141-141` - native talent player_ability mapping and variant rules.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/broker_focus.lua:5-51` - action inputs/hierarchy and native action settings.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/broker_buff_templates.lua:319-465` - selected buff start/proc/update/stop and variant.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_broker.lua:119-141` - native duration/cost/effect settings.

Production references (shared chain in section 2 also applies where relevant):
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:370-429,1231-1238` - nonveteran_stance_window14614, candidate.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:420-439,783-789,4524-4529` - live buff, ammo read, native recheck.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:200-239,241-265,670-681` - penance_links, penance_candidate, penance_focus_wanted.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua:200-303,409-503` - native stat/buff mapping, pending attempts, progress readback.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua:400-461,530-560,615-670,1036-1041,1187-1295` - talent applicability and mission restrictions.

### 3.14 `broker_ability_punk_rage`

Original CSV record 173; FG_HISTORICAL; previous status `SOURCE_INVESTIGATION_INCOMPLETE`; disposition `CONFIRMED_PRODUCTION_CHANGE_REQUIRED`. Units: `F03-SETTLE`, `F01-ECONOMY`, `N01-PENANCE`, `C01-HOLD`, `C02-CONTEXT`, `A03-FG`.

**Native definition and generated/inherited behavior.** Punk Rage exact melee-required ability, one 30-cost combat charge with regen paused while broker_punk_rage_stance exists. F stance change 1 s, at-start payment, native primary wield, no weapon blocking, full toughness. Native buff 10 s base, melee power/attack speed/damage reduction; native melee hits extend actual buff duration subject to caps/talents, conditional rending/cleave/improved shout; stop removes owned buff IDs and records native exit duration if not destroyed; use_exhaust=false in pinned base settings (do not assume exhaustion always applies).

**Current supported production behavior.** Existing action and buff observation, nearby elite/boss/multi-target policy and active gate. Existing native action terminal OR effect applied + resource settlement and diagnostics; current finish explicitly refuses to equate activation with tactical success.

**Confirmed gap.** Policy:1319 rejects low toughness even though native F replenishes toughness and applies damage reduction; generic proactive fallback is separate and can disagree, no exact current melee effect window. ordinary_native_started24 and settle_before_yield18 allow terminal without actual buff, rely on generic pool decrease, and can miss the fresh buff after ownership retirement; no separate native exit association. Historical starts without completed transactions do not establish which failure occurred. Native buff has max_stacks=1 so buff_start_time API is valid here: do not claim missing method caused the log.

**Required implementation.** Extend F01 rage-specific comparison using current legal melee plan, exact native effect and current recoverable toughness, protection/physical gates; do not add a universal low-health exception. Recheck before first edge. F03 bind exact own input, selected buff instance and cost at start, acknowledge applied buff/payment independently of 1 s animation; retain effect-only scalar lifecycle until observed exit/interruption; never hold F for duration. finish and reach counters distinguish accepted activation, active effect, native terminal, unknown or canceled. N01 native exit duration readback separate from start and melee hit evidence.

**Penance.** Policy:224-225 and Advisor:224-225 link damage/time. Native stat_definitions:7172-7205 uses keyword-qualified actual melee damage and hook_broker_exited_punk_rage duration. Keep exact exit evidence, not timer or projected extension.

**Acceptance.** fg18_full_broker_combat_ability_broker_ability_punk_rage; MISSING_EXACT_REGISTRATION. Native F action and own payment, applied buff before action finish, manual/rejected/late buffer edge, exact melee continuation, low toughness with legal window, hit extension cap/talents and stop/exit; interruption, death/extension_destroyed, native exit stat; no inferred completed transaction from console start.

**Evidence boundary.** Exact-candidate native/live server effect, damage/progress and interrupted/expired results; no runtime claim from static source.

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua:67-97` - exact registered ability and inherited fields.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/broker_talents.lua:328-328` - native talent player_ability mapping and variant rules.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/broker_punk_rage.lua:5-51` - action inputs/hierarchy and native action settings.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/broker_buff_templates.lua:559-746` - selected buff start/proc/update/stop and variant.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_broker.lua:142-169` - native duration/cost/effect settings.

Production references (shared chain in section 2 also applies where relevant):
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:1316-1321,1516-1519` - candidate rage.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesResource.lua:132-133` - assess stance/rage.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua:420-439,2774-2816,2940-2954,2961-3025,4464-4468` - buff observation, ordinary settle and finish metrics.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:200-239,241-265,670-681` - penance_links, penance_candidate, penance_focus_wanted.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua:200-303,409-503` - native stat/buff mapping, pending attempts, progress readback.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua:400-461,530-560,615-670,1036-1041,1187-1295` - talent applicability and mission restrictions.

### 3.15 `cryptic_servo_skull_order`

Original CSV record 197; FG_DELEGATED; previous status `SOURCE_INVESTIGATION_INCOMPLETE`; disposition `SOURCE_INVESTIGATION_INCOMPLETE`. Units: `F04-BASE-SKULL`, `FG01-SKULL-ORDER`, `N01-PENANCE`, `C01-HOLD`, `C02-CONTEXT`, `S03-BUDGET`, `A03-FG`.

**Native definition and generated/inherited behavior.** Assigned upgraded G identity uses limited charges (base 3, live extra-charge modifier), not the separate regenerating base order. Talent-selected G aim/release routes only Medicae or Purgator; target finder prioritizes legal inject target then valid flame ground; LMB native cone/circle toggle, RMB cancel. Native start_order_ability validates actual skull and target/state; Medicae requires live unassisted eligible ally, excludes ledge, spends own G charge; native BT performs rescue/inject and finish success flag, refunds on failure. Purgator validates charges/following/ground, server sets destination/state, actual charge except exact no-charge keyword (native validator still requires nominal available charge), native cone/circle dispatch and unique hit reports; finish clears move and returns following, not proof of hit. Shooting and hacking are separate double-tag/native companion routes: native hack validates interactee/minigame, starts state, BT completion emits native hook; shooting tag selects current target and may consume combat pool percentage via improved branch, independent of G; native finish/cancel/replacement callbacks clear applicable target/state. Do not charge a tag against G or equate returning following with success.

**Current supported production behavior.** SmartPetCommander owns actual input and command, not SmartAbilities. _think samples current companion; _auto_heal_tick and _auto_flame_tick use live validators, actual aim/LOS, native mode and reserve, SmartDefense gate; hold writer verifies manual priority, native cancel wrapper and view restore. _auto_hack_send validates own/contextual tag and respects teammate tag, state reservation serializes flame; emergency Medicae priority. _process_own_tags acknowledges local tag appearance only; existing damage report consumer and native stats readback stay separate. Do not replace these policies.

**Confirmed gap.** ViewAndTagging:176-188 and 294-302 drop stage/target after synthetic G release; no surviving exact command receipt ties actual native action/debit or free cost, companion transition and terminal/refund to this request. DONE on inject/flame state while hold (190-193,304-308) is not native completion. Tag acknowledgment at 473-480 matches target but no exact new tag template/id/generation; manual/ordinary tag can satisfy pending. Hacking state confirmation at HoundSkullState:387-395 is start, not BT completion; current penance predicate has no direct caller for these objectives. No claim current logging counts actual success; missing exact settlement is demonstrated. Separate previously confirmed base-skull/Doctrine/Whistle/discharge contracts retained.

**Required implementation.** Extend F04-BASE-SKULL shared receipt mechanics without changing base identity semantics; implement upgraded mode-specific post-release observer in existing SmartPet owners (FG01-SKULL-ORDER). Capture local player/skull generation, exact ability/template/action/input, mode, scalar target identity or boxed ground, actual pre-edge resource pool and native free-charge qualifier; release input ownership immediately but retain bounded observation. Match actual admission/debit/free branch, native companion state and actual native terminal/refund; unknown on client if result cannot be correlated. Tag paths use exact newly created own companion tag ID/template/generation + native target/state; hack BT completion/minigame or exact native stat; no new writer/hook if existing callback/event bus can supply. N01 connect current predicate and native eligibility/progress to attempts, preserve ordinary useful casts; no unsafe larger pack demand. Retire on player/companion replacement, death, disable/unload, clock/context, manual replacement; late callbacks ignore retired tickets.

**Penance.** Native Medicae hook_cryptic_servo_skull_medicae_helps_ally -> hogtied/knocked_down/netted exact states (stat_definitions:7489-7516); actual hacking completed hook -> cm_habs/cm_raid/lm_cooling/op_train or expedition flags (7518-7565); Purgator flame start clears counter and unique_minion_hit increments (7566-7582), despite kills name. Existing applicability:640-641,1036-1041 and _penance_target_active; wire to exact eligible command and actual progress, not tag/hold/target count. Keep ordinary combat useful independent of objective.

**Acceptance.** fg18_delegated_cryptic_grenade_ability_cryptic_servo_skull_order; MISSING_EXACT_DELEGATED_ROUTE. Separate delegated case: exact finite G identity vs base/inactive, both talent routes and priority, legal G hold/release and native RMB cancel, physical G and mode LMB takeover, own charge/free branch, exact companion and target/position, Medicae success/failure/refund, flame cone/circle actual start and unique hits/terminal, tag ordinary/improved combat resource, hack exact interactee completion/cancel/replacement, manual/other-player tag cannot confirm, late context/owner invalidation. Do not add to 56 historical.

**Evidence boundary.** Actual native server BT outcome, refund and replicated state/stat may not be independently correlated on a client; report UNKNOWN, require same-build server/live witness. No synthetic stat write.

**Incomplete source investigation (not externally blocked).** Full callback-by-callback proof of every SmartPet replacement/late-response branch is not complete: SmartPetHoundSkullState.lua:410-465 and 501+ external forced exact-target bridge; SmartPetPhysicalInput.lua:487-643 and SmartPetLifecycle.lua:284-557 cross-generation cancellation/retirement branches were inspected in selected paths, not exhaustively reconciled with all native tag cancel/replacement branches in companion_servo_skull_ability.lua:423-581 and cryptic_double_tag_templates.lua. Confirmed release/receipt defects above are implementation-ready independently. This is a static audit omission, not an external blocker.

Native references:
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/cryptic_abilities.lua:15-69` - finite assigned order vs regenerating base route.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/cryptic_talents.lua:650-779` - inactive improved base, flame/inject selected ability modifiers.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_servo_skull_order.lua:11-95` - G aim, release action, RMB cancel, LMB aim mode.
- `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/companion/companion_servo_skull_ability.lua:39-93,144-173,198-227,229-303,305-421,423-490,492-581` - start_order_ability, validators, mode toggle, start/finish flame, inject, hack, shooting.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/smart_tag/double_tag/cryptic_double_tag_templates.lua:30-55,102-129` - native tag callback dispatch.
- `native_source/Darktide-Source-Code-1.13.4/scripts/settings/breed/breed_actions/companion/companion_servo_skull_actions.lua:65-115` - flame, inject_ally, hack_decode native BT action callbacks.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/behavior/nodes/actions/bt_inject_syringe.lua:150-225` - leave(success), _apply_syringe, _revive_ally_if_needed.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/behavior/nodes/actions/bt_hack_decode_action.lua:105-175` - native minigame completion and leave.
- `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/behavior/nodes/actions/bt_shoot_flames_action.lua:79-94,200-218` - native action-enter and unique-minion-hit stat.
- `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua:7489-7582` - exact Medicae states, mission flags, expedition and unique-hit counter.

Production references (shared chain in section 2 also applies where relevant):
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetPhysicalInput.lua:120-205,267-354,386-436,487-532,621-643` - _think, manual verdict/target, physical sampling, manual wield cancellation.
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetViewAndTagging.lua:135-201,206-315,458-518,540-809,846-992` - input hook hold/release, tag confirmation, heal/flame aim.
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetMedicaeTransactions.lua:261-282,335-520,521-682` - _heal_auto_cancel, _heal_auto_candidate, _auto_heal_tick, camera restoration, _flame_auto_cancel.
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetPurgatorTransactions.lua:94-134,391-425,663-710,711-998` - mode, final reserve, shortlist, aim, _auto_flame_tick.
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetHoundSkullState.lua:270-410,465-499` - _auto_hack_existing_status, _auto_hack_send, _auto_hack_tick, player override.
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetOrdersAndDetonation.lua:48-100,176-248` - _refresh_build_profile, _auto_tick.
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetOrderReliability.lua:128-238` - native cancel hold, cancel generation, release readiness.
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetLifecycle.lua:27-49,212-263,284-405,472-557` - camera callbacks, damage observer, game state/disable/unload.
- `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetConfigAndContext.lua:34-42,379-453,520-530,619-646,687-744,881-934` - penance predicate, retained state, clock reset, tag correlation, skill traces.
- `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua:200-239,241-265,670-681` - penance_links, penance_candidate, penance_focus_wanted.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua:200-303,409-503` - native stat/buff mapping, pending attempts, progress readback.
- `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua:400-461,530-560,615-670,1036-1041,1187-1295` - talent applicability and mission restrictions.

## 4. Implementation-ready unit changes

All changes are additive to prior FINAL/RANGED unit contracts. Existing exact IDs are retained, and new `FG01-SKULL-ORDER` is a scoped addition to the current SmartPet owner. Priority and dependencies remain explicit. F01 production additions supersede the prior review-only status only for confirmed specific mismatches. Latest repository precheck mandatory.

### F03-SETTLE - Exact ordinary buff and native field placement settlement (P2, EXTEND)

At-start/finish ordinary routes share a coarse terminal OR applied predicate; field excluded from applied; nonstacking buff_start_time cannot recover external field onset; shield _placed_unit without debit or action+debit without spawn; ordinary/placement settlement not consistently represented in early yield. Native effect duration is not animation duration. Historical Punk Rage symptom is not causal proof.

**Required changes**
1. At capture_native24 (2743-2773), bind scalar owner/unit signature, handler lane, native template + ordered legal action/input, context/start, fixed clock and actual committed pool/charge/resource baseline; record before-buff instance IDs from current buff extension. Extend abilities (458-557)/active_cast_buff18 (420-439) to return exact selected buff name + current instance ID/start/duration from native buffs() when stacking helper is insufficient; only current owner. Keep Boolean active for compatibility. No cached native object, no invented native APIs.
2. ordinary_native_started24 (2774-2816): retain generation/time checks and real action context. Separate started, payment point, qualifying applied, native action terminal; use exact action settings kind + selected template/talent, not elapsed animation or any nearby buff. Cryptic activate_force_shield requires fresh owned field/buff; Zealot/Ogryn finish-paid may observe application before payment, then join actual native finish cost. Veteran proc master or invis, Scrier, Focus and Rage match actual selected buff instance. Native free_ability_use or applicable exact native zero cost must be witnessed, never assume every debit is nonzero. Any unrelated pool change alone insufficient; latch only same-generation native payment evidence. Preserve dedicated stronger existing throw/quick/syringe/drone/stimm and all prior Smite/Missile requirements.
3. For Psyker item: fresh_shield_action18/shield_aim_owned18/shield_placement18 (3355-3384) keep native aim/can_place/geometry. InputRuntime:147-205,236-246 stamp exact owned normal release including current position/rotation and slot/template/handler/aim start/context; retain committed aim owner. shield_release_observed18:3385-3403 require actual _placed_unit or exact correlated current owner new native entity/proc PLUS same committed pool debit/free native contract. Do not count place action plus generic spend, old overlapping field, manual instant placement, or delay. Use native force_field_system current registration only; scalar identity if stable. Track native unwield/previous-slot terminal separately. Preserve generated instant branch as manual unless exact owner established.
4. In _sa_parse_input:4419-4479, set route-specific applied/dispatch/terminal/paid facts; no generic ordinary terminal as effect. Feed same witness through settle_before_yield18:2940-2954 and Policy.settle_native_activation18:1860-1866. In Policy.step:2246-2266 set needs_receipt for shield; never complete from generic elapsed time. Close local input transaction when exact applied/dispatch + matching payment proved; separate effect lifecycle (bounded scalar observation per active ID/owner, not input hold) for expiration/interruption/native effect. Timeout means UNKNOWN, not success or automatic retry before native admission known.
5. In finish (2961-3025) retain transaction finish/reach metrics and learning distinction; emit separate application/payment/terminal/canceled/unknown facts, do not convert active effect into hit/penance. _sa_reset (3172-3201) retires observation roots and generations; late effects cannot revive old ticket. No new competing coordinator.

**Caller changes.** Core parse_input140 existing dispatch unchanged. SmartAbilitiesInputRuntime owns writes; Policy candidate/step and Coordinator early-yield and normal parse consume same receipt. Advisor/Effect existing consumers receive only qualified scalar facts; no new damage/shot observer.

**Invariants.** Requested != admitted != applied/placed != paid != action terminal != effect expiration/hit/progress. Exact owner, generation, pool, action/template/input and effect identity must match. Physical inputs and emergency protection never blocked by observer. No implicit successful cast on false HOLD, time, generic spend or old buff.

**Preserve.** Existing native preflight, active suppression, exact shield aim and cancellation, manual F/G, stronger dedicated route witnesses, RANGED missile/Smite additions and existing bridge telemetry.

**Risks.** Nonstacking effect missed, stack refresh mistaken for new application, double payment, timeout triggers duplicate, server-only entity unavailable on client, blocking defense waiting for effect.

**Completion.** One common route-specific witness used by both normal and early-yield paths; every assigned historical route explicit start/pay/effect contract; no stale references or repeated synthetic input.

**Future independent acceptance.** All 14 historical exact cases in delta; real short zero/.1s action, long field 8/12s, wrong/old buff and manual overlap, payment at both points and exact free path, native placement and interrupted return; same-build server effect separately.

**Dependencies.** C01-HOLD, C02-CONTEXT, F02-ASSAIL.

### F01-ECONOMY - Family-specific economy and commitment recheck (P3, EXTEND)

Native economy exists; confirmed specific missing value: renewable Cryptic G excluded from renewable assessor, empty clip incorrectly vetoes Focus and legitimate native Gunlugger reload, static stance windows ignore native usable time/weapon, shared stealth ignores break cost, Scrier fixed headroom ignores native attack cost/ramp, Rage toughness floor ignores native refill, wall/dome no current field coverage/life, targetless cast opportunity can go stale. No global empirical claim of overconservation.

**Required changes**
1. Change Resource.assess:114-176 only for exact field and specific combat kinds; keep actual renewal/pause/max/charges/cost. Use native effect window and same live snapshot; for Cryptic G allow proven renewable cap/next charge without broadening finite G. No invented capacitance fallback.
2. In base_snapshot:783-789 retain Veteran reload forecast, extend current native ammo/weapon facts with exact Focus free fill and Gunlugger reserve/free reload. In veteran_stance_window14614 and nonveteran_stance_window14614 use verified post-activation ammo and native legal fire-window cost (same selected configuration, actual current setup/cadence, duration). Empty clip alone not reject Focus; Gunlugger needs reserve or actual native free-reload buff. Native action gate must approve any busy/reload replacement. Do not turn native auto-wield permission into synthetic equipment takeover.
3. Stealth: distinguish Veteran 8s rescue/relocation/suppression vs Zealot 3/5s actual melee effect, planned break cost and native event restrictions; only existing scalar plan facts, no automatic movement/interaction. Scrier: replace fixed .58 as sole criterion where native cost/passive headroom model supported; retain conservative fallback and native Peril safety. Rage: compare exact native refill/damage reduction and reachable melee opportunity rather than toughness floor alone. No universal thresholds or buff duration; actual selected talent and available window.
4. wall_opportunity/dome_live_opportunity135: compare current owner field finite width/shape/life and relevant ally/player coverage vs candidate position from current native placement; no duplicate placement solely from counts, no unsafe predicted field. Keep native can_place, forbidden zone and emergency gate. Include improved wall exact identity, not assumed shorter cooldown.
5. In parse:4522-4582 invoke same family-specific opportunity assessment before first committed F/G edge for targetless field/stealth/Scrier/Rage, not merely s.valid. Recheck wall/dome at owned placement; once committed observe/retire, do not retarget/reissue. Pass reusable current valid snapshots and optional budget; no additional scanning loop.

**Caller changes.** Use existing Policy.candidate and Resource.assess/proactive from current coordinator; share scalar weapon/effect data through current Core API, not competing controller. Keep user setting and all manual/defense gates.

**Invariants.** Forecast benefit is not native effect; no resource writes, no universal cooldown or threat count; no press if opportunity lost before commit; keep current real native safety.

**Preserve.** All existing regen, capped/ready credits, native start/parallel, bounded snapshots, Manual F/G and correct emergency gating.

**Risks.** Overuse on trivial targets, overestimating Focus/gunlugger ammo or Scrier headroom, starving emergency, interrupting manual stealth, stale field ownership.

**Completion.** Exact per-family branches documented; shared assessment reused at choice/commit; no generic permissive fallback; missing native forecast remains conservative.

**Future independent acceptance.** Empty clip/native reload and no-benefit negatives; two encounters/cap and paused regen; actual buff duration/talent; stealth safe manual break; Scrier cost and vent; Rage native refill; existing field remaining life and distinct geometry.

**Dependencies.** F02-ASSAIL, F03-SETTLE.

### FG01-SKULL-ORDER - Upgraded Servo Skull command/effect/terminal receipt (P1, ADD)

SmartPetViewAndTagging clears heal/flame stage/target at G false hold; own tag acknowledgment can match a pre-existing/manual target tag; native hacking state is start not completion. No persistent exact observation linking post-release command to payment, actual companion result and retirement.

**Required changes**
1. Extend existing G transaction in SmartPetMedicaeTransactions._auto_heal_tick and SmartPetPurgatorTransactions._auto_flame_tick at press admission; capture current exact owner/skull/mode/ability/pool/template, generation, scalar target or boxed ground and pre-edge debit/expected native free condition. In SmartPetViewAndTagging:138-201,251-315 keep input writer and native cancel, stamp actual owned G edge and release, retire hold immediately but move only scalar receipt to bounded post-release observation. Do not keep stage active or steal camera while waiting.
2. Use existing _think current skull state/sample and current native action components to join exact start_order_ability/native action, actual target or ground mode, companion state, paid G/free branch. Preserve existing exact validator and reserve; native no-charge flame still requires native validator nominal charge. On inject terminal use actual native success/refund/qualifying help event; on flame terminal follow native mode/finish but effect/hits separate. In client paths without correlatable native server completion record UNKNOWN and do not claim effect.
3. In _process_own_tags:458-492 capture new exact own tag template/id and target under the currently emitted command generation; old ordinary tag, other player, manual replacement cannot satisfy. In _auto_hack_send/_auto_hack_tick:289-410 separate request, exact native tag/state, minigame completion or authenticated native stat and cancellation; no G debit for hack. Native improved shooting tag can consume combat resource, not G; do not require debit for ordinary free tag. Preserve current manual override and other-player reservation.
4. Reuse current lifecycle/clock/context retirement in SmartPetConfigAndContext, SmartPetLifecycle, SmartPetPhysicalInput and OrderReliability; invalidate pending receipts on local/skull/ability/mission replacement, manual cancel, death, disable/unload. Do not allow late state or tag to close retired transaction. Dedup per command and native event; no additional input writer or duplicate native damage hook.
5. Connect N01 exact predicate only to native eligible objective; never increase unsafe flame pack requirement or let objective block ordinary useful cast. Record actual native stat readback, not command names. Keep confirmed base/discharge/Doctrine/Whistle contracts separate.

**Caller changes.** Existing _think and ViewAndTagging hook -> post-release observation in same SmartPet runtime; HoundSkullState native tag owner; current damage/event/stat consumers reused. Do not route through SmartAbilities.

**Invariants.** One command generation, one owner, one matching payment/free contract; request vs accepted tag vs native effect vs terminal distinct; manual G/LMB/RMB and emergency protection unchanged; no success on release or return to following alone.

**Preserve.** Existing heal/ground/mode validators, native cancel hold wrapper, native reserve, manual tag/skill priority, existing Auto-Doctrine/Voltaic coordination, existing hack reservation and teammate protection.

**Risks.** Post-release observer blocks a legal rescue, old tag misattributed, stale companion references, duplicate payment, wrong G vs combat pool, client guesses server completion.

**Completion.** Explicit per-mode receipt transitions in current owner, bounded lifetime/retirement, exact command IDs and no phantom completion; confirmed changes independent of remaining detailed branch audit.

**Future independent acceptance.** Separate delegated case: exact finite G identity vs base/inactive, both talent routes and priority, legal G hold/release and native RMB cancel, physical G and mode LMB takeover, own charge/free branch, exact companion and target/position, Medicae success/failure/refund, flame cone/circle actual start and unique hits/terminal, tag ordinary/improved combat resource, hack exact interactee completion/cancel/replacement, manual/other-player tag cannot confirm, late context/owner invalidation. Do not add to 56 historical.

**Dependencies.** F04-BASE-SKULL, F04-DISCHARGE, F04-DOCTRINE, C01-HOLD, C02-CONTEXT.

### F04-BASE-SKULL - Reuse delegated receipt contract without changing native base identity (P1, EXTEND)

The upgraded finite G route shares command observation concerns, not the base G action or regeneration.

**Required changes**
1. Keep original base one-edge native receipt and cooldown-pause behavior. Share only scalar owner/generation/debit/free/terminal observation helpers with FG01-SKULL-ORDER. Do not merge base and upgraded identities, do not make tag/companion finish a new SmartAbilities owner.

**Caller changes.** Existing SmartPet input and _think owners only.

**Invariants.** No cross-identity or cross-pool receipt reuse.

**Preserve.** All base, Doctrine, Discharge and Whistle prior fixes.

**Risks.** Confusing base regeneration with finite G or command mode.

**Completion.** Exact identity and owner recorded.

**Future independent acceptance.** Native base vs upgraded isolation and manual takeover.

**Dependencies.** C01-HOLD, C02-CONTEXT.

### N01-PENANCE - Exact active-effect and delegated penance integration (P3, EXTEND)

Existing links for several native abilities are correct but improved wall omitted, Zealot Shroudfield not linked, delegated predicate not consumed by command settlement. Native stat progress differs from activation and predicted hits.

**Required changes**
1. Policy.penance_links:200-239 add exact improved wall only under actual native applicability and exact Zealot Shroudfield variant mapping; retain existing Veteran/Focus/Rage/Scrier/Gunlugger/Cryptic links and existing native stats. Do not count forecast damage or potential block.
2. Use Advisor existing applicability and smart_auto_penance pending/progress readback; pass exact current player/talent/mission/mode/attempt and native effect identity from F03/FG01-SKULL-ORDER. Medicae exact help state, hack exact mission/expedition completed flag, flame unique hit per start (not kills), Cryptic field ranged hook, Psyker actual damage hook, Punk Rage exit. Unknown server evidence remains unknown; no writes to stats.
3. SmartPetConfigAndContext._penance_target_active is existing predicate; connect via actual command candidate/observer only if native objective applicable. Preserve normal useful combat independent of penance and do not override safety.

**Caller changes.** Existing Policy/Advisor and SmartPet command owners, no new progress writer.

**Invariants.** Native stat/achievement evidence is authoritative; one event/attempt, no reuse of generic action receipt.

**Preserve.** Existing optimizer, manual controls, live stat readbacks and mission restrictions.

**Risks.** Objective name mistaken for native stat, stale progress, target-count pseudo-success.

**Completion.** Exact variant links and native readback only, no broad new objectives.

**Future independent acceptance.** Actual qualifying and nonqualifying events, wrong mission/mode, user opt-out, manual activation and native progress.

**Dependencies.** F03-SETTLE, F04-DISCHARGE, F04-DOCTRINE, F04-WHISTLE, F04-BASE-SKULL, FG01-SKULL-ORDER.

### C01-HOLD - Keep exact ability hold ownership during cancellation (P0, EXTEND)

Native false F/G hold is legal release for shield or companion aim; existing guards are stronger than generic reset, so any hard override/owner retirement must preserve exact cancellation contract.

**Required changes**
1. Extend existing C01-HOLD invariant to exact owned Psyker aim release and SmartPet G aim; retain grenade_cancel25 and OrderReliability existing native RMB cancellation. Do not remove live hold until native cancel/wield/manual own takeover or invalid generation. Uncommitted request retires without hold; post-release observer must never sustain hold. Do not infer an additional distinct hard-override defect from this shared requirement.

**Caller changes.** Core current writer and existing SmartPet wrapper only.

**Invariants.** Physical F/G/LMB/RMB/equipment unchanged; no unowned false release; no hold across actual invalid context.

**Preserve.** All ranged C01 extensions and existing stronger cancel paths.

**Risks.** Stale hold or swallowed physical input.

**Completion.** No new writer, same exact current owner checks.

**Future independent acceptance.** Same-frame physical F/G, rejected release, guard, equipment, death/disable, exact cancel.

**Dependencies.** none added.

### C02-CONTEXT - Current owner context for effect and companion observation (P0, EXTEND)

New receipt observers must not retain retired buff, field, handler, skull or world references. No new independently demonstrated C02 lifetime defect attributed to these routes.

**Required changes**
1. Use current extension registration and unit/context generation for buff/field/skull reads; keep scalar stable native identity, timestamps and boxed positions only. Revalidate before access; clear on reset/disable/unload/owner/clock/world replacement. Do not use pcall as native lifetime proof. Preserve prior C02 corrections.

**Caller changes.** Coordinator _sa_reset and existing Pet lifecycle, current Core owner.

**Invariants.** No retired native object calls; observations fail closed, no gameplay ownership from previous generation.

**Preserve.** Existing current camera/physical owner and native placement safety.

**Risks.** Dangling native reference or lost current legitimate context.

**Completion.** Scalar receipt retirement and no retained native refs.

**Future independent acceptance.** World/mission/hub transition, death/respawn, enable/disable, late callback.

**Dependencies.** none added.

### R01-NATIVE-RECEIPT - Stance ammo transfer is not a native attack (P1, EXTEND)

Native reload/focus fill/stop/return mutates ammo without a shot; do not let an ability-related delta satisfy a native fire observation. This is a scoped extension of the previously demonstrated shared receipt gap, not a new hook.

**Required changes**
1. Reuse prior R01-NATIVE-RECEIPT exact attack/action/emission identity. Classify native Veteran/Gunlugger reload, Focus free-ammo clip/reserve transfer and exit restore, barrage ammo return as non-shot resource events. Match actual shot only with its native firing action/emission and ammo disposition, including native saved ammo; no separate ledger. Expose read-only valid scalar forecast to F01.

**Caller changes.** Existing SmartAiming/Core receipts and F03 native ability observer.

**Invariants.** Ability resource, ammo transfer and shot cardinality distinct.

**Preserve.** All earlier ranged receipt contracts, no duplicate observer.

**Risks.** Losing real shots across stance change; double count refund.

**Completion.** Exact classifier and current action generation.

**Future independent acceptance.** Real shots before/during/after stance; reload, no-ammo and refund without shot.

**Dependencies.** none added.

### S03-BUDGET - Reuse current optional shared work for effect valuation (P3, EXTEND)

Existing bounded gather and Pet shortlist are retained; added comparisons must not create independent expensive scans or duplicate optional budgets.

**Required changes**
1. Use existing gather/weapon scalar snapshots and current Core optional work/deadline. Cache only within valid owner/sample generation, evaluate native field/buff snapshots once per useful decision, keep optional stance/stealth/Scrier/field forecast and Pet shortlist under shared budget; prioritize native admission/receipt, cancellation and emergency protection outside optional starvation. No new scheduler or global cache.

**Caller changes.** Existing Core budget owner, current coordinator and Pet shortlist.

**Invariants.** No optional work starves exact input or native protection; no stale snapshot reuse.

**Preserve.** Earlier S03 contracts and fallback.

**Risks.** Repeated expensive reads or starving critical work.

**Completion.** Single existing owner, explicit bounds and invalidation.

**Future independent acceptance.** Equivalent work, dense scenes, tails and native lifecycle in future authorized acceptance.

**Dependencies.** C02-CONTEXT, M01-POWER, F02-ASSAIL.

### A03-FG - Register 14 historical full routes and separate delegated case (P4, EXTEND)

No exact assigned historical scenario appears in current direct inventory or test_fg16 full branches. Generic cancel tests cannot fill these rows; delegated upgraded skull is outside historical denominator.

**Required changes**
1. In direct.py:42-73 add each exact historical scenario from delta to current direct inventory using test_fg16.lua. Extend existing Adamant ordinary stance adapter for action/selected buff/payment/terminal and native fixture state; existing knife/item aim/cancel helpers for Psyker native placement; no renamed partial case. Each identity gets own input/talent/resource/effect/terminal assertions in delta, not generic PASS.
2. Add separate exact delegated case under existing direct/controller fixture family invoking actual SmartPet owner. Exercise G modes and tag modes independently, native result/readback, failure/refund, manual replacement, exact native context. Preserve other five delegated and inactive placeholder accounting and four historical input-contract rows.
3. Report exact keys in current_acceptance18.py:492-498,552,596; accept only authenticated candidate case receipts with exact field assertions. No server outcome manufactured in fixture; record controlled proof vs native/live required.

**Caller changes.** Current direct inventory/test_fg16/current report, no new framework.

**Invariants.** 56 historical full-route denominator unchanged; 6 active delegated separate; 1 inactive; 4 contract rows separate.

**Preserve.** Two existing full-route registrations and all prior A03 extensions.

**Risks.** Generic PASS reused, delegated counted as historical, weak false success.

**Completion.** All 14 exact historical keys plus 1 delegated mapping; each requires its exact route receipt.

**Future independent acceptance.** All delta assertions and real same-build native/live effect evidence.

**Dependencies.** F03-SETTLE, N01-PENANCE, A02-FIRE, A04-JIT, F04-DISCHARGE, F04-DOCTRINE, F04-WHISTLE, F04-BASE-SKULL, FG01-SKULL-ORDER.

### A05-MATRIX - Exact ability field and witness accounting (P4, EXTEND)

Assigned cases currently missing registration; eventual direct PASS must not bypass exact field verification, actual effect/terminal or server witness scope.

**Required changes**
1. Apply existing A05 exact-field proof and current receipt identity to assigned F/G records; preserve original CSV row line and separate native admission/resource/effect/terminal/cancel/return states. Unknown server effect not PASS. No historical receipt reuse or case count substitution. Keep original 19 definitions and all existing ranged A02/A05 extensions.

**Caller changes.** Existing current_acceptance18 report and A03 exact case mapping.

**Invariants.** No denominator change; authentic current exact identity and field evidence.

**Preserve.** All prior A05 changes and native absence accounting.

**Risks.** Counting generic PASS, losing original rows.

**Completion.** Exact route map and field-specific witness gate.

**Future independent acceptance.** Missing/repeated/wrong-identity receipts rejected; controlled vs live distinctions.

**Dependencies.** A02-FIRE, A04-JIT, A03-FG.

## 5. Exact acceptance accounting

Historical row count verified: 56 `ROUTE_INVENTORY` + 4 non-route historical input contracts. The selected 14 historical rows each require a new exact registered `test_fg16.lua` route; selected delegated route has its own separate scenario, not a historical row. Existing test_fg16 Adamant and Zealot Knife cases are preserved. No existing assigned full-route case in direct.py/B16_EXPECTED_CASES/EXTRA_INVENTORY or test_fg16.lua. The proposed adapters use existing framework, not new runner. Each delta contains full original row, original CSV row identity, scenario and exact additional assertions.

| Historical row | Exact scenario | Registration |
|---:|---|---|
| 3 | `fg18_full_cryptic_grenade_ability_cryptic_force_field` | MISSING_EXACT_REGISTRATION |
| 13 | `fg18_full_veteran_combat_ability_veteran_combat_ability_stance` | MISSING_EXACT_REGISTRATION |
| 14 | `fg18_full_veteran_combat_ability_veteran_combat_ability_stance_improved` | MISSING_EXACT_REGISTRATION |
| 16 | `fg18_full_veteran_combat_ability_veteran_combat_ability_stealth` | MISSING_EXACT_REGISTRATION |
| 20 | `fg18_full_zealot_combat_ability_zealot_invisibility` | MISSING_EXACT_REGISTRATION |
| 21 | `fg18_full_zealot_combat_ability_zealot_invisibility_improved` | MISSING_EXACT_REGISTRATION |
| 25 | `fg18_full_psyker_combat_ability_psyker_overcharge_stance` | MISSING_EXACT_REGISTRATION |
| 26 | `fg18_full_psyker_combat_ability_psyker_force_field` | MISSING_EXACT_REGISTRATION |
| 27 | `fg18_full_psyker_combat_ability_psyker_force_field_improved` | MISSING_EXACT_REGISTRATION |
| 28 | `fg18_full_psyker_combat_ability_psyker_force_field_dome` | MISSING_EXACT_REGISTRATION |
| 35 | `fg18_full_ogryn_combat_ability_ogryn_ranged_stance` | MISSING_EXACT_REGISTRATION |
| 36 | `fg18_full_broker_combat_ability_broker_ability_focus` | MISSING_EXACT_REGISTRATION |
| 37 | `fg18_full_broker_combat_ability_broker_ability_focus_improved` | MISSING_EXACT_REGISTRATION |
| 38 | `fg18_full_broker_combat_ability_broker_ability_punk_rage` | MISSING_EXACT_REGISTRATION |
| delegated | `fg18_delegated_cryptic_grenade_ability_cryptic_servo_skull_order` | MISSING_EXACT_DELEGATED_ROUTE |

Preserve all original denominators, including 199 inventory / 50 requirement groups / 56 historical full routes / 6 active delegated / 1 inactive / 4 input contracts / 19 required historical gate definitions / 71 melee and 65 ranged / 1846 melee, 1560 ranged and 2286 historical fire observations / 81 SMM and 40 replays / 170 direct, 20 equal-work, 12 profiles, seven determinism variants. No runtime PASS. Previous ranged/acceptance fixes remain additive.

- `validation/FG_LIFECYCLE_143.csv:1-61` - 56 historical route inventory plus four legacy contracts.
- `validation/harness/direct.py:42-73` - inventory.
- `validation/harness/test_fg16.lua:16-118,119-236,237-379` - existing knife, Adamant stance and cancellation fixture families.
- `validation/current_acceptance18.py:492-498,552,596` - exact historical full-route keys; four contract rows separate.
- `validation/evidence_b18/PENDING_SCOPE_143.json:1` - historical full-route inventory.
- `validation/harness/B16_EXPECTED_CASES_143.json:1` - registered direct cases.
- `validation/evidence_b18/EXTRA_INVENTORY_143.json:1` - extra registrations.

## 6. Limitations and remaining source work

- Focused 0412-02 source reading, not latest branch verification or runtime proof; canonical source hash retained from master queue, not recomputed.
- 14 historical omissions resolved at scoped source-contract level; upgraded skull has concrete changes but remaining detailed replacement/cancellation branch investigation explicitly open. Do not mark the original omission closed.
- No claim that static code establishes actual usage frequency, performance, native server damage/terminal or stat progress. Unknown client-only observations remain unknown.
- Current parent priorities preserved. F01-ECONOMY prior change_class review becomes a scoped production extension only for demonstrated native-specific mismatches, not a universal economy rewrite.
- Historical acceptance requirements mapped, no executable validation. Existing fixture adapters are proposed additions, not executed or existing full-route proof.

Exact remaining delegated branch investigation: Full callback-by-callback proof of every SmartPet replacement/late-response branch is not complete: SmartPetHoundSkullState.lua:410-465 and 501+ external forced exact-target bridge; SmartPetPhysicalInput.lua:487-643 and SmartPetLifecycle.lua:284-557 cross-generation cancellation/retirement branches were inspected in selected paths, not exhaustively reconciled with all native tag cancel/replacement branches in companion_servo_skull_ability.lua:423-581 and cryptic_double_tag_templates.lua. Confirmed release/receipt defects above are implementation-ready independently. This is a static audit omission, not an external blocker.

Confirmed upgraded Skull gaps can be implemented without waiting for that audit omission, but do not claim the original omission is fully resolved. No genuinely unavailable backend identity mapping in this assigned batch. Native server outcomes and runtime evidence remain unavailable to static inspection.

## 7. Source-file SHA-256 provenance

| Repository-relative source | SHA-256 | Bytes |
|---|---|---:|
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/player_unit_ability_extension.lua` | `b8e6b79cab0165579754770781167ff8cf360965e2aabc12e6447bfca14fb7ff` | 66299 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/action/action_handler.lua` | `8ecb2ff88c784e4988f08b5a85bfb9b818b5b1dd92cf64b0a0c869340f033813` | 43367 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_ability_base.lua` | `c3845388c71193691f85700d8b59046123991e199845f8b667c88b13deeca43c` | 2921 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/buff/buff_extension_base.lua` | `28fd555e2f925f7e0c40094aaa35833ce62a89464cd3c8364eaf170afae2f97f` | 47484 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/buff/buffs/buff.lua` | `82be01da1a30fadc245375bf7ef422824d4a57ad4c0b44c0820f89458e646ee3` | 31598 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/actions/action_stance_change.lua` | `007fca60af8784d56d583a648d585ec0a316ee57b224618b85ba0a295c3f7142` | 8758 |
| `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_02.lua` | `c3acef350cf1fbb6df39b943f8499209b31e585620a937e13c0ea3b801e06d8d` | 100263 |
| `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator.lua` | `5ed4c9e5dec238d19b7c449006ff3987609f897a3fa592364be2ce4e29411517` | 282711 |
| `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy.lua` | `a9cb61bf5adf3101edbe489b4f91af518cfc051d392ea00be1cd6b7213f88b61` | 141825 |
| `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesInputRuntime.lua` | `3a882031e58bd686031c09ce10437334d78a98e9a1cfd6068e89ad426052ba56` | 19945 |
| `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesResource.lua` | `8912299c153efbe517b19f125c6cf12da3812aca86f6cd779428d5d519b3688a` | 12851 |
| `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesEffect.lua` | `78d52036456a2c7dc7b12179e6d9c1ddbff75d863f89511e46d9f63aa9f8c877` | 8639 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/cryptic_abilities.lua` | `2b51e2ddc3ac59765ac4644387bf91c90d08fe176e09e1a2674dcba9065033c4` | 9796 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/cryptic_talents.lua` | `ab6f14ac95f75237d4cccf6dfd1ff0ee5b99dac73567202a09a81972a4338be8` | 92247 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_force_field.lua` | `fffe1d5219d5ab52f3cacf2ee44416b3cc6a8f72137810d2ada96dc058753cc0` | 2463 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_cryptic.lua` | `231fce8f6e310b55b0961f2d94738a9be931e25f79b184a85099867b74ab460b` | 18235 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/actions/action_activate_force_shield.lua` | `c523a64fbadabd8e186c8316d63f5a8bb411786b4e2d2c8d4f5b90739c029005` | 6699 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/cryptic_buff_templates.lua` | `a2d7a4c6b2d4761f5b7b245f4bf104db6d2cbc816a0cb5d49149aa162041431c` | 159469 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/health/cryptic_personal_force_field_unit_health_extension.lua` | `81d2df3a7f6befbdc5fe8b8a962139bf20362c7139521f6f23ea926c7b3330e1` | 11228 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/managers/stats/stat_definitions.lua` | `ad839224bf8b7c946f6647a9a2d0927e39daf388ced8ea9f0601c70205d1b50b` | 222227 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_abilities/psyker_force_field.lua` | `e231f81d21cacf60f1539052a23a183b0793a89831f8214d86be72ec9e3d6860` | 649 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/weapon_template_generators/force_field_weapon_template_generator.lua` | `81cf11261126e693c96a92bcc93e18d3a47f92b211708ae1645f81d273235cd7` | 8353 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/weapon/actions/action_place_force_field.lua` | `61e1d518b2a055c7ec5b5b822710fc892fa5d50cc846de5b2c011e4c99457de9` | 3446 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/force_field/force_field_system.lua` | `fba87cf5682f63fa4d92b8409644c741d33748cf813a4df278e4cfc63c2a9254` | 8931 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/force_field/psyker_force_field_unit_extension.lua` | `23be78c975f06ede0d189cfcc6f4808dfa6e5a845fcb464b04021c9d720ac4e5` | 15173 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/health/psyker_force_field_unit_health_extension.lua` | `1ad6b6ac341016061fa360210e43b0aadd90e4c6fc61081f8bdb281405b837e0` | 6883 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_psyker.lua` | `f332750cdacc031c808b2b0e5e4d7f468f0dcc4a35ca8531b3337fc7d727aded` | 7747 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/ability/actions/action_veteran_combat_ability.lua` | `d3c8e7cb58f82f066f0bcb82a7c20c5315413d8cdb888c24ff5c13bdf4e91c29` | 9087 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/cryptic_servo_skull_order.lua` | `46c22d3c9213ca5f98f3ccfdaf423c23a9d91fd426b6dd7d03d8791a892f6327` | 3179 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/utilities/companion/companion_servo_skull_ability.lua` | `5ce2cc2ece4bf8581b36aa1a8a2d8e6b4246a5756e9fe670b3dffdfb91bfdd5b` | 24676 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/smart_tag/double_tag/cryptic_double_tag_templates.lua` | `6c26465d7235c6046bd9a3a5894f5f3d1342d7d26b83eb209d1e362d1ebf0982` | 5259 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/breed/breed_actions/companion/companion_servo_skull_actions.lua` | `1e5ae4696918ede0645a6c5a0bbbd1e76733b47fa7d644e28add475f808f1cbb` | 3794 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/behavior/nodes/actions/bt_inject_syringe.lua` | `e20908546e2e6077be2a3342aa5894d89b59ea81c3a5df51a42ba464b0f5c46a` | 9134 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/behavior/nodes/actions/bt_hack_decode_action.lua` | `336281be614e6d1a666611d1e77cdd4e4858a742fb4f3a86aba1cd9496256339` | 8783 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/extension_systems/behavior/nodes/actions/bt_shoot_flames_action.lua` | `9351b37f5b17840a7a664b00402d6ef1d05f9b782c3e60e2f1536382ca8cc3de` | 19031 |
| `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetPhysicalInput.lua` | `f8eef3e7e1b1f265fcd5fe7f376a2af764a2d75863e10d94aff30ab236f9bf14` | 30509 |
| `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetViewAndTagging.lua` | `4e6cc42f5352ee0278dddb8ad5b37d54c73436e0bef4d2d1efd941a5bd128e0b` | 47258 |
| `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetMedicaeTransactions.lua` | `7cdde19f602ccb655e9c4af4c7b64dfb516fd227d8f4a723ce98b2418501a8fa` | 31003 |
| `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetPurgatorTransactions.lua` | `0fe90de5ff5ad1dd663f615a24d34bc6c254335a1e718bb1dcf9707d0521c81f` | 48878 |
| `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetHoundSkullState.lua` | `cfbc907acb3f5bcda71a0022ccdf351f632ea4346b379fdb4f2f8985f78c8db1` | 42475 |
| `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetOrdersAndDetonation.lua` | `5c64e839f49d7bac6093768ba347ffe11b7ea586331a0e972242263f0ca32a3e` | 37878 |
| `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetOrderReliability.lua` | `15ee7d16c3e4edfe433d4a7b2b3dd7416805fea2f3e2630de9b86c4923f3d3e3` | 13565 |
| `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetLifecycle.lua` | `5530e60f97fc898fa9a427bb83ce311b9d41226e70166eda9d39ccfa335f9e43` | 23585 |
| `install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/SmartPetConfigAndContext.lua` | `d87bf2aa4a542f5fb05af8b60fb5a4386bdca8aef0577b6c2ae018900d481545` | 50084 |
| `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance.lua` | `18f5c9c3d1e07e0dcc2ae3826092ab6ca28f9ca5ea6786f8ec5afdb2d5eb7ef7` | 34444 |
| `install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability.lua` | `40c3449bc7bb581086bd601cc8f52ed37737e2366532e77dac1473613f661090` | 46323 |
| `validation/FG_LIFECYCLE_143.csv` | `dbb0c85fb46c71125cb9e89e9daf7041d0b2da1bc29bbacb28f57629400b6a53` | 19555 |
| `validation/harness/direct.py` | `5d1ac16612ee213d7ccfe783d5e441c34471bcf21e309edcef2524faed64d979` | 6243 |
| `validation/harness/test_fg16.lua` | `6fda874645aeba0d5c9ce8c162b45fd09af2898c3363454ca2aedf0087b5c812` | 28969 |
| `validation/current_acceptance18.py` | `580f3822dd382a4a2b2bf1e4893853e558118402b7943bdfd673571c781ed191` | 54419 |
| `validation/evidence_b18/PENDING_SCOPE_143.json` | `f17fdbc6bd252b1ce5bf100d9dba334829e15e6a34b111e7b07cd5a4ebc6a941` | 30215 |
| `validation/harness/B16_EXPECTED_CASES_143.json` | `615a82f9d61b45ecf5797e1a1cd52b9f185aa9223fce33c9f169a43f674f5f4c` | 423075 |
| `validation/evidence_b18/EXTRA_INVENTORY_143.json` | `efebe5318389a96beb4acbb1d741e313a6e6453fe4ba8d1de133206a1e1c1906` | 2999 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/veteran_abilities.lua` | `d03f2e226d982cf3d94829a3529fca96a2383b07ee0551eaaf0a5bc8f140aa94` | 4619 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/veteran_talents.lua` | `9639b400cae6fd622fd7845dc58ac69f6aee6dad1c807ae957df84b5bb40a152` | 100104 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/veteran_combat_ability.lua` | `236c56bbb8ffa2fbf5261367ea0cbb4d37720baabf38e488dc3f195fcab759ea` | 2920 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/veteran_buff_templates.lua` | `09fddc8a751e4aaeeb48d67162c9cbda5db7b5d1e5c5389cbf72593147c4ed25` | 126488 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_veteran.lua` | `689ea3f1e6f90a3fbc44aaf848c316efea96648ea57bc9a9a2bf9d7d742a7568` | 5986 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/veteran_stealth_combat_ability.lua` | `97dae9f15f1766c1915f4e85ccfca633efca2bbd33e5a28fbfde6442bd3b8b9c` | 2980 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/zealot_abilities.lua` | `ef5e95ca1435c89850188b856f4457c347cfd222ceb829a733aebdda1da6a6b8` | 4735 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/zealot_talents.lua` | `3396e92746db8a363347f86894e87b7b9b74d964e41df1097910d31810988195` | 114093 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/zealot_invisibility.lua` | `18f0c321a11f66d3f16dadefd6611d645a5917869ba7c58e703816a6becdbe2a` | 881 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/zealot_buff_templates.lua` | `4e856b8ae7d3121fe53ba96de3b9d72b1ab64118e7dd646df0ba9e1cc5b12f61` | 187550 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_zealot.lua` | `69927aece161d9804c5fd27a1ecc370663fca71f5f6357fd8c38ca0dbd8599ee` | 12246 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/psyker_abilities.lua` | `37d7b5a55795eb13401496d9918fbdef053abd2b9688e7e38aba3f06b44f8b41` | 5569 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/psyker_talents.lua` | `30579fbf2807c1e3ca9bb6fff71aaa11b16c304776d388dde9398d58d7e87cca` | 94173 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/psyker_overcharge_stance.lua` | `3920a16d26f682a977a59c24605792f0b43254182d420392819947b31e53f821` | 1302 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/psyker_buff_templates.lua` | `401cc7761d1aa3693f211c1b7c1bd30a84cdbbe78ffadf1d8f3e8f3975e925f1` | 143454 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/equipment/weapon_templates/combat_abilities/psyker_force_field_dome.lua` | `e9d65236b3a065bf2f0e99f1c489c56e24c62c5311f23ab08833387353050eda` | 659 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/ogryn_abilities.lua` | `fc228bbd2f5b800d051e5f315c3af3122c7d1cd9b1b75d85dea3c072d87845cc` | 6663 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/ogryn_talents.lua` | `55d14253a43538c42dd18e8b91a34128018ed65c33e3a47de2a9586b7b387415` | 90118 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/ogryn_gunlugger_stance.lua` | `007b077857245f4ecd767319559bc3914d7d86dd6a8ff9f1872435526b997415` | 1060 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/ogryn_buff_templates.lua` | `1bae197e4b5e56bd69f02a9f4bd5d261363597ae3f595d4628360100d95a1529` | 135041 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_ogryn.lua` | `0eafb91f368370bbba0889b9102c9b4874f5571fc1be147c0ffb76a995d94205` | 8632 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/player_abilities/abilities/broker_abilities.lua` | `c8141bd2ab9ee7589e48d5118d5993f2c5845a732477e1236e633fab0a0204af` | 9122 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/archetype_talents/talents/broker_talents.lua` | `984fa9c5dbcf47626fa3b35f776005ede4cd47486f57d5f5b435861b41909b38` | 95875 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/broker_focus.lua` | `48e1564949710d69e1d02e6f1989d2d4e930db8e962b48ce50004f9e84d9221a` | 1583 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/buff/archetype_buff_templates/broker_buff_templates.lua` | `a7f5fdd6b7d0c03588990e74cbd96fd2f6cc5cebd81c9fe5e561a0c03822017b` | 168145 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/talent/talent_settings_broker.lua` | `851f6f9a3161d22a18044825133e084829c969c0b423565798b34ad0d5fb99a6` | 22958 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/settings/ability/ability_templates/broker_punk_rage.lua` | `97fe3eed4aa90afabc5cb4b1d3a0b9df9b2ee4a011b67f9f7811d1e831f54b10` | 1242 |
| `native_source/Darktide-Source-Code-1.13.4/scripts/managers/achievements/achievement_definitions.lua` | `e597c9fc3f143a6182c04d9ec2c07bc987ac53deb638f42140570662a278cdfe` | 203248 |

Input artifact SHA-256:
- `SMARTTIDE_B18_FINAL_STATIC_AUDIT.md`: `87eb8533092d62b70a8b60d88ce3b92e3f891d6d2d180909eecb4363e6605d6e`
- `SMARTTIDE_B18_FINAL_WEAPON_ABILITY_INVENTORY.csv`: `5ff649b631fbad09b2ea9f8359014fee3b5f3041c5f8e9a97a0d93ecd2d65942`
- `SMARTTIDE_B18_FINAL_IMPLEMENTATION_WORK_QUEUE.json`: `abb17a96ff4b7b74f3f4f9c5d4997369e5d27113d7335178671fe97c48725ec8`
- `BATCH_RANGED_01_IMPLEMENTATION_UNITS.json`: `1e3a4a71e8917c0cad53a4b0a9c434e112bc5e3d725fd5155322fb17ed95e9a6`
- `BATCH_RANGED_02_IMPLEMENTATION_UNITS.json`: `b7af77abe2903334adc5cc22658f45d24148378ee54bae817541a11384b0f7de`
- `BATCH_RANGED_03_IMPLEMENTATION_UNITS.json`: `8cdb4de88b6d7ea4a1ae0e87097a6946dc3179bdc62f8ce774fa61e542d6dcdf`
- `BATCH_RANGED_04_IMPLEMENTATION_UNITS.json`: `0c822bccb1f4fad8ed0de53b0c8a77966c35035206a57f2aef7c14014c73f6f7`

## 8. Workflow preserved

- Latest actual branch and local progress before every edit; no reset to ZIP.
- P0 ownership/context first; each coherent production change updates validation/CURRENT_SCOPE_143.json and validation/WORK_STATE.md, commit and immediately push to smartfamily-143-b18; preserve AGENTS.md rule.
- Keep validation infrastructure in separate commits; no executable validation. Preserve authorized private final packaging exception and complete install/dependencies; no release or B19.

`PRODUCTION_MODIFIED=NO; CANDIDATE_CODE_EXECUTED=NO; EXECUTABLE_VALIDATION_EXECUTED=NO; GITHUB_ACCESSED=NO; RELEASE_APPROVED=NO`
