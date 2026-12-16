# SmartTide Smart Family 1.4.3 B18 — OFFLINE-139 PARTIAL

16 grudnia 2026 r. — kompletne archiwum instalacyjne, częściowa implementacja.

```text
BASELINE=OFFLINE-138
DELIVERY_MODE=ZIP_ONLY
IMPLEMENTATION_STATUS=PARTIAL_ORIGINAL_SOURCE_MISSING
ORIGINAL_REFERENCE_COMPARISON=NOT_POSSIBLE
VALIDATION_STATUS=NOT_ATTEMPTED
LIVE_GAME_RUNTIME_ACCEPTANCE=NOT_ATTEMPTED
RELEASE_APPROVED=NO
```

## Wejście i zakres

Rzeczywista baza: wewnętrzny `SmartTide-smartfamily-143-b18-OFFLINE-138.zip` z dostarczonego `SmartTide-codex-offline-138.zip`. SHA256 bazy: `b4f0e2d2caaa8444a73290bc7b98e966eddde520107bb756a608a725fc7a42c2`. Zachowano oryginalną hierarchię pakietu, pełne `install/`, pozostałe mody, wymagane pliki binarne i zasoby oraz istniejące narzędzia walidacji zewnętrznej. Źródła Darktide 1.14.2 pozostawiono jako referencję; nie są oryginalnym modem BetterInventory 3.9.5. Brak archiwum `BetterInventory 1144 3.9.5 2026-12-11T14-58Z txMvEx6Pp.zip`. Nie odtwarzano go z pamięci ani z OFF137. Nie zmieniano repozytorium i nie tworzono commitów; polecenie użytkownika o ZIP-ie zastępuje instrukcje GitHub. Nie dołączono prywatnego logu do nowej dokumentacji.

## Diagnoza

Dostarczony log ma 4380 wierszy. Według specyfikacji i inspekcji logu obserwowano żądania crafting, batch/gear, inventory i progression; brak obserwowanego zakupu przedmiotu. Samo wystąpienie żądania nie potwierdza jego rozliczenia. Nie stwierdza się, że testowano zamknięcie raportu misji. Zasadniczy problem ujawniony w OFF138 to dodatkowe warunkowanie zakupu zapisem historii i globalną ekspozycją portfela.

## Ścieżki kodu po zmianach

- Menu: `BetterInventory_runtime.lua` → `CurioAcquisition.enter_operative_selection` → `CurioAcquisition.update` → `start_scan` → `CurioStore.scan_candidates` → `choose`.
- Hub: `BetterInventory_runtime.lua` → `CurioAcquisition.begin_morningstar_pass` → ten sam `update` i skan. Zachowano istniejące warunki uwierzytelnienia i przełączniki użytkownika.
- Zakup: `choose` → `purchase_candidates` → `CurioPurchase.revalidate_and_purchase` → bieżący odczyt oferty i portfela → istniejący arbiter → `StoreService.purchase_item_with_wallet` → natywna odpowiedź → odczyt `gear.fetch` → potwierdzenie UUID, właściciela i master item → raport/odświeżenie. Brak wymaganego zapisu dodatkowej historycznej receipt. Melk wykorzystuje ten sam przepływ z istniejącą trasą `mark`, katalogami `personal`/`public_filtered` i walutą znaków. Zachowano istniejące reguły wykluczenia ran w Melk i płatnego fodder za znaki.
- Pozostałe mutacje: `choose` → `runtime.dispatch` w `BetterInventory_operations.lua` → istniejący `Controller.dispatch_selected` → natywne usługi i readback. Nie wprowadzono kolejnego kontrolera ani nowego harmonogramu. Kolejka rzadkości Curio korzysta z istniejącego wykonania `upgrade_gadget_rarity` i obecnie pamięci sesji, bez obowiązkowego zapisu historycznego przed POST.
- Raporty: `BetterInventory_curio_ledger.lua` zachowuje metadane rotacji i raporty. Nowe ustawienie `_automatic_curio_rotation_reports` jest osobnym miejscem dla raportów, nie nowym formatem historii transakcji. Stara wartość `_automatic_curio_rotation_history` pozostaje bez nadpisania i bez wymaganej konwersji.

## Polityki biznesowe

