# SMART FAMILY 1.4.3 B18 - OFFLINE-79

**2026-12-11 | PARTIAL_SOURCE | Static archive/identity verification PASS**

Development snapshot only. This candidate implements changes in the existing inventory and talent owners. It is not a full closure of generic replacement, public storefront, the original 63-unit queue, or native executable compatibility. The intended priority was to close concrete downstream and legacy paths rather than introduce more missing-Mk admission heuristics.

## 1. Exact identity and inputs

| Identity | Exact OFFLINE-78 predecessor | OFFLINE-79 |
|---|---|---|
| Archive size (bytes) | 68587799 | 68595508 |
| Archive SHA-256 | `f75aba2855cfcb153da54754fa9e647fc56e291284909d8233bcf0f09ee26b48` | `c58f633d6fa11d6fad9eda6d5f93bf21cd5f18f781f7a7bc7580f6f42b315adf` |
| Canonical source | `ffd15cb7885909b5f26dbb4ee62192fcf0b001fb17854f989760c690c9369de1` | `fbd85baed734dee5d759a79ba1b5a26f7ba75e7cc4111bd6dc77d8eaa78dbdd5` |
| Installation manifest | `2f1f1d4cbc270c6b24ccecd276770d529e574cb2bf466eb8439d01e4effd4bd6` | `fbb433ca0b2e78bef984c9b84dae3cd316f5d72a1569b78da9608febcef45a39` |
| Native reference manifest | `35193f69fe4a8f4b578e8999fae3a3e3ff35c6995f9cdabb66890ecbc5575744` | `35193f69fe4a8f4b578e8999fae3a3e3ff35c6995f9cdabb66890ecbc5575744` |
| Harness identity | `6ffdb3ab799293b18b5fa34ac3d44364a38c78d197e40254fffb5b457b4cd39e` | `c0485e349157f44fd9b0ed6264b9c07944fdf8dc07a11caeda9dadbf434f98e6` |
| Actual BetterInventory file | `438f78e46142176228d38ce4464360d2c122d1008ba2efbb2c11b93ddcd2a5bd` | `ba75d1bad3fa0b62f1b386e3339a1d577ef8771e0cdd5558ce41efe0250f3158` |
| Generated marker line incl. terminator | `fcb93b0a7d1a568587260cba060dbacfbffb5d7ef4bfaab7d41c7f404c6a9160` | `6ed94dad617774497804d0d88d5b36134151a47b62977c5fb038997a7cf59630` |

The predecessor archive was checked before editing; the isolated worktree matched every predecessor file. It was reused without reconstruction. Its exact bytes were retained. Active reference remains `native_source/Darktide-Source-Code-1.14.2/`; 11,268 native files have identical bytes. The earlier 17-file delta reconciliation is preserved, not repeated. The native source archive was not fetched or replaced. Build `R9_SMM_143_FIX_B18` and the existing packager are unchanged.

## 2. Bounded assignment continuation (P1-A)

**PARTIAL_SOURCE — finite admitted-queue truncation corrected, persistent cross-job frontier not completed.**

Production owner: `BetterInventory_godroll_lifecycle.lua`, `Lifecycle.linked_options72`, `progression_options62`, `progression_candidate61`, `qualify_purchase61`. Previous code admitted up to 24 frontier nodes but processed at most 16 per invocation. It could abandon queued nodes 17–24 and repeat the deterministic initial prefix. The new loop drains every admitted node in the existing optional response coroutine; the cursor and seen/exclusion evidence survive its cooperative yields. Processed queue entries release their node records while preserving the bounded queue indexing. Ordering and actual `plan_owned_family52` / `assign46` edges remain in the existing owner. The selected purchase proof is also evaluated under the existing `background_process75('owned', ...)` continuation rather than adding an independent scheduler. The qualification predicate checks the current account/owner/backend/token and gear mutation generation; invalidated work is rejected, and an unqualified selected route does not gain progression scope.

A frontier bound or an exclusion-depth bound now has a distinct explicit hold (`LINKED_ALTERNATE_FRONTIER_BOUND79`, `LINKED_ALTERNATE_EXCLUSION_BOUND79`). No mathematical proof of no route is inferred from exhausting those limits. Limits remain 24 owned entries, four remaining targets, 24 admitted frontier nodes and four cumulative exclusions. The existing per-slice cooperative timing and operation limit are preserved, not a hard bound on an indivisible assignment evaluation. A cancelled or replaced processing job still discards its local frontier: equivalent refresh across separate jobs can reconstruct evidence. Durable or semantic-keyed cross-job continuation and exhaustive enumeration beyond the stated supported bounds remain open. No retained unbounded native response graphs or new strong cross-job cache were introduced.

