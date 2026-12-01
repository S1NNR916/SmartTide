# SmartTide · Smart Family

```text
VERSION = 1.4.3
BUILD   = R9_SMM_143_FIX_B18
```

- `install/` contains the B18 development candidate, including bundled mods and their installation files.
- `validation/` contains the existing harnesses, benchmarks, raw execution logs, and reports.
- `native_source/Darktide-Source-Code-1.13.4/` contains the pinned Darktide 1.13.4 reference. Treat this tree as read-only during development.

## B17 baseline archive integrity

| Original archive | SHA-256 | Files | Extracted bytes |
| --- | --- | ---: | ---: |
| `MODPACK_HOTFIX146_27_SMARTFAMILY_NEXT68.1_R9_SMM_143_FIX_B17_FULL_INSTALL.zip` | `61e7b391dff972f6aec025efa3874cfbd64d73d4bcf90d224ee132ad112cac7e` | 1,151 | 26,928,677 |
| `SmartFamily_NEXT68.1_R9_SMM_143_FIX_B17_VALIDATION.zip` | `b9572922cbd393c6fb0fc1c8cf2f750cc4a7f378c7e81400d35f47b203f13326` | 15,044 | 171,112,823 |
| `Darktide-Source-Code-master.zip` | `ea7fcdff8082f81cc37c15f997b288d35fb3d80c10ec0882581ea950662b10ef` | 10,556 | 173,783,948 |
| Total | | 26,751 | 371,825,448 |

All ZIP CRC checks passed. Each extracted path, file size, and SHA-256 matched its archive entry. The supplied native ZIP has a generic filename and its SHA-256 matched the expected Darktide 1.13.4 archive. Its files were verified against an independent per-entry inventory.

The main installation manifest matched all 1,150 entries. The validation manifest matched all 15,043 entries. The additional installation source inventories from builds 139 through 143 were also checked against the B17 installation.

| Source inventory | Matches | Mismatches |
| --- | ---: | ---: |
| SMM 139 | 978 | 41 |
| SMM 140 | 978 | 41 |
| SMM 141 | 982 | 37 |
| SMM 142 | 985 | 34 |
| SMM 143 | 1,018 | 1 |

The SMM 143 mismatch is `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory.lua`, relative to `install/`. Its contents match both the installation archive entry and the main installation manifest. All manifests were preserved byte for byte.

## Development status

B18 is a development candidate. The original B17 import and its validation evidence remain in commit `59ef25b6c27cf2a7cad1c232b21328eb749165e7`. B18 evidence retains the production and harness identities of the recovered runs.

See the [work state](validation/WORK_STATE.md) for the current checkpoint and [offline validation](validation/RUN_OFFLINE.md) for focused development commands.
