# SmartTide · Smart Family 1.4.3

B18 is a development candidate on `smartfamily-143-b18`. The Git commit identifies the tracked code. The private acceptance input records the assembled source, harness, native tree and dependency identities. The independent reviewer uses only the current candidate.

- `install/` contains the production modpack.
- `validation/` contains the canonical harness, requirement inventory and saved evidence.
- `native_source/Darktide-Source-Code-1.13.4/` is the pinned immutable native reference.

## Private B18 install with Simple Assets

Information Overload 1.1.2 CUSTOM_LOCAL_MORTIS REV2 and its local Havoc gallery live in `install/mods/InformationOverload/`. For a private install, assemble the complete tree with the supplied Simple Assets 2.0.1 archive from deluxghost:

```sh
python3 validation/assemble_local18.py \
  --simple-assets-zip '/path/to/SimpleAssets 1008 2.0.1 2026-10-25T21-18Z iYOupY3CK.zip' \
  --out .local/b18-local/install
```

Use a fresh destination for each assembled checkpoint. The assembly checks the archive SHA-256 `c8187626c421737d30575786220b7e0874fafd7e0052bfdeb91ed6827279dae2`, copies all 40 official files into `mods/SimpleAssets/`, and inserts the load-order entry before `InformationOverload`. The Git source tree has 52 active mods and 55 physical folders including base, DMF and inactive AuspexHelper. The private assembly records its actual active mod, physical folder and Lua counts. Keep the official archive and local assembly private. The tracked checkout uses the native gallery image fallback when Simple Assets is unavailable.

The private acceptance ZIP includes Simple Assets and its original DLL, the complete installation, pinned native source and the standalone current-only runner. The external reviewer can use it without GitHub access after downloading the ZIP. Its manifests identify the exact assembled bytes and its initial validation state is `NOT_ATTEMPTED`. [Development policy](AGENTS.md) · [Current checkpoint](validation/WORK_STATE.md) · [External runner](validation/RUN_OFFLINE.md) · [Evidence status](validation/STATUS.md)
