# A10-FIXTURE-RECONCILE

Class: ACCEPTANCE_INFRASTRUCTURE; priority: P0-ACCEPTANCE; batch: DEV_49

Historical failure source reconciliation without rerun

Requirements: 21, 24, 26, 27, 42, 49, 50.

Read `A10-FIXTURE-RECONCILE.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Read exact 22 historical failure entries, keep real fixture dependencies already present, preserve actual production assertion and corrected Staff acyclic/shallow snapshot. Inspect latest source before changes; no dummy PASS.

2. For eight historical assertion failures use actual current production/native ownership path and existing corrected shared units, reconcile fixture if wrong only with source proof. Do not fix by merely weakening expectations. Record each historical identity and source disposition (resolved in source/remaining change/insufficient evidence), never claim rerun.

3. Integrate with the existing current_acceptance18.py and existing actual helper/fixture owners; do not add a competing runner.

## Provenance
- acceptance/ACCEPTANCE_AUDIT.md

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.
