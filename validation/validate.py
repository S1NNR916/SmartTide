"""Canonical offline validation entry point for Smart Family."""
import argparse
from contextlib import ExitStack
from fnmatch import fnmatchcase
import io
import json
from pathlib import Path
import subprocess
import shutil
import sys
import tarfile
import tempfile

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
REPO = HERE.parent
sys.path.insert(0, str(HERE / "harness"))

import direct
import paired_b18 as paired
import ranged_scope18 as ranged
import run_offline as runner
from final_acceptance18 import compile_luajit, required_witnesses, witness_rows
from finalize_installer18 import PIN, sha, source_inventory, write_json

# Include the actual feature boundary when selecting focused dependency regression.
CHANGED_SCOPES = (
    ("SmartAbilities", ("fg", "ability", "guard_native")),
    ("SmartAiming", ("responsive_initial_conflict", "responsive_physical_fallback_after_settle", "specialized_adaptive", "full_native_camera_native_generation")),
    ("SmartMelee", ("offensive_wait", "common_target_owner", "melee_full_native_camera_native_generation")),
    ("SmartCombatCore", ("offensive_wait", "primary_conflict", "native_generation", "guard_native")),
    ("SmartDefense", ("guard_native", "defense_owner", "dodge_owner")),
)
# Representative dependent scenarios for shared harness changes. This keeps
# DEVELOPMENT regression focused while exercising the changed boundary.
HARNESS_SCOPES = (
    ("test_fg16.lua", "fg18_*"),
    ("test_native_ranged143.lua", "autogun_p1_m1__responsive_initial_conflict"),
    ("test_native_ranged143.lua", "lasgun_p2_m1__charge_release_conflict"),
    ("test_native_ranged143.lua", "*__responsive_physical_fallback_after_settle"),
    ("native_projection/specialized/test_native_ranged143.lua", "forcestaff_p3_m1__specialized_adaptive_repeated_cycles"),
    ("native_projection/specialized/test_native_ranged143.lua", "forcestaff_p2_m1__specialized_adaptive_native_rejection"),
    ("camera_generation18.lua", "*_full_native_camera_native_generation"),
    ("staff_override18.lua", "*__specialized_adaptive_manual_override"),
    ("staff_equipment18.lua", "*__specialized_adaptive_manual_override"),
    ("test_production143.lua", "ranged_controller_confirmed_auto_primary_conflict"),
    ("test_production143.lua", "melee_full_native_camera_defense_owner"),
    ("test_production143.lua", "melee_full_native_camera_weapon_switch"),
    ("test143.lua", "native_matrix_melee_combataxe_p1_m3_offensive_wait16"),
    ("test141.lua", "same_unit_new_attack_reservation"),
)
HARNESS_COMMON = {
    "direct.py", "run_offline.py", "native_bootstrap.lua", "input_handler_settings.lua",
    "lua_runner.c", "native_template_registry.lua", "native_inventory.py", "ranged_scope18.py",
    "release_gate143.py", "paired_b18.py", "lua54.py", "B16_EXPECTED_CASES_143.json",
}

SMOKE = (
    ("test_fg16.lua", "fg16_previous_weapon_cancel"),
    ("test_fg16.lua", "fg18_native_overhand_camera_cancel"),
    ("test_production143.lua", "ranged_controller_confirmed_auto_primary_conflict"),
    ("test143.lua", "native_handler_reinitialization"),
)


