# External current-only acceptance

The independent reviewer runs this workflow after explicit user authorization. The ZIP for the exact private B18 GitHub commit contains the installed dependency, the clean payload under `install/`, pinned native source, case mappings and fixture code. `validation/candidate_identity.json` records the exact current hashes. `validation/manifests/INSTALLATION_FILES_SHA256.txt` inventories the payload. The current commit's canonical hash identifies its source even when the commit hash was unavailable while preparing its metadata. The reviewer needs only the downloaded archive.

Use Linux or WSL with Python 3.11 or newer, `cc` and `liblua5.4.so.0`, and an actual LuaJIT 2.1 executable. Lua 5.4 supplies the controlled C fixture launcher. LuaJIT 2.1 separately compiles the installed production Lua sources and inspects every prototype for the 55-upvalue limit. The current-only runner invokes neither the game nor the installed DLL.

After extracting the handoff ZIP, invoke the included runner against the same preserved ZIP. Keep the extracted working copy and evidence directory separate from the input archive.

```sh
python3 /path/to/extracted-B18/validation/current_acceptance18.py \
  --archive /path/to/downloaded-B18.zip \
  --out /path/to/b18-evidence --luajit /path/to/luajit \
  --authorize-external-validation
```

The default `--stage all` records structural preflight, compile-only results, direct fixtures, ranged execution, SmartMatchmaking, determinism and gated performance. `--stage direct --case-limit N` checkpoints up to N remaining direct cases. `--stage ranged`, `--stage supplemental` and `--stage performance` resume those stages. The ranged stage can reuse a direct result for the same suite and scenario when the archive, launcher, toolchain, component hashes, process exit and raw logs match. Each ranged case has its own receipt. A restart can skip completed cases even if the previous ranged stage stopped before writing its summary. `--stage report` reads checkpoint evidence without running validation. Keep the same archive, toolchain and output directory for an exact resume. Changed bytes require a new evidence directory. Verified receipts bind each completed checkpoint to its raw logs and process exit. Timeouts and incomplete stage directories retain their evidence for the next run.

The runner exits `0` when the recorded current offline criteria are ready for user LIVE acceptance, `1` for an actual offline failure and `2` for a held, prerequisite-blocked or incomplete acceptance. CLI and operational errors also report a nonzero exit with a diagnostic. Check `summary.json` for the disposition and `CURRENT_CANDIDATE_GATE.csv` for evidence by criterion. Controlled evidence, actual native and LIVE observations, and unauthenticated native absence remain distinct. The historical comparison gates are retired. Complete native fire coverage remains an external obligation.

The direct inventory includes `ranged_full_native_camera_weapon_switch`. It runs the current camera and input callbacks across physical Staff quick-wield, the pinned Lua equipment transitions and a new native offensive action. The scope still requires independent LIVE equipment and defensive ownership evidence.

`--native-witnesses /path/to/witnesses.json` accepts separate operator-observed evidence with exact `source_sha256` and `harness_sha256` and a `cases` mapping keyed by requirement ID. Each entry supplies `status`, evidence `path`, its `sha256` and an `observation`. Comparative cases also supply `comparison.condition` and two or more distinct `comparison.options` with `route`, `evidence_marker`, `admission` and `observed_effect`. [Current scope](CURRENT_SCOPE_143.json) · [LIVE acceptance](LIVE_TEST_PLAN.md)
