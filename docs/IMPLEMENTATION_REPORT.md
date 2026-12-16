# SmartTide Smart Family 1.4.3 B18 - OFFLINE-142

## Zakres i materiał źródłowy
Kontynuacja dokładnie OFF141 (`e2a1dfd311d56ef1243416a33202f81b82560dc2682f0bf756b6809132d404af`). Materiał: log 16.12.2026 10:32:47, oryginał BetterInventory 3.9.5 oraz zachowane w instalacji źródła odniesienia Darktide 1.14.2. Log pochodzi z gry 1.14.0-b842021; nie utożsamiamy wersji źródeł odniesienia z faktyczną wersją runtime. Nie uruchamiano gry, kompilacji ani testów.

## 1. Usunięcie sprzeczności H40/Auto Crafter
OFF141 wybierał rzadkość 5 i Power >=400 w polityce H40, lecz `validate_trait_mutation_item` wymagał maksimum gry, niezależnie od ścieżki. Oryginał BetterInventory 3.9.5 zawiera ten sam próg maksimum oraz celową kontrolę końcowego przedmiotu w `auto_crafter/core/phase4_workflow.lua`. Próg H40 400 jest zachowaną polityką SmartTide (raport OFF138). Natywne referencyjne `crafting_settings.lua` i `crafting_mechanicus_settings.lua` mają receptury `replace_perk` i `replace_trait` bez warunku Power 500; usługi craftingu zachowują natywną egzekucję operacji i walidację po stronie serwera. W OFF141 sześć lokalnych niepowodzeń na Power 400/460 nie miało odpowiadających żądań craftingu. Rzeczywista treść odrzucenia była ucięta w logu; sprzeczność źródeł jest wystarczająca do wyjaśnienia tej blokady, lecz nie dowodzi, że nie istnieją inne problemy.

- Jeden próg H40 `weapon_builds.MIN_POWER=400` jest używany do wyboru i przekazywany do istniejącej ścieżki wybranej operacji.
- Dla wybranego H40 `build` backend stosuje próg tej polityki jedynie przy zgodnym UUID, właścicielu, bieżącej nazwie przedmiotu, grupie, slocie, docelowym ID i tierze, potwierdzonym Power i rzadkości 5, dla ścisłego wymaganego GodRoll keepera, nie współdzielonego ani migrowanego.
- Dla oryginalnego Auto Craftera bez wybranej operacji H40 nadal obowiązuje natywne maksimum używane przez oryginalny kontroler. Nie zmieniano ręcznego craftingu ani jego hooków, receptur, dopuszczalnych tierów, sprawdzania duplikatów, unlocked Mastery, rezerw, natywnych argumentów usług i odczytu potwierdzającego obie cechy grupy.
- Nie rozszerzono automatycznej zmiany atutów na Curio. Nie zmieniono progu automatycznego Empower 300 ani progu ulepszania rzadkości broni. Nie dodano nowych harmonogramów, ponawiania operacji lub globalnych blokad.
- Lokalny błąd walidacji H40 zwraca przyczynę bez tworzenia odrzuconego Promise udającego zleconą mutację. `Controller.dispatch_selected` przekazuje tę przyczynę, `run` raportuje `NOT_DISPATCHED`/`pre_dispatch`, zwalnia bieżącą dzierżawę i nie tworzy `pending_actions` ani nie oznacza operacji jako wykonanej. Niepewne rzeczywiście wysłane operacje nadal podlegają istniejącej ochronie i readback; nie są automatycznie powtarzane przez tę zmianę.

