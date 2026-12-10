# OFFLINE40 - AutoLoot native interaction audit (READ ONLY)

Status: READ_ONLY_AUDIT_COMPLETE_FOR_SUPPLIED_LUA_SOURCE; asset-level collision/route instances and independent runtime witnesses remain pending. Implementation: NOT_STARTED_AWAIT_USER_APPROVAL. Executable acceptance: NOT_ATTEMPTED.

## 1. Input, scope and evidence

- Exact OFFLINE39 archive SHA-256 `cf1fdb14ba638a057af818f0e201dca81d927a359a7ef7d77e3ec3b4412d1605`.
- Active native reference `native_source/Darktide-Source-Code-1.14.0/`, manifest `84dd59cf11b7a752a4a890b2af02f5e269777841a2348256232dae2617bd088d`.
- User says "uruchamia się, jestem w morningstarze": user-reported start/login/hub PASS; no new raw log or installed-byte verifier output. Not a proof of all-mod readiness or gameplay.
- Audit reads the actual source, not a reconstruction of the older failure. No game, Lua, test, harness, native executable, backend access, account operation or live geometry probe was executed. No AutoLoot code, settings, native source or installed game changed.
- Source references below are relative to the active native tree unless prefixed `AutoLoot.lua` (actual path `install/mods/AutoLoot/scripts/mods/AutoLoot/AutoLoot.lua`). Line numbers refer to the current source, not a hypothetical game log.
- Full registered pickup inventory: 61 distinct literal imports in `scripts/settings/pickup/pickups.lua`, all read from their definition files. Separately one level-chest class row; 52 literal interaction template blocks. This is a source identity denominator, not a count of physical level objects, all runtime override variants or successful pickups. Detailed matrices are in `validation/migration_114/OFFLINE40_AUTOLOOT_PICKUP_MATRIX.csv` and `OFFLINE40_AUTOLOOT_INTERACTION_TEMPLATES.csv` in the ZIP.

### AutoLoot input files (unchanged)

- `install/mods/AutoLoot/AutoLoot.mod`: `18bf333320f8f647be5baa9905fe62adcfc7cc4d336eaf6848783dcae63ad945`
- `install/mods/AutoLoot/scripts/mods/AutoLoot/AutoLoot.lua`: `0970ae66bdaab6e167eaf0c286c0877bbeec30b705d1a3c88cff19c3034d6e31`
- `install/mods/AutoLoot/scripts/mods/AutoLoot/AutoLoot_data.lua`: `1d8f6f21660c25b1e5f47004d52ebcf3bac19372e932d1e70eabf5ab606bcb57`
- `install/mods/AutoLoot/scripts/mods/AutoLoot/AutoLoot_localization.lua`: `3bc8853851dab5725b44ae07a7ff0e6741994ca80f700253998d985f0a108eaf`

## 2. Conclusion first

For ordinary human-controlled characters, the supplied native Lua does not expose a distinct camera-independent initiation route for arbitrary nearby loot or chests. The native selection is made from the first-person component and eligibility. Client-only substitution of target or orientation is not supported. The separate bot setter is explicitly used in the nonhuman branch; it is not a human API. Hub third-person uses a different native selection order and cone, not 360-degree collection. The level chest `open` flow event is not a player-interaction API.

A useful improvement is possible without changing orientation at all: make the existing AutoLoot path consume every already valid native selection quickly, consistently and safely, including exact grenade identity, and detach eligibility from presentation timing. Keep native nil intact. For hold interactions legitimately started, native fallback continuation is less direction-sensitive than initiation; let the engine own it. Most requested pickups and chests are instant, so this is not a solution for opening an object behind the player. A separately approved visible accessibility assistance could help the player align with an object; no invisible camera/replication change or authoritative validation bypass is proposed. No such feature is implemented here.

## 3. Native geometry and precise meaning

Authority: `scripts/settings/interaction/interaction_settings.lua`; `scripts/extension_systems/interaction/interactor_extension.lua` (extensions_ready 89-99; direct 448-489; near 491-565; selection 567-612; ongoing 614-684; max 686-691; collision 730-751; bounds 919-931).

| Value | Normal | Ogryn |
|---|---:|---:|
| detection_radius | 1.3 | 1.7 |
| sphere_offset | 1.2 | 1.5 |
| initial max distance R+S | 2.5 m | 3.2 m |
| ongoing max (R+S)*1.2 | 3.0 m | 3.84 m |

`height_scale=0.3`; initial near-angle threshold is 0.4 rad (~22.9183 degrees from forward), cos ~0.921061. Third-person hub threshold 0.8 rad (~45.8366 degrees), cos ~0.696707. These are half-angle thresholds for the near branch only, not a full angular aperture for every object. Ogryn dimensions assigned only by actual native breed `ogryn` in extensions_ready.

Let P=first_person.position, H=first_person.height, F=normalized Quaternion.forward(first_person.rotation). Near branch uses sphere center C=P-(0,0,H*0.3)+F*S and radius R. It obtains actors through native overlap filter, reads actual `Actor.unit(actor)` and `Actor.world_bounds(actor)`, checks current `can_interact` and angle dot(F, normalize(bounds_center-P)) >= cos(theta). Center distance may exceed max only if the actual native ray-box distance to the bounds is within the limit. The bounding-box helper uses `Matrix4x4.identity()` translated to the native center and `Intersect.ray_box`. It is not a fabricated radius around a unit origin. Collision path uses `filter_interactable_line_of_sight_check` and native `ignored_by_interaction_raycast` rule. The direct branch raycasts along F with the interactable filter, compares hits against closest LOS occluder, validates targets and returns actual actor node. It has no separate cosine gate. A valid direct selection wins before near in 1p. The near branch picks an angularly closest admissible target; a nonadmissible focus target is distinct. Hub 3p first tries near with native priority, then direct. Direct selection iterates actual returned hits; do not assume sorted hit ordering beyond the native implementation or promise nearest selection.

