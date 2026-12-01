# Smart Family NEXT27 — instalacja i granice potwierdzenia

Baza: wyłącznie produkcyjny Smart Family NEXT26. Wydanie z 22 listopada 2026.
Status: kandydat po walidacji źródeł i testach OFFLINE. Darktide NEXT27 nie został uruchomiony w środowisku prac. Nowe reakcje wymagają sesji LIVE.

## Instalacja

1. Zamknij Darktide. Zachowaj kopię obecnego katalogu modów i własnych ustawień.
2. Otwórz katalog główny wewnątrz ZIP-a i skopiuj jego pełną zawartość do dotychczasowego katalogu instalacji modpacku. Nadpisz odpowiadające pliki; nie twórz dodatkowego `mods/mods`.
3. Zachowaj własne ustawienia DMF i zapisane dane Information Overload. Aktualizacja nie wymaga ich kasowania ani ponownego układania kolejności modów.
4. Uruchom grę i sprawdź marker `SMARTFAMILY_NEXT27` oraz dostępność SmartCombatCore, SmartDefense i koordynatora SmartAbilities. Testy i runner znajdują się wyłącznie w osobnym archiwum walidacyjnym.

## Zmiany

- SmartDefense rozdziela Dodge, natywny Push z późniejszym oddaleniem i brak udowodnionej odpowiedzi. Korzysta z aktualnego sensora, natywnego fuse/stagger, legalnej geometrii i zasobów.
- Core utrzymuje etap już rozpoczętego żądania Push, sprawdza aktualny ActionHandler oraz kontekst przed zapisem wejścia. Nie powstał drugi właściciel wejść.
- Ranged Special ma prawo do defensywnej oceny wyłącznie według rzeczywistego profilu akcji. Nazwa bash lub bayonet nie gwarantuje działania jak melee Push. Arc Rifle z nowej sesji LIVE nie otrzymał fikcyjnej gwarancji Push.
- SmartAbilities obserwuje świeżą natywną aktywację Chordclaw niezależnie od samej zmiany zasobu. Naprawa uruchamiania LuaJIT z NEXT26 jest zachowana.
- BetterInventory otrzymuje ograniczoną diagnostykę pól fingerprint. Walidacja transakcji pozostaje aktywna. Dokładna przyczyna nowych odmów LIVE nadal jest nieustalona.

## Co pozostaje ograniczeniem

Push może wywołać eksplozję Poxburstera. Start akcji i `has_pushed` nie są dowodem kontaktu z konkretnym przeciwnikiem ani przeżycia. Projekcja oddalenia jest prognozą; kod nie dopisuje przemieszczenia przeciwnika, nie przedłuża fuse i nie gwarantuje uniknięcia obrażeń.

Sekwencja automatycznego oddalenia respektuje istniejące ustawienie `auto_dodge`. Ustawienia nie są automatycznie włączane. Nie dodano automatycznej zmiany na melee ani zmiany fizyki.

Koszt decyzji w scenach z Poxbursterem wzrósł względem NEXT26. Dokładne pomiary i liczby wywołań są w `NEXT27_BENCHMARK_SUMMARY.csv` w walidacji. Mikrobenchmark nie jest pomiarem FPS.

## Krótka diagnostyka do następnego LIVE

Szczegółowa diagnostyka pozostaje domyślnie wyłączona. Włącz ją tylko dla krótkiej kontrolowanej próby, potem wyłącz:

- SmartDefense: istniejąca opcja Debug. Polecenie `smartdefense_next23_status` pokazuje maksymalnie ostatnich 16 lokalnych decyzji, w tym epizody SD27. Nie jest dowodem skutecznego uniknięcia obrażeń.
- SmartAbilities: `smartabilities_native_bridge146 on`, po próbie `smartabilities_native_bridge146`, następnie `smartabilities_native_bridge146 off`.
- BetterInventory: istniejąca opcja `automatic_curio_diagnostic_logging`. Nowa diagnostyka pokazuje nazwy i typy różniących się pól oraz skróty, bez surowych identyfikatorów. Nie usuwaj kontroli fingerprint i nie wykonuj zakupów tylko na potrzeby testu.

Szczegółowy plan pomiaru i otwarte problemy znajdują się w osobnym `SmartFamily_NEXT27_CLEAN_VALIDATION.zip`. Pełny etap SmartPetCommander pozostaje CONDITIONAL do uzyskania potrzebnych dowodów LIVE.
