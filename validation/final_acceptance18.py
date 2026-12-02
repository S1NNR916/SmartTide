"""Additional B18 final acceptance evidence consumed by the canonical runner."""
import csv
import json
import os
import shutil
import subprocess

from finalize_installer18 import sha


def required_witnesses(scope, melee_matrix):
    data = json.loads(scope.read_text(encoding="utf-8"))
    quality = data["b18_3_quality"]
    with melee_matrix.open(encoding="utf-8", newline="") as stream:
        melee = sorted({row["template"] for row in csv.DictReader(stream)})
    if len(melee) != 71:
        raise ValueError("The pinned melee quality inventory requires all 71 templates")
    return {
        "dmf": ("luajit_coordinator_and_dmf_startup", "dmf_file_bom_arguments_returns_and_actual_errors"),
        "runtime": tuple(row["requirement"] for row in data["runtime"] if row["requirement"] not in {
            "luajit_coordinator_and_dmf_startup", "dmf_file_bom_arguments_returns_and_actual_errors",
            "runner_read_only_preview_and_explicit_authorization",
        }),
        "memory": tuple(row["requirement"] for row in data["memory"]),
        "melee_quality": tuple(f"{template}__{kind}" for template in melee
                               for kind in ("combo_route_quality", "automatic_special_value")),
        "defense_offense": tuple(quality["defense_offense_cooperation"]["required"])
            + tuple(quality["useful_native_attack_availability"]["required"]),
        "manual_melee": tuple(quality["manual_melee_mission_objects"]["required"]),
    }


def compile_luajit(root, requested, output):
    executable = shutil.which(str(requested or "luajit"))
    if not executable:
        output.write_text("BLOCKED: LuaJIT executable unavailable\n", encoding="utf-8")
        return "BLOCKED"
    sources = sorted((root / "mods").rglob("*.lua"))
    script = (
        'assert(jit and jit.version:match("^LuaJIT "), "Expected LuaJIT"); '
        'assert(loadfile(os.getenv("SMARTFAMILY_COMPILE_FILE")))'
    )
    failures = 0
    with output.open("w", encoding="utf-8") as log:
        try:
            version = subprocess.run([executable, "-v"], capture_output=True, text=True, timeout=30)
        except (OSError, subprocess.TimeoutExpired) as error:
            log.write(f"ERROR {error}\n")
            return "ERROR"
        log.write(version.stdout + version.stderr)
        for path in sources:
            relative = path.relative_to(root).as_posix()
            try:
                result = subprocess.run(
                    [executable, "-e", script], capture_output=True, text=True, timeout=30,
                    env={**os.environ, "SMARTFAMILY_COMPILE_FILE": str(path), "LUA_INIT": ""},
                )
            except (OSError, subprocess.TimeoutExpired) as error:
                log.write(f"ERROR {relative} {error}\n")
                failures += 1
                continue
            log.write(f"{'FAIL' if result.returncode else 'PASS'} {relative}\n")
            log.write(result.stdout + result.stderr)
            failures += bool(result.returncode)
        log.write(f"COMPILE {len(sources)} ERRORS {failures}\n")
    return "PASS" if sources and version.returncode == 0 and not failures else "FAIL"


def witness_rows(inventory, groups, manifest, meta, output):
    """Keep operator-observed native evidence distinct from harness output."""
    data = json.loads(manifest.read_text(encoding="utf-8")) if manifest else {}
    if manifest and any(data.get(key) != meta[key] for key in ("source_sha256", "harness_sha256")):
        raise ValueError(f"{manifest} describes different candidate or harness bytes")
    root = manifest.parent.resolve() if manifest else None
    supplied = data.get("cases", {})
    if not isinstance(supplied, dict):
        raise ValueError("Expected a mapping of native witness identifiers")
    results = {}
    for group in groups:
        for case in inventory[group]:
            row = supplied.get(case, {})
            status = row.get("status", "NOT_ATTEMPTED") if isinstance(row, dict) else "ERROR"
            result = {"status": status, "group": group}
            if status in {"PASS", "FAIL", "ERROR", "NOT_VERIFIED"} and isinstance(row, dict):
                path = (root / row.get("path", "")).resolve()
                if not path.is_relative_to(root) or not path.is_file():
                    if status == "PASS":
                        result["status"] = "NOT_VERIFIED"
                else:
                    raw = path.read_bytes()
                    digest = sha(raw)
                    if raw and digest == row.get("sha256") and row.get("observation", "").strip():
                        output.mkdir(exist_ok=True)
                        (output / (digest + path.suffix)).write_bytes(raw)
                        result.update(path=f"{output.name}/{digest}{path.suffix}", sha256=digest,
                                      observation=row["observation"])
                    elif status == "PASS":
                        result["status"] = "NOT_VERIFIED"
            results[case] = result
    return results


def additional_complete(inventory, out, meta):
    record = json.loads((out / "FINAL_ACCEPTANCE_143.json").read_text(encoding="utf-8"))
    if any(record.get(key) != meta[key] for key in ("source_sha256", "harness_sha256")):
        raise ValueError("Additional acceptance describes different candidate or harness bytes")
    expected = {"luajit", *(case for group in inventory.values() for case in group)}
    observations = record["cases"]
    if observations.keys() != expected or sum(map(len, inventory.values())) + 1 != len(expected):
        return False
    for row in observations.values():
        if row.get("status") != "PASS" or not row.get("path"):
            return False
        path = (out / row["path"]).resolve()
        if not path.is_relative_to(out.resolve()) or not path.is_file() or sha(path.read_bytes()) != row.get("sha256"):
            return False
    return True
