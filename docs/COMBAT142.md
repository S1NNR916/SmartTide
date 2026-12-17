# SmartTide OFFLINE-142 - system walki

Bazę OFF142 (`aeffb684`) zaktualizowano do [Darktide 1.14.3](https://github.com/Aussiemon/Darktide-Source-Code/commit/185d23f0469d9e90bf3db0f91dae99052ff35935). Katalog dotyczy tych źródeł. Dostępność przedmiotów na koncie, mapowanie po stronie serwera i powodzenie akcji w grze pozostają do sprawdzenia.

## Zakres danych

- [Umiejętności](abilities142.csv) zawierają 70 definicji ośmiu archetypów, łącznie z nieaktywnym rozkazem i techniczną pulą Faith. Puste pole oznacza brak deklaracji. Czas bazowy to koszt podzielony przez przyrost bez efektów, pauz i wydatków. Koszt strzykawki Brokera zależy od profilu.
- [Szablony](weapons142.csv) obejmują 218 wpisów rejestru. W 77 melee i 66 dystansowych słowa kluczowe i nazwa Mk w UI są zgodne. `missile_launcher` jest Blitzem. `needlepistol_p1_m3` i widoczny w UI `laspistol_p1_m2` wymagają potwierdzenia mapowania. Kolumny akcji obejmują deklaracje dosłowne. Przejścia warunkowe, generowane akcje i koszty ocenia właściciel w czasie gry.
- [Talenty](talents142.csv) indeksują bloki deklaracji, ich pozycje i bezpośrednie odwołania do zdolności, reguł i buffów. Zależności tworzone przez funkcje oraz aktywny zestaw gracza wymagają odczytu w grze.

Odtworzenie katalogów z katalogu głównego repozytorium wymaga Pythona i biblioteki Lua 5.4.

```sh
python3 -B validation/harness/combat_catalog142.py
python3 validation/harness/lua54.py run validation/harness/ability_catalog142.lua native_source/Darktide-Source-Code-1.14.3 > docs/abilities142.csv
```

## Właściciele decyzji

SmartCombatCore zbiera zagrożenia i rozstrzyga wejścia. SmartDefense ocenia kontakt, osłonę i drogę uniku. SmartMelee buduje graf z aktywnego szablonu i sprawdza skutki kolejnych akcji. SmartAiming prowadzi kamerę i oddzielnie obsługuje wyzwalanie ataku. SmartAbilities wybiera F/G i kontroluje przejścia, a SmartPetCommander obsługuje osobny cykl rozkazu gwizdka i czaszki. Do decyzji o wydaniu zasobu potrzebne są dostępność akcji, cel i obserwacja bieżącego właściciela.

W źródłach gry `PlayerUnitAbilityExtension` obsługuje ciągły przyrost, pauzy, koszty i modyfikatory. Talenty `veteran_grenade_replenishment` i `adamant_grenade_replenishment` uruchamiają własny licznik dopiero przy niedoborze. Zwroty warunkowe po zabójstwach, trafieniach lub aktywacji talentu (m.in. Broker, Zealot, Ogryn, Cryptic) wymagają odczytu otrzymanego ładunku. Psyker uwzględnia Peril, a Dauntless korzysta ze wspólnej puli.

### Dauntless

SmartAbilities odczytuje parę założoną na F i G. Wszystkie sześć aktywnych umiejętności korzysta z jednej puli `combat_ability`. Bazowo mieści ona 100 punktów i odzyskuje 1 punkt na sekundę. W trakcie gry liczy się bieżący koszt po modyfikatorach i rzeczywiste saldo. Techniczna siódma definicja nie dostaje wejścia.

| Wybór | Koszt bazowy | Decyzja i przebieg |
|---|---:|---|
| Whip | 20 | W stożku wyznaczonym przez talent musi być ważny przeciwnik lub co najmniej dwóch bez ogłuszenia. Jedno wejście prowadzi przez dobycie i celowanie do pierwszego lewego uderzenia. Bez ponawiania HOLD. |
| Banner | 100 | Potrzebny jest sojusznik w pobliżu i presja grupy, elit lub bossa. Aktywny buff blokuje powtórzenie. Puszczenie przycisku pozwala grze przejść od celowania do rozstawienia. |
| Buff Drone | 50 | Grupa w zasięgu impulsu, boss lub ważny przeciwnik przy sojuszniku. Rozstawienie obsługuje natywna akcja wyposażonego slotu. |
| Syringe | 75 | Najwyższy priorytet ma powalony sojusznik pod celownikiem. Pozostali kwalifikują się przy zdrowiu poniżej 65% pod presją albo do 30% bez presji. Są to progi moda. Natywny cel musi się zgadzać przed pojedynczym wyborem LMB. Talent odblokowuje doskok. |
| Prayer | 65 | Dotychczasowy wybór okna modlitwy, sprawdzenie aktywnego efektu i odbiorców. |
| Holy Grenade | 35 | Dotychczasowy wybór celu, rzutu i powrotu. |

Cztery nowe trasy mają osobne ustawienia PL i EN. Obserwacja użycia, pobrania Faith i zakończenia akcji odbywa się osobno. Przewidziane lokalnie rozstawienie nie dowodzi pojawienia się obiektu na serwerze. Pozostają do sprawdzenia m.in. pokrycie sojuszników efektami, ręczne przejęcie, wpływ talentów na zwroty, kolejne uderzenia Whip oraz obie kolejności każdej pary F/G.

## Zasoby i akcje specjalne

Wartość czasu w [katalogu umiejętności](abilities142.csv) dotyczy bazowego kosztu. Aktywna pula, modyfikatory, stan ładowania, legalność wejścia oraz skutki poprzedniego użycia pochodzą z bieżącej postaci. SmartAbilities podnosi priorytet użytecznych akcji przy pełnej odnawialnej puli. Po wyczerpaniu ładunków sam upływ oszacowanego czasu nie daje zgody na wejście.

- **Weteran i Adamant.** Przy odnowie zależnej od talentu wymagane są jednocześnie aktywny buff, dodatni okres ze źródeł i zgodna pula G. Dla pełnego zapasu dodatkowa okazja obejmuje trzy cele podatne na kontrolę dla odłamkowego, grupę dwóch z ważnym celem dla miny lub co najmniej trzech strzelców dla dymu. To progi taktyczne moda. Krak zachowuje własne kryteria. Przy wypuszczeniu moduł ponownie ocenia wartość grupy.
- **Cybermastiff.** W źródłach gwizdek ma dwa bazowe ładunki i 50 s odnowienia na ładunek. Pełny zapas można wykorzystać na pojedynczy cel wysokiego priorytetu lub elitę z dodatkowym celem. Poniżej maksimum nadal obowiązują progi grupy i rezerwa. Ratunek i boss zachowują wyjątki. Domyślne `dog_det_enabled=true` i `dog_det_keep_charges=1` dotyczą braku własnego ustawienia. Przejęcie celu przez gracza, brak legalnej akcji lub utrata celu mogą zatrzymać próbę.
- **Pozostałe pule.** Broker korzysta ze zmiennego kosztu strzykawki. Wspólny zasób Dauntless wymaga identyfikacji slotu oraz kosztu konkretnej akcji. Ładunki zdobywane warunkowo, amunicja i Peril zachowują osobne ograniczenia. Rezerwa ma znaczenie przy wyborze, a zgodę na wykonanie nadal wydaje natywny mechanizm.

[Specjale według Mk](specials142.csv) obejmują 143 szablony gracza. Kolumna `literal_events` podaje nazwy akcji, bezpośrednio zadeklarowane wejścia i czasy. Znak zapytania oznacza brak dosłownego pola. Puste pole klasy jest możliwe również przy dostępnej akcji specjalnej. Katalog rozpoznaje 14 jawnie przypisanych klas logiki speciala. Dla wartości dynamicznych miarodajne są kod klasy, akcja, aktywne parametry i stan wyposażenia.

| Mechanika | Warunek lub ograniczenie |
|---|---|
| `CooldownCharges` i `ExplodeOnImpactCooldown` | Pierwsze odnowienie po koszcie aktywacji obejmuje czas aktywności i cooldown. Kolejne przyrosty mają własny interwał. |
| `BlockCharges` i `HitCharges` | Blok lub trafienie oraz przyrost pasywny według Mk. Sprawdzane są odrębne progi i koszty. |
| `HitChargesDecreaseWithTime` | `maul_2h_p1_m1` gromadzi do 120, koszt wynosi 40. Utrata ładunków zależy od czasu i modyfikatora. Jedna próbka `weapon_extra_hold` wymaga legalnego początku, wartościowego celu w sferze i dostępnego zwykłego zamachu. Naturalne zakończenie pozostaje po stronie gry. |
| `KillCountCharges` | Miecze i podwójne ostrza mają różne reguły zdobywania, zużycia i utraty. Rzut ma oddzielnego właściciela. |
| `Charging` i `WarpChargedAttacks` | Ograniczenia zależą od stanu ładowania, temperatury lub Peril. |
| `ActivateToggle`, `Shovels`, `DeactivateAfterNumActivations` | Przełączenie trybu, automatyczne wyłączenie i liczba aktywacji zależą od szablonu. Nowa aktywacja wymaga potwierdzenia nieaktywnego stanu w slocie. |
| `SelfDisorientation` i `ExplodeOnImpact` | Liczą się czas aktywności i konsekwencje kontaktu. Sama aktywacja nie potwierdza kontaktu. |
| `FakeSeparateAmmoPool` | W strzelbach P4 źródło nadaje odrębny zapas przy wyposażeniu. Brak przyrostu czasowego w klasie. Ładowanie zwykłego speciala P1 podlega kosztowi amunicji. |

SmartMelee ponownie sprawdza saldo przed wysłaniem speciala. Odrzucony start nie usuwa fizycznego LMB na tej ścieżce. Obsługa strzelb, przełączania chemii i przygotowania Twirl korzysta z istniejącego właściciela wejść. Przy ładowaniu naboju specjalnego automatyczne strzelanie ustępuje do czasu zmiany stanu. Wygaśnięcie oczekiwania bez obserwacji pozostawia wynik nieznany. Nie włączono bezwarunkowego sterowania latarkami, trybami użytkowymi ani niezweryfikowanymi akcjami.

[Trasy 143 szablonów](special_routes143.csv) zestawiają wejścia Extra, akcje docelowe, klasy i progi. Kontrola odczytuje rzeczywiste deklaracje. Funkcje wykonywane przez silnik i ich skutki wymagają oddzielnej weryfikacji. W 12 wierszach bez dosłownego zdarzenia speciala znaleziono sześć pchnięć ostrzem, trzy uderzenia Thumpera, dwa odpowietrzenia Plasmy i jedno odepchnięcie Flamera.

Dla 40 szablonów dystansowych odczytano przejścia do kontaktu. Obsługa ciężkiego zwolnienia obejmuje też cztery laski, trzy Lasguny P2, dwa Shotguny P2 i pistolet z tarczą. O wyborze momentu decydują stan parsera, warunek łańcucha, tempo akcji i ewentualne wymuszone zakończenie.

W 13 wariantach SmartDefense porównuje uderzenie z dostępnym strzałem z biodra. Są to dwa Stub Revolvery, trzy Autoguny P2, trzy P3, Galvanic Rifle, Dual Autopistols i trzy Ogryn Heavy Stubbery P1. Musi zyskać czas zarówno do pokonania tego samego celu, jak i do odzyskania gotowości. Dla P3 lekkie i ciężkie uderzenie mają osobne czasy i profile. Porównanie uwzględnia pełne serie. Core ponownie sprawdza właściciela, geometrię, zagrożenia i ręczne wejście. Gauntlet ma odrębną obsługę warunkowej eksplozji i kosztu. Pozostałe efekty wymagają własnej wyceny, w tym działania w czasie, obszaru i ładowania. Sam opis przejścia nie włącza automatycznego ataku.

## Zamachy, obrona i celowanie

[Zestawienie zamachów](sweeps142.csv) obejmuje 670 deklaracji `sweep` z 77 szablonów. `exported_envelope` to górne ograniczenie wyznaczone z macierzy animacji i kształtu broni. Odległość do celu nie wystarcza do potwierdzenia trafienia.

Planer porównuje dostępne przejścia, geometrię, profil obrażeń i stan zasobów. Dla ścieżek specjalnych mierzy pozostały czas akcji, osobne skale kolejnych akcji, okno poprzedniego zamachu i rzeczywisty czas przytrzymania wejścia. Okna kontaktu uwzględniają `action_time_offset`. Dane potrzebne do wykonania są sprawdzane ponownie na bieżącym stanie. Wynik obliczenia nie jest potwierdzeniem wejścia.

Przy zwykłym ataku hordy o dokładnym czasie i potwierdzonym przecięciu mod może dokończyć zamach, jeżeli nadal zdąży wejść w blok. Ostatnie legalne okno, zagrożenia krytyczne, obecność kolejnego zagrożenia i ręczna obrona zachowują pierwszeństwo. Typowe odroczenie można rozpoznać po liczniku `melee_guard_wait_native_window`.

Przy włączonym `smart_melee_aim19` ręczny zamach korzysta z tożsamości bieżącej akcji z Core. Zatwierdzony zamach automatyczny korzysta z obserwacji ActionSweep. Kamera ponownie bada widoczne powierzchnie w ustawionym stożku. Pomija przebyte odcinki animacji, może wybrać nowy cel po utracie poprzedniego i uwzględnia korzyść z objęcia grupy. Przy niejednoznacznym wyborze light/heavy korekta czeka. Przy przytrzymaniu można uwzględnić znaną gałąź heavy po jej otwarciu. Ruch myszy, ręczny blok, unik, przyklejenie broni i zamknięcie okna zatrzymują korektę. Mod nie rozlicza obrażeń na podstawie kierunku kamery.

[Konfiguracje dystansowe](ranged142.csv) pochodzą z projekcji źródeł dla 66 oznaczonych szablonów gracza i dwóch dodatkowych pozycji rejestru. W 148 konfiguracjach rozpoznano rodzinę i rytm. Dwie ścieżki Melty przechodzą z ładowania do natywnej wiązki. Zasięg ogranicza szablon do 20 m i ustawienie gracza. Celowanie może trwać po pierwszym impulsie przy pustym magazynku aż do końca bieżącej wiązki. Automatyczny spust dla Melty pozostaje wyłączony.

W `ActionShoot` odczyt czasu strzału, numeru konfiguracji oraz liczby wystrzałów korzysta z `_action_shoot_component`. Zaplanowany strzał, wykonanie lokalne, stan magazynka i potwierdzony efekt na celu to oddzielne obserwacje. Obejmuje to też naprzemienne lufy i pocisk Brokera. SmartRecoil zachowuje dotychczasową odpowiedzialność.

Przy aktywnym ADS pozostają wymagane ustawienia wspomagania i dopuszczenie obrotu z tyłu. Obrót może uzyskać tylko aktualny, skierowany na gracza atak z potwierdzonym przecięciem, bliskim terminem trafienia i widocznym celem. Nowe naciśnięcie PPM, ręczny strzał, ładowanie, ruch myszy i nieznany tryb wykluczają tę korektę. SmartDefense zachowuje kierunek bieżącego zatwierdzonego uniku od decyzji do natywnego ruchu lub utraty ważności żądania.

### Co wykazał dostarczony log z 16 grudnia

Sesja klienta `1.14.0-b842021(143716)` obejmuje hub i strzelnicę, bez zwykłej misji. Log poprzedza poprawki. Dla `powermaul_2h_p1_m2` o 15:59:24.722 i 16:00:37.277 UTC wystąpiło `score=inf`. Oba wpisy da się powiązać z wysłaniem wejścia i odczytem aktywacji przy spadku ładunku z 1 do 0. Nie ma dowodu na automatyczną oscylację ON/OFF/ON. Nieskończone przebicie w źródłach gry zawyżało ocenę i w drugim miejscu zerowało część kontaktów. Poprawka ogranicza tylko wpływ tej liczby na porównanie. Pierwsza i kolejna ofiara korzystają z odpowiednich wartości profilu oraz nadpisań pancerza.

Zapisano 69 rozpoczętych i zakończonych zamachów (48 lekkich, 21 ciężkich), w tym 29 przypisanych automatyce. Flaga `aborted` wystąpiła 39 razy. Może oznaczać zatrzymanie penetracji. Nie można z niej wyliczyć liczby przerwań przez obronę. Przy 241 próbach planowania na strzelnicy licznik `melee_scope=DEADLINE_EXPIRED` wyniósł 111. Wpływ tych przekroczeń na wybór wymaga dalszego sprawdzenia. Brak próby strzelania i F/G w tym wycinku. Surowy log pozostaje poza repozytorium.

## Diagnostyka i weryfikacja

| Obserwacja | Interpretacja |
|---|---|
| `SMARTTX144` z tym samym numerem transakcji | `request` opisuje wybór i saldo początkowe, `input` zapis wejścia, `finish` odrębnie obserwację akcji i zasobu. Odczyt salda nie ustala przyczyny zmiany. |
| `adamant_whistle` i `MATCHING_POOL_DEBIT` | Obserwacja rozkazu oraz osobne sprawdzenie kosztu. Efekt serwerowy pozostaje niepotwierdzony. |
| `SMARTMELEE CHOICE_NEXT15`, `SMARTMELEE_NEXT22`, `MELEE_CORRECTION142` | Wybór sekwencji, etapy wykonania i rzeczywista korekta widoku. Część zdarzeń wymaga aktywnej diagnostyki modułu. |
| `SMARTCONTACT143` | Początek w kolejnej generacji akcji, lokalny kontakt z wybranym celem, wyjście z okna, zakończenie i odczyt magazynka. Wynik obrażeń pozostaje nieznany. |
| `RANGED_SPECIAL142` | Zapis wejścia, początek akcji, odczyt przeładowania lub zmiany trybu, ewentualnie wynik nieznany. |

### Wyniki offline

- Składnia 968 plików Lua w instalacji przeszła kontrolę Lua 5.4. Dodatkowo 253 pliki ośmiu modułów Smart przeszły kompilację LuaJIT 2.1 i Lua 5.1.
- `python3 -B validation/harness/check142.py` obejmuje 19 grup kontrolowanych prób i porównanie trzech katalogów. Wszystkie grupy przeszły. Osobno sprawdzono projekcje 670 zamachów, 143 tras speciali i 148 konfiguracji strzału. Są to odczyty definicji, bez symulacji całego silnika. Flaga `--write` aktualizuje CSV.
- Starsza próba `stubrevolver_p1_m1 responsive_hip` w `test_native_ranged143.lua` kończy się błędem niepełnego środowiska kontrolera. Brakuje `_direct_local_context`, a po lokalnym podstawieniu również `_observe_shot`. Próba pozostaje nierozstrzygnięta.
- Historycznie na `524f5514` w porównaniu z `aeffb684` starsze zestawy zachowały status każdego przypadku. W `test143.lua` było 25 PASS i 1557 ERROR, w `test_production143.lua` 1 PASS i 740 ERROR. Najczęstsze problemy to niedostępne w środowisku testowym zależności gry, zwłaszcza `hit_zone`, `hit_mass`, oraz niepełne zastępstwa `Vector3` i Core. W siedmiu dodatkowych scenariuszach `test_fg16.lua` jeden przeszedł, sześć zakończyło się błędem w obu wersjach. Dotyczy to brakujących funkcji w izolowanych fragmentach oraz asercji rozpoczęcia postawy Adamanta. Te testy nie rozstrzygają braku regresji.
- Porównanie katalogów BetterInventory i SmartRecoil z importem nie wykazało zmian. Drzewo źródeł gry jest zgodne z przypiętym commitem 1.14.3. Sprawdzono 1240 plików instalacji i 11 268 plików źródeł odniesienia według manifestów.

### Do potwierdzenia w grze

1. Obserwuj gwizdek przy pełnym i ostatnim ładunku, wyłączonym ustawieniu, zmianie celu i próbie ratowania sojusznika. Porównaj stan puli przed rozkazem i po jego wykonaniu.
2. Porównaj granaty z talentem odnawiającym i bez niego. Sprawdź zmianę grupy między wyborem a wypuszczeniem oraz przypadek pustej przestrzeni.
3. Porównaj szybką broń i wolny heavy przeciw hordzie, elicie i drugiemu napastnikowi. Sprawdź, czy kolejny blok pozostaje legalny i czy gracz może przejąć obronę.
4. Sprawdź maul przy niewystarczającym, wystarczającym i pełnym saldzie, aktywny special i ręczne przejęcie. Przy strzelbie zweryfikuj kolejność wejścia, rozpoczęcia ładowania, zmiany slotu i wznowienia strzelania.
5. Przy włączonym melee aim porównaj ręczne kliknięcie, przytrzymanie oraz automatyczne combo. Zmień pozycję i cel w trakcie zamachu. Zweryfikuj brak korekty po oknie kontaktu i przy ręcznym ruchu myszy.
6. Sprawdź ADS trzymany i przełączany przy biernym przeciwniku z tyłu, aktywnym ataku, przeszkodzie oraz koniecznym uniku. Porównaj faktyczną zmianę stanu ruchu z samym żądaniem.

Pełne potwierdzenie wszystkich wariantów klas, talentów, wyposażenia i efektów serwerowych wymaga obserwacji działającego klienta. Klient gry nie był uruchamiany.
