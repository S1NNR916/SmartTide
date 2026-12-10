# OFFLINE42 — naprawa regresji automatycznego melee (B18)

## Dowody i kwalifikacja
Incydent `P0-B18-AUTOMATIC-MELEE-BUDGET-LIVENESS-REGRESSION-10`. Dokładny punkt wejściowy OFFLINE41: `693eaecc9da5dd05b5f3457eeb24948b90f7d6153a692615fc7443cbd0ae3c71`, 140456268 bajtów, 29888 unikalnych plików. Zachowano bazę, użyto zweryfikowanego bieżącego drzewa.

Użytkownik zgłosił brak automatycznego melee. Podane fragmenty logu: 663 planów i 663 fallbacków, 0 potwierdzonych automatycznych próbek/startów, 85 startów nieznanego pochodzenia (nie są potwierdzonymi ręcznymi atakami), 0 odmów natywnej kwoty, CPU mean 0.109ms/max 1ms. Linie 7125/7619/9017: 200/400/600 prób, wszystkie cooperative stops. 25 jawnie drukowanych ograniczonych częstotliwościowo wpisów fallback: evaluated=0, native=0, denied=0; pierwsza 6150, 12:27:40.914 UTC. Linia 9455: 21630 requests/live, 4113 sensor target frames, 17517 empty, missing_action/live_action 0. Linia 9382: 85 starts, 0 auto/manual, 85 unknown, 29 light, 2 heavy, 54 unknown kind, 63 finished, 0 auto finished, 9 complete contacts, 31 aborted, 21 censored. Linia 9383: no-confirmed-automatic-intent:85. Linia 9378: TARGET_SELECTED=2073, TARGET_VETOED=1811, CONTACT_OBSERVED=6, UNKNOWN=85, UNMATCHED=202; to zdarzenia, nie unikalne ataki. Linia 9373: reason=game-state-exit, 0 observed auto samples, observed weakspot rate=0, observed hp damage=0, learned_variants=0. Użytkownik podaje 63 nieprzypisane natywne okna i 202 lokalne raporty obrażeń, 0 dopasowanych auto. Wyposażenie chainsword_2h_p2_m1. Nie zmieniono metryk, aby uzyskać sztuczną poprawę.

**Surowy plik logu nie był dostępny** ani w katalogu roboczym, ani przez wyszukiwanie plików. Wskazana przez użytkownika tożsamość: `console-2026-12-08-12.22.47-b0a525c0-380e-4c6f-8b23-896a2f5fe359 — kopia.log`, SHA-256 `fccb29b40fc6e2bf6e056fd2b1f552ce3678d9115e6108679df10a2fac716fc8`, 1516537 bajtów, 10093 linii; nie zweryfikowano niezależnie. Podane fragmenty i liczby pozostają dowodami przekazanymi przez użytkownika. Początek 12:22:47.356 UTC; hub_ship, hm_strain; wyjście z misji 12:53:31.558; ostatni timestamp 12:54:52.458. Nie dowodzi to normalnego wyłączenia aplikacji. Nie kopiowano danych osobowych ani materiału uwierzytelniającego.

Marker l.1177 `d130604e01bab8c096d8590142cd7b6b6fdeee22ab9d17a8a93413cdfb29c3ba` wskazuje OFFLINE39/40, nie OFFLINE41. Pełne bajty instalacji niezależnie niepotwierdzone; instalacja mieszana możliwa. Build runtime b839638/revision143456, wcześniej b837429/revision143251; dostarczone źródło 1.14.0 nie jest dowiedzioną dokładną kopią b839638. Nie przypisujemy regresji do AutoLoot OFFLINE41. Przekazane linie 818/1045: Core 21 segmentów READY, Pet READY; l.1772 StateTitle signing_in -> loading_packages. W połączeniu z wcześniejszym zgłoszeniem wejścia do huba jest to pozytywne zgłoszone świadectwo wcześniejszego startup recovery; surowy log, pełne bajty i niezależna akceptacja nadal pending.