## 2. Błędy i czytelne logowanie
- Natywne `promise.lua` umieszcza właściwy błąd w `description`, `message` lub `error` i dodaje `__traceback`, `__locals`, `__fatal_message`. Raport najpierw wydobywa kod, status i właściwą przyczynę (w tym zagnieżdżone pola); nie wypisuje obszernych zmiennych i stosów Promise. Pole `reason` jest ograniczone do 600 znaków. Gdy przyczyna nie jest dostępna, podaje tylko dostępne dane, nie wymyśla kodu.
- `BI_OPERATION action=CRAFTING_BUILD` pozostaje zgodne z OFF141; nowe pole `build_operation` rozróżnia `ZMIANA_ATUTU` i `ZMIANA_BLOGOSLAWIENSTWA`. Zapisuje poprzednią cechę i tier przed wywołaniem, cel, koszt receptury, a po istniejącym readback także rzeczywiście odczytaną cechę i tier. Wymiana niepotwierdzona nie jest oznaczana jako zakończona.
- Nazwa atutu korzysta z `Items.trait_description(definition,tier,lerp)` tak jak natywne menu i katalog; nazwa błogosławieństwa z natywnej lokalizacji. Jeśli lokalizacja lub definicja jest niedostępna, zachowujemy dostępną nazwę z katalogu lub identyfikator techniczny. Nie narzucamy języka niezależnie od gry.
- `ZMIANA_PRESETU`, `ZMIANA_WYPOSAZENIA`, przenoszenie ulubionych i rezerwacji: źródłowy oraz docelowy UUID, nazwy, Mk, slot i dostępna moc/rarity celu z tej samej istniejącej migawki. `CONFIRMED` nadal oznacza istniejącą weryfikację powiązania, a nie osobne potwierdzenie wszystkich właściwości celu.
- `BI_NATIVE` dla `replace_perk_in_weapon` zapisuje tier z piątego argumentu; `replace_trait_in_weapon` z czwartego, zgodnie z różnymi podpisami natywnej usługi.
- Bez dodatkowych odczytów backendu dla logowania i bez optymalizacji istniejącego kodu.

## 3. Zachowane działanie
Rezerwy standardowe i Mastery/Power: Credits 50000, Plasteel 0, Diamantine 0. Wyjątki zakupu GodRoll i ARMOURY_BUY_NATIVE_ONLY, zakup/sprzedaż, Curio, Empower, Mastery, Mk, odświeżanie portfela, ustawienia, pozostałe mody i źródła referencyjne pozostają bez zmian. W OFF141 obserwowano `BI_WALLET REFRESHED`, ale sam log nie dowodzi wyświetlenia wartości przez widżet.

## 4. Przykładowe nowe wpisy (ilustracyjne, nie wyniki gry)
```
BI_OPERATION action="CRAFTING_BUILD" build_operation="ZMIANA_ATUTU" event="CONFIRMED" summary="Felix(Skitarius) | CRAFTING_BUILD | <bron> | ... | ZMIANA_ATUTU | stara: <atut> tier=3 | nowa: <atut> tier=4 | CONFIRMED"
BI_OPERATION action="CRAFTING_BUILD" event="NOT_DISPATCHED" stage="pre_dispatch" reason="code=auto_crafter_unavailable | <rzeczywisty powod>"
BI_OPERATION action="ZMIANA_PRESETU" event="CONFIRMED" item="<stary przedmiot>" item_target="<nowy przedmiot>" replacement_gear_id="<UUID>" slot="<slot>"
```

## 5. Zmodyfikowane źródła
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_inventory.lua` (+2/-2)
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_localization.lua` (+2/-2)
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_operation_reporting.lua` (+129/-8)
- `mods/BetterInventory/scripts/mods/BetterInventory/BetterInventory_operations.lua` (+2/-1)
- `mods/BetterInventory/scripts/mods/BetterInventory/auto_crafter/core/controller.lua` (+2/-2)
- `mods/BetterInventory/scripts/mods/BetterInventory/auto_crafter/darktide/backend.lua` (+50/-7)
- `mods/BetterInventory/scripts/mods/BetterInventory/policies/weapon_builds.lua` (+1/-0)

## 6. Identyfikacja i status
- Source SHA256: `9ec1aecfcc375f1f2ced3fea269369f5d0fc93b31c524afa880f767e77c431f4`
- Predecessor source SHA256: `e2a1dfd311d56ef1243416a33202f81b82560dc2682f0bf756b6809132d404af`
- Predecessor archive SHA256: `c0430644ddce820888cc90cd6e77a0662259574304476a6fa0eb88fef0ec91e8`
- Zmodyfikowane pliki funkcjonalne Lua: 7. Instalacja: 1240 plików. Zachowana kompletna struktura archiwum.
- `VALIDATION_STATUS=NOT_ATTEMPTED`. Brak kompilacji, testów, symulacji, uruchamiania gry i operacji na koncie. Nie korzystano z GitHuba. OFF142 nie został jeszcze zweryfikowany runtime. Nieukończona pełna rekonstrukcja oryginalnego wykonawcy i pełny audyt OFF139; nie oznaczamy całego projektu jako zakończonego. Automatyzacja wykonuje rzeczywiste wydatki i usuwa przedmioty; przed włączeniem na koncie wymagana jest zewnętrzna weryfikacja. Nie resetuj istniejących ustawień i historii.
