"""Execute independently selected Lua fixtures and preserve their raw records."""
from collections import Counter
import csv
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
import json
import time
import uuid

import run_offline as runner

SPECIALIZED = "native_projection/specialized/test_native_ranged143.lua"
RESPONSIVE = "test_native_ranged143.lua"
INTEGRATED = "test_production143.lua"
STAFF_OVERRIDE = "staff_override18.lua"
CAMERA_GENERATION = "camera_generation18.lua"
CONTROLLERS = {SPECIALIZED, RESPONSIVE, STAFF_OVERRIDE}
RANGED_FALLBACK = ("autogun_p1_m1", "autogun_p3_m1", "lasgun_p1_m1")


@dataclass(frozen=True)
class Case:
    suite: str
    scenario: str
    group: str = "core"

    @property
    def key(self):
        return self.suite, self.scenario

    @property
    def args(self):
        return self.scenario.split("__", 1) if self.suite in CONTROLLERS else [self.scenario]

    @property
    def marker(self):
        if self.suite in CONTROLLERS:
            return "CONTROLLER|" + "|".join(self.args) + "|"
        return self.scenario + "|"


def inventory(history):
    required = json.loads((runner.HERE / "B16_EXPECTED_CASES_143.json").read_text())
    cases = [Case(item["suite"], item["scenario_id"], group)
             for group in ("core", "controllers") for item in required[group]]
    cases.extend(Case(item["suite"], item["scenario_id"], item["group"]) for item in required["added"])
    extra = json.loads((history / "evidence_b18/EXTRA_INVENTORY_143.json").read_text())
    for item in extra:
        suite, scenario = item["suite"], item["scenario_id"]
        # The native override needs the production wield guard adapter.
        if suite == SPECIALIZED and scenario.endswith("__specialized_adaptive_manual_override"):
            suite = STAFF_OVERRIDE
        cases.append(Case(suite, scenario, item["group"]))
    cases.append(Case(CAMERA_GENERATION, "ranged_full_native_camera_native_generation"))
    cases.append(Case(CAMERA_GENERATION, "melee_full_native_camera_native_generation"))
    cases.append(Case(INTEGRATED, "melee_full_native_camera_weapon_switch"))
    cases.append(Case(INTEGRATED, "melee_full_native_camera_defense_owner"))
    cases.append(Case(INTEGRATED, "ranged_full_native_camera_weapon_switch"))
    cases.append(Case(RESPONSIVE, "ogryn_gauntlet_p1_m1__responsive_special_lifecycle", "controllers"))
    cases.append(Case(RESPONSIVE, "ogryn_gauntlet_p1_m1__responsive_resource_depletion", "controllers"))
    cases.append(Case(RESPONSIVE, "shotpistol_shield_p1_m1__responsive_special_hold_sweep", "controllers"))
    cases.append(Case("test_fg16.lua", "fg18_knife_native_release_tracking"))
    cases.append(Case("test_fg16.lua", "fg18_full_zealot_grenade_ability_zealot_throwing_knives"))
    cases.append(Case("test_fg16.lua", "fg18_full_adamant_combat_ability_adamant_stance"))
    cases.append(Case("test_fg16.lua", "fg18_grenade_admitted_location"))
    cases.extend(Case(RESPONSIVE, f"{template}__responsive_physical_fallback_after_settle", "controllers")
                 for template in RANGED_FALLBACK)
    pending = json.loads((history / "evidence_b18/PENDING_SCOPE_143.json").read_text())
    cases.extend(Case(SPECIALIZED, item["scenario_id"], "controllers")
                 for item in pending["staff"] if item["scenario"] == "native_rejection")
    if len(cases) != len({case.key for case in cases}):
        raise ValueError("Duplicate case in direct inventory")
    return cases


def log_stem(case):
    return case.suite.removesuffix(".lua").replace("/", "_") + "__" + case.scenario


def execute(root, native, case, out, meta):
    started = time.monotonic()
    rc, stdout, stderr = runner.invoke(root, native, case.suite, *case.args, timeout=120,
                                      extra={"SF_NATIVE_AUDIT": "1"})
    stem = log_stem(case)
    logs = {}
    for kind, body in (("stdout", stdout), ("stderr", stderr)):
        path = out / "logs" / f"{stem}.{kind}.txt"
        data = body.encode()
        path.write_bytes(data)
        logs[kind] = path.relative_to(out).as_posix()
        logs[kind + "_sha256"] = runner.sha(data)
    markers = [line[len(case.marker):].split("|", 1) for line in stdout.splitlines() if line.startswith(case.marker)]
    if not rc and len(markers) == 1 and len(markers[0]) == 2 and markers[0][0] in runner.STATUS:
        status, detail = markers[0]
    else:
        status, detail = "ERROR", f"returncode={rc}; markers={len(markers)}"
    return dict(**meta, group=case.group, suite=case.suite, scenario_id=case.scenario,
                status=status, detail=detail, returncode=rc,
                elapsed_s=round(time.monotonic() - started, 5), **logs)


def run(root, native, out, role, cases, harness_sha256, jobs, *, source_sha256=None):
    if not cases or len(cases) != len({case.key for case in cases}):
        raise ValueError("Empty or duplicate suite/case identity")
    (out / "logs").mkdir(parents=True, exist_ok=False)
    version = json.loads((root / "MODPACK_VERSION.json").read_text())
    meta = dict(role=role, build=version["build"], source_sha256=source_sha256 or version["source_sha256"],
                harness_sha256=harness_sha256, run_id=uuid.uuid4().hex)
    run_meta = dict(meta, expected_executions=len(cases), state="RUNNING")
    metadata_path = out / "RUN_METADATA_143.json"

    def update():
        metadata_path.write_text(json.dumps(run_meta, indent=2) + "\n")

    update()
    with (out / "TEST_SUMMARY_143.csv").open("w", newline="", encoding="utf-8") as stream, ThreadPoolExecutor(max_workers=jobs) as pool:
        counts = Counter()
        for index, row in enumerate(pool.map(lambda case: execute(root, native, case, out, meta), cases), 1):
            if index == 1:
                writer = csv.DictWriter(stream, fieldnames=list(row))
                writer.writeheader()
            writer.writerow(row)
            stream.flush()
            counts[row["status"]] += 1
            if index % 100 == 0 or index == len(cases):
                print(role, index, len(cases), dict(counts), flush=True)
    run_meta.update(state="COMPLETED", actual_executions=len(cases), counts=dict(counts))
    update()
    return counts
