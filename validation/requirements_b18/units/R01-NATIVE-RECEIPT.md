# R01-NATIVE-RECEIPT

Class: PRODUCTION; priority: P1; batch: DEV_17

ResponsiveTrigger.requested_start143 finite-prior branch enforces component/context/raw only when all three pre-fields are nonnil, otherwise accepts name/time. On first acknowledgement s:tick records current num_shots_fired as baseline (248-255) even if an actual first shot has occurred since input parsing; ActionShoot.start resets it to zero (174) and finish resets (707). Later native delta and advanced() OR timestamp/ammo decrease are not exact same-generation emission receipts. This can undercount the first emission, accept a resource change as a shot, or discard a terminal before attribution. Existing native fire cadence remains authoritative and does not need replacement. Mission telemetry certificate uses time-window authorization, not an exact input receipt, and is diagnostic only.

Requirements: 3, 7, 14, 20, 23, 24, 26, 27, 29, 31, 44, 47, 50.

Read `R01-NATIVE-RECEIPT.json` for every exact file/function/native reference, original parent contract and additive extension. It is the authoritative unit contract.

## Binding resolution notes
- No extra override. Preserve all additive contracts.

## Consolidated change checklist

1. For production strict requests require all handler/unit/slot/template/action component/context/start/raw/fixed generation prerequisites; do not allow finite previous-start to bypass missing identity. Bind one admission token before actual raw write; no token for rejected/unknown input. During physical conflict record exact physical admission; never infer origin from a timer.

2. Extend existing native observation path (SmartFireCycle.install and existing Core shooting/ammo hook integration, not another input writer) with a compact exact emission record for local non-resim ActionShoot generation: handler/component identities, slot/template, native action start/context, used_input, current fire_configuration/index, monotonic per-generation ordinal, actual post-native _shoot and matching _spend_ammunition/shot-concluded boundary. Observe _prepare_shooting only as preparation; counter increment alone is not dispatch. Keep one bounded outstanding generation receipt/consumer, clear on terminal/retirement; no retaining world or action-object graph. If Core telemetry is disabled, exact control receipt must still work via the existing Aiming observation owner; do not depend on opt-in mission metrics.

3. Use ActionShoot.start reset as a verified reset boundary, not a sampled positive first baseline. In s:tick consume each verified emission once, including first shot before first parser ACK, and accept real terminal even if component has reset. If no exact first/terminal proof, retain unknown, do not manufacture delta or renew authorization from unrelated snapshot. Snapshot time/ammo remains diagnostics/fallback for non-exact legacy paths only, not a strict receipt.

4. Use actual resource readback paired with that emission; native no-cost/crit/reduced/double ammo proc may cause zero/different debit, so no universal one-round delta assertion for live buffs. Record actual amount; controlled base fixtures expect one round. Native data_valid and ranged attack concluded are separate from dispatch; server hit/accuracy remain separate.

5. At shot_observed/burst_observed pass the exact observed generation and count (not one callback per arbitrary sample). Preserve real terminal even for shortened burst. At native auto stop or hard handoff, settle only already-owned receipts, stop writing immediately on lost owner, no next trigger until current terminal/handoff confirmed.

6. Update responsive context and M.requested_start143 callers to supply exact request and current native identity; replace strict advanced(snapshot,p.before) credit with consumed native emission record; feed same count to existing learning and Veteran offer settlement without inventing target hit. Keep _shot_auto_authorization13 as presentation/diagnostic unless exact generation linked. Extend existing A02 controlled observer rather than building duplicate test framework.

7. Extend the SAME observer from RANGED_01 at the existing ActionShoot observation points. Capture pre-advance fire configuration identity and generation immediately before actual native emission, complete after spend for that emission. Do not rely on post-advance index or count increment alone. Retain one per-generation emission sequence and bounded history.

8. For dual auto/stub store actual selected hand/config identity even if damage and resource pool are the same. Never infer index 2 from index 1 or from prior action.

9. For conventional and warp flame gas distinguish actual emitted pulse from contacts and later burn ticks. Store native actual resource mutation (ammo or warp) from the matched pulse; no receipt per target contact.

10. For Staff projectile use existing native dispatch/payment boundary (ActionSpawnProjectile._pay_for_projectile, actual projectile emission provenance). For Voidblast use native ActionExplosion.start charge/payment and distinct server effect evidence. For Electrokinetic use start, ongoing owned channel, stop/finish and actual warp payment, not a fictitious bullet sequence.

11. Keep Staff primary root ACK and charge-controller fire-start ACK as admission only. Advance actual fired/spread/settlement evidence only when typed emission/terminal is observed. Preserve meaningful admission-only counters if explicitly named and not reused as hit/payment proof.

12. For P1 and P2 Lasguns pair actual debit of multiple ammo units with a single native emission, preserve zero-debit or buff-modified native outcome rather than force nominal cost. Unknown/missing debit stays unresolved, not PASS.

