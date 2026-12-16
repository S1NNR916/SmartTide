# SmartTide Smart Family 1.4.3 B18 · OFFLINE-137

16 grudnia 2026 · Wersja rozwojowa do weryfikacji zewnętrznej

`VALIDATION_STATUS=NOT_ATTEMPTED` · `RELEASE_APPROVED=NO`

## Zakres zmian

- Podstawą jest BetterInventory 3.9.5 i pozostałe komponenty OFFLINE-136. Wykorzystano pętlę wyboru postaci i Morningstar, skaner sklepów, ponowne pobranie oferty, portfel, kolejkę ulepszeń ciekawostek, kontroler i backend Auto Crafter oraz istniejącą blokadę równoczesnych zapisów.
- Usunięto zależność automatycznych operacji od widoku sprzedawcy i wcześniejszej wizyty w hubie. Raport misji i ręczne wywołania zachowują natywny wynik. Odczyt historii rozłożono na klatki. Obsługiwane są starsze zapisy i BI_ROTATION_TYPED_V1/V2. Niejednoznaczne transakcje pozostają otwarte.
- W `policies/` znajdują się reguły `weapon_collection`, `weapon_acquisition`, `weapon_disposition`, `weapon_crafting`, `curio_collection`, `curio_crafting`, `mastery`, `progression`, `resource_reserves`, `weapon_builds`, `build_profiles` i `blessing_keys`. Usunięto numery rewizji z nazw własnych modułów instalacji. Zmieniono odwołania do plików.
- Przeniesiono polskie tłumaczenia OFFLINE-136 i uzupełniono ustawienia, podpowiedzi oraz komunikaty wersji 3.9.5 przez pole `pl` w DMF. Zachowano pozostałe języki, angielski język zastępczy i wygląd sklepu z 3.9.5.
- Armoury, Brunt i Melk korzystają z oddzielnych odczytów. Melk od poziomu 30 korzysta z katalogów `personal` i `public_filtered`, wspólnej identyfikacji oferty oraz portfela znaków. Pomija rany, losowe zakupy i broń do poświęcenia.
- Jedna fizyczna broń zajmuje jeden Mk. Legalna zmiana Mk poprzedza zakup. Ścisłe, alternatywne i potwierdzone możliwe po zmianie Mk GodRolle są wykluczone z poświęcania. Celem są trzy idealne ciekawostki dla typu i wariantu, z osobną kolejnością dla ran. Limit zwykłych sztuk typu wynosi `max(0, 3 − liczba idealnych)`.
- Zestawy podlegają podmianie. Automat przenosi odwołania do lepszego zgodnego egzemplarza w aktywnym wyposażeniu, ręcznych i automatycznych zestawach, kopiach Loadout Vault, ulubionych i rezerwacjach SmartPokut. Dawne przełączniki blokujące migrację nie sterują tą decyzją. Ponowne odczytanie starych powiązań wstrzymuje usunięcie.
- Zwykła nadwyżka może zapewnić użyteczne doświadczenie przy każdej dopuszczonej przez grę rzadkości i mocy, również 500. Bez dalszej korzyści można ją oddać przez Discard. Odbiór nagród działa niezależnie od płatnego rozwoju.
- Obowiązuje wyłącznie nowsza ścieżka Empower z `MIN_POWER = 0` i celem 500. Próg 400 dotyczy rzadkości i przygotowania H40. Odblokowany krok wyklucza zakup broni na doświadczenie nawet przy niedoborze materiałów. Zakup pojedynczej zielonej lub szarej do podniesienia do zielonej wymaga potwierdzonego limitu mistrzostwa, braku użytecznej nadwyżki i środków na przygotowanie oraz kolejny krok mocy. Po operacji następuje kolejny odczyt.
- Rezerwy kredytów, plastalu i diamantyny wynoszą odpowiednio 50 000 / 2 500 / 2 500, a przy rozwoju limitu 50 000 / 5 000 / 5 000. Uwzględniane są wydawane waluty i wyjątki dla zakupów kwalifikowanych. Domyślna kolejność zależy od obciążenia zapasu, przy remisie oszczędza plastal.

## Wielkość BetterInventory

| Wersja | Pliki Lua | Wiersze |
|---|---:|---:|
| Oryginał 3.9.5 | 93 | 62156 |
| OFFLINE-137 | 108 | 70414 |

Względem 3.9.5 dodano 8976 i usunięto 718 wierszy. Porównanie według ścieżek plików, z pominięciem różnic końców linii.

## Ograniczenia

Brunt wymaga ujawnionej oferty z parametrami pozwalającymi ocenić przedmiot przed zakupem. Automat nie kupuje ani nie rozstrzyga w ciemno. Nie odtworzono pełnej automatycznej obsługi wszystkich dawnych przerwanych migracji, cofania ręcznej zmiany Mk ani usuwania nadmiarowych GodRolli. W przypadku zajętego miejsca w zestawie potrzebny jest inny zgodny egzemplarz. Auto Crafter może odłożyć użycie świeżo kupionej broni do następnego odczytu. Część komunikatów technicznych silnika może pozostać po angielsku.

Nie uruchamiano kompilacji, testów, symulacji, walidacji lokalizacji ani gry. Nie potwierdzono działania na koncie, w tym trwałości zapisów i wieloetapowych podmian. Paczka zawiera pełny katalog `install/`, źródła odniesienia i wcześniejsze narzędzia do zewnętrznej weryfikacji.