Zachowano istniejące reguły OFF138: kolekcja Mk, minimalna moc Empower 300 i cel 500, pierwszeństwo wyższej mocy, GodRoll bez poświęcania, trzy Curio GodRoll na wariant ikony oraz limit zwykłych `max(0, 3 - liczba GodRoll)`, wyłącznie rzadkość Curio do 5, Sacrifice zwykłej nadwyżki niezależnie od rzadkości i mocy przy natywnej kwalifikacji, priorytet Empower przed płatnym Mastery, rezerwy 50 000/2500/2500 i 50 000/5000/5000. Istniejące polityki i lokalizacja nie zostały ponownie w pełni porównane z oryginałem ani zweryfikowane pod kątem wszystkich 33 rozdziałów specyfikacji. Nie deklaruje się pełnego pokrycia. Zmiana decyzji o przygotowaniu szarej zwykłej nadwyżki: dopuszczono ekonomicznie uzasadnione przygotowanie już posiadanego egzemplarza do zielonej rzadkości dla potrzeb tego samego tracku, z aktualną kwalifikacją mocy, kosztami i rezerwami; nie do zwiększenia zysku z Discard. Zastane reguły chroniące wyposażenie, ulubione i zestawy nie zostały wyłączone. Zachowano istniejącą polską lokalizację, nie wykonano pełnego audytu tłumaczeń.

## Rozmiar i różnice BetterInventory

| Wersja | Lua pliki | Wiersze |
|---|---:|---:|
| Oryginał 3.9.5 (liczby z wcześniejszego raportu, niepotwierdzone tutaj) | 93 | 62156 |
| OFF138 (rzeczywisty odczyt) | 108 | 70737 |
| OFF139 PARTIAL | 108 | 70273 |

Różnica OFF138 → OFF139 (z pominięciem generowanego wiersza znacznika): +266 / −730. Zmiany funkcjonalnych plików Lua: 8. Poniżej statystyki per plik. Nie są wynikiem walidacji.

| Plik | Przed | Po | Dodano | Usunięto |
|---|---:|---:|---:|---:|
| `BetterInventory_curio_acquisition.lua` | 1931 | 1880 | 30 | 81 |
| `BetterInventory_curio_consecration.lua` | 262 | 265 | 24 | 21 |
| `BetterInventory_curio_ledger.lua` | 911 | 501 | 58 | 468 |
| `BetterInventory_curio_purchase.lua` | 317 | 326 | 34 | 25 |
| `BetterInventory_curio_store.lua` | 857 | 875 | 28 | 10 |
| `BetterInventory_inventory.lua` | 557 | 527 | 76 | 106 |
| `BetterInventory_operations.lua` | 451 | 448 | 14 | 17 |
| `policies/curio_collection.lua` | 137 | 137 | 2 | 2 |


Aktualny canonical source SHA256: `ec96f995c810a63c17ade00e61df360c7c46bdd664d3740234ea6b371793b8c7`. Manifest instalacji: `85218aa0ee5b8fda07356df2d55324c494b764b1f8fdf415118750a7dd23faa2` (1239 plików). Wygenerowano nowe metadane i manifesty instalacyjne w trakcie pakowania, bez uruchamiania harnessu.

## Pozostałe ryzyko i niewykonane prace

1. Brak źródła oryginału uniemożliwia pełny diff i wierne odtworzenie wykonania, guard, obsługi raportów misji, kontrolera i historii rotacji. Prace są niekompletne. Zachowano istotne elementy OFF138, w tym arbitraż, istniejące pętle i polityki; nie twierdzi się, że są to oryginalne implementacje.
2. Nie potwierdzono poprawnej obsługi wszystkich starych niejednoznacznych zakupów lub mutacji po pełnym restarcie. Dodatkowe kodowanie V1/V2 nie uczestniczy w nowym wykonaniu. Ochrona w pamięci sesji nie jest trwałym rozstrzygnięciem historycznego POST. Dokładne stare dane attempted_rarity Curio, jeśli czytelne, chronią konkretny przedmiot; nie jest to dowód rozliczenia.
3. Nie wykonano kompletnej weryfikacji pozostałych blokerów, zależności grup i ochron, reguł płatnego Mastery, oryginalnego rozliczenia misji, kompletności tłumaczeń i zachowania UI. Należy porównać z dostarczonym oryginałem przed zatwierdzeniem wydania.
4. Zgodnie z instrukcją nie przeprowadzano kompilacji, walidacji strukturalnej, testów, symulacji, benchmarków ani operacji na koncie. Pliki nie są zatwierdzone do użycia na koncie gry. Włączenie automatyzacji może wywołać nieodwracalne zakupy i usunięcia. Zachować poprzednią wersję oraz ustawienia i historię użytkownika.

Pełny audyt zmian względem wskazanych blokerów: `BLOCKER_AUDIT.md`. GitHub: nie używano. Commity: nie tworzono. Dystrybucja: pełny ZIP; wdrożenia i weryfikacji nie wykonywano.