def arguments(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--mode", choices=("smoke", "targeted", "regression", "matrix", "benchmark", "full"))
    parser.add_argument("--scenario", action="append", default=[], help="Scenario identifier or glob. Repeat for alternatives.")
    parser.add_argument("--suite", action="append", default=[], help="Fixture path relative to the canonical harness.")
    parser.add_argument("--template", action="append", default=[], help="Exact native template identifier.")
    parser.add_argument("--mechanism", action="append", default=[], help="Mechanism in a case identity or exact ranged matrix field.")
    parser.add_argument("--matrix", choices=("ranged", "melee"), default="ranged")
    parser.add_argument("--candidate", type=Path, default=REPO / "install")
    parser.add_argument("--baseline", type=Path, help="Pre-extracted direct-parent production root.")
    parser.add_argument("--baseline-ref", default=PIN, help="Git ref for the direct parent.")
    parser.add_argument("--native", type=Path, default=REPO / "native_source/Darktide-Source-Code-1.14.1")
    parser.add_argument("--launcher", type=Path, help="Existing Lua 5.4 harness launcher.")
    parser.add_argument("--luajit", type=Path, help="Actual LuaJIT executable for full-mode compilation.")
    parser.add_argument("--native-witnesses", type=Path, help="Native runtime and quality evidence for the exact full-mode candidate.")
    parser.add_argument("--out", type=Path)
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--iterations", type=int, help="Iterations per eligible benchmark.")
    parser.add_argument("--rounds", type=int, default=1, help="Paired rounds for focused benchmarks.")
    parser.add_argument("--list", action="store_true", help="Show selected registered cases without executing.")
    parser.add_argument("--authorize-validation", action="store_true", help="Enable the explicitly authorized focused mode.")
    parser.add_argument("--authorize-final-validation", action="store_true", help="Enable explicitly authorized full validation.")
    argv = sys.argv[1:] if argv is None else argv
    if not argv:
        parser.print_help()
        return None
    args = parser.parse_args(argv)
    if not args.list:
        if args.mode is None:
            parser.error("Choose an explicit --mode or use --list for read-only inspection")
        if args.mode == "full":
            if not args.authorize_final_validation:
                parser.error("Full validation requires explicit --authorize-final-validation")
        elif not args.authorize_validation:
            parser.error(f"{args.mode} requires explicit --authorize-validation")
    if args.jobs < 1 or args.rounds < 1 or (args.iterations is not None and args.iterations < 1):
        parser.error("Use positive jobs, iterations and rounds")
    if args.mode == "full" and (has_filters(args) or args.iterations is not None or args.rounds != 1):
        parser.error("Full validation uses the required inventory and fixed benchmark protocol")
    if args.mode != "full" and (args.luajit or args.native_witnesses):
        parser.error("--luajit and --native-witnesses are full-mode options")
    if not args.list and args.mode in {"targeted", "matrix", "benchmark"} and not has_filters(args):
        parser.error(f"{args.mode} requires a scenario, suite, template or mechanism filter")
    return args


def has_filters(args):
    return args.scenario or args.suite or args.template or args.mechanism


def matching(args, suite, scenario, *, field=None, template=None):
    if args.suite and not any(fnmatchcase(suite, value) for value in args.suite):
        return False
    if args.scenario and not any(fnmatchcase(scenario, value) for value in args.scenario):
        return False
    if args.template and not any(
        name == template if template is not None else
        scenario == name or scenario.startswith(name + "__") or f"_{name}_" in scenario
        for name in args.template
    ):
        return False
    return not args.mechanism or any(value == field or value in scenario for value in args.mechanism)


def changed_scopes(baseline_ref):
    changed = subprocess.check_output(
        ["git", "-C", str(REPO), "diff", "--name-only", baseline_ref, "--", "install", "validation/harness", "validation/validate.py"],
        text=True,
    ).splitlines()
    untracked = subprocess.check_output(
        ["git", "-C", str(REPO), "ls-files", "--others", "--exclude-standard", "--",
         "install", "validation/harness", "validation/validate.py"], text=True,
    ).splitlines()
    paths = changed + untracked
    production = {pattern for path in paths for name, patterns in CHANGED_SCOPES
                  if f"/{name}/" in path for pattern in patterns}
    harness = {path.removeprefix("validation/harness/") for path in paths if path.startswith("validation/harness/")}
    dependent = {(suite, case) for suite, case in HARNESS_SCOPES if suite in harness}
    if "real_planner_fixture.lua" in harness or "test143.lua" in harness:
        dependent.update((suite, case) for suite, case in HARNESS_SCOPES if suite == "camera_generation18.lua")
        dependent.update((suite, case) for suite, case in HARNESS_SCOPES if case.startswith("melee_full_native_camera_"))
    if "test_native_ranged143.lua" in harness or "test_production143.lua" in harness:
        dependent.add(("camera_generation18.lua", "ranged_full_native_camera_native_generation"))
    if "test_native_ranged143.lua" in harness:
        dependent.add(("test_fg16.lua", "fg18_full_zealot_grenade_ability_zealot_throwing_knives"))
    if "native_projection/specialized/test_native_ranged143.lua" in harness:
        dependent.update((suite, case) for suite, case in HARNESS_SCOPES if suite == "staff_override18.lua")
    if HARNESS_COMMON & harness or "validation/validate.py" in paths:
        dependent.update(SMOKE)
        dependent.update((suite, case) for suite, case in HARNESS_SCOPES if suite in {
            "test_native_ranged143.lua", "camera_generation18.lua", "native_projection/specialized/test_native_ranged143.lua"
        })
    # Explicit selection is required for otherwise unclassified fixture changes.
    unclassified = harness - HARNESS_COMMON - {suite for suite, _ in HARNESS_SCOPES} - {"real_planner_fixture.lua"}
    if unclassified:
        raise ValueError(f"Select the dependent cases for changed harness files: {', '.join(sorted(unclassified))}")
    return production, dependent


def select(args, cases):
    if args.mode == "smoke":
        by_key = {case.key: case for case in cases}
        cases = [by_key[key] for key in SMOKE]
    if args.mode == "regression" and not has_filters(args):
        patterns, dependent = changed_scopes(args.baseline_ref)
        if not patterns and not dependent:
            raise ValueError("No matching production or harness diff. Select dependent cases explicitly.")
        return [case for case in cases if any(p in case.scenario for p in patterns)
                or any(case.suite == suite and fnmatchcase(case.scenario, pattern) for suite, pattern in dependent)]
    if args.mode == "matrix" and args.matrix == "melee":
        cases = [case for case in cases if case.scenario.startswith("native_matrix_melee_")]
    selection = [case for case in cases if matching(args, case.suite, case.scenario)]
    if not args.list and args.mode != "smoke" and selection and len(selection) == len(cases):
        raise ValueError("Select a focused subset. Complete execution requires authorized full mode.")
    return selection


def archived(ref, paths, destination):
    destination.mkdir(parents=True, exist_ok=True)
    data = subprocess.check_output(["git", "-C", str(REPO), "archive", ref, "--", *paths])
    with tarfile.open(fileobj=io.BytesIO(data), mode="r:") as archive:
        archive.extractall(destination, filter="data")


def launcher(temp, supplied):
    if supplied:
        return supplied.resolve(strict=True)
    binary = temp / "lua_runner"
    subprocess.run(["cc", "-O2", str(runner.HERE / "lua_runner.c"),
                    "-Wl,-l:liblua5.4.so.0", "-o", str(binary)], check=True)
    return binary


def syntax(root, output):
    result = subprocess.run([sys.executable, str(runner.HERE / "lua54.py"), "compile", str(root)],
                            capture_output=True, text=True)
    output.write_text(result.stdout + result.stderr, encoding="utf-8")
    print(result.stdout.strip())
    if result.returncode:
        raise RuntimeError(f"Lua syntax check failed. See {output}")


def run_full(args, baseline, candidate, native, temp, out):
    if args.baseline_ref != PIN:
        raise ValueError("The B18 acceptance reports require the pinned B17 direct parent")
    isolated = temp / "candidate/install"
    shutil.copytree(candidate, isolated)
    manifest = runner.install_manifest_path(candidate)
    if not manifest.is_relative_to(candidate) and manifest.is_file():
        target = isolated.parent / runner.EXTERNAL_INSTALL_MANIFEST
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(manifest, target)
    subprocess.run([sys.executable, str(HERE / "finalize_installer18.py"), "--baseline", str(baseline),
                    "--candidate", str(isolated), "--out", str(out), "--prepare-only"], check=True)
    history = temp / "historical"
    archived(PIN, ["validation/direct_b17/TEST_SUMMARY_143.csv"], history)
    archived(PIN, [f"validation/{name}" for name in (
        "TEST_SUMMARY_143.csv", "MELEE_ALL_WEAPON_MATRIX_143.csv", "RANGED_ALL_WEAPON_MATRIX_143.csv",
        "STAFF_ADAPTIVE_CHARGE_143.csv", "NON_SECONDARY_SLOT_PROOF_143.json", "RELEASE_GATE_143.csv",
        "SMM_STAGE_TEST_SUMMARY_143.csv",
    )], history)
    scope = out / "CURRENT_SCOPE_143.json"
    shutil.copy2(HERE / scope.name, scope)
    witnesses = required_witnesses(scope, history / "validation/MELEE_ALL_WEAPON_MATRIX_143.csv")
    manifest = args.native_witnesses.resolve(strict=True) if args.native_witnesses else None
    install = dict(zip(paired.ROLES, (baseline, isolated), strict=True))
    fingerprint = paired.identity()
    meta = {role: paired.metadata(root, fingerprint) for role, root in install.items()}
    candidate_meta = meta[paired.ROLES[1]]
    jit_log = out / "luajit_compile.log"
    results = {"luajit": dict(status=compile_luajit(isolated, args.luajit, jit_log),
                               path=jit_log.name, sha256=sha(jit_log.read_bytes()))}
    stage_report = out / "FINAL_ACCEPTANCE_143.json"
    if results["luajit"]["status"] != "PASS":
        results.update({case: {"status": "NOT_ATTEMPTED", "group": group, "blocked_by": "luajit"}
                        for group, cases in witnesses.items() for case in cases})
        write_json(stage_report, {**candidate_meta, "cases": results})
        print(f"Full-mode prerequisites unresolved. See {jit_log}", flush=True)
        return 1
    results.update(witness_rows(witnesses, ("dmf", "runtime", "memory"), manifest, candidate_meta,
                                out / "native_witnesses"))
    write_json(stage_report, {**candidate_meta, "cases": results})
    runner.LAUNCHER = launcher(temp, args.launcher)
    syntax(isolated, out / "syntax.log")
    for name in ("EXTRA_INVENTORY_143.json", "PENDING_SCOPE_143.json"):
        shutil.copy2(HERE / "evidence_b18" / name, out / name)
    for dirname, (role, root) in zip(("direct_b17", "direct_b18"), install.items(), strict=True):
        direct.run(root, native, out / dirname, role, direct.inventory(HERE), fingerprint, args.jobs)
    required = ranged.inventory(HERE / "REMAINING_MATRIX_SCOPE_143.csv")
    proofs = json.loads((HERE / "proof17/NATIVE_BRANCH_ABSENCE_143.json").read_text())
    ranged.run(required, isolated, native, out / "ranged", args.jobs, repo=REPO, native_ref=PIN, prior_proofs=proofs)
    results.update(witness_rows(witnesses, ("melee_quality", "defense_offense", "manual_melee", "decision_quality", "veteran_accuracy"),
                                manifest, candidate_meta, out / "native_witnesses"))
    write_json(stage_report, {**candidate_meta, "cases": results})
    paired.benchmark(install, native, meta, out / "benchmarks", 140)
    (out / "supplemental").mkdir()
    paired.supplemental(install, native, meta, out / "supplemental", args.jobs)
    subprocess.run([sys.executable, str(runner.HERE / "run_hot_path_profile143.py"),
                    "--install-root", str(isolated), "--native-root", str(native),
                    "--launcher", str(runner.LAUNCHER), "--out", str(out / "profile")], check=True)

    return subprocess.run([sys.executable, str(HERE / "package_validation18.py"),
                    "--history", str(history / "validation"), "--candidate", str(isolated),
                    "--native", str(native), "--evidence", str(out), "--out", str(temp / "packaging"),
                    "--deliveries", str(out / "artifacts")]).returncode


def main(argv=None):
    args = arguments(argv)
    if args is None:
        return 0
    cases = fields = bench = None
    if args.mode == "benchmark":
        catalog = json.loads((runner.HERE / "benchmark_inventory143.json").read_text())["categories"]
        bench = [(r["suite"], r["scenario_id"]) for r in catalog if matching(args, r["suite"], r["scenario_id"])]
        if not bench:
            raise ValueError("No matching benchmark categories")
        if not args.list and len(bench) == len(catalog):
            raise ValueError("Select a focused benchmark subset")
    elif args.mode == "matrix" and args.matrix == "ranged":
        fields = []
        required = ranged.inventory(HERE / "REMAINING_MATRIX_SCOPE_143.csv")
        for template, field in required:
            case = ranged.execution_case(template, field)
            suite, scenario = case or ("", f"{template}__{field}")
            if matching(args, suite, scenario, field=field, template=template):
                fields.append((template, field))
        if not fields:
            raise ValueError("No matching ranged matrix fields")
        if not args.list and len(fields) == len(required):
            raise ValueError("Select a focused ranged matrix subset")
    else:
        cases = direct.inventory(HERE)
        if args.mode != "full":
            cases = select(args, cases)
        if not cases:
            raise ValueError("No matching registered cases")
    if args.list:
        for suite, scenario in fields or bench or [case.key for case in cases]:
            print(f"{suite}\t{scenario}")
        return 0

    candidate, native = args.candidate.resolve(strict=True), args.native.resolve(strict=True)
    with ExitStack() as stack:
        temp = Path(stack.enter_context(tempfile.TemporaryDirectory(prefix="smartfamily-validation-")))
        default_out = REPO / ".local/validation"
        if args.out:
            out = args.out.resolve()
            out.mkdir(parents=True, exist_ok=False)
        else:
            default_out.mkdir(parents=True, exist_ok=True)
            out = Path(tempfile.mkdtemp(prefix=args.mode + "-", dir=default_out))
        print(f"Evidence directory: {out}", flush=True)
        baseline = None
        if args.mode in {"full", "regression", "benchmark"} or args.baseline:
            if args.baseline:
                baseline = args.baseline.resolve(strict=True)
            else:
                paths = ["install"]
                manifest = runner.EXTERNAL_INSTALL_MANIFEST.as_posix()
                if subprocess.check_output(["git", "-C", str(REPO), "ls-tree", "-r", "--name-only",
                                            args.baseline_ref, "--", manifest]).strip():
                    paths.append(manifest)
                archived(args.baseline_ref, paths, temp / "baseline")
                baseline = temp / "baseline/install"
            if baseline == candidate:
                raise ValueError("Baseline and candidate must use separate production roots")
        if args.mode == "full":
            return run_full(args, baseline, candidate, native, temp, out)
        runner.LAUNCHER = launcher(temp, args.launcher)
        if args.mode == "smoke":
            syntax(candidate, out / "syntax.log")
        if fields:
            counts = ranged.run(fields, candidate, native, out, args.jobs, repo=REPO, native_ref=PIN)
            return int(any(status not in {"PASS", "NOT_APPLICABLE"} for status in counts))
        fingerprint = paired.identity()
        if bench:
            install = dict(zip(paired.ROLES, (baseline, candidate), strict=True))
            meta = {role: paired.metadata(root, fingerprint, strict=(role == paired.ROLES[0]))
                    for role, root in install.items()}
            statuses = paired.benchmark(install, native, meta, out, args.iterations or 20,
                                        selected=bench, rounds=args.rounds, equal_work=False)
            return int(any(status != "PASS" for status in statuses))
        if baseline:
            direct.run(baseline, native, out / "baseline", paired.ROLES[0], cases, fingerprint, args.jobs,
                       source_sha256=sha(source_inventory(baseline).encode()))
        location = out / "candidate" if baseline else out
        counts = direct.run(candidate, native, location, paired.ROLES[1], cases, fingerprint, args.jobs,
                            source_sha256=sha(source_inventory(candidate).encode()))
        return int(any(status not in {"PASS", "NOT_APPLICABLE"} for status in counts))


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (ValueError, RuntimeError) as error:
        raise SystemExit(str(error))
