# Smart Family NEXT32

Zamknij Darktide, zachowaj kopię katalogu modów i swoich ustawień, a następnie zastosuj dotychczasowy `INSTALL.md`. Przed użyciem automatycznego porządkowania sprawdź `/gear_migration_status` oraz efektywne opcje w BetterInventory.

Profil NEXT32 jednorazowo włącza Lifecycle, jego porządkowanie, migrację non-Godrolli, obsługę ręcznych presetów oraz Mastery. Po tym zapisie zmiany ustawień dokonane przez gracza obowiązują również po ponownym uruchomieniu. Generic Quick Discard zachowuje własny tryb. Lifecycle ma pierwszeństwo dla typów obsługiwanych przez jego potwierdzoną ścieżkę.

BetterInventory porównuje właściciela, exact Mk albo typ Curio, fizyczną sztukę i właściwości zestawu. Po wykonaniu migracji sprawdza niezależny odczyt natywnego zapisu lokalnego i ponownie sprawdza referencje przed SELL/Mastery. Przy niepewnym zapisie, nierozliczonym pending lub konflikcie przedmiot pozostaje chroniony. Wounds zachowuje bramkę kolekcji Health, Toughness i Stamina. BUY nadal ma wycenę, środki i readback oraz celowo działa bez rezerwy handlowej.

AuspexHelper używa aktywnych celów natywnych stref i utrzymuje podświetlenie po schowaniu Auspexa. Przełącznik `Pokazuj pozostałe cele aktywnego skanowania` daje kontrolę po migracji. Ustawienia podglądu przez ściany oraz własnych ikon działają osobno.

SmartMortis domyślnie po migracji używa `FIRST_CHOICE_MANUAL_THEN_AUTO`. `/smartmortis_status` pokazuje tryb, rekomendację i powód. `/smartmortis_import_preferences "C:/ścieżka/MORTIS_PREFERENCJE_NEXT32.csv"` ładuje lokalne dane CSV i potwierdza wartości efektywne. Import wpływa na ranking aktualnie oferowanych legalnych nagród.

Wyniki kontroli, dokładny zakres i granice dowodu znajdują się w `SmartFamily_NEXT32_CLEAN_VALIDATION.zip`. W środowisku walidacji transakcje i wybory wykonywano na kontrolowanych danych testowych.
