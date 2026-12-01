# Smart Family development instructions

## Repository

- `install/`: production modpack.
- `validation/`: canonical harness, matrices, reports and required evidence.
- `native_source/Darktide-Source-Code-1.13.4/`: immutable native reference.
- Git history preserves earlier builds and historical evidence.

## Development

- Implement requested behavior and confirmed defects.
- Inspect relevant code and native definitions before changing mechanisms.
- Preserve completed functionality, settings and native restrictions.
- Reuse existing controllers, planners, arbiters, caches, fixtures and verifiers.
- Reopen completed requirements only when evidence warrants it.
- No unrelated features, speculative rewrites or minimum code-size targets.
- Never modify pinned native source.

## Token efficiency

- Read targeted functions, not complete source trees.
- Process CSV/JSON programmatically.
- Filter searches and limit tool output.
- Never print large raw logs into the conversation.
- Do not repeat previous investigations without new evidence.
- Reuse existing reports and inventories.
- Prioritize implementation and tests over narrative.
- Avoid duplicate code, fixtures, reports and historical validation trees.
- Preserve necessary test coverage despite token constraints.

## Execution modes

DEVELOPMENT is the default.

FINAL_VALIDATION and RELEASE require explicit user authorization.

These mode rules take precedence over general full-regression instructions.

### DEVELOPMENT

- Implement requested changes.
- Execute targeted tests and relevant dependency regression.
- Determine regression scope from the actual production and harness diff.
- Expand focused coverage when shared mechanisms are affected.
- Preserve historical evidence without claiming fresh execution.
- Do not rerun the entire validation suite or all weapon matrices.
- Do not run full benchmarks, profiling or all determinism variants.
- Run focused performance tests when justified by actual changes.
- Do not rerun unaffected SmartMatchmaking tests.
- Do not regenerate unaffected reports.
- Do not generate full delivery ZIP archives.
- Do not create accepted-release tags.
- Use DEVELOPMENT_CANDIDATE or READY_FOR_FINAL_VALIDATION status.

### FINAL_VALIDATION

Execute only after explicit user authorization.

Compare the exact candidate against the specified direct-parent build using isolated snapshots and one common final harness.

Execute:

- Full combat regression and applicable weapon matrices.
- All acceptance scenarios.
- 340 direct benchmark measurements.
- Required profiling.
- Seven determinism variants.
- SmartMatchmaking regression and historical replays.
- Complete integrity and manifest verification.
- Dynamic evaluation of all nineteen release-gate requirements.

Generate complete validation reports and final delivery archives.

Do not reuse historical results as fresh execution evidence.

If validation fails, use targeted diagnosis and correction. Another full validation requires authorization.

### RELEASE

Execute only after explicit user acceptance.

Publish and tag the exact successfully validated candidate.

Verify unchanged tested production bytes, harness identity, commit and artifacts.

Invalidate affected evidence if relevant files changed.

Do not repeat full validation solely to create a release tag.

## Completion and evidence

- Derive required scenarios independently from requirements.
- Complete independent executable tasks despite individual blockers.
- Distinguish implemented, executed, deferred, failed, unverified and genuinely not applicable.
- Missing fixtures are missing coverage, not native absence.
- Root-action execution covers only the exercised path.
- Resolve matrix fields using actual execution or independently verified native absence.
- Never fabricate PASS, ACK, native release, ownership, resources, hits or damage.
- Preserve previous valid evidence and source-proof lineage.
- Never remove failing tests to improve results.
- Evaluate the nineteen-position release gate dynamically.
- Never copy historical PASS into a new execution record.
- Historical baseline 142 is not required.
- Report LIVE, LuaJIT and exact historical tests only when actually executed.

## Performance

- Preserve the shared 3 ms planner budget and native timing/resource limits.
- Avoid redundant hot-path computation.
- Retain unfavorable measurements and budget stops.
- Separate controlled equal-work from production-deadline measurements.
- Separate profiling overhead from uninstrumented timing.
- Never fabricate comparable workloads or LIVE FPS results.

## Repository cleanup

Perform authorized cleanup separately from functional implementation.

Validation cleanup:

- Audit dependencies and reachability before deleting.
- Remove confirmed obsolete runners, dead code, unused helpers, duplicate fixtures, redundant generators and temporary diagnostics.
- Remove obsolete revision-specific paths and historical baseline 142 dependencies.
- Consolidate equivalent helpers without changing test semantics.
- Maintain one canonical validation entry point.
- Preserve required scenario identities, current evidence dependencies, proof lineage and reproducibility.
- Preserve historical evidence through Git rather than duplicating old trees.
- Execute targeted tests for affected validation components.

Production cleanup:

- Perform after functional implementation is complete and before FINAL_VALIDATION.
- Audit dynamic Lua calls, hooks, callbacks, configuration-dependent paths and native registrations.
- Remove demonstrably unused code, obsolete branches, redundant helpers and unused variables/imports.
- Preserve fallbacks, ownership contracts, lifecycle settlement and native safeguards.
- Do not remove unrelated mods, assets or required documentation.
- Execute targeted regression for affected mechanisms.

Cleanup must reduce demonstrated redundancy, not satisfy arbitrary deletion targets.

Keep validation and production cleanup in separate commits.

## Git and resumability

- Use separate development branches and ordinary fast-forward pushes.
- Preserve accepted commits and tags.
- Never force-push or merge into main without authorization.
- Commit and push verified incremental checkpoints throughout development, not only at the end.
- Checkpoint essential evidence after each completed independent work unit.
- Keep a compact `validation/WORK_STATE.md` containing:
  - Baseline and current production identity.
  - Completed requirements.
  - Actual targeted tests and evidence paths.
  - Remaining implementation.
  - Deferred full-validation scope.
  - Exact next action.
  - Known blockers.
- On session recovery, read WORK_STATE.md and inspect Git state before repeating work.
- Preserve essential recovery information in Git, not exclusively in ignored local directories.
- Keep unverified work clearly labeled.
- Report production changes separately from harness, reports and generated data.
- Use repository-relative or explicit configurable paths.
- Do not require original imported ZIP archives.
- Do not commit duplicate delivery ZIP archives.
- Do not rewrite Git history to reduce repository size.

## Reporting

Keep reports compact.

Report actual changed files, added/removed lines, targeted test results, resolved requirements, remaining work and tested commit.

Store detailed evidence in files.

Do not substitute increased test counts for completed requirements.
