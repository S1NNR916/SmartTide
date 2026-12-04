# R03-PLASMA-PLAN

Class: PRODUCTION; priority: P2; batch: DEV_38

Existing native quick/charged single-target forecast is useful but native_plan28 209-211 rejects cluster/moving, plasma_m2_group 145 excludes M1, choose 175-187 uses M2-only group proxy from current action, and active brace 596-638 only compares earlier goal rather than legal current release versus continued heat/TTK. native_plan28 243 rejects valid positive native action scale below1 before native clamp. Current .87 fallback and conservative thresholds are not universal native rules. Actual native M1 and M2 share charge template names but have distinct effect profiles.

Requirements: 3, 4, 6, 8, 23, 24, 26, 27, 44, 47.

Read `R03-PLASMA-PLAN.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. Refactor existing native_plan28 add helper, not new planner. Resolve actual quick/brace action names and actual template_charge(ext,action) (both use M1 names). Compute positive finite action scale using ActionHandler._calculate_time_scale native additive buffs, network/gameplay clamps; accept valid scale<1 instead of unconditional rejection. Use current action.start_t and native chain_time .75 scaled as native handler validates, actual charge duration/up stat/min/max. Candidate at earliest legal release fraction (native floor) in existing bounded set, deduplicate alongside existing partial/full. Preserve native direct fully_charged cap and use actual selected charge fraction, no universal fixed %. Reject unavailable inputs.

2. Extend existing SmartHeatPolicy.plan_native28 with per-option bounded native geometry/effect value from actual quick/charged fire_configuration. Reuse shared validated frontier/native profile and _plasma_damage_forecast28; do not compare a charged candidate using current quick group proxy. Remove categorical M1 group exclusion only when exact native M1 demolition/exit profile supports it; M2 uses exact armor-conditional tables and distinct light/charged effects. Moving targets require fresh first-hit and bounded actual timing, otherwise existing fallback. Keep single-target 1/2-action TTK and native continuation checks, not a new global scheduler. Preserve conservative armor/occlusion/hitmass forecast and urgent/disabler quick priority.

3. In tick branch action_charge 596-638, after exact root admission and current heat/geometry, compare legal release now at actual fraction vs bounded next candidate/continued hold with remaining native heat and ammo, using existing native_plan28/Policy.cost/plan_native28; reuse current frozen snapshots only while valid. If ready earlier and equal/better expected outcome, update self.goal to legal current value; if safety/target loss, retire exact owned brace, never write false LMB as shot. Manual RMB assist must remain physical priority; no automated ownership of manual RMB. When native plan unavailable retain conservative existing fallback, not claim full adaptive proof.

4. Before synthetic commit revalidate actual action/slot/template/context, live native input, current charge fraction and actual ammo resource. Cost uses native elapsed charge and immediate shot, actual resolved buff values; if crit multiplier uncertain, retain conservative upper bound (do not assume free/reduced cost). Include existing guard_attack and SmartOverloads health/heat gates, do not weaken safety margins or native thresholds. Native reload/passive cooling/vent owner stays unchanged; R01-NATIVE-RECEIPT tracks actual heat/debit/vent outcome, not predicted cost.

5. Existing _weapon_aim_profile and damage forecast accept explicit actual current/candidate selected action; native_plan28 callers at idle and active brace share Policy.plan_native28 and current optional budget; no alternative writer or controller. Parent exact input/geometry/resource/terminal units are prerequisites.

## Provenance
- BATCH_RANGED_03_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.
