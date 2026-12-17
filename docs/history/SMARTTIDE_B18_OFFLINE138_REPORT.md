# SmartTide Smart Family 1.4.3 B18 · OFFLINE-138

16 grudnia 2026 · Wersja rozwojowa do zewnętrznej weryfikacji

```text
WORK_MODE=IMPLEMENTATION_ONLY
VALIDATION_STATUS=NOT_ATTEMPTED
LIVE_GAME_RUNTIME_ACCEPTANCE=NOT_ATTEMPTED
EXTERNAL_VALIDATION_REQUIRED=YES
RELEASE_APPROVED=NO
```

**Uwaga dotycząca konta gry.** Po włączeniu automatyzacji mod może wydać walutę, zmienić wyposażenie, poświęcić broń i usunąć przedmioty. Działania te mogą być nieodwracalne. Ta wersja wymaga zewnętrznej weryfikacji przed użyciem na koncie.

## Pochodzenie i zawartość

Pełny plik `SmartTide-smartfamily-143-b18-OFFLINE-138.zip` zawiera folder `SmartTide-smartfamily-143-b18/`. Instalacja znajduje się w `install/`. Manifest SHA256 zawiera 1239 ścieżek względem tego katalogu. Zachowano pozostałe mody, źródła odniesienia, dotychczasowe narzędzia walidacyjne i raport OFF137 jako materiał historyczny. Zaktualizowano metadane wydania w `install/MODPACK_VERSION.json`, README i START_HERE.

Bazą implementacji był dostarczony OFF137. Gałąź repozytorium `smartfamily-143-b18` w chwili pobrania wskazywała starszy OFF135. W katalogu roboczym repozytorium scalono dostarczone części 01, 02 i 03 w kolejności liczbowej. Przed rozpakowaniem potwierdzono rozmiar 68 846 623 bajtów i zgodność skrótu z zamówieniem. Oryginał BetterInventory rozpakowano osobno i użyto do porównania źródeł. Nie korzystano z OFF136.

| Wejście | SHA256 |
|---|---|
| SmartTide OFFLINE-137.zip | `81f2378226512b3ef8748a5ac89b50e566040decafd09bb5acc2766a185b0d7f` |
| BetterInventory 1144 3.9.5 2026-12-11T14-58Z txMvEx6Pp.zip | `33b6fcc414ed935cdd31e2e1d5c8d099c223b59b500f71898f1e7e9d5801e151` |

## Awaria w OFF137

O godzinie 05:59:46.213 log z 16 grudnia odnotował błąd `BetterInventory_curio_ledger.lua:437: assertion failed!`. W `load_wire` ścieżka dla danych bez indeksu V2 przechodziła po wpisach wszystkich kont i wykonywała `wire[field]=assert(unit136(account,key,row,tick))`. Funkcja `unit136` pobierała tylko pierwszy wynik `Safety.rotation_encode105`. Gdy chronione wywołanie kodera kończyło się błędem, wynikiem był `nil`. Kod gubił szczegóły wyjątku, a asercja przerywała budowanie całego stanu czytnika. To wyjaśnia przerwanie inicjalizacji na poziomie źródła.

**Nie ustalono, jaki konkretny wpis lub wyjątek uruchomił tę ścieżkę.** Brak zawartości prywatnej historii. Koder mógł odrzucić m.in. nieobsługiwany typ, metatabelę, cykl, niedozwolony klucz lub liczbę, przekroczenie 8 MiB, głębokości 24 albo 300 000 węzłów. Wywoływał też opcjonalny `tick` wewnątrz `pcall`. Możliwość wznowienia takiej operacji zależy od środowiska Lua. Nie przypisuję awarii konkretnej wartości ani zachowaniu środowiska.

W logu są trzy zapytania POST dotyczące poziomów postępu. Log nie ustala ich automatycznego pochodzenia ani pomyślnego rozliczenia. W tym fragmencie nie ma potwierdzenia zakończenia misji, usunięcia zakleszczenia ani działania automatycznych zakupów. Kod wykonawczy nie odczytuje logu.

## Mechanizm zakupów po zmianie

