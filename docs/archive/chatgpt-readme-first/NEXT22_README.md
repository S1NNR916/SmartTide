# Smart Family NEXT22 - pełny instalator

Aktywne wydanie: **SMARTFAMILY_NEXT22 / NEXT22_20261121**. Baza: finalny NEXT21.
Status: wykonane testy źródeł i regresje OFFLINE; NEXT22 nie był uruchamiany w Darktide
w tym środowisku. Nowy log użytkownika dotyczy NEXT21. Efekt serwerowy: UNKNOWN.

## Instalacja

1. Zamknij Darktide i zachowaj kopię obecnych modów oraz własnych ustawień.
2. Rozpakuj pełny instalator. Zachowany katalog główny zawiera `mods/`, `binaries/`,
   `bundle/`, `chatgpt-readme-first/` i `MODPACK_VERSION.json`.
3. Skopiuj jego zawartość do tego samego katalogu głównego gry, w którym działa NEXT21.
   Korzystaj z dotychczasowego loadera/DMF. Nie twórz drugiej kopii Smart Family pod inną nazwą.
4. Zachowano bajty i wszystkie 50 aktywnych pozycji `mods/mod_load_order.txt`.
   Plik może zawierać historyczny komentarz NEXT21; kolejność nie jest migrowana.
5. Po uruchomieniu sprawdź marker **SMARTFAMILY_NEXT22 build=NEXT22_20261121**.
   Bieżące wersje: SmartMelee 4.7.10.88, SmartAiming 4.7.10.106.

## Co zmieniono

Istniejący sensor przekazuje do SmartMelee ograniczoną listę widocznych pierwszych powierzchni.
SmartMelee wybiera primary na podstawie bieżących legalnych akcji i natywnych sweepów;
SmartAiming koryguje kamerę tylko zgodnie z tym celem. Kontakt możliwy bez obrotu ma
pierwszeństwo. Skorygowano podział budżetu raycastów oraz użycie lokalnego katalogu.
Zachowano model TTK, wejścia Core, zegary, historię combo oraz priorytet użytkownika i obrony.
Naprawiono właściciela opcji diagnostycznej oraz zbędne czyszczenie cache grafu przy zmianie
aktualnej akcji. Weryfikacja zależności cache nadal działa przy każdym odczycie.

Zmienione moduły: **wyłącznie SmartMelee i SmartAiming**. SmartCombatCore, SmartDefense,
SmartAbilities, SmartPetCommander, SmartRecoil, InformationOverload, loader i binaria
są bajtowo zgodne z finalnym NEXT21. Historyczne dokumenty zachowano jako historię;
niniejszy plik i `MODPACK_VERSION.json` identyfikują aktualne wydanie.

## Walidacja i diagnostyka

Testy i raporty są w oddzielnym `SmartFamily_NEXT22_CLEAN_VALIDATION.zip`.
`run_next22.py` wykonuje kompletną kontrolę obu zestawów źródeł, 1194 zachowane asercje,
nowe scenariusze oraz opcjonalne benchmarki; nie instaluje modów ani nie uruchamia gry.
Instrukcje są w `NEXT22_RUNNER_README.md` tej walidacji.
Pełny manifest obejmuje wszystkie pliki instalatora poza samym manifestem.

Do krótkiego testu LIVE można włączyć istniejącą opcję diagnostyczną SmartMelee
`smart_melee_next4_live_diagnostics`, jeśli jest dostępna w interfejsie ustawień;
jej identyfikator i nazwę wyświetlaną sprawdź w planie LIVE. Zdarzenia są ograniczone
i trafiają do istniejącego bufora. `UNKNOWN` oraz brak obserwacji pozostają jawne.
Nie wymagaj centrowania celownika na każdym przeciwniku. Obserwuj, czy cios już trafia
przy niezmienionej kamerze, a przy ręcznym ruchu myszy automatyczna korekta ustępuje.
