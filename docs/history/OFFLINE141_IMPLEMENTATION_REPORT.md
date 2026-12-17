# SmartTide Smart Family 1.4.3 B18 - OFFLINE-141

## Zakres
Kontynuacja dokładnie OFF140. Rozszerzenie logów automatyzacji o `summary`, `actor`, `character`, `class`, `item`, `item_id`, `mk` i dostępny stan po operacji. Dane postaci z profilu decyzji lub istniejącego świeżego odczytu listy postaci, dopasowanie po dokładnym character_id. Nazwa przedmiotu i Mk z natywnych funkcji Items / MasterItems oraz lokalizacji gry, nie ze zgadywania po nazwie pliku. Zachowano identyfikatory techniczne. Brak danych oznacza brak pola, UNKNOWN albo identyfikator techniczny. Zasoby Mastery wspólne dla konta nie są przypisywane przypadkowej postaci. Przy współdzielonym przedmiocie identyfikacja dotyczy kontekstu decyzji, nie dowodu własności.

## Rezerwy
| Polityka | Credits | Plasteel | Diamantine |
|---|---:|---:|---:|
| RESERVE_STANDARD | 50000 | 0 | 0 |
| RESERVE_MASTERY_POWER_CAP | 50000 | 0 | 0 |

Mechanizm kontroli dostępnych środków, kosztów i minimalnego salda zachowany. Materiały mogą być zużyte do zera. Zakupy kwalifikowane GodRoll oraz istniejące wyjątki natywnej dostępności pozostają bez zmian, podobnie jak Marks, limity budżetu i ustawienia użytkownika. Ocena presji kosztów fodder korzysta z istniejącej centralnej polityki zamiast starej wartości 5000. Zmieniono polski i angielski opis rezerw. Nie zmieniano kosztów receptur, priorytetów ani reguł wyboru przedmiotów poza skutkiem żądanej zmiany progów.

## Raportowanie
- `BI_OPERATION` zawiera czytelne pole `summary` oraz szczegóły maszynowe. Zakup potwierdzony używa kwoty `result.amount` z odpowiedzi backendu, jeśli jest dostępna; w przeciwnym razie podaje cenę oferty jako cenę oferty, nie faktyczne obciążenie.
- Empower, rzadkość, Curio, przygotowanie Mastery i build: koszt receptury z istniejącego przebiegu, nie niezależnie zweryfikowane obciążenie portfela. Stan po operacji z istniejącego odczytu; stan obserwowany przy UNCONFIRMED nie oznacza potwierdzenia zamierzonego efektu.
- Zmiana Mk: źródłowa nazwa i Mk, docelowa nazwa i Mk z natywnej definicji, stan po odczycie. Brak potwierdzenia zachowuje status UNCONFIRMED; nie uznajemy samego celu za efekt.
- Discard: osobne wpisy dla każdej pozycji w automatycznej ścieżce batch; metadane zapisane w pamięci na potrzeby raportu przed usunięciem. Zwroty tylko z odpowiedzi backendu. Brak zwrotów nie oznacza zera. Sacrifice: XP z odpowiedzi, jeżeli dostępne. Mastery claim / allocation: track, poziom, nagroda lub cecha / tier, dostępny koszt punktów.
- Curio: metadane i koszt bieżącego kroku pozostają wyłącznie w pamięci do istniejącego odczytu potwierdzającego; po restarcie koszt historyczny może być nieznany.
- OFF140 `BI_NATIVE`, `BI_NATIVE_ITEM`, `BI_WALLET`, aktualizacja widżetu menu i szczegóły błędów pozostają. Natywne ścieżki bez kontekstu automatycznej polityki mogą nadal mieć tylko UUID lub identyfikator operacji; nie dodano odpytywania backendu dla logowania.
- `CONFIRMED` opiera się na istniejących kontrolach. `NATIVE_RESPONSE` to odpowiedź natywna, nie dodatkowy odczyt. `REQUESTED`, `FAILED`, `UNCONFIRMED`, `OBSERVED_RARITY_CHANGE` zachowują znaczenie z OFF140. Żadna operacja nie jest ponawiana ani zatwierdzana przez log.

## Przykłady ilustracyjne (nie wyniki gry)
```
BI_OPERATION ... summary="Felix(Skitarius) | ZAKUP | <nazwa przedmiotu> | Mk=<Mk> | Melk | zaplacono: 1200 marks | CONFIRMED"
BI_OPERATION ... summary="Felix(Skitarius) | SPRZEDAZ_DISCARD | <nazwa przedmiotu> | zwrot: 400 credits + 80 plasteel | CONFIRMED"
BI_OPERATION ... summary="Felix(Skitarius) | EMPOWER | <nazwa przedmiotu> | Power 400 -> 410 | koszt receptury: 100 plasteel | CONFIRMED"
BI_OPERATION ... summary="Felix(Skitarius) | ZMIANA_MK | <nazwa przedmiotu> | Mk=<stary> | Mk -> <nowy> | CONFIRMED"
BI_OPERATION ... summary="Felix(Skitarius) | MASTERY_SACRIFICE | <nazwa przedmiotu> | Mastery XP: 1200 | CONFIRMED"
```

## Zmodyfikowane źródła
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_consecration.lua` (+8/-2)
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_profiles.lua` (+2/-0)
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_purchase.lua` (+1/-1)
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_store.lua` (+1/-1)
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_discard_automatic.lua` (+14/-4)
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_localization.lua` (+2/-2)
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_operation_reporting.lua` (+162/-10)
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_operations.lua` (+3/-0)
- `mods/BetterInventory/scripts/mods/BetterInventory/policies/resource_reserves.lua` (+3/-3)

## Identyfikacja i status
- Source SHA256: `e2a1dfd311d56ef1243416a33202f81b82560dc2682f0bf756b6809132d404af`
- Predecessor source SHA256: `a6bc5f706733bda39c2e7e39335bae28e810b03966d4dd9fe90a627e509dff1e`
- Predecessor archive SHA256: `4685bf002794731892a77331939ecd991668b4fbb9f1e722d867367ff47213eb`
- Zmodyfikowane pliki funkcjonalne Lua: 9. Instalacja: 1240 plików. Zachowana struktura instalacyjna, pozostałe mody oraz istniejące narzędzia walidacyjne.
- Nie wykonywano optymalizacji, GitHub, kompilacji, testów, symulacji ani uruchamiania gry. Wyłącznie implementacja i pakowanie. Brak dowodu runtime, w tym aktualizacji salda OFF140/141. Nieukończona pełna rekonstrukcja oryginalnego wykonawcy i pełny audyt OFF139. Automatyzacja wykonuje rzeczywiste wydatki i usuwa przedmioty; nie zatwierdzono wydania do użycia na koncie przed weryfikacją. Nie resetuj istniejących ustawień i historii.
