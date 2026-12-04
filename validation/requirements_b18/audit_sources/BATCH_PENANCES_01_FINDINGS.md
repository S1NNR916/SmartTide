# SMART FAMILY B18 - PENANCES_01 focused static source audit

## 1. Disposition and scope

Checkpoint 0412-02, branch `smartfamily-143-b18`. This is an additive engineering handoff, not a complete closure of requirements 28-31. The named FG_01 Servo Skull replacement/late-response omission is adjudicated; production implementation and runtime evidence remain pending. The broad objective and exact configuration-level investigations are **not complete**. Do not equate the indexed declarations or actions with complete behavioral analysis.

- Archive SHA-256 independently verified: `22a8dfc0f35ae99295d2bf9e3ca8f6f84207a9c8f2153ba16aeb09725739934e`.
- Canonical production SHA-256 retained from FINAL: `ef2ae1a193d43c48b8bbca940a179e027a05eb92ba25c9ccc00487b783785356`. Not independently recomputed in this batch.
- 149 extracted source files checked byte-for-byte against ZIP members; two additional archive-direct provenance entries. Full SHA-256 records are in both JSON deliverables.
- Original FINAL inventory, report and queue and all ten supplied MELEE/RANGED/FG implementation-unit inputs are retained by SHA-256 in the accompanying JSON. The four RANGED inventory deltas and FG_01/02 objective evidence are used as existing source findings, not new runtime evidence.
- No production edits or candidate execution. No tests, compilation, LuaJIT, benchmarks, profiling, determinism, Github, historical baseline or release approval.

| Accounting | Result |
|---|---:|
| Original requirements assigned/inspected | 4/4 |
| Original requirements fully source-resolved | 0/4 |
| Original requirements with confirmed implementation-ready changes | 4/4 |
| Delegated inventory identity assigned/inspected | 1/1 |
| Named FG_01 remaining lifecycle omission resolved | 1/1 |
| Direct class-prefixed and selected general objective declarations indexed | 157 |
| Additional generated fast-headshot objectives indexed | 3 |
| Indexed objectives with a confirmed change disposition | 34 |
| Indexed objectives implemented awaiting validation | 4 |
| Indexed objectives reviewed no change | 5 |
| Indexed objectives with incomplete source investigation | 117 |
| RANGED identities carried into accuracy eligibility ledger | 65 |
| Literal native action entries indexed for eligibility | 282 |
| New production units | 0 |
| Existing production extensions | 9 |
| Acceptance infrastructure extensions | 3 |

The 160 records are a **bounded objective inventory**, not proof that every applicable generated/general objective in native achievement_definitions.lua has been reconciled. The 282 native action entries are a **configuration investigation aid**, not 282 independently proven eligibility routes. Keep all existing production exclusions pending exact proof. Source-resolvable gaps are explicitly `SOURCE_INVESTIGATION_INCOMPLETE`, not external blockers. There is no new external item identity blocker. A live client without a causally attributable native receipt must retain UNKNOWN rather than fabricate an effect. All previous backend identity and mission-order boundaries remain intact.

### Source path notation

All paths relative to checkpoint ZIP root. A, P, F, R, Z and N below abbreviate these exact directories; JSON unit references use full paths.

| Prefix | Directory |
|---|---|
| A | install/mods/PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/ |
| P | install/mods/SmartPetCommander/scripts/mods/SmartPetCommander/ |
| F | install/mods/SmartAbilities/scripts/mods/SmartAbilities/ |
| R | install/mods/SmartAiming/scripts/mods/SmartAiming/ |
| Z | install/mods/SmartPuzzleSolver/scripts/mods/SmartPuzzleSolver/ |
| N | native_source/Darktide-Source-Code-1.13.4/ |
| ST | N/scripts/managers/stats/stat_definitions.lua |
| ACH | N/scripts/managers/achievements/achievement_definitions.lua |

## 2. Original requirement accounting

The exact four original ledger records, parent links and remaining requirements are retained in `requirement_deltas` in INVENTORY_DELTA.json.

### 28 - Smart Penances talent-tree quality

Preserve `applicability.lua:396-465,530-683,720-799` and `smart_build_optimizer.lua:148-238,297-360,409-490,511-583,689-780`: explicit overrides and native candidate nodes, current unfinished Cryptic flag combinations, bounded search, legal dependency paths, exclusive selections, point budget and one score per achievement. Preserve `smart_penance_dynamic_build28.lua:338-404,410-496,509-618`: native preset application, selected build readback, managed selection/rollback and no claimed success from a proposed build. The existing optimizer is not replaced. Do not add mastery as a class-specific Pokuty preset goal (`objectives`, lines 208-210); preserve passive mastery observations.

Confirmed missing mapping: Medicae and hacking have native multi-stat flags rather than a single mandatory node in loc_variables. Applicability already knows the improved-skull condition and unfinished components (644-666), but objective construction only emits a normal talent goal when nodes are returned, or a compound goal when routes exist. Do not score any live unfinished flag without its relevant mission/state. Extend the existing component route builder: for Medicae use `cryptic_servo_skull_improved` as native ability-selection path; include exact help state for live attempt selection, not as a fabricated talent. For hacking use the same talent route but select an unfinished native included mission/mode flag. Retain one score per achievement, optional support nodes separate, and legal native dependency/exclusion checks. No extra preset for each stat flag. Do not alter unrelated manual builds or preset management without source evidence.

Broader objective and dependency coverage remains incomplete: see section 7 and machine-readable objective records. Classification: SOURCE_INVESTIGATION_INCOMPLETE with concrete N01-PENANCE additions.

### 29 - Active F/G penance progression

Existing native-window logic in `smart_auto_penance.lua:220-268` recognizes Adamant, Broker, Ogryn, Psyker stances, valid counted Psyker fields and Stimm Field regeneration pause. `SmartAbilitiesPolicy.lua:200-239,241-310` links native identities, filters target kinds and selected objectives; coordinator captures and notes attempts (`4087-4088`, `3076-3077`). Preserve FG_01/02 dedicated ability effects and resource contracts. Confirmed shared gap: a valid effect or another native progress change is not necessarily the owned auto attempt. See section 4. Correct the improved-wall objective discrepancy in section 5. Remaining non-adjudicated native objectives still need individual analysis; no blanket support claim.

### 30 - Other active penance progression

Existing Volley Fire selection preferences `SmartAimingTargetEvaluation.lua:293-303` and existing pet controllers retained. `SmartPetConfigAndContext.lua:34-42` exposes `_penance_target_active`, but no direct active consumer in the inspected SmartPet sources proves objective-specific eligibility. Exact companion scope is now adjudicated in section 3; native effect/stat progression is separate, and the multi-stat attempt gate needs correction. Other melee/ranged/defense/mission objective routes not individually closed are listed in JSON. Do not expand into autonomous movement, unrelated interaction automation or native stat manipulation.

### 31 - Veteran Make Every Shot Count

Native objective and accounting model adjudicated in section 6. Current one-unit-cost single hitscan/single-shell, finite hitscan burst and proven automatic stop support retained, with a demonstrated shared event/debit mismatch for additional configurations. Exact eligibility for every inherited/generated selected configuration and owner remains incomplete. The per-identity action-level ledger is not permission to enable all modes. Classification: SOURCE_INVESTIGATION_INCOMPLETE with implementation-ready N02-ACCURACY and R01-NATIVE-RECEIPT additions.

