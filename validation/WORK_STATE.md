# Smart Family B18 work state

- Mode: DEVELOPMENT_CANDIDATE. Branch: `smartfamily-143-b18`. B17 base: `59ef25b6c27cf2a7cad1c232b21328eb749165e7`. Recovered production checkpoint: `d73283e813687c16b0aa954589127632c3cd426c`. [Candidate identity](evidence_b18/candidate_identity.json).
- Recovery: the installed bytes matched the saved tested snapshot. The recovered local installer has SHA-256 `1586a599ffb9d6ce43f11c174dc300b3289c67f0990eef7feba437982f123853`. The branch stores the evidence and leaves the delivery ZIP in local storage.
- Previous paired run: 3,517 executions per build. B18 recorded 3,421 PASS, 83 NOT_VERIFIED, 6 NOT_APPLICABLE and 7 FAIL. It preserved all 3,406 historical B17 PASS and all 3,418 fresh B17 PASS. The run included controlled fixtures. [Direct evidence](evidence_b18/direct_b18/TEST_SUMMARY_143.csv).
- Recovered scope: 12 of 142 outstanding ranged fields passed their targeted routes. All 254 prior native absence certificates were reverified. SmartMatchmaking passed 81/81 and determinism passed 7/7 per build. Evidence includes 340 direct benchmark and 40 controlled equal-work measurements. [Ranged attempts](evidence_b18/ranged/RANGED_SCOPE_143.csv) · [Supplemental evidence](evidence_b18/supplemental/).
- Policy checkpoint: `73f4be5f775870370bf22d8caae19697a4ba2e5e`. DEVELOPMENT is the default. FINAL_VALIDATION and RELEASE require explicit authorization.
- Cleanup: [validate.py](validate.py) is the canonical entry point. The B17 tag retains the historical runners, reports and raw trees. [Offline commands](RUN_OFFLINE.md) · [Focused cleanup results](evidence_b18/cleanup/). Current validation retains the scenario inventory, original replay fixture, proof lineage and B18 run logs.
- Pending: full F/G routes, the remaining ranged fields, full LMB arbitration lifecycle, Staff variants, automatic special, camera handoffs, finish/dodge, and profiling. [Independent requirement inventory](evidence_b18/PENDING_SCOPE_143.json). Existing fixture gaps and unresolved outcomes remain open.
- Production cleanup deferred. A static scan covered 239 Lua files across SmartAbilities, SmartAiming, SmartCombatCore, SmartDefense, SmartMelee, SmartMatchmaking and SmartPetCommander. Three single-mention private declarations had no external registration or harness reference:
  - SmartAbilitiesActionCoordinator.lua: `boss_shield_invulnerable95`. Recheck shield and camera safeguards after F/G changes.
  - SmartAoEValue.lua: `length`. Verify AoE selection and ranking after eventual removal.
  - SmartPetThreatTracking.lua: `_skull_native_target_visible`. Verify skull target visibility and retention after eventual removal.
- Next: use the existing SmartAbilities coordinator and pinned ActionHandler fixtures to establish actual Zealot throwing-knife admission, preparation and release evidence. Retain the user’s designated valid aim through release, measure the handoff, and checkpoint each verified route.
- Deferred pending authorization: new full direct-parent validation on the final harness, complete dynamic 19-position release evaluation, delivery ZIPs and release tagging.

## Committed F/G development checkpoint

- Added bounded Zealot knife tracking through the existing camera lease. A local native projectile timestamp and shot counter on the matching action replace elapsed animation time as release evidence.
- An admitted ordinary area grenade can continue toward its original location through the existing native trajectory and safety checks. The fallback requires the exact new native aim context and excludes target-specific routes.
- Focused F/G cases exercise the pinned projectile fixed update and the grenade continuation boundary. Engine projectile effects, full native admission, and complete F/G route coverage remain open. The original cancellation contracts remain in the focused set.
- [Current pending ledger](CURRENT_SCOPE_143.json) reconciles recovered direct, Staff override, ranged and camera evidence. [F/G results](evidence_b18/development_fg/TEST_SUMMARY_143.csv).
- Next action: fix ordinary ranged fixture stamina context and verify the three affected native special cases.

