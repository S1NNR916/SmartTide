# B18 implementation workflow

Use `IMPLEMENTATION_BATCHES.json` for the 60-batch dependency order, `IMPLEMENTATION_WORK_QUEUE.json` and `units/<id>.json` for coupled contracts, and `IMPLEMENTATION_STATE.json` for current dispositions. Resolve source conflicts against exact native 1.14.3 and production callers. Apply linked policy and acceptance definitions only to affected work.

Update the affected unit state, `../CURRENT_SCOPE_143.json` and the concise `../WORK_STATE.md`. Verify the current snapshot against the supplied archive and regenerate its current identity; commit and push coherent functional changes on offline-142. See `../../AGENTS.md` for validation authority, pinned bytes and engineering requirements. `DEFERRED_PENANCES.json` records deferred objectives and remains part of original scope.
