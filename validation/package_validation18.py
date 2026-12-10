"""Build the B18 evidence package and evaluate the existing release gate."""
import argparse
import collections
import csv
import json
from pathlib import Path
import re
import shutil
import statistics
import subprocess

from final_acceptance18 import additional_complete, required_witnesses
from finalize_installer18 import (INSTALLER, PIN, VALIDATION, archive_tree, files, sha,
                                  source_inventory, verify_manifest, write_json, write_manifest)

import sys
sys.path.insert(0, str(Path(__file__).resolve().parent / "harness"))
from release_gate143 import matrix_field_scope, required_scope_complete, scope_status
from direct import Case, RANGED_FALLBACK, RESPONSIVE

B17 = "CURRENT_143_B17"
B18 = "CANDIDATE_143_B18"
DETERMINISM_VARIANTS = ("isolated_1", "isolated_2", "isolated_trace", "long_first",
                        "after_ranged", "after_all", "reversed")
EQUAL_WORK_CASES = ("bench_full_build_plan", "bench_full_special_build_plan",
                    "bench_full_update_plan", "bench_native_decision_plan")


def rows(root, name):
    with (root / name).open(encoding="utf-8", newline="") as stream:
        return list(csv.DictReader(stream))


def write_rows(path, data):
    if not data:
        raise ValueError(f"No data for {path}")
    with path.open("w", encoding="utf-8", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(data[0]))
        writer.writeheader()
        writer.writerows(data)


def case_key(row):
    return row["suite"], row["scenario_id"]


def unique_index(data, key):
    index = {key(row): row for row in data}
    if not index or len(index) != len(data):
        raise ValueError("Empty or duplicate evidence identity")
    return index


def verified_log(path, digest):
    data = path.read_bytes()
    if sha(data) != digest:
        raise ValueError(f"Evidence SHA-256 mismatch: {path}")
    return data.decode("utf-8")


def direct(root):
    prefix = root.name
    meta = json.loads((root / "RUN_METADATA_143.json").read_text())
    actual = rows(root, "TEST_SUMMARY_143.csv")
    if meta["state"] != "COMPLETED" or len(actual) != meta["expected_executions"]:
        raise ValueError(f"Incomplete direct run: {prefix}")
    for row in actual:
        if any(row[key] != meta[key] for key in ("role", "build", "source_sha256", "harness_sha256", "run_id")):
            raise ValueError(f"Metadata differs for {case_key(row)}")
        text = verified_log(root / row["stdout"], row["stdout_sha256"])
        verified_log(root / row["stderr"], row["stderr_sha256"])
        if row["status"] in {"PASS", "NOT_APPLICABLE", "NOT_VERIFIED", "FAIL"}:
            identity = "|".join(row["scenario_id"].split("__", 1))
            marker = (f"CONTROLLER|{identity}|" if row["group"] in {"new", "controllers"}
                      else row["scenario_id"] + "|")
            observed = [line for line in text.splitlines() if line.startswith(marker)]
            if row["returncode"] != "0" or observed != [marker + row["status"] + "|" + row["detail"]]:
                raise ValueError(f"Result does not match the direct evidence: {case_key(row)}")
    return unique_index(actual, case_key), meta


def scope(total, passed, description, failures=0):
    status = "PASS" if total and passed == total else "FAIL" if failures else "PARTIAL" if passed else "NOT RUN"
    return status, f"{passed}/{total} {description}"


def observed_scope(required, actual, description, accepts=None):
    results = []
    for key in required:
        row = actual.get(key)
        if row is None:
            continue
        status = row["status"]
        if status == "PASS" and accepts is not None and not accepts(key, row):
            status = "NOT_VERIFIED"
        results.append(dict(suite=key[0], scenario_id=key[1], status=status))
    result = required_scope_complete(required, results)
    return scope_status(result), f"{result['resolved']}/{result['required']} {description}"


