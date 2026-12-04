# Smart Family development instructions

## B18 authoritative development workflow

- Work on the private `smartfamily-143-b18` branch. The canonical specification
  is in `validation/requirements_b18/`. Read `MASTER_REQUIREMENTS.md`,
  `IMPLEMENTATION_GUIDE.md`, `REQUIREMENTS_50.json`,
  `IMPLEMENTATION_WORK_QUEUE.json`, `IMPLEMENTATION_BATCHES.json`,
  `ACCEPTANCE_REQUIREMENTS.md`, `EXTERNAL_BLOCKERS.md` and `DEFERRED_PENANCES.json`
  as relevant. The exact contract for a unit is `units/<ID>.json`. Interpret
  historical `audit_sources/` as provenance. Current user instructions, binding
  resolution notes and actual source govern implementation.
- At startup or resume inspect the branch, configured private remote, actual
  local and remote HEAD, upstream and uncommitted changes. Read
  `validation/WORK_STATE.md`, `validation/CURRENT_SCOPE_143.json` and
  `validation/requirements_b18/IMPLEMENTATION_STATE.json`. Preserve newer and
  interrupted work. The 0412-02 audit is a reference. Avoid destructive clean,
  reset, force push or indiscriminate stash.
- If the consolidated handoff has yet to be imported, complete the documentation
  bootstrap first. Check the input ZIP structurally, reconcile the specification
  against the current source, initialize the mutable ledger from
  `STATE_INITIAL.json` only if absent, and commit and push the import separately.
- For the B18 targeting-context recovery, use the canonical incident record at
  `validation/requirements_b18/incidents/P0-B18-CONTEXT-REGRESSION-01/INCIDENT_RECORD.json`.
  Preserve native registration, shared initialization physics and exact
  C01-HOLD ownership. The fresh physics accessor is a diagnostic sample only.
  Keep historical runtime observations tied to their reported candidate;
  exclude private raw logs, incoming ZIPs and patch reference trees from Git.
  For each unit with a `runtime_followup` entry in `IMPLEMENTATION_STATE.json`,
  read the linked `FOLLOWUP_RUNTIME_ACTIONS.md` and item IDs in
  `FOLLOWUP_RUNTIME_EVIDENCE.json` before editing that unit. Treat their
  source anchors as additive to its canonical contract and reconcile only
  residual work in previously completed units.
- Continue the first eligible unfinished batch in `IMPLEMENTATION_BATCHES.json`.
  Follow its dependencies and exact unit contracts, including additive changes.
  Implement coupled interfaces and consumers as one change. Reuse shared
  owners, observers, receipt ledgers and schedulers. Check current source before
  edits and record precise evidence for equivalent work already implemented.
  Continue across batches without routine confirmation.
- After each coherent production change, update `IMPLEMENTATION_STATE.json`,
  the affected original groups in `validation/CURRENT_SCOPE_143.json`, and
  `validation/WORK_STATE.md`. Commit and push immediately to the existing branch
  before starting the next change. Verify the actual remote ref. Record an
  interrupted unit as in progress with its next step and preserve genuine
  blockers. Keep acceptance infrastructure and packaging separate from production.
- Preserve the 50 original groups, 199 inventory identities and all original
  acceptance denominators. Source evidence and structural checks carry no
  executable acceptance result. Further broad Smart Penances source work is
  deferred. Implement confirmed contracts, retain the 117 indexed unresolved
  records and broader deferred objective scope, and keep unsupported behavior
  conservative. The Psyker shield-damage penance applies to base Wall and Dome.
  Preserve the improved Wall's ordinary behavior.
- Work in DEVELOPMENT. LuaJIT is unavailable in this environment. Toolchain
  installation, candidate execution, tests, syntax checks, compilation, harness
  execution, benchmarks, profiling, determinism and in-game acceptance are
  prohibited. This applies before and after each commit, push and packaging step.
  Inspect hook and CI contracts statically. Surface any unavoidable execution
  conflict and preserve security controls. External acceptance owns actual LuaJIT
  2.1, live engine and long-session evidence.
- Create the final private ZIP only when all eligible confirmed implementation
  and acceptance infrastructure units are complete. Include the complete install,
  native source, validation infrastructure and consolidated specification with
  current fingerprints and manifests. Verify the exact archive contents, hashes
  and CRC structurally. Preserve the authorized Simple Assets bytes and frozen
  Information Overload. Report the resulting archive identity and deferred or
  external scope. The next acceptance run needs no earlier release or Git.
  Keep B18 and require explicit user approval for release.

