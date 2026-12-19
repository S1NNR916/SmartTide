# SmartTide full validation

## Summary

Pack inventory and retained offline suites at ef06aaea. Combat probes and the consolidated verdict follow in the next batches.

## Findings

S means statically verified. T means verified by synthetic test. L means GAME ONLY. A redacted game log is needed to assess frequency or actual effect. File names refer to the mod column under `install/mods/` unless a repository path is given. Native references below are relative to `native_source/Darktide-Source-Code-1.14.3/scripts/`. A dash in the commit column means no attribution to the six reviewed changes. Counts are by underlying issue.

| severity | mod | file:line | commit | description | evidence | suggested fix |
|---|---|---|---|---|---|---|
| major | validation | validation/harness/check142.py:26, test141.lua:99, test_smm143.lua:6-9,41, economy_assignment117.lua:29 | - | M7. The retained acceptance fixtures cannot exercise most current paths. | T. 3,483 direct errors, 135 ranged field errors, 7 failed determinism variants and 266 economy startup errors. Multiple fixtures omit current loader dependencies. See Checks run. | In a separate validation change, supply current dependency contracts, generate the 1.14.3 registry externally and model deferred class registration. Rerun every blocked case before using acceptance totals. |
| minor | SmartDefense | SmartDefenseBursterWindow.lua:151-155,349,444-458 | - | N3. The window reads two manual flags without an observable producer. | S. _physical_special_held and _physical_dodge_held only occur here. SmartCombatManualOverrides.lua:588-597,949-974 uses local edges and a dodge deadline. Other guards may still preempt. | Use the current Core physical sample in the window, including release and generation, and check simultaneous special and dodge takeover. |
| minor | Alfs_DMF_Extensions, markers_aio | icon_package_loader.lua:137,180 and icon_package_loader.lua:130,175 | - | N4. Both loaders assign the same global PACKAGE_REF. A deferred callback can use the other mod's package owner. | S/T. Both consumers read the free name. After ordered stub load its value was MarkersAIO. | Capture the package reference locally per loader and use the same reference for its lifetime. |
| minor | enemies_improved, PenanceAdvisor | healthbar_template.lua:1314,1318 and settings_functions.lua:498-500 and smart_penance_preset_builder.lua:701 | - | N5. Toughness and RGB temporaries and a busy helper escape into globals. | S. Luacheck W111 and direct assignments. T. The busy helper was visible on the global table after startup. No second literal use of its name was found. | Scope the temporaries locally and keep any required busy query on the owning API. |
| minor | SmartPetCommander and five UI mods | SmartPetCommander_data.lua:166 and SmartPetCommander_localization.lua:1349-1361 | - | N6. Missing or non-string EN/PL labels affect 19 EN and 296 PL entries in the sampled widget tree. | T. flame_mode_policy is absent from both returned languages. S. Its bilingual table sits inside the Polish override map whose loop only updates existing entries. See per-mod counts. | Put the policy and choices in the returned base localization. Supply missing translations for the other affected settings and verify generated widgets with full game lists. |
| minor | SmartAiming, SmartPetCommander | SmartAiming_data.lua:45-68, SmartAimingWeaponAndVisibility.lua:67-72, SmartPetPurgatorTransactions.lua:437-441 | - | N7. Absent settings can select behavior different from the UI defaults. | S. Enemy FOV, strength and speed fallbacks are 6/30/720 versus 18/100/1080. Flame elite/trash minima fall back to 3/5 versus 2/4 at SmartPetCommander_data.lua:202-215. | Use the declared defaults on missing reads, preserving explicit presets, migrations and deliberate fail-closed gates. |
| minor | Alfs_DMF_Extensions, enemies_improved | mod_tabs.lua:254,350 and ei_editor_pages.lua:615 and enemies_improved.lua:931-1098 | - | N8. Three sources depend on goto and labels outside Lua 5.1. | T. Stock luac rejects all three. LuaJIT 2.1 accepts them. | Track as a portability dependency. Seek compatible upstream sources if strict 5.1 is required, preserving third-party bytes in the current snapshot. |
| minor | validation | OFFLINE142_INSTALLATION_MANIFEST_SHA256.txt:1 and validation/manifests/SMM_143_SOURCE_FINGERPRINT.json:4-6 | - | N9. Archived identities do not describe the tested tree. | T. 115 install digests differ, one file is extra and 118 canonical source entries differ. MODPACK_VERSION.json counts 968 Lua sources versus 969. | Generate new identities only during authorized packaging and preserve the original baseline. |
| nit | SmartAiming, SmartPetCommander, SmartSupport | SmartAimPriority.lua:1, SmartPetThreatTracking.lua:1, SmartSupportConsumableTransactions.lua:1 | - | T1. A UTF-8 BOM prevents direct stock luac parsing. | T. Removing just three prefix bytes in a pipe made each compile. S. DMF core/io.lua:77-85 strips this prefix. | Include the DMF normalization step in portability checks and retain a separate raw-file check. |
| nit | pack | Enhanced_descriptions/Colors_Keywords_Numbers/COLORS_KWords.lua:1 and Stimmfo_localization.lua:17 | - | T2. The tree misses the literal zero-CR and ASCII dash targets outside Smart-prefixed Lua. | S. 188 mod text files contain CR and seven contain non-ASCII dashes. The load list itself is unchanged. | Separate vendor and frozen baselines in future hygiene checks. Preserve their bytes and load order. |