## Ranged special fixture checkpoint

- Added the native stamina context and bound the pinned ActionPush and Stamina methods. The Flamer and both ordinary Laspistol routes dispatch one push, debit stamina and complete the same native context. Engine hit delivery is outside this fixture.
- Flamer special is resolved. Laspistol special remains partial for both marks because the Psyker branch and its warp charge still need evidence. The three original fixture errors are cleared. [Targeted results](evidence_b18/development_special/RANGED_SCOPE_143.csv).

## Helbore charge lifecycle checkpoint

- The three Helbore marks pass four newly mapped fields each using NativeLifecycle146. Ray loss and trigger disable settle an acknowledged charge via the native non-firing reload chain. Resource depletion consumes the last round, transfers the final reserve and settles. Empty ammo admits no input.
- Existing Helbore initial competing primary and active physical release cases were exercised through their established charge routes. Coverage is scoped to these marks and scenarios.
- [Field results and input regression](evidence_b18/development_helbore/). The [current ledger](CURRENT_SCOPE_143.json) excludes the twelve completed fields.

## Staff adaptation checkpoint

- Electrokinetic completes two separate owned charge contexts with an actual native Quell between them. The fixture retains both independent admissions, ACKs and terminals.
- Voidstrike increases and decreases its goal when native forecast evidence crosses the .35 damage breakpoint. The targets use different current health states in the same pinned breed and armor context.
- Voidblast, Inferno and Electrokinetic reject the premature native release and later complete the legally admitted action. Voidstrike did not reject at the tested early boundary, so its rejection case remains open.
- Six additional cases pass, taking scoped adaptive Staff coverage to 38/44. Actual equipment changes for four override cases and the Voidblast decrease are still unresolved. [Raw targeted evidence](evidence_b18/development_staff/).

## Melee camera generation checkpoint

- The camera fixture now waits for an exact native windup witness before stopping the action through the pinned ActionHandler. It verifies clean settlement and a different acknowledged generation with a native sweep terminal.
- Melee native generation is resolved. Defense-owner and weapon-switch handoffs remain open for both weapon families. [Recovered targeted results](evidence_b18/development_melee_camera/).

## Gate and dependency selection checkpoint

- Matrix completion uses the pinned template/field inventory. It accepts a matching executed outcome or an exact field-specific absence certificate. Incomplete, erroneous, duplicate and unproven rows cannot make a field pass.
- The package evaluates F/G, input, guard/special, cross-owner, camera and available instrumented profiling evidence against explicit required identities. Empty scopes stay open. The controlled Staff override rows cannot certify equipment handoff.
- Shared fixture or runner changes now select representative dependent scenarios in focused regression. The selection includes related camera and Staff adapters and requires explicit filters for unclassified fixture changes.
- [Gate self-tests and selected dependencies](evidence_b18/development_gate/). The full package path remains deferred.

## Helbore physical reload checkpoint

- All three marks accept the physical reload, transfer two reserve rounds into the empty clip and settle the native `action_reload` context without a shot. The common reload fixture uses the pinned `ActionReloadState` through the native ActionHandler.
- Three more ranged fields are resolved. [Focused reload results](evidence_b18/development_helbore_reload/RANGED_SCOPE_143.csv).

## Committed knife camera admission checkpoint

- Capture the physical look sequence, camera orientation and configured cone at the authorized input edge. The native start cannot reclaim the view after subsequent physical look movement. A defense request, occlusion, invalid native context or release ends tracking.
- Seven focused F/G cases pass. The knife case exercises the production input stamp and tracking together with the pinned projectile tick. The game-side dispatch and resource interfaces in that case use controlled boundaries. Lua compiles 942 files and the four offline smoke cases pass. [Focused evidence](evidence_b18/development_knife_admission/).

## Laspistol archetype special checkpoint

- Both marks pass the physical ordinary and Psyker push routes in independent archetype contexts. The actual `ActionPush` scheduler dispatches the Psyker push once at its pinned 0.4-second damage time. Native `ActionWeaponBase` and `WarpCharge` apply the 0.1 peril cost on that tick. Each route settles its own context and records stamina. Engine hit and damage were unobserved.
- The ranged ledger resolves both `special` and timed weapon-special `charge_release` fields for those marks. The pinned special uses a single press with timed dispatch and charge payment. [Raw scope evidence](evidence_b18/development_laspistol/RANGED_SCOPE_143.csv).

