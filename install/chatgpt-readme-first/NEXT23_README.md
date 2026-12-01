# Smart Family NEXT23 — instalacja i granice walidacji

Wydanie `SMARTFAMILY_NEXT23`, build `NEXT23_20261121`, bazuje bezpośrednio na pełnym produkcyjnym NEXT22. Jest kompletnym modpackiem. SmartDefense i SmartCombatCore mają wersję **4.7.10.50**. SmartMelee pozostaje **4.7.10.88**, SmartAiming **4.7.10.106**; ich kod i poprzednie znaczniki komponentów zachowano celowo.

## Instalacja

1. Zamknij Darktide. Zachowaj kopię aktualnego katalogu modów i własnych ustawień, aby móc wrócić do NEXT22.
2. Rozpakuj `MODPACK_HOTFIX146_27_SMARTFAMILY_NEXT23_FULL_INSTALL.zip`.
3. Skopiuj **zawartość** katalogu `MODPACK_HOTFIX146_27_VALUE_BASED_MELEE_COOPERATIVE_TURN_IO_PL_FULL_INSTALL` do katalogu głównego gry, w którym znajduje się obecny katalog `mods`, i zatwierdź zastąpienie plików tego modpacku. Nie twórz `mods/mods` ani dodatkowego poziomu katalogu instalatora w grze.
4. Zachowaj dostarczoną kolejność `mods/mod_load_order.txt`. Nie zmieniono binariów ani loadera. Istniejące ustawienia funkcji nie zostały przestawione.
5. Po uruchomieniu sprawdź marker `SMARTFAMILY_NEXT23 component=SmartDefense` i wersje dwóch zmienionych modułów. Znaczniki NEXT21/NEXT22 w niezmienionych komponentach nie oznaczają błędnego pakietu.

Ten dokument opisuje bieżącą instalację NEXT23. Starsze `README.md`, `INSTALL.md` i dokumenty HOTFIX/NEXT21/NEXT22 w tym katalogu są zachowaną historią poprzednich zmian; nie są instrukcją ponownego usuwania Information Overload przy aktualizacji NEXT22 → NEXT23.

## Zakres

Naprawy dotyczą obrony: natywnych faz i epizodów zagrożeń, zachowania własnego bloku, dostępności parry, kosztów staminy i dodge, powtórnego sprawdzania geometrii, wiarygodności uczenia oraz zwalniania własnych rezerwacji. Minimalne integracje pozostają w istniejącym Core. SmartMelee, SmartAiming, SmartAbilities, SmartPetCommander, Information Overload PL i pozostałe moduły zachowują bajty NEXT22. Nie dodano właściciela wejścia, kamery, zegara ani nowego hooka.

## Diagnostyka

Szczegółowy zapis wykorzystuje istniejące ustawienie **SmartDefense → Debug**, domyślnie wyłączone, i istniejący ograniczony Flight Recorder. Do prób LIVE można je włączyć na czas krótkiego scenariusza. Polecenie DMF `smartdefense_next23_status` wypisuje ostatnich maksymalnie 16 rekordów lokalnej diagnostyki. Nie inicjuje ataku ani obrony. Wyłączenie Debug zatrzymuje szczegółowe zbieranie; zachowany bufor pozostaje dostępny do odczytu aż do resetu runtime.

`THREAT_OBSERVED`, `DEFENSE_PLANNED`, `INPUT_ACCEPTED`, `NATIVE_DEFENSE_STARTED`, `BLOCK_CONFIRMED` i `PARRY_CONFIRMED` mają osobne znaczenia. `has_blocked` w aktywnej akcji parry nie dowodzi perfect parry ani kontaktu riposte. Brak obrażeń nie jest dowodem skutecznego dodge. Nieobserwowane etapy pozostają `UNKNOWN`.

## Status

**PRELIVE_CANDIDATE_SOURCE_AND_OFFLINE_VALIDATED**. Darktide nie był uruchomiony w środowisku walidacji. Dostarczony starszy log dotyczy NEXT21, nie NEXT22 ani NEXT23. Oznaczenie klienta `1.13.0-b819406` traktowane jest jako 1.13.4 zgodnie z informacją użytkownika. Wszystkie szczegółowe wyniki, zachowane 1300 testów, nowe przypadki, źródła referencyjne i plan LIVE znajdują się wyłącznie w osobnym `SmartFamily_NEXT23_CLEAN_VALIDATION.zip`.

Manifest `chatgpt-readme-first/MANIFEST_SHA256.txt` obejmuje każdy plik instalatora poza samym manifestem. Osobny runner walidacji sprawdza jego zawartość, zakres zmian i zgodność testowanych źródeł z tym instalatorem.