## Przyczyna potwierdzona źródłowo i niepewność
SmartCombatRuntimeServices.install: dotychczasowe budget:tick było w opakowaniu Core.update; planer jest wywoływany także w ścieżce natywnego wejścia. SmartCombatPerformanceBudget.begin_optional mógł wycofać klatkę na rozbieżności tożsamości bez możliwości powiązania nowej bieżącej próbki do kolejnego Core.update. reset mógł też zerować licznik ostatniej próbki i otworzyć ryzyko ponownego napełnienia tej samej klatki. Natywne StateGame.update aktualizuje Managers.time; TimeManager dostarcza main/delta; ExtensionManager i holder dostarczają aktualny fixed sample. Faktyczna kolejność wywołań silnik/DMF dla historycznej sesji nie jest dowiedziona. SmartCombatThreatConfig_03._registered_targeting_context18 pozostaje autorytetem ownera, a SmartCombatTime autorytetem pokolenia zegara i symulacji. Brak lub błąd nie daje zastępczej tożsamości.

SmartMeleeCombatPlanner.plan_budget45 sprowadzał brak providera, brak klatki, odmowę ownera, nieważny zegar i rzeczywiste wyczerpanie do jednego true. SmartMeleeDecisionEngine.stopped45 obserwował ten sam stop, a istniejący fallback też był odcięty. SmartMeleePlanLifecycle.update_plan utrwalał chwilowy negatywny rezultat przez 50ms. Te defekty źródłowe wyjaśniają mechanizm możliwej trwałej utraty liveness; **nie można ustalić pierwszej gałęzi odmowy dla wszystkich 663 historycznych prób**. Małe zarejestrowane CPU dotyczyło ograniczonego fragmentu planowania, a nie całej pracy przed nim; nie uzasadnia automatycznego zwiększenia budżetu.

## Naprawa: jeden istniejący właściciel
Jedna wspólna pula 3ms na faktyczną próbkę main, limit Core 1ms wewnątrz niej. Bieżące wywołanie może powiązać rzeczywistą próbkę native bez czekania na niezależny callback mod.update. Ponowne powiązanie kontekstu tej samej próbki nie zeruje zużycia. Rodzice, zegary, scope, broń, action, owner i symulacja pozostają kwalifikowane; zużycie odrzuconego root rozliczane raz, stop nie odżywa. Brak budżetu pozostaje odroczeniem, nie dowodem braku legalnej akcji; brak niekontrolowanego skanowania. Gotowy już poprawny plan zachowuje dotychczasową kwalifikację po zamknięciu scope. Przy rzeczywistym braku aktualnej decyzji odroczenie bez wymyślonego ataku. Istniejące native manual-off i committed special utrzymują dotychczasowe ograniczenia; brak automatycznego bezwarunkowego fallbacku. Nie zmieniono geometrii, obrażeń, wyboru native action ani wejścia. Nie twierdzimy, że odtworzono automatyczne ataki w grze.

Dodatkowo wykryty konflikt rejestracji: SmartCombatInputAndLifecycle_03 rejestrował ActionCrypticDischarge.start jako hook_safe, a SmartAbilitiesNativeSettlement19.install_discharge próbował rejestrować ten sam method pod tym samym Core jako zwykły hook. DMF modules/core/hooks.lua nie pozwala zastąpić istniejącego hook type. Jeden normalny wrapper wywołuje rzeczywisty istniejący settlement i zachowuje poprzednią obserwację po natywnym wywołaniu; pełne zwroty, native invocation raz, propagacja błędu natywnego i ograniczone raportowanie błędu samego obserwatora. Nie można bez surowego logu potwierdzić, że to właśnie wpis l.2638. Nie przypisano temu konfliktowi pierwotnej przyczyny liveness.