## 3. Replacement reference migration and terminal settlement (P1-B)

**PARTIAL_SOURCE for generic A and A360/B60/B200; concrete shared terminal owner and deep durable extraction proof implemented.**

Actual caller chain remains purchase receipt -> `MK36` / `reconcile_linked72` -> `migrate_ordinary32` -> existing `Safety.extract_verified` -> native claim/readback -> `CurioLedger.settle_progression61`. No second retirement, extraction, purchase or migration writer. OFFLINE-78's admission, exact physical participants, `missing78`, `source_non_strict78`, H40 rebind and ordered prefix are retained.

Two concrete defects addressed:

- The existing nested setting comparator had a four-level bound. The extraction migration proof can include the deeper linked route. `BetterInventory_cleanup_safety28.lua` now uses a deeper bounded comparison for that proof and verifies actual durable saved setting through the existing `Safety.flush_setting72`. Positive native single-item ACK, exact donor, owner and shared pattern, before/after XP, claimed level, native cap and gear absence must be observed. Extraction intent/ACK/readback and exact migration proof are flushed before releasing the corresponding extraction fence. A failed verification retains the previous intent; absence without proof is not completion. An uncertain native POST is not replayed.
- `migrate_ordinary32` previously had a weaker terminal recovery branch than the live extraction branch. The new `reference_readback79` and `terminal_progression79` share final checks for both. They verify exact current owner/account/save/intent/wave/transaction, physical keeper/donor, strict keeper, raw gear absence, exact linked receipt and confirmed prefix, active local/native loadout, applicable saved ordinary/managed preset and Vault references, favorites through the existing migration/receipt protection owner, supported customization and reservation readback, and absence of old references. Current shared native Mastery is read through the existing strict native interface and its expertise cap through `Mastery.get_current_expertise_cap`. XP must cover the recorded extraction and claimed level and cap must meet the proven values. Before final release, the persisted reference data and current mutation generation are checked again. `CurioLedger.settle_progression61` requires the exact durable migration/receipt tuple and physically flushes the settled flag. The migration intent is cleared only after that succeeds; a failure preserves recovery ownership. The terminal owner accepts the exact already-settled receipt for the specific recovery after migration-journal-clear failure, rather than freeing unrelated reservations. The normal replan callback follows successful terminal settlement.

The native extraction and claimed-reward interfaces are unchanged. No synthetic XP, rewards, caps or receipt. The source path now applies the stronger terminal checks to the already qualified finite direct/linked subset, including recovery after acknowledged extraction, delayed readback and failed final persistence. Purchase-phase completion is not treated as full route completion. Existing migration branches still have to establish legal reference updates, and unsupported native ownership/customization, an incomplete prefix or missing evidence holds. This checkpoint does not implement all missing-Mk and alternate topologies, does not prove that every A360/B60/B200 variant is admitted, and does not demonstrate a live B60 extraction or actual account settlement. Complete generic A and full A360/B60/B200 remain partial. External qualification must cover every required owner, exact B200 improvement, A360 preservation, all B60 references, H40 native rebind, real XP, rewards, cap and re-evaluated global wave, including interruption and restart.

## 4. Legacy standard keeper power/rarity lane (P1-C)

**Concrete production integration implemented, broader legacy economy PARTIAL_SOURCE.**

Entry: `Lifecycle.auto_empower_weapons107` -> existing `Weapon107.run` / `run_batch` -> `step_on_item`, `native_snapshot79`, `settle_keeper79`. Native methods remain `CraftingService.add_weapon_expertise` and `CraftingService.upgrade_weapon_rarity`, existing native recipe-cost/track methods and `GearService.invalidate_gear_cache` / fresh gear and profile reads. No new raw HTTP or account writer. The existing global `plan.power`/wave and existing operation arbiter admit a strict, qualified keeper with current exact references. The prior use of the current character's combined wallet for operations on other characters was replaced in this lane with the existing owner wallet provider `Lifecycle.owner_wallet61`. The fresh native recipe is re-quoted after checking the exact gear, owner, Mk/master, lock/preset/replacement protection and current qualified cap. Current owner wallet is checked last, using dense finite cost lines and exact currency scope. A charged nonlocal character-scoped currency is conservatively held because the native store debit path uses the active character wallet cache. Account-scoped costs and genuine zero-cost work are not conflated with that restriction. Unknown cost, unknown scope or changed cap/recipe/context remains a hold. Native report priority and mutation/economic revision checks gate new dispatch.

