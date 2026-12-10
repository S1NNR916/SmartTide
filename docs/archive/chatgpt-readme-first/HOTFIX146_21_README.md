# HOTFIX146_21 - PRELIVE CANDIDATE WITH EXPLICIT OPEN GAPS

Base: HOTFIX146_20_INFORMATION_OVERLOAD_SCOREBOARD_SWAP_PRELIVE (SHA-256 f8d5c00242c12aeab6955bcd95973bff42dab8eaf8113bb787e3c9192216a106).

This is a full installer, not a LIVE-proven release. All 50 mods preserve their order.
InformationOverload 1.1.0 is immutable; vt2_scoreboard remains absent.

Production fixes: SmartAiming native side-filtered near-hostile 360 scan (<=4.0m); separate native range/LOS/fire gates; native urgent-speed for after-block melee counters; single camera owner for real physical G; actual smooth camera steering (2400/3000 deg/s target cap), with native projectile preflight, deliberate manual cancel and no incidental-look veto. No network/anti-cheat or server changes.

This release has NOT been tested in LIVE gameplay. Review the separate clean validation archive before deployment. Unresolved 264 historical regression tests and any unconfirmed F/G, melee/contact and per-enemy outcomes remain OPEN; do not report them as PASS.
