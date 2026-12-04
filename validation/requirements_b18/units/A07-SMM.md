# A07-SMM

Class: ACCEPTANCE_INFRASTRUCTURE; priority: P4; batch: DEV_54

Exact SMM and replay evidence

Requirements: 32, 33, 34, 35, 36, 37, 50.

Read `A07-SMM.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Require exact unique 81 original SMM IDs, including exact 40 replay subset; verify actual marker, scenario identity, invocation, raw trace and exit. Reject duplicate/extra/malformed/missing evidence.

2. Use historical_evidence/HISTORICAL_FAILURES.json for exact ten failures. Preserve current native group reset fixture and versioned overlap/ordinal handling when correct. Reconcile only actual latest source gaps. Never rewrite historical raw traces or invent route. Preserve ?/? when unknown.

3. Integrate with the existing current_acceptance18.py and existing actual helper/fixture owners; do not add a competing runner.

## Provenance
- acceptance/ACCEPTANCE_AUDIT.md

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.