## Repository and scope

- install/: production modpack.
- validation/: canonical harness, requirement inventory and evidence.
- native_source/Darktide-Source-Code-1.13.4/: immutable native reference.
- validation/CURRENT_SCOPE_143.json: detailed requirement inventory.
- validation/WORK_STATE.md: compact current checkpoint.
- Preserve completed functionality, settings and native restrictions.
- Prioritize actual production implementation.
- Reuse existing controllers, planners, arbiters, caches, helpers and fixtures.
- No unrelated features, speculative rewrites or artificial code-size targets.
- Never modify pinned native source.

## Settings and text

- Keep setting definitions, English and Polish localization keys, defaults, tooltips, profile behavior, runtime consumers and saved configuration migrations consistent.
- Preserve existing setting IDs, stored values and independent controls. Localize dropdown labels through registered keys.
- Use only the ASCII hyphen-minus (`-`, U+002D) for dashes in project-owned in-game text, chat, settings, diagnostics, source comments, documentation, reports and generated text.
- Preserve native identifiers, immutable native sources, third-party code and original historical evidence.

## Execution authorization

DEVELOPMENT is the default. `VALIDATION_EXECUTION_OWNER=EXTERNAL`,
`VALIDATION_AUTHORIZED_IN_CODEX=NO`, `AUTOMATIC_VALIDATION=DISABLED`,
`HISTORICAL_BASELINE_REQUIRED=NO`. External execution and RELEASE each require
separate explicit user authorization. The current-only external entry point is
`validation/current_acceptance18.py` on a complete private acceptance input.

No older prompt, runner default, checklist, cleanup task, checkpoint or completion criterion implicitly authorizes validation.

### DEVELOPMENT

- Analyze relevant production code and native contracts.
- Implement complete coherent changes.
- Correct demonstrated runtime and functional defects.
- Perform authorized cleanup.
- Inspect actual source diffs and dependencies.
- Record new acceptance requirements for independent external execution.
- Keep unrelated acceptance infrastructure and confirmed dead-code removals in
  separate coherent commits.

Do not automatically execute harness, smoke, targeted or regression tests, syntax checks, compiler checks, matrices, benchmarks, profiling, determinism, SmartMatchmaking regression, native-proof revalidation, release-gate evaluation, full manifest verification or delivery archive generation.

Do not execute validation after edits, implementation groups, documentation changes, commits, pushes, cleanup or at the end of DEVELOPMENT.

BATCH_CHECK is not a mandatory development phase.

Read-only source inspection, focused dependency analysis, Git diff inspection, patch integration and ordinary Git operations remain permitted.

If executable diagnosis is indispensable, record the exact observation needed from the external reviewer. Continue independent implementation.

When explicitly authorized, private acceptance input packaging may assemble the
exact current install, pinned local dependencies, native source and validation
infrastructure. Compute component/file hashes, manifests, fingerprints and
archive membership/CRC without executing the packaged code or acceptance
criteria. Keep acceptance evidence and any restricted dependency private.
That archive is a development input for validation. It carries no release approval.

Simple Assets 2.0.1 is tracked with its original DLL under the author's
permission confirmed by the user for the private SmartTide repository. Keep
its original file bytes, notices and load order. GitHub's ZIP for the exact
metadata commit is the self-contained handoff.

Do not use diagnostic wording to bypass validation restrictions.

Use DEVELOPMENT_CANDIDATE while implementation remains.

Use IMPLEMENTED_AWAITING_VALIDATION after implementation and authorized cleanup are complete.

Use IMPLEMENTATION_BLOCKED only for specifically identified unresolved implementation blockers.

Never represent unverified checkpoints as tested or approved.

### EXTERNAL CURRENT-ONLY VALIDATION

The external reviewer executes this workflow after explicit authorization. Codex prepares the input and receives the evidence.

Freeze the exact privately assembled candidate. Use its embedded native tree,
fixtures and case mappings. The external reviewer uses no historical installer,
old validation ZIP, GitHub access or manual dependency assembly. Preserve the
historical paired gate as historical accounting. Applicability, absence and native
provenance require separate evidence. Use `NOT_EVALUATED_NO_BASELINE` for paired-only comparisons.

Required order:

1. Verify actual interpreter/compiler identity.
2. Execute actual LuaJIT compile-only validation across applicable production Lua files.
3. Check upvalues, local variables, registers and compiler constraints.
4. Verify actual DMF loading, module installation and readiness.
5. Execute runtime, native API, callback and lifecycle acceptance.
6. Execute applicable memory ownership, cache, queue, scheduling and pressure-protection acceptance.
7. Execute complete functional acceptance, weapon matrices and combat regression.
8. Execute 170 current direct measurements, 20 equal-work measurements and 12 profiling runs.
9. Execute seven determinism variants.
10. Execute SmartMatchmaking regression and historical replays.
11. Verify exact identities, manifests and current-only acceptance accounting.
12. Return reports and raw exit receipts with evidence outside the candidate.

Lua 5.4 is supplementary, not a substitute for LuaJIT.

If unavailable, report LUAJIT_COMPILER=NOT_AVAILABLE and LUAJIT_COMPATIBILITY=UNVERIFIED.

Do not fabricate successful native execution or replace failed installation with successful mocks.

Stop dependent acceptance when prerequisites fail.

Preserve actual evidence and return to DEVELOPMENT for corrections.

Another full external validation requires explicit authorization and a fresh evidence directory for changed bytes. Resume completed exact-candidate checkpoints by verified case, toolchain, exit code and log hashes.
The current-only ranged stage may reuse direct results for the same suite and
scenario when they share the full execution identity. Preserve the verified
raw logs and the per-case receipt when resuming an interrupted ranged stage.

LIVE and long-session memory acceptance remain separate from offline execution.

Historical baseline 142 is not required.

Record external failures against their exact archive, source and harness hashes.
Use reported failures as source-correction inputs in DEVELOPMENT. Keep reported
fixture defects, demonstrated production defects and missing native evidence
distinct in the current requirement ledger. Correct fixture contracts using
the production path and original assertions. A new archive starts with
`NOT_ATTEMPTED` execution status.

### RELEASE

Execute only after explicit user acceptance.

Publish and tag the exact successfully validated candidate.

Verify unchanged tested code, harness identity, commit and artifacts.

Invalidate affected evidence after relevant changes.

Do not repeat full validation solely to publish an unchanged accepted candidate.

## LuaJIT and DMF compatibility

- Target actual Darktide LuaJIT/Lua 5.1 and DMF contracts.
- Avoid unsupported syntax and runtime APIs.
- Maintain headroom for upvalues, locals, registers and bytecode.
- Target at most 55 upvalues per production function.
- Avoid continuously extending oversized closures.
- Group stable helper references outside hot paths.
- Preserve mutable state and existing closure semantics.
- Never move local state into globals to evade compiler limits.
- Preserve actual compilation and runtime diagnostics.
- Never invoke unsuccessfully compiled chunks.
- Preserve loader safe/unsafe behavior and return contracts.
- Distinguish compilation, loading, installation and runtime readiness.

## Native engine safety

- Inspect actual native API signatures and native call sites.
- Never assume similar raycast APIs return identical tuples.
- Distinguish Actor handles, Unit handles, vectors, normals and distances.
- Never pass unrelated userdata or unsupported values into native engine functions.
- Non-nil userdata does not prove native handle validity.
- Account for destroyed objects, despawn, world transitions and context generation changes.
- Preserve current object ownership and supported lifetime.
- Do not retain temporary native objects across callbacks without supported storage.
- pcall and xpcall do not reliably protect against native access violations.
- Prevent unsafe native invocation before it occurs.
- Unknown or invalid native state must fail closed.
- Do not fabricate positive native observations.
- Reuse existing lifetime and ownership mechanisms.
- Do not introduce expensive defensive scans or allocations in hot paths.

## Hook and callback lifecycle

- Preserve registration and deregistration ownership.
- Support enable, disable, reload, equipment transition and destruction.
- Support late hook registration when objects may already be initialized.
- Do not rely exclusively on observing init, constructors or on_enter.
- Preserve native readiness and idempotent initialization.
- Handle temporary focus loss without synthetic input or bypassing native safeguards.
- Never remove another active owner's callbacks.
- Never suppress errors merely to obtain a successful status.

## Memory and long-session stability