## Per-mod status

Rows follow the active load order, then the three inactive or infrastructure directories. T covers entry completion with stubs. Held means no full entry execution. J is LuaJIT success, the number is the Lua file count, and 5 means raw luac 5.1 success for all. BOM and goto identify exceptions in T1 and N8.
Limits show separate maxima for JIT upvalues and register slots. All satisfy the requested variable limits. Slots include temporaries. Hooks show lexical wrapper/safe/origin/require counts including SmartMatchmaking helper names. These are candidate sites, including framework definitions. Indirect registrations, retries and dynamic expansion change actual counts.
Input identifies the relevant control or user interface surface. A dash means no separate gameplay input producer identified. Settings are nonempty EN/PL label counts out of the sampled setting IDs. A dash means no such widgets sampled.

| mod | load | syntax | limits | hooks | input | settings EN/PL | notes |
|---|---|---|---|---|---|---|---|
| DT13Compat | T | J 3, 5 | 8/46 | 3/0/0/0 | - | - | Compatibility wrappers |
| CleanModMenu | T | J 3, 5 | 8/26 | 0/0/0/0 | options | - | Direct DMF method replacements, reload L |
| Alfs_DMF_Extensions | T | J 19, goto | 20/44 | 2/3/0/0 | options | 9/0 of 9 | N4, N6, N8 |
| HighestBlessingTier | T | J 3, 5 | 2/15 | 0/1/0/0 | UI | - | Blessing display |
| REALPRICES | T | J 3, 5 | 2/20 | 1/4/0/0 | UI | 6/6 of 6 | Store signature check below |
| AutoTitleContinue | T | J 3, 5 | 2/17 | 0/4/0/1 | continue | - | Title transition L |
| SmartGraphics | T | J 12, 5 | 54/190 | 0/0/0/0 | training | 23/23 of 23 | Calibration filter, indirect hooks |
| NumericUI | T | J 15, 5 | 28/90 | 11/20/0/9 | HUD | 82/82 of 82 | Deferred game modules |
| Enhanced_descriptions | T | J 33, 5 | 6/101 | 2/2/0/0 | UI | 67/64 of 67 | N6, generated descriptions |
| RollingSteelTimer | T | J 3, 5 | 6/39 | 0/1/0/1 | HUD | - | Mission timer |
| Stimmfo | T | J 4, 5 | 7/21 | 1/3/0/0 | HUD | 5/5 of 5 | Item display |
| true_level | T | J 15, 5 | 10/67 | 2/33/0/0 | UI | 164/0 of 164 | N6, profile levels |
| SimpleAssets | Held | J 19, 5 | 10/36 | 0/0/0/0 | - | - | Windows native library held, order 13 |
| InformationOverload | T | J 159, 5 | 39/179 | 41/62/0/16 | UI | 3/3 of 3 | Order 14, distinct View aliases |
| markers_aio | T | J 28, 5 | 15/86 | 4/17/0/1 | markers | 377/327 of 377 | N4, N6 |
| SafeRoute | T | J 8, 5 | 29/42 | 0/0/0/0 | markers | 7/7 of 7 | Route state |
| SmartCombatCore | T | J 67, 5 | 23/92 | 12/15/0/0 | broker | 3/3 of 3 | Manual sample, tickets, horde and budget T |
| SmartWeaponReports | T | J 3, 5 | 4/10 | 0/0/0/0 | - | - | Registration through Core, retry |
| SmartGore | T | J 8, 5 | 21/68 | 1/1/0/0 | - | 797/797 of 797 | Generated settings |
| SmartDefense | T | J 11, 5 | 19/93 | 0/0/0/0 | Core dodge/block | 28/28 of 28 | M1, M2, N1, N3 |
| SmartMelee | T | J 45, 5 | 22/129 | 1/3/0/0 | Core attack | 20/20 of 20 | M4, N2, hold loss T |
| SmartAbilities | T | J 29, 5 | 55/163 | 73/19/0/0 | Core F/G | 51/51 of 51 | M5, 55 upvalues, release T |
| SmartSupport | T | J 9, BOM | 11/42 | 0/1/0/0 | Core items | 6/6 of 6 | Consumable transactions |
| SmartAiming | T | J 59, BOM | 42/96 | 9/36/0/0 | fire | 85/85 of 85 | M3, N7, center ray T |
| SmartRecoil | T | J 7, 5 | 5/31 | 7/3/0/0 | camera | 8/8 of 8 | Frozen, rotation signatures S |
| SmartPetCommander | T | J 27, BOM | 29/89 | 17/12/0/1 | pet | 177/177 of 178 | M6, N6, N7 |
| AutoLoot | T | J 3, 5 | 15/72 | 5/5/0/0 | interact | 10/10 of 10 | Parser and retirement |
| AutoTag_Survey | T | J 13, 5 | 7/33 | 4/1/0/0 | tag | 81/81 of 81 | Survey boundary |
| enemies_improved | T | J 30, goto | 23/85 | 1/12/0/1 | HUD | 312/261 of 330 | N5, N6, N8 |
| crosshairs_fix | T | J 7, 5 | 6/32 | 1/2/1/0 | HUD | 2/2 of 2 | Origin replacement, extra argument check |
| red_weapons_at_home | T | J 3, 5 | 5/24 | 0/0/0/1 | UI | 9/9 of 9 | Deferred module |
| god_stat_checker | T | J 16, 5 | 41/177 | 8/0/0/1 | UI | 77/77 of 77 | Stats |
| LoadoutNames | T | J 4, 5 | 4/18 | 12/0/0/2 | UI | 6/6 of 6 | Loadout naming |
| loadout_vault | T | J 5, 5 | 20/112 | 0/1/0/1 | UI | 13/13 of 13 | Loadout state |
| BetterInventory | T | J 109, 5 | 53/144 | 29/37/0/1 | inventory | 496/496 of 496 | Frozen, mastery T, economy fixtures blocked |
| SortBrunt | T | J 3, 5 | 1/8 | 2/1/0/0 | UI | - | Store ordering |
| dupe_checker | T | J 3, 5 | 18/54 | 1/1/0/1 | UI | 8/8 of 8 | Duplicate item display |
| TalentRefundBelow | T | J 3, 5 | 9/46 | 5/8/0/0 | talents | 4/4 of 4 | Tree edits L |
| Mission Rewards | T | J 6, 5 | 9/27 | 0/0/0/1 | UI | 5/5 of 5 | Rewards |
| MissionBrief | T | J 4, 5 | 12/27 | 0/3/0/1 | UI | 4/4 of 4 | Briefing |
| LoadingBar | T | J 6, 5 | 10/33 | 2/4/0/0 | UI | 8/8 of 8 | Loading state |
| QuickMissionLoad | T | J 5, 5 | 15/35 | 3/2/0/0 | mission | 2/2 of 2 | Transition events |
| shared_progress | T | J 3, 5 | 8/24 | 2/0/0/0 | UI | - | Progress |
| quickevent | T | J 3, 5 | 11/83 | 11/1/0/0 | mission | 1/1 of 1 | Board actions |
| RerollContracts | T | J 3, 5 | 17/50 | 0/11/0/0 | contracts | 6/6 of 6 | Backend effects L |
| havoc_headcount | T | J 3, 5 | 5/16 | 1/2/0/0 | UI | 3/3 of 3 | Havoc |
| mod_shrine | T | J 3, 5 | 38/205 | 1/6/0/0 | UI | 5/5 of 5 | 199 simultaneous locals |
| SmartPuzzleSolver | T | J 15, 5 | 19/55 | 10/18/0/13 | puzzle | 11/11 of 11 | InputOwner, disable and unload |
| SmartOverloads | T | J 4, 5 | 47/145 | 0/4/0/0 | reload/rescue | 43/43 of 43 | Defers to puzzle, reset L |
| PenanceAdvisor | T | J 41, 5 | 42/129 | 7/45/0/6 | UI | 55/55 of 55 | N5 |
| prophet_safe_zone | T | J 6, 5 | 26/92 | 1/10/0/6 | HUD | 37/37 of 37 | Zone |
| SmartMortis | T | J 7, 5 | 30/35 | 4/5/0/2 | mission | 4/4 of 4 | Buff choice |
| SmartMatchmaking | T | J 3, 5 | 21/121 | 7/26/0/0 | matchmaking | 3/3 of 3 | Deferred class lookup, fixture mismatch |
| base | class | J 4, 5 | 4/27 | 0/0/0/0 | bootstrap | - | Mod manager class T |
| dmf | loader | J 59, 5 | 27/64 | 10/12/2/3 | framework | - | Loader callable T, API stubbed |
| AuspexHelper | no-op T | .mod only | - | 0/0/0/0 | - | - | Empty retirement entry |

