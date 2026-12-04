# R04-THUMPER-VALUE

Class: PRODUCTION; priority: P3; batch: DEV_44

M2 actual projectile explosion uses selected native projectile and impact/fuse settings; SmartAoEValue.profile returns legacy fixed 3m proxy rather than source-typed selection. No missing projectile execution proved; improve conservative opportunity only.

Requirements: 3, 4, 6, 8, 47.

Read `R04-THUMPER-VALUE.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. ```json
{
  "function": "SmartAoEValue.native_profile / profile",
  "edit": "For exact selected ogryn_thumper_grenade_hip_fire or _aim projectile, resolve its supplied native impact/fuse explosion table and native charge/scale context if valid; use conservative lower bound of actual native radius table (not arbitrary 3m), distinguish close and outer profile, actual impact eligibility, no promised sticky/instant hit. If scale or actual impact unavailable, retain explicitly uncertain conservative fallback without effect credit beyond supported geometry."
}
```

2. ```json
{
  "function": "_evaluate_enemy / factor_for / choose",
  "edit": "Reuse current bounded validated candidates and native projectile trajectory; price conditional impact/fuse opportunity separately from direct launch/ordinary shot. No new world scan or native hook. Keep exact live projectile alignment as firing gate; projected area cannot confirm hit or terminal."
}
```

3. Current selected projectile mode from SmartFireCycle and existing intercept into native_profile; R01 receipt remains dispatch owner.

## Provenance
- BATCH_RANGED_04_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.