13. SmartAimingTriggerAndLedger responsive shot_observed and burst_observed consume bounded same-generation receipt; ResponsiveTrigger uses correct family-specific continuation/terminal, existing writer only.

14. SmartStaffController.tick and SmartAimingNativeInput.new_lifecycle consume typed proof; action acceptance, actual emitted event, paid cost and terminal remain separate.

15. N02 opt-in consumer receives exact native stat and resource proof only; missile remains F03 owner and not routed through ordinary secondary.

16. Keep parent one observer: in actual ActionShoot.fixed_update emission boundary observe selected fire_config before _next_fire_state, actual _shoot dispatch and matching _spend_ammunition/_handle_shot_concluded_stats once. Store compact current local same handler/unit/slot/template/component/start/context/raw/config/ordinal, actual before/after clip, native reported consumption (including clipped/zero) and attack-concluded validity separately. Do not increment on _prepare_shooting alone. Preserve exact prior parent local nonresim and no extra hooks/input writer; distinguish one config and one attack from ammunition count and actual damage.

17. Extend existing SmartFireCycle.resources nominal forecast, not receipt, to retain native fixed/charged range and allow_shots_with_less_than_required_ammo distinction. For P2M3, calculate current native rounded 2..9 from actual charge, native admission nominal4 or partial clip; P3M3=2, Laspistol M1=2/M3=3, others ordinary1, plasma quick3 and charged1..8. Never fabricate no-ammo-on-crit/Leadbelcher payment from forecast. Native missing fixed usage is not an implicit one-unit cost. Capture actual native keyword-adjusted cost and observed clipped debit separately; preserve valid zero-cost attack.

18. In ResponsiveTrigger.s:tick and existing _maybe_auto_fire shot_observed/burst_observed, consume each actual native emission exactly once, including emissions before first sampled parser tick, during native minimum-hold drain, and after physical takeover only as native/physical, not synthetic proof. P3 hip .15, P1 Stubber .5/.5 or .025/.1, P2 hip .3; do not generate repeated pulses or truncate legal native minimum hold. P2 ADS single must not inherit hip auto profile.

19. In existing M.new_lifecycle for charge_ammo, use actual charge root and exact native release/shot generation and payment. P2M3 ADS keep_charge and fully_charged native automatic release; hip action_end/stunned and ADS stunned also native dispatch paths. If forced release after withdrawal, record separately, do not call it a canceled-with-no-shot or fabricated intended release.

20. In SmartPlasmaController.tick preserve primary/secondary ACK counters as admission counters (rename labels if necessary, retain telemetry compatibility); add settlement consumption of parent exact emitted record. Bind root/chain request and observed context even when no competing physical sample (primary_receipt143 absent at 528). Retire pending after observed emission/payment/terminal or explicitly canceled/failed, not only action name/start. Preserve no replacement during unresolved native commit; native direct auto-chain/stun and braced LMB/stun treated distinctly. Keep manual assist only when matching physical root.

21. In existing vent_goal branch 562-580 and SmartOverloads request/cancel owner, distinguish requested cooling, reached heat goal, native vent admission (action_vent vs override, exact same slot and context), actual overheat_remove_at_t advance with heat removal, native terminal. completed_vents only after native owned vent evidence, not passive cooling/reload/other manual vent. Request can end when heat goal reached but native uninterruptible action continues; await actual terminal before new offense. Do not write vent or heat from Aiming. No duplicate native hook: extend parent action/terminal observation plus existing same-slot heat state.

22. Existing Aiming _weapon_aim_profile and _maybe_auto_fire pass current exact selected config and owner; SmartFireCycle observer feeds ResponsiveTrigger, charge-ammo lifecycle, SmartPlasmaController and opt-in Veteran, not a second independent event ledger.

23. Core and Aiming current owner retirement; existing SmartOverloads plan reports native vent phase/terminal only for same generation. A02 and A05 normalize actual emitted observations and exact field assertions.

24. ```json
{
  "function": "SmartFireCycle.install: extend existing shared dispatch/processed callback",
  "edit": "Capture actual native action generation, selected fire configuration/pool, slot identity, and pre-dispatch native counters at the existing observation point; append exactly one emission ordinal after actual native dispatch. For pellets, bind _prepare_shooting and completed _process_hits/_next_fire_state to that ordinal; incomplete fragments and repeated processed callbacks never count as a second shell. Do not equate _process_hits with actual hit on predicted target. Use the existing native hook locations, not additional parallel observers."
}
```

25. ```json
{
  "function": "_shot_snapshot / _observe_shot",
  "edit": "Replace loose OR with the same-generation emission receipt from parent. Keep ammo_t, clip, reserve, native action count, shell completion and resource cost as separate observations. Record cost zero only from native path, do not infer shot from clip transfer/refill. Preserve native concluded-attack statistic separately. A P2 double is one emission/one shell attack with actual selected 32-pellet shell and nominal cost2 or one-round fallback; a Ripper burst is per-shell ordinals; projectile dispatch is not impact."
}
```

