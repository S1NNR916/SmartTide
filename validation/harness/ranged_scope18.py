"""Re-run the unresolved B17 ranges and keep execution and source proof distinct."""
import collections
import concurrent.futures

import run_offline as runner
from direct import Case, INTEGRATED, RESPONSIVE, SPECIALIZED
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


def run(required, out, jobs, *, meta, execute_case):
    if not required or len(set(required)) != len(required):
        raise ValueError("Empty or duplicate required ranged field")
    (out / "logs").mkdir(parents=True, exist_ok=True)
    cases = {key: execution_case(*key) for key in required}
    selected = sorted({case for case in cases.values() if case})
    with concurrent.futures.ThreadPoolExecutor(max_workers=jobs) as executor:
        results = dict(zip(selected, executor.map(lambda case: execute_case(Case(*case)), selected), strict=True))
    rows = []
    for (template, field), case in cases.items():
        result = results.get(case, {})
        status = result.get("status", "NOT_ATTEMPTED")
        detail = result.get("detail", "Matching controller/route fixture pending")
        if status == "NOT_APPLICABLE":
            status = "NOT_VERIFIED"
        if status == "PASS" and field == "ads" and "ads_observed=true" not in detail:
            status = "NOT_VERIFIED"
        if field in {"special", "charge_release"} and template.startswith("laspistol_") and status == "PASS" and "action=action_psyker_push" not in detail:
            status = "PARTIAL"
            detail += "; Psyker push and warp-charge settlement pending"
        rows.append(dict(**meta, template=template, field=field, suite=case[0] if case else "",
                         scenario_id=case[1] if case else "", status=status, detail=detail,
                         evidence=result.get("stdout", ""), raw_status=result.get("status", ""),
                         stdout_sha256=result.get("stdout_sha256", ""), stderr=result.get("stderr", ""),
                         stderr_sha256=result.get("stderr_sha256", "")))
    runner.csv_write(out / "RANGED_SCOPE_143.csv", rows, list(rows[0]))
    return collections.Counter(row["status"] for row in rows)
