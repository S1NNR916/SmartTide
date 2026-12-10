# OFFLINE41 - AutoLoot implementation report (B18)

## Authorization and baseline
Approved any missing native grenade charge; no threshold or artificial pickup wait; no camera assistance. Exact OFFLINE40 `142960ad48fc4931503f06362937fbeba2ba1f127014dbe203bb9492b878f9a1`; predecessor READ ONLY audit and 53 cases unchanged. Three existing AutoLoot Lua files changed, plus generated BetterInventory marker. No native source, installed game, account, saved settings or load order change. No executable acceptance.

## Native authority and actual design
- `scripts/extension_systems/interaction/interactor_extension.lua`: original selection returns (including nil and native zero), current component and `can_interact`, fixed_update, `_start_interaction_timer`, `cancel_interaction`, actual native duration and state. No orientation or target writes. Parser may precede native reselection: a qualified local selection is not a guaranteed server target.
- `scripts/managers/player/player_game_states/human_input_handler.lua`, `scripts/extension_systems/input/human_unit_input.lua` and `player_unit_input_extension.lua`: actual `_frame`, buffer index and local input handler identity; one delivered edge. Native resimulation state qualifies frame ownership. No custom time-based reissue.
- `scripts/extension_systems/interaction/interactee_extension.lua` and `interactee_system.lua`: host native `stopped` and client server-origin RPC separated from local START/cancel. RPC has no AutoLoot nonce; never call a local START a confirmed pickup. A client uncertain delivered same-object edge stays fenced; different eligible object can proceed. Correlated host negative plus native departure may permit a new edge on same extension. No forced native cancel or hold-duration cap.
- `scripts/extension_systems/interaction/interactions/grenade_interaction.lua` and `scripts/extension_systems/ability/player_unit_ability_extension.lua`: actual equipped `grenade_ability`, `uses_ability_charges`, finite integral current/max, missing charge. Native `can_interact` retains disabled/talent requirements. Faith has continuous shared resource and cannot be restored by ordinary grenade pickup. Exact `small_grenade` only.
- `scripts/managers/game_mode/game_modes/game_mode_expedition.lua`, `scripts/utilities/expeditions/expedition_store_handler.lua`, native generation handler: no automatic E in active/unknown safe-zone, including free items there, because parser and native reselect are distinct. Outside it qualify actual map, section catalog, host stocked witness or positive non-store origin. A free client item that is also sold may remain manual-only when provenance unavailable. Manual purchases unchanged. This deliberately conservative limitation needs independent runtime evidence.
- Existing Core readiness, medical/deployment and optional puzzle ownership, reload protection, native action filter, manual E precedence. Exact crate handoff no timer. Preserve ammunition thresholds (small/large, 1pp grace, reserve-room), Havoc/native ammo modifiers, four native Stimms, pocketable constraints, ordinary materials, free supported expedition loot and chests; unknown crate charges rejected. No new scanner, no camera motion or native state writes.
- `UnitSpawnerManager.init` only creates hotjoin flag when a session exists. Qualify actual session identity and completed sync; no-session authoritative host branch requires server manager and spawner. No guessed readiness.

## Timing and ownership
Removed the global 0.55 s cooldown, post-manual 0.15 s, post-stop 0.10/0.20 s, request/hold TTL 0.90/2.00 s, START 0.30 s attribution window, 1.25/1.75 s authority grace and 0.25 s candidate TTL. Existing informational ping and diagnostic throttles remain; these do not gate pickup admission. Native selection, context/owner, actual frame, native waiting/active state and exact extension determine validity. `DELIVERED`, `LOCAL_START`, `NATIVE_TERMINAL` diagnostic messages distinguish evidence. A native terminal does not guarantee request attribution after manual takeover. Native chest activation and interaction timers unchanged. No measured latency or performance claim.

