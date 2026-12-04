# B18 development and evidence status

Current status is `DEVELOPMENT_CANDIDATE`. Current validation runs in a separate external session after user authorization. The private B18 acceptance input records the exact source, harness, native and installed dependency bytes.

- The independent 0312-04 report recorded 3,443 controlled PASS, 8 FAIL, 14 ERROR, 61 NOT_VERIFIED and 6 raw NOT_APPLICABLE of 3,532 direct cases. SmartMatchmaking was 71/81. Actual LuaJIT 2.1 was blocked. Its package used the old install manifest and lacked Simple Assets. The current source and private assembly incorporate the fixture, provenance, replay and integrity corrections in `WORK_STATE.md`. All execution results remain attached to the older identity. [Checkpoint](WORK_STATE.md) · [External runner](RUN_OFFLINE.md)
- Information Overload REV2 replaces the previous component. The reset and restore descriptions now match the separate Mortis Trial history. The private branch tracks the exact supplied Simple Assets 2.0.1 with the original DLL. Information Overload live acceptance remains `NOT_ATTEMPTED`. The existing independent review recorded bounded fallback with three unsettled texture requests, queued unsaved snapshots after persistent filesystem failure, and interrupted trackers requiring a new game session to start tracking again. [Checkpoint](WORK_STATE.md) · [LIVE acceptance](LIVE_TEST_PLAN.md)
- Recovered B18 paired evidence and later targeted checkpoints retain their original source and harness identities. They are scoped to the recorded snapshots. [Saved evidence](evidence_b18/)
- The latest supplied console starts RuntimeFix2. It shows 12 Punk Rage native starts with cost and zero completed transactions, 38 unmatched Dual Shivs client attack reports, and Lua accounting at 755.6 MiB with admission paused near the end of an approximately 26-minute sample. The earlier approximately 55-minute heap incident remains open. [Latest runtime observations](evidence_b18/B18_4_RUNTIME_OBSERVATIONS.md) · [Earlier runtime references](evidence_b18/runtimefix_reference/)
- B18-4 production changes cover F/G settlement, projectile ownership and release, weapon-aware targeting, weakspot choice, sustained fire, shotgun shell value, special persistence, native melee timing and Dual Shivs. The checkpoint lists implementation gaps and pending acceptance. [Checkpoint](WORK_STATE.md) · [Pending requirements](CURRENT_SCOPE_143.json)
- The settings continuation adds localized melee profiles, independent saved turn controls and optional Veteran single-shot assistance. SmartMatchmaking's overlap and native reset handling and the pinned mission inventory await authorized acceptance. [Pending requirements](CURRENT_SCOPE_143.json)
- The resumed B18 checkpoint adds resource-aware F/G admission, exact Assail settlement, shared Veteran auto-fire, native penance and preset improvements, weapon and defense ownership fixes, reconnect handling and dead-code cleanup. Independent source accounting found the historical 71 melee and 65 ranged identities. The open weapon-slot mappings, mission-route evidence and current production gaps are recorded with separate acceptance status. [Checkpoint](WORK_STATE.md) · [Scope](CURRENT_SCOPE_143.json)
- The current source adds exact bounded Veteran burst and automatic receipts, Arc Maul charge projection, current melee alternatives for Assail, geometry-aware ranged defense selection and a controlled Staff camera/equipment fixture. Independent acceptance and the remaining implementation gaps stay open in the 50-group ledger. [Scope](CURRENT_SCOPE_143.json)
- Telekine Wall and Dome use separate opportunities. Penance applicability follows the native shield-damage stat and Fanatic Rage's keystone. The offline runner records Gauntlet explosive dispatch and ammo at a controlled contact boundary and resumes exact ranged cases by verified receipt. These changes remain `NOT_ATTEMPTED`. [Checkpoint](WORK_STATE.md) · [LIVE acceptance](LIVE_TEST_PLAN.md)
- LuaJIT, comparative decisions, controlled suites, native lifecycle, performance, memory and LIVE are `NOT_ATTEMPTED` for this candidate. The historical Gauntlet source checks retain their original `IMPLEMENTED_NOT_EXECUTED` status. The nineteen historical gate positions remain separate from current acceptance. [Runner](RUN_OFFLINE.md) · [LIVE acceptance](LIVE_TEST_PLAN.md)

# B17 - PARTIAL / NOT RELEASE APPROVED

Actual final-byte B16/B17 direct comparison. Full release not achieved.

