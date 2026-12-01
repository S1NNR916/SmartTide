# Smart Family development instructions

## Repository roles

- `install/` holds the current functional production modpack.
- `validation/` holds the existing harnesses, evidence, benchmarks, reports, and regression infrastructure.
- `native_source/Darktide-Source-Code-1.13.4/` is the pinned, read-only native development reference.

## Development

- Read the current code and validation evidence before changing production. Diagnose an observed defect before altering an existing mechanism.
- Preserve completed functionality and user settings. Reopen completed requirements only when evidence warrants it. Keep changes scoped to the task.
- Consult actual native Darktide definitions and preserve the pinned reference. Verify native behavior in source before relying on it.
- Reuse the existing planners, controllers, camera owners, and input arbiters.
- Preserve native weapon statistics, action timing, resource restrictions, admission, trust, and spectator restrictions.

## Regression and release

- Compare with the immediately preceding production build. Use the same final harness for both builds. Historical baseline 142 is optional.
- Execute actual tests and preserve valid previous PASS results and independently verified evidence of native absence.
- Report PASS, ACK, native release, action ownership, hits, and damage only when supported by observed results.
- Classify missing fixtures as missing coverage. A single root-action execution establishes coverage for the exercised path.
- Preserve the existing nineteen-position release gate. Release approval requires actual evidence.

## Performance

- Preserve the existing shared cooperative planner budget and native resource limits and action speed.
- Retain unfavorable benchmark data. Report controlled equal-work measurements separately from actual production-deadline measurements.
- Live FPS claims require live measurements.

## Git workflow

- Use separate development branches for later builds. Preserve accepted build commits and use ordinary fast-forward pushes.
- Report production diffs separately from harness, reporting, and generated-data changes.
- Keep required validation evidence. Exclude temporary generated files that are outside that evidence.
- Preserve historical evidence unless the user explicitly authorizes overwriting or deleting it.
- Tag completed build snapshots where appropriate. Preserve the pinned native reference across future builds.

The B17 import is repository initialization. B18 and later implementation require a separate explicit development task.
