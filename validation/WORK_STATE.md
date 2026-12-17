# WORK_STATE - offline-142

Updated 2026-12-17. Active command: `validation/NEXT_ACTION.md` (P0 AUTONOMOUS COMBAT RECOVERY REV2). Previous long-form state: `docs/history/WORK_STATE_TO_REV2.md`.

## Baseline

- Import of OFF142: `aeffb684`. Native reference 1.14.3 pinned at `185d23f0`. Combat changes since then: `docs/CHANGELOG.md`, `docs/COMBAT142.md`.
- No client run, account operation, formal acceptance or release approval after the REV2 fixes. BetterInventory and SmartRecoil unchanged since import.
- Archived plan (paused by P0, scope unchanged): 60 batches / 63 units / 50 requirements, progress 31/63 units, 29/60 batches; current batch DEV_27 (unit R01-CONTACT, 5/29), Novitiate 0/6. Source: `requirements_b18/IMPLEMENTATION_STATE.json` (`progress`, `current_work`) and `requirements_b18/SOURCE_REVIEW_143.csv`.

## REV2 - done (source only, not verified live)

| Commit | Area |
|---|---|
| `38c265c`, `20615ea` | Crowbar: native priority, generated post-toggle chains, stable victim and verified flag change |
| `2afb82a` | REV2 tracking; native activation/toggle observed through read proxy and handler writer |
| `0024b7f` | F/G: Sister Syringe slot transitions, Whip native cone opportunity, delegated-combat gaps instead of MANUAL_OWNER veto |
| `204c13c` | Melee: point-blank Mk sweep acquisition, retained witnessed windups, legal basic roots on optional planner expiry |
| `486fa97` | Defense: replicated net flight, crossing disablers (Trapper, Mutant) beyond stale target IDs |
| `5dbe292` | Manual ownership: guard, camera and reload yield to deliberate sprint edges |
| `bb70158` | Defense: native push geometry, Poxburster contact separated from post-push escape |
| `12c716d` | Aiming: single-shot aim held through native emission, current threats ahead of optional scans |
| `de39294` | Melee specials: chainsword activation primed and retained into held special sweeps |

## REV2 - remaining

Verify each against current code before acting; counts are from `docs/COMBAT142.md`.

1. Guard with ranged weapon equipped: "no plan" 164 / 168 of 210 / 187 guard considerations.
2. Mutant charge: runtime Mutant at .97 m, .035 TTI rejected as nonlocal (log 14908-09); caught during a dodge started .160 earlier (15682-83). Check what `486fa97` already covers.
3. Dodge: local rejections 50 / 213, "no request" 405 / 422; hard retry, 360 dodge, critical guard, push, parry and counter paths reported zero.
4. Melee planner: veto 76 / 43, no turn 78 / 9, melee camera assist 14 / 0, R8 eligibility 0.
5. Melee specials beyond chainsword: special attack / push follow-up for other templates (DEV_27 typed effects overlap).
6. Stalls / Panic: observation only unless a Smart-mod cause is proven.
7. Docs: add commits `204c13c`..`de39294` to the REV2 section of `docs/COMBAT142.md` when next touching it.

## Next step

Start REV2 item 1 (guard plan with ranged weapon): locate the "no plan" path in `install/mods/SmartDefense/` and `install/mods/SmartCombatCore/`, confirm the native guard/block legality for ranged templates in native source (targeted), remove the artificial veto if native mechanics allow it. Then items 2-5. After items 1-5 hand the build to the user for a live session measured with InformationOverload.