## Checks run

Results apply to the snapshot in Summary. Commands use repository-relative paths. H denotes `validation/harness`, M denotes `install/mods`, N denotes the supplied native root, and T in command paths denotes a temporary directory outside Git. Temporary drivers are named to distinguish custom tests from retained tools. They were not added to the repository. Python bytecode writes were disabled. Repeats, auxiliary cases and source projections overlap and must not be added to direct coverage.

| command or operation | result | scope and reason |
|---|---|---|
| `git pull --no-rebase origin offline-142`, `git log -6`, `git diff --shortstat 3775ad98..HEAD -- install/mods` | PASS | Reviewed the six specified commits, 20 mod files, +506/-92. Read AGENTS, WORK_STATE, NEXT_ACTION, COMBAT142 index and R18-R21, and ACTIVE_REQUIREMENTS index. |
| `python3 T/graph.py` over tracked paths and literal imports | PASS | 1,237 mod files, 56 directories, 55 .mod entries, 53 unique active. All 902 literal mod and 758 game path occurrences resolved. DFS found no cycle among 822 mod graph nodes and 892 distinct edges. Concatenated paths and deferred callbacks remain partial. |
| `luajit T/load.lua` from M | PASS / NOT RUN | All 53 data and 53 localization resources returned tables. 52 scripts completed. SimpleAssets stopped at runtime/cdef.lua:3 with no DMF ffi binding. Windows DLL execution and full game initialization NOT RUN. |
| `python3 T/luachecks.py`, `python3 T/limits.py`, `luac5.1 -p FILE` | PASS / FAIL | Both compilers accepted all 55 descriptors. Raw stock Lua accepted 963/969 .lua files. Three BOM-stripped streams passed and three goto files still need LuaJIT extensions. No additional syntax exception surfaced. |
| `find . -name '*.lua'` piped to `luajit T/jits.lua` in M, `final_acceptance18.compile_luajit`, `python3 H/lua54.py compile install/mods` | PASS | 969/969. Recursive jit.util inspection covered 18,840 prototypes. Stock `luac5.1 -o -` lifetime analysis covered 18,590 prototypes in 963 raw-compatible files. |
| `luacheck --no-config --codes --no-color --no-cache --formatter plain --std lua51 --only 1 4 5 -- install/mods` and literal field census | FAIL | 19,906 diagnostics before game API filtering, including 685 W111 and 14,914 W113. Confirmed escapes N4-N5. Most warnings require environment resolution. |
| `python3 T/hooks.py` and targeted `rg --no-ignore -n` in N | PASS / NOT RUN | 466 of 566 distinct class-like pairs matched direct definitions. 100 unresolved by that matcher. See signature review. Actual dispatch and hot reload NOT RUN. |
| `luajit T/load.lua` widget traversal, default and reference scan | FAIL | N6-N7. 3,142 IDs across 44 mods, 3,123 EN and 2,846 PL. No within-mod duplicate or out-of-range numeric default detected in this sample. |
| `git ls-files -z` with byte, UTF-8 punctuation and privacy scans | FAIL | CR and dash targets missed, T2. Two documentation path matches need private review. No matched email or Lua path disclosure. No raw examples included. |
| `python3 T/limits.py` SHA-256 checks, `install_identity18.source_inventory`, `current_acceptance18.harness_identity` | PASS / FAIL | Native 11,268/11,268 PASS. Installation and archived candidate identity FAIL, N9. |
| `assemble_local18.dependency_fingerprint` and load list comparison | PASS | SimpleAssets #13 before InformationOverload #14, 40/40 matching files including 19 Lua and a 6,537,976-byte DLL. File identity alone does not authenticate origin. |
| `cc -O2 H/lua_runner.c -Wl,-l:liblua5.4.so.0 -o T/run` and `python3 T/directrun.py` calling `direct.run` on `direct.inventory()` | PASS build / FAIL cases | Supplied Lua 5.4 runner, two workers, all CURRENT_DIRECT_CASES. 47 PASS, 3,483 ERROR, 6 NOT_APPLICABLE. Errors include fixture initialization before assertions. |
| `python3 H/check142.py` | FAIL | combat142.lua reaches SmartAimingMeleeAssist.lua:196 without _safe_setting. The normal provider is SmartAimingConfigurationAndContext.lua:600. Ran remaining stages individually. |
| `T/run H/SUITE.lua install N` or fresh registry arguments as in check142.py | PASS / FAIL | shot143, recovery17 and crowbar143 PASS. dauntless143 banner and drone block passed, whip assertion failed at line 73. contact143 failed on BURSTERS at SmartDefenseCombatDecisions.lua:2545. |
| `python3 T/registry.py` using native_inventory.inventory, `python3 H/combat_catalog142.py` in a temporary mirror, comparison with docs | PASS | 218 templates including 77 player melee and 66 player ranged, one UI mark (laspistol_p1_m2) missing under that exact name. weapons142, specials142 and talents142 reproduced. Shipped registry header says 1.13.4. Used fresh 1.14.3 data for projections. |
| `T/run` on specials143, sweeps142, test_native_ranged143 and ability_catalog142, compare generated CSV content | PASS | special_routes143, sweeps142, ranged142 and abilities142 match. 670 exported paths, 68 PASS_SOURCE_PROJECTION, 148 modes and 70 ability rows. No runtime coverage inferred. |
| `python3 T/more.py` calling `ranged_scope18.run` and `current_acceptance18.supplemental_checkpointed` | FAIL | Of 155 ranged fields, 135 ERROR and 20 NOT RUN after dependency failures. Seven determinism variants failed on missing hit_zone. SmartMatchmaking had 1 PASS and 80 failures. |
| `current_acceptance18.benchmark` and `python3 H/run_hot_path_profile143.py --install-root install --native-root N --launcher T/run --out T/profile` | FAIL | Five rounds, direct measurements 5 PASS and 165 ERROR, equal-work 20 ERROR. All 12 profile scenarios lacked required successful observations. No comparative performance conclusion. |
| `python3 T/economy.py` via run_offline.invoke | FAIL | 15 economy suites plus manual_store115. Listing failed, so 266 statically identified names were invoked. All errored at startup on absent BetterInventory_cleanup_safety28.lua. No backend requests. |
| `git archive -0 --format=zip --prefix=SmartTide/ -o T/preflight-tree.zip ef06aaea` and `python3 validation/current_acceptance18.py --archive T/preflight-tree.zip --out T/snapshot --stage preflight --authorize-external-validation` | FAIL | Unmodified snapshot in temporary storage. Exit 2, PACKAGE_INCOMPLETE and HOLD_FOR_COMPLETE_PACKAGE. No required file missing, 116 manifest differences. The gated runner did not proceed. Suites above were invoked separately. |
| Assembly, package_current18 and regeneration modes | NOT RUN | No original pinned dependency ZIP or authorized release baseline for these write modes. Finalization would change existing metadata. Read-only checks used the installed files. |
| Client, server, input device, saves, purchases and native library effects | NOT RUN (GAME ONLY) | Offline validation only. These require the actual Windows game, DMF and appropriate test context. |

