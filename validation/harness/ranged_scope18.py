"""Re-run the unresolved B17 ranges and keep execution and source proof distinct."""
import argparse
import collections
import concurrent.futures
import csv
from pathlib import Path

import run_offline as runner
from release_gate143 import NativeBranchProofVerifier

SPECIALIZED = "native_projection/specialized/test_native_ranged143.lua"
RESPONSIVE = "test_native_ranged143.lua"
INTEGRATED = "test_production143.lua"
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
    if template.startswith("forcestaff_") and field == "trigger_disable":
        return SPECIALIZED, f"{template}__specialized_active_trigger_disable17"
    if template.startswith(("forcestaff_", "plasmagun_", "lasgun_p2_")):
        return None  # The responsive fixture cannot establish these controller branches.
    if template.startswith("laspistol_") and field == "charge_release":
        return None  # An ActionShoot experiment cannot exercise the weapon special charge.
    if field in ROUTES:
        return RESPONSIVE, f"{template}__responsive_{ROUTES[field]}"
    return None


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--inventory", required=True, type=Path)
    parser.add_argument("--root", required=True, type=Path)
    parser.add_argument("--native", required=True, type=Path)
    parser.add_argument("--native-archive", type=Path,
                        help="Optional original pinned archive for independent source-absence verification.")
    parser.add_argument("--launcher", required=True, type=Path)
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("--jobs", default=3, type=int)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=False)
    runner.LAUNCHER = args.launcher.resolve()
    with args.inventory.open(newline="") as stream:
        pending = [row for row in csv.DictReader(stream)
                   if row["scope"] == "RANGED" and row["resolved"] == "False"]
    required = [(row["template"], row["matrix_field"]) for row in pending]
    if not required or len(set(required)) != len(required):
        raise ValueError("Empty or duplicate required ranged field")
    cases = {key: execution_case(*key) for key in required}
    proofs = {}
    if args.native_archive:
        with NativeBranchProofVerifier(args.native_archive, runner.HERE, args.native, runner.LAUNCHER) as verifier:
            for template, field in required:
                try:
                    proof = verifier.proof(template, field)
                except ValueError:
                    # An incomplete graph is missing evidence. It can't prove absence.
                    continue
                if proof:
                    proofs[template, field] = proof["evidence_id"]
            verifier.export(args.out)
    logs = args.out / "logs"
    logs.mkdir()

    def execute(case):
        suite, scenario = case
        if suite == INTEGRATED:
            lua_args = [scenario]
            prefix = scenario + "|"
        else:
            lua_args = scenario.split("__", 1)
            prefix = "CONTROLLER|" + "|".join(lua_args) + "|"
        rc, stdout, stderr = runner.invoke(args.root.resolve(), args.native.resolve(),
                                           suite, *lua_args, extra={"SF_NATIVE_AUDIT": "1"})
        log = logs / (suite.replace("/", "_") + "__" + scenario + ".stdout.txt")
        log.write_text(stdout, encoding="utf-8")
        log.with_name(log.name.replace(".stdout.txt", ".stderr.txt")).write_text(stderr, encoding="utf-8")
        result = [line[len(prefix):].split("|", 1) for line in stdout.splitlines() if line.startswith(prefix)]
        if rc or len(result) != 1 or len(result[0]) != 2:
            return ("ERROR", f"returncode={rc}; markers={len(result)}", log.relative_to(args.out))
        status, detail = result[0]
        return status, detail, log.relative_to(args.out)

    selected = sorted({case for key, case in cases.items() if case and key not in proofs})
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.jobs) as executor:
        results = dict(zip(selected, executor.map(execute, selected), strict=True))
    rows = []
    for template, field in required:
        key = template, field
        case = cases[key]
        if key in proofs:
            status, detail, evidence = "NOT_APPLICABLE", "Verified pinned native graph", proofs[key]
        elif case:
            status, detail, evidence = results[case]
            if status == "NOT_APPLICABLE":
                status = "NOT_VERIFIED"
            # A missing ADS graph is not established by a fallback root.
            if status == "PASS" and field == "ads" and "ads_observed=true" not in detail:
                status = "NOT_VERIFIED"
        else:
            status, detail, evidence = "NOT_ATTEMPTED", "Matching controller/route fixture pending", ""
        rows.append(dict(template=template, field=field, suite=case[0] if case else "",
                         scenario_id=case[1] if case else "", status=status, detail=detail, evidence=evidence))
    runner.csv_write(args.out / "RANGED_SCOPE_143.csv", rows, list(rows[0]))
    print(dict(collections.Counter(row["status"] for row in rows)), flush=True)


if __name__ == "__main__":
    main()
