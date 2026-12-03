# SmartTide · Smart Family 1.4.3

B18 is a development candidate on the private `smartfamily-143-b18` branch. Download the ZIP for the exact B18 commit from GitHub. It contains the complete install, pinned native source, current identity records and external runner.

- `install/` contains the production modpack.
- `validation/` contains the canonical harness, requirement inventory and saved evidence.
- `native_source/Darktide-Source-Code-1.13.4/` is the pinned immutable native reference.

## Simple Assets in the private B18 checkout

Information Overload 1.1.2 CUSTOM_LOCAL_MORTIS REV2 and its local Havoc gallery live in `install/mods/InformationOverload/`. The branch contains all 40 original Simple Assets 2.0.1 files from deluxghost under `install/mods/SimpleAssets/`, including `bin/simple-assets-runtime.dll`. The input archive SHA-256 is `c8187626c421737d30575786220b7e0874fafd7e0052bfdeb91ed6827279dae2`. Simple Assets loads immediately before Information Overload. The user confirmed the author's permission for this private repository. [Official dependency](https://www.nexusmods.com/warhammer40kdarktide/mods/1008?tab=files)

The downloaded ZIP is self-contained and starts with validation status `NOT_ATTEMPTED`. The external reviewer uses the ZIP without GitHub access or manual dependency assembly. [Development policy](AGENTS.md) · [Current checkpoint](validation/WORK_STATE.md) · [External runner](validation/RUN_OFFLINE.md) · [Evidence status](validation/STATUS.md)