## 3. cryptic_servo_skull_order - named FG_01 source omission closure

Original inventory category `FG_DELEGATED`, data record 197, physical CSV line 198. No historical full-route denominator change. Preserve prior FG01-SKULL-ORDER, F04-BASE-SKULL and N01-PENANCE findings. Final scoped audit disposition CONFIRMED_PRODUCTION_CHANGE_REQUIRED, not implementation completion. Native paths below establish the missing replacement and retirement contract. Client-side lack of request nonce is a genuine evidence boundary, not a reason to postpone the source correction.

### 3.1 Native registration, commands and actual owners

- `N/scripts/settings/smart_tag/double_tag/cryptic_double_tag_settings.lua:4-37` selects native enemy companion target from breed and hacking companion tag from eligible decoding interactee. Ordinary double-tag does not equal upgraded G input.
- `cryptic_double_tag_templates.lua:12-65`: hacking tag is group hacking, can_override, noncancelable for ordinary tag interaction, lifetime 10. Server start validates and starts, then marks `started_hacking`. Update can retry if not started. `stop` is a no-op, not companion cancellation. Lines 67-139: shooting tag group double_tag, lifetime 25. Server start/update validate; the capacity failure branch with `prevent_shooting_activation_on_fail` sets started without native activation, intentionally preventing retry. Ordinary rejected branch can retry. Stop is a no-op. A native tag alone does not prove a native command or effect.
- `N/scripts/utilities/companion/companion_servo_skull_ability.lua:39-94,144+,229-303,305-421`: upgraded G chooses valid Medicae target or flame placement, performs separate native G debit and native mode state. Injection finish may refund on failure subject to owner validity; no tag debit inference. Flame and Medicae finish return to following. These are separate from contextual double-tag.
- Same file 423-435 starts hacking with behavior target and whistle.current_hack_target; 437-477 validates actual owner/companion and eligible decoder, native allowed states and native cost; `companion_servo_skull_settings.lua:15-19` hacking cost is zero. 479-490 native finish clears current hack target and returns following. 492-520 shooting sets native target; improved tagging enters following_shooting_ability, consumes combat ability charge percentage according to remaining buff and adds/refreshes buff. 522-571 checks target/skull validity, allowed state, available capacity and non-aggro witch restriction, including no-retry case. 573-581 native shooting-ability finish only returns following if still in that state; `cryptic_buff_templates.lua:1047` native buff expiration. 583-615 actual native session/object validity on get/set state. A newer native state is not blindly overwritten by an old finish.
- `N/scripts/extension_systems/perception/target_selection_templates/companion_servo_skull_target_selection_template.lua:55-141`: autonomous targeting and emergency owner handling can select the same unit as a command. Whistle target valid/visible is not proof of request causality.
- Behavior tree `N/scripts/extension_systems/behavior/trees/companion/companion_servo_skull_behavior_tree.lua:9-62` and generated selector `N/scripts/extension_systems/behavior/nodes/generated/bt_companion_servo_skull_selector_node.lua:23-94` select capability-specific hack/inject/flame leaves ahead of ordinary shooting fallback. Native action, not tag name, establishes actual activity.
- Native hack leaf `N/scripts/extension_systems/behavior/nodes/actions/bt_hack_decode_action.lua:10-68,70-160,162-205`: scratchpad exact target, `hacking_unit_id` replication, native minigame admission, completed decoder hooks, then leave/finish/clear ID; incomplete leave stops without completion credit. Client replicated target ID can prove active decoder identity, not necessarily causal automatic request. Native completion hooks are distinct from tag stop or decoder tag timeout.

### 3.2 Native replacement and callback ordering

`N/scripts/extension_systems/smart_tag/smart_tag_system.lua`:

| Native source | Actual contract and consequence |
|---|---|
| 230-282 `set_tag` | Host look/eligibility and create path; client sends request, no originating request nonce. Nil return does not prove native acceptance. |
| 284-302 `replace_tag` | Host removes old then sets new; client request. New admission can fail after old removal. Separate retirement and replacement. |
| 323-339 `cancel_tag` | Tag removal/request path only. No companion completion guarantee. |
| 341-377 `trigger_tag_interaction` | Native ordinary interaction can override as permitted; same-owner cancellation gated by is_cancelable, other-owner reply/replace behavior differs. Do not override manual ownership using direct cancellation. |
| 526-589 `_create_tag_locally` | Registers new tag and runs start before event. Host callback can occur synchronously before synthetic caller returns. Snapshot baseline before existing native call. |
| 591-654 `_remove_tag_locally` | Unregisters, stop, event, delete. For these tags stop is no-op; observe companion terminal separately. |
| 674-701 `_server_check_tag_group_limit` | Removes previous tag after new tag creation/start. Old removal cannot clear new serial. |
| 739-794 `rpc_request_set_smart_tag` | Native identity, target, template, look and override restrictions; request may be rejected. |
| 796-809 `rpc_set_smart_tag` | Client creates tag replica; native server-only callbacks do not thereby execute on client. |
| 846-893 `rpc_request_replace_smart_tag` | Existing tag, same target/template legality checked; no local request nonce to correlate response. |
| 895-917 `rpc_request_cancel_smart_tag` | Validates sender ownership of tagger unit. Does not itself reapply ordinary is_cancelable check. Do not exploit this as permission to bypass native noncancelable interaction. |
| 199-225 `on_remove_extension`, 126-145 destroy | Native tag lifetime retirement on extension/system removal. |

`smart_tag.lua:128-189` handles expiry and native target death; `smart_tag_extension.lua:111-169,238-258,261-290` contextual template and registration. Retiring a tag is a different native boundary than retiring the companion task. Exact matching native tag ID, template, target, tagger, native current context and observed companion state required.

### 3.3 Production branch-by-branch disposition

The current state owners are `SmartPetHoundSkullState`, `SmartPetViewAndTagging`, `SmartPetCompanionFeedback`, `SmartPetPhysicalInput`, `SmartPetLifecycle`, with the existing SmartPuzzleSolver adapter. Do not add a competing controller or callback system.

