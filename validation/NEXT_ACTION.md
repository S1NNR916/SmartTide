# NEXT_ACTION - P0 AUTONOMOUS COMBAT RECOVERY REV2 / LIVE REGRESSION 2026-12-17

Status: ACTIVE. Branch `offline-142`. Live acceptance pending. Release not approved.

Source note: the original REV2 prompt was issued in a ChatGPT/Codex conversation and its full text was never committed. This file consolidates every part of it recorded in the repository (former `WORK_STATE.md` header from `2afb82a`, `docs/COMBAT142.md` REV2 section, REV2 commits) and the user's later amendments. If the user supplies the original text, append it verbatim under "Original text" without removing anything below.

## 1. Priority

P0 recovery on `offline-142` takes precedence over P1 and the archived development queue (DEV_27 and the remaining 60-batch DAG). This is a work priority only: no requirement, batch, unit or acceptance denominator is withdrawn. Keep the original denominators and BetterInventory bytes.

## 2. Trigger: live regression of 2026-12-17

Evidence and analysis: `docs/COMBAT142.md`, sections "Baseline", "Incident reconstruction", "Blocker decisions" (log SHA256 `bba0cb86...`, 18,525 lines, raw log not in Git). Key findings:

- F/G: 9844 scans, 4909 ready samples, 0 proposals, 0 native activations or spends across five missions (Syringe transition unknown, Whip no opportunity, MANUAL_OWNER gating delegated combat).
- Melee specials (chainsword_2h_p2_m1): special attack and push follow-up 0; low automatic native starts.
- Defense: Mutant charges caught or rejected as nonlocal; five nets seen-not-active; Poxburster/push handling; downs 8 / 15, deaths 0 / 3 in the long missions.
- Aiming: melee camera assist 14 / 0 in thousands of frames; sensor mostly empty; R8 eligibility 0.
- Main/renderer stalls and Panic pairs observed; no causal mod profile established.

## 3. Goal

Restore effective autonomous combat in real gameplay: defense, melee, specials, aiming and F/G must act on legal opportunities without artificial blockers, while deliberate manual control and real native limits win.

## 4. Mandatory rules (REV2 and later amendments)

1. Real in-game effectiveness is the top priority; full autonomy of combat systems.
2. Remove artificial blockers, excessive restrictions and unjustified vetoes. Blocker classes (from `docs/COMBAT142.md`):
   - A: veto only for native legality, actual risk, focus, authorization and deliberate physical control.
   - B: ranking / re-evaluation only (e.g. Faith time estimates), never a veto.
   - C: observation only.
   Idle input never requires a key press to unlock an enabled action. Distinguish rejected legal opportunities, ineffective executions, no legal reaction and insufficient evidence. No second controller.
3. InformationOverload is the primary source of real combat-effectiveness measurement (damage, downs, deaths, kills). Smart-mod counters do not measure accuracy or effectiveness by themselves.
4. Use rechargeable F/G abilities and melee specials aggressively.
5. Keep specials active without unjustified ON/OFF oscillation; do not rearm mid-animation or toggle a changed stance.
6. The current situation takes precedence over predicted future threats.
7. Deliberate manual control takes precedence (physical edges, sprint, holds); raw buttons alone do not prove automation.
8. Respect real native mechanics; verify in `native_source/` (targeted reads only) instead of guessing.
9. BetterInventory is frozen. SmartRecoil unchanged unless a task names it.
10. No optimization or refactoring for its own sake; no splitting of large files.
11. No tests, validation, compilation, simulation, audits or SHA256 checks without a separate explicit user command (amendment of 2026-12-17; supersedes earlier REV2 commits that extended fixtures under `validation/harness/`).
12. Each coherent fix: separate commit on `offline-142`, update `validation/WORK_STATE.md` and `docs/CHANGELOG.md`.

## 5. Work areas

Recovery state per area is tracked in `validation/WORK_STATE.md`. Areas: F/G (Dauntless Syringe, Whip, Banner, Buff Drone, delegation), melee planner and sweep acquisition, melee specials (chainsword, maul, Crowbar), defense (dodge vs Mutant, nets/Trapper, Poxburster, push, guard), aiming (melee assist, ranged priority, single-shot hold), manual-override/sprint ownership, and stalls (observe only unless a Smart-mod cause is proven).

## 6. Exit

Recovery ends only after the user's live session with InformationOverload data shows the regression resolved. Until then the archived queue (`validation/requirements_b18/IMPLEMENTATION_STATE.json` -> `current_work`) stays paused.

## Original text

(not available in the repository)

## Amendments

- 2026-12-17: Repository organized for alternating Claude Code / Codex work (`AGENTS.md`, `CLAUDE.md`, this file, `WORK_STATE.md`, `docs/history/`). Native source read-only and on demand. Tests and validation require a separate explicit command.
