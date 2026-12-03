# Smart Family B18-4 work state

Branch `smartfamily-143-b18`. `MODE=DEVELOPMENT`, `VALIDATION_AUTHORIZED=NO`, status `DEVELOPMENT_CANDIDATE`. The resumed production checkpoint is `d0b6ad06` and includes `016bc00a`, `28c78e52`, `69361814` and `8dcae770` from the continuation of `6f4e93b9`. The pinned B17 acceptance baseline is `59ef25b6c27cf2a7cad1c232b21328eb749165e7`. [Policy](../AGENTS.md) · [Scope and per-group status](CURRENT_SCOPE_143.json)

## Resumed work

- Regenerating F preserves bounded ready time between combat encounters and pauses accumulation during travel. Capped Adamant and Ogryn charges can use smaller verified groups. Assail can spend a quickly regenerating final shard on a verified one-shard special or sniper opportunity. Native admission, ownership and aim still gate use.
- Veteran accuracy offers the existing ResponsiveTrigger a single hit-scan request with ordinary auto-fire enabled. Ordinary responsive fire waits for the admitted shot's stat and ammunition receipt. The managed preset, separate opt-in and finale arming govern assistance.
- Penance attempts use native inclusion, a pre-action progress sample and a bounded retry delay after observed completion. Ogryn's charge-distance objective uses a distance opportunity. Managed talent plans weigh confirmed unfinished progress and actual support talents. SmartAiming uses the native Volley Fire breed condition for its weakspot kill preference.
- SmartMatchmaking retains confirmed ordinals before chat publication and retries from the current snapshot. The native weapon registry comparison found 71 melee and 65 ranged marks matching the historical identities. Slot and mechanism gaps remain open, including Needle Pistol M3 equipment identity. Confirmed contact-limited melee specials carry their native remaining activation count into combo valuation.

## Production implementation

- SmartMelee profile labels now use registered English and Polish option keys. Explicit presets apply the existing FOV, strength and normal turn speed values. Both off-FOV speed controls stay independent, saved sliders are retained on reload, and Custom has its own saved values. The automatic trigger remains enabled by default and admits the configured 0.1-degree minimum. The focused Smart Family review also restored the Cyber-Mastiff group tooltip. Project-owned live text and bundled docs use ASCII hyphens.
- Veteran accuracy offers optional single hitscan assistance through the existing ResponsiveTrigger. It requires a fresh native stat and equipment snapshot, a hostile first hit, spread clearance and capacity for one miss. Native shot receipt, one-round consumption and matching stats are required before another request. The active option defaults to off and keeps existing reload and equipment control. Finale arming and whole-mission acceptance remain separate from firing.
- SmartMatchmaking retains confirmed stage numbers through transient overlap. A lower stage requires removal of the prior stage through its exact native reset in the same level. The native inventory accounts for 22 numbered routes, two named routes pending complete transition evidence, Expedition section counters, Mortis waves and six non-stage templates. Dark Communion and Spillway show the known phase with `?/?`.
- F cooldown preference reads native effective regeneration and use cost. Full single-charge F and genuinely renewable multi-charge F receive bounded credit while fighting. Execution still requires a verified shooting window, current ammunition and native admission. Scarce G retains its existing last-charge checks. SmartRecoil presentation and ownership were reviewed with no source-backed change identified.
- F/G continues reading the exact native action after acknowledgement and retains its scheduled native finish. Paid Punk Rage and observed fresh Veteran Volley Fire or Infiltrate effects can settle while the buff continues. Active Veteran effects guard against redundant automatic casts. Exact Quick Flash and equipped grenade release witnesses require actual native dispatch and a corresponding cost. Genuine physical input and defensive priority still use the shared arbiter.
- Ranged target comparison uses weapon mode, armor, native damage and a bounded existing shortlist. It preserves urgent threat tiers and recognizes a verified zero-damage incumbent. Zone choice uses native time to first or next shot, spread and reachable geometry. An acknowledged automatic action can keep firing through small changes while the current ray remains a safe hostile path.
- Shotgun selection compares the ordinary and exact alternate native shell, resource and native load time. The cleaving alternative uses the native horizontal envelope for at most three already admitted targets. The native pellet minimum floors power after predicted contact. The geometric estimate awaits comparison with actual pellet contacts and native stagger or burns.
- Transonic weighs the current encounter against both native transition times and useful time in the active Zealot effect. Arc Maul rereads the live charge before deactivation and applies existing quiet and capacity rules. Crowbar and Saw keep their native manual-toggle state through powered sweeps, with a final live reread before automatic activation. The shared planner samples timing with each selected action's handling template. Both Zealot post-dash variants retain the scale of started actions and apply expiry at later action starts on supported edges. Melee retains a valid reachable incumbent over a marginal alternative.
- Dual Shivs uses the actual parser and both marks' native throw. Projectile acknowledgement requires the exact action context, generation, charge decrement and shooting-status evidence. Camera restoration stays within the current player, weapon and simulation. The client attack report RPC lacks the action identity needed to recover an unmatched exact local contact. Such reports remain outside learning samples.
- Pooled aim and AoE scratch entries release their target references after use. The shotgun scene stores at most three scalar observations. The ranged damage memo releases profiles on frame or player change and clears at aim suspension and mission boundaries. The native source, prior defense settlement, equipment handoff and manual mission-object handling remain covered by their existing independent requirements.