```json
{
  "build": "R9_SMM_143_FIX_B17",
  "B16_archive_sha256": "c608e4ab491d732b00314c4a010f839f92ad6b99c1f1a78bc654dfc6b8fc7f01",
  "B16_validation_sha256": "fc54bc0ae304dea3f3273c8563f2d6c2addeeceeccf01e5d990a9c89404d2aa7",
  "B17_archive_sha256": "61e7b391dff972f6aec025efa3874cfbd64d73d4bcf90d224ee132ad112cac7e",
  "source_sha256": "8a013dd81c97e1242b9990436fc251076641a55968c91c08dff700e6cc495bd0",
  "common_harness_sha256": "ed980d22315afcb0986693299b97d259c20a1f42cce02eea3de47fc659197a24",
  "B16_run_id": "3e2b50b1e19a432e89d2372de4ccae20",
  "B17_run_id": "df10c5d5fa364e4ab8c841c1a19fbee4",
  "raw_executions_per_role": 3500,
  "B16_raw_counts": {
    "PASS": 3400,
    "NOT_VERIFIED": 94,
    "NOT_APPLICABLE": 6
  },
  "B17_raw_counts": {
    "PASS": 3406,
    "NOT_VERIFIED": 88,
    "NOT_APPLICABLE": 6
  },
  "canonical_counts": {
    "PASS": 3406,
    "NOT_APPLICABLE": 278,
    "NOT_VERIFIED": 32
  },
  "source_only_rows": 216,
  "previous_PASS_preserved": 3379,
  "previous_PASS_required": 3379,
  "previous_49_resolved": 10,
  "B16_1_FAIL_resolved": 1,
  "B16_other_NV_PASS_resolved": 4,
  "new_cases": {
    "PASS": 12
  },
  "previous_canonical_execution_PASS_resolved": 15,
  "previous_canonical_source_absence_resolved": 7,
  "production_files_changed": 3,
  "production_lines_added": 58,
  "production_lines_removed": 4,
  "staff_adaptive": {
    "PASS": 23,
    "NOT_ATTEMPTED": 20,
    "NOT_VERIFIED": 1
  },
  "staff_full_charge_pass": 4,
  "staff_lmb_conflict": {
    "PASS": 12
  },
  "fg_inventory_rows": 56,
  "fg_full_route_executions": 0,
  "fg_contract_pass": 4,
  "melee_offensive_wait_pass": 71,
  "matrix_counts": {
    "MELEE": {
      "PASS_CONTROLLED_FIXTURE": 1800,
      "NOT_APPLICABLE": 38,
      "PASS_CONTROLLED_NATIVE_LUA": 8
    },
    "RANGED": {
      "PASS_CONTROLLED_NATIVE_LUA": 1076,
      "NOT_APPLICABLE": 240,
      "PASS_FULL_CORE_INTEGRATION": 102,
      "NOT_VERIFIED": 142
    }
  },
  "previous_170_fields_resolved": 28,
  "previous_15_melee_fields_resolved": 15,
  "previous_155_ranged_fields_resolved": 13,
  "previous_54_canonical_resolved": 22,
  "native_mode_identities": 137,
  "previous_native_mode_identities_preserved": 136,
  "source_absence_proofs": 254,
  "direct_benchmarks": 340,
  "direct_comparable": 31,
  "direct_mismatches": [
    "bench_full_build_plan",
    "bench_full_update_plan",
    "bench_native_decision_plan"
  ],
  "controlled_equal_work": 40,
  "profile_runs_pass": 10,
  "profile_runs_total": 10,
  "full_hot_path_profiling": "INCOMPLETE",
  "smartmatchmaking_pass": 81,
  "historical_replay_pass": 40,
  "determinism_pass": 7,
  "native_helper_calls": 193697,
  "native_helper_exceptions": 0,
  "required_gate": "11/19",
  "release_gate": "NOT APPROVED",
  "release_gate_exit": 1,
  "camera_gate": "236/242",
  "guard_special_gate": "86/87 (prior scope re-executed; special_native_high_value NOT_VERIFIED)",
  "full_melee_lifecycle_mk": "71/71",
  "full_ordinary_ranged_lifecycle_mk": "NOT_VERIFIED_COMPLETE",
  "common_target_owner": "9/9 exact required native cases freshly executed",
  "continuous_terminal": "147/147 exact required native cases freshly executed",
  "cache_budget": "22/22 exact required native cases freshly executed",
  "melee_primary_updated_contract": "PARTIAL: 71/71 offensive wait, remaining per-template input matrix incomplete",
  "finish_lifecycle": "PARTIAL",
  "dodge_lifecycle": "PARTIAL",
  "melee_trigger_priority": "PARTIAL",
  "ranged_trigger_priority": "PARTIAL: Staff conflict cases executed; generic arbitration not implemented",
  "ranged_manual_fallback": "NOT_VERIFIED_UPDATED_CONTRACT",
  "previous_9_open_gate_items_completed": 1,
  "previous_9_open_gate_items_partial": 8,
  "previous_9_open_gate_items_not_attempted": 0,
  "previous_adaptive_cases_resolved": 12,
  "new_regressions": 0,
  "measurement_note": "Benchmarks executed after direct regression and before supplemental determinism/profiling. Equal-work clock is not production deadline behavior."
}
```

No actual engine damage/hit is asserted. F/G controlled contract cases do not establish native release. Voidblast native marker/timeout corrected. Inferno conditional full-charge forecast and stream accounting tested. No B17 F/G or generic ranged arbitration change. All unresolved offline scopes remain explicitly open.