## Zmiany produkcyjne
| Plik | Funkcje | Zmiana | Niezależne ograniczenie |
|---|---|---|---|
| `SmartCombatPerformanceBudget.lua` | bind_frame42; tick; begin_optional; finish_optional; retire_frame20; reset | One native main sample, one 3ms shared allowance and existing 1ms Core subcap. Synchronous admission can bind an actual current sample without waiting for Core.update; same sample context rebind/reset preserves spent CPU. Validate nested parent, current scope and clock; charge retired roots once; sticky invalid-clock/deadline stop. Typed denial/retirement counters. | Timing/order and actual root charging across native transitions need live traces; no measured budget claim. |
| `SmartCombatRuntimeServices.lua` | optional_identity21; RuntimeServices.update | Use current TimeManager main/delta, actual Core readiness, current clock/simulation generation, actual fixed clock and registered native owner/equipment/action context; no zero timestamp fallback for admission. | Exact newer native build unavailable; callback scheduling and fixed-clock readiness not observed here. |
| `SmartCombatFeatureBridge.lua` | begin_family_optional | Expose missing provider as a typed denial instead of an indistinguishable always-stopped token. Keep same provider and owner. | No claim that missing provider was the initial runtime denial. |
| `SmartMeleeCombatPlanner.lua` | plan_budget45; build_plan; decision_fallback_reason146 | Propagate typed cooperative stop and preserve already evaluated current decisions after exact scope closure. Skip new optional search on denied scope; retain only existing qualified committed special/active Arc cleanup handling. No unconditional fallback attack or new owner. | No native automatic execution proven; sustained genuine denial still safely defers. |
| `SmartMeleePlanLifecycle.lua` | update_plan | Do not cache temporary budget/context deferral as a 50ms evaluated negative. Re-evaluation occurs at next existing caller; retain positive and evaluated-negative cache identity. Record preparation time separately. | Actual cadence/attribution pending. |
| `SmartMeleeChainSearch.lua` | preferred_special_edge | When scope denied, allow only existing active Arc cleanup branch, not optional special activation/direct/mode-toggle search. | Existing committed native special lane still requires independent checks. |
| `SmartMeleeCatalogDiagnostics.lua` | existing summary emission | Mission-exit SMARTMELEE BUDGET42 summary includes provider, attempts, prep mean/max, planner and shared scope reason counts; no per-frame new output or fabricated receipts. | Exact initial historic branch remains unknown. |
| `SmartCombatInputAndLifecycle_03.lua` | ActionCrypticDischarge.start; existing reset | One normal Core registration composes actual settlement scope and prior post-native observer. Preserves native invocation and return arity, reports observer failures once, retains finish observer and resets counters at existing context reset. | Reported DMF warning line cannot independently be tied to this site without raw log. |
| `SmartAbilitiesNativeSettlement19.lua` | install_discharge | Remove competing same-owner start hook and expose its actual settlement wrapper to Core registration; preserve native original once, exact packed returns, error propagation and scoped cleanup. | Independent action and settlement observations pending. |

## Nowa diagnostyka (bounded)
SMARTMELEE BUDGET42 w istniejącym podsumowaniu misji: provider, attempts, prep_mean_ms/max, planner, melee_scope i shared_scope. Powody obejmują BUDGET_PROVIDER_UNAVAILABLE, FRAME_NOT_READY, INVALID_CLOCK, FRAME_IDENTITY_MISMATCH, OWNER_NOT_REGISTERED, PARENT_SCOPE_INVALID, SHARED_ALLOWANCE_EXHAUSTED, CORE_SUBCAP_EXHAUSTED, DEADLINE_EXPIRED, CONTEXT_RETIRED, NATIVE_ROOT_UNAVAILABLE, NATIVE_REJECTED, OPTIONAL_EVALUATION_DEFERRED, IDENTITY_READ_ERROR; rozróżnienie NATIVE_EVALUATION_QUOTA/evaluated-no-plan w planerze. Liczniki przyczyn nie są liczbą unikalnych akcji; wcześniejszy engine counter i osobny licznik prób mogą obejmować różne etapy. Nie zmieniono automatycznej atrybucji native START/END/contact/damage ani ich znaczenia. Brak nowych per-frame logów.

