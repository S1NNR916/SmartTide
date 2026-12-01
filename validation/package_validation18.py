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

from finalize_installer18 import PIN, VALIDATION, archive_tree, files, sha, verify_manifest, write_json

B17 = "CURRENT_143_B17"
B18 = "CANDIDATE_143_B18"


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
            if all(row and row["status"] == "PASS" and row["cpu_s"] for row in pair):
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
    return report, len(actual), len(equal)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("history", "candidate", "native", "evidence", "artifact", "out"):
        parser.add_argument("--" + name, required=True, type=Path)
    parser.add_argument("--deliveries", type=Path, help="Directory for final ZIP files")
    args = parser.parse_args()
    evidence, history, out = args.evidence.resolve(), args.history.resolve(), args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    identity = json.loads((args.artifact.parent / "candidate_identity.json").read_text())
    assert sha(args.artifact.read_bytes()) == identity["archive_sha256"]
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
    verified = {row["evidence_id"] for row in rows(proof_file.parent, proof_file.name)
                if row["status"] == "PROVEN_ABSENT"} if proof_file.exists() else set()
    nonsecondary = json.loads((history / "NON_SECONDARY_SLOT_PROOF_143.json").read_text())
    matrices = {}
    for scope_name in ("MELEE", "RANGED"):
        updated = []
        filename = f"{scope_name}_ALL_WEAPON_MATRIX_143.csv"
        for row in rows(history, filename):
            old = row["B17_status"]
            source = row["B17_evidence"]
            ref = source.removeprefix("direct_b17/")
            case = old_log_paths.get(ref)
            status = "NOT_VERIFIED"
            detail = row["detail"]
            evidence_link = ""
            if old.startswith("PASS") and case and current(case) == "PASS":
                status, evidence_link = old, "direct_b18/" + b[case]["stdout"]
            elif old == "NOT_APPLICABLE" and source.partition("#")[2] in verified:
                status, evidence_link = old, "ranged/NATIVE_BRANCH_SCOPE_143.csv#" + source.partition("#")[2]
            elif old == "NOT_APPLICABLE" and row["template"] == "missile_launcher" and nonsecondary:
                # The item source remains pinned. This proves only exclusion
                # from ordinary slot_secondary, never the Blitz lifecycle.
                status, evidence_link = old, "../NON_SECONDARY_SLOT_PROOF_143.json"
            elif scope_name == "RANGED" and old == "NOT_VERIFIED":
                result = ranged[row["template"], row["matrix_field"]]
                if result["status"] == "PASS":
                    status, evidence_link = "PASS_CONTROLLED_NATIVE_LUA", "ranged/" + result["evidence"]
                elif result["status"] == "NOT_APPLICABLE" and result["evidence"] in verified:
                    status, evidence_link = "NOT_APPLICABLE", "ranged/NATIVE_BRANCH_SCOPE_143.csv#" + result["evidence"]
                detail = result["detail"]
            updated.append(dict(template=row["template"], matrix_field=row["matrix_field"], B17_status=old,
                                status=status, evidence=evidence_link, detail=detail))
        write_rows(evidence / filename, updated)
        matrices[scope_name] = updated

    pending = json.loads((evidence / "PENDING_SCOPE_143.json").read_text())
    benchmarks, measurements, equal = benchmark_scores(evidence, suite_root)
    write_rows(evidence / "PERFORMANCE_143.csv", benchmarks)
    smm = rows(evidence / "supplemental", "SMM_STAGE_TEST_SUMMARY_143.csv")
    det = rows(evidence / "supplemental", "DETERMINISTIC_HARNESS_143.csv")
    for table in (smm, det):
        for row in table:
            verified_log(evidence / "supplemental" / row["evidence"], row["stdout_sha256"])
    d18 = [row for row in det if row["role"] == B18]
    s18 = [row for row in smm if row["role"] == B18]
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
        staff.append(dict(template=row["template"], scenario=row["scenario"], scenario_id=key[1], B17_status=row["status"],
                          status=current(key), detail=result.get("detail", "Matching native fixture pending"),
                          evidence="direct_b18/" + result["stdout"] if result else ""))
    write_rows(evidence / "STAFF_ADAPTIVE_CHARGE_143.csv", staff)

    def prior_cases(predicate):
        ids = [key for key, row in historical.items() if predicate(row)]
        return scope(len(ids), sum(current(key) == "PASS" for key in ids), "fresh cases")

    def matrix(name):
        observed = matrices[name]
        return scope(len(observed), sum(row["status"] != "NOT_VERIFIED" for row in observed), "resolved fields")

    camera = {key[1] for key in b if "full_native_camera_" in key[1]}
    all_camera = camera | set(pending["camera"])
    accepted_camera = {key[1] for key in b if "full_native_camera_" in key[1] and current(key) == "PASS"}
    comparable = sum(row["status"] == "PASS" for row in benchmarks)
    owner_names = {"melee_nearer_target_during_commitment", "melee_bounded_candidate_pool_keeps_exact_owner",
                   "ranged_full_native_camera_60_135"}
    gate = {
        "integrity_and_lua54": ("PASS", f"{install_count} installer manifest entries; {syntax}; verified ZIP bytes"),
        "actual_production_diff": ("PASS", f"{len(identity['production'])} functional files; exact installer source fingerprint"),
        "no_new_regression": scope(len(historic_pass), len(historic_pass) - len(lost), "previous PASS preserved", bool(lost)),
        "determinism": scope(len(d18), sum(row["status"] == "PASS" for row in d18), "determinism variants", any(row["status"] == "FAIL" for row in d18)),
        "melee_local_360": prior_cases(lambda row: row["scenario_id"].startswith("melee_azimuth_")),
        "ranged_local_360": prior_cases(lambda row: row["scenario_id"].startswith("ranged_sensor_azimuth_")),
        "complete_360_camera_native_handoff": scope(len(all_camera), len(accepted_camera), "camera cases"),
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
        "paired_existing_benchmarks": scope(len(benchmarks), comparable, f"comparable categories ({measurements} retained measurements)"),
    }
    staff_pass = sum(row["status"] == "PASS" for row in staff)
    waits = [key for key in b if key[1].endswith("_offensive_wait16")]
    wait_pass = sum(current(key) == "PASS" for key in waits)
    fg = b.get(("test_fg16.lua", "fg18_native_overhand_camera_cancel"), {})
    fg_routes = len(pending["fg"])
    # These scopes include additional requirements beyond the historical case
    # list. Presence of an old PASS round cannot resolve a missing required case.
    gate["all_executed_candidate_cases"] = ("PARTIAL" if fg.get("status") == "PASS" else "NOT RUN",
        f"{len(unresolved)} previous canonical cases still unresolved; {fg_routes} F/G route rows without full execution")
    gate["melee_competing_primary_admission"] = ("PARTIAL" if wait_pass else "NOT RUN",
        f"{wait_pass}/{len(waits)} offensive waits; complete per-template competing-primary lifecycle pending")
    gate["ranged_initial_primary_and_all_other_modes"] = ("PARTIAL" if staff_pass else "NOT RUN",
        f"{staff_pass}/{len(staff)} adaptive Staff cases; complete per-template manual fallback and commitment coverage pending")
    special = prior_cases(lambda row: row["scenario_id"].startswith(("guard_native_", "special_native_")))
    gate["guard_and_special_full_lifecycle"] = (
        "PARTIAL" if pending["finish"] or pending["dodge"] else special[0],
        special[1] + f"; {len(pending['finish'])} finish and {len(pending['dodge'])} dodge handoffs still outstanding")
    gate["all_requested_benchmarks"] = (
        "PARTIAL" if benchmarks else "NOT RUN",
        f"{comparable}/{len(benchmarks)} comparable categories; {equal} controlled equal-work measurements; full requested profiling pending")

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
                   fg_complete=0, fg_required=fg_routes, benchmark_measurements=measurements, benchmark_equivalent=comparable,
                   controlled_equal_work=equal, smm_pass=sum(row["status"] == "PASS" for row in s18),
                   smm_replays=sum(row["status"] == "PASS" and row["scenario_id"].startswith(("trace_", "party_trace_"))
                                   for row in s18), determinism_pass=sum(row["status"] == "PASS" for row in d18),
                   gate_pass=sum(row["status"] == "PASS" for row in offline), gate_required=len(offline),
                   previous_open=dict(collections.Counter(row["status"] for row in needed)),
                   release_approved=all(row["status"] == "PASS" for row in offline))
    write_json(evidence / "RUN_METADATA_143.json", summary)
    for name, paths in (("PRODUCTION_143.patch", ["install/mods/SmartAbilities", "install/mods/SmartAiming"]),
                        ("HARNESS_143.patch", ["validation/harness"])):
        patch = subprocess.check_output(["git", "-C", str(repo), "diff", PIN, "--", *paths])
        (evidence / name).write_bytes(patch)

    packaging = out / "validation-b18"
    shutil.copytree(evidence, packaging, ignore=shutil.ignore_patterns("*.zip", "artifacts"))
    shutil.copytree(suite_root / "harness", packaging / "harness", ignore=shutil.ignore_patterns("__pycache__"))
    for name in ("validate.py", "finalize_installer18.py", "package_validation18.py", "RUN_OFFLINE.md", "NON_SECONDARY_SLOT_PROOF_143.json"):
        shutil.copy2(suite_root / name, packaging)
    (packaging / "MANIFEST_SHA256.txt").write_text("".join(
        f"{sha(path.read_bytes())}  {name}\n" for name, path in sorted(files(packaging).items())
    ), encoding="utf-8")
    verify_manifest(packaging, "MANIFEST_SHA256.txt")
    archive = (args.deliveries or out) / (VALIDATION + ".zip")
    print(f"{archive} {archive_tree(packaging, archive)}")
    print(json.dumps({key: value for key, value in summary.items() if key not in {"unpreserved", "canonical_unresolved"}}, indent=2))


if __name__ == "__main__":
    main()
