# A04-JIT

Class: ACCEPTANCE_INFRASTRUCTURE; priority: P0-ACCEPTANCE; batch: DEV_47

Lua 5.4 syntax_ok alone admits direct/ranged/supplemental after missing/failed real LuaJIT. Performance gate has stricter prerequisite.

Requirements: 42, 43, 45, 50.

Read `A04-JIT.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- LuaJIT unavailable in development. No installation or execution. Required real LuaJIT 2.1 proof is external, not a development or packaging blocker.

## Consolidated change checklist

1. Require actual verified LuaJIT 2.1 version and current compile PASS before dependent execution (including direct, ranged, supplemental, determinism and performance as applicable). Preserve Lua 5.4 separately; never use its PASS to substitute.

2. Record absent/wrong version/failure/blocked precisely; no stale compile receipt from other bytes or unverified executable. In report/resume bind exact candidate/toolchain identity.

3. Current main stage guards and existing compile_luajit; keep existing runner and prerequisite ordering, not a second framework.

4. Do not execute or install LuaJIT in development; user reports unavailable. Actual external LuaJIT 2.1 full per-file/prototype coverage, project target <=55 upvalues and exit receipt distinct from Lua54. On later authorized external preflight unavailable -> BLOCKED_LUAJIT_UNAVAILABLE; no final dependent PASS. Optional separately authorized provisional Lua54 evidence explicitly nonfinal.

## Provenance
- SMARTTIDE_B18_FINAL_IMPLEMENTATION_WORK_QUEUE.json
- acceptance/ACCEPTANCE_AUDIT.md

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.