- Treat runtime memory as a bounded resource.
- The observed target engine reserves 1024 MiB for lua_heap.
- Distinguish Lua GC_COUNT from native allocator occupancy and system RAM.
- Do not treat available system RAM as proof of Lua heap headroom.
- Every growing cache, history, registry and queue requires justified ownership and bounds.
- Avoid retaining full inventory, profile, catalog or mission snapshots unnecessarily.
- Avoid repeated large table clones and redundant serialization.
- Coalesce equivalent pending refresh requests where semantically safe.
- Bound simultaneous work and retained asynchronous results.
- Invalidate obsolete context generations and prevent stale callbacks from restoring them.
- Release temporary data and owned references when their lifecycle ends.
- Preserve valid authoritative data and necessary transaction settlement.
- Reuse existing memory admission and scheduling mechanisms.
- Account for in-flight work and allocation bursts.
- Do not rely solely on a sparse post-allocation threshold.
- Pause optional allocation-heavy work under memory pressure.
- Preserve essential gameplay and manual control.
- Preserve hysteresis and prevent pause/resume oscillation.
- Do not claim memory safety from arbitrary threshold changes.
- Do not force global full GC repeatedly.
- Never disable GC to improve benchmark results.
- Do not modify native heap reservation or game executables.
- Keep diagnostic telemetry bounded, low-frequency and allocation-light.
- Do not create extensive memory profiling infrastructure during ordinary implementation.
- Require repeated equivalent workloads and extended LIVE sessions for memory acceptance.
- Distinguish suspected retention, temporary allocation peaks and demonstrated leaks.
- Never attribute a shared-heap failure to a module merely because that module reported memory usage.

Inspect runtime and memory constraints through focused source analysis during DEVELOPMENT.

Executable acceptance remains deferred until authorization.

## Token efficiency

- Read relevant functions, not complete source trees.
- Use filtered searches and compact inventories.
- Process large CSV/JSON data programmatically.
- Keep ordinary command output concise.
- Do not repeatedly inspect unchanged files.
- Do not repeat previous investigations without new evidence.
- Avoid intermediate comprehensive reports.
- Keep one compact current checkpoint.
- Reuse existing fixtures and helpers.
- Prefer parameterized mechanisms over per-template duplication.
- Avoid additional reporting frameworks.
- Prioritize production implementation over harness expansion.

## Combat decision quality

- Native lifecycle coverage is not proof of optimal decision quality.
- Preserve relevant legal candidate families across all supported native templates.
- Select the best justified evaluated candidate within the existing cooperative budget.
- Consider complete supported sequences rather than immediate action value alone.
- Preserve useful native commitments and avoid unnecessary planner restarts.
- Use specials when justified by actual native state and value.
- Never alter native statistics, timing or resources to improve measured effectiveness.
- Do not claim global optimality from bounded search.

## Defense and offensive availability

- Defense must retain ownership only while justified by the actual current threat and native lifecycle.
- Preserve useful committed actions when safely possible.
- Remove obsolete defensive reservations promptly.
- Resume offense at the earliest eligible native boundary.
- Avoid unnecessary blocking, cancellation and defensive/offensive oscillation.
- Preserve genuine emergency protection and manual priority.
- Increased attack frequency means less avoidable idle time, not faster native animations or repeated synthetic requests.

## Weapon-aware decision quality

- Separate threat urgency from current weapon offensive suitability.
- Derive priorities from actual native weapon mode and effectiveness.
- Do not use Arc Rifle-oriented priorities universally.
- Prefer useful legal attacks against appropriate game targets.
- Preserve immediate genuine threat priority.
- Use native zone-specific expected effectiveness rather than fixed head or torso preference.
- Account for first-shot and sustained spread.
- Prefer native sustained automatic fire where supported and appropriate.

## Special and stance persistence

- Treat mode transitions as costly native actions.
- Preserve useful paid activation and current native state.
- Do not reset a stance, special or combo solely because a new plan was generated.
- Consider complete encounter value, transition costs and return costs.
- Use hysteresis appropriate to actual native mechanics.
- Preserve genuine manual choices and native forced transitions.

## Ability synergy

- Evaluate actual relevant native ability effects and talent variants.
- Feed genuinely active buff state into existing decision mechanisms.
- Distinguish activation, active effect, interruption and terminal settlement.
- Do not retroactively mark completed abilities as failed because ordinary combat resumed.
- Preserve real manual and defensive ownership.

## Ability activation economics

- Audit the whole admission chain and distinguish native restrictions from tactical heuristics.
- Use actual effects, resources and regeneration to avoid wasting useful F opportunities. Account for single-charge cooldowns and scarcer G resources.
- Require a useful current opportunity and preserve manual and defensive priority.

