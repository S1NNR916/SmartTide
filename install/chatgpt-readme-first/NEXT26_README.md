# Smart Family NEXT26 — instalacja i pierwszy start

Wydanie z 22 listopada 2026 r. bazuje wyłącznie na produkcyjnym NEXT25.
Naprawy wynikają z dwóch logów LIVE NEXT25, zapisanych statystyk Information
Overload, źródeł gry oraz odtwarzalnych testów offline. NEXT26 nie uruchomiono
w kliencie Darktide podczas prac; jego skuteczność LIVE pozostaje do sprawdzenia.

## Instalacja

1. Zamknij Darktide. Zachowaj kopię obecnego modpacku i własnych ustawień.
2. Rozpakuj pełny instalator. Zawartość katalogu
   `MODPACK_HOTFIX146_27_VALUE_BASED_MELEE_COOPERATIVE_TURN_IO_PL_FULL_INSTALL`
   skopiuj do katalogu gry zgodnie z dotychczasową strukturą. Nadpisz dostarczone
   pliki; unikaj dodatkowego poziomu katalogu i `mods/mods`.
3. Zachowaj dostarczony `mods/mod_load_order.txt`. Kolejność, DMF, loader i binaria
   są identyczne z NEXT25. ZIP-a walidacji nie instaluj w grze.
4. Zaktualizowane komponenty: SmartAbilities **4.7.10.52**, SmartAiming
   **4.7.10.108**, SmartDefense **4.7.10.52**, SmartPetCommander **4.7.10.51**,
   BetterInventory **3.7.5**. Core, SmartMelee, PenanceAdvisor i Information
   Overload zachowują poprzednie wersje i bajty.
5. Po starcie sprawdź marker SmartAbilities NEXT26 i pole
   `coordinator_started=true` z `smartabilities_native_bridge146`.
   Sam marker kontrolera nie dowodzi poprawnej instalacji koordynatora.

## Najważniejsze zmiany zachowania

Koordynator F/G kompiluje się w LuaJIT/Lua 5.1: zbyt duża liczba upvalues
przestała blokować instalację. Dotychczasowa transakcja wejścia pozostaje w Core.
Granaty zachowują natywne equip/aim/throw/release, zasoby i anulowanie NEXT25.
Żaden lokalny ACK ani zużycie zasobu nie jest przedstawiany jako trafienie.

Nuncio-Aquila może zostać wybrana proaktywnie przy trzech rzeczywiście walczących
wrogach w natywnym promieniu albo przy dwóch, jeśli Toughness wynosi poniżej95%
lub blisko znajduje się sojusznik. Wymagane są dotychczasowe ustawienie
proaktywności, readiness, zasób, legalny stan i brak aktywnej lokalnej aury.
Natywny promień jest odczytywany ze źródła gry; nie ma nowego obrotu kamery.

SmartDefense ponownie rozpatruje świeży, natywnie nieblokowalny atak podczas
własnego automatycznego bloku. Dodge nadal wymaga poprawnego okna, zasobu,
bezpiecznego kierunku i zgody istniejącego właściciela wejścia. Nie każdy atak
Crushera jest natywnie nieblokowalny.

Full-auto zachowuje HOLD podczas przejścia na świeży legalny cel tej samej
natywnej akcji. Shotgun uwzględnia deterministyczne pierścienie właściwego
naboju; nie otrzymał nieograniczonego zasięgu ani zgody na ogień przez przeszkody.

Cyber-Mastiff może wykorzystać istniejący wyjątek boss/rescue także przy
ostatnim ładunku. Automatyczna detonacja nadal jest domyślnie wyłączona;
ustawienia użytkownika nie są nadpisywane. Nie oznacza to pełnej aktualizacji
SmartPetCommander.

BetterInventory porównuje istotną treść oferty zamiast adresu tabeli ceny.
Nadal obowiązują kontrola kwoty, waluty, przedmiotu, statystyk, kontekstu postaci,
trwałego intentu i ACK/readback. Podczas prac wykonano tylko testy z backendem
kontrolowanym; nie dokonano zakupów ani zmian prawdziwego loadoutu.

## Diagnostyka, testy i powrót

Szczegóły `smartabilities_native_bridge146 on` są opcjonalne. Polecenie `off`
wyłącza szczegóły; ustawienie domyślne pozostaje wyłączone. Istniejący bufor
jest ograniczony. Liczniki gotowości i odmów są próbkami oceny, nie liczbą
unikalnych udanych aktywacji. SmartDefense raportuje osobne przyczyny odmowy
Dodge; brak obrażeń nie staje się dowodem udanego uniku.

Kompletny plan LIVE, macierze, porównania i `run_next26.py` znajdują się w
osobnym ZIP-ie walidacji. Tryb `--startup-only` wykonuje kompilację i start na
kodzie instalatora bez uruchamiania gry, zmiany ustawień ani zakupów.
Pełny manifest obejmuje wszystkie pliki instalatora oprócz samego manifestu.

Aby wrócić do NEXT25, odtwórz pełną wcześniejszą kopię. Usuń wyłącznie nowy
`SmartAbilitiesInputRuntime.lua`, jeśli odtwarzasz przez nadpisanie, i nie mieszaj
pojedynczych plików koordynatora między wydaniami. Dane historyczne I/O i
ustawienia użytkownika pozostają poza operacją aktualizacji.