## Pozostałe obserwacje
H40_CLASS_OR_MK_PROFILE_MISSING (Dauntless chainsword i crossbow) pozostaje istniejącym brakiem profilu crafting, odrębnym od GodRoll 9/9. Ochrony destrukcyjne bez zmian. ItemPackage missing item nie jest potwierdzonym Lua nil ani przyczyną. SmartAbilities scans=0/candidates=0/F/G=0 bez danych o ustawieniach i lifecycle nie pozwala na przypisanie osobnego potwierdzonego defektu. Brak nowej funkcji; zachowano wszystkie OFFLINE39 i OFFLINE41, wcześniejsze kontrakty oraz kolejkę.

## Akceptacja (wszystkie NOT_ATTEMPTED)
| ID | Obszar | Wymaganie |
|---|---|---|
| HOTFIX10-001 | Cold start and backend | Core/Pet READY, normal native login and hub; no premature require. |
| HOTFIX10-002 | Identity | Verify 1243 actual installed mod files and exact OFFLINE42 marker. |
| HOTFIX10-003 | Provider publication | Actual startup generation and shared budget provider ready. |
| HOTFIX10-004 | Initial gameplay frame | Native input before/after Core.update uses same actual native main sample. |
| HOTFIX10-005 | Missing provider | Typed BUDGET_PROVIDER_UNAVAILABLE, no synthetic success. |
| HOTFIX10-006 | Frame not ready | Missing state/timer/provider denies; no fabricated frame. |
| HOTFIX10-007 | Invalid clock | Invalid CPU/native clock fails closed, no resurrection of stopped token. |
| HOTFIX10-008 | Owner not registered | No family optional evaluation without current native registered owner. |
| HOTFIX10-009 | Native root unavailable | Missing equipment/action context remains unknown, no invented plan. |
| HOTFIX10-010 | Temporary deferral | Current caller may re-evaluate without cached 50ms budget denial. |
| HOTFIX10-011 | Main sample advance | Actual next main sample starts one new ledger. |
| HOTFIX10-012 | Same-main context change | Scope retires and fresh exact context rebinds without refill. |
| HOTFIX10-013 | Fixed simulation change | Actual fixed clock/simulation generation invalidates stale scope. |
| HOTFIX10-014 | Clock rollback | Reject unsupported reversal; genuine new clock generation remains qualified. |
| HOTFIX10-015 | Parent scope | Valid nested family inherits existing root deadline; invalid parent denied. |
| HOTFIX10-016 | Close ordering | Out-of-order/retired close cannot grant valid current work. |
| HOTFIX10-017 | Root charge | Nested scopes charge shared root once; Core subcap within same allowance. |
| HOTFIX10-018 | Actual shared exhaustion | 3ms shared allowance prevents new optional work; no unmetered search. |
| HOTFIX10-019 | Core subcap | 1ms Core subcap remains within shared 3ms, not separate refill. |
| HOTFIX10-020 | No repeated refill | Core tick, begin, reset and retire same native sample do not replenish spent CPU. |
| HOTFIX10-021 | Completed current decision | Only exact current validated decision can survive expired optional forecast. |
| HOTFIX10-022 | Negative result | Genuinely evaluated native rejection remains distinct from transient deferral. |
| HOTFIX10-023 | Existing auto melee | Enabled eligible melee uses current native route with actual accepted input and start. |
| HOTFIX10-024 | Native attribution | Decision/request/start/terminal/contact separate; no inferred automatic receipt. |
| HOTFIX10-025 | Manual melee | Manual ownership, cancellation and input unchanged. |
| HOTFIX10-026 | Manual override | Automatic intent retires when physical input owns action. |
| HOTFIX10-027 | Necessary defense | Emergency defensive action and native cleanup not denied by optional budget. |
| HOTFIX10-028 | Reload | Protected reload and manual priority preserved. |
| HOTFIX10-029 | Weapon switch | Old weapon/action/context does not authorize next weapon. |
| HOTFIX10-030 | Mission exit and reentry | Current context retirement, bounded mission summary, no stale handles. |
| HOTFIX10-031 | New chainsword | Actual equipped chainsword_2h_p2_m1 and native route; no mark-only workaround. |
| HOTFIX10-032 | Other melee families | Repeat actual valid melee across supported marks/classes and special states. |
| HOTFIX10-033 | Arc cleanup | Existing active Arc native-off cleanup only; no new optional special search on denial. |
| HOTFIX10-034 | Committed special | Current actual native committed lane retains original safeguards. |
| HOTFIX10-035 | Other owners | Ranged, ability, Pet, defense and input owners coexist under same budget. |
| HOTFIX10-036 | Discharge hook | Single Core hook start; native original once, exact return arity, settlement and observer. |
| HOTFIX10-037 | Observer exception | Native call remains authoritative; bounded explicit observer error, no fake receipt. |
| HOTFIX10-038 | AutoLoot preservation | Current OFFLINE41 selection and cooldown-free source unchanged; verify independently. |
| HOTFIX10-039 | Mission telemetry | SMARTMELEE BUDGET42 summary typed counts and existing auto/unknown metrics. |
| HOTFIX10-040 | Reconnect and shutdown | Actual current Core/Pet readiness and normal native lifecycle, no assumed PASS. |

