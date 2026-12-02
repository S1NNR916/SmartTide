# B18-4 supplied runtime observations

Game version 1.13.0-b819406. The observed marker was `R9_SMM_143_FIX_B18_RUNTIMEFIX2` with fingerprint `e07666dd602a754ba17892277797160483c120e9c598da372f7e20ed16bf2bd1`. The console establishes behavior in that session. Exact source identity with the development candidate remains unverified.

| Ability | Requests | Input | Native action | Resource | Completed | Manual-block samples |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Broker Flash Grenade improved | 11 | 11 | 8 | 7 | 6 | 1516 |
| Broker Punk Rage | 12 | 12 | 12 | 12 | 0 | 935 |
| Broker Syringe | 1 | 1 | 0 | 0 | 0 | 1051 |

Punk Rage reported eleven manual takeovers and one preemption. Flash reported four manual takeovers and one preemption. The manual-block figures are repeated policy samples. The log does not independently record a physical input witness for each sample.

Dual Shivs Mk I reported 52 native starts, 17 attributed automatic starts, one manual start and 34 unmatched starts. It recorded 43 Light and nine Heavy starts, 38 local damage reports and zero exact automatic damage matches. All 38 reports were classified as `client-report-no-exact-native-contact143`. There were 234 plans, a mean reported planner time of 1.547 ms, a reported maximum of 4.000 ms and 14 fallbacks. The console contains both one-step choices and a Light → Light → Heavy plan. Action, transaction and damage counters have different scopes.

The pinned client attack-report RPC carries profile, actors, direction, position and result. It carries no weapon action context ID or start clock. The local sweep hook can correlate a synchronous report inside the exact native scope. Delayed reports from this session remain unmatched and are excluded from automatic learning.

The supplied session lasts approximately 26 minutes. It contains the coordinator initialization, splash cleanup, title continuation and puzzle safety markers. The log records 755.6 MiB in Lua accounting with inventory admission paused near shutdown. The observed session contains neither the earlier heap exhaustion nor the scanner access violation. The earlier approximately 55-minute heap incident remains open.
