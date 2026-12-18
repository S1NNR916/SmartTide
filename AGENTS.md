# SmartTide - shared rules for Claude Code and Codex

SmartTide: cooperating Lua mods for Darktide (Smart Family 1.4.3 B18) in `install/mods/`. Branch `offline-142`. Native reference: `native_source/Darktide-Source-Code-1.14.3` (pinned `185d23f0`).

## Session start and context economy

1. `git pull --no-rebase origin offline-142`. Unexpected local changes or a conflict: stop and report.
2. Read only `AGENTS.md`, `validation/WORK_STATE.md`, `validation/NEXT_ACTION.md`.
3. "Kontynuuj aktualny plan projektu" = the continuation point in `WORK_STATE.md`, executed under `NEXT_ACTION.md`.
4. Read requirement detail only for the current task, with its dependencies: `validation/ACTIVE_REQUIREMENTS.md` (by section), `validation/requirements_b18/` (query keys, `units/<id>.json`), `docs/COMBAT142.md`.
- Do not re-analyze the whole repository or re-read project history; do not repeat analyses whose results are still current (check `git log`, `docs/CHANGELOG.md`, `docs/COMBAT142.md`, the CSV catalogs in `docs/`).
- Targeted search by function, class or symbol name; read line ranges; never load large Lua files whole repeatedly. Work from the diff against the previous state.
- Large logs: filter, count and extract events with line numbers locally; never load a whole log repeatedly; never commit raw or private logs.
- No long reports after each change; do not repeat requirement text in replies. Record findings in the repository so the next agent need not rediscover them. Keep one implementation plan.
- Saving context never justifies skipping a binding requirement or a needed code dependency.

## Native source - read only, on demand

Keep `native_source/` complete; never edit, move or delete it. It is excluded from default search (`.ignore`). Never scan or index it at session start. Open specific functions, templates and classes when needed (`rg --no-ignore -n 'Name' native_source/...`). When a game mechanic is not known, verify it there instead of guessing; it is the authority on real mechanics (mind the game version).

## No tests or validation by default

No unit, integration or synthetic tests, harnesses, simulations, compilation, syntax checks, formal validation, SHA256 checks or correctness audits beyond the current problem, and no new tests or validation mechanisms, unless the user gives a separate explicit command. Keep existing tools, harnesses and manifests unchanged. Code, native-mechanic and real-log analysis is allowed and required. The user judges effectiveness in game; never mark anything confirmed in game without a user log or report.

## Commit and push (both agents, no approval needed)

After each larger, logically complete change: update the short `WORK_STATE.md` and `NEXT_ACTION.md`, the affected status fields (`requirements_b18/IMPLEMENTATION_STATE.json`), add a short Polish entry at the top of `docs/CHANGELOG.md`, commit with a concrete message, push to `offline-142`. Do not wait for the end of a session or plan; no per-edit commits; no tests before push. Pull before each stage. Never force-push, merge to `main`, delete branches, rewrite history or overwrite the other agent's work; on conflict stop and report. On interruption leave a consistent state and the continuation point in `WORK_STATE.md`. Start documents stay short: no change history in them.

## Authority

1. The user's current explicit instructions. 2. This file. 3. `validation/NEXT_ACTION.md` and `validation/ACTIVE_REQUIREMENTS.md`. 4. `validation/requirements_b18/` and `docs/COMBAT142.md`. 5. `docs/history/` (historical; superseded where it conflicts, e.g. ZIP packaging, archive hashes, offline fixtures, OFFLINE-NNN workflow, but its requirements and denominators stay in scope unless withdrawn).

Never shrink scope: 50 requirements, 60 batches, 63 units, deferred penances and acceptance denominators stay. Do not raise progress counters without real completion. New or amended user commands go into `ACTIVE_REQUIREMENTS.md` (newest first, verbatim) and are summarized in `NEXT_ACTION.md`.

## Project priorities

Real in-game effectiveness first. Combat systems fully autonomous; remove artificial blockers, excessive restrictions and unjustified vetoes; keep real native limits, real risk, focus/authorization and deliberate player control (manual control wins). Current threat before future threat. Use rechargeable F/G and melee specials aggressively; no unjustified special ON/OFF oscillation. InformationOverload is the primary measurement source. BetterInventory frozen (no byte changes); SmartRecoil frozen unless a task names it. No refactoring or optimization for its own sake; do not split large files; no parallel engines, input owners, decision systems or collectors.

## Production Lua invariants

LuaJIT / Lua 5.1 and real DMF interfaces; at most 55 upvalues per function; respect local/compiler limits, loader behavior and closure/return contracts. Read real native signatures, call sites and lifetimes; revalidate ownership and context generation before mutation; `pcall` does not stop native access violations; release synthetic input when ownership ends. Keep the shared 3 ms planner budget, bounded queues/memory/telemetry, idempotent hooks and teardown. English and Polish UI/settings in sync. ASCII hyphen-minus in project-owned comments, docs and in-game text. Preserve line endings, native identifiers, third-party bytes and SimpleAssets ordering. Never commit private data.
