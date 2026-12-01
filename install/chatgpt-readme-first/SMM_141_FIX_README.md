# R9_SMM_141_FIX_B1 · PARTIAL

Data 30.11.2026. Baza produkcyjna R9_SMM_140_FIX_B1.

| Weryfikacja | 140 | 141 |
| --- | ---: | ---: |
| PASS na tym samym runnerze | 59 | 66 |
| FAIL | 7 | 0 |
| ERROR | 0 | 0 |
| Składnia Lua 5.4 | 942/942 | 942/942 |
| Klatki automatycznego guard w próbie 828 klatek | 72 | 69 |
| Klatki starego guard | 3 | 0 |
| Ukończone Heavy / potwierdzone bloki | 6 / 3 | 6 / 3 |
| Maks. klatki od native końca bloku do następnego startu | 18 | 19 |

Zmieniono 10 plików produkcyjnych Lua (+356/−235 linii). Instalator obejmuje również dwa zaktualizowane pliki metadanych i trzy nowe pliki metadanych/README. Pliki ustawień, modeli i journalu zachowano bajtowo.

- SHA-256 bazowego instalatora de43e018e39d8504a9ee0dc7f1308a82fd755881a84cf1e4524732ec55ffd728
- SHA-256 bazowej walidacji 5a1552a70d3e7cbe23857309a48c6ca39252669558d3c01de94ac61ab34b352b
- Fingerprint 140 d5b3810eccaceed3d29f1374b6f1cf5bf6f952467146c24da9ff9fdf7d5086f5
- Fingerprint 141 6bcb4faf08e97d5f5a0fca6538239cc321de34ef75fbe56f79d1d886bbc484be

Zestaw obejmuje 43 przypadki z runnera 140 i 23 nowe. Kontrolowany przebieg wielocykliczny wykorzystuje produkcyjny callback Core na każdym ticku wejścia. Natywne metody parsera, ActionHandler i ActionSweep działają na źródłowych grafach odpowiednich broni. Skan wrogów, cel, geometria, C++, animacja, złożone efekty oraz odczyt fizycznych klawiszy mają granice fixture. Szczegóły są w OPEN_ISSUES_141.csv.

W rzeczywistej funkcji special_value137() potwierdzono odczyt wartości z konfiguracji źródłowego shotgun_p1_m2 i zachowanie jej współdzielonych danych. Granicę kalkulacji obrażeń reprezentuje ustalony wynik. Domyślne ustawienie i klucz migracji sprawdzono w zachowanych plikach SmartAiming.

Mediana CPU dla 20 000 wywołań w pięciu parach wyniosła 27.02 → 16.86 ms dla wygaszania rezerwacji i 67.50 → 81.21 ms dla stabilnego guard w arbitrze. Pomiar obejmuje Lua 5.4 w kontrolowanym środowisku.

**PARTIAL / LIVE_REQUIRED**. Walidacja potwierdza wyniki offline. Pełny silnik, pozostałe warianty marków, LuaJIT i rzeczywista rozgrywka pozostają do weryfikacji.
