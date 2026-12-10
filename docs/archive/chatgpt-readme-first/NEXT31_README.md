# Smart Family NEXT31

Pełny instalator jest rozwinięciem dostarczonego NEXT30. Zachowano wszystkie moduły, kolejność ładowania, natywne API i osobnych właścicieli wejścia/kamery. Pliki NEXT30 i starszych wydań w tym katalogu opisują historię, nie aktualny stan walidacji.

## Zmiany

BetterInventory rozdziela pominięcia H40 od rzeczywistej pracy/pending, obsługuje legalny SELL zwykłej nadwyżki niezależnie od Power, odświeża zabezpieczenia przed usunięciem oraz liczy zastępowanie Curio według właściciela i typu. Kolekcja Godrolli pozostaje odrębnym celem trzech sztuk natywnego wariantu. Godrolle, wyposażenie, presety i rezerwacje Pokut pozostają chronione.

**BUY broni i Curio celowo nie ma limitu rezerwy.** Obowiązują natywna dostępność środków, ustawienia użytkownika, dokładna tożsamość zakupu i ACK/readback. Rezerwy nadal dotyczą odpowiednich płatnych operacji ulepszania.

SmartMelee usuwa redundantne wyceny ActionSweep bez use_charge, zachowuje legalny timing Heavy i naprawia natywne opisy DamageTarget, WeaponShout, Push i rzutu Dual Shivs. SmartAiming uzupełnia aktualny charge/domenę/dystans, zabezpiecza odczyt komponentów i zegary, usuwa stary limit55m z telemetrii oraz wykorzystuje źródłowe dane lotu pocisków do odkrywania celów. Potwierdzenie trajektorii i trafienia pozostaje osobnym warunkiem.

SmartMortis rozpoznaje replikę rodziny na kliencie, potwierdza pierwszy ręczny wybór i dopuszcza kolejne automatyczne wybory wyłącznie w odpowiednim jawnym trybie i aktualnej ofercie. PenanceAdvisor odczytuje natywne postępy, również multi-stat, i zachowuje niepewność wyniku odczytu zamiast oznaczać zadanie jako ukończone. SmartAbilities korzysta z aktualnego readback odnowionych ładunków i rozszerzonej mapy lokalnych efektów. SmartDefense zwalnia rezerwację po zagrożeniu skierowanym jawnie na inną osobę. SmartGore otrzymuje poprawne źródłowe opisy staffów.

## Walidacja i ograniczenia

Oddzielne archiwum SmartFamily_NEXT31_CLEAN_VALIDATION.zip zawiera jeden runner, niezmienioną pełną historię NEXT30, źródła natywne, zamrożone reprodukcje, kompletne CSV, diff, benchmarki i manifesty. `MODPACK_VERSION.json` zawiera dokładny podział liczników. Dwa niezmienione historyczne oczekiwania zachowują surowy FAIL i mają udokumentowane zastąpienie kontraktu; nie są liczone jako PASS ani jako nowe RED→GREEN.

Wszystkie operacje na koncie były mockowane. Nie uruchamiano klienta, nie wykonywano rzeczywistych zakupów, SELL/DELETE, Mastery, wyborów Mortis, zmian presetów ani claim Havoc. Brak nowej sesji LIVE oznacza brak potwierdzenia faktycznych trafień, efektów serwera, TTK i FPS całej gry. Nie zastąpiono tych danych fikcyjnym sukcesem.

## Instalacja

Zamknij grę i zachowaj kopię aktualnego katalogu modów oraz ustawień. Skopiuj zawartość katalogu instalacyjnego zgodnie z dotychczasowym `INSTALL.md`, zachowując własne ustawienia. NEXT31 nie wymaga resetu konta ani automatycznej migracji ręcznych presetów. Odwołaj się do `NEXT31_LIVE_TEST_PLAN.md` w walidacji przy kontroli działania i zbieraniu nowych logów.