No numerical range guarantees visibility, object reachability or all angles. Native actor node and world bounds depend on level asset, pose and collision data not included as executable geometry in this audit. Actual chest sizes, skin variants and per-unit interactable overrides cannot be inferred from the class or a filename. `scripts/components/interactable.lua:Interactable.init` reads duration, infinite_interaction, shared_interaction, active, block and UI context from the level; therefore all base durations below are defaults. For a live object use the native instance.

## 4. Selection vs ongoing vs node zero

`InteractorExtension.fixed_update` (160-249): while waiting, human selection is recomputed (normal/3p depending native camera); remote player on server also uses its native human input. During resimulation prior frames may skip selection. The chosen native unit, actor node, type and duration are placed in the interaction component. If no target while waiting, native resets. When interacting, the existing target persists, not a fresh arbitrary target. The bot-specific setter (`set_bot_interaction_unit`) has a separate non-human branch; actual caller `scripts/extension_systems/behavior/nodes/actions/bot/bt_bot_interact_action.lua`. Do not use it for humans.

`_check_current_state` (290-405) requires chosen target in waiting state and native interaction-class input. It runs `interaction:start`; accepted start sets timer/infinite state, calls started, and enters is_interacting. For normal completion the same method checks native `interact_hold` (if duration>0), `_check_valid_ongoing_interaction`, done time and UI completion. It calls native stop, resets interaction and server invokes `InteracteeExtension.stopped`. Electrified targets can cause native damage/effects on pressing; do not fabricate safety by assuming an active target is harmless. `BaseInteraction.interactor_condition_func` checks disabled status via PlayerUnitStatus; each subclass can add conditions. `InteracteeExtension.can_interact` checks spawn cooldown, used/active, current interaction, exclusive user ownership and HUD block, then native interactee condition; `_can_interact` adds the class's interactor condition. Calling can_interact itself may transition used/active state (do not execute during this audit).

`_check_valid_ongoing_interaction` first returns true for actual node==0. For other native nodes it checks alive and current native eligibility, then tries a direct LOS ray within extended distance. If that ray does not hit target, native reads the exact actor and its world bounds and checks range and collision along target direction without repeating the initial cosine test. Thus a legitimate already-admitted hold may survive looking away if other native conditions still hold. Node zero is an engine sentinel, not a replacement for unknown/missing actor. Native reset uses zero with nil target; bot path may legitimately use zero. It must not be assigned to force continued validity. Preserve the actual zero if the engine produced it; unknown is a separate state.

`cancel_interaction` (407-432) invokes stopped even on local client cancellation, and stop/reset; destroy has server cancellation for active target. Therefore not all callbacks named stopped are authoritative positive/negative receipts. UI interaction and infinite timers are separate, not generalized AutoLoot holds. For instant defaults, the initial admission and completion can occur in the same fixed update; do not rely on an extended opportunity to turn away between them.

## 5. Client/server and camera boundary

Source chain (read statically):

- `scripts/managers/player/player_game_states/human_input_handler.lua:fixed_update` (195-215) parses the native input cache then stores native yaw/pitch/roll; `_parse_input` (232-284) uses UI-filtered actions and ephemeral caches; update sends normal native input arrays on the game's normal path.
- `scripts/managers/player/player_game_states/authoritative_player_input_handler.lua:rpc_player_input_array` (159 onwards) receives the authoritative input stream. `scripts/extension_systems/input/human_unit_input.lua:get_orientation/get` read the current fixed frame, and `player_unit_input_extension.lua:fixed_update/get_orientation/get` distinguish human and bot.
- `scripts/extension_systems/first_person/player_unit_first_person_extension.lua:fixed_update` (292-346) obtains orientation from input, uses native recoil, height, locomotion/peeking, respects action block_first_person_rotation and writes the native first_person position and rotation. Rendered camera/visual orientation can be interpolated separately (`_update_rotation`). It is not the independent human interaction authority. No camera transformation, network orientation or fake target may be used to desynchronize these paths.
- The engine invokes human `InteractorExtension` selection based on that first_person state. It does not accept a unit chosen only by this client mod as a general pickup command. The only examined explicit bot setter is not a human alternative. Server-specific level flow/component calls are not player E routes. There is no demonstrated general human camera-independent initiation API in supplied scripts. This negative finding is limited to the inspected supplied Lua, not undocumented executable APIs.
- `InteractorExtension._start_interaction_timer` is local prediction, not authority. `InteracteeExtension.started` sends server rpc only on server; local start can update used/owner/flow. `InteracteeSystem.rpc_interaction_started/stopped` (client registration, actual mapped unit and interactor) call extension callbacks on client; `_check_current_state` normal success `stopped` on server, while explicit cancel can call locally. A qualified positive receipt requires native server success and exact owner/unit/extension, or replicated corresponding authoritative terminal/readback; native effect separately observed where needed. Do not equate press, timer, HUD, animation or local disappearance with success.
- `PickupInteraction.stop` invokes on_pickup_func and native picked_up, sound, pickup animation or despawn only for is_server and success. `PickupSystem.picked_up/interact_with/despawn_pickup` handle bookkeeping/spawner, ownership and deletion, not a public human interaction bypass. `PocketableInteraction.stop` has native equip/prediction on both sides, authoritative picked_up/animation/despawn on server. `ChestInteraction.stop` opens only for server+success. `ChestExtension.open` spawns contents, applies native activation delay, records native stats, changes state and replicates via `set_current_state`; `ChestExtension.update` activates released pickups later. `Chest` component default interaction_delay=0.5 seconds, not the player hold duration. Locked chests receive block text; unlock/open is native level flow. No automated unlock or direct open call.

## 6. Complete relevant category matrix

All rows use the geometry, actor-node, eligibility and cancellation contract in sections 3-5. Base duration 0 means native pressed default, not an always-successful pickup. Runtime context overrides may alter duration and hold. Native class registration in `scripts/settings/interaction/interactions.lua`, defaults in `interaction_templates.lua`. The detailed CSV lists every registered pickup with exact source path, SHA-256, native display key, class, duration, eligibility, actor contract, completion and cancellation; below is the compact view. "Native + HUD" is existing code path, not runtime acceptance.

