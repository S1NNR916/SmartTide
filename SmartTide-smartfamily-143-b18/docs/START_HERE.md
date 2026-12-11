# Smart Family 1.4.3 B18

Continue from the latest verified `smartfamily-development` commit against exact native 1.14.2. The original OFFLINE-79 archive is retained in the repository's `inputs/` directory and the immutable import is on `offline79-base`. See [`WORK_STATE.md`](../validation/WORK_STATE.md) for the next eligible work and blockers and [`candidate_identity.json`](../validation/candidate_identity.json) for the current source identity.

- Replacement and global progression follow [`INVENTORY_POLICY.md`](../validation/requirements_b18/INVENTORY_POLICY.md). Use the existing assignment, reference migration, acknowledged retirement and account arbiter owners.
- Advance eligible original and migration work independently. Read the selected [`unit contract`](../validation/requirements_b18/units/), [`implementation state`](../validation/requirements_b18/IMPLEMENTATION_STATE.json), [`batch dependencies`](../validation/requirements_b18/IMPLEMENTATION_BATCHES.json), [`work queue`](../validation/requirements_b18/IMPLEMENTATION_WORK_QUEUE.json), and [`migration queue`](../validation/migration_114/MIGRATION_WORK_QUEUE.json).
- [`Current scope`](../validation/CURRENT_SCOPE_143.json) and [`acceptance requirements`](../validation/requirements_b18/ACCEPTANCE_REQUIREMENTS.md) define proof obligations. [`AGENTS.md`](../AGENTS.md) governs development and the external validation boundary.

When an installation package is requested, package statically from the isolated worktree (Python 3.11+):

```sh
python validation/package_current18.py --baseline /path/to/input.zip --baseline-sha256 <VERIFIED_INPUT_SHA256> --checkpoint <NEXT_CHECKPOINT> --checkpoint-date YYYY-MM-DD --out /path/to/output.zip
```

Use the actual next checkpoint and date. The command refreshes current identities and verifies every archived file. It does not execute acceptance.

OFFLINE-76 used the explicit one-time migration flags `--native-migration-archive /path/to/Darktide-Source-Code-1.14.2.zip --native-migration-sha256 8e4d4039ed7a28c0e4bcf8486dc32dba0f462313d9b99d43073bbff55066bbd8` with the exact OFFLINE-75 baseline. Subsequent unchanged-native packaging requires neither flag and checks the active pin against its predecessor.