def profiling_coverage(required, profile):
    """Count instrumented branches only with an exact successful call record."""
    required = list(required)
    calls = profile / "HOT_PATH_PROFILE_143.csv"
    runs = profile / "HOT_PATH_PROFILE_RUNS_143.csv"
    markers = {
        "defense_key": ("bench_no_plan_cache", "source_marker.defense_key:"),
        "state_key": ("bench_full_update_plan", "source_marker.state_key:"),
        "geometry_rebind": ("bench_full_update_plan", "source_marker.geometry_rebind:"),
        "positive_cache": ("bench_positive_plan_cache", "source_marker.positive_cache:"),
        "negative_cache": ("bench_no_plan_cache", "source_marker.negative_cache:"),
        "existing_commitment": ("bench_existing_commitment", "source_marker.existing_commitment:"),
        "guard_active": ("bench_guard_active", "source_marker.guard_active:"),
        "reservation": ("reservation", "SmartDefenseCombatDecisions:_sd_expire_reservation_r7:"),
        "optional_special_comparison": ("bench_full_special_build_plan", "SmartMeleeActivationPolicy.activation_marginal:"),
        "full_update_plan": ("bench_full_update_plan", "SmartMeleePlanLifecycle.update_plan:"),
        "full_build_plan": ("bench_full_build_plan", "SmartMeleeCombatPlanner.build_plan:"),
        "fg_input_callback": ("fg_input_callback", "SmartAbilitiesInputRuntime:runtime:"),
    }
    observed = {}
    if calls.exists() and runs.exists():
        by_case = unique_index(rows(profile, runs.name), lambda row: row["case"])
        for row in rows(profile, calls.name):
            for name, (case, function) in markers.items():
                measured = "calls" if function.startswith("source_marker.") else "matched_returns"
                if row["case"] != case or not row["function"].startswith(function) or int(row[measured]) <= 0:
                    continue
                run = by_case.get(case)
                if run and run["status"] == "PASS" and run["returncode"] == "0":
                    raw = verified_log(profile / Path(row["evidence"]).name, row["stdout_sha256"])
                    prefix = "PROFILE_SCOPE" if name in {"reservation", "fg_input_callback"} else "PROFILE"
                    marker = f"{prefix}|{case}|{row['function']}|{row['calls']}|{row['matched_returns']}|"
                    if sum(line.startswith(marker) for line in raw.splitlines()) == 1 and run["detail"] in raw.splitlines():
                        observed["profile", name] = {"status": "PASS"}
    return observed_scope([("profile", item) for item in required], observed, "profiled production scopes")