| Native identity | Template / class | Default duration s | Current support |
|---|---|---:|---|
| `hordes_mcguffin` | `objective_pickup` / `pickup` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Objective/mission interaction excluded; no automation expansion. |
| `large_clip` | `ammunition` / `ammunition` | 0 | NATIVE_SELECTED_AND_HUD: pickup_ammo; missing total ammo >=19%/39% respectively including 1 pp grace; reserve_room >0; native admission. |
| `large_metal` | `forge_material` / `pickup` | 0 | NATIVE_SELECTED_AND_HUD: pickup_materials; native active/free exact target. |
| `large_platinum` | `forge_material` / `pickup` | 0 | NATIVE_SELECTED_AND_HUD: pickup_materials; native active/free exact target. |
| `paper_pickup` | `objective_pickup_hidden_hold` / `pickup` | 1 | MANUAL_ONLY_NOT_AUTOMATED: Objective/mission interaction excluded; no automation expansion. |
| `paper_pickup_02` | `objective_pickup_hidden_hold` / `pickup` | 1 | MANUAL_ONLY_NOT_AUTOMATED: Objective/mission interaction excluded; no automation expansion. |
| `paper_pickup_03` | `objective_pickup_hidden_hold` / `pickup` | 1 | MANUAL_ONLY_NOT_AUTOMATED: Objective/mission interaction excluded; no automation expansion. |
| `paper_pickup_04` | `objective_pickup_hidden_hold` / `pickup` | 1 | MANUAL_ONLY_NOT_AUTOMATED: Objective/mission interaction excluded; no automation expansion. |
| `small_clip` | `ammunition` / `ammunition` | 0 | NATIVE_SELECTED_AND_HUD: pickup_ammo; missing total ammo >=19%/39% respectively including 1 pp grace; reserve_room >0; native admission. |
| `small_grenade` | `grenade` / `grenade` | 0 | HUD_ONLY: pickup_grenades; remaining<max, max>0; threshold setting ignored; ordinary charge model only; store risk. |
| `small_metal` | `forge_material` / `pickup` | 0 | NATIVE_SELECTED_AND_HUD: pickup_materials; native active/free exact target. |
| `small_platinum` | `forge_material` / `pickup` | 0 | NATIVE_SELECTED_AND_HUD: pickup_materials; native active/free exact target. |
| `ammo_cache_deployable` | `ammunition` / `ammunition` | 0 | NATIVE_SELECTED_AND_HUD: pickup_ammo and auto_use_deployed_ammo; >=65% shortage, reserve room, one auto-use per unit; known positive charges preferred; current unknown charges permitted by local policy. |
| `medical_crate_deployable` | `health` / `health` | 0 | MANUAL_ONLY_NOT_AUTOMATED: HealthInteraction; manual/current separate owner; no AutoLoot use expansion. |
| `large_ammunition_crate` | `ammunition` / `ammunition` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Distinct Expedition refill/store item; no explicit auto rule; same display label as deployed ammo, not same identity. |
| `battery_01_luggable` | `luggable` / `luggable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Native equip to carried slot; not eligible (including heavy Expedition loot). |
| `battery_02_luggable` | `luggable` / `luggable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Native equip to carried slot; not eligible (including heavy Expedition loot). |
| `prismata_case_01_luggable` | `luggable` / `luggable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Native equip to carried slot; not eligible (including heavy Expedition loot). |
| `container_01_luggable` | `luggable` / `luggable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Native equip to carried slot; not eligible (including heavy Expedition loot). |
| `container_02_luggable` | `luggable` / `luggable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Native equip to carried slot; not eligible (including heavy Expedition loot). |
| `container_03_luggable` | `luggable` / `luggable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Native equip to carried slot; not eligible (including heavy Expedition loot). |
| `control_rod_01_luggable` | `luggable` / `luggable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Native equip to carried slot; not eligible (including heavy Expedition loot). |
| `expedition_explosive_luggable_01` | `luggable` / `luggable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Native equip to carried slot; not eligible (including heavy Expedition loot). |
| `expedition_loot_heavy_tier_1` | `luggable` / `luggable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Native equip to carried slot; not eligible (including heavy Expedition loot). |
| `expedition_loot_heavy_tier_2` | `luggable` / `luggable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Native equip to carried slot; not eligible (including heavy Expedition loot). |
| `expedition_loot_heavy_tier_3` | `luggable` / `luggable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Native equip to carried slot; not eligible (including heavy Expedition loot). |
| `ammo_cache_pocketable` | `pocketable` / `pocketable` | 0 | NATIVE_SELECTED_AND_HUD: pickup_crates; slot_pocketable empty; revalidate before delivery. |
| `breach_charge_pocketable` | `pocketable` / `pocketable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Not in exact Stimm/crate allowlists; preserve manual use; may be objective/store item. |
| `medical_crate_pocketable` | `pocketable` / `pocketable` | 0 | NATIVE_SELECTED_AND_HUD: pickup_crates; slot_pocketable empty; revalidate before delivery. |
| `syringe_ability_boost_pocketable` | `pocketable` / `pocketable` | 0 | NATIVE_SELECTED_AND_HUD: pickup_stimms; slot_pocketable_small empty; corruption variant also store product. |
| `syringe_corruption_pocketable` | `pocketable` / `pocketable` | 0 | NATIVE_SELECTED_AND_HUD: pickup_stimms; slot_pocketable_small empty; corruption variant also store product. |
| `syringe_power_boost_pocketable` | `pocketable` / `pocketable` | 0 | NATIVE_SELECTED_AND_HUD: pickup_stimms; slot_pocketable_small empty; corruption variant also store product. |
| `syringe_speed_boost_pocketable` | `pocketable` / `pocketable` | 0 | NATIVE_SELECTED_AND_HUD: pickup_stimms; slot_pocketable_small empty; corruption variant also store product. |
| `expedition_grenade_airstrike_pocketable` | `pocketable` / `pocketable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Not in exact Stimm/crate allowlists; preserve manual use; may be objective/store item. |
| `expedition_grenade_artillery_strike_pocketable` | `pocketable` / `pocketable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Not in exact Stimm/crate allowlists; preserve manual use; may be objective/store item. |
| `expedition_grenade_big_pocketable` | `pocketable` / `pocketable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Not in exact Stimm/crate allowlists; preserve manual use; may be objective/store item. |
| `expedition_grenade_valkyrie_hover_pocketable` | `pocketable` / `pocketable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Not in exact Stimm/crate allowlists; preserve manual use; may be objective/store item. |
| `motion_detection_mine_fire_pocketable` | `pocketable` / `pocketable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Not in exact Stimm/crate allowlists; preserve manual use; may be objective/store item. |
| `motion_detection_mine_explosive_pocketable` | `pocketable` / `pocketable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Not in exact Stimm/crate allowlists; preserve manual use; may be objective/store item. |
| `motion_detection_mine_shock_pocketable` | `pocketable` / `pocketable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Not in exact Stimm/crate allowlists; preserve manual use; may be objective/store item. |
| `expedition_deployable_force_field_pocketable` | `pocketable` / `pocketable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Not in exact Stimm/crate allowlists; preserve manual use; may be objective/store item. |
| `expedition_time_syringe_timed` | `pickup` / `pickup` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Not an existing allowlisted AutoLoot category; no scope expansion. |
| `skulls_01_pickup` | `tainted_skull` / `pickup` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Event reward/collectible not existing AutoLoot allowlist; independent owner if applicable. |
| `stolen_rations_01_pickup_small` | `stolen_rations` / `pickup` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Event reward/collectible not existing AutoLoot allowlist; independent owner if applicable. |
| `stolen_rations_01_pickup_medium` | `stolen_rations` / `pickup` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Event reward/collectible not existing AutoLoot allowlist; independent owner if applicable. |
| `communications_hack_device` | `pocketable` / `pocketable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Not in exact Stimm/crate allowlists; preserve manual use; may be objective/store item. |
| `consumable` | `side_mission` / `pickup` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Objective/mission interaction excluded; no automation expansion. |
| `grimoire` | `pocketable` / `pocketable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Not in exact Stimm/crate allowlists; preserve manual use; may be objective/store item. |
| `tome` | `pocketable` / `pocketable` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Not in exact Stimm/crate allowlists; preserve manual use; may be objective/store item. |
| `expedition_currency_small_tier_1` | `expeditions_currency` / `pickup` | 0 | NATIVE_SELECTED_AND_HUD: pickup_expedition_materials; exact free pickup, no fabricated ownership; current code lacks store exclusion. |
| `expedition_currency_small_tier_2` | `expeditions_currency` / `pickup` | 0 | NATIVE_SELECTED_AND_HUD: pickup_expedition_materials; exact free pickup, no fabricated ownership; current code lacks store exclusion. |
| `expedition_loot_small_tier_1` | `expeditions_loot` / `pickup` | 0 | NATIVE_SELECTED_AND_HUD: pickup_expedition_materials; exact free pickup, no fabricated ownership; current code lacks store exclusion. |
| `expedition_loot_small_tier_2` | `expeditions_loot` / `pickup` | 0 | NATIVE_SELECTED_AND_HUD: pickup_expedition_materials; exact free pickup, no fabricated ownership; current code lacks store exclusion. |
| `expedition_loot_small_tier_3` | `expeditions_loot` / `pickup` | 0 | NATIVE_SELECTED_AND_HUD: pickup_expedition_materials; exact free pickup, no fabricated ownership; current code lacks store exclusion. |
| `expedition_loot_player_drop` | `expeditions_loot` / `pickup` | 0 | NATIVE_SELECTED_AND_HUD: pickup_expedition_materials; exact free pickup, no fabricated ownership; current code lacks store exclusion. |
| `live_event_saints_01_pickup_small` | `saints_pickup` / `pickup` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Event reward/collectible not existing AutoLoot allowlist; independent owner if applicable. |
| `live_event_saints_01_pickup_medium` | `saints_pickup` / `pickup` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Event reward/collectible not existing AutoLoot allowlist; independent owner if applicable. |
| `live_event_saints_01_pickup_large` | `saints_pickup` / `pickup` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Event reward/collectible not existing AutoLoot allowlist; independent owner if applicable. |
| `live_event_leftover_01_pickup_large` | `leftover_pickup` / `pickup` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Event reward/collectible not existing AutoLoot allowlist; independent owner if applicable. |
| `live_event_leftover_01_pickup_medium` | `leftover_pickup` / `pickup` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Event reward/collectible not existing AutoLoot allowlist; independent owner if applicable. |
| `live_event_leftover_01_pickup_small` | `leftover_pickup` / `pickup` | 0 | MANUAL_ONLY_NOT_AUTOMATED: Event reward/collectible not existing AutoLoot allowlist; independent owner if applicable. |
| `LEVEL_CHEST (not a pickup registry ID)` | `chest` / `chest` | 0 | NATIVE_SELECTED_AND_HUD: open_chests; distinguish ordinary, locked, opened, objective/hack chests by real current native type and state; complete asset instances unavailable. |