## Per-finding implementation
| Finding | Disposition | Production functions | Implemented | Remaining |
|---|---|---|---|---|
| AL40-01 | IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION | should_pickup_grenade; AutoLoot_data; AutoLoot_localization | Removed unused threshold and EN/PL help. Any missing native integer charge, actual equipped slot and live native class predicate; full/unknown rejected. Legacy saved key ignored without writes. | Live ability/talent states require external evidence. |
| AL40-02 | IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION | proximity_candidate_enabled; arm_pickup; observe_selection41 | small_grenade participates in the native selected path and same eligibility is used by HUD fallback. | Actual native selection remains mandatory. |
| AL40-03 | IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION | arm_proximity_candidate; same41; eligible51; arm_pickup | Exact unit/extension/owner/type/actor node; node zero accepted only when native produced it, missing node rejected. Original four native selection returns preserved. | Physical native bounds and asset variants unchanged. |
| AL40-04 | PARTIAL_SOURCE_CORRECTED | eligible51; current_auto_candidate; HumanInputHandler._parse_input | Rechecks current waiting state, exact selection, category, native can_interact, action schema, UI/owner/reload and electrification before one existing input edge. | Native selection refresh after input parsing can change target; no false same-frame authoritative admission claim. Actual latency/reselection traces pending. |
| AL40-05 | PARTIAL_SOURCE_CORRECTED | known_free41; proximity_candidate_enabled; eligible51 | Requires known free status at arming and delivery. Active/unknown Expedition safe-zone blocks auto E; outside it checks current native store map, catalog and known origin. Manual purchase untouched. | Some free objects in/near stores and client ambiguous origins are conservatively skipped. No exhaustive runtime no-purchase proof without server-side provenance and target-reselection evidence. |
| AL40-06 | PARTIAL_SOURCE_CORRECTED | HumanInputHandler._parse_input; InteractorExtension.fixed_update; _start_interaction_timer; cancel_interaction; InteracteeSystem.rpc_interaction_stopped; observe_terminal41 | Live exact active hold and native duration; local START/cancel distinct from host native stop and server-origin RPC. One edge fenced until native observation; manual takeover yields. | RPC lacks request nonce; correlation after delayed or manual operation is ambiguous, not proof of automatic success. |
| AL40-07 | PARTIAL_SOURCE_CORRECTED | context41; fence51; retire41; main_time; observe_terminal41 | No fabricated clock zero; context includes local owner, manager/spawner/session, handler and extension. Stale callbacks cannot replace newer same-object witness; unresolved client fence retained. | Connection and delayed receipt evidence remains external; some ambiguous same-object retries intentionally manual only. |
| AL40-08 | IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION | external_interaction_owner_active; prioritize_deployed_ammo; fresh_deployed_ammo_forced | Actual enabled and published Core provider, medical/deployment ownership, optional enabled puzzle API and exact handoff. Unknown blocks synthetic edge, manual preserved. | Coexistence in live game and handoff scheduling not executed. |
| AL40-09 | PARTIAL_SOURCE_CORRECTED | queue_interaction_request; current_auto_candidate; HumanInputHandler._parse_input; InteractorExtension.fixed_update; observe_terminal41 | Removed global 550ms, post-manual/terminal delays and all six custom TTL/grace admission limits. Native fixed-frame consumption and exact identities replace time-based retry; no automatic retry solely on elapsed time. Different object not blocked by previous fence. | Native frame scheduling and delayed authoritative result require runtime evidence. Unknown delivered same object remains fenced; no guarantee every transient selection is captured. |
| AL40-10 | PRESERVED_USER_POLICY | ammo_state_for_player; should_pickup_ammo_for_player | Preserved ammo thresholds, 1pp grace and reserve-room/team conservation policy. | Native maximum capacity differs from intentional local conservation policy. |
| AL40-11 | IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION | deployed_ammo_charges; should_use_deployed_ammo; observe_terminal41 | Unknown crate charges no longer qualify; positive actual charges, current shortage and exact per-crate fence/one-use. | Native terminal correlation requires live evidence; ambiguous crate stays fenced. |
| AL40-12 | IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION | should_pickup_grenade | uses_ability_charges must be true; current equipped native G identity and max charge>0. Continuous Faith excluded. Native grenade predicate retains disabled/talent restrictions. | All live class/talent combinations not executed. |
| AL40-13 | IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION | eligible51; HumanInputHandler._parse_input | Native interaction class and instance input must both be interact_pressed; actual hold_required, live hold, original UI input filter aliases. Unknown overrides manual only. | Native asset overrides and UI/manual contention externally unverified. |
| AL40-14 | IMPLEMENTED_AWAITING_EXTERNAL_VALIDATION | arm_pickup; HudElementInteraction.update | HUD supplementary only: current exact native waiting component, native show flag, owner, unit, extension and actual node. | Native HUD presentation timing remains external; no new target authority. |
| AL40-15 | PARTIAL_SOURCE_CORRECTED | context41; observe_selection41; InteractorExtension.fixed_update; observe_terminal41; prune41 | Current session/spawner/player and exact frame/handler/node attribution; native hotjoin readiness or source-qualified offline host; context retirement and bounded own-fence bookkeeping. No new world scan. | No independent frame traces or full native network generation nonce; same-frame reselection and delayed results remain unverified. |

## Actual source identities

| Path | Before SHA-256 | After SHA-256 |
|---|---|---|
| `install/mods/AutoLoot/scripts/mods/AutoLoot/AutoLoot.lua` | `0970ae66bdaab6e167eaf0c286c0877bbeec30b705d1a3c88cff19c3034d6e31` | `ebdbd9f6e50562e9a18fc799eecc66d032240804a74c5e091f065c5efae37da9` |
| `install/mods/AutoLoot/scripts/mods/AutoLoot/AutoLoot_data.lua` | `1d8f6f21660c25b1e5f47004d52ebcf3bac19372e932d1e70eabf5ab606bcb57` | `22fd3722327daf90bda7de10ae5c1720142c854d9d2e16df6a8b17a870463ac0` |
| `install/mods/AutoLoot/scripts/mods/AutoLoot/AutoLoot_localization.lua` | `3bc8853851dab5725b44ae07a7ff0e6741994ca80f700253998d985f0a108eaf` | `6245d72b840d13b0166a8c16ba38ea0922500723686422871a008b262dba763b` |

