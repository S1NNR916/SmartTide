# Smart Family development instructions

## Repository roles

- `install/`: current production modpack.
- `validation/`: harnesses, matrices, reports, benchmarks and execution evidence.
- `native_source/Darktide-Source-Code-1.13.4/`: immutable native reference.
- Git history preserves previous builds and historical evidence.

## Development

- Implement explicitly requested behavioral changes and confirmed production defects.
- Inspect relevant production code, existing evidence and actual native definitions before modifying mechanisms.
- Preserve completed functionality and user settings.
- Reopen completed requirements only when new evidence warrants it.
- Reuse existing planners, controllers, camera owners, input arbiters, caches, fixtures and verifiers.
- Do not introduce unrelated features or competing implementations.
- Preserve native weapon statistics, action timing, resources, cooldowns, admission, trust and spectator restrictions.
- Never modify the pinned native source tree.
- Do not impose minimum production line counts.

## Token efficiency

- Read targeted files and relevant functions instead of entire source trees.
- Use structured CSV/JSON processing, filtered searches and compact tool output.
- Derive detailed pending requirements from current validation inventories.
- Do not repeatedly analyze closed requirements or historical console logs.
- Store complete raw evidence in files rather than printing it into conversation.
- Reuse existing reports instead of creating redundant reporting systems.
- Avoid repeated explanations, inventories and status summaries.
- Prioritize implementation and execution over narrative generation.
- Token efficiency must not reduce required functional or regression coverage.

## Completion control

- Maintain an independently defined pending-work inventory.
- Derive required scenarios from requirements, not successful output.
- Complete all independently executable tasks.
- An individual blocker must not prevent unrelated work.
- Do not defer available offline work merely because LIVE execution is unavailable.
- Distinguish NOT_ATTEMPTED, IMPLEMENTED_NOT_EXECUTED, PASS, FAIL, ERROR, NOT_VERIFIED, verified NOT_APPLICABLE and genuine external blockers.
- Changed files, registered scenarios, inventories and generated reports are not completed functionality.
- Report exact unresolved requirements and blockers.

## Regression and release

- Compare only with the immediately preceding production build using one common final harness and isolated production snapshots.
- Historical baseline 142 is not required. Do not request, reconstruct or execute it.
- Execute fresh regression and preserve all previous valid PASS results.
- Preserve independently verified native absence proofs and their lineage.
- Verify actual native admission, ownership, context, generation, action progression, resources and terminal where applicable.
- Report PASS, ACK, native release, hits and damage only when supported by actual evidence.
- Missing fixtures are missing coverage, not native absence.
- A root-action execution verifies only the exercised path, not the complete lifecycle.
- Resolve matrix fields using actual applicable execution or independently verified native absence.
- Do not copy previous PASS results into a new run.
- Preserve the existing nineteen-position release gate.
- Evaluate gate statuses dynamically from actual required evidence. Never hardcode PASS or retain static PARTIAL after verified completion.
- Preserve separate raw execution, canonical reporting, source-only evidence and matrix coverage accounting.
- Release approval requires actual acceptance evidence.
- Report LIVE, LuaJIT and exact historical tests only when actually executed.

## Performance

- Preserve the shared cooperative 3 ms planner budget.
- Preserve native resource limits and action speed.
- Avoid unnecessary repeated full-world evaluation.
- Remove only demonstrated redundant work.
- Retain all benchmark rounds, including unfavorable measurements and budget stops.
- Compare actual equivalent work and report attempted work, verified work, budget stops and CPU separately.
- Separate controlled equal-work measurements from actual production-deadline measurements.
- Separate profiling overhead from uninstrumented timing.
- Never fabricate workload equivalence.
- LIVE FPS claims require LIVE measurements.

## Git and artifacts

- Use separate development branches created from the specified direct-parent commit.
- Preserve previous branches, commits and tags.
- Never force-push or merge into main without explicit authorization.
- Use ordinary fast-forward pushes and verify remote commit identity.
- Report actual production diffs separately from harness, reporting, configuration, metadata and generated evidence.
- Preserve historical evidence through Git history rather than recursively duplicating previous validation trees.
- Keep required raw validation evidence. Exclude unrelated temporary files.
- Use repository-relative or explicitly supplied paths.
- Do not require original imported ZIP archives when verified repository contents are available.
- Verify final tested production bytes, manifests, source/harness fingerprints and artifact integrity.
- Do not commit duplicate delivery ZIP archives into the source tree.
- Tag accepted builds only when actual acceptance requirements are satisfied.
- Label incomplete builds as partial offline candidates.

## Task execution

- The current user task defines the exact implementation scope.
- Completed requirements are regression-only unless explicitly reopened.
- Do not add unrelated work.
- Complete implementation and actual execution before preparing the final report.
- Report completed, partial and unattempted requirements separately.
- Do not substitute increased test counts for completed functional requirements.
