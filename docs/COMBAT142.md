# SmartTide OFFLINE-142 - system walki

Punkt odniesienia to commit `aeffb684` i dołączone skrypty Darktide 1.14.2. Katalog dotyczy tych źródeł. Dostępność przedmiotów na koncie, mapowanie po stronie serwera i powodzenie akcji w grze pozostają do sprawdzenia.

## Zakres danych

- [Umiejętności](abilities142.csv) zawierają 70 definicji ośmiu archetypów, łącznie z nieaktywnym rozkazem i techniczną pulą Faith. Puste pole oznacza brak deklaracji. Czas bazowy to koszt podzielony przez przyrost bez efektów, pauz i wydatków. Koszt strzykawki Brokera zależy od profilu.
- [Szablony](weapons142.csv) obejmują 218 wpisów rejestru. W 77 melee i 66 dystansowych słowa kluczowe i nazwa Mk w UI są zgodne. `missile_launcher` jest Blitzem. `needlepistol_p1_m3` i widoczny w UI `laspistol_p1_m2` wymagają potwierdzenia mapowania. Kolumny akcji obejmują deklaracje dosłowne. Przejścia warunkowe, generowane akcje i koszty ocenia właściciel w czasie gry.
- [Talenty](talents142.csv) indeksują bloki deklaracji, ich pozycje i bezpośrednie odwołania do zdolności, reguł i buffów. Zależności tworzone przez funkcje oraz aktywny zestaw gracza wymagają odczytu w grze.

Odtworzenie katalogów z katalogu głównego repozytorium wymaga Pythona i biblioteki Lua 5.4.

```sh
python3 -B validation/harness/combat_catalog142.py
python3 validation/harness/lua54.py run validation/harness/ability_catalog142.lua native_source/Darktide-Source-Code-1.14.2 > docs/abilities142.csv
```

## Właściciele decyzji

SmartCombatCore zbiera zagrożenia i rozstrzyga wejścia. SmartDefense ocenia kontakt, osłonę i drogę uniku. SmartMelee buduje graf z aktywnego szablonu i sprawdza skutki kolejnych akcji. SmartAiming prowadzi kamerę i oddzielnie obsługuje wyzwalanie ataku. SmartAbilities wybiera F/G i kontroluje przejścia, a SmartPetCommander obsługuje osobny cykl rozkazu gwizdka i czaszki. Do decyzji o wydaniu zasobu potrzebne są dostępność akcji, cel i obserwacja bieżącego właściciela.

W źródłach gry `PlayerUnitAbilityExtension` obsługuje ciągły przyrost, pauzy, koszty i modyfikatory. Talenty `veteran_grenade_replenishment` i `adamant_grenade_replenishment` uruchamiają własny licznik dopiero przy niedoborze. Zwroty warunkowe po zabójstwach, trafieniach lub aktywacji talentu (m.in. Broker, Zealot, Ogryn, Cryptic) wymagają odczytu otrzymanego ładunku. Psyker uwzględnia Peril, a Dauntless korzysta ze wspólnej puli. W bazie cztery trasy Dauntless (Whip, Banner, Buff Drone, Syringe) są oznaczone `pending_route`. Samo rozpoznanie kosztu nie wystarcza do ich włączenia.
