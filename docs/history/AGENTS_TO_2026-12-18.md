# SmartTide - shared instructions for Claude Code and Codex

SmartTide is a set of cooperating Lua mods for Darktide (Smart Family 1.4.3 B18). Development branch: `offline-142`. Mods live in `install/mods/`. Reference game source: `native_source/Darktide-Source-Code-1.14.3` (pinned `185d23f0469d9e90bf3db0f91dae99052ff35935`).

## Session start

1. Read this file, `validation/WORK_STATE.md` and `validation/NEXT_ACTION.md`. Nothing else at start.
2. "Continue the current project plan" ("Kontynuuj aktualny plan projektu") means: take the next open item from `WORK_STATE.md` and execute it under `NEXT_ACTION.md`.
3. Then read only what that item needs: the named production files, the linked unit in `validation/requirements_b18/units/<id>.json`, and targeted native-source fragments.
4. Do not re-analyze the whole repository, repeat completed work (see `WORK_STATE.md` and `git log`), or revert/overwrite the other agent's changes. Run `git pull` on `offline-142` first; if the tree has unexpected changes, stop and report.

## Commit and push - regularly, without asking

- After each larger, logically complete change: update `validation/WORK_STATE.md` (done, remaining, exact next step), add a short entry to `docs/CHANGELOG.md`, update affected status fields, then commit and push to `offline-142`. Do not wait for the end of the plan or session; do not commit every small single-file edit.
- Each commit message states concretely what changed. No user approval is needed for ordinary commits and pushes of the current task.
- No tests, validation or compilation are required before commit and push. Never mark unverified behavior as confirmed in game.
- Before starting the next stage, `git pull` and take the current remote state into account.
- No force push, no merge to `main`, no branch deletion, no conflict resolution that overwrites the other agent's changes; on conflict, stop and report.
- If work is interrupted, leave the project consistent and record the continuation point in `WORK_STATE.md`.
- Update `validation/NEXT_ACTION.md` only for a new or amended user command; append amendments, never drop original requirements.

## Authority and precedence

1. The user's current explicit instructions.
2. This file.
3. `validation/NEXT_ACTION.md` (current command: P0 AUTONOMOUS COMBAT RECOVERY REV2).
4. Requirement sources: `validation/requirements_b18/` (`MASTER_REQUIREMENTS.md` - 50 original requirements; `IMPLEMENTATION_BATCHES.json` - 60 batches; `IMPLEMENTATION_WORK_QUEUE.json` and `units/` - 63 units; `IMPLEMENTATION_STATE.json`; `INVENTORY_POLICY.md`; `DEFERRED_PENANCES.json`) and `docs/COMBAT142.md`.
5. `docs/history/` - earlier instructions, checkpoints and reports. Historical only: where it conflicts with items 1-4 (ZIP packaging, archive hashes, authorized offline fixtures, "verify snapshot" steps, OFFLINE-NNN workflow), it is superseded. Its requirements and denominators remain part of scope unless explicitly withdrawn.

Never shrink scope: all 50 original requirements, 60 batches, 63 units, deferred penances and original acceptance denominators remain. Reference existing sources instead of copying large documents.

## Overriding project requirements

Details are in `validation/NEXT_ACTION.md` and the requirement sources; this list does not replace them.

- Real in-game effectiveness is the top priority.
- Combat systems are fully autonomous.
- Remove artificial blockers, excessive restrictions and unjustified vetoes. Keep only real native limits, real risk, focus/authorization and deliberate physical player control.
- InformationOverload is the primary source of real combat-effectiveness measurement.
- Use rechargeable F/G abilities and melee specials aggressively.
- Keep specials active without unjustified ON/OFF oscillation.
- The current situation takes precedence over future threats.
- Deliberate manual control takes precedence over automation.
- Respect the real constraints of native game mechanics; verify them in native source rather than guessing.
- BetterInventory is frozen: do not change its bytes.
- No optimization or refactoring for its own sake. Do not split large files.

## Native source - READ ONLY / ON DEMAND

- Keep the full `native_source/` tree in the repository. Never edit, move or delete it.
- It is read-only reference material. It is excluded from default searches by `.ignore` (honoured by ripgrep, Claude Code Grep/Glob and Codex).
- Do not read or analyze it wholesale, and never at session start.
- Open only the fragments a specific task needs: a known path, or a targeted search such as `rg --no-ignore -n 'ActionDauntlessWhip' native_source/Darktide-Source-Code-1.14.3/scripts`.
- When a native mechanic matters, verify it there instead of guessing. Targeted access is always allowed.
- Default analysis scope: production code in `install/mods/`, current requirements and documentation.

## Tests and validation - forbidden by default

Do not run tests, validation, compilation, syntax checks, simulations, correctness audits, harnesses or SHA256 checks, and do not create new tests or validation mechanisms, unless the user gives a separate explicit command for that run. Keep existing tests, harnesses (`validation/harness/`), manifests and tools unchanged. Commands in `docs/START_HERE.md`, `validation/RUN_OFFLINE.md` and `validation/LIVE_TEST_PLAN.md` are for the user or external reviewers only.

## Engineering invariants (production Lua)

- Target LuaJIT / Lua 5.1 and the real DMF interfaces. At most 55 upvalues per function; respect local and compiler limits, loader behavior and existing closure/return contracts. Reuse shared controllers, observers and schedulers; no second controller.
- Read actual native signatures, call sites and lifetimes. Revalidate ownership and context generation before mutation. `pcall` does not protect against native access violations. Release synthetic input when ownership ends.
- Preserve the shared 3 ms cooperative planner budget, bounded queues/memory/telemetry, manual controls, idempotent hook registration and teardown.
- Keep English and Polish UI/settings in sync (identifiers, defaults, tooltips, migration). ASCII hyphen-minus in project-owned comments, docs and in-game text.
- Preserve line endings, native identifiers, third-party bytes, SimpleAssets ordering and frozen components (BetterInventory, SmartRecoil unless a task names it).
- Never commit raw game logs or private data.

## Context economy

Targeted `rg`/`grep` with paths, partial reads with line ranges, short notes. `validation/requirements_b18/*.json` and `docs/history/WORK_STATE_TO_REV2.md` are large: query specific keys or sections only.
