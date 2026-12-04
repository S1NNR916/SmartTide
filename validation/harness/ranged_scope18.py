"""Re-run the unresolved B17 ranges and keep execution and source proof distinct."""
import collections
import concurrent.futures
import csv

import run_offline as runner
from release_gate143 import NativeBranchProofVerifier
from direct import Case, INTEGRATED, RESPONSIVE, SPECIALIZED, execute
from paired_b18 import identity, metadata
ROUTES = {
    "native_auto": "matrix_native_auto", "native_single": "matrix_native_single",
    "native_burst": "matrix_native_burst", "ads": "ads_root",
    "mode_transition": "mode_transition", "special": "special_lifecycle",
    "resource_depletion": "resource_depletion", "reload": "reload_lifecycle",
    "hard_override": "hard_override", "native_ray_lost": "active_ray_lost",
    "empty_ammo": "empty_ammo", "native_generation": "native_generation",
    "trigger_disable": "active_trigger_disable",
}


def execution_case(template, field):
    if field in {"target_switch", "side_rear"}:
        return INTEGRATED, f"native_matrix_ranged_{template}_{field}"
    if field == "special" and template in {"autogun_p3_m2", "shotpistol_shield_p1_m1"}:
        return RESPONSIVE, f"{template}__responsive_special_hold_sweep"
    if field == "special" and template == "galvanic_rifle_p1_m1":
        return RESPONSIVE, f"{template}__responsive_special_sweep"
    if (template, field) == ("shotpistol_shield_p1_m1", "ads"):
        return RESPONSIVE, f"{template}__responsive_mode_transition"
    if template.startswith("forcestaff_") and field == "special":
        return RESPONSIVE, f"{template}__responsive_special_hold_sweep"
    if template.startswith("forcestaff_") and field == "trigger_disable":
        return SPECIALIZED, f"{template}__specialized_active_trigger_disable17"
    if template.startswith("forcestaff_") and field == "resource_depletion":
        return SPECIALIZED, f"{template}__specialized_adaptive_resource_depletion"
    if template.startswith("forcestaff_") and field in {"hard_override", "native_generation"}:
        return SPECIALIZED, f"{template}__specialized_adaptive_native_generation"
    if template.startswith("forcestaff_") and field == "mode_transition" or (template, field) == ("forcestaff_p2_m1", "native_single"):
        return SPECIALIZED, f"{template}__specialized_adaptive_mode_transition"
    if template.startswith("plasmagun_"):
        plasma_routes = {"reload": "reload_lifecycle", "special": "vent_lifecycle",
                         "empty_ammo": "empty_ammo", "resource_depletion": "resource_depletion",
                         "native_ray_lost": "active_ray_lost", "trigger_disable": "active_trigger_disable",
                         "hard_override": "hard_override", "native_single": "root",
                         "mode_transition": "mode_transition"}
        if field in plasma_routes:
            return SPECIALIZED, f"{template}__specialized_{plasma_routes[field]}"
    if template.startswith("lasgun_p2_"):
        if field == "reload":
            return RESPONSIVE, f"{template}__responsive_reload_lifecycle"
        if field == "special":
            return RESPONSIVE, f"{template}__responsive_special_hold_sweep"
        if field == "native_single":
            return RESPONSIVE, f"{template}__charge_root"
        charge_routes = {"empty_ammo": "empty_ammo", "resource_depletion": "resource_depletion",
                         "trigger_disable": "active_trigger_disable", "native_ray_lost": "active_ray_lost",
                         "mode_transition": "mode_transition", "hard_override": "hard_override"}
        if field in charge_routes:
            return RESPONSIVE, f"{template}__charge_{charge_routes[field]}"
    if template.startswith(("forcestaff_", "plasmagun_", "lasgun_p2_")):
        return None  # The responsive fixture cannot establish these controller branches.
    if template.startswith("laspistol_") and field == "charge_release":
        return RESPONSIVE, f"{template}__responsive_special_lifecycle"
    if field in ROUTES:
        return RESPONSIVE, f"{template}__responsive_{ROUTES[field]}"
    return None