## Supplementary acceptance (not executed)

| ID | Finding | Requirement | Status |
|---|---|---|---|
| AL41-01 | AL40-01 | charge 0/3,1/3,2/3,0/1: eligible only under native admission | NOT_ATTEMPTED |
| AL41-02 | AL40-01 | charge 3/3 or 1/1: no auto edge | NOT_ATTEMPTED |
| AL41-03 | AL40-01 | legacy saved threshold ignored; menu key absent; existing pickup toggle preserved | NOT_ATTEMPTED |
| AL41-04 | AL40-12 | continuous Faith 0, partial, full; neither slot implies grenade refill | NOT_ATTEMPTED |
| AL41-05 | AL40-12 | native disabled or disable_grenade_pickups talent denies pickup | NOT_ATTEMPTED |
| AL41-06 | AL40-02 | native-selected small_grenade without HUD qualifies | NOT_ATTEMPTED |
| AL41-07 | AL40-03 | exact nonzero actor node and actual node zero; unknown node rejected | NOT_ATTEMPTED |
| AL41-08 | AL40-04 | target, category, owner or node changes between selection and parser | NOT_ATTEMPTED |
| AL41-09 | AL40-04 | native target absent; no camera/selection replacement | NOT_ATTEMPTED |
| AL41-10 | AL40-05 | free grenade vs identical paid grenade and Stimm; paid stays manual | NOT_ATTEMPTED |
| AL41-11 | AL40-05 | unknown registration or active safe-zone; no automatic E | NOT_ATTEMPTED |
| AL41-12 | AL40-05 | free expedition currency and small loot outside qualified shop context | NOT_ATTEMPTED |
| AL41-13 | AL40-06 | native hold exceeds old grace; no timer cancellation | NOT_ATTEMPTED |
| AL41-14 | AL40-06 | local START without server terminal remains unknown | NOT_ATTEMPTED |
| AL41-15 | AL40-06 | no-op cancel does not create terminal receipt; actual local cancel distinct | NOT_ATTEMPTED |
| AL41-16 | AL40-07 | delayed server RPC after manual takeover or context replacement | NOT_ATTEMPTED |
| AL41-17 | AL40-08 | Core incomplete, disabled, medical/puzzle/deployment owner busy | NOT_ATTEMPTED |
| AL41-18 | AL40-08 | exact deployed-ammo handoff without timer or ownership bypass | NOT_ATTEMPTED |
| AL41-19 | AL40-09 | consecutive distinct materials; no 550ms minimum | NOT_ATTEMPTED |
| AL41-20 | AL40-09 | chest then newly activated contents; native activation delay preserved | NOT_ATTEMPTED |
| AL41-21 | AL40-09 | adjacent eligible objects; post-manual and post-terminal no added wait | NOT_ATTEMPTED |
| AL41-22 | AL40-09 | delivered unresolved same object: no duplicate E even after old TTL | NOT_ATTEMPTED |
| AL41-23 | AL40-09 | native frame passed without exact start: fence old target, unrelated target eligible | NOT_ATTEMPTED |
| AL41-24 | AL40-10 | small/large ammo shortage, grace, reserve-room and Havoc unchanged | NOT_ATTEMPTED |
| AL41-25 | AL40-11 | unknown/zero crate charges rejected; one automatic use on exact crate | NOT_ATTEMPTED |
| AL41-26 | AL40-13 | manual E, UI filtering, protected reload and native input overrides | NOT_ATTEMPTED |
| AL41-27 | AL40-14 | HUD focus-only/stale target cannot establish permission | NOT_ATTEMPTED |
| AL41-28 | AL40-15 | network hotjoin sync, local host without session, reconnect/extension replacement | NOT_ATTEMPTED |
| AL41-29 | AL40-15 | native callback return arity and original invocation count, no fake native state | NOT_ATTEMPTED |
| AL41-30 | AL40-15 | no camera motion, orientation change, server validation bypass or new scanner | NOT_ATTEMPTED |

## Disposition

8 scoped source contracts implemented awaiting external validation, 6 partial source corrections, 1 preserved policy. Overall `PARTIAL_SOURCE_CORRECTED_AWAITING_EXTERNAL_EVIDENCE`. Exact runtime and server attribution, safe-zone free-origin uncertainty and frame reselect remain open. No ordinary source increment in this checkpoint; AutoLoot scoped source increment completed, overall PARTIAL_SOURCE awaiting independent evidence; preserve no automatic camera/target replacement and conservative authority fences. Ordinary queue remains eligible: shared ability lifecycle, Prayer holy recipient attribution/variants/terminal, Holy Grenade current liquid-area opportunity/terminal, remaining four Dauntless routes, then eligible DEV26 ordinals 12/14 and persisted migration. No separate ordinary source increment in OFFLINE41. Reopen P0 on actual startup regression; independent raw log/installed bytes pending.
