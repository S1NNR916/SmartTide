# Audyt blokerów OFF138 → OFF139 PARTIAL

Wszystkie odniesienia w tabeli dotyczą faktycznych plików OFF138 (przed zmianami); nazwy skrócone, wspólny prefiks `BetterInventory_`. Zakres: naprawy wynikające z inspekcji produkcyjnych wywołań OFF138. Nie dysponowano oryginalnym archiwum BetterInventory 3.9.5, dlatego zachowania oryginału nie można niezależnie porównać dla żadnej pozycji. Nie tworzono commitów ani gałęzi: dystrybucja ZIP. Nie uznaje się audytu za zamknięty. Poniżej opisano zmiany źródłowe, nie wyniki testów.

| ID | OFF138 / warunek | Operacje / skutek | Korekta | Zachowana ochrona |
|---|---|---|---|---|
| A | curio_ledger.lua:680 `not m or m.opaque or state.storage_error` | Zakupy globalnie niedostępne bez starego dziennika | Usunięcie custom conflict z wywołań i definicji | Aktualna oferta, rzeczywiste uprawnienia, natywna operacja w toku |
| B | curio_ledger.lua:690–694 dopasowanie rodzin, wariantów i właścicieli | Niepowiązane zakupy | Zamiast szerokiego dopasowania identyczny klucz oferty w sesji | Ochrona identycznej oferty i jej ważności |
| C | curio_ledger.lua:709–711 `math.huge` | Nieograniczona ekspozycja blokuje portfel | Usunięcie ekspozycji | Aktualne środki i rezerwy |
| D | curio_ledger.lua:713–716 historyczne `pending_operations` | Historyczne obciążenia portfela | Bez doliczania historycznych operacji | Aktualny arbiter zapisów |
| E | curio_ledger.lua:724–744 `conflict`, `not now`, `save` | Warunkowanie POST zapisem lokalnym | Bez obowiązkowego dodatkowego potwierdzenia historycznego i jego czasu | Natywna ważność ceny, bieżąca sesja i właściciel |
| F | curio_ledger.lua:747 `state.storage~=receipt.storage` | Wynik uzależniony od obiektu historii | Potwierdzenie natywnej odpowiedzi i odczyt gear | UUID, właściciel, definicja przedmiotu |
| G | curio_acquisition.lua:1268–1269 `state.storage`, `storage_error`, `earned` | Globalne dopuszczenie operacji | Usunięcie warunku historii; tylko bieżące operacje i retry | Natywne koszty, aktualny konkretny przedmiot, ochrona |
| H | curio_acquisition.lua:1342 `s.storage~=state.storage` | Anulowanie cyklu po zmianie historii | Usunięcie zależności | `runtime.current` i tożsamość konta, sesji oraz rewizji |
| I | curio_acquisition.lua:1547 `not state.storage or state.storage_error` | Zatwierdzanie usunięcia | Bez historii | Bieżące zatwierdzenie, porównanie item instance, właściciel, ochrona |
| J | curio_acquisition.lua:1576 `state.storage and not state.storage_error` | Discard | Bez historii | Aktualna decyzja, identyfikacja przedmiotu, potwierdzenie nadwyżki |
| K | curio_acquisition.lua:1584–1587 `storage.pending[id]`, `exposed` | Curio crafting | Bez dziennika i ekspozycji | Bieżący keeper GodRoll, rzadkość, rzeczywiste saldo i rezerwy |
| L | curio_purchase.lua:235 `balance-ledger.exposed` | Niewystarczający budżet mimo dostępnych środków | Nie pomniejsza salda o stare wpisy | Bieżący portfel i zasady zakupów |
| M | curio_purchase.lua:259 `ledger.conflict` | Blokada przed POST | Usunięcie dodatkowego warunku | Natywna ważność ceny i deduplikacja w sesji |
| N | curio_store.lua:685 `wallet[k]-...exposed` | Ocena kandydatów | Bez odejmowania historycznej ekspozycji | Faktyczna dostępność zasobów |
| O | curio_store.lua:802 `processed_offer_keys[k] or ledger.conflict` | Odrzucanie kandydatów | Identyczna oferta z bieżącej sesji; usunięto globalny ledger | Zabezpieczenie konkretnej niejednoznacznej oferty |
| P | curio_store.lua:816 zależność rotacji od storage | Skan i koniec rotacji | Bez warunku storage; nie zamykać katalogu, kiedy istnieje nieprzetworzony kandydat | Natywna ważność i kompletność skanu konkretnego katalogu |
| Q | curio_acquisition.lua:826,925,1096,1348,1496; curio_ledger.lua:555–556,593–603,672–677,809–812 | Dodatkowe zapisy/odczyty historii, migracja, błędy | Wycofano mechanizm V1/V2 z produkcyjnego wykonania; raporty są opcjonalne | Dawna wartość ustawienia pozostaje nietknięta |
| R | operations.lua: ścieżka run/dispatch i zapis historyczny | Mutacje ekwipunku, Mastery, Mk, wyposażenie | Wykorzystano istniejący Controller.dispatch_selected i bieżącą ochronę operacji, bez historycznego zapisu przed wykonaniem | Właściciel, bieżące zasoby, przydział zapisu, natywna odpowiedź i readback |
| S | inventory.lua: tworzenie migawki z historycznych wpisów i powiązań | Kolekcja, przygotowanie, budowanie | Bieżące rekordy sesji zamiast historycznych wpisów pending; częściowa migawka nie usuwa zapisów sesji | Ochrona aktywnego wyposażenia, zapisanych zestawów, ulubionych i rezerwacji |
| T | curio_consecration.lua:28–35,116,178–184,236 obowiązkowy `persist` przed POST | Rzadkość Curio | Istniejąca kolejka działa w pamięci, opcjonalne dokładne stare attempted_rarity kopiowane tylko do odczytu | Natywny odczyt rzadkości, konkretna niejednoznaczna operacja, koszty i GodRoll |
| U | policies/curio_collection.lua: niejednoznaczność właściciela | Niezależne Curio | Zawężenie do konkretnej niejednoznacznej tożsamości | Nie usuwaj niejednoznacznego egzemplarza |
| V | inventory.lua: grupy budowania | Niepowiązane rodziny | Ograniczenie blokady do problematycznej grupy | Ochrona konkretnego niepewnego elementu |
| W | curio_acquisition.lua: przejście kontekstu i licznik POST | Niepewny wynik w czasie wylogowania | Mapa przetwarzania związana z konkretnym przebiegiem, brak podwójnego zwalniania licznika | Nie ponawiaj tego samego nierozstrzygniętego POST w sesji |

