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
python3 validation/validate.py --authorize-final-validation --mode full
```

Use `--candidate`, `--baseline`, `--native` and `--out` for explicit roots. Authorized paired execution can materialize pinned B17 from Git if a baseline directory is omitted. Use `--launcher` for a supplied Lua 5.4 harness launcher. Archived reports and scoped B18 evidence remain in Git. [Development policy](../AGENTS.md) · [Current evidence](STATUS.md)