## Ranged physical fallback checkpoint

- Three native cadence cases verify physical click, hold and release after an acknowledged automatic action settles at ray loss. Auto, burst and single each admit the physical input in a new action context, emit and reach their own terminal. Empty physical frames stay quiet with no reopened automatic receipt.
- The gate recognizes these three template-specific fallback cases. Other ranged arbitration boundaries and templates remain open. The two affected existing input regressions also pass. [Focused input results](evidence_b18/development_input_fallback/TEST_SUMMARY_143.csv).

## Melee camera equipment handoff checkpoint

- The existing native equipment fixture exercises camera-guided melee admission, the legal physical `wield_2`, native unwield and secondary wield, and a distinct action context. The old melee camera selection survived the switch in the initial attempt. SmartAiming now clears that selection when its native inventory read enters the ranged lane.
- The focused switch and five related equipment and camera regressions pass. The switch records the exact native terminal with no replayed LMB and the controlled visual loadout boundary. [Before and after evidence](evidence_b18/development_melee_camera_equipment/).

## Finish evidence mapping checkpoint

- Mapped the different-top-threat requirement to its existing `finish_secondary_melee_record` identity. The recovered raw result has one accepted finish and a completed native sweep with a distinct top-threat sensor record. The original source and harness hashes match the raw evidence. The finish execution remains scoped to the controlled threat fixture. [Recovered raw result](evidence_b18/direct_b18/logs/test143__finish_secondary_melee_record.stdout.txt).
- After the melee camera handoff change, 942 Lua files compile and the four offline smoke cases pass. [Smoke results](evidence_b18/development_camera_smoke/).

## Plasma resources and vent checkpoint

- Both marks pass the physical native vent and reload lifecycles. The reload witnesses canister removal, reserve return, refill, heat clearing and the exact native terminal. The controlled vent observes heat falling to zero and subsequent legal primary admission.
- Both marks expend the last three rounds in one acknowledged native shot. An independent empty-ammo case starts with no rounds. With an eligible target, neither condition produces unauthorized charge or fire and the native direct-charge and brace inputs both reject.
- Eight ranged fields are resolved. Existing Plasma charged lifecycle and Inferno native rejection also pass in the shared fixture. [Focused matrix and dependent results](evidence_b18/development_plasma/).

## Voidstrike native rejection checkpoint

- The earliest Voidstrike windup permits its release under the pinned native graph. The fixture therefore uses an applicable denial: a legal physical Quell replaces the observed charge, and the pinned ActionHandler rejects that charge release during Quell.
- Both original contexts settle with zero fire ACKs or emissions. A separate charge and projectile then enter a new context, record one ACK and one emission, and finish. All four native Staff rejection cases pass. Adaptive Staff coverage is 39/44. [Raw targeted results](evidence_b18/development_voidstrike_rejection/).

## Voidblast health-drop adaptation checkpoint

- Voidblast cannot forecast its explosion at idle because the pinned position finder has yet to produce a marker. Its admitted charge now records the current same-target health when an initial native plan provides no health snapshot. The existing bounded refinement uses the live marker and native forecast after the real health drop.
- The 540-to-162 HP case reduces the goal from 0.70 to 0.35 and the native explosion consumes 0.35 with an exact ACK and terminal. Stable 162 and 342 HP cases consume about 0.7056, which covers both native forecasts. The 450 HP case needs full charge. Six focused cases and four smoke cases pass. Adaptive Staff coverage is 40/44. Actual equipment switches and subsequent independent actions in the four override cases remain open. [Results and forecast traces](evidence_b18/development_voidblast/).

## Hitscan native cadence proof checkpoint

- Eight ranged fields resolve through source-only verification for the dual pistols and the two Needlepistol marks with pinned secondary-slot identities. Alternating hand and applied chem configuration do not change the pinned hitscan scheduler's handling rate. The available automatic, single or burst mode remains mechanically distinct.
- Reverified the 254 historical certificates against the changed verifier, preserving their identities. The Needlepistol Mk3 cadence rows remain open because its existing graph lacks a pinned equipment slot identity. Two controlled attempts observe single cadence only. [Scoped certificates, attempts and proof regression](evidence_b18/development_hitscan_proofs/).