`Safety.weapon107_pending79`, `weapon107_transition79`, `weapon107_hold79` reuse the existing cleanup receipt setting with a single account-scoped `WEAPON107` intent. Exact cost/scope, owner/account/save, gear/Mk/master, initial and intended power/rarity, wave and method are persisted before dispatch. Proven pre-dispatch cancellation may remove only the exact undispatched intent. Exact positive native ACK must be durably recorded; missing/mismatched ACK stays fenced, no retry. Read-only recovery after a durable ACK verifies current exact native target and owner-wallet scope before clearing it. `BetterInventory_h40_crafting117.lua` and `auto_crafter/darktide/backend.lua` preserve the same-item fence for other automatic owners, including mark/extraction actions; essential native reward settlement is not made dependent on this optional journal. Pending evidence is not reported as absence of work and prevents the affected subsequent H40 pass. This does not qualify every legacy paid owner; the other H40, extraction-preparation, economic-combination and legacy routes still require complete priority/quote/settlement reconciliation. The exact native response field availability and wallet/gear readbacks must be exercised externally; no actual native craft was performed. Unavailable native response fields deliberately leave an unresolved receipt, not a fabricated ACK.

Authoritative reserve policy unchanged:

| Operation | Credits | Plasteel | Diamantine |
|---|---:|---:|---:|
| Approved GodRoll acquisition | 0 | 0 | 0 |
| Standard weapon crafting / Curio rarity | 50000 | 2500 | 2500 |
| Applicable Mastery / Power-cap progression | 50000 | 5000 | 5000 |

Power100 -> Power200 -> Power300 -> Power400 -> Power500 -> Mastery20. Existing within-wave order: owned surplus, free legal Mk reassignment, beneficial replacement, dedicated ordinary fodder. Existing full coverage and unknown higher-priority holds are not bypassed. No assumed sale proceeds, speculative fodder, automatic upgrades of obsolete fodder, reserve changes, duplicate POST retry, or positive use of a cached insufficient-wallet result. Curio remains rarity-only through supported maximum 5.

## 5. Missing-Mk topology and public storefront (P1-D/E)

**Broader missing-Mk topology: NOT_ATTEMPTED in this checkpoint.** Existing single non-strict fallback bridge and its conflict identities are preserved; the admitted queue correction and terminal proof apply to existing qualified variants. No new no-fallback or multiple-fallback topology is claimed. Multiple distinct fallback identity, exact native projected stats, preservation of coverage/free assignment precedence, and complete linked receipts require additional implementation. An unsupported graph bound is not authorization for a lower-priority paid route.

**Public Brunt deterministic acquisition: BLOCKED_NATIVE_EVIDENCE / NOT_INTEGRATED.** Retain `BRUNT_DISCLOSED_PUBLIC_PRICE_ID_ROUTE_NOT_INTEGRATED77`. Native `scripts/backend/utilities/offer.lua:Offer.make_purchase` distinguishes public priceId from personal offerId; existing `CreditsGoodsVendorView` lootChoices preview does not qualify deterministic five-stat disclosed gear. Native StoreService decoration resolves actual returned UUID after purchase, not a proof before purchase of the exact item. Missing qualification: deterministic full disclosed gear identity (including five stats and exact Mk), exact current public price/currency/rotation/owner and its corresponding durable public receipt and native acquired-item proof. No public deterministic purchase dispatch/receipt owner was added. Existing Armoury, Brunt observation, applicable Melk and complete per-owner/per-catalogue coverage retained. No raw HTTP writer, namespace substitution, or removal of higher-priority unknown hold.

## 6. Native talent restoration (P1-F)

**Finite qualified specialization compensation source implemented; M114-01C-TALENT remains PARTIAL_SOURCE.**

`TalentRefundBelow.lua:restore_refunds78` / `apply_plan` / `specialization_click76` now include the separate Broker Stimm specialization domain for the finite pre-root compensation case. Exact native owner, widget, active profile/preset/layout, selection, original choice, current expertise budget and known cost are mandatory. Supported `broker_stimm` nodes have positive integer native cost with matching native node point representation and no slot/choice dependency. The confirmed removed prefix is reversed (parent before descendant for restoration) via `CLASS.NodeBuilderViewBase._on_node_widget_left_pressed` and the derived `BrokerStimmBuilderView` native add/event path (`event_player_specialization_talent_node_updated`). Every step requires native availability, correct budget and exact selection readback. The existing 64-step bound and native reachability/spending gates remain. Failed admission or changed evidence stops at genuine observed partial state. Compensation is restricted to before native root dispatch; no synthetic rollback after an ambiguous native root, no retry, no raw selection-table write. Main-tree stat/iconic pre-root compensation and deferred native choice behavior remain. Separate main talent and Broker expertise budgets remain. Occupied/native-disabled choices, ability/slot descendants, unsupported specialization forms, uncertain root outcome and saved backend restoration remain partial or unsupported, with no claimed restored backend save.