- W `BetterInventory_curio_acquisition.lua` zachowano wejścia `enter_operative_selection`, `begin_morningstar_pass`, pętlę `update`, `start_scan`, `purchase_candidates`, raportowanie i `refresh_after_purchase`. Oba miejsca inicjują pracę niezależnie po uwierzytelnieniu. Automat korzysta z istniejącego arbitra i oddaje pierwszeństwo operacjom gry. Kolejne przebiegi zmieniają postać i rodzaj pracy. Po zmianie ekwipunku następuje nowy odczyt przed następną decyzją.
- W `BetterInventory_curio_store.lua` wykorzystano oryginalny sposób pobierania profili i sklepów, mapowanie klas w `StoreNames.by_archetype`, `store_method_for_profile`, `fetch_storefront`, filtry Curio i oryginalny format wyniku skanowania. `scan_candidates` łączy odczyty z oceną posiadanych przedmiotów. `owned_curio_policy`, `normalized_offer` i `candidate_improves_owned` przekazują decyzje reguł kolekcji, wydatków i mistrzostwa do kolejki zakupu. Ograniczony czas oczekiwania dotyczy opcjonalnych odczytów. Brak jednego katalogu pozwala wykorzystać pozostałe.
- W `BetterInventory_curio_purchase.lua` odtworzono wyszukiwanie portfela, pobranie portfeli, ponowny odczyt wybranego sklepu, sprawdzenie oferty i salda oraz bezpośrednie wywołanie `StoreService.purchase_item_with_wallet` w `revalidate_and_purchase`. Usunięto z wyszukiwania portfela odwołania do niedostępnych zmiennych. Sprawdzane są właściciel, katalog, identyfikatory, parametry, cena, okres ważności, rezerwy i znane nierozliczone wydatki. Zakup zachowuje natywny Promise i obsługę wyniku. Identyfikator z odpowiedzi musi odpowiadać przedmiotowi właściciela w odświeżonym ekwipunku. Niepewnego zakupu automat nie ponawia.
- Usunięto dodatkową ścieżkę zakupu przez `runtime.purchase` i gałąź zakupową `Controller.dispatch_selected`. Interaktywny Auto Crafter znów używa własnej oryginalnej metody `backend:purchase_offer(offer)`. Podczas automatycznych zakupów w tle wszystkie sklepy korzystają ze wspólnej ścieżki kupującego.
- Armoury używa `credit.personal`, a Brunt `credit_goods.public`. Dla Melka zachowano przełącznik, rzeczywisty poziom postaci co najmniej 30, katalogi `personal` i `public_filtered`, wspólny klucz duplikatów, cenę i portfel żetonów. Wymagany jest ujawniony kwalifikujący się GodRoll. Wykluczono zakupy losowe, Rany u Melka i zakup broni do poświęcenia za żetony. W przypadku Brunta pojedynczy rozpoznany wybór łupu pozwala określić rodzinę. Sam wybór nie potwierdza parametrów egzemplarza.

## Trwałość i zgodność

`BetterInventory_curio_ledger.lua` ponownie używa tabeli rotacji, konwersji czasu w milisekundach na ciągi dziesiętne i obsługi oczekujących raportów z 3.9.5. Usunięto zapis kodera V2, `unit136`, `header136`, budowanie nowej mapy całej historii w `load_wire` i asercję na każdym wpisie. Zachowano identyfikator `_automatic_curio_rotation_history`.

Zwykłe tabele pozostają na miejscu. Czytnik mapuje dawne nazwy pól i klucze wyłącznie w pamięci. `BI_ROTATION_TYPED_V1` i `BI_ROTATION_TYPED_V2` pozostają wejściami tylko do odczytu. Czytnik dzieli pracę na klatki. W V2 rozpoznawalne wpisy innych kont można pominąć bez dekodowania ich treści. Przy pierwszym zapisie starsza struktura kodowana jest zachowywana w polu `typed_history` tej samej opcji. Kolejne zapisy zmieniają odpowiednie części bieżącego konta i odczytują je ponownie. Nie ma ponownego kodowania wszystkich historycznych potwierdzeń przy każdym zakupie.

Przed POST zapisywany jest zamiar, po odpowiedzi identyfikator, a po zgodnym odczycie sprzętu potwierdzenie. Rozszerzenie oryginalnego zapisu chroni przed powtórzeniem zakupu po przerwaniu sesji. Nierozliczone wpisy zachowują ochronę przedmiotów i obciążenie wspólnego portfela. Nieczytelną treść o rozpoznanym kluczu uwzględnia się zachowawczo w jej zakresie. Nieznana kwota może wykluczyć wydawanie danej waluty. Uszkodzony nagłówek, nierozpoznawalny właściciel lub brak trwałego zapisu mogą ograniczyć więcej operacji. Dane nie są wtedy zastępowane pustą historią. Odbiór zdobytych nagród i przydział punktów mają oddzielną obsługę. Raport misji nie czeka na czytnik ani sklepy.

## Wykonywanie operacji poza sklepem

`BetterInventory_operations.lua` przygotowuje argumenty z decyzji polityk, sprawdza aktualny kontekst i powiązania, a po operacji odczytuje stan. W `auto_crafter/core/controller.lua` pozostawiono wspólne wywołanie `dispatch_operation` dla interfejsu i wybranych działań w tle. Most `dispatch_selected` pozwala skorzystać z istniejącego `auto_crafter/darktide/backend.lua` bez otwartego okna sprzedawcy. Używa m.in. `switch_mark`, `add_weapon_expertise`, `upgrade_weapon_rarity`, `discard_items`, `extract_weapon_mastery`, `claim_mastery_levels`, `get_mastery_by_pattern` i `purchase_mastery_trait`. Pozostawiono oryginalną obsługę grupowego zakupu błogosławieństw oraz interaktywne odświeżanie i potwierdzanie zakupów.