### Harness and manifest interpretation

Direct PASS/ERROR counts were 21/45 in test141, 25/1,557 in test143, 1/740 in test_production143, 0/1,022 plus six inapplicable in test_native_ranged143, 0/104 in its specialized variant, 0/9 in test_fg16, 0/4 in staff_override18 and 0/2 in camera_generation18. Two frequent missing imports were hit_zone (1,944 errors) and hit_mass (327). Other fixtures lacked _direct_local_context, _native_action_context_max39 or comp. The first two helpers have production providers in SmartAimingConfigurationAndContext.lua:422 and SmartCombatCore.lua:59. test_smm143.lua:6-9 models string targets without CLASS. SmartMatchmaking.lua:905-939,960,1063 resolves class tables and defers installation. These errors leave the underlying scenarios unverified.

Both installation manifests match 1,125 of 1,240 entries. The SMM source list matches 1,117/1,236 raw, 1,118/1,236 after the specified BetterInventory line-2 exclusion. SmartCombatHordeContext.lua is extra. The source, raw install tree, harness and native manifest fingerprints differ from candidate_identity.json. The actual native manifest is byte-identical to CURRENT_NATIVE_FILES_SHA256.txt. The stale candidate record cannot certify this checkout. Matching native hashes establish consistency with the supplied manifest only.