| Branch | Current production and demonstrated root cause | Required behavior in existing owner |
|---|---|---|
| Original request / host synchronous callback | HoundSkullState:289-375 `_auto_hack_send`; ViewAndTagging:370-456 observes send after native call. `pcall` nil is accepted; host can already have made tag before return. | Capture current owner/context and baseline tag IDs before call. REQUESTED != admitted. Consume only a matching observed identity; current same-target coincidence alone is insufficient. |
| Forced external request | HoundSkullState:505-530 `request_data_interrogator_hack` writes force fields, permits no clock and unrelated active hack to appear accepted. | Validate exact player, decoder, companion, mission/session, request serial; refuse unrelated active/pending. Keep previous generation independent. |
| Manual own tag adoption | 274-287 existing status, 289-375 send, 443-499 release check only own template/tagger. | Existing manual or unknown tag is observed reservation, never assumed auto-owned. Exact proven auto tag ID required for release. No cancellation of manual tag. |
| Physical takeover | PhysicalInput:326-380 watches literal alternate `companion_order`, whereas native contextual HUD double-tag uses boolean; 487-643 restore/lock ordering. | Recognize actual native contextual template/physical path, preserve raw physical values. No clearing of newly held LMB/RMB/G/F or stale equipment restore. Reuse existing order cancel and C01 owner. |
| Same-target repetition | Feedback:83-125 merges same target; :213-302 replicated target match may preexist or be autonomous; ViewAndTagging:458-491 accepts same-target own tag. | Distinct new command needs exact new observation. Existing same target is not new admission. Unknown native causality stays unknown; never count repeated marker. |
| Different-target replacement | `_auto_hack_tick`:377-438 may renew pending on any hacking state; forced request overwrites fields. | Old and replacement serials separate. No lease refresh from unrelated decoder. Keep exact old retirement; no new request until old native reservation/task boundary understood, unless lawful user takeover. |
| Native rejection / retry | Current successful send considered accepted; tag start may reject and later update retry, capacity branch may permanently skip shooting. | Requested vs reservation vs native active separate. Local timeout is UNKNOWN, not permission to retry; observe native tag validity and actual operation. |
| Late native response | Feedback target match and generic tag presence not generation-aware; `_await_confirm` debug-dependent. | Non-debug evidence owner. No late response renews old generation or modifies new target, camera, attempt or resource. RPC lacks nonce: if ambiguity remains, do not claim auto success or cancel unknown manual ownership. |
| Native cancellation / replacement | Release:443-499 can cancel same-owner manual tag and clear unrelated pending from successful call. Native stop no-op. | Validate exact tag ID, template, owner, target and native cancellation legality. Matching tag removal observed separately; native operation can continue. Retire only old local reservation; no guessed effect cancellation. |
| Target retirement | Native tag target removal/expiry; local invalid forced target does not necessarily retire pending. | Retire exact target generation and scan state; if current native task still active, retain bounded uncertainty until actual valid terminal. Never dereference dead target. |
| Companion retirement / replacement | HoundSkullState:33-99 current context, Feedback:159-302 owner and target observations; no-context `_think`:120-205 returns early. | Reconcile exact registered companion identity; old callbacks cannot adopt replacement unit. Clear old target, tag and pending references; no stale native calls. |
| Player death / respawn | Lifecycle:284-469 gameplay transitions and PhysicalInput early no-context. | Same current-owner retirement path for player-unit change, death, respawn, mission/world and session. No replay. |
| Clock and context replacement | ConfigAndContext:619-650 partial clock reset, HoundSkullState:404-416 private scan deadline and mirror. | `invalidate_decoder_scan`:143-157 must retire actual private deadline; clear cached targeting extension and all prior feedback/force/restore state together. |
| Disable / unload | Lifecycle:472-555 disable clears subset; :557-564 unload order reset/log. OrderReliability:267-270 reset only cancel fields. | Lawful matching cancel while owner valid, then release all retained local roots and generation fences; no old native calls after invalidation. Existing native continuing manual operation not force-stopped. |
| Effect and objective completion | Native decoder finish / help / flame events; local status550-573 reflects generic own tag and decoder observation, not exact causal command. | Distinguish exact observed native decoder identity, actual completed decoder, and actual stat readback. Manual or teammate completion updates observed objective, not automatically attributed effect. |

### 3.4 Actual puzzle handoff consumers

`Z/SmartPuzzleSolver.lua:14-31` passes four callbacks into ServoAdapter: request boolean, own-tag predicate, decoder observation, release. `ServoAdapter.lua:3-89` has AWAIT_TAG, TAG_CONFIRMED, CANCEL_SENT, MANUAL, COMPLETE_OBSERVED and bounded 1.5-second local deadlines; `stop` and `manual` release target/owner without serial. `observe_completion` correctly comments that a completed decoder does not prove who caused it. `InputOwner.lua:121-144,205-225` hands off native puzzle input after tag-confirmed and cancel checks. Extend these exact bridge consumers, not a new adapter:

1. Carry optional exact request serial returned by existing SmartPet bridge; legacy boolean means accepted for observation, not success. Preserve compatibility for manual callers.
2. Distinguish observed reservation (preexisting/manual/unknown/auto) from actual native hack of exact decoder ID. Do not let preexisting manual tag be released by timeout.
3. Keep local handoff timeout and manual fallback. Native tag may still retry; suspend duplicate automatic requests for same live context until exact native retirement or owner replacement. Do not treat 1.5s as native terminal.
4. Release only matching old request. Preserve decoder completion observation without causal claim. Invalid target/owner/context releases local references, not native state of a replacement.

### 3.5 State invariants and evidence boundary

Use existing owner state and feedback records, extended with current player/companion/session, target unit/object or level ID, native tag baseline and observed tag ID, local serial, selected command kind and resource/effect facts. These are proposed local receipt fields, not invented native fields. Existing native `hacking_unit_id`, native tag registration and current native state remain authoritative. Distinct states: REQUESTED, RESERVATION_OBSERVED, NATIVE_ACTIVE, EFFECT_OBSERVED, NATIVE_TERMINAL, CANCELED/FAILED/UNKNOWN, RETIRED. Never promote by elapsed time alone. Keep G Medicae/Purgator, improved shooting debit and zero-cost hacking independent. Never interpret autonomous same-target selection as native response proof. No added native stat writes or input owner.

Native RPCs contain no request nonce; client-only attribution can remain unknown, including same-target late responses and teammate/manual decoder completion. This is a precisely bounded runtime evidence limitation, not an uninspected source branch in the named FG_01 omission. Full native/live command, actual stat and context witnesses remain future acceptance. The broader companion objective/talent inventory is not thereby complete.

## 4. Native progress ownership and optimizer correction (N01-PENANCE)

### 4.1 Multi-component objective gap

`A/smart_auto_penance.lua:73-88,101-155` mission identity and bounded refresh, `138-155 current_context` read snapshot; runtime readiness is not revalidated for actual mission key at every consumer before delayed update. `162-177 runtime_target_active` checks open/class/retry state. `179-198 runtime_attempt_available` reads `def.stat_name`, then native `_definitions` and merged user/session config; returns false for multi-stat definitions without stat_name. Direct unlock exception only for veteran unbounced grenade. This is a confirmed gap, not missing native evidence.

Extend existing readiness to choose exact unfinished native stat component(s) using definition.stats, live native stat readback, matching mission/mode/state, actual selected talent/equipment and native include_condition. Missing config/stat/readback -> no automatic opportunity, no negative retry evidence. Preserve native archetype and mission restrictions. Direct unlock remains native achievement state; no fabricated scalar stat.

### 4.2 Attempt admission and observation are different

`capture_attempt:200-209` stores only aggregate progress before cast; `note_attempt:211-218` rejects if pending, captures baseline if absent. This contradicts special Chordclaw pending exception and has no exact native owner. `attempt_effect_active:249-268` can match generic same buff or ability/owned field while an unrelated manual activation exists. `process_attempts:270-313` aggregates progress and clears retry on observed advance, even if not causally related to request. It is not a native stat writer; do not describe it as fabricated native progress. The defect is **attribution and admission**, and unsafe retry/backoff decisions based on incomplete evidence.

Use existing pending attempt table, with exact component, current mission/player/build, pre-admission baseline and current native action or companion serial. Capture only before request. Pass exact existing F/G/weapon/companion owner receipt to note_attempt. No duplicate pending requests. For Chordclaw maintain distinct admitted cast receipts within existing native ten-second objective window, permit another request only after prior input transaction terminal. Separate current objective eligibility, observed stat delta and causal automatic attempt outcome. Unknown/manual progress can update displayed native completion, not prove automation success. On native effect exit wait for fresh appropriate native readback; no false penalty for missing/unavailable stat. Use existing bounded refresh and lifecycle, not another polling scheduler.

