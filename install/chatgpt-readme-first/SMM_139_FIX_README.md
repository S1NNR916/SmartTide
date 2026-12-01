# Smart Family 1.3.9 - PARTIAL candidate

Build: `R9_SMM_139_FIX_B1`
Source fingerprint: `4c696341fd2ac5b928083e3999e8287a12a00d16ab7f5567c859339be114ebdd`
Base: `a14aba76b5ce408d8feda5e591de4ac4099856a5d48e31351e0aeb7deeaefe41` / `8c91dd0f9cd96f7acbb76e08407727674b4387676bf3b167ed04308bb2927880`
Native source archive SHA-256: `ea7fcdff8082f81cc37c15f997b288d35fb3d80c10ec0882581ea950662b10ef`

Release gate: **PARTIAL / NOT RELEASE_PASS**. Live verification: NOT_RUN.

## Executed
- 10 functional Lua files; +443 / -90 lines (unified diff). BetterInventory release marker excluded.
- Lua 5.4 syntax: 942/942 files in both versions.
- Targeted production-function fixtures: baseline 15 PASS / 14 FAIL / 1 fixture ERROR; candidate 30 PASS / 0 FAIL / 0 ERROR.
- 14 baseline fixture FAIL -> candidate PASS; no baseline PASS became FAIL in this limited suite.
- Both input installer copies equal; base fingerprint and CRC checked. Native source CRC checked. Production patch `git apply --check` passes against untouched baseline.

## Limitations
These are production-function fixtures, not a game engine run. Native admission, action component changes, geometry and timing are supplied as fixture inputs. Actual ActionSweep observer reset/exit callbacks and the finish policy are invoked; the full Core arbiter, actual native ActionInputParser and per-Mk production pipeline are not executed. No measured `finish_sweep_frames` result. Previous 137/138/NEXT58 validation archives and LuaJIT runner are unavailable. No current live console evidence. SmartAiming's 138 ranged special implementation is unchanged, not runtime revalidated. P1 not changed. The 138 denial fixture error is excluded from the failure-to-pass count. No claim of completed P0 or release-grade regression.

See `TEST_SUMMARY_139.csv`, `OPEN_ISSUES_139.csv`, `WEAPON_MATRIX_139.csv`, `LIVE_TEST_PLAN.md`, `RUN_OFFLINE.md`, and raw logs.