## Active penance progression

- Use unfinished native objectives, current applicability and remaining progress to support legitimate opportunities through existing combat owners.
- Preserve controlled preset ownership, explicit opt-in, bounded tracking and ordinary combat effectiveness.
- Distinguish immediate, delayed and mission-end progress. Report only observed stats, hits, resources and achievements.

## Mission-stage reliability

- Account for native mission and variant identities. Prefer verified ordinal and total and record precisely where route evidence is missing.
- Preserve native objective membership and hotjoin synchronization. Handle temporary empty and overlapping objective sets.
- Publish bounded, deduplicated local updates and preserve actual route order and totals.

## Camera presentation

- Use supported presentation hooks and preserve native recoil, spread, projectile direction, warning effects and manual input.

## Manual fallback and mission objects

- Automatic offensive ownership requires a valid applicable context.
- An enabled trigger alone must not justify unrestricted input suppression.
- Preserve legitimate automatic WAIT inside an owned combat scope.
- Preserve manual mission-object attacks when the automatic planner cannot own them.
- Distinguish minions, native destructibles and unsupported objects.
- Do not require destructibles to satisfy minion-only classification.
- Preserve native damageability, hazard restrictions and actual object lifetime.
- Never steal independently admitted manual actions.
- Restore applicable physical input when automatic ownership ends.

## Evidence and acceptance

- Derive required scenarios independently from successful output.
- Missing fixtures are missing coverage, not native absence.
- Root execution verifies only the exercised path.
- Resolve matrix fields using actual applicable execution or independently verified absence.
- Preserve required scenario identities, evidence and native proof lineage.
- Never fabricate PASS, ACK, native release, action ownership, hits or damage.
- Never delete failing tests to improve results.
- Preserve historical evidence under its original source identity.
- Do not copy historical PASS into fresh execution records.
- Distinguish implemented, historically tested, pending, failed, unverified and proven not applicable.
- Preserve the existing nineteen-position release gate.
- Runtime and memory safety are mandatory additional acceptance, not a reason to alter the historical denominator.
- Record LIVE, LuaJIT and exact historical execution only when actually performed.

## Performance

- Preserve the shared cooperative 3 ms planner budget.
- Preserve native timing, statistics, resources and cooldowns.
- Avoid redundant hot-path computation and allocation.
- Avoid repeated full-world evaluation.
- Retain unfavorable measurements and budget stops.
- Separate controlled equal-work from production-deadline measurements.
- Separate profiling overhead from uninstrumented timing.
- Never fabricate equivalent workloads, retained-memory measurements or LIVE FPS improvements.
- Full performance acceptance remains deferred.

## Cleanup

- Audit dependencies and dynamic reachability before deleting.
- Remove confirmed obsolete runners, dead code, unused helpers and duplicate infrastructure.
- Consolidate equivalent fixtures without changing semantics.
- Preserve required scenario identities, proof lineage and reproducibility.
- Preserve historical evidence through Git rather than duplicating old trees.
- Never delete the only accessible copy of required evidence.
- Perform production cleanup after functional implementation and before FINAL_VALIDATION.
- Account for closures, dynamic references, hooks, callbacks, settings and native registrations.
- Preserve fallback behavior, ownership contracts, terminal settlement and native safeguards.
- Do not remove unrelated mods or assets.
- Keep functional changes, validation cleanup and production cleanup in separate commits.
- No arbitrary deletion quotas.
- Cleanup does not authorize validation.

## Git and resumability

- Continue the specified development branch.
- Preserve previous commits and tags.
- Never force-push or merge into main without authorization.
- Commit and push coherent implementation groups throughout development.
- Save explicitly unverified WIP checkpoints when interruption threatens recovery.
- Do not require tests before saving progress.
- Verify remote commit identity without running validation.
- Maintain CURRENT_SCOPE_143.json as the detailed requirement inventory.
- Keep WORK_STATE.md preferably under 100 lines.
- Record current identity, implementation progress, pending acceptance, blockers and next action.
- Replace superseded summaries rather than appending the complete history.
- Preserve essential recovery information in Git, not exclusively in ignored local directories.
- Use repository-relative paths.
- Do not require original imported ZIP files for ordinary development.
- Do not commit duplicate delivery archives.
- Do not rewrite Git history to reduce repository size.
- Report production changes separately from harness, documentation and generated evidence.
