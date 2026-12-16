"""Profile existing B18 production paths separately from uninstrumented timing."""
import argparse
import csv
import hashlib
import os
from pathlib import Path
import re
import subprocess


HOT_CASES = (
    "bench_full_update_plan", "bench_full_build_plan", "bench_full_special_build_plan",
    "bench_native_decision_plan", "bench_positive_plan_cache", "bench_no_plan_cache",
    "bench_optional_special_comparison", "bench_existing_commitment", "bench_guard_active",
    "bench_guard_terminal",
)
SCOPED_CASES = {
    "reservation": "bench_reservation",
    "fg_input_callback": "fg18_full_zealot_grenade_ability_zealot_throwing_knives",
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for path in ("install-root", "native-root", "launcher", "out"):
        parser.add_argument("--" + path, required=True, type=Path)
    args = parser.parse_args()
    harness = Path(__file__).resolve().parent
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    if any(out.iterdir()):
        raise ValueError(f"Use an empty profiling directory: {out}")
    commands = [(case, case, "profile_hot_paths143.lua", "PROFILE") for case in HOT_CASES]
    commands.extend((scope, case, "profile_scope18.lua", "PROFILE_SCOPE")
                    for scope, case in SCOPED_CASES.items())
    profiles, runs = [], []
    for identity, case, script, label in commands:
        command = [str(args.launcher), str(harness / script), str(args.install_root),
                   str(harness), str(args.native_root), identity]
        try:
            result = subprocess.run(command, capture_output=True, timeout=60, env={**os.environ, "BENCH_ITERATIONS": "20"})
            stdout, stderr, returncode = result.stdout, result.stderr, result.returncode
        except subprocess.TimeoutExpired as error:
            stdout = error.stdout or b""
            stderr = (error.stderr or b"") + b"\nProfiling subprocess timed out.\n"
            returncode = 124
        log = out / (identity + ".stdout.txt")
        log.write_bytes(stdout)
        (out / (identity + ".stderr.txt")).write_bytes(stderr)
        raw = stdout.decode("utf-8", errors="replace").splitlines()
        digest = hashlib.sha256(stdout).hexdigest()
        results = [line for line in raw if line.startswith(case + "|")]
        detail = results[0] if len(results) == 1 else ""
        status = detail.split("|", 2)[1] if detail and not returncode else "ERROR"
        total = next((line.rsplit("|", 1)[-1] for line in raw if line.startswith("PROFILE_TOTAL|")), "")
        metrics = dict(re.findall(r"(\w+)=([\d.]+)", detail))
        runs.append(dict(case=identity, status=status, returncode=returncode,
                         attempted=metrics.get("iterations", ""), verified=metrics.get("verified", ""),
                         budget_stops=metrics.get("budget_stops", "NOT_OBSERVED"), cpu_s_instrumented=total,
                         evidence=log.name, sha256=digest, detail=detail))
        for line in raw:
            if line.startswith(f"{label}|{identity}|"):
                _, _, function, calls, returns, cpu = line.split("|")
                profiles.append(dict(case=identity, function=function, calls=calls, matched_returns=returns,
                                     inclusive_cpu_s_instrumented="" if function.startswith("source_marker.") else cpu,
                                     evidence=log.name, stdout_sha256=digest))
        print(identity, returncode, flush=True)
    for name, table in (("HOT_PATH_PROFILE_143.csv", profiles), ("HOT_PATH_PROFILE_RUNS_143.csv", runs)):
        if table:
            with (out / name).open("w", newline="", encoding="utf-8") as file:
                writer = csv.DictWriter(file, fieldnames=list(table[0]))
                writer.writeheader()
                writer.writerows(table)


if __name__ == "__main__":
    main()
