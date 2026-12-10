# Smart Family NEXT28

## Zakres

Źródło produkcyjne: oryginalny NEXT27. Zmienione moduły: SmartAiming, BetterInventory, AuspexHelper, PenanceAdvisor, SmartPetCommander i istniejąca obsługa Havoc w Information Overload. Dodano SmartMortis. SmartCombatCore, SmartMelee, SmartDefense i SmartAbilities pozostają bajtowo identyczne z NEXT27; nie cofnięto wcześniejszych zmian.

Staffy: źródłowo potwierdzone primary/secondary, charge i damage type, ograniczone porównanie legalnych sekwencji, rzeczywiste native ticki Inferno, przedział obrażeń Electro, pochodzenie charge, bounded Soulblaze guard i poprawiony cache geometrii. Plasma: native heat i quick/partial/full. Prognozy są warunkowe; kontakt i obrażenia wymagają rzeczywistej obserwacji.

BetterInventory: poprawne wielokrotne wartości ochrony, natywne metadane presetów, odczyt bez tworzenia presetów, ponowna walidacja po GET oraz native inventory readback po delete. Unknown ACK nie uruchamia ponownego destructive request. FP7 nadal chroni ofertę; ograniczony raport nazw/typów różniących się pól pozwoli ustalić brakującą przyczynę LIVE.

Decode: bounded retry/recovery, jawny stan wyczerpania prób, manual takeover, epoki i potwierdzenie ostatniego etapu. SmartPokuty: istniejący preset ID, zmiana w miejscu, opt-in switch/adapt, native readback i ochrona pending gear. Pet: świeże pilne zagrożenie i poprawna atrybucja ACK/obrażeń; nie ACK=hit.

## Ustawienia i diagnostyka

- BetterInventory: `enable_experimental_quick_discard`, `quick_discard_mode` i `quick_discard_safety_mode_next28` (`DRY_RUN`, `CONFIRM_BATCH`, `AUTO_SAFE`). Jawne blokady, favorites, wyposażenie, presety, potrzeby Mastery i pending operacje są respektowane. `/weapon_mk_status` daje odczyt runtime i dokładne powody ochrony; nie wykonuje zakupu ani usunięcia.
- SmartPokuty: `penance_build_mode` (`MANUAL`, `AUTO_PREPARE`, `AUTO_SWITCH_MANAGED`, `AUTO_ADAPT_ACTIVE`), istniejące zezwolenie na zmiany broni i przypisywany klawisz `penance_apply_prepared`. Zwykłe buildy nie są edytowane.
- Havoc: `havoc_auto_claim`; zapisane OFF pozostaje OFF.
- SmartMortis: `/smartmortis_status` odczytuje stan, `/smartmortis_choose <index>` jawnie prosi o bieżącą natywną nagrodę. Nie jest to automatyczny solver synergii. `mortis_diagnostics` jest domyślnie wyłączone.

## Ograniczenia

Nie uruchomiono Darktide w środowisku prac. Najnowszy dostarczony LIVE dotyczy NEXT27 i strzelnicy. Wszystkie wykonywane zakupy/delete/claim/loadout backendy w walidacji są mockowane. Brak pary snapshot/re-quote nie pozwala stwierdzić, które konkretne pole blokuje ofertę LIVE. Ze zrzutów nie da się odzyskać gear IDs ani pełnych statystyk 18 widocznych kart; nie kwalifikujemy ich do usunięcia na podstawie obrazu.

Długie combo, pełny wielocelowy TTK, każda konfiguracja buffów i pełny automatyczny optimizer Mortis pozostają PARTIAL. Świeża prognoza native damage kosztuje więcej CPU; mikrobenchmark nie jest FPS gry. Szczegółowe wyniki i otwarte problemy znajdują się w osobnej walidacji.
