# SMART FAMILY NEXT30

Wydanie **Complete Recovery + verified production fixes** z finalnego NEXT29.
Marker wydania: `SMARTFAMILY_NEXT30`. Stan: **OFFLINE_VALIDATED / LIVE_UNVERIFIED / PARTIAL**.
Nie jest to deklaracja uniwersalnie optymalnej gry ani zera wszystkich UNKNOWN.

## Instalacja

Przeczytaj `INSTALL.md`. Zachowano strukturę, loader, binaria i kolejność ładowania
z finalnego NEXT29. Nie skopiowano mechanicznie starszego modpacku.

## Co zawiera

- Selektywne odzyskanie dwóch linii NEXT28 po rozliczeniu 33 spornych plików i 3 konfliktów.
- Poprawki wycen melee, rezerwy secondary, cache i powrotu z niewysłanej rezerwacji Block.
- Poprawny timing staffów dla dodatnich natywnych skal poniżej 1 i cztery ścieżki odczytu obrażeń pocisków.
- Rzeczywiste podłączenie świeżego kontekstu Mortis do istniejących cache Melee/Aiming, bez drugiego mnożnika buffów.
- Dokładniejsze lokalne rozpoznanie pięciu profili efektów Ogryna.
- BetterInventory/Pokuty: account-wide pending reservations, legalny finalny Mastery zastąpionych Godrolli, świeża rekwalifikacja keepera przed DELETE.
- Zachowane BUY, Plasma, full-auto, F/G, Poxburster Push→Escape, Pet, Dynamic Pokuty, Decode i Havoc.

## Weryfikacja i granice

**4065 głównych asercji + 23 kontrole pomocnicze**. W 4065 zawiera się 3804 zachowanych
(w tym 559 na zamrożonych źródłach historycznych) oraz 261 nowych. **102 ścisłe
FAIL→PASS** to asercje, nie 102 niezależne usterki. Powtórki testów właścicieli i runtime nie
powiększają sumy. Wszystkie 973 pliki runtime Lua/.mod kompilują się w LuaJIT 2.1.

Pełna dokumentacja, diff, runner, historia i dowody znajdują się wyłącznie w osobnym
`SmartFamily_NEXT30_CLEAN_VALIDATION.zip`. Ten instalator nie zawiera nowych testów.
Istniejący wewnętrzny plik testowy biblioteki DMF jest zachowany bajtowo jako część frameworka.

Mikrobenchmark melee w 11 scenach wykazał średnio 0,960 → 1,048 ms (+9,13%), przy lepszych
wybranych decyzjach i mniejszej łącznej liczbie native queries w dużej macierzy.
Nie deklarujemy poprawy FPS. Szczegółowe granice: `KNOWN_LIMITATIONS.md`.

## Ustawienia i dane

Aktualizacja nie włącza po cichu destructive cleanup, Mastery sacrifice, auto-switch
lub edycji aktywnego builda. Zachowuje favorite, locked, presety, pending i native
readback. Istniejący ręczny OFF Havoc pozostaje OFF. Mortis auto-choice domyślnie
pozostaje wyłączony. Historyczne statystyki Information Overload są niezmienione.

Starsze README w tym katalogu są historią wcześniejszych wydań. Bieżące zasady to
ten plik, `NEXT30_README.md`, `INSTALL.md` i `MODPACK_VERSION.json`.
