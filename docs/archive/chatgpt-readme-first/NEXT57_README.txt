SMART FAMILY NEXT57 / Lua heap pressure and catalogue traffic repair
PARTIAL / LIVE NOT_RUN. Preserve all settings and journals. Install with game closed.
Expected: NEXT57_SOURCE_ID release=SMARTFAMILY_NEXT57 source_sha256=60de7d899d4e05ac0f98bfddb4ad80c1767c3ceb5d00160c0e7f2cb9a04561b6
MEMORY57: GC_COUNT telemetry, pause new BetterInventory work at 704 MiB; resume below/equal 640 MiB after 30 s. Not a native allocator reading; no forced GC or heap resize. In-flight native readbacks still run.
CATALOG57: compact shared catalogue targets, 48 owned master groups per batch, TTL 300 s, targeted claim/trait invalidation. XP-only sacrifice preserves catalogue. Fresh offer batch retained.
MENU56 / OWNED55 / MIGRATION32 / ROUTE34: existing explicit-owner collection and retirement safeguards remain. 5 s between progress cycles, 120-600 s no-progress backoff, 90 s minimum between store scans.
No live proof of OOM elimination. Full paid crafting in menu remains unimplemented. See validation archive for tests and scope.
