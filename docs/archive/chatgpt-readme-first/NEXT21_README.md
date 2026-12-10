# Smart Family NEXT21 - pełny instalator

Aktywne wydanie: **SMARTFAMILY_NEXT21 / NEXT21_20261121**. To poprawiona produkcja
sprawdzona na źródłach i w wykonywalnych testach offline. Nie uruchomiono NEXT21 w
kliencie gry; efekt serwera pozostaje UNKNOWN. Wszystkie 11 historycznych PARTIAL
pozostaje PARTIAL, bez sztucznego zamknięcia przez testy offline.

## Instalacja i identyfikacja

1. Zamknij grę i zachowaj kopię aktualnych katalogów modów oraz własnych ustawień.
2. Rozpakuj to archiwum. Zachowany katalog główny instalatora zawiera `mods/`,
   `binaries/`, `bundle/`, `chatgpt-readme-first/` i `MODPACK_VERSION.json`.
3. Skopiuj jego zawartość do tego samego katalogu instalacji Darktide, do którego
   instalowano pełny NEXT20. Zachowaj standardowy sposób uruchamiania już używanego
   loadera/DMF. Nie instaluj drugiej kopii SmartCombatCore ani SmartMelee pod inną nazwą.
4. Zachowano wszystkie 50 pozycji i kolejność w `mods/mod_load_order.txt`.
5. Po uruchomieniu odszukaj w logu **SMARTFAMILY_NEXT21 build=NEXT21_20261121**.
   Historyczne dokumenty w katalogu readme opisują poprzednie wydania; bieżąca
   identyfikacja jest w tym pliku i `MODPACK_VERSION.json`.

## Zakres

Poprawiono wyłącznie SmartCombatCore, SmartMelee, SmartAiming oraz udowodnione
błędy czasu w SmartDefense, SmartAbilities i SmartPetCommander. Pozostałe mody,
w tym wszystkie 148 plików InformationOverload, są bajtowo zgodne z NEXT20.
Nie dodano nowego właściciela wejść, kamery, obrony ani systemu bones/hitbox.

Zmiany obejmują domeny zegarów, wspólne epoki, prawidłowy HOLD/RELEASE, warunkowe
wejścia parsera, spójność grafu, stabilność kamery i atrybucję obserwacji. Wartość
lokalnego kontaktu albo raportu obrażeń nie jest ogłaszana jako potwierdzenie serwera.

## Integralność i walidacja

`MANIFEST_SHA256.txt` obejmuje wszystkie pliki instalatora z wyjątkiem samego
manifestu. Hash manifestu i całego ZIP znajduje się w oddzielnej walidacji.
Testy oraz raporty są wyłącznie w `SmartFamily_NEXT21_CLEAN_VALIDATION.zip`.
Uruchomienie `run_next21.py` z tej walidacji sprawdza CRC ZIP, pełny manifest,
identyczność testowanych sześciu modułów z instalatorem, historyczne regresje i
nowe scenariusze na NEXT20 oraz NEXT21. Nie instaluje modów ani nie uruchamia gry.

Szczegółowy raport, ograniczenia, kontrakt API, dane BEFORE/AFTER oraz plan testów
LIVE są w osobnym archiwum walidacyjnym. Nie ma trzeciego archiwum ALL-IN-ONE.
