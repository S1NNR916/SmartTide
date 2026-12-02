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
  --luajit /path/to/luajit --native-witnesses /path/to/witnesses.json
```

Full mode prepares a temporary exact candidate, compiles all installed mod Lua files with actual LuaJIT, then reads DMF, runtime and memory evidence. It next runs the existing paired functional and matrix suites, records all-template melee quality, defense/offense and manual-object witnesses, and runs the existing benchmark, profiling, determinism and SmartMatchmaking protocols. Lua 5.4 remains the controlled harness runtime.

The optional native witness file uses the exact candidate `source_sha256` and `harness_sha256` and a `cases` mapping keyed by the tracked requirement IDs. Each observation records `status`, the relative `path` to the raw evidence, its `sha256` and a short `observation` describing the native behavior observed. All-template melee uses `<template>__combo_route_quality` and `<template>__automatic_special_value`. See the current scope and LIVE plan for the required observations.

Missing LuaJIT or native evidence leaves the corresponding stage unresolved. Independent offline work remains available and retains its own evidence. The runner exits nonzero while any required evidence or gate position remains open. It writes the two delivery archives only after all nineteen gate positions and the additional acceptance requirements pass.

Use `--candidate`, `--baseline`, `--native` and `--out` for explicit roots. Authorized paired execution can materialize pinned B17 from Git if a baseline directory is omitted. Use `--launcher` for a supplied Lua 5.4 harness launcher. Archived reports and scoped B18 evidence remain in Git. [Development policy](../AGENTS.md) · [Current evidence](STATUS.md)
