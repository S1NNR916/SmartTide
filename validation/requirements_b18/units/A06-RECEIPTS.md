# A06-RECEIPTS

Class: ACCEPTANCE_INFRASTRUCTURE; priority: P0-ACCEPTANCE; batch: DEV_46

Authenticated exact execution receipts, resumption and determinism

Requirements: 42, 49, 50.

Read `A06-RECEIPTS.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Implement shared exact expected invocation manifest and durable atomic per-case result using existing helpers. Identity includes archive/source/raw install/harness/native/runner/toolchain/version/config/seed/env/args/run epoch/suite/scenario. Preserve raw receipts and prior attempts.

2. Reparse exact unique raw markers in verified_direct, verify_case_row, benchmark_rows and verified_stage. Reject duplicate/unknown marker, mismatched key, exit/timeout contradiction and stale identity. Use existing direct parser, not a second inconsistent parser. Retain the current complete-checkpoint fix.

3. When reusing direct evidence in ranged scope preserve original occurrence ID; never mint a second occurrence. Resume only unfinished exact current invocations. Report-only does not execute.

4. Freeze seven original determinism variants via existing planner, exact args/env/order/seed, complete isolated reference and completion/exit/750-frame/48-transition evidence where required; compare normalized exact ledgers only after both complete.

5. Integrate with the existing current_acceptance18.py and existing actual helper/fixture owners; do not add a competing runner.

## Provenance
- acceptance/ACCEPTANCE_AUDIT.md

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.