### Important category details

- Chests: ordinary level Chest component and closed/locked/opened state; native spawner_count determines capacity; no separate known distance per chest size. Expedition hack chest/locked objective, door, decoding, scripted scenario are not equivalent to an ordinary chest: only exact current native chest interaction can use existing policy. Physical level variants cannot be completely enumerated from supplied Lua because actual unit component data and actor shapes/flow are not included. Do not invent chest identities or change locks.
- Crafting: the four `small_metal`, `large_metal`, `small_platinum`, `large_platinum` definitions have native callbacks registering material, not separate orientation rules.
- `small_clip`: native amount ceil(0.15*max reserve*modifier); `large_clip`: ceil(0.5*max reserve*modifier). DifficultyManager current modifier applied by AmmunitionInteraction; Ammo.add_ammo_using_pickup_data clamps to max reserve + missing clip across native weapon slots. AutoLoot currently uses total shortage + reserve_room, not an exact pickup amount formula; preserve current approved thresholds (19%,39% with grace). Deployed ammo cache has 4 native charges, native amount ceil((max reserve+max clip)*modifier), optional grenade sharing, current AutoLoot shortage 65% and one automatic use per exact crate. `large_ammunition_crate` is distinct native level/Expedition item, `num_charges=math.huge`, `refill_grenades=false`, and its amount is max reserve+clip; same displayed deployable-ammo label does not make it the same item. Native `_use_charge` distinguishes unlimited `-1`, remaining charges, used/despawn. The exact native mapping math.huge to network sentinel is not asserted here. Unknown charge must not be reported as a known positive value.
- Four world Stimm definitions are explicit; `syringe_generic_pocketable` in PickupSettings is a random selector, not a fifth world pickup ID. `syringe_broker_pocketable` exists in Broker ability inventory but is absent from the current pickup registry; AutoLoot allowlist entry is not proof of a world pickup. No `large_grenade` literal registered definition; legacy HUD key is not proof of a second native pickup. PocketableInteraction native same-item, grimoire/undroppable and disabled checks are distinct from AutoLoot's stricter empty-slot rule. Health station and deployed medical are manual/other existing owners.
- Expedition currency tiers 1/2, small loot tiers 1/2/3 and player-drop loot callbacks run through native PickupInteraction and actual expedition handlers. Player-drop uses `event_expedition_player_loot_collected`, native handler ownership and amount; do not infer free-for-all or fabricate amounts. Heavy loot uses LuggableInteraction (actual carried slot and unsupported character states), not small loot. Mission collectibles, objective papers (hold default 1s), power cell and objective carrying, revive/rescue/pull_up/remove_net, door, health station, decoding/scanning, hub vendors, Penance collectibles and event rewards are outside new AutoLoot automation. Existing other owners remain unchanged.
- Store boundary is a concrete separate risk: `scripts/settings/expeditions/settings_templates/base_expedition_template.lua:store_info.pickups` includes `small_grenade` and `syringe_corruption_pocketable` at native listed prices 50/75; `large_ammunition_crate` price 10 and other products. They may share identities with free pickups. `PickupInteraction.hud_block_text` calls `GameModeExpedition.can_purchase_product` in safe zone; `InteracteeExtension.stopped` server success checks `is_store_product` and calls `server_perform_purchase`; `scripts/utilities/expeditions/expedition_store_handler.lua` resolves actual current safe-zone purchase unit and performs currency deduction. Native can_interact is not a proof of zero price or user intention. Current AutoLoot lacks explicit product exclusion in both paths; an affordable eligible grenade or corruption Stimm may be purchased automatically. No observed actual purchase is asserted. Require known free / not-store in proposed future automatic admission, and retain manual purchase. Do not expand any account or in-mission purchase permission.