### Load, limits, globals and settings

- S/T. dmf_mod_manager.lua:67-92,122-132 orders localization, data, script. core/io.lua:77-85 normalizes the prefix and exposes one result. The driver followed the load list with a recursion guard, game require placeholders, class and manager stubs, recorded hooks and default settings. Across 790 distinct returned paths there were 1,663 successful executions, 134 functions, 1,382 tables and 147 nil results including side-effect scripts. Entry completion tests the contracts consumed at startup. Uncalled factories, pcall fallbacks and late binding remain open.
- S. SmartAbilitiesActionCoordinator.lua:4744 has 55 upvalues and 77 active locals. SmartGraphics_graphics.lua:13 reaches 54 upvalues, BetterInventory panel.lua reaches 53. mod_shrine.lua has 199 active local lifetimes, 204 stock registers and 205 JIT slots. The six stock exceptions use at most 85 JIT slots. No 55-policy, 60 compiler upvalue or 200 active-local excess found.
- S. Of 2,300 literal mod fields, 1,964 showed both reads and writes, 290 only writes and 46 only reads. Exports, callbacks, multiple assignment, shared environments and computed keys defeat a simple one-sided count. N3 merits follow-up. W431 in SmartAbilitiesActionCoordinator.lua:2366,4308,6088 shadows n or abilities. The call at 6087 still resolves the outer helper. No demonstrated use-before-declaration failure in the six reviewed changes.
- S/T. The widget walk used title or setting_id and nonempty string values. Other N6 sites include Alfs_DMF_Extensions_data.lua:31, Enhanced_descriptions_data.lua:50-52,265, true_level_data.lua:67, markers_aio_data.lua:344 and enemies_improved_data.lua:617,925. Three stub colors and an empty breed list limit generated coverage. Five dropdown mismatches involve placeholder lists, see native color.lua:144,1902,1920 and ui_fonts_definitions.lua:20. Literal fallback differences included numeric spelling and the behavior differences in N7.
- S. Of 751 unmatched ordinary setting names, 737 use generated SmartGore keys (SmartGore.lua:62-85), ten use BetterInventory curio profiles (BetterInventory_curio_profiles.lua:15), one relates to a disabled historical option (BetterInventory_localization.lua:155) and three Enhanced_descriptions suffixes remain unresolved. No blanket orphan-free verdict.
- S. Among 1,264 tracked non-native text candidates, 45,246 CR bytes occur in 188 files, including 44,898 in 175 Lua files. U+2010 through U+2015 and U+2212 occur 183 times across 16 files, including 24 across seven mod Lua files. All 306 Smart-prefixed mod Lua files passed both scans. Pattern checks cannot certify free text, binaries, names or history as private-data-free.

