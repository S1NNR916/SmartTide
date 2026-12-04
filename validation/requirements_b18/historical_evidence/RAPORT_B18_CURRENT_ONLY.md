# B18 - raport niezaleznej walidacji CURRENT_CANDIDATE_ONLY

Wynik: HOLD_FOR_COMPLETE_PACKAGE. RELEASE_APPROVED=NO. Offline: CURRENT_ONLY_VALIDATION_PARTIAL. Native/LIVE: NOT_VERIFIED. Nie wykonywano B17, starego kodu produkcyjnego, instalacji gry ani DLL. Nie zmieniano plikow kandydata. Kontrola report-only powtornie zweryfikowala wszystkie 27902 pliki izolowanego drzewa wobec oryginalnego ZIP.

## Tozsamosc i pakiet
- ZIP: e961531516b6ca0a2cf234b3ecc20307fbf6ff3aab25313673a1d043247d5c39
- Source: 9cb73b6547319a81fe42bce56de015394f4142987a383b09371f0207af161873
- Harness: 1f50b5b57a6029c604890e623904271fde3c1bfd9f996c85460a1ca60530b2b9
- Raw install tree: e8829273327f652619e60e7a45e92718ccb2ff34d86ad0734be483432e396fcf
- Native tree manifest: 9099a94a27b56a348fbac4c7e70ed88d83edda6f1743e1ea1d630819a5b05855
- Aktualny build: R9_SMM_143_FIX_B18; zapis candidate_identity opisuje B17.
- 52 aktywne mody, 55 fizycznych katalogow (wlacznie z nieaktywnym AuspexHelper), 954 Lua. Brak calego SimpleAssets 2.0.1 i wpisu przed IO. Metadane installed=false. Manifest 1150 wpisow, 1332 aktualne pliki bez samego manifestu, 182 niezgodne i 182 dodatkowe pliki. Szczegoly i surowy marker BetterInventory w identity.json.

## Wyniki
- Lua 5.4: COMPILE 954 ERRORS 0; C launcher zbudowany. LuaJIT 2.1 BLOCKED, maksimum upvalues NOT_VERIFIED.
- 3532/3532 direct, 3443 PASS, 8 FAIL, 14 ERROR, 61 NOT_VERIFIED, 6 surowych NOT_APPLICABLE bez niezaleznego dowodu natywnej nieobecnosci.
- Melee 1846: 1808 PASS, 38 NOT_VERIFIED. Ranged 1560: 1287 PASS, 262 NOT_VERIFIED, 11 NOT_ATTEMPTED. Dodatkowe ranged execution-only: 155, 113 PASS, 22 NOT_VERIFIED, 20 NOT_ATTEMPTED.
- 2286 historycznych pol fire-mode to odniesienie, nie aktualny mianownik. 1184 swieze markery z 762 przypadkow kontrolowanych, wszystkie w fixture PASS; brak dowodu kompletnego natywnego pokrycia. Native registry: 203 templates, 71 PLAYER_MELEE, 63 PLAYER_RANGED, 2 UNKNOWN. 135 UI marks, jedna nazwa bez odpowiadajacego wpisu rejestru. Nie wymyslono mapowania Needle Pistol M3 ani Laspistol P1 M2. Brak niezaleznie uwierzytelnionego Git/provenance.
- F/G: 56 historycznych pelnych tras, 2 PASS (Zealot Throwing Knives i Adamant Stance), 54 NOT_ATTEMPTED. Szesc dodatkowych delegowanych identyfikatorow i jeden inactive placeholder z aktualnego kodu, nie zaliczone jako pelne pokrycie.
- SMM: 71/81 PASS; 31/40 replay PASS, 9 FAIL. Zrodla Dark Communion i Spillway nadal nie potwierdzaja calego porzadku tras; nieznane sumy pozostaja nieznane.
- Determinizm: 5 surowych par logow z identycznym ledger hash i markerem PASS (750 klatek, 48 przejsc), bez finalnych per-case kodow wyjscia po timeout 120s. NOT_VERIFIED 5, NOT_ATTEMPTED 2. after_all, reversed niepotwierdzone.
- Benchmark: 0/170 direct, 0/20 equal work, 0/12 profilowanie. Zablokowane przez niekompletny pakiet, brak rzeczywistego LuaJIT i bledy kontrolowane. Nie stwierdzono dochowania budzetu 3 ms ani regresji/wzrostu wydajnosci. Brak porownania historycznego jest celowy i sam w sobie nie jest blokada.
- 219 aktualnych wymaganych native/live witness slots NOT_ATTEMPTED; game engine, startup, DLL i dlugi heap run niepotwierdzone.
- Ledger z aktualnego pliku: 34 PARTIAL, 13 IMPLEMENTED_AWAITING_VALIDATION, 2 EXTERNALLY_BLOCKED, 1 REVIEWED_NO_CHANGE. To deklaracje kandydata, a nie niezaleznie potwierdzona kompletna implementacja 50 grup. CURRENT_REQUIREMENT_ACCOUNTING.csv zawiera wszystkie 50 identyfikatorow wraz z dostepnym swiezym dowodem i ograniczeniami.