## Pending implementation and acceptance

- Broader native attack-mode value, persistence for other powered special families, shotgun burn or stagger value, and F/G effect valuation across all applicable families remain partial. Candidate timing around Zealot buff expiry still needs comparative native execution before, across and after the boundary. All 71 templates and both Shivs marks still need comparative native evidence. The supplied RuntimeFix2 sample identifies only that earlier build. [Runtime observations](evidence_b18/B18_4_RUNTIME_OBSERVATIONS.md)
- The 56-position F/G inventory still has unresolved shared routes. Four Staff equipment overrides have controlled native-wield fixtures awaiting execution. Adaptive Staff and twelve LMB conflicts remain regression scope. Two ranged camera cases, one automatic high-value special, eight finish, nine dodge and twelve manual-object requirements await exact applicable evidence. Remaining implementations and fixture gaps are tracked independently. [Scope](CURRENT_SCOPE_143.json)
- Ten ranged fields remain unresolved. The Gauntlet fixture now covers its ADS-only projectile transition and exact return to hip. A separate pinned-source proof candidate exists for auto and burst. The shield Shotpistol special fixture covers native light push with stamina and heavy sweep. These additions await execution. Gauntlet physical ADS still prevents rear steering. Needle Pistol mode fields lack resolved player-slot applicability.
- The approximately 55-minute heap assertion remains unverified for the current bytes. The latest RuntimeFix2 log ends after approximately 26 minutes with Lua accounting at 755.6 MiB and admission paused. The prior memory evidence, current ownership corrections and future long-session evidence are tracked separately.
- Full acceptance requires actual LuaJIT before later stages, at most 55 upvalues per function, exact-source comparative witnesses and all existing suites. The 1,846 melee and 1,560 ranged matrix fields, 19 gate positions, 340 benchmarks, 12 profiling markers, seven determinism variants and SmartMatchmaking requirements are retained. Current-compilation, offline, memory, performance and LIVE results are `NOT_ATTEMPTED`. Final dead-code cleanup follows remaining functional work. [Runner](RUN_OFFLINE.md) · [LIVE acceptance](LIVE_TEST_PLAN.md)

## Production diff against the prior B18 checkpoint

The production diff contains 37 files, 1131 additions and 345 removals. Runner, harness, evidence, inventory and documentation use separate Git diffs.

| Production file | Added | Removed |
| --- | ---: | ---: |
| PenanceAdvisor.lua | 2 | 2 |
| PenanceAdvisor_data.lua | 6 | 0 |
| PenanceAdvisor_localization.lua | 14 | 9 |
| veteran_accuracy_finish.lua | 109 | 35 |
| SmartAbilities.lua | 1 | 1 |
| SmartAbilitiesActionCoordinator.lua | 158 | 40 |
| SmartAbilitiesPolicy.lua | 45 | 7 |
| SmartAbilitiesResource.lua | 27 | 11 |
| ResponsiveTrigger.lua | 1 | 0 |
| SmartAimingConfigurationAndContext.lua | 3 | 0 |
| SmartAimingDamageAndWeakspots.lua | 29 | 15 |
| SmartAimingRuntimeAndLifecycle.lua | 79 | 10 |
| SmartAimingSpread.lua | 8 | 0 |
| SmartAimingTargetEvaluation.lua | 48 | 3 |
| SmartAimingTargetUtility.lua | 49 | 12 |
| SmartAimingTriggerAndLedger.lua | 47 | 5 |
| SmartAimingZonePolicy.lua | 11 | 5 |
| SmartAiming_localization.lua | 2 | 2 |
| SmartAoEValue.lua | 41 | 26 |
| SmartFireCycle.lua | 2 | 2 |
| SmartMatchmaking.lua | 24 | 3 |
| SmartMelee.lua | 38 | 63 |
| SmartMeleeActivationPolicy.lua | 25 | 24 |
| SmartMeleeAttackExecutor.lua | 12 | 2 |
| SmartMeleeChainSearch.lua | 7 | 4 |
| SmartMeleeCombatPlanner.lua | 21 | 4 |
| SmartMeleeDecisionEngine.lua | 40 | 15 |
| SmartMeleeDualShivsThrow.lua | 63 | 21 |
| SmartMeleeNativeActionGraph.lua | 158 | 8 |
| SmartMeleePlanLifecycle.lua | 5 | 1 |
| SmartMeleeRangedUtility.lua | 10 | 2 |
| SmartMeleeSpecialResourcePolicy.lua | 11 | 2 |
| SmartMeleeSpecialSemantics.lua | 17 | 0 |
| SmartMeleeTrigger.lua | 1 | 2 |
| SmartMelee_data.lua | 4 | 4 |
| SmartMelee_localization.lua | 9 | 5 |
| SmartPetCommander_localization.lua | 4 | 0 |