## Plasma active handoff and single-shot mapping checkpoint

- Both Plasma marks first establish an owned native brace at 0.125 charge. Loss of ray and trigger disable settle that exact context with zero ACKs, shots or stale offensive input. A native physical reload replaces the active brace, fills 30 to 40 rounds, and records the old and new terminals without replay. [Focused handoff results](evidence_b18/development_plasma_handoff/RANGED_SCOPE_143.csv).
- The matrix now maps each Helbore and Plasma `native_single` field to the existing native release case. The recovered B18 raw markers and hashes show one native emission for each exact specialized action. Those scoped historical rows were reused without running their completed cases again. [Recovered results](evidence_b18/direct_b18/TEST_SUMMARY_143.csv).

## Focused camera timing checkpoint

- One paired offline round ran the full melee and ranged camera callbacks on isolated B17 and B18 snapshots. Each of the four measurements verified all five attempted operations. Melee CPU time was 0.562230 s on B17 and 0.570626 s on B18. Ranged CPU time was 0.115040 s and 0.105365 s. These are direct-deadline fixture timings. Budget-stop counts were unobserved, and LIVE FPS is outside this evidence. [Raw measurements](evidence_b18/development_camera_performance/).
- The current ranged ledger includes the six new Plasma interruptions and the five mapped historical single-shot fields. It has 83 remaining positions. [Current pending ledger](CURRENT_SCOPE_143.json).

## Zealot throwing knife native route checkpoint

- The production G commit feeds the pinned input parser, ActionHandler and `ActionSpawnProjectile`. The case holds the original target through its controlled movement, dispatches once in the admitted context, spends the last charge through native ability resource methods, and reaches the matching terminal. A second admission with no charges is denied. Current equipment remains in its originating secondary slot.
- The registered production orientation callback drops the camera lease on the next tested frame, 0.0167 s after dispatch. Target geometry, rendering, projectile engine effects and hit/damage use controlled or unobserved boundaries as recorded in the raw result. The remaining F/G routes and aliases stay open.
- All ten selected F/G and shared ranged regressions pass. [Route and regression results](evidence_b18/development_knife_full/TEST_SUMMARY_143.csv).

## Helbore camera targeting checkpoint

- The existing camera route now observes the actual `NativeLifecycle146` charge receipt, matching native release and separate shot context for all three Helbore marks. Each side and rear approach reaches the verified front lane before charge admission, spends ammunition and settles the native action.
- The first target stays alive during the change. Its acknowledged release and terminal settle before a separate receipt acts on the newly selected target. Six ranged fields and six canonical cases resolve. All five affected camera regressions pass. [Focused matrix and camera results](evidence_b18/development_helbore_camera/).

## Melee camera defense handoff checkpoint

- A fresh threat record enters the existing Core arbiter and admits a native guard with verified request provenance. The camera stops its offensive turn for 21 native guard frames with no stale primary edges. The guard settles by native hold release and an independent camera-guided attack completes in a different context.
- Five selected guard and camera tests pass. Ranged defense-owner and weapon-switch camera handoffs remain open. [Focused native results](evidence_b18/development_melee_camera_guard/TEST_SUMMARY_143.csv).

## Specialized native cadence proof checkpoint

- Twelve previously unresolved auto or burst fields resolve through pinned action graphs and their exact dispatch classes. The proof checks the declared flame and hitscan schedulers and distinguishes projectile dispatch, explosion, chain effects and Plasma overheat from repeating weapon fire.
- The verifier still leaves unsupported cadence graphs open. All gate and native branch self-tests pass. Sixty-five ranged fields remain. [Scoped source certificates](evidence_b18/development_specialized_cadence/).

## Helbore HIP-to-ADS checkpoint

- Each Helbore mark completes its native HIP shot before the physical ADS hold admits a different native charge and release. Both contexts acknowledge and settle, both shots spend clip ammunition, and ADS remains physical through the second terminal.
- Three mode-transition fields and two affected charge regressions pass. [Focused fields and regression](evidence_b18/development_helbore_modes/).