Preserve Mortis paths `315-594`, current native managed preset selection/readback and legal talent solver. Do not reopen unrelated completed modules.

### 4.3 Native objective-specific decisions

The JSON `objective_records` carries exact ACH ranges, stat definitions and dependency records, native event references, explicit talent overrides, policy links, prior individually traced FG evidence, source disposition and precise unresolved scope. Literal producer index is explicitly lexical; it is not proof of a qualifying callback. For objectives below actual decisive source semantics are resolved or retained from prior focused batch evidence. Remaining rows are not implementation instructions.

| Objective / native event | Native contract | Required disposition |
|---|---|---|
| cryptic_medicae_saves | ST7489-7516; bt_inject_syringe:194-224 actual help state hogtied, knocked_down, netted, eligible ally needing help and not already assisting | Exact unfinished component; use native Medicae owner, not health gain; preserve emergency protection. |
| cryptic_hacking_solves | ST7518-7565 flags cm_habs, cm_raid, lm_cooling, op_train, expedition. bt_hack_decode_action:70-205 completed hook | Exact current mission/mode, native decoder/owner and stat, not mere tag or decode attempt. |
| cryptic_flamethrower_kills | ST7566-7582 resets on native flame attack start and increments unique_minion_hit; bt_shoot_flames_action:80-91,212-215. Target80. | Actual unique hit events, not kills despite name; existing Purgator owner, no credited predicted hit. |
| cryptic_weapon_malfunction_on_elite_ranged | ST7594+ native malfunction hook, cryptic_buff_templates:1333-1358 native qualifying ranged elite application | Actual granting passive/profile, not mere Arc/discharge identity; existing owner. |
| cryptic_enemies_electrocuted | ST hook_buff checks native buff keyword group electrocuted | Use actual effect eligibility; no predicted stat or repeated duration credit. |
| cryptic_arc_jumps | ST both weapon-chain and Arc-grenade jump hook | Keep separate existing Arc Rifle and grenade owners; only native jump events count. |
| cryptic_chordclaw_kills_combo | ST native elite-Chordclaw kill increases and delayed decrement ten seconds | Exact cast/window, not generic enemy count. Fix pending mismatch. |
| cryptic_use_three_ability_charges / cryptic_use_one_ability_charge | ST actual combat_ability consumption >=2 / ==1, not title or pool balance | Rank only real applicable cost; do not waste charge to force objective. |
| cryptic_precision_stance_weakspot_kills | ST hook_kill ranged, hit_weakspot, cryptic_precision_stance keyword | Existing F04-DOCTRINE + existing targeting. Native active buff and kill readback. |
| cryptic_force_field_ranged_attacks_protection | ST hook_crytic_force_field_hit requires ranged or count_as_ranged_attack | Preserve FG01 personal-field effect gate; native event count only. |
| Cryptic main talent / three combo objectives | ST7870-8033 generated native actual profile talent and whole_mission_won | Existing compound routes and scoring; no forced activation. |
| cryptic_win_in_all_game_modes | ST7835-7869 native mode-specific mission_won flags | Passive mission result, no mode manipulation. |
| cryptic_restore_ability_charges_using_power_generation | ST actual positive combat ability gain + profile cryptic_redline | Native recharge observation, no artificial spending. |
| cryptic_percent_mission_won_with_dissector_stacks | ST whole_mission_won and 90% actual mission play time at required stacks | Native objective known; exact active stack-maintenance and owner not fully closed. |
| Zealot stealth elite/special kills | Prior FG01 native buff and kill predicate, current override exists but policy direct link absent | Add exact base/improved native ability identity only, eligible current melee opportunity, no forced termination. |
| Veteran weakspot Volley Fire | FG01 exact alternate-fire native weakspot event and production preference | Preserve target policy and bind actual effect/readback. |
| FG01 stance/focus/rage/stealth active windows | Prior per-identity native stats and effect contracts retained in JSON | N01 attempt owner and exact readback; no generic F success. |
| FG02 Arc, mines, grenade, boxes, rock, tox | Prior per-identity native producer and talent conditions retained in JSON | Keep native delayed field/hit/kill/cluster distinction; no resource debit == progress. |

### 5. Narrow correction to earlier FG01 shield penance advice

Native `N/scripts/extension_systems/health/psyker_force_field_unit_health_extension.lua:100-107`:

```lua
if self._ability_name == "psyker_force_field_dome" or self._ability_name == "psyker_force_field" then
    local player_unit_spawn_manager = Managers.state.player_unit_spawn
    local owner = player_unit_spawn_manager:owner(self._owner_unit)
    Managers.stats:record_private("hook_psyker_shield_damage_taken", owner, self._damage_taken_total)
end
```

The improved wall is explicitly **not** counted by this source. ST5905-5919 accumulates the actual native reported damage. Existing `applicability.shield_damage_talents:530-535` intentionally excludes extra-charge improved wall unless sphere branch; SmartAbilitiesPolicy:206 includes base wall and dome only; `shield_damage_pending:230-248` matches this contract. Preserve all three. Supersede only FG01's recommendation to add improved wall to this penance. Keep every independently confirmed improved-wall activation, placement, resource and terminal fix. Do not make a native-stat modification to force improved wall to count.

## 6. Veteran Make Every Shot Count (N02-ACCURACY)

### 6.1 Exact native objective

ACH2716-2730 `veteran_2_no_missed_shots_empty_ammo`: increasing stat `veteran_accuracy_at_end_of_mission_with_no_ammo_left`, target90. ST4412-4434 native Veteran/difficulty4 inclusion, `whole_mission_won`, read native accuracy and remaining_secondary_ammo, set to max only if remaining == 0. ST1636-1650 native whole_mission_won forwards mission_won only joined_at <= 0.2. Native difficulty requirement and successful whole-mission result remain authoritative. No completion from local accuracy or ammo projection.

ST269-328: `hook_ranged_attack_concluded` increments shots_fired once, shots_missed if not hit_minion, accuracy rounded from actual counts. ST3974-3997: `remaining_secondary_ammo` updates only on hook_ammo_consumed for slot_secondary, using current clip + reserve. Default0 does not prove actual empty inventory. Reload transfer/pickup and zero-cost effects cannot be assumed to update this stat. Require native final evidence and live inventory zero, not stale/default zero.

### 6.2 Native emission, cost and conclusion

`N/scripts/extension_systems/weapon/actions/action_shoot.lua:244-374,402-480`: actual selected fire configuration; preparation vs `_shoot`, fire-state advance, native emission; native damage only on non-resim route as appropriate. 481-565 native charge fraction cost rounding, critical/talent free/reduced/doubled cost, clamped clip debit. Hook ammo cost argument may not equal real debited amount. Native free branch can omit ammo-consumed hook. 653-714 terminal; 1168-1178 only valid `_shot_result.data_valid` triggers native conclusion; 1252-1254 selected special configuration.

`action_shoot_hit_scan.lua:229-235` actual valid direct shot result. `action_shoot_pellets.lua:151-242,730-743,824-859`: multiple frames of pellets accumulate one per-shell shot result/conclusion, not a count per pellet. `action_shoot_projectile.lua:28-75`: native dispatch but no matching valid shot-result population in this path; preserve conservative exclusion. Do not infer native accuracy event from projectile creation, explosion, conditional effect, predicted damage or native action start.

