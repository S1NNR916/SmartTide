# B18 merged static source audit

## Provenance and completeness

Consolidated the original FINAL investigation and all 11 completed focused batch deliverables (MELEE_01-04, RANGED_01-04, FG_01-02, PENANCES_01), plus this independent static acceptance audit. Recovered two missing exact batch documents from earlier user files: BATCH_MELEE_01_IMPLEMENTATION_UNITS.json, BATCH_RANGED_01_INVENTORY_DELTA.json. The original candidate ZIP was not inside audyt.zip; recovered the correct earlier uploaded 0412-02 archive, verified SHA-256 `22a8dfc0f35ae99295d2bf9e3ca8f6f84207a9c8f2153ba16aeb09725739934e` and canonical production fingerprint `ef2ae1a193d43c48b8bbca940a179e027a05eb92ba25c9ccc00487b783785356`. All 362 distinct recorded source/hash checks and 96 input artifact hash checks match. Embedded native tree and user original native archive: 10556/10556 matching bytes. Native manifest sorting conventions separately documented; no native runtime claim. SimpleAssets original 40/40 bytes match. IO 331 exact file pins retained. No actual current GitHub access. No executable validation.

## Consolidated inventory

| Disposition at audited checkpoint | Count |
|---|---:|
| CONFIRMED_PRODUCTION_CHANGE_REQUIRED | 162 |
| IMPLEMENTED_AWAITING_VALIDATION | 15 |
| EXTERNALLY_BLOCKED | 1 |
| ACCEPTANCE_INFRASTRUCTURE_CHANGE_REQUIRED | 20 |
| REVIEWED_NO_CHANGE | 1 |

All 199 original inventory rows preserved (71 melee, 65 ranged, 56 historical F/G, six active delegated, one inactive). The 152 focused original gaps/scope positions are adjudicated including the actual Needle Pistol M3 external identity blocker; remaining original specialist records retained. This is source disposition, not implemented fixes. `WEAPON_ABILITY_INVENTORY.csv` contains the exact original order and merge provenance.

## Confirmed work and deliberate limits

- 63 canonical units, including 47 production, 14 acceptance infrastructure, one packaging and one external evidence-only unit. All previous parents and additive extensions preserved in `units/`; exact duplicates deduplicated in the checklist, full provenance retained.
- 60 acyclic development batches after coupling two mutually dependent pairs. No functional edge removed; original dependencies remain in unit contracts. `IMPLEMENTATION_BATCHES.json` is the authoritative order. No execution prerequisite on unavailable LuaJIT or live witnesses.
- PENANCES_01 closed Servo Skull named remaining lifecycle branch. 43/160 indexed objectives had adjudicated dispositions; 117 remain explicitly deferred by user. All four original requirements 28-31 stay partial; known changes included, no further broad audit. Additional generated/general families and exhaustive selected mode eligibility remain explicitly unresolved. No speculative active automation or unsupported-mode enablement.
- Preserve correct base/dome-only shield penance eligibility; narrowly supersede the contradictory earlier improved-wall suggestion. Keep all other improved-wall activation fixes.
- Own acceptance infrastructure audit: see `acceptance/ACCEPTANCE_AUDIT.md`, five new infrastructure units and six additive extensions. All original 3406 fields, 2286 historical observations, 56+6+1+4 F/G obligations and other original domains explicitly accounted. The coverage ledger is obligation mapping, not individual proof of every pre-existing assertion. Current direct registry 3536 is checkpoint registration count, not executed results. Historical 3532 results remain separately attributed.
- Do not claim every earlier production conclusion independently re-audited, or every existing fixture assertion certified. This handoff uses prior exact source reports and verified byte provenance, our static infrastructure findings and exact field-level requirements. Source-resolvable acceptance implementation work is explicit; genuine unresolved source penances are deferred rather than hidden.

## Exact work index