## 7. Grenade/Faith and all-class ammo semantics

Native `GrenadeInteraction.interactor_condition_func` requires equipped grenade_ability, absence of special_rules.disable_grenade_pickups, and remaining charges < max; HUD blocks max<=0; BaseInteraction disabled check. Only registered small_grenade has charges_restored=100 (native charge amount, not 100 Faith). Native `PlayerUnitAbilityExtension.max_ability_charges` (768 onwards) returns 0 if disabled, absent or uses_ability_charges false. `uses_ability_charges` (1431) derives usage_cost_type, defaults charges only for a real equipped definition. All six Dauntless definitions and dummy use `usage_cost_type="resource"` and shared combat_ability pool. A continuous G has max charges zero; ordinary grenade cannot be admitted as a Faith refill. Equipping Holy Grenade in F cannot make an unrelated G charge pickup appropriate. Current AutoLoot max>0 test normally rejects continuous G; make explicit equipped identity/uses_ability_charges checks in any later implementation; do not replace charge values with Faith percentage. Actual equipped talents for other classes may disable grenade pickups or allow ammo refills (native special rules in cryptic, adamant, zealot, psyker, ogryn talent sources). AmmunitionInteraction `_can_refill_grenades` combines those special rules, refill_grenades and allow_grenade_sharing/improved_ammo_pickups. `_add_ammo` native `restore_ability_charge` computed from max charges, zero for continuous G, also optional weapon special-charge replenishment. Native `restore_ability_charge` (1176-1197) has a continuous-resource branch using per-use cost and ignore_stat_buffs=true, but that general API is NOT evidence that ordinary pickup is eligible to call it with nonzero charges. Do not infer direct Faith restoration from its existence. Native buff/event/talent regeneration remains native, not AutoLoot. No invented conversion. Base capacity 100/1s and dynamic costs remain prior verified facts.

Current `grenades_threshold` default 1 range 0-5 in AutoLoot_data, tooltip says remaining count below threshold, but `should_pickup_grenade` lines 625-643 uses only current<max. It never reads this setting. Fix requires user-agreed semantics: strict below vs at/below, and zero means off vs empty. Do not silently change existing pickup policy; preserve threshold as stored until approved. Grenade exists only in HUD fallback (1217 onwards) not proximity_candidate_enabled. This is an actual source coverage gap, not proof of a specific missed item in play.

## 8. Existing AutoLoot request/transaction ownership