def inventory(path):
    with path.open(newline="") as stream:
        return [(row["template"], row["matrix_field"]) for row in csv.DictReader(stream)
                if row["scope"] == "RANGED" and row["resolved"] == "False"]


def run(required, root, native, out, jobs, *, repo, native_ref, prior_proofs=None, verify_proofs=True,
        harness_sha256=None, execute_case=None):
    if not required or len(set(required)) != len(required):
        raise ValueError("Empty or duplicate required ranged field")
    (out / "logs").mkdir(parents=True, exist_ok=execute_case is not None)
    cases = {key: execution_case(*key) for key in required}
    run_meta = metadata(root, harness_sha256 or identity(), strict=False)
    proofs = {}
    proof_rows = []
    if verify_proofs:
        with NativeBranchProofVerifier(None, runner.HERE, native, runner.LAUNCHER,
                                       repo=repo, native_ref=native_ref) as verifier:
            prior = (prior_proofs or {}).values()
            for item in prior:
                verifier.verify(item, item["template"], item["matrix_field"])
                proof_rows.append(dict(template=item["template"], field=item["matrix_field"],
                                       evidence_id=item["evidence_id"], status="PROVEN_ABSENT",
                                       detail=item["proof_reason"]))
            for template, field in required:
                try:
                    proof = verifier.proof(template, field)
                except ValueError:
                    # An incomplete graph is missing evidence. It can't prove absence.
                    continue
                if proof:
                    proofs[template, field] = proof["evidence_id"]
                    proof_rows.append(dict(template=template, field=field, evidence_id=proof["evidence_id"],
                                           status="PROVEN_ABSENT", detail=proof["proof_reason"]))
            verifier.export(out)
    if proof_rows:
        runner.csv_write(out / "NATIVE_BRANCH_SCOPE_143.csv", proof_rows, list(proof_rows[0]))

    def run_case(case):
        selected_case = Case(*case)
        if execute_case is not None:
            return execute_case(selected_case)
        return execute(root, native, selected_case, out, run_meta)

    selected = sorted({case for key, case in cases.items() if case and key not in proofs})
    with concurrent.futures.ThreadPoolExecutor(max_workers=jobs) as executor:
        results = dict(zip(selected, executor.map(run_case, selected), strict=True))
    rows = []
    for template, field in required:
        key = template, field
        case = cases[key]
        if key in proofs:
            status, detail, evidence = "NOT_APPLICABLE", "Verified pinned native graph", proofs[key]
        elif case:
            result = results[case]
            status, detail, evidence = result["status"], result["detail"], result["stdout"]
            if status == "NOT_APPLICABLE":
                status = "NOT_VERIFIED"
            # A missing ADS graph is not established by a fallback root.
            if status == "PASS" and field == "ads" and "ads_observed=true" not in detail:
                status = "NOT_VERIFIED"
            if field in {"special", "charge_release"} and template.startswith("laspistol_") and status == "PASS" and "action=action_psyker_push" not in detail:
                status = "PARTIAL"
                detail += "; Psyker push and warp-charge settlement pending"
        else:
            status, detail, evidence = "NOT_ATTEMPTED", "Matching controller/route fixture pending", ""
        raw = results.get(case, {}) if key not in proofs else {}
        rows.append(dict(**run_meta, template=template, field=field, suite=case[0] if case else "",
                         scenario_id=case[1] if case else "", status=status, detail=detail, evidence=evidence,
                         raw_status=raw.get("status", ""), stdout_sha256=raw.get("stdout_sha256", ""),
                         stderr=raw.get("stderr", ""), stderr_sha256=raw.get("stderr_sha256", "")))
    runner.csv_write(out / "RANGED_SCOPE_143.csv", rows, list(rows[0]))
    counts = collections.Counter(row["status"] for row in rows)
    print(dict(counts), flush=True)
    return counts