## Plasma charged receipt and mode transition checkpoint

- Both Plasma marks emitted the braced shot under continued physical RMB, but the prior controller cleared its receipt when that input became a subsequent override. The controller now checks the matching native handler, action component, start time, action context and input before honoring the subsequent override.
- Both mode transitions pass with one quick ACK, one charged ACK, physical RMB preserved, clip 30 to 27 to 20, and distinct native terminals. Six targeted input regressions, six handoff matrix cases and four smoke cases pass. The 942-file Lua syntax check reports zero errors. [Before, after and dependent results](evidence_b18/development_plasma_modes/).

## Staff native generation and physical Quell checkpoint

- All four Staff marks establish an acknowledged native charge. Physical Quell replaces it in a different context, rejects the old release, and settles without stale primary, fire ACK or emission. A later legal charge and shot occupy separate native contexts and record one ACK and terminal.
- Eight matrix fields and three selected Staff regressions pass. The four adaptive quick-wield scenarios still require a physical equipment transition and a subsequent independent action in the destination slot. [Scoped matrix results](evidence_b18/development_staff_generation/).

## Staff primary-to-secondary mode checkpoint

- Each Staff first admits a physical-format native primary pulse, observes the automatic ACK, pays native peril and reaches the matching terminal. A separate controlled target-health observation makes the charged option eligible. The actual owned native charge then emits and settles a different context, with its own controller ACK and resource debit.
- Five ranged fields pass, including the Inferno primary's single native pulse, plus two affected Staff regressions. [Mode and scheduler evidence](evidence_b18/development_staff_modes/).

## Physical held-special checkpoint

- Each Staff and Helbore mark admits its pinned physical special, enters the native sweep damage window, and settles the same action. The Helbore Mk1 and Mk2 stab and all four Staffs verify light and heavy ownership. The Mk3 slash settles through its own native action end. Engine collision and hit delivery remain outside the controlled sweep evidence.
- Seven special fields and two affected regression cases pass. Forty ranged fields remain. [Scoped matrix and regression results](evidence_b18/development_special_hold/).

## Adamant stance native F checkpoint

- The production F transaction admits the pinned Adamant stance through the native ability parser and ActionHandler. The exact action spends the last charge and 50 resource units, dispatches the native stance buff and toughness recovery requests, then reaches its matching terminal and settles the coordinator.
- The orientation callback leaves camera and equipment with the player. There is one F edge, and native admission rejects a second activation at zero resources. Engine buff and toughness application are outside the controlled dispatch boundary.
- The stance route and two affected F/G regressions pass. Two of 56 full offline F/G routes have execution evidence. [Scoped results](evidence_b18/development_adamant_stance/TEST_SUMMARY_143.csv).

## Helbore physical reload override checkpoint

- Each mark has an acknowledged charge when a physical reload edge supersedes it in the native parser. The old context terminates by interruption with no release or emission. The separate reload context completes and transfers ten rounds from reserve to clip. Primary inputs stay clear after the handoff.
- Three hard overrides and three affected charge and reload regressions pass. Thirty-seven ranged fields remain. [Scoped matrix results](evidence_b18/development_helbore_override/RANGED_SCOPE_143.csv).

## Staff native peril payment and recovery checkpoint

- Each Staff fires a native primary at 0.785 peril, pays 0.075 and reaches its terminal. The production fallback peril cap now denies another automatic shot at 0.86 with an eligible target. There are no offensive input edges or further emissions in the guarded interval.
- Physical Quell lowers the meter to zero and reaches its terminal. A separate automatically owned primary pays native peril again and settles with its own ACK. The SmartOverloads integration is outside this focused fallback-cap case.
- Four resource fields, five dependent matrix field results and one repeated-cycle regression pass. Thirty-three ranged fields remain. [Scoped resources and regressions](evidence_b18/development_staff_resources/).

## Shotgun pellet cadence proof checkpoint