Zachowano różnice niezbędne dla wielu postaci, ochrony przedmiotów i zapisanych zestawów. Opierają się na rzeczywistym profilu, danych sprzętu, stanie zapisów i rezerwacjach PenanceAdvisor. Wyposażenie zmienia usługa profili. Podmiana w zapisach obejmuje zgodne sloty, kopie Loadout Vault, ulubione i rezerwacje. Zmiany niezrealizowane z powodu zajętego slotu zachowują ochronę starego egzemplarza. Potwierdzony nowy przedmiot Auto Craftera można ocenić razem z aktualnym egzemplarzem tego Mk bez czekania na pełny kolejny przebieg, jeżeli dostępne są dowody pokrycia i ochrony.

Porównano także arbiter, ochronę mutacji konta, automatyczne usuwanie, politykę i transakcję usuwania, bezpieczeństwo materiałów i `BetterInventory.lua`. Zachowano przejście ręcznych i natywnych operacji z OFF137 przez oryginalny wynik wywołania. Obserwacja Promise i zmiana numeru stanu unieważniają nieaktualne decyzje automatu. Nie dodano przechwytywania raportów misji, sztucznego wyniku ani mechanizmu `CLAIM_CALLER_SETTLEMENT_TIMEOUT`. Nie zmieniano wyglądu sklepu ani ustawień graficznych.

## Reguły zastosowane w kodzie

### Broń i Mk

`BetterInventory_inventory.lua`, `policies/weapon_collection.lua` i `policies/weapon_acquisition.lua` rozdzielają faktyczne pokrycie od planowanej zmiany Mk. Celem jest jeden kwalifikujący się egzemplarz na dostępny zgodny Mk. Automat najpierw sprawdza darmowe legalne przypisania wolnych egzemplarzy z uwzględnieniem odblokowanych wariantów. Nie liczy jednego ID dwa razy. Pierwszeństwo zakupów mają brakujące Mk, następnie brakujące idealne Curio. Początkowe zapełnienie luki nie wymaga mocy 300.

Zamiennik wymaga potwierdzonej mocy początkowej co najmniej 300, zachowania pokrycia, jakości i cech rangi IV oraz korzyści po uwzględnieniu zakupu i pozostałych kosztów ukończenia. Sam wzrost mocy nie wystarcza. Nie przeliczano żetonów na materiały. Gdy kosztów nie da się ustalić lub ich porównanie jest niejednoznaczne, automat zachowuje dotychczasowy przedmiot.

Po przerwie można rozpoznać spełniony warunek podmiany wyposażenia, zapisów, ulubionych, rezerwacji i zmiany Mk z pełnym zapisem celu. Przed usunięciem nadmiarowego GodRolla wymagane są ponownie potwierdzone egzemplarze docelowe, pełne pokrycie dostępnych Mk, brak dalszego przypisania i brak chronionych odwołań. GodRolle ścisłe, alternatywne i przewidywane po zmianie Mk są wyłączone z poświęcania.

### Wzmocnienia i mistrzostwo

`policies/weapon_crafting.lua` i `policies/progression.lua` używają potwierdzonej bieżącej mocy z `Items.expertise_level`. Przedział automatycznego Empower ścisłych GodRolli wynosi od 300 włącznie do 500 wyłącznie, z celem 500. Dostępny krok wynika z mnożnika i limitu gry. Kolejność jest malejąca według mocy. Gdy pierwszy krok jest za drogi, w tym samym przebiegu można wybrać następny. Próg 400 dotyczący rzadkości i profili H40 pozostaje oddzielny.

W `policies/mastery.lua` i wyborze działań zwykła, niechroniona nadwyżka może zapewnić użyteczne doświadczenie przy każdej dopuszczonej rzadkości i mocy, również 500. Pochodzenie przedmiotu nie jest wymagane. Obowiązują warunki gry, mnożnik rodziny, pozostałe doświadczenie i pierwszeństwo posiadanych nadwyżek. Przy braku korzyści z doświadczenia można wybrać sprzedaż zweryfikowanej nadwyżki.

Odblokowany krok choćby jednej kwalifikującej się broni wstrzymuje płatne zakupy na mistrzostwo również wtedy, gdy brakuje waluty. Gdy blokadą jest faktyczny limit mistrzostwa, rozważana jest ekonomiczna zielona broń lub szara od Brunta do ulepszenia wyłącznie na zieloną. Cena, niezbędne przygotowanie i kolejny użyteczny krok Empower muszą zmieścić się w budżecie. Kolejne decyzje uwzględniają pozostałą broń kupioną w tym celu.

