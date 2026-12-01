"""Measure or reproduce B17/B18 from explicit, isolated repository trees."""
import argparse
import collections
import concurrent.futures
import json
from pathlib import Path
import re
import uuid

import run_offline as runner

ROLES = ("CURRENT_143_B17", "CANDIDATE_143_B18")


def save_logs(output, stem, stdout, stderr):
    log = output / (stem + ".stdout.txt")
    log.write_text(stdout, encoding="utf-8")
    (output / (stem + ".stderr.txt")).write_text(stderr, encoding="utf-8")
    return log


def metadata(root, fingerprint):
    version = json.loads((root / "MODPACK_VERSION.json").read_text())
    runner.verify_install(root, version["build"], version["source_sha256"])
    return dict(build=version["build"], source_sha256=version["source_sha256"], harness_sha256=fingerprint)


def identity():
    files = sorted(path.relative_to(runner.HERE).as_posix()
                   for path in runner.HERE.rglob("*") if path.suffix in {".lua", ".py", ".json", ".c"})
    return runner.sha(runner.manifest(runner.HERE, files).encode())


def supplemental(install, native, meta, output, jobs):
    tasks = []
    smm = []
    for role, root in install.items():
        directory = output / meta[role]["build"]
        directory.mkdir()
        rc, stdout, stderr = runner.invoke(root, native, "test_smm143.lua",
                                           str(runner.HERE / "smm_trace143.lua"), timeout=120)
        log = save_logs(directory, "smm", stdout, stderr)
        for line in stdout.splitlines():
            if line.startswith("SMM_TEST|"):
                _, case, status, detail = line.split("|", 3)
                smm.append(dict(role=role, **meta[role], scenario_id=case, status="ERROR" if rc else status,
                                detail=detail, returncode=rc, evidence=log.relative_to(output).as_posix(),
                                stdout_sha256=runner.sha(log.read_bytes())))
        if not any(row["role"] == role for row in smm):
            raise RuntimeError(f"No SmartMatchmaking results for {role}")
        cases = [case for case, kind in runner.list_cases(root, native, "test143.lua", 120) if kind == "TEST"]
        others = [case for case in cases if case != runner.LONG]
        variants = [
            ("isolated_1", (runner.LONG,), False),
            ("isolated_2", (runner.LONG,), False),
            ("isolated_trace", (runner.LONG,), True),
            ("long_first", ("__order__", runner.LONG, runner.RANGED), False),
            ("after_ranged", ("__order__", runner.RANGED, runner.LONG), False),
            ("after_all", ("__order__", *others, runner.LONG), False),
            ("reversed", ("__order__", *reversed(cases)), False),
        ]
        tasks.extend((role, root, directory, variant) for variant in variants)
    runner.csv_write(output / "SMM_STAGE_TEST_SUMMARY_143.csv", smm, list(smm[0]))

    def run(task):
        role, root, directory, (name, args, trace) = task
        env = {"SF_FRAME_LEDGER": "1", "COMBO_CSV": "1"}
        if trace:
            env.update(PLAN_TRACE="1", TRACE141="1")
        rc, stdout, stderr = runner.invoke(root, native, "test143.lua", *args, timeout=600, extra=env)
        log = save_logs(directory, name, stdout, stderr)
        segment = stdout
        if args[0] == "__order__":
            marker = "CASE_BEGIN|" + runner.LONG + "\n"
            end = "CASE_END|" + runner.LONG
            segment = stdout.partition(marker)[2].partition(end)[0]
        status, detail = runner.extract_result(segment, runner.LONG)
        ledger = runner.ledger(segment)
        return dict(role=role, **meta[role], scenario_id=runner.LONG, variant=name, status=status,
                    frames=ledger.count("FRAME_LEDGER,"), transitions=ledger.count("TRANSITION,"),
                    ledger_sha256=runner.sha(ledger.encode()), detail=detail, returncode=rc,
                    evidence=log.relative_to(output).as_posix(), stdout_sha256=runner.sha(log.read_bytes()))

    with concurrent.futures.ThreadPoolExecutor(max_workers=jobs) as pool:
        rows = list(pool.map(run, tasks))
    for role in install:
        subset = [row for row in rows if row["role"] == role]
        keys = ("frames", "transitions", "ledger_sha256", "detail")
        ordinary = tuple(subset[0][key] for key in keys)
        for row in subset:
            if row["returncode"] or row["status"] != "PASS" or row["frames"] != 750 or tuple(row[k] for k in keys) != ordinary:
                row["status"] = "FAIL"
        print(role, "determinism", dict(collections.Counter(row["status"] for row in subset)), flush=True)
    runner.csv_write(output / "DETERMINISTIC_HARNESS_143.csv", rows, list(rows[0]))


