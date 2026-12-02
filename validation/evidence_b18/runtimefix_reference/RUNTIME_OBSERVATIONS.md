# RuntimeFix reference evidence

These observations describe supplied game logs and historical patch reports. This directory also preserves the supplied patch metadata and manifests for their original snapshots.

- Reference overlay SHA-256 `b74441b24d946efb6832b121f78d7116dee5d6462d04d317486b0408d3a77a25`.
- The RuntimeFix2 session used game 1.13.0-b819406. Its three recorded initialization markers are `SMARTABILITIES_RUNTIMEFIX1 coordinator_started=true`, `AUTOTITLE_RUNTIMEFIX1 stale_splash_callbacks_removed=1` and `SMARTPUZZLESOLVER_RUNTIMEFIX2 scanner_los=native_distance_only closest_normal_actor=false`.
- The engine failed in the hub after about 55 minutes. The Lua heap reservation was 1,073,741,824 bytes and the attempted 2,097,152-byte allocation required 1,075,838,976 bytes. Available system memory was approximately 27,705 MB. No allocation-owner stack identifies the leaking module.
- BetterInventory reported 451.2 MiB OPEN and 712.8 MiB PAUSED about 5.06 seconds apart. About 21.2 seconds later the engine logged the heap exhaustion assertion. GC_COUNT denotes Lua VM accounting. The allocator reservation is a separate measurement.
- The final pressure window included 38 crafting-metadata GET records and four gear-page GET records. Requests continued appearing after PAUSED. The log does not establish whether those records came from queued work or another producer.
- Reported title hook timing varies around title-world creation. One log places the hook roughly 3 ms after world creation and another places it roughly 34 ms before. The effect of focus remains unverified.
- Missing camo package, localization context and movement multiplier errors were also observed. Their causal relationship to the crashes is unestablished.