### Hooks and ownership

- S/T. DMF core/hooks.lua:154-158,426-430 separates wrappers with an original function from safe callbacks and origin replacement. The simulated startup recorded 256 wrapper, 334 safe, one origin and 67 require requests. It did not invoke native originals. Indirect sites include SmartGraphics.lua:242-244,317, SmartCombatHordeContext.lua:96,99 and SmartMeleeSwingTelemetry.lua:399,469,633. The static scan counted 774 non-require candidates and 651 class-like sites. Unresolved pairs include aliases, inherited methods, variables and helper definitions.
- S/T. InformationOverload's repeated View names refer to different screens (screen_board.lua:89, screen_social.lua:177, screen_havoc.lua:789). SmartPetCommander.lua:15-35 has fallback registrations for StatsManager.record_private (stats_manager.lua:1033), one reached in the stub. Installing the horde hooks twice produced two callbacks total. No proven double installation in these paths. CleanModMenu.lua:280-299 directly replaces options methods. Reuse of the same DMF object needs a reload trace.
- S. Three literal callbacks declare additional positional arguments beyond native self. These are BetterInventory_runtime.lua:831 for InventoryBackgroundView.event_player_profile_updated (inventory_background_view.lua:819), REALPRICES.lua:164 for PremiumCurrencyPurchaseView.setup_aquila_store and crosshairs_fix.lua:163 for HudElementCrosshair._spread_yaw_pitch. Lua supplies nil for absent arguments. EquipmentPersistence handling has nil guards from line 507. No definite signature crash established. Other reviewed prefixes include ActionSweep._do_damage_to_unit (action_sweep.lua:1485), DefaultPlayerOrientation.pre_update (default_player_orientation.lua:34), and the frozen SmartRecoil wrappers against recoil.lua:14,28 and player_unit_first_person_extension.lua:386.
- S. Native HumanInputHandler._parse_input takes self, input_cache, input_service, index (human_input_handler.lua:232). Five safe callbacks share that mutable cache. Core (SmartCombatManualOverrides.lua:2274) captures physical intent and coordinates defense, melee, support and F/G. SmartCombatInputRequests.lua:230,337-352 checks request lifetime. SmartAimingRuntimeAndLifecycle.lua:1219, SmartPetPhysicalInput.lua:514, AutoLoot.lua:701 and SmartOverloads.lua:1830 have separate writers. A safe hook does not serialize ownership across mods. ActionInputParser's self, unit, dt, t, fixed_frame signature at action_input_parser.lua:621 is relevant to SmartOverloads.lua:2054.
- S/T. SmartAbilitiesInputCommit refused missing or aliased slots, rolled back both touched cells on a failed second write and passed paired press/release. SmartSupportConsumableTransactions.lua:25,74 follows the start_action prefix at action_handler.lua:266. SmartPuzzleSolver/InputOwner.lua:66,152,172 and SmartPuzzleSolver.lua:538-539 end puzzle ownership. SmartOverloads checks that owner at 1831, resets state at 932-973 and writes at 1978,2028,2040. No independent unload callback was seen there. AutoLoot.lua:939-940, SmartAimingRuntimeAndLifecycle.lua:1988-2001 and SmartRecoil.lua:45 have retirement paths. SmartGraphics_graphics.lua:1413 filters training calibration input. AutoTag_Survey.lua:338 handles tagging separately.
- T/L. 26 disable calls and 18 unload callbacks called twice returned without uncaught errors. An expired ticket, cleared table or successful callback cannot prove a native release. Cross-writer ordering, manual priority for simultaneous buttons and exactly one terminal edge for every accepted hold require cache and native action traces. In particular test an unload between hold and release, manual vent during companion input, and puzzle exit during rescue.