## 7. Original development accounting (P1-G)

| Counter | Before | After |
|---|---:|---:|
| Production batches | 28/45 | 28/45 |
| All batches | 28/60 | 28/60 |
| Original implemented units | 30/63 | 30/63 |
| DEV27 | 5/29 | 5/29 |
| Novitiate | 0/6 | 0/6 |
| Inventory/runtime/penance acceptance definitions | 254 | 262 |

Actual 63 original unit and 60 batch records are unchanged. No new full original parent or batch closure. DEV27 and HOTFIX14/Novitiate production source not changed; independent original native lifecycle units NOT_ATTEMPTED in this checkpoint. This is a scope and allocation shortfall relative to the requested independent-unit advancement, not a claim that all independent candidates were impossible. Full offensive decision/targeting/firing/camera extensions are outside current authorized scope. DEV31/DEV43 dependency gates preserved; DEV45/S04-PROD remains source-complete awaiting external validation, and S01-COMPILER remains EXTERNAL_EVIDENCE_PENDING. No fabricated compiler evidence. The finite admitted-queue correction, unified terminal proof, scoped standard keeper lane and native specialization pre-root compensation are separate source subcontracts, not added to original-unit counters. Further cross-job search, broader missing-Mk topologies, complete A360/B60/B200, public receipt lane, legacy owner completion and independent nonoffensive native lifecycle work remain outstanding.

## 8. Preserved runtime and ownership architecture

No changes to native report settlement owners, PERF76, MASTERY77, scheduler, PenanceAdvisor, camera or battle automation source. Existing native report priority, bounded native waiters, exact uncertain-dispatch fences, consumer Promise separation and 120-second caller deadline retained. New keeper lane checks existing report priority before dispatch. No forced native success, hidden overlay, synthesized input, voting change, global GC setting, heap limit, graphics change or disabled automation. No InformationOverload or SimpleAssets change. Existing semantic weak-value item cache, seven-category scheduler, QPC measurement, bounded response jobs, 16-probe/3ms cooperative target and essential settlement independent of optional grants retained. Native manual RMB priority, normal yaw, ADS/block and release remain unchanged. AUTO_MAINTAIN, MANUAL, genuine pins and ordinary preset protection remain; existing reference migration and gear-generation mechanisms are reused. Native saved/active managed application remains externally unverified.

No new runtime evidence accompanies this candidate. Historical measurements belong exclusively to OFFLINE75 log SHA-256 `e851db577ad1f919805a576c674eaae8ce35e531ea2449ad3236c17e14f4cc9d`, source marker `1dc3c8b03f2a9a6711ec0eadfc2121caab7d0d772332290f83a7b1200f367927`, runtime `1.14.0-b840071`. Historical hub 41.864s / 16 full GC stalls, mission 1172.602s / 4 main-thread stalls / 0 full GC, end screen 66.627s, transition 15.788s; native report arrived but terminal completion not observed. These observations are not OFFLINE79 measurements and do not establish executable native1.14.2 compatibility. No claim of current GC, report settlement, build completion or input acceptance.

## 9. Exact functional installed-source diff and verification

| Production path relative to mod script directory | Hunks | Added | Removed |
|---|---:|---:|---:|
| `BetterInventory/BetterInventory_cleanup_safety28.lua` | 14 | 100 | 19 |
| `BetterInventory/BetterInventory_curio_ledger.lua` | 2 | 20 | 1 |
| `BetterInventory/BetterInventory_godroll_lifecycle.lua` | 15 | 132 | 30 |
| `BetterInventory/BetterInventory_h40_crafting117.lua` | 4 | 5 | 2 |
| `BetterInventory/BetterInventory_weapon_empower107.lua` | 10 | 168 | 104 |
| `BetterInventory/auto_crafter/darktide/backend.lua` | 1 | 11 | 0 |
| `TalentRefundBelow/TalentRefundBelow.lua` | 5 | 12 | 7 |
| **7 functional Lua files** | **51** | **448** | **163** |

