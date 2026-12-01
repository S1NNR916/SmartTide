# Smart Family offline validation

Run `python validation/validate.py` from the repository. The default runs a Lua 5.4 syntax check and four smoke cases. It requires Python 3, a C compiler and `liblua5.4.so.0`. Use `--launcher` for an already-built Lua 5.4 harness launcher. Evidence goes under `.local/validation/` by default. Each execution uses a fresh directory.

| Mode | Purpose |
| --- | --- |
| `smoke` | Syntax and a small set of integration checks |
| `targeted` | Registered cases selected by suite, scenario, template or mechanism |
| `regression` | Paired direct-parent comparison for filtered cases or affected Smart Family modules |
| `matrix` | Filtered unresolved ranged fields with source-proof checks, or selected native melee matrix fixtures with `--matrix melee` |
| `benchmark` | Filtered interleaved direct-parent measurements |
| `full` | Full offline workflow. Requires explicit authorization and `--authorize-final-validation`. |

Use `--list` to see case identities before executing. Filter types combine with AND. Repeated values of the same type combine with OR. Scenarios and suite paths support globs. Use the exact native template name with `--template`.

```sh
python validation/validate.py --mode targeted --scenario fg18_native_overhand_camera_cancel
python validation/validate.py --mode regression --suite staff_override18.lua --template forcestaff_p2_m1
python validation/validate.py --mode matrix --template ogryn_heavystubber_p1_m1 --mechanism target_switch
python validation/validate.py --mode benchmark --scenario bench_reservation --rounds 1
```

Use `--candidate`, `--baseline`, `--native` and `--out` for explicit roots. Paired modes materialize the pinned B17 installation from Git when a baseline root is omitted. The harness verifies native source proofs against the pinned Git object bytes. Neither operation requires the imported ZIPs.

## Historical and recovered evidence

- The B17 import commit `59ef25b6c27cf2a7cad1c232b21328eb749165e7` contains the complete B17 validation tree and its original manifest. Historical report links to `direct_b16/`, `direct_b17/`, `benchmarks17/`, `profile17/` and `supplemental17/` are relative to that commit. Use `git show 59ef25b6:validation/<path>` to read an individual file.
- The [B18 evidence](evidence_b18/) contains the recovered run outputs, including paired logs, benchmark rounds and supplemental results. The recovered direct harness is in commit `d73283e813687c16b0aa954589127632c3cd426c`. Its recorded fingerprint excludes the separate camera, profile and Staff override adapters added after that run started.
- The current required cases use the pinned case inventory and B18 supplements. Native source proof certificates and graph provenance are in [proof17](proof17/) and the recovered B18 proof results. The SmartMatchmaking replay fixture remains `harness/smm_trace143.lua`. Its upstream console reconciliation evidence is retained in the B17 import.
- [WORK_STATE.md](WORK_STATE.md) records the current candidate, verified scope and remaining work. Existing results keep the production and harness identities of their original runs.