### 6.3 Current production contract and demonstrated omission

`A/veteran_accuracy_finish.lua:106-131` live secondary clip/reserve/current action snapshot; `132-147` native stats; `150-161` projects remaining ammo as possible miss count, `212-233` whole-mission and class/active context gate; `261-274` native finale arm; `316-322` explicit opt-in/advisory separation. Preserve those safeguards. `primary_offer:324-372` currently admits only uncharged, nonexplosive, observed single configuration, no active special and nominal ammo usage==1, single hitscan, finite native hitscan burst or exact one-round auto stop, and single shell with native pellet configuration. `374-382` pending token; `primary_observed:397-408` matches action/new context/start and terminal count for multi-round/auto. `settle_shot:282-314` requires fired==rounds, missed<=rounds, spent==rounds, native remaining==live total and native rounded accuracy; one-round path does not uniformly require exact native terminal. `410-467` update may clear waiting on readiness/optout before native terminal. Aggregate delta does not prove exact native event identity when concurrent/manual changes occur.

`R/ResponsiveTrigger.lua:140-162,221-312` existing request/terminal owner. `SmartAimingTriggerAndLedger.lua:507-575,619-780` existing caller and receipt consumption; `SmartFireCycle.lua:296-314,424-500` actual selected configuration/native cycle. Extend R01-NATIVE-RECEIPT, not another observation hook or writer. The exact existing action/controller owner must carry native conclusion/debit fields; lack of exact correlated evidence -> UNKNOWN and no new auto request.

### 6.4 Function-level implementation

- Replace the conflated logical condition in `settle_shot`, not native counters. Pending record holds bounded worst-case concluded attacks, actual emission and conclusion occurrence identities, selected native configuration, actual ammo debit(s) independent of conclusion count, pre-request clip/reserve/native stats and exact current owner/generation. Use current R01 receipt stream and native stat readback. Positive actual ammo debit may be >1 per native attack. Zero debit can be a real free attack; do not treat as fake positive spend or deliberately farm it. Exact bounded count required for safety projection; if native minimum hold can force additional emissions, reserve them or exclude that mode. Never assume one ammo unit per attack. No second request until terminal/settlement.
- Extend `primary_offer` only when actual eligible Veteran secondary item, current exact selected mode, native action admission, worst-case concluded-attack cardinality and native terminal are demonstrable. Keep current conservative exclusions while unknown. Extend existing charge controller only after exact charged cost/conclusion; do not bypass Peril/heat/defense/physical controls. For finite pellet burst require complete per-shell multi-frame native conclusion and exact terminal; not a generic burst marker. For multi-config/dual alternating require selected index and each ordered config receipt, not fixed generic profile. Native special loading and actual attack debit independent.
- `primary_observed` and ResponsiveTrigger must consume existing exact native receipt (not only context/start) and report native terminal/actual occurrence count. Distinguish canceled, partially concluded, failed, and unknown. Native stat fired/missed delta agrees with actual concluded events; compare actual ammo debit against live total change, separately detect reload/transfer/pickup/manual/zero cost. Any uncorrelated concurrent changes -> no auto settlement claim. Retain actual native hit_minion, no geometry inference.
- `API.update`/optout/equipment/defense changes retire emission permission immediately, not abandon current native receipt. Fence old active generation until native terminal or explicit UNKNOWN. Never replay a physical command. No action on retired context. Keep default opt-in off, actual whole-mission participation and final native win/difficulty/accuracy/zero ammo objective gate.

### 6.5 Mode-level boundaries from all RANGED batches

The `accuracy_mode_records` ledger retains all 65 original identities, exact prior native fire contracts, action ranges and actual selected configuration fields indexed from the supplied source. It does not duplicate matrix rows. 282 literal action records include firing, charge/reload, utility/contact and transition actions, not 282 distinct attacks. Key distinctions preserved:

| Native mode | Adjudicated shared contract |
|---|---|
| Direct single hitscan, one-unit cost | Existing conditional route; require exact native conclusion/debit and terminal. |
| Nonunit ammo (e.g. actual Lasgun and Laspistol routes) | Native concluded attack count independent of requested/debited ammo. Conditional extension only. |
| Finite native hitscan burst | Reserve all forced attacks, exact selected configuration and terminal, no incomplete burst counted as full. |
| Native automatic stop | Current only if exact native interval, minimum-hold and terminal prove stop; Lasgun P3 hip forced minimum hold is not one-round safe. |
| Native single shell | Aggregate pellet result; one conclusion regardless pellet count and frames. |
| Finite pellet burst, double barrel / alternate shell | Require exact per-shell conclusion, current ammo/configuration, forced count and terminal; do not assume two barrels or two ammo cost implies two native attacks. |
| Dual-wield/multi-config | Exact alternating/selected index and native event/debit; existing exclusion stays until proof. |
| Lasgun P2 charge | Current charge owner and actual rounded/clamped cost, native direct conclusion; no fixed charge threshold. |
| Arc, bolt, phosphor, needle, plasma conditional effects | Preserve direct-result vs secondary/chain/explosion/chemical/heat distinction. No broad eligibility from name or projected effects. |
| Projectile, flamer gas, utility/contact | Keep excluded without valid exact native conclusion; separate utility/reload/transfer from attacks. |
| Staff Peril and delegated Missile Launcher | Not ordinary secondary ammo drain. Preserve existing specialist/delegated owners. |
| Ogryn weapons and other class-specific native templates | No assumed Veteran backend/equipment eligibility. Native live player/slot/class required. |
| Needle Pistol M3 | Existing externally blocked obtainable backend identity; no guessed mapping. Laspistol P1 M2 UI alias remains unassigned. |

The full generated/inherited and exact per-selected-configuration admission and cardinality audit is still incomplete. Retain current exclusions for any not explicitly demonstrated by the prior RANGED source evidence and the exact native event contract. This is a source-investigation gap, not a request for speculative implementation. See section 8.

## 7. Native objective accounting and unresolved source scope

The companion JSON contains 160 indexed native objective entries, each with original achievement identity, actual definition and lines, actual stat definitions and nested stat dependencies where literal, explicit generated-family references where available, native event reference keys, current explicit talent override and policy link where present, and prior FG objective evidence. Generated/general objectives outside this bounded inventory require further reconciliation. The original achievement source is authoritative; a display name, generic event match or loc_variable is not proof of mandatory native talent or active effect.

Confirmed dispositions are limited to individually established current defect contracts or retained prior exact FG findings. No source-resolvable question is relabeled as an external blocker. For each unresolved objective record, the JSON lists exact native stat identities, producer-index keys, production functions still requiring reconciliation and reason. Native event-reference index distinguishes literal `record` calls from mere textual references; no causal claim from a match. General generator index identifies actual declared families requiring scope reconciliation; dynamic generator patterns beyond the literal index are not claimed covered.

## 8. Acceptance and residual source investigation

`validation/harness/direct.py:41-72` existing current-only registry reads B16_EXPECTED_CASES_143.json and EXTRA_INVENTORY_143.json plus explicit additions. Existing `test_fg16.lua:66,163-185,237-276` relevant partial camera/admission/penance-related scaffolding is retained, not promoted to full native penance evidence. This batch identifies proposed exact new registrations/assertions in A03-FG and A05-MATRIX; no claim that proposed IDs exist. Native current evidence must independently show exact active owner, native build/effect, stat before/after, terminal and uncertainty. Distinct native fire receipt occurrences required by A02-FIRE; do not reuse historical marker or generic PASS. Full acceptance-infrastructure audit remains separate.

