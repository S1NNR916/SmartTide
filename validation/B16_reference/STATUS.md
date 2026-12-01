# B16 - PARTIAL / NOT RELEASE APPROVED

Actual final-byte B15/B16 direct comparison. Full release not achieved.

```json
{
  "build": "R9_SMM_143_FIX_B16",
  "B15_archive_sha256": "a2d8dc82e4fd80f8b27a0d767b2492ae24799c29c3fb26dcfcc87acd6a857ee6",
  "B15_validation_sha256": "83fb52b1358d70562d32aaab4581c3767e45776c99823894234c4cef75c37623",
  "B16_archive_sha256": "c608e4ab491d732b00314c4a010f839f92ad6b99c1f1a78bc654dfc6b8fc7f01",
  "source_sha256": "e41206b487a7fe083f008d0530a4477b3eb8e011695f7e30541a3acf7c633dfc",
  "common_harness_sha256": "52b1e2dabf9b68923cd5f26f7af7988839fb9b8458f6ab5fdac13370dd8f797f",
  "B15_run_id": "8f8f37f7229e494dae49e548d6ac13e0",
  "B16_run_id": "e87346d751bd43e0b99668c695f2aef6",
  "raw_executions_per_role": 3488,
  "B15_raw_counts": {
    "PASS": 3302,
    "FAIL": 78,
    "NOT_VERIFIED": 102,
    "NOT_APPLICABLE": 6
  },
  "B16_raw_counts": {
    "PASS": 3379,
    "NOT_VERIFIED": 102,
    "NOT_APPLICABLE": 6,
    "FAIL": 1
  },
  "canonical_counts": {
    "PASS": 3379,
    "NOT_APPLICABLE": 271,
    "NOT_VERIFIED": 53,
    "FAIL": 1
  },
  "source_only_rows": 216,
  "previous_PASS_preserved": 3302,
  "previous_PASS_required": 3302,
  "previous_49_resolved": 0,
  "B15_3_FAIL_resolved": 2,
  "B15_4_new_NV_resolved": 0,
  "new_cases": {
    "PASS": 75
  },
  "production_files_changed": 4,
  "production_lines_added": 108,
  "production_lines_removed": 22,
  "staff_adaptive": {
    "NOT_ATTEMPTED": 28,
    "NOT_VERIFIED": 4,
    "PASS": 11,
    "FAIL": 1
  },
  "staff_full_charge_pass": 2,
  "staff_lmb_conflict": {
    "NOT_VERIFIED": 3,
    "PASS": 9
  },
  "fg_inventory_rows": 56,
  "fg_full_route_executions": 0,
  "fg_contract_pass": 4,
  "melee_offensive_wait_pass": 71,
  "matrix_counts": {
    "MELEE": {
      "PASS_CONTROLLED_FIXTURE": 1800,
      "NOT_APPLICABLE": 31,
      "NOT_VERIFIED": 15
    },
    "RANGED": {
      "PASS_CONTROLLED_NATIVE_LUA": 1063,
      "NOT_APPLICABLE": 240,
      "PASS_FULL_CORE_INTEGRATION": 102,
      "NOT_VERIFIED": 155
    }
  },
  "previous_170_fields_resolved": 0,
  "native_mode_identities": 136,
  "previous_native_mode_identities_preserved": 136,
  "source_absence_proofs": 247,
  "direct_benchmarks": 340,
  "direct_comparable": 30,
  "direct_mismatches": [
    "bench_full_build_plan",
    "bench_full_special_build_plan",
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
  "native_helper_calls": 194305,
  "native_helper_exceptions": 0,
  "required_gate": "10/19",
  "release_gate": "NOT APPROVED",
  "release_gate_exit": 1,
  "camera_gate": "236/242",
  "guard_special_gate": "86/87 (prior scope re-executed; special_native_high_value NOT_VERIFIED)",
  "full_melee_lifecycle_mk": "62/71",
  "full_ordinary_ranged_lifecycle_mk": "NOT_VERIFIED_COMPLETE",
  "common_target_owner": "9/9 prior scope preserved",
  "continuous_terminal": "147/147 prior scope preserved",
  "cache_budget": "22/22 prior scope preserved",
  "melee_primary_updated_contract": "PARTIAL: 71/71 offensive wait, remaining per-template input matrix incomplete",
  "finish_lifecycle": "PARTIAL",
  "dodge_lifecycle": "PARTIAL",
  "melee_trigger_priority": "PARTIAL",
  "ranged_trigger_priority": "PARTIAL: prior 9 Staff conflict cases retained; generic new arbitration not implemented",
  "ranged_manual_fallback": "NOT_VERIFIED_UPDATED_CONTRACT",
  "previous_8_main_tasks_completed": "0/8",
  "previous_adaptive_cases_resolved": 2,
  "new_regressions": 0,
  "measurement_note": "Actual process CPU; supplemental determinism and some profiling ran concurrently. Equal-work clock is not production deadline behavior."
}
```

No actual engine damage/hit is asserted. F/G controlled contract cases do not establish native release. Prior adaptive forecast fixture did not connect production native forecasts. Two full-charge cases pass on both builds under the new controlled fixture. All unresolved offline scopes remain explicitly open.