Only two other installed files change: generated BetterInventory line-2 marker and `MODPACK_VERSION.json`. No installed path added/removed. No native file changed. Packager invoked exactly with the requested baseline SHA and current checkpoint, without migration flags:

```text
python validation/package_current18.py --baseline /mnt/data/SmartTide-smartfamily-143-b18-OFFLINE-78.zip --baseline-sha256 f75aba2855cfcb153da54754fa9e647fc56e291284909d8233bcf0f09ee26b48 --checkpoint OFFLINE-79 --checkpoint-date 2026-12-11 --out /mnt/data/SmartTide-smartfamily-143-b18-OFFLINE-79.zip
```

Independent static archive verification: both archives CRC PASS; 14,683 unique members, 12,658 actual files, safe paths and no case-insensitive collisions. Exact final worktree byte equality. Independently recomputed all 1,247 install hashes, 1,243 canonical hashes with exact marker exclusion, 11,268 native hashes, harness identity from 35 inputs, actual marker file and line hash, external/embedded installation manifest equality, frozen InformationOverload and all 40 pinned SimpleAssets files, 53 active mods with unchanged order (SimpleAssets immediately precedes InformationOverload). Exact installed diff and forward/reverse line comparison. All 254 previous acceptance definitions byte-equivalent at parsed-record level, 8 added unique definitions, all externally NOT_ATTEMPTED. Original unit/batch counts and records unchanged. Native bytes independently identical to OFFLINE78. No new archive, patch history, raw log or duplicated native tree inside the snapshot.

Static source reading and byte/structure checks only. No standalone Lua parser was available in the environment; no installation attempted. No Lua execution, game, compiler, harness, benchmark, profiler, backend/account operation, live purchase, retirement or reward claim. Archive/identity PASS is not a Lua syntax, semantic/runtime, local-limit compilation or executable acceptance certificate.

## 10. External acceptance and remaining blockers

New cases: `B18-OFF79-ALTERNATE-DRAIN`, `ALTERNATE-BOUND-HOLDS`, `TERMINAL-EXTRACTION-DURABILITY`, `TERMINAL-REFERENCE-RECOVERY`, `KEEPER-OWNER-QUOTE`, `KEEPER-INTENT-RECOVERY`, `BROKER-RESTORE`, `BROKER-RESTORE-HOLDS` (all prefixed B18-OFF79). The previously preserved OFF78 passive-restore hold case concerns that earlier main-tree-only adapter; the new specialization-specific case qualifies only the explicitly supported pre-root domain. No previously unsupported native choice, slot or uncertain root is declared restorable.

Required external checks remain: at least five minutes of steady-state Mourningstar movement excluding startup; matched ordinary mission performance; repeated end-screen/report/transition and actual native Mastery owner release; actual managed proposal/application/saved readback; native RMB/ADS/block/release; native1.14.2 affected contracts; direct and missing-Mk replacement; all admitted alternatives and context invalidation; exact A360/B60/B200 native migration/extraction/rewards/cap; supported public priceId acquisition where eventually established; actual economic priority and post-cost reserves; main-tree and specialization legality, interrupted mutation/restore and recovery. The existing unmeasured scheduling targets remain: seven continuously eligible categories served within seven subsequent eligible frames plus one transition frame; at >=30 updates/s eligible denial <=1 s; first eligible planner slice <=2 s after native qualification and configured debounce. None measured here.

Concrete next work: persistent compact semantic-equivalent cross-job frontier and exact exhaustion or unsupported-bound classification; additional independently qualified missing-Mk variants; all remaining reference/retirement/XP/cap scenarios (including verified actual native ACK fields); remaining legacy paid owners and complete priority integration; deterministic public disclosed-offer evidence and durable public route; unsupported native choice/slot/saved restore; independent permitted original lifecycle/UI/resource work. No full original parent closure claimed. Runtime validation requires separate authorization.

```text
BUILD=R9_SMM_143_FIX_B18
CHECKPOINT=OFFLINE-79
NATIVE_VERSION=1.14.2
NATIVE_DELTA_RECONCILIATION=PRESERVED
WHOLE_PROJECT_NATIVE_COMPATIBILITY=INCOMPLETE
IMPLEMENTATION=PARTIAL_SOURCE
STATIC_PACKAGE_VERIFICATION=PASS
EXECUTABLE_ACCEPTANCE=NOT_ATTEMPTED
SYNC_STATUS=OFFLINE_SNAPSHOT
RELEASE_APPROVED=NO
```