Outstanding static work (not transferred as implementation claims):

- Requirements 28/29/30: 117 indexed objective entries remain source incomplete; their exact native stat and producer references and actual current consumer functions are in INVENTORY_DELTA.json. Need full individual native inclusion/talent graph, qualifying producer and active-owner mapping for remaining objectives, including all applicable generated/general families not completely reconciled. Native stat definition is not full callback semantics.
- Requirement 31: exact per-selected-configuration eligibility, inherited/generated branches, timing/minimum-hold, resource/critical/talent costs and actual native conclusion path for every excluded mode not fully adjudicated. All 65 weapon keys are accounted and prior four RANGED results retained; the indexed literal action fields and general native conclusion model do not close this source investigation. Do not enable excluded modes on that basis.
- Named FG_01 replacement/late-response lifecycle omission is closed; broader companion objective coverage and native runtime attribution remain separate. No item identity blocker is claimed for the delegated Servo Skull.
- Exact objective-to-current-only case mappings for unresolved objectives and full acceptance infrastructure remain pending. Do not generate fake cases/receipts or rewrite original gates.

## 9. Implementation merge and future workflow

Add nine production extensions and three acceptance extensions by exact parent unit ID. No new controller or production unit. Preserve all earlier parent contracts, except the precise improved-wall penance correction. Parent priority preserved; prior batch priority discrepancies are not silently overwritten. Preserve all 199 inventory rows, all 50 requirements, 71/1846 melee, 65/1560 ranged, 2286 historical fire observations, 56 historical full F/G routes, six active delegated, one inactive, four separate historical input-contract rows, 19 gates, 81 SMM and 40 replays, 170 benchmark, 20 equal work, 12 profiling and seven determinism definitions. The objective ledger is supplemental, not a denominator expansion.

Before every change check latest actual branch/local work; this ZIP is not reset target. After each coherent production change update CURRENT_SCOPE_143.json and WORK_STATE.md, commit and immediately push to smartfamily-143-b18 before next change. Keep acceptance infrastructure separate; no validation before/after commit. Preserve AGENTS.md workflow, existing complete install and separately authorized private final packaging exception. No B19, historical baseline, or release approval. Source-only decisions do not imply live/compiled or performance PASS.

## Appendix A - indexed individual objective dispositions

See corresponding exact source and native event/dependency entries in INVENTORY_DELTA.json. The table is an accounting index, not independent per-objective behavioral proof.

