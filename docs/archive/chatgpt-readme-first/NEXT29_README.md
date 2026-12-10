# NEXT29 - zakres wydania

## Dowody

Finalna baza NEXT28 zawiera **3501 głównych asercji +23 pomocnicze**, a nie wstępne 3292+23. Wydanie NEXT29 zachowuje ten komplet i dodaje 303 nazwane przypadki; 29 ma ścisły, zamrożony FAIL→PASS. Liczba asercji nie jest liczbą niezależnych usterek.

Testy wykorzystują rzeczywisty LuaJIT 2.1 i dostarczone natywne źródła w kontrolowanych hostach. Darktide nie został uruchomiony. Zakupy, Mastery, discard, preset i Havoc nie były wykonywane na prawdziwym koncie. Szczegóły i ograniczenia są w walidacji.

## Zachowanie

- Melee: mniej zbędnych projekcji poza horyzontem, właściwe unieważnianie zmienionego grafu. Nie wprowadzono `always_light`; dostępne prognozy Light/Heavy zachowują wynik.
- Defense: świeżo anulowane zagrożenie może zakończyć nieuruchomioną rezerwację Block. Ręczne RMB, rzeczywisty Block, nieznany stan i inne zagrożenia pozostają chronione.
- Ranged: znany natywny dystans bieżącej broni służy pozyskaniu celu także podczas wield/reload. Nie daje zgody na strzał. Finalne admission, LOS, first contact i ekonomia pozostają obowiązkowe. Nie ustawiono globalnie 100 m.
- Naprzemienne lufy: równoważna konfiguracja nie kasuje już bieżącego cyklu. Semi-auto kończy pojedynczy strzał; full-auto zachowuje legalny HOLD. Rzeczywista zmiana trybu, manual i Defense nadal przerywają automat.
- Staff: dodatkowy trzeci krok prognozy tylko przy niewystarczających dwóch akcjach; każdy rzeczywisty follow-up musi otrzymać aktualne native admission. Brak deklaracji nowego DPS LIVE.
- BUY: zmiana dwóch zgodnych aliasów instancji podglądu nie odrzuca identycznej transakcji; produkt, pełna zawartość, cena, waluta, kontekst i wersje nadal są sprawdzane.
- Mastery: kwalifikowany istniejący zwykły nadmiar ma ograniczoną ścieżkę sacrifice w obecnym ownerze. Zakończenie wymaga native ACK, XP readback i braku przedmiotu. Nieznany wynik nie powoduje kolejnego destructive request.
- SELL: zachowane legalne usuwanie po ukończonym Mastery, keeper/preset/favorite/lock/pending/Pokuty i odczyt nieobecności. Żadna opcja destrukcyjna nie została po cichu włączona.

## Co pozostaje częściowe

Nie odtworzono kompletnego ekwipunku ani rzeczywistych ustawień użytkownika. Godrolle z odrębną ochroną retirement, płatne podnoszenie rarity fodder, pełna atrybucja trafień, wszystkie tryby staff/Pet i automatyczne synergie Mortis nadal wymagają osobnego dowodu. Pozostałe moduły zachowano bajtowo. Pełny status znajduje się w NEXT29_OPEN_ISSUES.csv i NEXT29_SMARTFAMILY_PRO_COMPLETENESS.csv.

Diagnostyka szczegółowa pozostaje domyślnie wyłączona. Wydanie nie dodaje arbitra wejść, kamery, czasu ani TTK, nie zmienia Core i nie zwiększa globalnych budżetów CPU.
