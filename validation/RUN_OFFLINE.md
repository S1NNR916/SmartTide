# Smart Family offline runner

From the repository, `python3 validation/validate.py` prints help. `--help` and `--list` inspect registered selections without compiling, materializing a baseline or running cases.

```sh
python3 validation/validate.py --list
python3 validation/validate.py --list --mode targeted --scenario fg18_native_overhand_camera_cancel
python3 validation/validate.py --list --mode matrix --template forcestaff_p2_m1 --mechanism side_rear
```

Filter types combine with AND. Repeated values of the same type combine with OR. Use exact native template names. Scenario and suite filters accept globs.

After explicit user authorization, use `--authorize-validation` with a focused `--mode` of `smoke`, `targeted`, `regression`, `matrix` or `benchmark`. Use `--authorize-final-validation --mode full` after separate final-validation authorization. A CLI flag records an execution choice and does not grant authorization.

```sh
python3 validation/validate.py --authorize-validation --mode targeted --scenario fg18_native_overhand_camera_cancel
python3 validation/validate.py --authorize-validation --mode regression --suite staff_override18.lua --template forcestaff_p2_m1
python3 validation/validate.py --authorize-final-validation --mode full \
  --candidate .local/b18-local/install --luajit /path/to/luajit \
  --native-witnesses /path/to/witnesses.json
```

For authorized full B18 acceptance, assemble a fresh private install from the exact selected Git candidate and the pinned local Simple Assets input. The finalizer records the dependency fingerprint and includes its installed bytes in candidate identity; the owned-source diff reports it separately. Keep the assembled install and any resulting artifacts containing Simple Assets private. [Assembly](../README.md#private-b18-install-with-simple-assets)

Full mode prepares a temporary exact candidate and compiles every installed mod Lua file with actual LuaJIT. It records the prototype count and maximum upvalues per file and requires at most 55 upvalues per function. LuaJIT must pass before any subsequent full-mode stage runs. After this prerequisite, full mode reads DMF, runtime and memory evidence, runs paired functional and matrix suites, and collects melee quality, defense/offense, manual-object and B18-4 decision witnesses. It then runs the existing benchmark, profiling, determinism and SmartMatchmaking protocols. Lua 5.4 remains the controlled harness runtime.

The optional native witness file uses the exact candidate `source_sha256` and `harness_sha256` and a `cases` mapping keyed by the tracked requirement IDs. Each observation records `status`, the relative `path` to the raw evidence, its `sha256` and a short `observation` describing the native behavior observed. All-template melee uses `<template>__combo_route_quality` and `<template>__automatic_special_value`. Those cases and the decision-quality cases also require `comparison.condition` and at least two `comparison.options` with distinct `route` and `evidence_marker` values. Each option records `admission` and `observed_effect`, and the corresponding marker must occur in the raw evidence. The Veteran accuracy group requires separate native receipts for firing, ammo and whole-mission completion. [Current scope](CURRENT_SCOPE_143.json) · [LIVE acceptance](LIVE_TEST_PLAN.md)

If the LuaJIT prerequisite fails, full mode marks subsequent witness stages `NOT_ATTEMPTED` and exits with the compile log. Independent authorized modes remain available and retain their own evidence. Missing required native evidence or an open gate position makes full mode exit nonzero. It writes the two delivery archives only after all nineteen gate positions and the additional acceptance requirements pass.

Use `--candidate`, `--baseline`, `--native` and `--out` for explicit roots. Authorized paired execution can materialize pinned B17 from Git if a baseline directory is omitted. Use `--launcher` for a supplied Lua 5.4 harness launcher. Archived reports and scoped B18 evidence remain in Git. [Development policy](../AGENTS.md) · [Current evidence](STATUS.md)