| Source function | Current behavior | Evidence and limitation |
|---|---|---|
| `eligible51` 65-73 | exact extension and owner, weak-key fence, calls ext.can_interact | Does not re-check full native interactor state/class or current category policy. Native can_interact may change used/active state; no calls executed in this audit. |
| `arm_proximity_candidate` 192-201 | remembers native unit/node/input/hold, TTL 0.25s | `is_360` always false in actual native arm; no fabricated target. |
| `current_auto_candidate` 202-211 | prefers recent native arm, else HUD pickup | HUD fallback node=0 instead of observed current node; can be stale. |
| `queue_interaction_request` 213-245 | one generation ID, exact owner/ext, TTL 0.90 or 2.0s; cooldown 0.55 | No press delivered here; debounce begins on queue. |
| `local_interactor_target` 173-190 | native target/component node | nil or unknown may collapse to zero. |
| `external_interaction_owner_active` 158-171 | medical and deployment owner, special exact deployed-crate handoff | Missing/error provider treated as idle; reload path separately fails closed. |
| `proximity_candidate_enabled` 649-698 | class/type allowlist, shortages, empty slots | no grenade branch; store exclusion absent; native objective categories generally excluded. |
| `_find_interaction_object` hook 700-734 | original called once; local-only arming; exact return values unchanged | native nil and original focus preserved; no 360 replacement. |
| `_parse_input` hook 745-878 | local player, puzzle/medical/deployment/reload gates; exact unit and positive node compare; one synthetic pressed edge, hold if required | Current target may be previous fixed-state selection; no forced same-frame native target. HUD node wildcard, current policy/type/state and electrification not fully revalidated. Native manual press wins; held manual only checked for hold_required. |
| `_start_interaction_timer` hook 885-967 | correlates actual local native start with request ID, owner, ext and delivery age <=0.30s | LOCAL START is not authority. Actual active state snapshot independent of HUD; active deadline base duration+1.25/1.75s grace. |
| `InteracteeExtension.stopped` 973-1023 | terminal match owner/ext; crate one-use, success fence, negative clear | explicit local cancel also calls stopped; late result needs origin/actual transaction attribution; positive result not fabricated. |
| `update` 1026-1090 | scene/owner change retire; expire/fence delivered unknown; bounded debounce; queue current candidate | Missing clock becomes zero, scene pointer not complete generation; do not retry an uncertain transaction solely on timeout. |
| `on_disabled` 1092-1098 | fence and retire requests/active holds | preserve no replay. |
| `arm_pickup` + HUD update 1100-1225 | derives category from native presentation/pickup type | HUD can represent focus-only/blocked or stale marker. Local player/ext should be confirmed; guard exact target/node/type at delivery. |

The V4.3.41 failure documented in comments (25-38, 721-744, 881-884, 1047-1050) was a local selection replaced by a 360-degree candidate. Local predicted START occurred, object stayed, later manual E completed. V4.3.42 InputService._get seam queued but did not capture; V4.3.43 moved to current fixed input cache while preserving native target. This is historical code-comment evidence, not a newly supplied log. Do not reopen it or replace native target. A matching local unit at parser time is necessary but not a proof that next native/server selection will be identical; actual native frame order and authority are independent evidence. No arbitrary retry or forged target permitted.

Movement/sprint/recoil can change first_person pose before the next selection; no source proof that ordinary sprint must always be blocked or that a native valid pickup always interrupts sprint. Native base disabled and class conditions remain authoritative; preserve movement and manual E. `reload_protection19` is called before auto input; current active hold marks retirement for native reload_state/reload_shotgun; ensure all actual competing owners and native terminal are respected before future auto requests. Native UI input filtering uses Managers.ui:inputs_in_use; the hook must not re-enable a filtered action when a menu/minigame owns it. Exact active manual/puzzle/medical/deployment transaction semantics preserved. A native admitted hold may continue off-axis only while exact native active state remains; never replay retired hold. Existing teammate ammo ping checks shortage <=25%, 7m proximity to teammate, 60s per teammate, scan 0.40s, same target once; informational and no auto pickup ownership. Existing nearby crate diagnostic scan 2s/log 15s reports not selected within 3m, not a route. Do not add a broad new scanner or independent owner. Main time fallback 0 is not a verified timestamp.

## 9. Concrete findings and later changes (NOT IMPLEMENTED)

### AL40-01 - CONFIRMED_SOURCE_GAP

- Authority/consumer: `AutoLoot.lua:625-643; AutoLoot_data.lua:45; localization`.
- Finding: grenades_threshold configured but never read; actual policy any missing charge.
- Proposed next change: Agree threshold meaning (strict less than or <=; zero semantics) and preserve explicit native charge/disable checks.

### AL40-02 - CONFIRMED_SOURCE_GAP

- Authority/consumer: `AutoLoot.lua:649-698,1109-1225`.
- Finding: Grenade absent from native selection classifier; relies on HUD even when target valid.
- Proposed next change: One exact type/identity eligibility function reused by native arm and HUD fallback; no target replacement.

### AL40-03 - CONFIRMED_SOURCE_GAP

- Authority/consumer: `AutoLoot.lua:202-211,815,895-898,1100-1109`.
- Finding: HUD fallback encodes unknown node as 0 and positive-only equality treats it as wildcard.
- Proposed next change: Snapshot actual selected unit, node, extension, owner, interaction type; reject unknown, compare exact native zero as value.

### AL40-04 - CONFIRMED_SOURCE_GAP

- Authority/consumer: `AutoLoot.lua:815-862; native InteractorExtension._can_interact, _check_current_state`.
- Finding: eligible51 only interactee condition; no explicit current interactor state/type/policy/electrified or native class predicate revalidation; stored target precedes native reselection.
- Proposed next change: Revalidate actual waiting state and supported category/settings with live native condition; inspect exact frame ordering, abort unknown, preserve no target override.

### AL40-05 - CONFIRMED_SOURCE_GAP

- Authority/consumer: `AutoLoot.lua:649-698,1109-1225; InteracteeExtension.stopped; ExpeditionStoreHandler`.
- Finding: Native selected paid Stimm or grenade can satisfy free pickup allowlist; no store product exclusion.
- Proposed next change: Before both arming and delivery require known not-store for ordinary automation; fail closed on unknown store context; manual purchase untouched.

### AL40-06 - CONFIRMED_SOURCE_GAP

- Authority/consumer: `AutoLoot.lua:783-797,870-877,979-1024; native InteractorExtension.cancel_interaction`.
- Finding: Synthetic hold uses transaction local flag without current is_interacting and exact active component check; local cancel also calls stopped; current observer conflates origin.
- Proposed next change: Qualify host or actual server-origin stop separately; observe local cancel as local; revalidate live active state and stop retired holds, no replay.