## Hashes changed production sources
| Path | Before SHA-256 | After SHA-256 |
|---|---|---|
| `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatPerformanceBudget.lua` | `c7e4fa744a6a328a1423f7223331b5e79d97f4ed682a39943b975740514150d9` | `30aeccfcd685f88bf4e020e72fa1cb06a3884ccca3849c6cb7a3b101796abfe0` |
| `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatRuntimeServices.lua` | `1da38ee8ab795b342b273deaa04ca8259a72cb57b5d543ce70e9610637f3162f` | `09e9e868de81eb3fa3733c58159899ca30f71f6d26c228954f196a32f5d678d7` |
| `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatFeatureBridge.lua` | `3c4a400956894d83d9f3e81fe3c5aa4830f63ab6496e338bcc8032024a0256f4` | `87db97a87991fd387f77a90628fe8495fa924084145557ff04385399e66e99df` |
| `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/SmartCombatInputAndLifecycle_03.lua` | `5a315564de0ea750952b7029de49b5029ec858e1abfd2f866bb10752efd3f0f4` | `0cc5d64fb18f43b89dfe79491c1e5f3f0267bf0dc3d0debeef06bf7c23d87a89` |
| `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCombatPlanner.lua` | `d08142052d2a2561d00c4993503b8cfa7f427a0d436c7de792451b577d933f06` | `82f3462903b9314f8d94decad64312c9b514da49e07bf9d7f6017fae47e7b3e4` |
| `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleePlanLifecycle.lua` | `41295fa231dfff2fb35030bf27a9b5521858cb3668704e6b8484566b8ce4255a` | `be9761d42de1ca04e537c3896da76a8805ed6c5311ae49ac0bbe02abb6226069` |
| `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeCatalogDiagnostics.lua` | `0130b79c2c701afc4cd5d65dbb5de24098cec5337b63d8c56b0a863bf2517bc2` | `936960423b31f5c69c683848165f376afff2166bd1119788a959e8eb6544326f` |
| `install/mods/SmartMelee/scripts/mods/SmartMelee/SmartMeleeChainSearch.lua` | `e72b38c80bdea40d332b052741ccc898782d667ac227cde6da72b299d3dad009` | `a441fd55dadb07e074961a48abdaab55386789504a5dff3fc81722cf7850faa2` |
| `install/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesNativeSettlement19.lua` | `976ae62350dc51265f94510ffff4b792515d3400a1289db193155ddffc8e0edb` | `b52de4bf2077cd314c9313d1c22eeb97f3657b176929cc028cac931292c2d267` |

## Current conclusion
`SOURCE_CORRECTED_AWAITING_EXTERNAL_RUNTIME_CONFIRMATION` — repairs of identified source defects, not confirmation of successful gameplay or of the historical first denial branch. Native b839638 exact source, raw log and new installation verification remain outstanding. Executable validation NOT_ATTEMPTED. Release NO. No change of native sources, no game/backend/account operations.
