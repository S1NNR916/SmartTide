# R9_SMM_140_FIX_B1 - PARTIAL

Base FULL INSTALL 139 SHA-256 378f70b496db0caf91df885da5c9094e84e9c7b1ada579fc6f81a845c58d6adb; source fingerprint 4c696341fd2ac5b928083e3999e8287a12a00d16ab7f5567c859339be114ebdd. Source fingerprint 140: d5b3810eccaceed3d29f1374b6f1cf5bf6f952467146c24da9ff9fdf7d5086f5.

## Actual results
- 7 functional Lua files, +89/-23 lines (production diff); 942/942 Lua 5.4 syntax checks both builds.
- Same test140 runner: 139 36 PASS / 7 FAIL / 0 ERROR; 140 43 PASS / 0 FAIL / 0 ERROR. 30 historical targeted cases rerun; 13 additional cases. Seven failing cases include two integrated variants of the same initial-neutral defect, not seven independent defects.
- Repaired historical 138 missing fixture dependency: rerun FAIL (actual executor denial expectation not met); original ERROR kept in historical139/results138.txt. This is not a new 140 repair.
- Actual production arbiter and Core callback accept qualifying owned sweep in both versions. Existing finish policy unchanged.
- Actual native combataxe_p1_m3 definitions from supplied native source, actual ActionInputParser and ActionHandler, production executor, real native ActionSweep reset/window/exit methods and production observer, actual Core callback/arbiter, finish counter=1, actual native ActionHandler completion and next Core automatic start. Baseline 139 stops at pending neutral root. No active observer entry or final native ACK hand-written.
- Integration fixture boundaries: selected plan and target/geometry, engine network type info bounds, player input-service/cache, noncombat engine extensions, action object animation/physics, damage/talent/asset data not needed for action graph. Native ActionSweep full engine object not instantiated. Core callback is executed at finish and next start; offensive frames call actual executor and final settlement directly. No real-world damage or hit outcome claimed.
- Ranged special configuration/migration and all other mod files unchanged. No native game parameters edited.
- Five interleaved CPU/heap proxy pairs for stable reservation expiry, no FPS claim.

## Release gate
INTEGRATION_FIXTURE_VERIFIED for one weapon; PRODUCTION_FUNCTION_VERIFIED for targeted tests. NATIVE_ENGINE_REQUIRED and LIVE_REQUIRED for actual game behavior. Full Core/weapon/regression matrix remains incomplete. This is a controlled candidate, not full P0 PASS.

Missing 137 and NEXT58 validation archives after checking mounted workspace and library searches. No archived binary executed. Historical console from 2026-11-23 documents finish zero, not a 139/140 LIVE test. See OPEN_ISSUES_140.csv and LIVE_TEST_PLAN.md.