26. ```json
{
  "function": "ResponsiveTrigger.tick and _inject_fire",
  "edit": "Consume only matching receipt for current owned generation; retain native minimum-hold and raw input continuation through bounded burst/auto; if no matching terminal, record unknown/cancel and do not fabricate attack. Preserve exact physical/defense priority; do not force repeated presses to mimic cadence."
}
```

27. Pass existing pending action identity and selected shell/config/pool to shared receipt and terminal consumer; retain parent R01 configuration identity. Feed A02 exactly one distinct per-emission receipt and link terminal separately.

28. Reuse prior R01-NATIVE-RECEIPT exact attack/action/emission identity. Classify native Veteran/Gunlugger reload, Focus free-ammo clip/reserve transfer and exit restore, barrage ammo return as non-shot resource events. Match actual shot only with its native firing action/emission and ammo disposition, including native saved ammo; no separate ledger. Expose read-only valid scalar forecast to F01.

29. Existing SmartAiming/Core receipts and F03 native ability observer.

30. Do not add G to ordinary ammo or shot-cardinality ledger. Reuse native action/owner identity contract and existing observation boundary where applicable; F03 owns exact G debit/dispatch/terminal, existing native stats owns effects. Extra grenade/child effects are not additional ordinary shots.

31. Shared observer if required by F03, not second hook; preserve SmartAbilities release writer.

32. Extend existing shared observation contract to retain ordered native emission identity, selected configuration, conclusion occurrence and actual debit independently; consume only matching current owner/generation, distinguish resimulation and actual native event, no repeated polling marker reuse. Correlate native conclusion and debit with existing hook/receipt owner; if unavailable keep unknown, not another parallel hook/ledger. N02 consumes the same receipt and read-only native stat deltas.

## Provenance
- BATCH_RANGED_01_IMPLEMENTATION_UNITS.json
- BATCH_RANGED_02_IMPLEMENTATION_UNITS.json
- BATCH_RANGED_03_IMPLEMENTATION_UNITS.json
- BATCH_RANGED_04_IMPLEMENTATION_UNITS.json
- BATCH_FG_01_IMPLEMENTATION_UNITS.json
- BATCH_FG_02_IMPLEMENTATION_UNITS.json
- BATCH_PENANCES_01_IMPLEMENTATION_UNITS.json

Use the latest source; line ranges are from 0412-02. Preserve actual current code that already satisfies these obligations. Do not execute validation.

## Additive gameplay follow-up - B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206

- G PARTIAL_SOURCE: Both broker_ability_focus and broker_ability_focus_improved only. Existing usefulness and exact selected native slot/admission remain necessary. Prefer one configured native emission remaining before reload only when already useful and non-delaying; never postpone an actual requested or admitted reload. During protected reload or its qualified start intent, defer automatic Focus even if refill/native legality would allow it. After actual native reload completion or retirement freshly reevaluate normal usefulness and legality. Urgent/short-lived/unknown forecast may preserve immediate ordinary behavior only outside protection. Keep actual ammo cost/cadence, bounded one-owner opportunity and retirement on context/equipment/effect loss. No forced reload, shot, native refill, mutation, fire suppression, independent owner or automatic interruption. Physical F/reload and necessary defense retain priority; exact native payment, buff/refill/terminal readbacks and both authorized Focus Penance readbacks preserved. J narrowly supersedes all historical automatic earliest-legal-reload activation expectations.
- RUNTIME PENDING_RECONCILIATION: Separate OFFLINE-07 Psyker and Broker receipts; observe terminal boundary, never equate registration with loss or sum unrelated counters.

Full evidence, exact scope and implementation disposition: `validation/requirements_b18/incidents/B18-OFFLINE10-GAMEPLAY-FEEDBACK-20261206/INCIDENT_RECORD.json`. All prior contracts remain binding.


## Additive gameplay requirement J - OFFLINE-19

Protect native manual and automatic reload commitments and their qualified start/continuation boundaries. Automatic injections (including personal/deployed Stimm preparation), incompatible abilities, firing, switches, maintenance, interactions and other optional input must defer. No automatic Desperado during reload or protected R intent; useful pre-reload only if non-delaying, then fresh post-terminal reevaluation. Preserve physical manual input and native reload continuation; genuine mandatory native defense with current proof may interrupt, including dodge. No generic emergency injection bypass. Do not equate non-none reload_state or ammo transfer with active or completed reload. Keep exact owned committed settlement and current owner/world/equipment/action/time; retire stale evidence. No new writer, scheduler, reload controller, native mutation or acceptance claim.

Disposition PARTIAL_SOURCE; canonical state unchanged. J supersedes conflicting automatic Desperado-during-reload expectation in G, not the historical identity or other obligations. See `validation/requirements_b18/incidents/B18-OFFLINE19-RELOAD-PROTECTION-20261207/INCIDENT_RECORD.json` and `validation/requirements_b18/incidents/B18-OFFLINE19-RELOAD-PROTECTION-20261207/RELOAD_PROTECTION_ACCEPTANCE_CASES.json`. All 44 cases NOT_ATTEMPTED.