| Native achievement | ACH lines | Status |
|---|---|---|
| `veteran_2_easy_1` | 442-451 | SOURCE_INVESTIGATION_INCOMPLETE |
| `veteran_2_easy_2` | 452-461 | SOURCE_INVESTIGATION_INCOMPLETE |
| `veteran_infiltrate_supress` | 462-471 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `veteran_voice_of_command_toughness_given` | 472-481 | SOURCE_INVESTIGATION_INCOMPLETE |
| `veteran_enemies_killed_with_max_focus_fire` | 482-491 | SOURCE_INVESTIGATION_INCOMPLETE |
| `veteran_krak_grenade_kills` | 492-501 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `veteran_smoke_grenade_engulfed` | 502-511 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `veteran_kills_with_improved_tag` | 512-521 | SOURCE_INVESTIGATION_INCOMPLETE |
| `veteran_weapon_switch_passive_keystone_kills` | 522-531 | SOURCE_INVESTIGATION_INCOMPLETE |
| `veteran_team_damage_aura_amplified` | 532-541 | SOURCE_INVESTIGATION_INCOMPLETE |
| `veteran_team_movement_aura_amplified` | 542-551 | SOURCE_INVESTIGATION_INCOMPLETE |
| `veteran_2_medium_1` | 552-561 | SOURCE_INVESTIGATION_INCOMPLETE |
| `veteran_2_medium_2` | 562-574 | SOURCE_INVESTIGATION_INCOMPLETE |
| `veteran_2_hard_1` | 575-587 | SOURCE_INVESTIGATION_INCOMPLETE |
| `veteran_2_hard_2` | 588-600 | SOURCE_INVESTIGATION_INCOMPLETE |
| `zealot_2_easy_1` | 679-688 | SOURCE_INVESTIGATION_INCOMPLETE |
| `zealot_2_easy_2` | 689-698 | SOURCE_INVESTIGATION_INCOMPLETE |
| `zealot_elite_or_special_kills_with_shroudfield` | 699-708 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `zealot_team_toughness_restored_with_chorus` | 709-718 | SOURCE_INVESTIGATION_INCOMPLETE |
| `zealot_elite_or_special_kills_during_fanatic_rage` | 719-728 | SOURCE_INVESTIGATION_INCOMPLETE |
| `zealot_kills_during_movement_keystone_activated` | 729-738 | SOURCE_INVESTIGATION_INCOMPLETE |
| `zealot_elite_or_special_kills_with_blade_of_faith` | 739-748 | SOURCE_INVESTIGATION_INCOMPLETE |
| `zealot_kills_with_fire_grenade` | 749-758 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `zealot_aura_backstab_kills_while_alone` | 759-768 | SOURCE_INVESTIGATION_INCOMPLETE |
| `zealot_aura_toughness_damage_reduced` | 769-778 | SOURCE_INVESTIGATION_INCOMPLETE |
| `zealot_aura_corruption_healed` | 779-788 | SOURCE_INVESTIGATION_INCOMPLETE |
| `zealot_2_medium_1` | 789-798 | SOURCE_INVESTIGATION_INCOMPLETE |
| `zealot_2_medium_2` | 799-811 | SOURCE_INVESTIGATION_INCOMPLETE |
| `zealot_2_hard_1` | 812-821 | SOURCE_INVESTIGATION_INCOMPLETE |
| `zealot_2_hard_2` | 822-831 | SOURCE_INVESTIGATION_INCOMPLETE |
| `psyker_2_easy_1` | 910-919 | SOURCE_INVESTIGATION_INCOMPLETE |
| `psyker_2_easy_2` | 920-929 | SOURCE_INVESTIGATION_INCOMPLETE |
| `psyker_2_medium_1` | 930-939 | SOURCE_INVESTIGATION_INCOMPLETE |
| `psyker_2_medium_2` | 940-949 | SOURCE_INVESTIGATION_INCOMPLETE |
| `psyker_2_hard_1` | 950-959 | SOURCE_INVESTIGATION_INCOMPLETE |
| `psyker_2_hard_2` | 960-969 | SOURCE_INVESTIGATION_INCOMPLETE |
| `psyker_elite_or_special_kills_with_assail` | 970-979 | SOURCE_INVESTIGATION_INCOMPLETE |
| `psyker_kills_during_overcharge_stance` | 980-989 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `psyker_kills_with_empowered_abilites` | 990-999 | SOURCE_INVESTIGATION_INCOMPLETE |
| `psyker_time_at_max_unnatural` | 1000-1009 | SOURCE_INVESTIGATION_INCOMPLETE |
| `psyker_damage_blocked_with_shield` | 1010-1019 | REVIEWED_NO_CHANGE |
| `psyker_team_elite_aura_kills` | 1020-1029 | SOURCE_INVESTIGATION_INCOMPLETE |
| `psyker_team_cooldown_reduced` | 1030-1039 | SOURCE_INVESTIGATION_INCOMPLETE |
| `psyker_team_critical_hits` | 1040-1049 | SOURCE_INVESTIGATION_INCOMPLETE |
| `psyker_threshold_kills_reached_with_grenade_chain` | 1050-1059 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_2_easy_1` | 1138-1147 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_2_easy_2` | 1148-1157 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_2_medium_1` | 1158-1170 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_2_medium_2` | 1171-1183 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_2_hard_1` | 1184-1196 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_2_hard_2` | 1197-1209 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_taunt_shout_hit` | 1210-1219 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_grenade_rock_elites_or_specialists` | 1220-1229 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `ogryn_grenade_frag_group_of_enemies` | 1230-1242 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `ogryn_kills_during_max_stacks_heavy_hitter` | 1243-1252 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_kills_during_barrage_threshold` | 1253-1265 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `ogryn_feel_no_pain_kills_at_max` | 1266-1278 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_leadbelcher_free_shot` | 1279-1288 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_team_heavy_aura_kills` | 1289-1298 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_team_suppressed_aura_kills` | 1299-1308 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_team_toughness_restored_aura` | 1309-1318 | SOURCE_INVESTIGATION_INCOMPLETE |
| `adamant_team_staggered_enemies_aura_kills` | 1422-1431 | SOURCE_INVESTIGATION_INCOMPLETE |
| `adamant_team_wield_speed_aura_kills` | 1432-1441 | SOURCE_INVESTIGATION_INCOMPLETE |
| `adamant_team_companion_in_coherency_kills` | 1442-1451 | SOURCE_INVESTIGATION_INCOMPLETE |
| `adamant_time_enemies_electrocuted_by_shockmine` | 1452-1461 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `adamant_enemies_affected_by_buff_drone` | 1462-1471 | SOURCE_INVESTIGATION_INCOMPLETE |
| `adamant_time_allies_buffed_by_buff_drone` | 1472-1481 | SOURCE_INVESTIGATION_INCOMPLETE |
| `adamant_enemies_killed_during_stance` | 1482-1495 | SOURCE_INVESTIGATION_INCOMPLETE |
| `adamant_enemies_staggered_during_charge` | 1496-1509 | SOURCE_INVESTIGATION_INCOMPLETE |
| `adamant_monsters_staggered_by_whistle_explosion` | 1510-1523 | SOURCE_INVESTIGATION_INCOMPLETE |
| `adamant_cluster_of_enemies_killed_with_grenade` | 1524-1538 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `adamant_companion_pounced_special_enemies` | 1539-1551 | SOURCE_INVESTIGATION_INCOMPLETE |
| `adamant_companion_knocked_away_special_enemies` | 1552-1564 | SOURCE_INVESTIGATION_INCOMPLETE |
| `adamant_killed_enemies_pounced_by_companion` | 1565-1577 | SOURCE_INVESTIGATION_INCOMPLETE |
| `adamant_killed_electrocuted_enemies` | 1578-1590 | SOURCE_INVESTIGATION_INCOMPLETE |
| `adamant_saved_by_companion_from_disabling_hound` | 1591-1598 | SOURCE_INVESTIGATION_INCOMPLETE |
| `adamant_pet_companion` | 1599-1606 | SOURCE_INVESTIGATION_INCOMPLETE |
| `adamant_blocked_attack_from_unique_enemies` | 1607-1619 | SOURCE_INVESTIGATION_INCOMPLETE |
| `adamant_killed_enemies_marked_by_execution_order` | 1620-1633 | SOURCE_INVESTIGATION_INCOMPLETE |
| `adamant_melee_kills_with_terminus_warrant` | 1634-1647 | SOURCE_INVESTIGATION_INCOMPLETE |
| `adamant_ranged_kills_with_terminus_warrant` | 1648-1661 | SOURCE_INVESTIGATION_INCOMPLETE |
| `adamant_time_at_max_forceful_stacks` | 1662-1675 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_gunslinger_aura` | 1738-1751 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_ruffian_aura` | 1752-1765 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_anarchist_aura` | 1766-1779 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_enemies_hit_by_flash_grenade_1` | 1780-1795 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_enemies_hit_by_flash_grenade_2` | 1796-1811 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_enemies_killed_by_missile_launcher_1` | 1812-1826 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_enemies_killed_by_missile_launcher_2` | 1827-1841 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_enemies_affected_by_chem_bomb_1` | 1842-1856 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `broker_enemies_affected_by_chem_bomb_2` | 1857-1871 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `broker_enemies_killed_with_focus_mode` | 1872-1885 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `broker_attacks_dodged_in_focus_mode` | 1886-1899 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `broker_deal_damage_in_punk_rage` | 1900-1913 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `broker_stay_in_punk_rage` | 1914-1927 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `broker_deploy_stimm_field` | 1928-1941 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_buff_allies_chem_field` | 1942-1955 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_gunslinger_keystone_a` | 1956-1970 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_gunslinger_keystone_b` | 1971-1985 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_ruffian_keystone_a` | 1986-2000 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_ruffian_keystone_b` | 2001-2015 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_anarchist_keystone_a` | 2016-2030 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_anarchist_keystone_b` | 2031-2045 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_stimm_celerity_potency` | 2046-2061 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_stimm_hit_weakspots` | 2062-2075 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_stimm_combat_potency` | 2076-2091 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_stimm_heavy_attack_kills` | 2092-2105 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_stimm_durability_potency` | 2106-2121 | SOURCE_INVESTIGATION_INCOMPLETE |
| `broker_stimm_apply_toxin` | 2122-2135 | SOURCE_INVESTIGATION_INCOMPLETE |
| `cryptic_medicae_saves` | 2198-2223 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `cryptic_hacking_solves` | 2224-2257 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `cryptic_flamethrower_kills` | 2258-2270 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `cryptic_overload_stacking` | 2271-2283 | SOURCE_INVESTIGATION_INCOMPLETE |
| `cryptic_weapon_malfunction_on_elite_ranged` | 2284-2296 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `cryptic_enemies_electrocuted` | 2297-2309 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `cryptic_arc_jumps` | 2310-2322 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `cryptic_chordclaw_kills_combo` | 2323-2336 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `cryptic_melee_weapons_mastery` | 2337-2362 | REVIEWED_NO_CHANGE |
| `cryptic_ranged_weapons_mastery` | 2363-2388 | REVIEWED_NO_CHANGE |
| `cryptic_use_three_ability_charges` | 2389-2402 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `cryptic_use_one_ability_charge` | 2403-2415 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `cryptic_precision_stance_weakspot_kills` | 2416-2428 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `cryptic_complete_mission_with_all_main_talents` | 2493-2505 | IMPLEMENTED_AWAITING_VALIDATION |
| `cryptic_force_field_ranged_attacks_protection` | 2506-2518 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `cryptic_win_in_all_game_modes` | 2519-2544 | REVIEWED_NO_CHANGE |
| `cryptic_win_using_overload_keystone_and_abilities_combo` | 2545-2570 | IMPLEMENTED_AWAITING_VALIDATION |
| `cryptic_win_using_power_generation_keystone_and_abilities_combo` | 2571-2596 | IMPLEMENTED_AWAITING_VALIDATION |
| `cryptic_win_using_dissector_keystone_and_abilities_combo` | 2597-2622 | IMPLEMENTED_AWAITING_VALIDATION |
| `cryptic_restore_ability_charges_using_power_generation` | 2623-2635 | REVIEWED_NO_CHANGE |
| `cryptic_percent_mission_won_with_dissector_stacks` | 2636-2651 | SOURCE_INVESTIGATION_INCOMPLETE |
| `veteran_2_weakspot_hits_during_volley_fire_alternate_fire` | 2659-2670 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `veteran_2_unbounced_grenade_kills` | 2671-2681 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `veteran_2_kills_with_last_round_in_mag` | 2682-2693 | SOURCE_INVESTIGATION_INCOMPLETE |
| `veteran_2_no_melee_damage_taken` | 2694-2703 | SOURCE_INVESTIGATION_INCOMPLETE |
| `veteran_2_elite_weakspot_kills_during_volley_fire_alternate_fire` | 2704-2715 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `veteran_2_no_missed_shots_empty_ammo` | 2716-2730 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `zealot_2_stagger_sniper_with_grenade_distance` | 2738-2749 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `zelot_2_kill_mutant_charger_with_melee_while_dashing` | 2750-2761 | SOURCE_INVESTIGATION_INCOMPLETE |
| `zealot_2_kills_of_shocked_enemies_last_15` | 2762-2776 | SOURCE_INVESTIGATION_INCOMPLETE |
| `zealot_2_not_use_ranged_attacks` | 2777-2788 | SOURCE_INVESTIGATION_INCOMPLETE |
| `zealot_2_healed_up_after_resisting_death` | 2789-2798 | SOURCE_INVESTIGATION_INCOMPLETE |
| `zealot_2_health_on_last_segment_enough_during_mission` | 2799-2814 | SOURCE_INVESTIGATION_INCOMPLETE |
| `psyker_2_smite_hound_mid_leap` | 2822-2833 | SOURCE_INVESTIGATION_INCOMPLETE |
| `psyker_2_edge_kills_last_2_sec` | 2834-2848 | SOURCE_INVESTIGATION_INCOMPLETE |
| `psyker_2_stay_at_max_souls_for_duration` | 2849-2860 | SOURCE_INVESTIGATION_INCOMPLETE |
| `psyker_2_perils_of_the_warp_elite_kills` | 2861-2871 | SOURCE_INVESTIGATION_INCOMPLETE |
| `psyker_2_elite_or_special_kills_with_smite_last_10_sec` | 2872-2886 | SOURCE_INVESTIGATION_INCOMPLETE |
| `psyker_2_kill_boss_solo_with_smite` | 2887-2898 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_2_bull_rushed_charging_ogryn` | 2905-2912 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_2_killed_corruptor_with_grenade_impact` | 2913-2924 | CONFIRMED_PRODUCTION_CHANGE_REQUIRED |
| `ogryn_2_win_with_coherency_all_alive_units` | 2925-2939 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_2_bull_rushed_100_enemies` | 2940-2951 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_2_bull_rushed_70_within_25_seconds` | 2952-2966 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_2_bull_rushed_4_ogryns` | 2967-2978 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_gunner_melee` | 3387-3396 | SOURCE_INVESTIGATION_INCOMPLETE |
| `ogryn_gunner_shot_dodged` | 3532-3541 | SOURCE_INVESTIGATION_INCOMPLETE |
| `consecutive_headshots` | 5391-5400 | SOURCE_INVESTIGATION_INCOMPLETE |
| `fast_headshot_1` | 5445-5460 | SOURCE_INVESTIGATION_INCOMPLETE |
| `fast_headshot_2` | 5445-5460 | SOURCE_INVESTIGATION_INCOMPLETE |
| `fast_headshot_3` | 5445-5460 | SOURCE_INVESTIGATION_INCOMPLETE |

## Appendix B - exact original weapon keys included in N02 action index

| Identity | Native action entries indexed |
|---|---:|
| `arc_rifle_p1_m1` | 3 |
| `autogun_p1_m1` | 5 |
| `autogun_p1_m2` | 5 |
| `autogun_p1_m3` | 5 |
| `autogun_p2_m1` | 3 |
| `autogun_p2_m2` | 3 |
| `autogun_p2_m3` | 3 |
| `autogun_p3_m1` | 3 |
| `autogun_p3_m2` | 5 |
| `autogun_p3_m3` | 3 |
| `autopistol_p1_m1` | 5 |
| `bolter_p1_m1` | 3 |
| `bolter_p1_m2` | 3 |
| `boltpistol_p1_m1` | 3 |
| `boltpistol_p1_m2` | 3 |
| `dual_autopistols_p1_m1` | 3 |
| `missile_launcher` | 4 |
| `dual_stubpistols_p1_m1` | 7 |
| `flamer_p1_m1` | 3 |
| `forcestaff_p1_m1` | 2 |
| `forcestaff_p2_m1` | 4 |
| `forcestaff_p3_m1` | 3 |
| `forcestaff_p4_m1` | 3 |
| `galvanic_rifle_p1_m1` | 5 |
| `ogryn_gauntlet_p1_m1` | 4 |
| `lasgun_p1_m1` | 5 |
| `lasgun_p1_m2` | 5 |
| `lasgun_p1_m3` | 5 |
| `lasgun_p2_m1` | 5 |
| `lasgun_p2_m2` | 5 |
| `lasgun_p2_m3` | 5 |
| `lasgun_p3_m1` | 5 |
| `lasgun_p3_m2` | 5 |
| `lasgun_p3_m3` | 5 |
| `laspistol_p1_m1` | 3 |
| `laspistol_p1_m3` | 3 |
| `ogryn_heavystubber_p1_m1` | 4 |
| `ogryn_heavystubber_p1_m2` | 4 |
| `ogryn_heavystubber_p1_m3` | 4 |
| `ogryn_heavystubber_p2_m1` | 5 |
| `ogryn_heavystubber_p2_m2` | 5 |
| `ogryn_heavystubber_p2_m3` | 5 |
| `phosphor_pistol_p1_m1` | 5 |
| `plasmagun_p1_m1` | 7 |
| `plasmagun_p1_m2` | 7 |
| `ogryn_rippergun_p1_m1` | 4 |
| `ogryn_rippergun_p1_m2` | 4 |
| `ogryn_rippergun_p1_m3` | 4 |
| `ogryn_thumper_p1_m1` | 3 |
| `ogryn_thumper_p1_m2` | 3 |
| `ogryn_thumper_p1_m3` | 3 |
| `shotgun_p1_m1` | 6 |
| `shotgun_p1_m2` | 6 |
| `shotgun_p1_m3` | 6 |
| `shotgun_p2_m1` | 3 |
| `shotgun_p2_m3` | 3 |
| `shotgun_p3_m1` | 8 |
| `shotgun_p4_m1` | 8 |
| `shotgun_p4_m2` | 8 |
| `shotpistol_shield_p1_m1` | 4 |
| `stubrevolver_p1_m1` | 4 |
| `stubrevolver_p1_m2` | 3 |
| `needlepistol_p1_m1` | 4 |
| `needlepistol_p1_m2` | 4 |
| `needlepistol_p1_m3` | 4 |

Full source-file SHA-256 provenance, exact original inventory key, and machine-readable additive implementation units accompany this report.