def benchmark_scores(evidence, history):
    base = evidence / "benchmarks"
    actual = rows(base, "DIRECT_BENCHMARK_MEASUREMENTS_143.csv")
    equal = rows(base, "CONTROLLED_EQUAL_WORK_143.csv")
    catalog = json.loads((history / "harness/benchmark_inventory143.json").read_text())["categories"]
    inventory = {case_key(row) for row in catalog}
    metrics = {}
    for row in actual + equal:
        raw = verified_log(base / row["evidence"], row["stdout_sha256"])
        expected = f'{row["scenario_id"]}|{row["status"]}|{row["detail"]}'
        if row["status"] != "ERROR" and raw.splitlines().count(expected) != 1:
            raise ValueError(f"Benchmark marker mismatch: {row['evidence']}")
    for row in actual:
        if case_key(row) not in inventory:
            raise ValueError(f"Unexpected benchmark identity: {case_key(row)}")
        metrics.setdefault(case_key(row), []).append(row)
    report = []
    work_fields = ("iterations", "verified", "budget_stops", "native_rejections", "missing_plans",
                   "cache_reuse", "native_helper_work", "native_helpers", "calls", "snapshot_preparation",
                   "key_construction", "cache_hits", "native_starts", "native_shots", "native_terminals",
                   "queries", "rays", "callbacks")
    for suite, case in sorted(inventory):
        group = metrics.get((suite, case), [])
        by_round = unique_index(group, lambda row: (row["pair"], row["role"])) if group else {}
        equivalent = 0
        complete = 0
        for number in range(1, 6):
            pair = [by_round.get((str(number), role)) for role in (B17, B18)]
            if all(row and row["status"] == "PASS" and row["returncode"] == "0" and row["cpu_s"] for row in pair):
                complete += 1
                counts = [dict(re.findall(r"(\w+)=([\d.]+)", row["detail"])) for row in pair]
                if all(counts[0].get(field) == counts[1].get(field) for field in work_fields):
                    equivalent += 1
        report.append(dict(suite=suite, scenario_id=case, observed_measurements=len(group),
                           paired_pass_rounds=complete, equivalent_work_rounds=equivalent,
                           status="PASS" if equivalent == 5 else "PARTIAL",
                           b17_median_cpu_s=statistics.median([float(x["cpu_s"]) for x in group
                               if x["role"] == B17 and x["cpu_s"]]) if any(x["role"] == B17 and x["cpu_s"] for x in group) else "",
                           b18_median_cpu_s=statistics.median([float(x["cpu_s"]) for x in group
                               if x["role"] == B18 and x["cpu_s"]]) if any(x["role"] == B18 and x["cpu_s"] for x in group) else ""))
    equal_index = unique_index(equal, lambda row: (row["scenario_id"], row["pair"], row["role"]))
    required_equal = {(case, str(round_number), role) for case in EQUAL_WORK_CASES
                      for round_number in range(1, 6) for role in (B17, B18)}
    checked_equal = 0
    for case in EQUAL_WORK_CASES:
        for number in range(1, 6):
            pair = [equal_index.get((case, str(number), role)) for role in (B17, B18)]
            if all(row and row["status"] == "PASS" and row["returncode"] == "0"
                   and row["suite"] == "benchmark_scopes143.lua" and row["cpu_s"]
                   and row["attempted"] and row["verified"]
                   and row["clock_mode"].startswith(f"CONTROLLED_EQUAL_WORK|{case}|")
                   for row in pair):
                counts = [dict(re.findall(r"(\w+)=([\d.]+)", row["detail"])) for row in pair]
                if all(counts[0].get(field) == counts[1].get(field) for field in work_fields):
                    checked_equal += 2
    if equal_index.keys() - required_equal:
        raise ValueError("Unexpected controlled equal-work measurement")
    return report, len(actual), len(equal), checked_equal


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("history", "candidate", "native", "evidence", "out"):
        parser.add_argument("--" + name, required=True, type=Path)
    parser.add_argument("--deliveries", type=Path, help="Directory for final ZIP files")
    args = parser.parse_args()
    evidence, history, out = args.evidence.resolve(), args.history.resolve(), args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    identity = json.loads((evidence / "candidate_identity.json").read_text())
    install_count = verify_manifest(args.candidate)
    syntax = (evidence / "syntax.log").read_text().strip()
    if not re.fullmatch(r"COMPILE [1-9]\d* ERRORS 0", syntax):
        raise ValueError("Lua 5.4 syntax evidence failed")
    suite_root = Path(__file__).resolve().parent
    repo = suite_root.parent
    if subprocess.check_output(["git", "-C", str(repo), "diff", "--name-only", PIN, "--", "native_source"]).strip():
        raise ValueError("Pinned native source tree changed")
    native_tree = subprocess.check_output(["git", "-C", str(repo), "rev-parse", PIN + ":native_source"], text=True).strip()
    a, ma = direct(evidence / "direct_b17")
    b, mb = direct(evidence / "direct_b18")
    if a.keys() != b.keys() or ma["harness_sha256"] != mb["harness_sha256"] or mb["source_sha256"] != identity["source_sha256"]:
        raise ValueError("Paired execution identities differ")
    witness_inventory = required_witnesses(evidence / "CURRENT_SCOPE_143.json", history / "MELEE_ALL_WEAPON_MATRIX_143.csv")
    additional_pass = additional_complete(witness_inventory, evidence, mb)
    historical = unique_index(rows(history, "TEST_SUMMARY_143.csv"), case_key)
    old_log_paths = {row["stdout"]: case_key(row) for row in rows(history / "direct_b17", "TEST_SUMMARY_143.csv")}
    current = lambda key: b.get(key, {}).get("status", "NOT_ATTEMPTED")
    comparison = []
    for key in sorted(a):
        baseline, candidate = a[key], b[key]
        comparison.append(dict(suite=key[0], scenario_id=key[1], historical_b17=historical.get(key, {}).get("status", ""),
                               b17_status=baseline["status"], b18_status=candidate["status"],
                               b17_evidence="direct_b17/" + baseline["stdout"],
                               b18_evidence="direct_b18/" + candidate["stdout"], detail=candidate["detail"]))
    write_rows(evidence / "BASELINE_CANDIDATE_COMPARISON_143.csv", comparison)

    ranged = unique_index(rows(evidence / "ranged", "RANGED_SCOPE_143.csv"), lambda row: (row["template"], row["field"]))
    proof_file = evidence / "ranged/NATIVE_BRANCH_SCOPE_143.csv"
    certificates = evidence / "ranged/NATIVE_BRANCH_ABSENCE_143.json"
    proof_data = json.loads(certificates.read_text()) if certificates.exists() else {}
    verified = set()
    if proof_file.exists():
        for proof in rows(proof_file.parent, proof_file.name):
            item = proof_data.get(proof["evidence_id"], {})
            if proof["status"] == "PROVEN_ABSENT" and (proof["template"], proof["field"], proof["evidence_id"]) == (
                item.get("template"), item.get("matrix_field"), item.get("evidence_id")
            ):
                verified.add((proof["template"], proof["field"], proof["evidence_id"]))
    checked_ranged = set()
    for key, result in ranged.items():
        if result["status"] != "PASS":
            continue
        if any(result.get(field) != mb[field] for field in ("build", "source_sha256", "harness_sha256")):
            raise ValueError(f"Ranged test identity mismatch for {key}")
        case = Case(result["suite"], result["scenario_id"])
        raw = verified_log(evidence / "ranged" / result["evidence"], result["stdout_sha256"])
        verified_log(evidence / "ranged" / result["stderr"], result["stderr_sha256"])
        marker = case.marker + "PASS|"
        if result.get("raw_status") != "PASS" or sum(line.startswith(marker) for line in raw.splitlines()) != 1:
            raise ValueError(f"Missing raw ranged PASS for {key}")
        checked_ranged.add(key)
    nonsecondary = json.loads((history / "NON_SECONDARY_SLOT_PROOF_143.json").read_text())
    matrices, required_matrices, matrix_proofs = {}, {}, {}
    native = args.native.resolve()
    proven_slot = nonsecondary.get("template") == "missile_launcher" and (
        nonsecondary.get("status") == "PROVEN_NOT_APPLICABLE_ORDINARY_SECONDARY_ONLY"
        and bool(nonsecondary.get("source")) and
        all(sha((native / path).read_bytes()) == expected for path, expected in nonsecondary["source"].items())
    )
    for scope_name in ("MELEE", "RANGED"):
        updated = []
        filename = f"{scope_name}_ALL_WEAPON_MATRIX_143.csv"
        reference = rows(history, filename)
        required_matrices[scope_name] = [(row["template"], row["matrix_field"]) for row in reference]
        proven_fields = set()
        for row in reference:
            key = row["template"], row["matrix_field"]
            old = row["B17_status"]
            source = row["B17_evidence"]
            ref = source.removeprefix("direct_b17/")
            case = old_log_paths.get(ref)
            status = "NOT_VERIFIED"
            detail = row["detail"]
            evidence_link = ""
            if old.startswith("PASS") and case and current(case) == "PASS":
                status, evidence_link = old, "direct_b18/" + b[case]["stdout"]
            elif old == "NOT_APPLICABLE" and (*key, source.partition("#")[2]) in verified:
                status, evidence_link = old, "ranged/NATIVE_BRANCH_SCOPE_143.csv#" + source.partition("#")[2]
            elif old == "NOT_APPLICABLE" and row["template"] == "missile_launcher" and proven_slot:
                # The item source remains pinned. This proves only exclusion
                # from ordinary slot_secondary, never the Blitz lifecycle.
                status, evidence_link = old, "../NON_SECONDARY_SLOT_PROOF_143.json"
            elif scope_name == "RANGED" and old == "NOT_VERIFIED":
                result = ranged.get(key, {})
                if key in checked_ranged:
                    status, evidence_link = "PASS_CONTROLLED_NATIVE_LUA", "ranged/" + result["evidence"]
                elif result.get("status") == "NOT_APPLICABLE" and (*key, result["evidence"]) in verified:
                    status, evidence_link = "NOT_APPLICABLE", "ranged/NATIVE_BRANCH_SCOPE_143.csv#" + result["evidence"]
                elif result.get("status") in {"FAIL", "ERROR", "PARTIAL", "NOT_ATTEMPTED"}:
                    status = result["status"]
                    evidence_link = "ranged/" + result["evidence"] if result.get("evidence") else ""
                detail = result.get("detail", "No result for the required field")
            if status == "NOT_APPLICABLE":
                proven_fields.add((*key, evidence_link))
            updated.append(dict(template=row["template"], matrix_field=row["matrix_field"], B17_status=old,
                                status=status, evidence=evidence_link, detail=detail))
        write_rows(evidence / filename, updated)
        matrices[scope_name] = updated
        matrix_proofs[scope_name] = proven_fields

    pending = json.loads((evidence / "PENDING_SCOPE_143.json").read_text())
    benchmarks, measurements, equal, checked_equal = benchmark_scores(evidence, suite_root)
    write_rows(evidence / "PERFORMANCE_143.csv", benchmarks)
    smm = rows(evidence / "supplemental", "SMM_STAGE_TEST_SUMMARY_143.csv")
    det = rows(evidence / "supplemental", "DETERMINISTIC_HARNESS_143.csv")
    for row in det:
        verified_log(evidence / "supplemental" / row["evidence"], row["stdout_sha256"])
    for row in smm:
        raw = verified_log(evidence / "supplemental" / row["evidence"], row["stdout_sha256"])
        if row["status"] == "PASS":
            marker = f"SMM_TEST|{row['scenario_id']}|PASS|{row['detail']}"
            if row["returncode"] != "0" or raw.splitlines().count(marker) != 1:
                raise ValueError(f"Unverified SmartMatchmaking result: {row['scenario_id']}")
    d18 = [row for row in det if row["role"] == B18]
    s18 = [row for row in smm if row["role"] == B18]
    smm_required = {row["scenario_id"] for row in rows(history, "SMM_STAGE_TEST_SUMMARY_143.csv")
                    if row["role"] == "CANDIDATE_143_B17"}
    smm_index = unique_index(smm, lambda row: (row["role"], row["scenario_id"]))
    smm_pass = len(smm_required) == 81 and all(smm_index.get((role, case), {}).get("status") == "PASS"
                                              for role in (B17, B18) for case in smm_required)
    det_index = unique_index(det, lambda row: (row["role"], row["variant"]))
    det_pass = {role: sum(det_index.get((role, variant), {}).get("status") == "PASS"
                          and det_index[role, variant]["returncode"] == "0"
                          for variant in DETERMINISM_VARIANTS) for role in (B17, B18)}
    historic_pass = {key for key, row in historical.items() if row["status"] == "PASS"}
    lost = [key for key in sorted(historic_pass) if current(key) != "PASS"]
    unresolved = [key for key, row in historical.items()
                  if row["status"] == "NOT_VERIFIED" and current(key) != "PASS"]
    staff = []
    for row in rows(history, "STAFF_ADAPTIVE_CHARGE_143.csv"):
        suite = ("staff_override18.lua" if row["scenario"] == "manual_override"
                 else "native_projection/specialized/test_native_ranged143.lua")
        key = suite, row["scenario_id"]
        result = b.get(key, {})
        staff.append(dict(template=row["template"], scenario=row["scenario"], suite=key[0], scenario_id=key[1], B17_status=row["status"],
                          status=current(key), detail=result.get("detail", "Matching native fixture pending"),
                          evidence="direct_b18/" + result["stdout"] if result else ""))
    write_rows(evidence / "STAFF_ADAPTIVE_CHARGE_143.csv", staff)

    def prior_cases(predicate):
        ids = [key for key, row in historical.items() if predicate(row)]
        return scope(len(ids), sum(current(key) == "PASS" for key in ids), "fresh cases")

    def matrix(name):
        observed = matrix_field_scope(required_matrices[name], matrices[name], matrix_proofs[name])
        return scope_status(observed), f"{observed['resolved']}/{observed['required']} resolved fields"

    camera = {key[1] for key in historical if "full_native_camera_" in key[1]}
    all_camera = camera | set(pending["camera"])
    camera_cases = [("camera_generation18.lua" if name.endswith("_native_generation") else "test_production143.lua", name)
                    for name in sorted(all_camera)]
    comparable = sum(row["status"] == "PASS" for row in benchmarks)
    owner_names = {"melee_nearer_target_during_commitment", "melee_bounded_candidate_pool_keeps_exact_owner",
                   "ranged_full_native_camera_60_135"}
    gate = {
        "integrity_and_lua54": ("PASS", f"{install_count} verified installer manifest entries; {syntax}"),
        "actual_production_diff": ("PASS", f"{len(identity['production'])} functional files; exact installer source fingerprint"),
        "no_new_regression": scope(len(historic_pass), len(historic_pass) - len(lost), "previous PASS preserved", bool(lost)),
        "determinism": scope(len(DETERMINISM_VARIANTS), min(det_pass.values()), "paired determinism variants",
                             any(row["status"] in {"FAIL", "ERROR"} for row in det)),
        "melee_local_360": prior_cases(lambda row: row["scenario_id"].startswith("melee_azimuth_")),
        "ranged_local_360": prior_cases(lambda row: row["scenario_id"].startswith("ranged_sensor_azimuth_")),
        "complete_360_camera_native_handoff": observed_scope(camera_cases, b, "camera cases"),
        "common_target_owner": prior_cases(lambda row: row["scenario_id"].startswith("common_target_owner_") or row["scenario_id"] in owner_names),
        "ranged_confirmed_auto_primary_conflict": prior_cases(lambda row: row["scenario_id"] == "ranged_controller_confirmed_auto_primary_conflict"),
        "native_melee_matrix": matrix("MELEE"),
        "native_ranged_matrix": matrix("RANGED"),
        "continuous_melee_terminal": prior_cases(lambda row: row["status"] == "PASS" and
            (row["scenario_id"].startswith("native_matrix_melee_") and row["scenario_id"].endswith(("_continuous", "_natural_completion"))
             or row["scenario_id"] in {"real_planner_long_fixed_timeline", "real_defense_preemption_witness_310",
                                       "real_defense_preemption_witness_520", "real_terminal_native_rejection",
                                       "real_terminal_manual_interruption"})),
        "cache_and_budget_full_scope": prior_cases(lambda row: row["scenario_id"].startswith((
            "real_cache_invalidation_", "real_cache_generation_")) or row["scenario_id"] in {
            "real_update_preparation_budget", "real_planner_negative_cache_invalidation",
            "real_planner_positive_cache_invalidation", "real_planner_current_context_changed"}),
        "paired_existing_benchmarks": scope(34, comparable if measurements == 340 else 0,
                                            f"comparable categories ({measurements}/340 retained measurements)"),
    }
    staff_pass = sum(row["status"] == "PASS" for row in staff)
    fg = b.get(("test_fg16.lua", "fg18_native_overhand_camera_cancel"), {})
    fg_required = [("test_fg16.lua", f"fg18_full_{row['class']}_{row['slot']}_{row['ability']}")
                   for row in pending["fg"]]
    fg_status = observed_scope(fg_required, b, "full F/G route cases")
    canonical = [case_key(row) for row in pending["canonical"]]
    gate["all_executed_candidate_cases"] = observed_scope(
        canonical + fg_required, b, "required canonical and full F/G route cases")

    melee_templates = sorted({key[0] for key in required_matrices["MELEE"]})
    melee = [("test143.lua", f"native_matrix_melee_{template}_offensive_wait16") for template in melee_templates]
    melee += [("test143.lua", f"native_matrix_melee_{template}_input_{boundary}")
              for template in melee_templates for boundary in ("owned_windup", "manual_fallback", "generation", "equipment")]
    gate["melee_competing_primary_admission"] = observed_scope(melee, b, "melee input boundaries")

    ranged_templates = sorted({key[0] for key in required_matrices["RANGED"]
                               if key[0] != "missile_launcher" or not proven_slot})
    fallback = {template: (RESPONSIVE, f"{template}__responsive_physical_fallback_after_settle")
                for template in RANGED_FALLBACK}
    ranged_input = [("test_production143.lua", f"native_matrix_ranged_{template}_input_{boundary}")
                    for template in ranged_templates for boundary in ("competing_primary", "generation", "equipment")]
    ranged_input.extend(fallback.get(template, ("test_production143.lua", f"native_matrix_ranged_{template}_input_manual_fallback"))
                        for template in ranged_templates)
    staff_by_key = {(row["suite"], row["scenario_id"]): row for row in staff}
    input_scope = ranged_input + list(staff_by_key)

    def complete_input(key, row):
        item = staff_by_key.get(key)
        if item and item["scenario"] == "manual_override":
            return "equipment_switch=OBSERVED" in row["detail"] and "independent_native_ack=true" in row["detail"]
        if key in fallback.values():
            return all(token in row["detail"] for token in (
                "automatic_ack=true", "physical_edges_preserved=true", "quiet_without_physical=true"))
        return True

    gate["ranged_initial_primary_and_all_other_modes"] = observed_scope(
        input_scope, b, "ranged input and adaptive Staff cases", complete_input)
    special = [key for key, row in historical.items() if row["scenario_id"].startswith(("guard_native_", "special_native_"))]
    cross_owner_cases = {("finish", "different_top_threat_identity"): "finish_secondary_melee_record"}
    for owner in ("finish", "dodge"):
        for case in pending[owner]:
            boundary = case.removeprefix("UNEXECUTED_SCOPE_")
            special.append(("test143.lua", cross_owner_cases.get((owner, boundary), f"{owner}_cross_owner_{boundary}")))
    gate["guard_and_special_full_lifecycle"] = observed_scope(special, b, "guard, special and cross-owner cases")
    prof_status, prof_detail = profiling_coverage(pending["profiling"], evidence / "profile")
    bench_status, bench_detail = gate["paired_existing_benchmarks"]
    equal_required = 4 * 5 * 2
    equal_status, equal_detail = scope(equal_required, checked_equal, "verified controlled equal-work measurements")
    gate_status = ("PASS" if (bench_status, prof_status, equal_status) == ("PASS", "PASS", "PASS")
                   else "PARTIAL" if any(status in {"PASS", "PARTIAL"} for status in (bench_status, prof_status, equal_status))
                   else "NOT RUN")
    gate["all_requested_benchmarks"] = (gate_status, "; ".join((bench_detail, prof_detail, equal_detail)))

    gate_rows = []
    for row in rows(history, "RELEASE_GATE_143.csv"):
        requirement = row["requirement"]
        status, detail = gate[requirement] if row["required_offline"] == "True" else ("NOT RUN", "No execution in this environment")
        gate_rows.append(dict(requirement=requirement, B17_status=row["status"], status=status,
                              required_offline=row["required_offline"], evidence=detail))
    write_rows(evidence / "RELEASE_GATE_143.csv", gate_rows)
    offline = [row for row in gate_rows if row["required_offline"] == "True"]
    assert len(offline) == 19
    needed = [row for row in offline if row["B17_status"] != "PASS"]
    summary = dict(build=mb["build"], baseline_commit=PIN, native_tree=native_tree, candidate_identity=identity,
                   same_harness_sha256=mb["harness_sha256"], baseline_run=ma["run_id"], candidate_run=mb["run_id"],
                   raw=dict(collections.Counter(row["status"] for row in b.values())), prior_pass=len(historic_pass),
                   prior_preserved=len(historic_pass) - len(lost), unpreserved=lost, canonical_unresolved=unresolved,
                   source_absence_proofs=len(verified), matrices={k: matrix(k)[1] for k in matrices},
                   ranged_pending_status=dict(collections.Counter(row["status"] for row in ranged.values())),
                   staff_pass=staff_pass, staff_required=len(staff), fg_controlled=fg.get("status", "NOT RUN"),
                   fg_coverage=fg_status[1], benchmark_measurements=measurements, benchmark_equivalent=comparable,
                   controlled_equal_work=equal, smm_pass=sum(row["status"] == "PASS" for row in s18),
                   smm_replays=sum(row["status"] == "PASS" and row["scenario_id"].startswith(("trace_", "party_trace_"))
                                   for row in s18), determinism_pass=sum(row["status"] == "PASS" for row in d18),
                   gate_pass=sum(row["status"] == "PASS" for row in offline), gate_required=len(offline),
                   previous_open=dict(collections.Counter(row["status"] for row in needed)),
                   additional_acceptance_complete=additional_pass, smm_acceptance_complete=smm_pass,
                   release_approved=additional_pass and smm_pass and all(row["status"] == "PASS" for row in offline))
    for name, paths in (("PRODUCTION_143.patch", ["install/mods"]),
                        ("HARNESS_143.patch", ["validation/harness"])):
        patch = subprocess.check_output(["git", "-C", str(repo), "diff", PIN, "--", *paths])
        (evidence / name).write_bytes(patch)

    if not summary["release_approved"]:
        write_json(evidence / "RUN_METADATA_143.json", summary)
        print(json.dumps({key: value for key, value in summary.items()
                          if key not in {"unpreserved", "canonical_unresolved"}}, indent=2))
        return 1
    deliveries = args.deliveries or out
    deliveries.mkdir(parents=True, exist_ok=True)
    version_path = args.candidate / "MODPACK_VERSION.json"
    version = json.loads(version_path.read_text())
    version.update(release=version["release"].split(" OFFLINE CANDIDATE")[0],
                   release_pass=True, release_gate="APPROVED",
                   verification_scope="Paired B18 acceptance and additional native witnesses.")
    write_json(version_path, version)
    install_manifest = write_manifest(args.candidate)
    verify_manifest(args.candidate)
    if sha(source_inventory(args.candidate).encode()) != identity["source_sha256"]:
        raise ValueError("Production bytes changed after acceptance")
    installer_name, validation_name = INSTALLER + ".zip", VALIDATION + ".zip"
    if any((deliveries / name).exists() for name in (installer_name, validation_name)):
        raise ValueError("A delivery archive already exists")
    installer = out / installer_name
    identity["archive_sha256"] = archive_tree(args.candidate, installer, INSTALLER, install_manifest=install_manifest)
    packaging = out / "validation-b18"
    shutil.copytree(evidence, packaging, ignore=shutil.ignore_patterns("*.zip", "artifacts"))
    write_json(packaging / "candidate_identity.json", identity)
    write_json(packaging / "RUN_METADATA_143.json", summary)
    shutil.copytree(suite_root / "harness", packaging / "harness", ignore=shutil.ignore_patterns("__pycache__"))
    for name in ("validate.py", "finalize_installer18.py", "package_validation18.py", "final_acceptance18.py",
                 "RUN_OFFLINE.md", "NON_SECONDARY_SLOT_PROOF_143.json"):
        shutil.copy2(suite_root / name, packaging)
    (packaging / "MANIFEST_SHA256.txt").write_text("".join(
        f"{sha(path.read_bytes())}  {name}\n" for name, path in sorted(files(packaging).items())
    ), encoding="utf-8")
    verify_manifest(packaging, "MANIFEST_SHA256.txt")
    archive = out / validation_name
    digest = archive_tree(packaging, archive)
    shutil.move(installer, deliveries / installer_name)
    shutil.move(archive, deliveries / validation_name)
    write_json(evidence / "candidate_identity.json", identity)
    write_json(evidence / "RUN_METADATA_143.json", summary)
    print(f"{deliveries / validation_name} {digest}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