| Batch | Phase | Units | Earlier batch dependencies |
|---|---|---|---|
| DEV_01 | PRODUCTION | C02-CONTEXT | - |
| DEV_02 | PRODUCTION | C01-HOLD | DEV_01 |
| DEV_03 | PRODUCTION | F04-DISCHARGE | DEV_01, DEV_02 |
| DEV_04 | PRODUCTION | F04-DOCTRINE | DEV_01, DEV_02 |
| DEV_05 | PRODUCTION | MELEE01-STICKY-ADMISSION | DEV_01, DEV_02 |
| DEV_06 | PRODUCTION | MELEE02-PARRY-PERIL | DEV_01, DEV_02 |
| DEV_07 | PRODUCTION | M01-POWER | DEV_01, DEV_02 |
| DEV_08 | PRODUCTION | M01-SHIELD | DEV_01, DEV_02, DEV_07 |
| DEV_09 | PRODUCTION | M01-HEAT | DEV_01, DEV_02, DEV_07 |
| DEV_10 | PRODUCTION | M01-COOLDOWN | DEV_01, DEV_02, DEV_07 |
| DEV_11 | PRODUCTION | M01-WAVE | DEV_01, DEV_02, DEV_07 |
| DEV_12 | PRODUCTION | M01-HAMMER | DEV_01, DEV_02, DEV_07 |
| DEV_13 | PRODUCTION | M02-SHIVS | DEV_07 |
| DEV_14 | PRODUCTION | F04-WHISTLE | DEV_01, DEV_02 |
| DEV_15 | PRODUCTION | F04-BASE-SKULL, FG01-SKULL-ORDER | DEV_01, DEV_02, DEV_03, DEV_04 |
| DEV_16 | PRODUCTION | S02-CATALOG-IMPORT | DEV_01 |
| DEV_17 | PRODUCTION | R01-NATIVE-RECEIPT | DEV_01, DEV_02 |
| DEV_18 | PRODUCTION | F02-ASSAIL | DEV_01 |
| DEV_19 | PRODUCTION | F03-SETTLE, N01-PENANCE | DEV_01, DEV_02, DEV_03, DEV_04, DEV_14, DEV_15, DEV_17, DEV_18 |
| DEV_20 | PRODUCTION | S02-MATERIAL-CACHE | DEV_16 |
| DEV_21 | PRODUCTION | S03-BUDGET | DEV_01, DEV_07, DEV_18 |
| DEV_22 | PRODUCTION | MELEE01-CONTACT-FORECAST | DEV_05, DEV_07, DEV_21 |
| DEV_23 | PRODUCTION | MELEE01-SNAPSHOT | DEV_07, DEV_22 |
| DEV_24 | PRODUCTION | MELEE01-ORDERED-BRANCH | DEV_21, DEV_22, DEV_23 |
| DEV_25 | PRODUCTION | R01-HITSCAN-GEOMETRY | DEV_01, DEV_17, DEV_21 |
| DEV_26 | PRODUCTION | R01-CHEM | DEV_01, DEV_02, DEV_17, DEV_21, DEV_25 |
| DEV_27 | PRODUCTION | R01-CONTACT | DEV_01, DEV_02, DEV_17, DEV_21, DEV_25, DEV_26 |
| DEV_28 | PRODUCTION | R02-STAFF | DEV_01, DEV_02, DEV_17, DEV_21 |
| DEV_29 | PRODUCTION | MELEE02-DIRECT-COMPARISON | DEV_01, DEV_02, DEV_21, DEV_22, DEV_24 |
| DEV_30 | PRODUCTION | MELEE02-CROWBAR-MODE | DEV_05, DEV_21, DEV_22, DEV_23, DEV_24 |
| DEV_31 | PRODUCTION | MELEE02-HIT-MASS | DEV_21, DEV_29, DEV_30 |
| DEV_32 | PRODUCTION | MELEE03-FORCE-PUSH | DEV_01, DEV_02, DEV_06, DEV_24 |
| DEV_33 | PRODUCTION | MELEE03-IMPACT-EFFECT | DEV_01, DEV_07, DEV_10, DEV_21, DEV_23, DEV_24 |
| DEV_34 | PRODUCTION | MELEE03-UNMETERED-LANE | DEV_02, DEV_07, DEV_10, DEV_21, DEV_24 |
| DEV_35 | PRODUCTION | MELEE04-SHOUT-PROJECTION | DEV_01, DEV_21, DEV_23, DEV_24 |
| DEV_36 | PRODUCTION | R02-FLAME-VALUE | DEV_01, DEV_17, DEV_21 |
| DEV_37 | PRODUCTION | R03-PHOSPHOR-VALUE | DEV_01, DEV_17, DEV_21, DEV_25 |
| DEV_38 | PRODUCTION | R03-PLASMA-PLAN | DEV_01, DEV_02, DEV_17, DEV_21, DEV_25 |
| DEV_39 | PRODUCTION | R04-SHELL-STATE | DEV_01, DEV_02, DEV_17, DEV_21 |
| DEV_40 | PRODUCTION | F01-ECONOMY | DEV_18, DEV_19 |
| DEV_41 | PRODUCTION | R01-ARC-VALUE | DEV_17, DEV_21, DEV_25 |
| DEV_42 | PRODUCTION | R01-BOLT-VALUE | DEV_17, DEV_21, DEV_25 |
| DEV_43 | PRODUCTION | N02-ACCURACY | DEV_01, DEV_02, DEV_17, DEV_19, DEV_26, DEV_39, DEV_42 |
| DEV_44 | PRODUCTION | R04-THUMPER-VALUE | DEV_01, DEV_17, DEV_21 |
| DEV_45 | PRODUCTION | S04-PROD | DEV_19 |
| DEV_46 | ACCEPTANCE_INFRASTRUCTURE | A06-RECEIPTS | DEV_01, DEV_02, DEV_03, DEV_04, DEV_05, DEV_06, DEV_07, DEV_08, DEV_09, DEV_10, DEV_11, DEV_12, DEV_13, DEV_14, DEV_15, DEV_16, DEV_17, DEV_18, DEV_19, DEV_20, DEV_21, DEV_22, DEV_23, DEV_24, DEV_25, DEV_26, DEV_27, DEV_28, DEV_29, DEV_30, DEV_31, DEV_32, DEV_33, DEV_34, DEV_35, DEV_36, DEV_37, DEV_38, DEV_39, DEV_40, DEV_41, DEV_42, DEV_43, DEV_44, DEV_45 |
| DEV_47 | ACCEPTANCE_INFRASTRUCTURE | A04-JIT | DEV_01, DEV_02, DEV_03, DEV_04, DEV_05, DEV_06, DEV_07, DEV_08, DEV_09, DEV_10, DEV_11, DEV_12, DEV_13, DEV_14, DEV_15, DEV_16, DEV_17, DEV_18, DEV_19, DEV_20, DEV_21, DEV_22, DEV_23, DEV_24, DEV_25, DEV_26, DEV_27, DEV_28, DEV_29, DEV_30, DEV_31, DEV_32, DEV_33, DEV_34, DEV_35, DEV_36, DEV_37, DEV_38, DEV_39, DEV_40, DEV_41, DEV_42, DEV_43, DEV_44, DEV_45, DEV_46 |
| DEV_48 | ACCEPTANCE_INFRASTRUCTURE | A02-FIRE | DEV_01, DEV_02, DEV_03, DEV_04, DEV_05, DEV_06, DEV_07, DEV_08, DEV_09, DEV_10, DEV_11, DEV_12, DEV_13, DEV_14, DEV_15, DEV_16, DEV_17, DEV_18, DEV_19, DEV_20, DEV_21, DEV_22, DEV_23, DEV_24, DEV_25, DEV_26, DEV_27, DEV_28, DEV_29, DEV_30, DEV_31, DEV_32, DEV_33, DEV_34, DEV_35, DEV_36, DEV_37, DEV_38, DEV_39, DEV_40, DEV_41, DEV_42, DEV_43, DEV_44, DEV_45, DEV_46, DEV_47 |
| DEV_49 | ACCEPTANCE_INFRASTRUCTURE | A10-FIXTURE-RECONCILE | DEV_01, DEV_02, DEV_03, DEV_04, DEV_05, DEV_06, DEV_07, DEV_08, DEV_09, DEV_10, DEV_11, DEV_12, DEV_13, DEV_14, DEV_15, DEV_16, DEV_17, DEV_18, DEV_19, DEV_20, DEV_21, DEV_22, DEV_23, DEV_24, DEV_25, DEV_26, DEV_27, DEV_28, DEV_29, DEV_30, DEV_31, DEV_32, DEV_33, DEV_34, DEV_35, DEV_36, DEV_37, DEV_38, DEV_39, DEV_40, DEV_41, DEV_42, DEV_43, DEV_44, DEV_45, DEV_46 |
| DEV_50 | ACCEPTANCE_INFRASTRUCTURE | A03-FG | DEV_01, DEV_02, DEV_03, DEV_04, DEV_05, DEV_06, DEV_07, DEV_08, DEV_09, DEV_10, DEV_11, DEV_12, DEV_13, DEV_14, DEV_15, DEV_16, DEV_17, DEV_18, DEV_19, DEV_20, DEV_21, DEV_22, DEV_23, DEV_24, DEV_25, DEV_26, DEV_27, DEV_28, DEV_29, DEV_30, DEV_31, DEV_32, DEV_33, DEV_34, DEV_35, DEV_36, DEV_37, DEV_38, DEV_39, DEV_40, DEV_41, DEV_42, DEV_43, DEV_44, DEV_45, DEV_46, DEV_47, DEV_48 |
| DEV_51 | ACCEPTANCE_INFRASTRUCTURE | A05-MATRIX | DEV_01, DEV_02, DEV_03, DEV_04, DEV_05, DEV_06, DEV_07, DEV_08, DEV_09, DEV_10, DEV_11, DEV_12, DEV_13, DEV_14, DEV_15, DEV_16, DEV_17, DEV_18, DEV_19, DEV_20, DEV_21, DEV_22, DEV_23, DEV_24, DEV_25, DEV_26, DEV_27, DEV_28, DEV_29, DEV_30, DEV_31, DEV_32, DEV_33, DEV_34, DEV_35, DEV_36, DEV_37, DEV_38, DEV_39, DEV_40, DEV_41, DEV_42, DEV_43, DEV_44, DEV_45, DEV_46, DEV_47, DEV_48, DEV_50 |
| DEV_52 | ACCEPTANCE_INFRASTRUCTURE | S04-VALID | DEV_01, DEV_02, DEV_03, DEV_04, DEV_05, DEV_06, DEV_07, DEV_08, DEV_09, DEV_10, DEV_11, DEV_12, DEV_13, DEV_14, DEV_15, DEV_16, DEV_17, DEV_18, DEV_19, DEV_20, DEV_21, DEV_22, DEV_23, DEV_24, DEV_25, DEV_26, DEV_27, DEV_28, DEV_29, DEV_30, DEV_31, DEV_32, DEV_33, DEV_34, DEV_35, DEV_36, DEV_37, DEV_38, DEV_39, DEV_40, DEV_41, DEV_42, DEV_43, DEV_44, DEV_45, DEV_46, DEV_50 |
| DEV_53 | ACCEPTANCE_INFRASTRUCTURE | MELEE01-ACCEPTANCE | DEV_01, DEV_02, DEV_03, DEV_04, DEV_05, DEV_06, DEV_07, DEV_08, DEV_09, DEV_10, DEV_11, DEV_12, DEV_13, DEV_14, DEV_15, DEV_16, DEV_17, DEV_18, DEV_19, DEV_20, DEV_21, DEV_22, DEV_23, DEV_24, DEV_25, DEV_26, DEV_27, DEV_28, DEV_29, DEV_30, DEV_31, DEV_32, DEV_33, DEV_34, DEV_35, DEV_36, DEV_37, DEV_38, DEV_39, DEV_40, DEV_41, DEV_42, DEV_43, DEV_44, DEV_45, DEV_47, DEV_51 |
| DEV_54 | ACCEPTANCE_INFRASTRUCTURE | A07-SMM | DEV_01, DEV_02, DEV_03, DEV_04, DEV_05, DEV_06, DEV_07, DEV_08, DEV_09, DEV_10, DEV_11, DEV_12, DEV_13, DEV_14, DEV_15, DEV_16, DEV_17, DEV_18, DEV_19, DEV_20, DEV_21, DEV_22, DEV_23, DEV_24, DEV_25, DEV_26, DEV_27, DEV_28, DEV_29, DEV_30, DEV_31, DEV_32, DEV_33, DEV_34, DEV_35, DEV_36, DEV_37, DEV_38, DEV_39, DEV_40, DEV_41, DEV_42, DEV_43, DEV_44, DEV_45, DEV_46 |
| DEV_55 | ACCEPTANCE_INFRASTRUCTURE | A08-PERF | DEV_01, DEV_02, DEV_03, DEV_04, DEV_05, DEV_06, DEV_07, DEV_08, DEV_09, DEV_10, DEV_11, DEV_12, DEV_13, DEV_14, DEV_15, DEV_16, DEV_17, DEV_18, DEV_19, DEV_20, DEV_21, DEV_22, DEV_23, DEV_24, DEV_25, DEV_26, DEV_27, DEV_28, DEV_29, DEV_30, DEV_31, DEV_32, DEV_33, DEV_34, DEV_35, DEV_36, DEV_37, DEV_38, DEV_39, DEV_40, DEV_41, DEV_42, DEV_43, DEV_44, DEV_45, DEV_46, DEV_47 |
| DEV_56 | ACCEPTANCE_INFRASTRUCTURE | MELEE02-ACCEPTANCE | DEV_01, DEV_02, DEV_03, DEV_04, DEV_05, DEV_06, DEV_07, DEV_08, DEV_09, DEV_10, DEV_11, DEV_12, DEV_13, DEV_14, DEV_15, DEV_16, DEV_17, DEV_18, DEV_19, DEV_20, DEV_21, DEV_22, DEV_23, DEV_24, DEV_25, DEV_26, DEV_27, DEV_28, DEV_29, DEV_30, DEV_31, DEV_32, DEV_33, DEV_34, DEV_35, DEV_36, DEV_37, DEV_38, DEV_39, DEV_40, DEV_41, DEV_42, DEV_43, DEV_44, DEV_45, DEV_47, DEV_51, DEV_53 |
| DEV_57 | ACCEPTANCE_INFRASTRUCTURE | MELEE03-ACCEPTANCE | DEV_01, DEV_02, DEV_03, DEV_04, DEV_05, DEV_06, DEV_07, DEV_08, DEV_09, DEV_10, DEV_11, DEV_12, DEV_13, DEV_14, DEV_15, DEV_16, DEV_17, DEV_18, DEV_19, DEV_20, DEV_21, DEV_22, DEV_23, DEV_24, DEV_25, DEV_26, DEV_27, DEV_28, DEV_29, DEV_30, DEV_31, DEV_32, DEV_33, DEV_34, DEV_35, DEV_36, DEV_37, DEV_38, DEV_39, DEV_40, DEV_41, DEV_42, DEV_43, DEV_44, DEV_45, DEV_47, DEV_48, DEV_51, DEV_53, DEV_56 |
| DEV_58 | ACCEPTANCE_INFRASTRUCTURE | MELEE04-ACCEPTANCE | DEV_01, DEV_02, DEV_03, DEV_04, DEV_05, DEV_06, DEV_07, DEV_08, DEV_09, DEV_10, DEV_11, DEV_12, DEV_13, DEV_14, DEV_15, DEV_16, DEV_17, DEV_18, DEV_19, DEV_20, DEV_21, DEV_22, DEV_23, DEV_24, DEV_25, DEV_26, DEV_27, DEV_28, DEV_29, DEV_30, DEV_31, DEV_32, DEV_33, DEV_34, DEV_35, DEV_36, DEV_37, DEV_38, DEV_39, DEV_40, DEV_41, DEV_42, DEV_43, DEV_44, DEV_45, DEV_47, DEV_48, DEV_51, DEV_53, DEV_56, DEV_57 |
| DEV_59 | ACCEPTANCE_INFRASTRUCTURE | A09-REPORT-WITNESSES | DEV_01, DEV_02, DEV_03, DEV_04, DEV_05, DEV_06, DEV_07, DEV_08, DEV_09, DEV_10, DEV_11, DEV_12, DEV_13, DEV_14, DEV_15, DEV_16, DEV_17, DEV_18, DEV_19, DEV_20, DEV_21, DEV_22, DEV_23, DEV_24, DEV_25, DEV_26, DEV_27, DEV_28, DEV_29, DEV_30, DEV_31, DEV_32, DEV_33, DEV_34, DEV_35, DEV_36, DEV_37, DEV_38, DEV_39, DEV_40, DEV_41, DEV_42, DEV_43, DEV_44, DEV_45, DEV_46, DEV_47, DEV_48, DEV_50, DEV_51, DEV_53, DEV_54, DEV_55, DEV_56, DEV_57, DEV_58 |
| DEV_60 | FINAL_PRIVATE_PACKAGING | A01-IDENTITY | DEV_01, DEV_02, DEV_03, DEV_04, DEV_05, DEV_06, DEV_07, DEV_08, DEV_09, DEV_10, DEV_11, DEV_12, DEV_13, DEV_14, DEV_15, DEV_16, DEV_17, DEV_18, DEV_19, DEV_20, DEV_21, DEV_22, DEV_23, DEV_24, DEV_25, DEV_26, DEV_27, DEV_28, DEV_29, DEV_30, DEV_31, DEV_32, DEV_33, DEV_34, DEV_35, DEV_36, DEV_37, DEV_38, DEV_39, DEV_40, DEV_41, DEV_42, DEV_43, DEV_44, DEV_45, DEV_46, DEV_47, DEV_48, DEV_49, DEV_50, DEV_51, DEV_52, DEV_53, DEV_54, DEV_55, DEV_56, DEV_57, DEV_58, DEV_59 |

## Source authority

Canonical unit JSON and binding corrections control implementation. `audit_sources/` is immutable original evidence, not a second active queue. Full original reports, exact native source references, caller changes, state contracts, preservation notes and future acceptance requirements remain available. Read only the assigned unit and applicable reference sections per batch; do not repeatedly ingest all reports. Latest branch code must be checked before every edit. No release or validation claim.
