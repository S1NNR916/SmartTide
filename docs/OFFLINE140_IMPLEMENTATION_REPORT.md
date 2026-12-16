# SmartTide Smart Family 1.4.3 B18 - OFFLINE-140

## Zakres
Kontynuacja dokładnie OFF139-PARTIAL. Użytkownik zlecił raportowanie operacji w konsoli, aktualizowanie salda w menu wyboru postaci, bez optymalizacji kodu. Nie zmieniano polityk GodRoll, kosztów, rezerw, wyboru ofert, priorytetów, harmonogramu ani silnika zakupowego. Nie zmieniano innych modów. Nie używano GitHuba. Oryginał BetterInventory 3.9.5 jest już dostępny; porównano jego obsługę odświeżania portfela, a także natywny MainMenuView, ViewElementWallet, StoreService, CraftingService, GearService, MasteryService z dołączonej referencji Darktide 1.14.2. Pełne odtworzenie oryginalnego silnika i audyt pozostałych reguł z OFF139 nadal nie są ukończone.

## Logi
- `BI_OPERATION`: operacje własnej automatyzacji. `REQUESTED` oznacza wybraną operację skierowaną do wykonania, `CONFIRMED` oznacza potwierdzenie istniejącym odczytem kontrolnym (lub lokalne potwierdzenie favorite), `NATIVE_RESPONSE` oznacza rozliczenie Promise bez dodatkowego dowodu z odczytu, `UNCONFIRMED` oznacza brak pełnego potwierdzenia, `FAILED` oznacza błąd obsługi. Żaden błąd nie jest dowodem rollbacku. `NOT_DISPATCHED` oznacza brak przyjęcia przez executor. `OBSERVED_RARITY_CHANGE` oznacza zauważoną zmianę rzadkości bez dowodu, że pochodzi z bieżącego automatu.
- `BI_NATIVE`: obserwacja istniejących natywnych Promise, z identyfikatorem `native_id`. `NATIVE_REQUEST` oznacza wywołanie metody zwracającej Promise, nie dowodzi wysłania HTTP. `NATIVE_RESPONSE` oznacza rozwiązanie Promise, a nie automatycznie powodzenie każdej operacji; błędy poszczególnych pozycji i błędne traits są raportowane osobno. `NATIVE_ERROR` oznacza odrzucenie Promise. `source=game_or_unowned_native` może obejmować operacje ręczne lub natywne gry oraz automatyczne zakupy, które nie przechodzą przez owned scope. `BI_OPERATION` pozwala rozpoznać te zakupy jako automat.
- `BI_NATIVE_ITEM`: pozycje odpowiedzi batch Discard. Faktyczne zwroty walut, jeżeli backend je zwrócił. Brak zwrotu w odpowiedzi nie jest zerowym zwrotem.
- `BI_WALLET`: saldo odczytane przez istniejący widżet menu (credits, marks, plasteel, diamantine) i ewentualny błąd odczytu. Nie szacuje salda na podstawie planowanych kosztów. Niewidoczna waluta w odpowiedzi ma status UNKNOWN. Odświeżenie następuje na wejściu do menu i po rozliczeniu operacji wpływających na saldo, przy braku aktywnej mutacji w istniejącym guardzie. Nie zmienia stanu transakcji. Kolejne zmiany podczas odczytu powodują następne odświeżenie. Nie odświeża portfela na każdej klatce.
- Szczegóły błędów Lua są formatowane z ograniczeniem rozmiaru i z pominięciem kluczy typowo zawierających sekrety; nie drukujemy całych żądań HTTP, tokenów portfela ani nagłówków autoryzacji.
- Raportowanie nie jest warunkiem wykonania operacji. Brak nowego dziennika transakcji, zapisów ustawień i nowych blokad wykonania.

## Przyklady formatu (ilustracyjne, NIE wyniki testow)
```
BI_OPERATION action="ZAKUP" event="CONFIRMED" store="Melk" currency="marks" price="1200" purpose="godroll" gear_id="<UUID>"
BI_OPERATION action="SPRZEDAZ_DISCARD" event="CONFIRMED" gear_id="<UUID>" rewards="{credits:400,plasteel:80}"
BI_OPERATION action="MASTERY_SACRIFICE" event="CONFIRMED" mastery="<pattern>" xp="1200"
BI_OPERATION action="EMPOWER" event="CONFIRMED" power_before="400" target="410"
BI_OPERATION action="KONSEKRACJA_CURIO" event="CONFIRMED" rarity_before="4" rarity_after="5"
BI_WALLET context="operative_selection" event="REFRESHED" credits="50000" marks="1000" plasteel="3000" diamantine="3000"
```

## Zmodyfikowane źródła
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory.lua` (+7/-0)
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_account_mutation_guard.lua` (+20/-1)
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_acquisition.lua` (+3/-0)
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_consecration.lua` (+19/-1)
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_purchase.lua` (+5/-0)
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_discard_automatic.lua` (+17/-0)
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_operation_reporting.lua` (+282/-0)
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_operations.lua` (+23/-3)
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_runtime.lua` (+11/-2)

## Identyfikacja i status
- Source SHA256: `a6bc5f706733bda39c2e7e39335bae28e810b03966d4dd9fe90a627e509dff1e`
- Predecessor source SHA256: `ec96f995c810a63c17ade00e61df360c7c46bdd664d3740234ea6b371793b8c7`
- Predecessor archive SHA256: `3772841683f334cbe293ec12f461327c6684f0cb0d9e603677e7c7c3ca07cc59`
- Zmodyfikowane pliki funkcjonalne Lua: 9 (w tym nowy moduł raportowania).
- Instalacja: 1240 plików. Zachowana pełna struktura `install/`, referencja native i istniejące narzędzia walidacyjne.
- Status: implementacja i pakowanie, bez kompilacji, testów, symulacji i uruchamiania gry. Logi OFF139-PARTIAL nie są dowodem działania OFF140. Automatyzacja wykonuje rzeczywiste wydatki i usuwanie przedmiotów. Nie zatwierdzono wydania do użycia na koncie przed weryfikacją. Nie usuwaj istniejących ustawień i historii.
- Brak pełnego odtworzenia oryginalnego wykonawcy i pełnej kontroli polityk OFF139. Nie deklarujemy potwierdzenia każdej ścieżki native, w tym pełnego zakończenia misji.
