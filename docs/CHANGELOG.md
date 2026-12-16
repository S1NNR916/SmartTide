# OFFLINE-142

- H40: próg 400 w wybranej operacji, bez zmiany końcowego progu oryginalnego Auto Craftera.
- NOT_DISPATCHED dla lokalnej walidacji, bez fałszywego pending.
- Log rzeczywistej przyczyny Promise; lokalizowane atuty i błogosławieństwa, poprzednia i nowa cecha, oba przedmioty podczas migracji.
- Rezerwy OFF141 i pozostałe funkcje bez zmian; bez optymalizacji. Implementacja niezweryfikowana runtime.

# OFFLINE-141

- Raporty BI_OPERATION z czytelnym podsumowaniem postaci, przedmiotu, Mk i kosztów/wyniku.
- Rezerwy materiałów 0/0 w obu politykach; 50 000 Credits bez zmian.
- Bez optymalizacji kodu i bez zmian pozostałych modów. Implementacja niezweryfikowana runtime.

# OFFLINE-140

- Raporty BI_OPERATION, BI_NATIVE, BI_NATIVE_ITEM, BI_WALLET.
- Odświeżanie salda w menu wyboru postaci po rozliczeniu operacji.
- Rozwijanie błędów Lua zamiast adresów tabel.
- Bez optymalizacji kodu i bez zmian polityk. Implementacja niezweryfikowana runtime.

# OFFLINE-139 PARTIAL — 16.12.2026

- Usunięcie dodatkowego kodowania i migracji historii V1/V2 z bieżącej ścieżki zakupu; osobny, niewymagany zapis metadanych raportów rotacji bez nadpisywania starego ustawienia.
- Natywna cena, aktualny portfel, weryfikacja oferty i potwierdzony fizyczny przedmiot zamiast historycznej ekspozycji i dodatkowego potwierdzenia zapisywanego przed zakupem.
- Duplikaty w ramach bieżącej sesji: identyczna oferta i okres ważności; nierozstrzygnięty wynik nie jest sukcesem. Dla powtarzalnej oferty Brunta dopiero potwierdzenie zakupu umożliwia kolejny zakup.
- Wykonanie bieżących operacji niezależne od dodatkowego dziennika transakcji; lokalna ochrona konkretnego przedmiotu w pamięci, aktualizacja z bieżących danych natywnych.
- Kolejka podnoszenia rzadkości Curio nie wymaga zapisu do DMF. Odczytane jednoznaczne, starsze dane o próbie dotyczącej konkretnego przedmiotu pozostają ochroną tego przedmiotu.
- Zawężenie niejednoznaczności identyfikacji Curio i grup budowania; zachowanie ochrony wyposażenia, ulubionych, zestawów i bieżących natywnych operacji.
- Zabezpieczenie pełnej migawki przed oczyszczaniem rekordów bieżącej sesji przez częściową migawkę dwóch przedmiotów.
- Brak zmian innych modów. Zachowano zastane polityki, lokalizację, natywne źródła odniesienia i narzędzia zewnętrznej walidacji.

Status: częściowa implementacja. Brak oryginalnego BetterInventory 3.9.5. Nie uruchamiano testów ani walidacji. Szczegóły w raporcie i audycie.