def benchmark(install, native, meta, output, iterations):
    inventory = json.loads((runner.HERE / "benchmark_inventory143.json").read_text())["categories"]
    keys = [(row["suite"], row["scenario_id"]) for row in inventory]
    if len(set(keys)) != len(keys) or not keys:
        raise ValueError("Empty or duplicate benchmark category")
    declared = set(keys)
    listed = {(suite, case) for suite in runner.SUITES
              for case, kind in runner.list_cases(install[ROLES[0]], native, suite, 60) if kind == "BENCH"}
    direct = {pair for pair in declared if pair[0] in runner.SUITES}
    if not direct <= listed:
        raise ValueError(f"Unregistered direct categories: {direct - listed}")
    equal_cases = ("bench_full_build_plan", "bench_full_special_build_plan",
                   "bench_full_update_plan", "bench_native_decision_plan")
    for mode, categories in (("direct", keys), ("equal_work", [("benchmark_scopes143.lua", x) for x in equal_cases])):
        rows = []
        for pair in range(1, 6):
            rid = uuid.uuid4().hex
            logdir = output / mode / f"round_{pair:02d}"
            logdir.mkdir(parents=True)
            order = ROLES if pair % 2 else tuple(reversed(ROLES))
            for suite, case in categories:
                for role in order:
                    args = (case,) if mode == "direct" else ("__equal_work__", case)
                    rc, stdout, stderr = runner.invoke(install[role], native, suite, *args, timeout=90,
                                                       extra={"BENCH_ITERATIONS": str(iterations)})
                    log = save_logs(logdir, f"{role}__{suite[:-4]}__{case}", stdout, stderr)
                    status, detail = runner.extract_result(stdout, case)
                    marker = [line for line in stdout.splitlines() if line.startswith(f"CONTROLLED_EQUAL_WORK|{case}|")]
                    if rc or (mode == "equal_work" and len(marker) != 1):
                        status = "ERROR"
                    metrics = dict(re.findall(r"(\w+)=([\d.]+)", detail))
                    rows.append(dict(role=role, **meta[role], pair=pair, run_id=rid, suite=suite,
                                     scenario_id=case, status=status, returncode=rc,
                                     attempted=metrics.get("iterations", ""), verified=metrics.get("verified", ""),
                                     cpu_s=metrics.get("cpu_s", ""), budget_stops=metrics.get("budget_stops", ""),
                                     native_helpers=metrics.get("native_helpers", ""), cache_reuse=metrics.get("cache_reuse", ""),
                                     clock_mode=marker[0] if marker else mode, detail=detail,
                                     evidence=log.relative_to(output).as_posix(), stdout_sha256=runner.sha(log.read_bytes())))
            print(mode, pair, len(rows), flush=True)
        runner.csv_write(output / ("DIRECT_BENCHMARK_MEASUREMENTS_143.csv" if mode == "direct" else "CONTROLLED_EQUAL_WORK_143.csv"),
                         rows, list(rows[0]))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("supplemental", "benchmark"))
    for name in ("baseline", "candidate", "native", "launcher", "out"):
        parser.add_argument("--" + name, required=True, type=Path)
    parser.add_argument("--iterations", default=140, type=int)
    parser.add_argument("--jobs", default=2, type=int)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=False)
    runner.LAUNCHER = args.launcher.resolve()
    install = dict(zip(ROLES, (args.baseline.resolve(), args.candidate.resolve()), strict=True))
    fingerprint = identity()
    meta = {role: metadata(root, fingerprint) for role, root in install.items()}
    if args.mode == "supplemental":
        supplemental(install, args.native.resolve(), meta, args.out, args.jobs)
    else:
        benchmark(install, args.native.resolve(), meta, args.out, args.iterations)


if __name__ == "__main__":
    main()