Zachowano 50 000 kredytów oraz po 2500 plastalu i diamantyny dla standardowych prac. Dla mistrzostwa i postępu limitu mocy obowiązuje 50 000 oraz po 5000. Zachowano wyjątki dla kwalifikujących się zakupów, preferencje materiałów i pierwszeństwo oszczędzania plastalu przy remisie. Nie wprowadzano kursów wymiany.

### Curio i język

`policies/curio_collection.lua` liczy fizyczne egzemplarze osobno dla każdej postaci. Przy G potwierdzonych GodRollach łączny limit zwykłych sztuk to `max(0, 3 - G)`, czyli odpowiednio 3, 2, 1 i 0 od trzech GodRolli wzwyż. Limit obejmuje wszystkie ikony i bonusy. Niezależnie obowiązuje cel trzech GodRolli dla każdej natywnej ikony. Oferty i niepotwierdzone zakupy nie zmniejszają liczby potrzebnych zwykłych sztuk. Przed usunięciem sprawdzane są jakość, wymagane pokrycie i ochrona. Rany pozostają w kolekcji.

`policies/curio_crafting.lua` i `BetterInventory_curio_consecration.lua` dopuszczają tylko podnoszenie rzadkości zachowanych idealnych Curio do poziomu 5. Kolejka z 3.9.5 ponownie sprawdza egzemplarz i wywołuje `upgrade_gadget_rarity`. Automatyczne Empower, zmiany atutów i bonusów Curio pozostają wyłączone. Zachowano ręczne rzemiosło.

W `BetterInventory_localization.lua` zachowano mechanizm DMF, pole `pl`, UTF-8, teksty zastępcze po angielsku i dotychczasowe tłumaczenia. Zmieniono opisy mocy, Mk, wymiany, Curio, rezerw, mistrzostwa i usuwania. Diagnostyka techniczna może być po angielsku. Nie sprawdzano kompletności lokalizacji w działającej aplikacji.

## Porównanie źródeł BetterInventory

| Wersja | Pliki Lua | Wiersze |
|---|---:|---:|
| Oryginał 3.9.5 | 93 | 62 156 |
| OFFLINE-137 | 108 | 70 414 |
| OFFLINE-138 | 108 | 70 737 |

| Porównanie według ścieżek | Dodane | Usunięte |
|---|---:|---:|
| 3.9.5 → OFF137 | 8980 | 722 |
| OFF137 → OFF138 | 1113 | 790 |
| 3.9.5 → OFF138 | 9245 | 664 |

Zmieniono 17 plików Lua względem OFF137. Zestawienie obejmuje cały katalog moda. Użyto `git diff --no-index --numstat --ignore-cr-at-eol` osobno dla każdej ścieżki. Podział na dodania i usunięcia dla OFF137 różni się o cztery wiersze po każdej stronie od poprzedniego raportu. Bilans pozostaje ten sam. Zachowano istniejące nazwy modułów polityk.

## Ograniczenia i granice wykonanej pracy

- Nie odtworzono wyniku prywatnych transakcji. Stare operacje bez jednoznacznego powiązania źródła, celu i właściciela, w tym część wpisów `progression_old61`, pozostają chronione. Nie ma automatycznego cofania dowolnej ręcznej zmiany Mk ani przymusowego zwalniania zajętego slotu.
- W V1 pojedynczy ładunek wymaga zdekodowania jako całość. W V2 nadal konieczny jest odczyt nagłówka i rozpoznanie wpisów bieżącego konta. Pierwszy zapis z zachowaniem `typed_history` wymaga zapisania starego ładunku przez DMF. Przy nierozpoznanej historii lub błędzie zapisu działania wymagające pewności dotyczącej sprzętu i wydatków mogą pozostać wstrzymane. Nie potwierdzono trwałości tego zapisu w silniku.
- Brunt wymaga wystarczających danych przed zakupem. Gdy gra ujawnia tylko rodzinę albo losowy przedmiot, automatyczny zakup takiej oferty jest pomijany. Przy niepełnym odczycie parametrów, profili, odblokowań lub kosztów część decyzji pozostaje odłożona. Ocena świeżego zakupu w oknie Auto Craftera może nadal wymagać odświeżenia.
- Jest to implementacja na podstawie źródeł. Nie potwierdzono działania pełnego przepływu zakupów, przebiegu w obu kontekstach, odtwarzania historii, zastępowania przedmiotów, kompatybilności raportu końca misji ani braku zakleszczeń. Nie wykonywano kompilacji, testów, symulacji, benchmarków, walidacji aplikacji lub lokalizacji, instalacji w grze ani operacji na koncie.