## Wnioski z kontroli zrodlowej i bledow
14 ERROR: szesc niekompletnych closure F/G, cztery cykliczne clone Staff, cztery brakujace moduly semantyki special melee. Wystapienie ERROR nie dowodzi awarii produkcyjnej. 8 FAIL: 6 ranged ownership/cadence/receipt i 2 melee camera/defense handoff. Nie ustalono jednoznacznego produkcyjnego root cause kazdego FAIL. Dokladne identyfikatory, rzeczywiste detale, stdout/stderr, hash, returncode oraz referencje zrodlowe: CURRENT_DIRECT_FAILURES.csv i direct/. SMM: 1 reset z niepelna reprezentacja grup w fixture, 3 rozbieznosci liczby komunikatow, 6 historycznych oczekiwan formatu bez ?/?. Nie cofac poprawnego oznaczania nieznanego etapu; zachowac historie i asercje. Minimalny handoff: CODEX_KOREKTY_B18.txt.

Assail: SmartPsykerPlanner.lua:145-193 i SmartAbilitiesPolicy.lua:1066-1122 zawieraja rozroznienie natywnych kosztow rapid/aimed, zdrowia, zasobu i presji ladowania, prog Peril 0.90 oraz 6-sekundowy warunek replenishment. To punkty przegladu, nie automatycznie potwierdzone defekty. Pelne porownanie uzytecznosci, piercing/multi-target, talentow i natywnych skutkow nie zostalo udowodnione. Nie sprawdzono odrebnie wskazanego poradnika; mechanike oceniano z dostepnych zrodel. Brak podstaw do nowych funkcji lub stalego dopasowania wszystkich buildow do poradnika.

IO: 331 plikow, 159 Lua, 168 JPEG 1280x800 na 21 mapach, komplet odwolania manifestu. Brak io_report.lua/io_note.lua; zachowany information_overload, skorygowane opisy resetu i restore, osobna historia Mortis JSONL, 18 wpisow to paginacja, limit Promise 3. Kontrola statyczna nie dowodzi inicjalizacji DLL, renderingu, migracji danych, prawdziwego won/lost, kumulacji fal ani natywnych receipt. Nie porownywano JPEG z nieobecnym oryginalem. Nie uruchamiano resetu/restore/migracji. Brak SimpleAssets blokuje pelne IO.

## Gate
Historyczne 19 pozycji pozostaja 19; historyczne 11/19 nie przeniesione jako swiezy wynik. HISTORICAL_GATE_ACCOUNTING.csv zachowuje wszystkie wiersze i dodatkowe LuaJIT/LIVE/legacy. CURRENT_CANDIDATE_GATE.csv jest odrebna tabela bieżącego zakresu. NOT_EVALUATED_NO_BASELINE w pozycjach porownawczych nie stanowi bledu nowego zakresu. Nie uznano zadnego surowego NOT_APPLICABLE za udowodniona nieobecnosc. Nie ma podstaw do akceptacji offline.

## Minimalne LIVE po otrzymaniu kompletnego, jawnie autoryzowanego kandydata
1. Zachowac dokladny hash zainstalowanego drzewa, wersje gry, ustawienia, sprzet i autentyczne console logs. Start DMF i SimpleAssets, brak crashy; IO PL, brak report UI, offline galeria i nawigacja.
2. Zwykla i Mortis tablica przed pierwszym atakiem; kumulacja fal, smierc/spectating/rejoin, koncowy wynik i liczba fal; po restarcie ukonczona historia, ustawienia i dotychczasowe dane zachowane. Nie uruchamiac resetu danych.
3. Rzeczywiste akcje melee/ranged, manual priority, kamera, Staff, F/G i penance receipts, Veteran whole-mission accuracy, misje i reconnect/reset/overlap. Nie wymyslac brakujacych route order.
4. Sesja wyraznie dluzsza niz historyczne ok. 55 min, powtarzane cykle misji/inwentarza. Zapisac osobno Lua allocation accounting, ok. 1 GiB rezerwacji Lua heap, native memory i fizyczny RAM; nie zmieniac limitu heap ani nie wymuszac GC. Brak dowodu wlasciciela alokacji na podstawie samego raportera bledu.

## Odtwarzalnosc i ograniczenia
Wykonany adapter_executed.py i zaktualizowany launcher sa rozdzielone. Nowa wersja pozwala kontynuowac brakujace warianty, zebrala swieze markery w rzeczywiscie wykonanym report-only; nie wykonano jej pelnego nowego przebiegu. Nie jest certyfikatem przyszlego PASS. Zapisano raw stdout/stderr i per-case hash/exit/time dla direct, istniejace ranged/SMM logs i przerwany determinism. Brak exit code przerwanego procesu oznaczono UNKNOWN. Nie wykonano calej niezaleznej weryfikacji kazdego zachowania z 50 grup ani wszystkich natywnych dowodow. W raporcie nie wykorzystano starych PASS jako aktualnych. Nie udostepniono kodu produkcyjnego, native source ani DLL w paczce dowodowej.

Linux/WSL: Python >=3.11, C compiler cc, liblua5.4.so.0, rzeczywisty LuaJIT 2.1. Bez automatycznej instalacji zaleznosci. Po odrebnej zgodzie na nowy pelny pakiet: python3 CURRENT_CANDIDATE_VALIDATION_ALL_IN_ONE.py --archive ./CURRENT_B18.zip --out ./b18-new-evidence --stage all --luajit /usr/bin/luajit . Uzyj rzeczywistej nazwy archiwum i sciezki LuaJIT. Kod 2 oznacza HOLD. --stage report nie wykonuje testow. Nie uruchamiac ponownie zaliczonych przypadkow tylko dla raportu; brakujace etapy mozna kontynuowac z tozsamosciowo zgodnym katalogiem dowodowym. Nie uruchamiac B17.