## Pozostawione ograniczenia / praca niezakończona

- `runtime.current`, `policy_lease`, natywne blokady konta/ekwipunku, `backend_ready` oraz pierwszeństwo operacji ręcznych i raportu misji pozostały z OFF138. Utrzymują bieżącą własność zapisu do rozstrzygnięcia Promise, zakończenia operacji lub zmiany sesji. Bez oryginalnego źródła nie można dowieść, że nie istnieje w nich nadmiarowa globalna zależność.
- Nie można potwierdzić rekonstrukcji oryginalnego `account_mutation_guard`, kontrolera, backendu, przepływu raportu misji ani pierwotnego harmonogramu zakupów. Istniejący przepływ OFF138 nie jest niezależnie zweryfikowanym oryginałem.
- Niejednoznaczny wynik operacji chroni konkretny przedmiot lub ofertę w bieżącym procesie. Pełne rozstrzygnięcie dawnych nierozstrzygniętych transakcji zapisanych w nieczytelnej historii V1/V2 oraz po całkowitym restarcie nie jest ukończone. Nie dekoduje się ani nie nadpisuje starej historii. Nie wykonuje się jej automatycznego replay. Ponowny wybór wciąż dostępnej oferty po restarcie wymaga osobnego rozstrzygnięcia ryzyka przed uruchomieniem automatyzacji na koncie.
- Zastane `pending_gear`/ochrona rezerwacji, brak danych natywnych dla rodziny, ograniczenia budowania i płatnego Mastery oraz pełność katalogu wymagają dalszego porównania z oryginałem. Brak informacji nie może zostać zastąpiony fikcyjną zgodą na usunięcie.
- Część ograniczeń i opisy lokalizacji pozostały bez zmian. Nie deklaruje się usunięcia wszystkich nienazwanych blokerów.
- Walidacja: NOT_ATTEMPTED. Nie tworzono testów ani nie wykonywano testów, kompilacji, symulacji czy operacji na koncie.


## OFF142 - uzupełnienie audytu (statyczne)

| Problem | Zmiana | Status |
|---|---|---|
| H40 od Power 400 kontra globalny próg maksimum w wykonawcy | Wybór i wykonanie używają tej samej polityki dla konkretnego H40 build; standardowy Auto Crafter bez zmian. | IMPLEMENTED; runtime unverified |
| Lokalna odmowa przed native request rejestrowana jako pending | Synchronous local rejection wraca przez istniejący dispatch bez rejestracji pending. | IMPLEMENTED; runtime unverified |
| Rzeczywisty błąd Promise ucięty przez __locals i __traceback | Priorytet kodu i przyczyny; odfiltrowane wewnętrzne pola. | IMPLEMENTED; runtime unverified |
| Nazwa atutu jako ścieżka; brak nazwy celu presetu | Natywna lokalizacja cech i istniejące dane o obu przedmiotach. | IMPLEMENTED; runtime unverified |

Brak nowych testów/kompilacji. Pełny audyt OFF139 nie jest zakończony.