### AL40-07 - CONFIRMED_SOURCE_GAP

- Authority/consumer: `AutoLoot.lua:102-112,65-69,996-1005,1026-1090`.
- Finding: Missing main time becomes 0; fence key tests ext but not owner when rejecting; late negative callback can clear fence without origin or generation.
- Proposed next change: Unknown clock not a timestamp; scope same owner/ext/scene/generation, distinguish late native vs local terminal; no retry on timeout alone.

### AL40-08 - CONFIRMED_SOURCE_GAP

- Authority/consumer: `AutoLoot.lua:158-171,745-781; SmartCombatCore readiness`.
- Finding: External owner absence/error treated as idle in medical/deployment predicate; reload fails closed when provider missing.
- Proposed next change: Respect enabled/ready actual providers, unknown active ownership blocks synthetic input only; preserve exact fresh crate handoff.

### AL40-09 - SOURCE_LIMITATION_RUNTIME_NEEDED

- Authority/consumer: `AutoLoot.lua:94-100,215-244,885-903,1048-1092`.
- Finding: 0.55 debounce at queue; 0.25 candidate TTL, 0.90/2.0 request TTL, 0.30 START correlation and 1.25/1.75 terminal grace can miss short targets/delayed frames; no actual current timing log.
- Proposed next change: Use bounded event-linked observations and current frame/identity; tune only with external evidence, retain one-edge fence.

### AL40-10 - CONFIRMED_SOURCE_GAP

- Authority/consumer: `AutoLoot.lua:325-363; native Ammo.add_ammo_using_pickup_data`.
- Finding: Local reserve_room veto differs from native allowance for missing clip; existing policy comment describes exact pickup amount/Havoc but decision is shortage only.
- Proposed next change: Preserve current approved thresholds; distinguish intended team-conservation veto from defect; display actual native amount only if requested. No change until agreed.

### AL40-11 - SOURCE_LIMITATION_RUNTIME_NEEDED

- Authority/consumer: `AutoLoot.lua:388-401; native PickupInteraction._use_charge`.
- Finding: Unknown crate charges not rejected locally; native target and completion authoritative, unknown not positive charge.
- Proposed next change: Qualify current charge/readback for automatic one-use; no change in manual access.

### AL40-12 - CONFIRMED_SCHEMA_DISTINCTION

- Authority/consumer: `AutoLoot.lua:625-643; PlayerUnitAbilityExtension.max_ability_charges/uses_ability_charges/restore_ability_charge`.
- Finding: Continuous abilities report max charges 0; native ordinary grenade eligibility cannot treat shared Faith as missing charge.
- Proposed next change: Explicit equipped G/uses_ability_charges guard and native conditions; do not invent conversion. Retain normal ammo talent rules.

### AL40-13 - SOURCE_LIMITATION_RUNTIME_NEEDED

- Authority/consumer: `AutoLoot.lua:114-122,192-201,1100-1109; native InteracteeExtension.interaction_input; InteractorExtension._check_current_state`.
- Finding: Interactee override input may differ from actual class input; hold always native interact_hold in ordinary lifecycle. Standard pickup templates default E.
- Proposed next change: For supported classes use actual native action, require schema match, unknown overrides manual-only.

### AL40-14 - SOURCE_LIMITATION_RUNTIME_NEEDED

- Authority/consumer: `AutoLoot.lua:1109-1147; native HudElementInteraction._update_can_interact_target`.
- Finding: HUD can use focus-only or stale presentation, and assumes local player and visual extension; source has no explicit parent/scene guard for all reads.
- Proposed next change: Verify exact local owner and current real target, UI filter and extension existence; HUD not an authority.

### AL40-15 - SOURCE_LIMITATION_RUNTIME_NEEDED

- Authority/consumer: `AutoLoot.lua:101-112,1026-1098; native PlayerUnitFirstPersonExtension.fixed_update`.
- Finding: Scene pointer/local unit not complete connection/manager generation; actual same-frame target reselection under movement/recoil not proven.
- Proposed next change: Bounded native context retirement; capture read-only frame evidence with owner, selected node, start and stop; no independent scanner.


## 10. Design options in requested order

| Option | Native initiation or continuation | Recommendation |
|---|---|---|
| A genuine camera-independent human route | Not found in supplied human branch. Bot setter, chest component flow and client-only target replacement do not qualify. | Unsupported for ordinary arbitrary nearby pickup/chest; no implementation. Exact asset/executable undocumented APIs outside evidence. |
| B native continuation after admission | Supported for actual nonzero node if native active state/hold remains and extended distance/eligibility/collision pass, even if initial angle not maintained; actual zero is special native sentinel. | Preserve and repair transaction retirement only. Most ordinary pickups/chests are duration=0; not a new initiation solution. |
| C use valid native envelope | Supported: original direct/near selection, no extra camera movement. | Preferred. Consolidate category checks, grenade native arm, exact node/owner, store exclusion, current state and event timing; no broadened selection. |
| D visible accessibility/minimal assistance | Design only; requires separate explicit user approval; legitimate visible alignment and unchanged native authoritative selection; no false replicated orientation. | Optional later design, not required for C; no invisible rotation, no independent camera/input scheduler. Manual control, native cancellation and no movement/reload conflict must win. No performance claim. |
| E preserve behavior | Always available when native target absent/unknown, source unavailable or competing owner active. | Default fail-closed for synthetic request; ordinary manual control unchanged. |

Preferred implementation order if approved: (1) exact native free vs store gate in both arming paths and final admission; (2) one existing category classifier including actual grenade charge semantics and no phantom Faith; (3) exact current owner/unit/node/type/waiting state and native eligibility before one E; (4) existing transaction state revalidation and independent local prediction/server receipt distinction; (5) improve bounded timing diagnostics without another scanner; (6) only consider optional visible assistance under separate approval. Do not change original raycast or native selection results, network state, native methods, chest state or pickup resources. Do not execute account operations.

