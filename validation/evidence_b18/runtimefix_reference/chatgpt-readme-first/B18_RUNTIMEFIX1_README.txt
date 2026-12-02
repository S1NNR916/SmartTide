SMART FAMILY 1.4.3 - B18-2 RUNTIMEFIX1
Build: R9_SMM_143_FIX_B18_RUNTIMEFIX1
Source SHA-256: d1ed0ac1588b8668c316955a977c686dc552d028b0b72cfbb6fbbbfc01daf484

Installation: close Darktide completely. Back up the existing mods folder and DMF settings.
Full install: unpack the archive and copy the contents of its wrapper folder into the Darktide game directory.
Patch: unpack directly into the game directory (where mods exists); overwrite files. Use patch only for the exact supplied B18-2 install tree. If unsure, use full install. Do not delete saved DMF settings.

Changed Lua files: SmartAbilitiesActionCoordinator.lua, DMF io.lua, AutoTitleContinue.lua. BetterInventory.lua changed only the release fingerprint marker.
SmartAbilities: group 12 stable helpers once; callback drops from 64 to 53 Lua 5.4 upvalues (63 to 52 excluding _ENV). Original function body unchanged apart from helper access paths. No combat policy or input ownership change.
DMF: report real compiler diagnostics, close files before executing, accept UTF-8 BOM for compiled source while preserving raw reads.
AutoTitleContinue: remove only the stale StateSplash continue callback from the previous context/deleted owner after StateTitle is active. Other callbacks untouched.

Expected startup log: SMARTABILITIES_RUNTIMEFIX1 coordinator_started=true
Optional when stale callback exists: AUTOTITLE_RUNTIMEFIX1 stale_splash_callbacks_removed=1

Targeted offline tests PASS. Full Lua 5.4 syntax scan 942 files, 0 errors. No native LuaJIT or live game test. B18 remains PARTIAL. The supplied B18-2 archive contained 8 mismatches against its historical manifest; this fix uses actual uploaded bytes and recalculates both identity and manifest. Previous validation files/claims are historical, not evidence for this exact build.
See B18_RUNTIMEFIX1/REPORT.json for scope, hashes, diffs and tests.
