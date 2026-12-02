R9_SMM_143_FIX_B18_RUNTIMEFIX2
Full install: unpack inner folder contents into the Darktide game directory after backing up mods, with the game closed.
Only SmartPuzzleSolver visibility check changed; prior RuntimeFix1 preserved.
Crash: closest-raycast return 4 is surface normal; do not call Actor.unit on it. Use native distance comparison and positive target identity from all-hit tuples.
Startup marker: SMARTPUZZLESOLVER_RUNTIMEFIX2 scanner_los=native_distance_only closest_normal_actor=false
Offline mock tests: 18 cases PASS; production Lua 5.4 syntax 942/942. No game/LuaJIT test. Earlier documentation and validation are historical.
Test rerun (Lua 5.3): lua chatgpt-readme-first/B18_RUNTIMEFIX2/TEST_RUNTIMEFIX2.lua mods/SmartPuzzleSolver/scripts/mods/SmartPuzzleSolver