Exact proposed production files: only existing `AutoLoot.lua` functions named above, and if threshold semantics are agreed, `AutoLoot_data.lua` and `AutoLoot_localization.lua` for consistent setting/help text. `AutoLoot.mod` remains existing entrypoint. Shared Core reload/medical/deployment and Puzzle owners are dependencies, not new controllers; any future changes outside AutoLoot require separate evidence and proper owner scope. No new installed mod. No actual user settings changes. Proposed scope is reliability and safety for existing allowed categories, not new automatic buying, objective, medical or heavy loot features.

## 11. Finite future acceptance matrix

Every definition below is NOT_ATTEMPTED and NOT_IMPLEMENTED. The detailed machine-readable copy is `validation/migration_114/OFFLINE40_AUTOLOOT_ACCEPTANCE.json`. Native receipts, actual source marker/installed bytes, host/client and lifecycle observations are required. No runtime test performed. Any future diagnostic capture should be bounded, record native frame, actual current selected type/node, request generation and result origin, not account identifiers, and use existing logs/owners. Preserve all earlier 32 P0 acceptance definitions independently.

| ID | Scenario | Status |
|---|---|---|
| OFFLINE40-AUTOLOOT-GEO-01 | Standard direct ray at real native actor; no camera assistance | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-GEO-02 | Standard near cone inside/outside 0.4 rad; actual world bounds and obstruction | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-GEO-03 | Ogryn actual extensions_ready geometry | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-GEO-04 | Third-person hub no ordinary loot automation expansion | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-GEO-05 | Target behind player not selected, no invented target | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-GEO-06 | Visible focus-only target not actionable | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-GEO-07 | Actual actor node changes on same unit; do not convert to zero | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-GEO-08 | Large object bounds near edge and occlusion | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-GEO-09 | Admitted hold turn away within native distance and collision | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-GEO-10 | Admitted hold native cancellation on range/obstacle or release | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-GEO-11 | Native actual node zero remains original; unknown not zero | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-CHEST-01 | Closed ordinary chest instant success and actual state | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-CHEST-02 | Locked chest or objective hack not bypassed | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-CHEST-03 | Opened chest not reopened | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-CHEST-04 | Spawned contents not active until native delay ends | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-PICK-01 | Four material identities | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-PICK-02 | Small/large ammo shortage thresholds and 1pp grace | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-PICK-03 | Full reserve but missing clip; intentional policy versus native capacity | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-PICK-04 | Havoc native amount and no duplicate modifier | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-PICK-05 | Deployed ammo once per exact crate, native charges | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-PICK-06 | Four actual world Stimm definitions and empty slot | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-PICK-07 | Large pocketable crates and filled slot | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-PICK-08 | Expedition two currency tiers and three small loot tiers | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-PICK-09 | Expedition dropped loot ownership/native handler | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-PICK-10 | Heavy loot/objective/medical station/manual categories excluded | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-PICK-11 | Distinct large_ammunition_crate not deployed ammo | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FAITH-01 | Dauntless G all six resource models max charges zero; no auto grenade | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FAITH-02 | Dauntless F Holy Grenade does not make G pickup valid | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FAITH-03 | Native other class disable_grenade_pickups and talent sharing | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FAITH-04 | Setting grenades_threshold semantics explicitly agreed before change | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FAITH-05 | Native ammo sharing and special charges; no fabricated continuous refill | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-STORE-01 | Free Stimm/grenade vs identical store identity | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-STORE-02 | Store charge/currency not spent automatically | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-STORE-03 | Unknown safe-zone/store readiness fails closed for auto | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FLOW-01 | Native target selection without HUD timing dependency | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FLOW-02 | HUD fallback exact owner/target/node/type and current state | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FLOW-03 | Parser current target replacement and same-frame native reselection | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FLOW-04 | Physical E press/hold wins without claiming native start | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FLOW-05 | One synthetic edge, no repeats on delayed response | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FLOW-06 | Local START is not success; host/server terminal attribution | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FLOW-07 | Local cancel vs actual server stopped callback and late result | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FLOW-08 | No stale hold after native reset, reload or ownership change | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FLOW-09 | Protected reload, sprint and manual movement no synthetic interruption | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FLOW-10 | Puzzle, medical, deployment owners and exact handoff | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FLOW-11 | Delivered timeout fences exact owner/extension; no silent re-arm | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FLOW-12 | Scene, player, extension, disable/re-enable, reconnect retirement | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FLOW-13 | Clock missing and frame/resimulation evidence; no manufactured time | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FLOW-14 | Teammate ammo ping remains informational and bounded | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FLOW-15 | No new world scanner, camera/replication writes or native target override | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FLOW-16 | Dedicated host vs client, latency and failed authoritative interaction | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FLOW-17 | Current electrified interactee and changing native eligibility; no unsafe synthetic request | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FLOW-18 | UI/menu input filtering preserved | NOT_ATTEMPTED |
| OFFLINE40-AUTOLOOT-FLOW-19 | Native interaction input override/hold semantics; unsupported variants stay manual | NOT_ATTEMPTED |


## 12. External evidence boundaries and completion

Supplied Lua audit covers the exact AutoLoot owner, current native interaction paths, registered pickup categories and class conditions. Actual level-specific asset collision geometry, every level/component override, exact client/server frame ordering under lag and movement, authoritative callback origin under reconnect/prediction and actual pickup/charge receipt remain runtime/asset evidence boundaries. No new runtime log. No proof of every chest instance or whole-mod compatibility. Existing 360 failure is documented historical source evidence only. Report describes a design and proposed source changes, not a modified AutoLoot. No independent ordinary development requirement is promoted because the audit is complete.

Disposition: READ_ONLY_AUDIT_COMPLETE_FOR_SUPPLIED_LUA_SOURCE; next AutoLoot step AWAIT_USER_APPROVAL. Ordinary independent migration may resume under existing authorization, with startup P0 reopened if new evidence demonstrates a regression. The first proposed change is the exact native Expedition store exclusion and exact eligibility snapshot. No new feature execution or acceptance.