- Four automatic and burst fields for the two double-barrel marks resolve through pinned source. Each ordinary root uses a primary press and a handling definition without repeated fire. The pellet scheduler completes the selected shell, including its ammunition-selected configuration, without scheduling another shot.
- The scoped certificates include the native handler, weapon handling fallback and pellet scheduler. The gate and 29 branch checks pass. All 254 historical certificates retain their verified identities. Twenty-nine ranged fields remain. [Source-only proof evidence](evidence_b18/development_pellet_cadence/).

## Autogun and Galvanic physical bash checkpoint

- Autogun Mk2 executes its light and heavy held-special bashes. The Galvanic Rifle executes its directly admitted bash. All three native sweep windows and matching terminals are observed. Engine contacts and damage remain outside the controlled sweep boundary.
- The pinned input graphs expose the bash roots and contain no route to the flashlight toggle definitions. Both special fields pass. Twenty-seven ranged fields remain. [Source graphs and execution](evidence_b18/development_rifle_bashes/).

## Shotpistol Shield ADS and mode transition checkpoint

- The native HIP shot completes before physical RMB admits the shield's actual `block_aiming` action. A separately acknowledged blocking shot emits in ADS while preserving physical RMB. The native shot and block settle, and release clears the alternate-fire state.
- One physical mode sequence verifies two matrix fields. Five affected mode, blocking and reload regressions pass. Twenty-five ranged fields remain. [Scoped ADS and mode results](evidence_b18/development_shield_modes/).

## Grenadier Gauntlet last ADS round checkpoint

- Physical ADS remains held while the existing ResponsiveTrigger path emits and acknowledges the last native round. The exact shot completes. Native ammo admission denies another shot and ninety further input frames remain quiet with zero clip and reserve.
- One resource field and four affected ADS, reload and ammunition regressions pass. Twenty-four ranged fields remain. [Scoped ADS resource evidence](evidence_b18/development_gauntlet_ammo/).

## Grenadier Gauntlet ADS camera checkpoint

- Physical ADS remains held after the native aim action reaches its legal shot state. The registered camera approaches from 90 and 180 degrees, reaches the verified front lane and admits one assured native shot with exact ACK and ammunition payment in each trial.
- A separate scenario settles the original shot and acquires another live target in an independent action. The prior target remains alive and becomes obstructed. Both native contexts and terminals are observed under continued physical ADS.
- Two matrix fields and two corresponding canonical cases resolve. Three affected camera regressions pass. Twenty-two ranged fields remain. [Scoped ADS camera results](evidence_b18/development_gauntlet_camera/).

## Double-barrel Mk3 second native receipt checkpoint

- After one shot, native idle retains a finite prior start timestamp. The next ammo-gated shot emitted but lost its receipt on the special-mode transition. The existing ResponsiveTrigger branch now corroborates the exact component, new context, later start and matching raw input before honoring the mode change.
- The camera case changes to a second live target, settles two independent native contexts and verifies the ammo-selected shell in each. Clip progression is 30 to 28 to 26. The pre-fix trace and its separate harness identity are retained.
- One ranged field and its corresponding canonical scenario resolve. Eight affected regressions and four smoke cases pass. The 942-file Lua syntax check reports zero errors. [Before, after and regression results](evidence_b18/development_shotgun_camera/).

## Plasma quick-charge camera and Gauntlet permission correction

- The Plasma quick shot follows its native fully-charged transition and has no direct primary parser root. Its camera profile now follows the exact legal input and pinned charge destination. The shared alignment check requires the existing verified front handoff for a rear target, including when the specialized controller reads the current center ray first.
- Both marks complete the 90- and 180-degree routes and the independent target switch. Each charge and shot has its own native context. Each emitted shot is acknowledged and spends three rounds. Four ranged fields and four canonical scenarios resolve.
- The Gauntlet camera fixture now exposes the same physical RMB state to the orientation reader and the native parser. Its front target switch passes under physically held ADS. Its 90- and 180-degree probes correctly deny rear steering and emit no offensive input. The prior rear PASS is superseded and the full automatic side/rear route remains NOT_VERIFIED.
- Twelve affected regressions and four smoke cases pass. The 942-file Lua syntax check reports zero errors. Eighteen ranged fields and fourteen canonical scenarios remain. [Scoped camera and input evidence](evidence_b18/development_plasma_camera/).
