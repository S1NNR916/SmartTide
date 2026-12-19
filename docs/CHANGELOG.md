# offline-142 - R21: ruch myszy nigdy nie blokuje akcji

- Broń dystansowa: ruch myszy wyłączał automatyczny spust; gotowa ścieżka strzału na własnym celowniku gracza była nieosiągalna. Teraz spust działa dalej podczas ruchu myszy (kamera nadal ustępuje).
- Granat i umiejętności F/G: ruch myszy po wycelowaniu nie przerywa już akcji na żadnym etapie; akcja kończy się z widoku gracza.
- Assail psykera: ruch myszy nie anuluje ani nie blokuje; pocisk leci przez natywny wybór celu z widoku gracza.
- Dual shivs: ruch myszy nie blokuje nowego rzutu; podczas ruchu rzut tylko w cel na celowniku, bez szarpania kamerą.
- SmartPet (płomień): ponowne szukanie po ruchu myszy po 0.05 s zamiast 0.25 s.
- Niepotwierdzone w grze.

# offline-142 - R20 cd.: unik przed strzałem przy ścianie

- Kod gry przy strzale (plazma, strzelcy, snajper) sprawdza tylko, czy gracz jest w stanie uniku, a nie jak daleko odskoczył. Ściana tuż obok nie blokuje już takiego uniku (wcześniej `terrain_unsafe` odrzucał 219 prób). Urwisko, krawędź i stromy teren dalej blokują; dla melee bez zmian.
- Sztandar (G) w logu c624baaa raz faktycznie stanął (tuż przed przewróceniem przez trappera) - to luka w telemetrii, nie nieudane stawianie.
- Niepotwierdzone w grze.

# offline-142 - R20: czujnik melee przy ruchu myszy, unik plazmy, granat

- Główna przyczyna braku ataków przy dobieganiu, przy wrogu i w hordzie: każdy ruch myszy (i 180 ms po nim) wyłączał w SmartAiming cały czujnik celu melee, więc wyzwalacz nie widział celu (`no-sprint-target`, `no-target-in-reach-r11`, `off-fov-*`). Teraz przy ruchu myszy czujnik melee działa dalej w trybie tylko-czujnik; kamera nadal ustępuje graczowi.
- Plasma gunner: unik liczony z natywnego czasu strzału (BtShootAction: strzał 2 s po rozpoczęciu strzelania, po celowaniu), a nie 0.34 s od startu akcji - wcześniej unik był ok. 2.4 s za wcześnie. Na kliencie szacunek cyklu od pierwszego zauważenia.
- Granat święty (F): ruch myszy przed dokończeniem wycelowania nie przerywa rzutu, tylko szuka celu od nowa z nowego widoku.
- Nic z tego nie jest jeszcze potwierdzone w grze.

# offline-142 - R19: atak przy dochodzeniu do wroga, bez czekania przy wrogu

- Wróg zbliżający się do gracza (albo gracz idący na wroga) jest atakowany, gdy natywna objętość zamachu obejmie go w oknie obrażeń, a nie dopiero gdy już stoi w zasięgu. Liczone z natywnych prędkości (`current_velocity`): gracz ograniczony do prędkości chodu 4 m/s i najniższego mnożnika ruchu akcji, wyprzedzenie najwyżej 1.2 m. Działa w geometrii SmartAiming, wyzwalaczu, silniku decyzji i ostatniej bramce wykonawcy; LOS i objętość są nadal sprawdzane przy każdym kroku wejścia.
- Wróg przesuwający się między skanami czujnika (0.10-0.60 m) nie wypada już z klasyfikacji: punkt podąża za ruchem korzenia. Wcześniej każdy ruszający się wróg tracił cel na klatki, stąd długie czekanie przy wrogu.
- Sprint: zamach z `allowed_during_sprint` (np. miecz) startuje natywnie w sprincie, bez czekania na wyjście ze sprintu; w pozostałych przypadkach zostaje ograniczone wyjście ze sprintu przez Core.
- Przyjęte wciśnięcia bez puszczenia liczone jako `hold-lost-<powód>` w PIPELINE_R3 (do sprawdzenia w następnym logu).
- Automatyczna zmiana broni (brak amunicji, przeładowanie poniżej 50%) odłożona na prośbę użytkownika.
- Nie potwierdzone w grze.

# offline-142 - R18: jeden zegar budżetu dla całej rodziny Smart

- Zegar rodziny (`SmartCombatTime`) w domenie `cpu` i nowe `smart_time.cpu_clock()` używają precyzyjnego `Application.time_since_launch`. Zapasowo, gdy go brak, zostaje `os.clock`. Z tego samego zegara korzystają teraz:
  - planer i cykl planu SmartMelee,
  - sweep melee w SmartAiming,
  - SmartAbilities,
  - SmartPet,
  - profilowanie SmartPuzzleSolver,
  - wspólny budżet 3 ms (od L1219).
- Wcześniej limity 1.5-2 ms liczono zegarem o rozdzielczości 1 ms, więc mogły się kończyć za wcześnie albo za późno.
- Czasy rozgrywki zostają na zegarach gry (main/gameplay/fixed). To inne domeny: pauza, resymulacja, skala czasu.

# offline-142 - R18: ruch myszy, unik przy ścianie, atak jako obrona, masterki w BetterInventory

- Ruch myszy: po obrocie kamery do celu ruch myszy już nie chowa granatu ani F. Kamera przestaje być sterowana, a rzut sprawdza trajektorię z widoku gracza. Ogień zwierzaka po ruchu myszy szuka celu ponownie po 0.25 s, bez pomijania celu.
- Teren przy unikach: w natywnym kodzie unik chroni sam stan uniku. Zasięg ataku wręcz spada do 2.4 m, a stożek trafienia zwęża się. Dlatego unik zatrzymany przez ścianę po co najmniej 0.8 m jest teraz dozwolony. Krawędź i brak podłoża nadal blokują unik. Pełny unik ma pierwszeństwo, a przy wybuchach (poxburster) krótki unik się nie liczy.
- Atak jako obrona: blok i parowanie są pomijane, gdy świeży plan ataku natywnie ogłusza albo zabija atakującego przed jego trafieniem. Pomijane są też przy pojedynczym zwykłym trafieniu, które przy pełnym toughness nie zabiera HP i nie przerywa zamachu. Dotyczy to Ogryna albo odporności na ogłuszenie. U ludzi takie trafienie przerywa zamach na 0.05 s z przerwą 0.2 s, więc tam blok zostaje.
- BetterInventory: odblokowane punkty masterki są rozdzielane bez włączonego kupowania ciekawostek i godrolli. Wcześniej ta ścieżka zależała od tych przełączników.
- Melee z bronią dystansową w ręku nie działa. Automatycznej zmiany broni na melee nie ma. Nic z tego nie jest potwierdzone w grze.

# offline-142 - Log 2026-12-19: błąd po skrzynce, granat Dauntless, zegar budżetu (L1219)

- Skrzynka: po rozstawieniu skrzynki z amunicją pozycja była zapisana jako tymczasowy wektor ważny tylko jedną klatkę. W następnej klatce dawało to błąd `Vector3 expected, got userdata`. Teraz pozycja jest zapisana trwale (`Vector3Box`).
- Święty granat Dauntless (F): 75 z 83 prób przerywał dowolny ruch myszy, zanim padło jakiekolwiek wejście. Teraz ruch myszy w fazie szukania nie przerywa. Rzut idzie z bieżącego widoku, gdy natywna trajektoria jest bezpieczna. Obrót kamery czeka, aż mysz stoi 0.25 s. Ruch po obrocie kamery nadal oddaje sterowanie graczowi.
- Wspólny budżet 3 ms: `os.clock` w grze ma rozdzielczość 1 ms, przez co terminy planowania losowo wygasały. W części z Psykerem dotyczyło to 36% prób planowania melee. Budżet używa teraz precyzyjnego zegara `Application.time_since_launch`.
- Bez zmian w kodzie (do sprawdzenia w następnym logu): Eviscerator miał 8 automatycznych startów ataków z 89; pozostałe to wejście gracza. Sztandar był przerywany przez ręczne wejścia gracza. Poxburster przy celowaniu z kuszy nie wywołał obrony. 540 uników odrzucono przez teren. Szczegóły: `docs/COMBAT142.md` "Log 2026-12-19".

# offline-142 - Kolejka archiwalna: uzupełnienia DEV_37 (rending Phosphora), DEV_41 (linia wzroku Arc Rifle), DEV_36

- Phosphor: każde trafienie nakłada natywny rending +15% na 20 s. Działa tylko na pancerz (armored, carapace, resistant, berserker). Celowanie liczy teraz zysk z jednego kolejnego strzału w ocalały cel z pancerzem, z połowiczną pewnością. Pełnych 20 s podpalenia celowo nie liczę, bo kontrakt na to nie pozwala.
- Arc Rifle: przeskok łańcucha w grze wymaga linii wzroku (4 promienie, cel w osłonie jest wyjątkiem). Celowanie sprawdza to tak samo i nie liczy przeskoków przez ściany. Wyceniane są też przeskoki głębsze niż 3, gdy cechy dodają przeskoki.
- Miotacz ognia: opcjonalnego dodatkowego skanowania stożka nie dodaję, bo obecna lista celów wystarcza.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - Kolejka archiwalna: DEV_39 uzgodnienie (ładowanie specjalnych naboi, cache)

- Sprawdzone z kodem gry: warunek ładowania specjalnego naboju (P1 z zapasu, P4 z ładunków) i klucze cache oceny strzelby są już zgodne z grą. Bez zmian w kodzie.
- Zostaje: zapis stanu amunicji przed i po ładowaniu oraz wycena ogłuszenia i rendingu P4.

# offline-142 - Kolejka archiwalna: DEV_43 celność weterana (uzgodnione), DEV_44 promień Rumblera M2

- DEV_43: gra liczy celność raz na strzał, a eksplozje pocisków Boltera nie dodają strzałów ani pudeł. Asystent penansu celności weterana zostaje bez zmian.
- Rumbler M2 (granat) ma natywnie promień wybuchu 5-10 m (zależnie od statystyki broni) i strefę bliską 2-3 m. Granat wybucha dopiero po odbiciu albo po zapalniku, nie przy pierwszym trafieniu.
- SmartAiming wcześniej przyjmował stały okrąg 3 m. Teraz liczy natywny promień ze statystyk broni (minus 1 m na odbicie) i uwzględnia spadek obrażeń poza strefą bliską. M1 i M3 bez zmian.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - Kolejka archiwalna: DEV_42 Boltery (uzbrojony pocisk i eksplozje)

- Pocisk Boltera natywnie uzbraja się dopiero po kilku metrach (M1 5 m, M2 3 m, skracane przez cechy). Dopiero wtedy wybucha: przy zabiciu celu eksplozja "kill", przy zatrzymaniu na celu eksplozja "stop", a na ścianie za celem eksplozja "stop", jeśli pocisk tam doleci.
- SmartAiming wcześniej zawsze liczył typ nieuzbrojony i w ogóle pomijał eksplozje. Teraz typ obrażeń wybiera dokładnie wg dystansu, a eksplozje liczy z natywnych promieni, osłony i spadku obrażeń. Przy wyborze celu może więc wybrać cel, którego eksplozja trafi też sąsiadów.
- Jeśli w promieniu eksplozji jest uśpiony Daemonhost albo cel zakazany, taki strzał jest odrzucany.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - Kolejka archiwalna: DEV_40 uzgodnione, DEV_41 łańcuch Arc Rifle

- DEV_40 (ekonomia zasobów F/G): kontrakt sam zabrania ogólnej przebudowy i wskazuje konkretne jednostki (Assail, rozładowanie, rozliczenie), które są już zrobione. Bez zmian w kodzie.
- Arc Rifle po trafieniu natywnie puszcza łańcuch błyskawic: z bioder 1 przeskok, z bracea 2, do wrogów za celem w stożku. Przeskoki zadają dużo więcej obrażeń niż sam korzeń łańcucha.
- SmartAiming wcześniej ignorował łańcuch. Teraz liczy go przy wyborze celu z natywnych parametrów broni (promień, kąt, liczba przeskoków, ostrożnie przyjmując najgorszy możliwy przeskok) i może wybrać cel, za którym stoją inni wrogowie.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - Kolejka archiwalna: DEV_39 podwójny strzał dubeltówki (część)

- Dubeltówka (P2) w celowaniu natywnie strzela z obu luf, gdy w broni są co najmniej 2 naboje. Gra sama włącza wtedy tryb specjalny na starcie strzału.
- SmartAiming przed strzałem liczył obrażenia i rozrzut jak dla jednej lufy. Teraz przy 2+ nabojach przewiduje podwójny strzał, a przy 1 naboju zwykły.
- Pozostałe części tej paczki (ładowanie specjalnych naboi P1/P4, ogłuszenie i rending P4) nie są jeszcze zrobione.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - Kolejka archiwalna: DEV_38 czas zwolnienia bracea plazmy (część)

- Plan plazmy rozważa teraz także najwcześniejszy natywnie legalny strzał z bracea (po 0,75 s) z ładunkiem osiągniętym do tej chwili, obok 35/65/100 procent.
- W trakcie ładowania, gdy już osiągnięty ładunek natywnie zabija pojedynczy cel, strzał pada od razu zamiast czekać na wyższy cel ładowania (mniej ciepła i czasu). Plany na grupę i ręczne RMB bez zmian.
- Ocena geometrii grupy dla każdej opcji i grupy dla M1 nie są jeszcze zrobione.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - Kolejka archiwalna: DEV_37 backblast i podpalenie pistoletu fosforowego

- Pistolet fosforowy (M1) przy trafieniu wroga natywnie wywołuje jeden mały wybuch (1,1 m). Wybuch nie zadaje obrażeń, tylko lekko ogłusza i podpala wszystkich w promieniu. Trafiony cel też dostaje podpalenie (tik co 0,55 s).
- Wcześniej SmartAiming całkiem pomijał ten efekt przy wyborze celu w grupie. Teraz liczy bezpośrednie trafienie jak dotąd, a do tego kontrolę i jeden tik podpalenia (z połową pewności) dla wrogów w promieniu, którzy jeszcze się nie palą. Wybuch nie jest liczony jako obrażenia.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - Kolejka archiwalna: DEV_36 wartość płomienia zwykłego miotacza

- Zwykły miotacz (`flamer_p1_m1`) natywnie zadaje obrażenia gazem bez strefy trafienia (nie ma bonusu za głowę), z ładunkiem 1 i pełną mocą dla każdego trafionego wroga. Strumień rośnie z każdym kolejnym tikiem na tym samym celu.
- SmartAiming liczył go jak zwykły strzał w punkt celowania: głowa jako słaby punkt, pancerz strefy, brak ładunku. Teraz liczy natywnie: strefa nil, pancerz bez strefy, ładunek 1, pierwszy tik jako dolna granica. Celuje w środek ciała zamiast w głowę.
- Dodany stożek płomienia z bieżącego natywnego zasięgu i rozrzutu, liczony tylko na wrogach już potwierdzonych promieniem. Podpalenie nie jest wliczane.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - Kolejka archiwalna: DEV_35 okrzyk po pushu Arc Maula

- Specjalna kontynuacja po pushu Arc Maula (P3) to natywnie fala w stożku (7 m, około 34 stopni, plus 3 m dookoła), która trafia każdego wroga, gdy do niego dotrze. Wcześniej planer oceniał ją jak zwykły zamach (zasięg, cleave, trafienie w głowę) i doliczał łańcuch błyskawic, którego okrzyk natywnie nie uruchamia.
- Teraz planer liczy natywne cele w stożku, obrażenia w tors z natywnym spadkiem z odległością i czas dotarcia fali. Gdy geometria jest nieznana, wynik nie jest traktowany jako pewny.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - Kolejka archiwalna: DEV_34 specjalne ataki ogryńskiego młota 2h i Eviscera

- Ogryński młot 2h i Eviscerator (`chainsword_2h_p2_m1`, broń z logu R11) nie mają natywnej klasy specjała ani ładunków. SmartMelee czytał domyślne 0 ładunków jako pusty budżet, więc nigdy nie używał ich specjalnych ataków L/H.
- Teraz ten tor nie ma budżetu ani kosztu. Lekkie specjalne ataki młota liczone są jako zwykłe, bo natywnie takie są. Drugi windup specjalny (dostępny tylko z łańcucha) jest kontynuowany.
- Ciężki atak młota może być przytrzymany dłużej, żeby zebrać natywny bufor mocy zamachu (+0,1 mocy za stos, do +0,4). Planer porównuje to z czasem i zagrożeniem, w granicach natywnego okna przytrzymania.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - Kolejka archiwalna: DEV_33 eksplozja power mauli przy pierwszym trafieniu

- Natywnie aktywny specjał power mauli (ogryn P1, 2h M1, 2h M2) wybucha przy pierwszym trafieniu żywego wroga w zamachu, a z odpowiednim błogosławieństwem raz dodatkowo na opancerzonym celu. Wcześniej planer nie wliczał tej eksplozji, więc nie doceniał aktywacji specjała.
- Teraz planer liczy natywne obrażenia eksplozji (natywne promienie przedmiotu, profil bliski lub dalszy, moc 500) dla celu głównego i znanych celów w zasięgu z widocznością. Robi to raz na aktywację i tylko wtedy, gdy zamach trafia. Porównanie aktywacji ze zwykłym atakiem widzi tę wartość.
- Log: `SMARTMELEE IMPACT_BLAST_DEV33`. Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - Kolejka archiwalna: DEV_31 masa trafienia rozliczona, DEV_32 kontynuacja po pushu miecza mocy (Force Sword)

- DEV_31 (P2 combat sword): natywny modyfikator masy trafienia per pancerz jest już liczony w modelu ofiar zamachu z R11 7. Bez nowej zmiany kodu; stan zapisany w `IMPLEMENTATION_STATE.json`.
- DEV_32 (Force Sword P1): natywna kontynuacja po pushu to wyszukanie celu (0,15 s, cel pod celownikiem do 10 m) i rzut w ten cel na końcu akcji. Wcześniej planer nie umiał jej wycenić, a osiągalność sprawdzał zasięgiem zamachu, więc nigdy jej nie używał.
- Teraz planer liczy natywne obrażenia rzutu w jeden cel z momentem trafienia po wyszukaniu. Osiągalność sprawdza natywną geometrią celowania (zasięg, przód, tolerancja 0,7 / 0,2 m). Kontrola Peril i trzymanie LPM do rzutu (R11 8) zostają.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - DEV30: przełączenie Transonic i aktywacja power sworda blokują cios

- Natywnie przełączenie trybu Transonic (w obie strony) i aktywacja specjala power sworda P2 / 2h to prawdziwy blok z oknem perfekcyjnego bloku: 0,75 s (Transonic) i 0,6 s (power sword), przeciw atakom melee.
- Wcześniej SmartMelee odrzucał takie przełączenie właśnie wtedy, gdy cios atakującego wpadał w to okno, a całe przełączenie liczył jako utraconą ofensywę.
- Teraz, jeśli blokowalny cios tego samego atakującego trafia w okno bloku, przełączenie jest dozwolone, a pokryty czas nie jest liczony jako strata. Log: `SMARTMELEE MODE32 ... block_credit=true`.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - REV2 D: plan testów na żywo uzupełniony, przygotowanie specjala przed hordą rozstrzygnięte natywnie

- `validation/LIVE_TEST_PLAN.md`: nowe scenariusze 9v-9ac (piła, atak w uniku/ślizgu/skoku, przerwanie ataku elity, ataki online i skok hounda, walka grupowa, sprint i disablery, tarcze bossów, spójność raportów i płynność) z liniami logu do sprawdzenia.
- REV2 9 (horda): natywnie prawie każdy special wygasa po `active_duration` 3-5 s, czyli przed nadejściem hordy (zapowiedź około 7 s). Bezkosztowo utrzymać da się tylko `powermaul_2h_p1_m1`, a przełączniki trybów i tak decyduje bieżąca scena. Nowa ścieżka aktywacji bez celu nie została dodana (R11 15: horda ma niższy priorytet niż podstawowa walka). Szczegóły w `docs/COMBAT142.md`.

# offline-142 - R11 14: płynność, rozróżnienie przycięć silnika i kosztu modów

- Nowa linia `SMARTPERF_R11` (na koniec misji, wartości z całej sesji): liczba klatek, klatki dłuższe niż 37 ms oraz dla każdego moda liczba wywołań, łączny i maksymalny czas CPU w ramach wspólnego budżetu 3 ms. Te dane były już zbierane, ale nie trafiały do logu. Dużo długich klatek przy małych czasach modów oznacza przyczynę po stronie silnika, renderera, GC lub sieci.
- Sprawdzone w źródle: kosztowna analiza combo nie blokuje podstawowego ataku. Po wyczerpaniu budżetu planer bierze zwykły Light/Heavy klasy A. Obliczenia dodane w R11 4, 7, 8, 13 i R17 mają limity albo pamięć podręczną.
- Budżety bez zmian. Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R11 13: spójne liczniki raportów IO i pomiar bezczynności między akcjami

- `SMARTMELEE NATIVE_REPORT` rozbija raporty walki wręcz na składniki, które sumują się do `local_melee_damage`: auto (cel główny), auto (kolejne ofiary), ręczne, bez automatycznego zamachu w oknie 4 s, niejednoznaczne. Nic nowego nie jest przypisywane automatyce.
- Ręczny cios z natywnym startem trafia teraz także do `SMARTDAMAGE44 melee_manual` w Core. `DAMAGE_ATTRIBUTION_NEXT11` pokazuje dodatkowe ofiary i okno bez automatu, a jego powody sumują się do `unmatched`.
- Nowa linia `SMARTMELEE CHAIN_LATE_R11` (w ramach `PIPELINE_R3`) pokazuje, o ile zapis przejścia combo spóźnia się względem natywnego otwarcia okna. Do jednej klatki to limit gry, powyżej to czas stracony przez program.
- Potwierdzone w źródle: żaden atak nie czeka na raport IO. Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R11 9: weto obrony nie blokuje ataku, który natywnie przerywa atakującego

- Łańcuch z logu 05.27.10 rozpisany w `docs/COMBAT142.md` (R11 9): 66 planów -> 24 żądania -> 23 akceptacje -> 12 startów natywnych. Wejście nie ginie w warstwie natywnej (INPUT_SENT 12 = NATIVE_START 12), a straty wynikały z bramek naprawionych w R11 3 i R11 8.
- Weto `attack-would-break-defense` przepuszcza teraz atak, jeśli plan natywnie ogłusza lub zabija tego samego atakującego przed jego trafieniem (margines 0,10 s liczony od chwili commitu). Wyjątek: disablery zostają przy wecie. Licznik `interrupt_commits_r11`.
- Pozostałe bramki sprawdzone i zostawione, bo wynikają z natywnej mechaniki albo realnego ryzyka (blok bez łańcucha do ataku, okno F/G, krótkie rearmy, fallback podstawowego ataku przy budżecie).
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - Piła (saw_p1_m1): powłoka włączana i wyłączana automatycznie

- Natywnie ten sam przełącznik (0,85 s, łańcuch do ataku 0,875 s) włącza i wyłącza powłokę. ON daje profile AP i rending na celu (3 stosy na trafienie, maks. 15), OFF zwykłe profile i neurotoksynę. ON wygrywa na pancerzu (armored 0,75 zamiast 0,3), OFF na nieopancerzonych i berserkerach (Rager około +30%).
- Wcześniej aktywna piła nigdy się nie wyłączała. Teraz oba kierunki liczy jeden komparator: natywne obrażenia tej samej akcji w obu trybach na bieżącym celu plus narastający rending dla ON. Przełączenie tylko, gdy walka trwa co najmniej 2 trafienia i zysk opłaca koszt. Wspólna histereza (1,5 s / 0,4 s / 2 s), więc horda słabych wrogów nie przełącza.
- Log: `SMARTMELEE SAW_R17`. Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R11 7 cz. 2: obrót 360 najpierw do atakującego

- W tym samym progu zasięgu obrót 360 wybiera najpierw wroga, który już wyprowadza atak na gracza (świeży rekord natywny), zamiast bliższego bezczynnego. Zagrożenia natychmiastowe i fazy stabilnej kamery bez zmian.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R11 7: walka grupowa, natywne ofiary zamachu (cleave)

- Cele poboczne zamachu były wyceniane stożkiem (0,45) z mnożnikiem cleave/10. Teraz dla każdej akcji planer sprawdza natywną objętość zamachu (eksportowane klatki) dla węzłów ciała wroga. Ustawia ofiary w kolejności kontaktu i sumuje natywną masę trafienia aż do `max_hit_mass` albo przerwania przez pancerz lub rasę. Wróg w objętości, do którego zamach dociera, ma trafienie 1, pozostali 0.
- Bliscy wrogowie po bokach (63-90 stopni) mogą być celami pobocznymi, jeśli wolne miejsce nie jest zajęte przez wroga z przodu. Brak sztucznego minimalnego dystansu potwierdzony w ścieżce celowania melee.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R11 4 cz. 2: przerwanie ataku wroga trafionego jako drugi cel cięcia, diagnoza braku lekkiego

- Natywnie `target_index` to kolejność trafienia w zamachu, a ustawienia celu i lerp idą z tego indeksu. Zaliczenie przerwania ataku obejmuje teraz atakującego jako dowolny modelowany cel cięcia (1-3), z ostrożnym indeksem trafienia (ostatni modelowany slot, gdy nie jest celem głównym).
- `CHOICE_NEXT15` pokazuje `root=akcja@czas` i `light_geo`: windup po oknie 0,35 s, lekki poza zasięgiem albo lekki wymagający małego obrotu odrzucony, bo ciężki trafia od razu (`B-dropped`).
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R16: tarcze bossów (void shield) - co na tarczę, co po jej zejściu

- Natywnie każde trafienie w aktywną tarczę kapitana jest przycinane do 6-10% jej maksimum (Damnation 770, Auric 810). Nadwyżka przepada, a HP stoi. Rending nie działa na `void_shield`, a tarcza daje odporność na stagger.
- Po pęknięciu kapitan dostaje stagger na 4-7 s i może stracić tylko 20-30% max HP, zanim tarcza wróci. Krwawienie i łuk Cryptica omijają tarczę.
- SmartMelee: dla celu z tarczą planer używa pozostałej tarczy jako HP i natywnego limitu na trafienie (również ticki sticky). Dzięki temu na tarczę wybiera szybkie trafienia, a ciężkie zostawia na odsłonięcie. Kontrola przy odporności wynosi 0. Pęknięcie liczy się jako przerwanie ataku tylko u kapitanów.
- SmartAbilities: weto na krak, frag, rock, smite, pocisk, claw i dash na tarczę zostaje (natywnie uzasadnione). Wyjątek: granat ogniowy (ticki poniżej limitu, każdy restartuje regenerację tarczy). Chordclaw na gołe HP potwierdzony natywnie.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R11 4: realny TTK, przerwanie ataku wroga natywnym staggerem

- Natywnie węzeł `stagger` w drzewie zachowań miniona stoi przed `melee_combat`, a ataki melee nie mają `stagger_immune`. Stagger zadany przed klatką obrażeń anuluje więc atak wroga. Akcja wroga może zastąpić redukcję staggera rasy (Rager w ataku: 50).
- Silnik combo zapisuje pierwsze przewidywane trafienie w atakującego przed jego tti. Natywny stagger lub zabicie z marginesem 0,10 s daje ograniczony bonus: 1,05 (light), 1,08 (medium), 1,10 (heavy, explosion, zabicie). Sprawdzony brak staggera, gdy atak wroga trwa dalej, daje karę 0,88 / 0,92. Wybór light czy heavy wynika z realnego efektu, nie z nominalnych obrażeń czy szybkości.
- Projekcja korzysta z istniejącej deterministycznej `SmartBeastPolicy:impact` (bez RNG). Dodany opcjonalny argument nadpisania redukcji z akcji wroga. Online, gdy akcja nie jest znana, liczona jest najostrzejsza redukcja spośród ataków rasy.
- Log: pole `risk=` w `CHOICE_NEXT15`.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R11 3: lista celów melee aktualna podczas automatycznego uniku

- Natywny kierunek uniku podąża za widokiem, więc SmartAiming nie obraca kamery podczas automatycznego uniku. Dotąd zatrzymywał też czujnik melee, a lista celów (TTL 0,18 s, związana z bieżącą akcją) wygasała, więc trigger puszczał trzymany atak.
- Teraz w tym czasie tor melee działa tylko jako czujnik: skanuje i publikuje cele, a contact142, follow-through, rear counter, obrót 360 i asysta kamery są pominięte. Broń dystansowa bez zmian.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R11 3: brak czekania między atakami (unik, ślizg, skok nie przerywają ofensywy)

- Natywnie stany dodging, sliding, jumping i falling wywołują `update_weapon_actions`, a `ActionHandler._validate_action` nie sprawdza stanu postaci (tylko sprint, lunge, exploding). Trigger, executor, zapis wsadowy w Core i kontrola `sprint_ready_up_time` przyjmują teraz te stany. Wcześniej `not-normal-state` blokował nowy atak, a executor zwalniał trzymany atak (utrata ładowanego heavy przy uniku).
- Automatyczny unik nie jest już właścicielem wejścia ofensywy: combo i trzymany atak trwają przez unik (natywny `Dodge.check` nie ma bramki akcji broni poza lepkim zamachem z `disallow_dodging`, którego SmartDefense nie planuje). Żądanie ślizgu nadal jest właścicielem.
- Unik i skok gracza nie są już twardym przejęciem triggera. Na broni białej fizyczny unik nie resetuje epoki intencji ani planu combo; przez 0,12 s zastępuje tylko automatyczną obronę (unik, parry, push, rezerwacja bloku). Broń dystansowa bez zmian.
- Telemetria: `no-target-in-reach-r11` oddzielony od `off-fov-reacquisition-owner-Aiming`. `gate-no-native-envelope` w SMART360 to klatki kuszy (równe `reject_ranged`), nie bloker melee.
- Pozostała luka: podczas automatycznego uniku SmartAiming zamraża kamerę i sensor melee, więc długi unik może zwolnić ładowany heavy jako light.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R15: unik przerywa sprint mimo trzymanego klawisza, blokada ruchu w stronę disablera

- Polecenie użytkownika zapisane dosłownie (`ACTIVE_REQUIREMENTS.md`, R15).
- Natywnie: `Dodge.check` zwraca false podczas sprintu, a w stanie walking `Sprint.check` działa przed `Dodge.check`. Jedna klatka wejścia sprintu równego false daje `wanted_y=0`, czyli przejście sprinting -> walking.
- Zapis uniku w Core maskuje sprint także przy trzymanym klawiszu (wcześniej tylko bez niego) i maskuje sprint w klatce uniku. Trzymany W to natywne weto uniku do przodu, więc unik dostaje wymuszony kierunek w bok lub w tył (`write_force_r15`). Po uniku trzymany klawisz sprintu (tryb hold) wznawia sprint natywnie. Przełącznik wyłączony przez unik jest włączany z powrotem.
- Wymuszony kierunek uniku obowiązuje przy trzymanym sprincie oraz przy disablerach i zagrożeniach obszarowych. Wcześniejsza intencja dla mutanta i trappera była blokowana przez `manual-synthetic-conflict`.
- Ruch w stronę aktywnego hounda, mutanta lub trappera: gdy celuje w gracza albo przecina jego tor z tti <= 1,5 s, składowa ruchu w jego stronę jest usuwana w każdej klatce. Ruch w bok i w tył zostaje.
- Gałąź sprintu w arbitrażu znowu zleca unik (zmiana z R11 8 cofnięta, bo zapis uniku sam wychodzi ze sprintu).
- Liczniki: `dodge_sprint_exit_held_r15`, `dodge_force_axes_r15`, `dodge_axes_forced_r15`, `disabler_move_block_r15`, `sprint_toggle_restored_r15`.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R14: kontra z bloku i automatyczny push na hordę włączone

- Polecenie użytkownika „Włącz oba” zapisane dosłownie (`ACTIVE_REQUIREMENTS.md`, R14).
- Nowa jednorazowa migracja DMF (`_modpack_r11_counter_push_applied`) ustawia w SmartDefense `defense_counter_while_blocking=true` i `defense_auto_horde_push=true`. Działa po HOTFIX75, więc świeża instalacja też kończy z włączonymi opcjami. Późniejsze zmiany użytkownika zostają, bo znacznik zapisuje się raz. Log: `MODPACK R11 DMF one-time-settings-override changed=%d keys=2`.
- Domyślne wartości: `ModpackDefaults` (obie true), `SmartDefense_data` (kontra true), fallback `_opt` kontry true.
- Wszystkie natywne bramki zostają: kontra tylko z aktywnego bloku SmartDefense, jedna na impuls bloku, bezpieczeństwo push i stamina. Push na hordę wymaga 2 neutralizowalnych ciał w stożku, czasu przed trafieniem i korzystnej oceny bezpieczeństwa.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R11 8 (część 3): presja w hordzie, kontra online, sprint bez bezużytecznego uniku

- proximity_horde (25 odrzuceń): realne ataki online mają teraz czas z animacji (`anim-event-r11`), więc filtr dostaje tylko czyste impulsy heurystyczne. Impuls nadal nie zużywa uniku, gdy działa żywy blok na czas. Pod realną presją (trafienie w ostatniej sekundzie przy 2+ wrogach melee albo HP <= 0,30) i bez gotowego bloku unik jest dozwolony (`horde_pressure_dodge`).
- Kontry: `counter-attack=0` i `melee-push=0` wynikają z ustawień. Jednorazowa migracja HOTFIX75 ustawiła `defense_counter_while_blocking=false` i `defense_auto_horde_push=false`, a log nie ma linii `MELEE COUNTER PROFILE`. Ustawień nie zmieniam (decyzja użytkownika).
- Kod kontry: wymagał pewności „exact”, której online nigdy nie ma. Teraz akceptuje atak z replikowanej animacji (`anim-event-r11`). Follow-up kontry trzyma LPM od naciśnięcia push przez cały element czasu trwania. Osiągalność jest oceniana raz, przy wejściu w push, bez przełączania co klatkę (to natywnie przerywało push_follow_up).
- Powalenia 05:31:14, 05:31:53 i 05:32:14: ataki zwykłych wrogów były online niewidoczne albo miały tylko czas heurystyczny. Pokrywa to część 1 (start ataku z animacji, natywny czas obrażeń).
- Świadomy sprint: natywne `Dodge.check` zwraca false podczas sprintu, więc żądanie uniku tylko wygasało. Gałąź sprintu prosi o unik tylko wtedy, gdy natywny sprint nie trwa (`sprint_dodge_native_impossible_r11`).
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R11 8: Hound (natywny skok z animacji, push bez stożka), push_follow_up z trzymaniem LPM; R13

- Hound (log 05:31:06.562): blok na heurystycznym tti, wygasły dodge, powalenie. Klient online odczytuje teraz start skoku z `rpc_minion_anim_event` (`attack_leap_start` 0,667 s / `attack_leap_short` 0,8 s z żywych ustawień akcji). Obrona dostaje przewidywane tti: pozostały start + (dystans - 0,8 - 12 x pozostały start) / 21 (`anim-event-r11-hound-leap`), a nie heurystykę.
- Push na hounda: natywny `run()` skoku daje houndowi `chaos_hound_push` (moc 2000), gdy cel ma `has_pushed` w promieniu 5 m, bez sprawdzania kierunku. Dla potwierdzonego skoku `_hound_push_possible` nie wymaga już stożka push. Wystarczy, że damage_time pchnięcia wypada przed uderzeniem, a pchnięcie trwa jeszcze w chwili uderzenia.
- push_follow_up (log 05:31:42.515, potwierdzone wejście bez trafienia): natywny `push_follow_up` to element z czasem trwania (0,3 s chainsword, 0,25 s FGS), liczonym od wejścia push. Jedna klatka bez `action_one_hold` przerywa sekwencję na stałe. Executor trzymał LPM tylko przez jedną klatkę w chwili łańcucha. Teraz trzyma LPM w każdej klatce od startu pchnięcia, do czasu trwania plus bufor.
- FGS „force push ~10 m” (poradnik) to natywnie push -> push_follow_up -> `action_find_target` (zasięg 10 m, 0,15 s) -> automatyczny `action_fling_target`. Puszczenie LPM w find_target to stop_input (brak fling), więc trzymanie trwa aż do automatycznego fling.
- Pomiar: `ANIM_ATTACK_R11 ... hound_leaps= hound_leap_ended=`. Tabela: `docs/COMBAT142.md`, sekcja R11 8.
- R13 zapisane dosłownie: poradnik jest tylko wejściem, każdą regułę rozstrzyga natywne źródło. Reguła EK z R12 3 sprawdzona liczbami natywnymi (LMB 60-180 vs łańcuch 1-2 + interwał 8).
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R12 3: reguły poradnika Havoc 40 (Psyker melee) sprawdzone natywnie i wdrożone

- Peril: na żywo wykrywane bufory, których wartość rośnie z Peril: Warp Rider, Unstable Power na mieczu (on_equip, aktywne także z laską), One with the Warp i Kinetic Deflection. Gdy działa Warp Rider lub Unstable Power, quell kończy się w paśmie ok. 0,80-0,90 (`keep_high_goal_r12`), a następny płatny atak zostaje poniżej 0,94, czyli poniżej limitu 0,97 Kinetic Deflection.
- Electrokinetic: na pojedynczą elitę lub speciala (bez tarczy, nie szybki disabler, nie atakujący z bliska) system używa LMB jako głównego narzędzia do zabijania. Łańcuch zostaje dla grup, szybkich celów, tarcz i bliskiego ataku.
- Disrupt Destiny („hit blue things”): wróg oznaczony natywnym outline `psyker_marked_target` dostaje +10 priorytetu celowania i wygrywa remis 0,6 m w podglądzie frontowego celu melee.
- Force Greatsword: warp slice middle/high (atak 450/850, zasięg 30 m) jest dozwolony na jedną potwierdzoną elitę, speciala, disablera lub bossa. Low wymaga nadal 2+ celów.
- Zestawienie wszystkich reguł poradnika ze statusem: `docs/COMBAT142.md`, sekcja R12 3.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R12 2: strategia staffów Psykera według natywnych mechanik (Inferno DoT, Voidstrike pancerz)

- Inferno: nowa natywna projekcja DoT warp_fire z bieżących stacków (tick 0,75 s, moc smoothstep(stacks/31)*500, czas 8 s plus zanik jednego stacka na tick; jedno natywne `DamageCalculation` na rasę/pancerz przy mocy 500, skalowanie liniowe). Jeśli bieżące stacki zabiją cel w ciągu 4 s (`DOT_LETHAL`), kolejne stacki i strumień na nim są marnowane: inkumbent ustępuje (kara -1,0, chyba że atakuje teraz lub jest disablerem), strategia przesuwa się z focus na spread, pojedynczy cel nie dostaje płatnego strumienia.
- Inferno: talent `psyker_spread_warpfire_on_kill` (dzieli do 4 stacków przy śmierci) - inkumbent poniżej 4 stacków dostaje +0,25 przed przełączeniem spread.
- Voidstrike: LMB zadaje 0,1 vs carapace i 0,6 vs resistant, ładowany strzał 0,75 / 1,0 z cleave 10 i ignore_shield. Pojedynczy cel z breakpointem LMB 3+ strzały dostaje ładowany strzał (wcześniej weto `pierce_low_value`) z pełniejszym ładowaniem (+0,20).
- Naprawa: `_armor_type` odrzucał strefę nil, choć natywne `Armor.armor_type` ją przyjmuje. Prognozy obrażeń burst i strumienia Inferno, tick podpalenia flamera i pancerz śrutu zwracały przez to zawsze nil.
- Pomiar: `SOULBLAZE_SUMMARY ... dot_projected_r12= dot_lethal_r12= spread_switches=`. Opis strategii per laska: `docs/COMBAT142.md` sekcja R12.
- R12 3: poradnik Havoc 40 niedostępny (Cloudflare JavaScript challenge dla sesji); porównanie wymaga tekstu poradnika.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R12: wymagania dopisane do planu; rozpoczęty zamach prowadzony także przy dużym ruchu myszy

- `validation/ACTIVE_REQUIREMENTS.md`: nowa sekcja R12 (dosłownie): follow-through przy dużych ruchach, analiza staffów Psykera, poradnik Havoc 40. `NEXT_ACTION.md` włącza R12 do kolejności R11.
- SmartAiming `contact142` (rozpoczęty natywny zamach, automatyczny i ręczny): zdecydowany ruch myszy nie wyłącza już prowadzenia. Oznacza, że gracz steruje: przez okno `user_release_ms` zamach wybiera wroga najbliższego NOWEMU kierunkowi widoku w zasięgu bieżącej akcji i w skonfigurowanym stożku (sortowanie po kącie, ten sam limit 4 promieni) i doprowadza cios do kontaktu. Do końca tego zamachu zostaje przy wybranym przez gracza wrogu. Pusty nowy widok = brak korekty. Świadome wyłączenie: ustawienie melee aim.
- `_melee_volume_yaw98` dla rozpoczętego zamachu nie ustępuje ruchowi myszy (o celu decyduje wywołujący). `_melee_follow_through98` przy zdecydowanym ruchu zwalnia stary punkt i oddaje klatkę zwykłym ścieżkom celowania, zamiast blokować kamerę.
- Combo: przepinanie celu w trakcie windup (`existing.target19 = replacement`) już istniało; bez zmian.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R11 8: obrona online widzi start zwykłego ataku wręcz (zdarzenie animacji + natywny czas)

- Przyczyna (log 05:32:14, HP 0,345 -> 0,065 bez zagrożenia i bloku): klient online nie ma drzewa zachowań minionów, a zwykły atak hordy był widoczny tylko przez impuls zbliżenia (raz na podejście). Kolejne zamachy przylegającego wroga były niewidoczne.
- Serwer wysyła każdy start animacji ataku jako indeks zdarzenia (`MinionAnimationExtension.anim_event` -> `rpc_minion_anim_event`). Core (`SmartCombatRuntimeHooks`) obserwuje ten RPC i tłumaczy indeks na nazwę przez tabelę `anim_db` moda enemies_improved (tylko odczyt, zbudowana tym samym natywnym `Unit.animation_event`).
- Nazwa liczy się tylko wtedy, gdy żywe `BreedActions` gry mają ją w akcji ataku z natywnym czasem (`attack_sweep_damage_timings` dla typu sweep, inaczej `attack_anim_damage_timings`). Podpowiedź niesie akcję natywną i czas trafienia (minus jedna droga sieci). Stagger, stun, blocked i śmierć tego wroga kasują podpowiedź.
- Skan zagrożeń: akcja z podpowiedzi (gdy klient nie zna akcji), TTI = natywny czas trafienia minus upływ, źródło `anim-event-r11`, pewność `predicted`, zegar main. Dalej działają istniejące reguły zasięgu, celu, bloku, pushu i uniku. Bez Hound, Trapper, Mutant, Poxburster, snajper, miotacz, granatnik, potwory i Daemonhost.
- Brak enemies_improved lub brak nazwy = dotychczasowe zachowanie. Licznik w logu: `SMARTDEFENSE ANIM_ATTACK_R11`.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R11 5/6: atak w podejściu sprintem, rozpoczęty zamach prowadzony mimo małego ruchu myszy

- Core (`SmartCombatManualOverrides`): trzymany klawisz sprintu nie jest już twardym nadpisaniem wyzwalacza melee (osobny znacznik `sprint_r11`). Dalej działa istniejący sprint preflight wyzwalacza: atak tylko na sprawdzony cel w natywnym zasięgu wybranego ciosu i ograniczone w czasie wyjście ze sprintu (deadline, epoka, właściciel). Fizyczny sprint nie kasuje już tego wyjścia; obrona przy sprincie bez zmian.
- `SmartCombatMeleeContracts`: `smartmelee_request_sprint_exit_next6` bez weta na trzymany sprint; w trakcie zweryfikowanego wyjścia kanał `sprinting` przy trybie hold-to-sprint jest zwalniany (natywny `Sprint.sprint_input` czyta `hold_to_sprint` przed `sprinting`). Naciśnięcie przełącznika (toggle) dalej jest wetem.
- SmartAiming: nowy `_melee_decisive_move_r11`. Po natywnym starcie zamachu (ścieżki `contact142` i `_melee_follow_through98`) prowadzenie do kontaktu ustępuje tylko zdecydowanemu ruchowi (szybkość >= 150 st/s albo >= 60 st/s przeciw korekcji), który zwalnia kamerę na okno `user_release_ms`. Mały ruch myszy (dawniej 0,20 st na klatkę i stare okno `_release_until` 180 ms) nie marnuje już ataku. Przed startem i przy celowaniu przed atakiem zasady bez zmian.
- Weto sprintu w `_melee_aim19` i follow-through tylko przy natywnym sprincie bez trwającego wyjścia melee; trzymany klawisz po wyjściu ze sprintu lub po starcie ciosu nie blokuje prowadzenia.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R11: SmartAbilities - błąd `Archetype ability "nil"` usunięty u źródła

- Przyczyna (kod gry 1.14.3): natywna tabela `ability_templates` ma `__index`, który rzuca `ferror` przy każdym brakującym kluczu. Abilities oparte na przedmiocie (`inventory_item_name`: Siostra - koraliki, sztandar, dron, strzykawka, bicz, święty granat; dron Arbites; granaty i skrzynki innych klas) nie mają pola `ability_template`, więc odczyt `AbilityTemplates24[native.ability_template]` w `sprint_conflict_r8` przerywał cały skan F/G (43 błędy w logu, scans=0, F/G=0).
- `ability_template_r11(name)` czyta przez `rawget` (brak = nil, bez wyjątku) we wszystkich czterech miejscach w `SmartAbilitiesActionCoordinator.lua`. Dla abilities z przedmiotem konflikt ze sprintem liczony jest dalej z akcji szablonu broni przedmiotu (`WT[d.weapon]`), bez wyłączania F/G.
- Core (`SmartCombatAbilityCompatibility`) już używał bezpiecznego odczytu.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - R11 etap 1: krótkie dokumenty startowe, pełne wymagania na żądanie

- `AGENTS.md` (ok. 5 KB): wspólne stałe zasady Claude Code i Codex, w tym oszczędna praca z kontekstem, logami i `native_source/`, zakaz testów bez polecenia, commit i push. Poprzednia wersja: `docs/history/AGENTS_TO_2026-12-18.md`.
- `validation/WORK_STATE.md` i `validation/NEXT_ACTION.md` po ok. 2,5 KB: stan, otwarte problemy, kolejność i miejsce kontynuacji. Dawny pełny stan: `docs/history/WORK_STATE_REV2_2026-12-17.md`.
- Nowy `validation/ACTIVE_REQUIREMENTS.md`: dosłownie polecenie R11, R10, poprawki R1-R9 i pełny tekst REV2 (bez skracania). Odwołania "REV2 n.m" wskazują sekcję D.
- Bez zmian w kodzie modów.

# offline-142 - R10: strzelnica Psykhanium jak zwykła misja, obrona ignoruje uśpionych wrogów

- `tg_shooting_range` / `shooting_range` usunięte z `NON_COMBAT_MISSIONS` i z izolowanego toru treningowego. Strzelnica przechodzi pełną ścieżką walki (melee, obrona, abilities, konsumpcja, aiming) tak jak normalna misja. Samouczek `training_grounds` zostaje poza walką z dotychczasowym torem ręcznego push.
- Nowy helper `mod._sd_native_dormant_r10(unit)`: natywny blackboard percepcji (`aggro_state` passive / alerted = wróg niezaangażowany, ten sam test co natywny buff znakowania Arbites). W strzelnicy gra wyłącza percepcję, więc manekin zostaje passive, dopóki strzelnica go nie aktywuje jako aggroed. Brak blackboardu (klient online) = nieznane = aktywny, więc zwykłe misje online bez zmian.
- Skan zagrożeń Core: uśpiony wróg nie daje zagrożenia (dodge, blok, push, 360), licznik `dormant_defense_suppressed_r10`. Ofensywa dalej widzi go jako cel.
- Metryki misji broni (`real_mission`) dalej pomijają strzelnicę (higiena raportów).
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - MELEE02-CROWBAR-MODE: tryb łomu uzgodniony, naprawiony tryb Transonic

- Łom (crowbar): wszystkie 5 punktów listy już są w kodzie (warunkowe gałęzie natywne wg rzutowanej flagi, porównanie obu kierunków od faktycznej akcji przełączenia, histereza `stance18`, ACK tylko po natywnej zmianie flagi tej samej akcji). Bez nowej luki.
- Transonic (para miecz / nóż): `decision_plan` nadpisywał żywy tryb slotu flagą do wyceny obrażeń (false). Przez to każde automatyczne przejście Dueller -> Slayer było odrzucane przy wysyłce jako `native-mode-changed`. Wariant do wyceny jest teraz osobnym polem (`scoring_special_active_m02`), a `runtime_special_active` trzyma żywy slot.
- Tryb Transonic czytany z natywnej flagi slotu (true = Dueller, false = Slayer, nieznana = brak automatycznego przełączenia), a nie z nazw w grafie (graf zawiera obie ścieżki, więc broń w Wield mogła wyglądać na Dueller).
- Alternatywne kombinacje liczone przejściem grafu z natywnymi warunkami slotu (13 strażników z 1.14.3, pierwsza ważna alternatywa) od faktycznej akcji przełączenia i jej jawnych ciosów, zamiast zgadywania po sufiksie `_special`. Ogólny przełącznik (`default_start`) działa w obie strony.
- ACK trybu: wymagany natywny start, ta sama instancja akcji (start, kontekst, `special_active_at_start`) i zmiana flagi względem stanu przed. Sama zmiana grafu nie jest już ACK dla żadnego natywnego przełącznika.
- Piła (saw): dwukierunkowe porównanie powłoki (toksyna vs kruchość, profile AP, koszt 0,85 / 1,3 s) jeszcze nie zrobione.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - MELEE02 punkt 6: debuff specjala miecza P2 (rending) w wycenie

- Kod gry 1.14.3: miecz energetyczny P2 (wszystkie trzy warianty) ma założony proc `combatsword_p2_weapon_special_debuff`. Trafienie specjalem (`light_combatsword_p2_special`, `weapon_special = true`) nakłada na trafionego wroga `rending_debuff_medium`: +0,1 do `rending_multiplier` na 5 s, maksymalnie 1 stos z tego procu.
- Rending nie jest zwykłym mnożnikiem: działa tylko na pancerz (armored, super_armor, resistant, berserker), zależy od modyfikatora pancerza konkretnego późniejszego ciosu, ma limit sumy i osobną gałąź "overdamage". Dlatego późniejszy cios w tego wroga jest liczony natywnym `DamageCalculation` dwa razy: z kopią statystyk celu z dodanym stosem i bez niej (tułów i głowa, brana mniejsza proporcja).
- Bez kredytu dla samego trafienia specjalem, dla wroga, który już ma ten stos, i dla celu bez pancerza. Najwyżej 8 takich przeliczeń na decyzję i tylko w ramach wspólnego budżetu planera. `debuff_credit_m02` liczy tylko faktyczne wzmocnienia.
- Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - MELEE02 punkt 6: debuff specjala kilofa w wycenie

- Kod gry 1.14.3: kilof Ogryna ma założony proc `ogryn_pick_axe_weapon_special_debuff`. Każde trafienie specjalem (profil z `weapon_special`: M1 `ogryn_pickaxe_blunt`, M2 / M3 `special_pull`) nakłada na trafionego wroga stos `increase_damage_taken`: +0,1 do `damage_taken_modifier` na 5 s, maksymalnie 1 stos z tego procu (przy limicie tylko odświeża czas).
- `DamageCalculation` dodaje ten modyfikator do sumy addytywnej (`damage_taken + melee_damage_taken - 1`), więc kolejne trafienia rosną o (D + 0,1) / D. Silnik melee mnoży teraz o tyle późniejsze przewidywane trafienia w tego samego wroga w czasie trwania debuffa. Wartości pochodzą z `BuffTemplates` i z bieżących buffów celu.
- Bez kredytu dla samego trafienia specjalem (proc działa po nim), bez kredytu, gdy cel już ma ten stos, i bez podwójnego liczenia z innymi modyfikatorami.
- Diagnostyka: `CHOICE_NEXT15 debuff_credit_m02`. Debuff miecza P2 (`rending_debuff_medium`, zależny od pancerza) nie jest wyceniany. Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - MELEE02: bezpośrednie ataki specjalne w porównaniu z L/H

- Silnik decyzji melee (`SmartMeleeDecisionEngine`) porównywał tylko lekki, ciężki i push follow-up. Ataki specjalne, które natywnie są zwykłym zamachem z obrażeniami (jab noża, uppercut ostrza Ogryna / miecza P2 / łopaty M1, uderzenia maczugi P2, specjal kilofa), nigdy nie trafiały do dokładnego porównania obrażeń i czasu.
- Teraz trafiają, ale tylko z dowodem planera: rzeczywisty `kind=sweep`, natywna klasa `direct` i zachowanie `direct`. Blok / parowanie, przełączniki trybu, windupy specjala, rzuty, akcje użytkowe, ścieżka shock maula, `use_charge`, nieznane klasy, zaangażowany tor specjala oraz `suppress_special` / `force_normal_attack` pozostają poza silnikiem.
- Korzeń z bezczynności: gdy żadna akcja nie trwa, natywny walidator przyjmuje `special_action`, a handler rozwiązuje go na zamach z obrażeniami, silnik dostaje ten atak jako pierwszy ruch (ostrze Ogryna nie ma linku specjala w `action_wield`). Podczas dobywania broni legalny jest tylko natywny łańcuch.
- Na korzeniu: dokładna admisja natywna specjala i ta sama objętość trafienia na wybranym celu (klasa A, a B tylko gdy cel nie ma żadnego ruchu A); bez szerszego zasięgu i bez drugiego selektora celu. Specjal łańcuchowany z zamachu ma tę samą podłogę końca okna obrażeń co L/H.
- Wykonanie bez nowego właściciela: istniejące `special_input`, `note_special_injected` i `direct_post146`; plan oznacza specjal jako `direct`. Diagnostyka: `CHOICE_NEXT15 special_m02 / special_score / special_ttk`, `SMARTMELEE SPECIAL plan ... source=engine-m02`.
- Częściowo: efekt trafienia kilofa (+0,1 `damage_taken` na 5 s) nie jest jeszcze wyceniany. Tylko źródło, nic nie jest potwierdzone w grze.

# offline-142 - DEV27 R01-CONTACT: przegląd pozycji 6, 11, 14, 18, 20, 21, 25, 26, 28, 29

- Przegląd kodu, bez zmian w Lua. Ofensywny kontakt to pole `scope49` w istniejącym rekordzie żądania (bez drugiego właściciela). Obrona zachowuje swoją bramkę TTI / Poxburster, ofensywa ma `_sd_contact_safe49`. Trasa trzymana jest ponownie oceniana podczas HOLD, prawdziwa obrona ma pierwszeństwo, a dane z SmartAiming są tylko do odczytu. Deskryptor Gauntleta zgadza się z grą (wciśnięcie, dwustopniowe wykonanie w 2,8 s, chain 0,5 s, bez LPM). Przewidywany kontakt nigdy nie jest dowodem trafienia.
- Pozycje 6, 25, 26, 28 i 29 nie były wcześniej w ogóle śledzone. 6, 26 i 28 są spełnione; 25 i 29 zależą od powiązania C01 / receipt z pozycji 22 (potrzebny log z gry).
- Częściowe: 1, 10 (stagger / kontrola niewyceniane), 12, 22, 24, 25, 27, 29. DEV27 21/29 (tylko źródło). Nic nie jest potwierdzone w grze.

# offline-142 - DEV27 R01-CONTACT pozycje 5 i 7: dane porównania i jeden właściciel wejścia

- Przegląd kodu, bez zmian w Lua. Pozycja 5: porównanie używa bieżącej wyceny zwykłego strzału (ten sam cel, najlepsza osiągalna strefa) i obrażeń z własnego profilu akcji kontaktu przy pancerzu trafionej strefy, w natywnym oknie startu, obrażeń i powrotu do strzału. Kontrola (stagger) nie jest zamieniana na obrażenia; gdy ktoś atakuje gracza, kontakt przejmuje obronne pchnięcie. Pchnięcie Flamera zostaje tylko-obrona, latarka nie jest trasą, pchnięcia Laspistola nie są oferowane.
- Pozycja 7: SmartAiming tylko dostarcza cel, wycenę, geometrię i trasy natywne; żaden kod SmartAiming / SmartMelee nie wciska Extra dla kontaktu z broni dystansowej. Jedynym właścicielem wejścia jest writer specjala w Core.
- DEV27 13/29 (tylko źródło). Nic nie jest potwierdzone w grze.

# offline-142 - DEV27 R01-CONTACT pozycja 4: kontrakty kontaktu dla każdego wariantu broni

- Wszystkie 29 kontraktów `per_mark_native_contracts` ma decyzję (`IMPLEMENTATION_STATE.json` `partial_source.per_mark27`): 14 wariantów w porównaniu bezpośrednim (Autogun P2 / P3, Bolter, Bolt pistol, Galvanic, Heavy stubber), 13 tylko-obrona, bo ich zwykły strzał nie ma wyceny na strzał (Arc rifle, Flamer, Lasgun P2, Ripper, Thumper, Shotgun P2 - kontrakt: nie wybierać, gdy nieznane), 2 Laspistol bez zmian.
- Filtr tras bezpośrednich nie używa już nazw akcji (`action_bash_start`, `action_bash`, `action_bash_heavy`). Rozpoznaje trasę po natywnej strukturze: bezpośrednie wciśnięcie Extra, którego startem jest sam zamach, albo windup na przytrzymaniu, którego natywna gałąź puszczenia (lekka lub czasowa ciężka) kończy się zamachem. Dla obecnych szablonów to ten sam zbiór tras.
- Korekta: pchnięcie Flamera i Meltaguna (`weapon_special_push`) rani (atak wewnętrzny 30 / zewnętrzny 10), a nie jest czystą kontrolą. Zostają tylko-obrona, bo zwykły strzał (strumień ognia / ładowana wiązka) nie ma wyceny.
- DEV27 11/29 (tylko źródło). Nic nie jest potwierdzone w grze.

# offline-142 - DEV27 R01-CONTACT pozycja 3: kontakt bez obejść i bez detonacji Poxburstera

- Przegląd kodu: jedyna ofensywna ścieżka kontaktu (`_sd_contact_offer49` -> `_sd_request_contact49`) używa wspólnego żądania specjala Core (jeden właściciel wejścia: request / HOLD / release) i admisji Defense `_sd_contact_safe49`, sprawdzanej ponownie przy zapisie i podczas HOLD. Natywny timing i admisja pochodzą z `_ranged_special_timing25` / `native_admission146`. Zaangażowany twardy disabler i cel-disabler blokują kontakt (bez zmian).
- Brakowało jednego warunku: kod gry 1.14.3 (`BtChaosPoxwalkerExplodeAction`) przy zabiciu Poxburstera profilem obrażeń odpala pełny wybuch `poxwalker_bomber` (promień do 6 m, bliski 3 m, rani graczy). Zasięg kontaktu zawsze jest w tym promieniu.
- Nowe `_sd_contact_burster_risk27`: brak ofensywnego kontaktu na Poxburstera; brak specjala Gauntleta, gdy żywy Poxburster jest w natywnym zasięgu wybuchu pięści (największy promień razy modyfikatory promienia, plus promień broadphase) i jednocześnie w promieniu własnego wybuchu od gracza. Brak danych natywnych przy obecnym Poxbursterze = odmowa. Obronne pchnięcie Poxburstera bez zmian.
- Nowa linia `SMARTCONTACT_BURSTER27`. DEV27 10/29 (tylko źródło). Nic nie jest potwierdzone w grze.

# offline-142 - DEV27 R01-CONTACT pozycja 1: wybuch uderzenia specjalnego Gauntleta w porównaniu

- Porównanie "zwykły pocisk Gauntleta vs uderzenie specjalne" nie wyceniało warunkowego wybuchu uderzenia, więc pięść przegrywała z serią strzałów nawet tam, gdzie natywnie kończy cel szybciej.
- Kod gry 1.14.3: `action_execute_special` (`melee_explosive`) wybucha tylko, gdy zamach zostaje przerwany na trafionym celu i w magazynku jest amunicja; wybuch następuje 0,3 s później w punkcie 2,25 m przed kamerą. Bliski profil obrażeń działa, gdy środek masy celu jest w promieniu bliskim.
- Teraz bliski wybuch jest doliczany z wagą 0,5 (ta sama reguła co warunkowy efekt w SmartAiming), tylko przy przerwanym zamachu, amunicji i środku masy celu w minimalnym promieniu (1 m). Obrażenia liczone natywnym profilem `close_special_gauntlet_demolitions` (moc 500, charge 1, pancerz dla eksplozji). Dalszy wybuch, osłony i inne cele nadal bez wyceny.
- Nowa linia `SMARTCONTACT_BLAST27`. Pozycja 1 pozostaje częściowa. Nic nie jest potwierdzone w grze.

# offline-142 - R9 (audyt całej rodziny Smart), część 3: warunki skilli i okno F/G przy broni dystansowej

- Każde twarde weto w `SmartAbilitiesPolicy.candidate` sprawdzone z kodem gry 1.14.3. Zostały tylko: natywne limity (ładunki, Faith, przedmiot, okno akcji, Peril), realne ryzyko (szarża przy HP <= 25% w grupę, aktywna tarcza bossa), ustawienie użytkownika "Zachowaj ostatni granat / minę poza sytuacją kryzysową" oraz reguły wartości (ostatni ładunek Chordclaw nie na grupę zwykłych wrogów poniżej 6 bez elity - i tak się natywnie odnawia).
- Luka z części 1: okno dla F/G (R9) zatrzymywało tylko SmartMelee. Automatyczny ogień trzymał broń dystansową w akcji, więc strzykawka / bicz itd. dalej dostawały odmowę `ability-weapon-action-incompatible144`. Teraz SmartAiming wstrzymuje nowe syntetyczne strzały na czas świeżego okna (max 0,8 s). Fizyczny LPM gracza nie jest ruszany. Nowa linia `SMARTWINDOW_R9 AIM`.
- Hooki ponownie zeskanowane po porządkach: bez zmian względem audytu R8. Nic nie jest potwierdzone w grze.

# offline-142 - R9 (audyt całej rodziny Smart), część 2: integracja InformationOverload i martwy kod

- Integracja IO -> Smart sprawdzona od początku do końca. Pomiary IO (zdrowie przed i po trafieniu) trafiają do Core `smart_damage44` (log: io=9713, unknown=0) i realnie zasilają decyzje: obrażenia przychodzące (natychmiastowy skan, Burster), uczenie obrony na wynikach ataków, korelację raportów melee, kalibrację strzałów (balistyka SmartAiming), raporty psa i broni. IO czyta prognozy Core - wszystkie używane metody istnieją.
- Poprawka: subskrypcja uczenia obrony w SmartSupport była zapisana na właściciela "SmartDefense" na szynie (jedna funkcja na właściciela i temat), więc każda przyszła subskrypcja SmartDefense po cichu by ją zastąpiła. Teraz ma własnego właściciela.
- Usunięty martwy kod, wyłącznie tam, gdzie nie ma żadnego wywołania w żadnym modzie ani w istniejących harnessach: nieużywany łańcuch automatycznego strojenia w SmartGraphics (290 linii), duplikaty funkcji już wklejonych w miejscach użycia (tarcza bossa, Claw, ratunek z Beast of Nurgle, ranking Daemonhosta, bramka startu awaryjnego), niepodłączone wrappery między modami, 17 nieużywanych funkcji w środowisku shared i 11 nieużywanych importów. Razem ok. 800 linii.
- Zostały: funkcje statusu (API konsoli), metody mostu Core, punkty powiązane z wymaganiami oraz funkcje wywoływane przez istniejące harnessy. Poza właścicielem subskrypcji zachowanie bez zmian. Nic nie jest potwierdzone w grze.

# offline-142 - R9 (audyt całej rodziny Smart), część 1: definicje F/G i okno dla zdolności w walce wręcz

- Wszystkie 62 identyfikatory zdolności w SmartAbilities istnieją w natywnym `PlayerAbilities` 1.14.3. Pozostałe natywne F/G (Cryptic discharge, precision stance, rozkazy servo-skulla, gwizdek Arbites) obsługują celowo SmartPetCommander i SmartDefense.
- Wada koordynacji: zajęta broń (każda akcja poza idle, blokiem, celowaniem i zoomem) kończyła skan F/G (`weapon-busy`) albo odrzucała zdolność przed jej oceną (`ability-weapon-action-incompatible144`, strzykawka 462 razy). SmartMelee ustępował dopiero istniejącej transakcji, więc ciągły łańcuch ataków zagłodził F/G.
- Teraz zdolność zablokowana tylko przez akcję broni jest wyceniana. Jeśli jest warta użycia teraz, SmartAbilities prosi o okno na 0,8 s (skan co 0,06 s). SmartMelee nie zaczyna wtedy nowego łańcucha ataków (`ability-window-r9`), a obrona działa bez zmian. Nieudane okno daje tej zdolności 2 s przerwy. Nowa linia `SMARTWINDOW_R9`.
- Ochrona przeładowania i fizyczne LPM / PPM (`MANUAL_OWNER`) zostają: to natywne przerwanie akcji i świadoma kontrola gracza. Nic nie jest potwierdzone w grze.

# offline-142 - DEV27 R01-CONTACT pozycja 22: HOLD trzymany do prawdziwego przerwania

- Przytrzymany zamach (kolba Autoguna P3, Gauntlet) był anulowany natywną zmianą broni, gdy opcjonalnemu porównaniu kontaktu zabrakło budżetu planera (1,5 ms). Odroczone porównanie zwracało to samo `nil` co "brak oferty".
- Teraz odroczenie jest oznaczone, a Core podtrzymuje natywne HOLD w tej klatce: bez zwolnienia i bez anulowania. Porównanie, które się wykonało i nie znalazło oferty, nadal anuluje jak wcześniej.
- Liczniki zakończenia trasy przytrzymanej rozróżniają kolbę i Gauntlet (wcześniej P3 liczył się jako Gauntlet). Nowa linia `SMARTCONTACT_HOLD27`. Nic nie jest potwierdzone w grze.
- Nowe polecenie użytkownika (R9) zapisane w `validation/NEXT_ACTION.md`: pełny audyt całej rodziny Smart jako jednego moda.

# offline-142 - R8: audyt blokerów F/G (sprint)

- W obu logach z 2026-12-17 najczęstszą odmową SmartAbilities jest `manual-input` (363 / 444), a bicz i dron kończą się jako `manual-takeover` (31 / 12). Lista klawiszy ręcznych zawierała "sprint" i "sprinting" (oraz nienatywny "sprint_pressed"), więc przytrzymany sprint blokował każde F/G i przejmował każde już wysłane.
- Kod gry 1.14.3: większość aktywacji jest dozwolona w sprincie (`allowed_during_sprint`), a `normal_state` już przyjmował stan "sprinting". Teraz sprint odkłada (`PHYSICAL_SPRINT_OWNER`) lub przejmuje tylko aktywację, która natywnie kończy sprint (`abort_sprint`, rodzaj z `ActionHandlerSettings.abort_sprint`, szarża / dash przez `character_state_change`). Nieznany szablon zachowuje dawne weto.
- Bicz, dron, sztandar i modlitwa Siostry natywnie przerywają sprint, więc nadal czekają na puszczenie sprintu. Krzyk, niewidzialność, strzykawka i podobne już nie.
- Nowa linia `SMARTMANUAL_R8` podaje fizyczny klawisz stojący za każdą odmową i przejęciem. Pozostałe bramki sprawdzone bez zmian (opis w `validation/WORK_STATE.md`). Nic nie jest potwierdzone w grze.

# offline-142 - R8: audyt hooków całej rodziny Smart

- DMF trzyma jeden hook na mod i funkcję, niezależnie od typu: ponowna rejestracja tego samego typu zastępuje poprzednią, a innego typu jest odrzucana. Sprawdzone wszystkie rejestracje Smart* według faktycznej tożsamości DMF oraz linie `Hooking` z obu logów z 2026-12-17.
- SmartSupport: obserwator `ActionHandler.start_action` (potwierdzenie rozłożenia skrzynki, użycia stimma i użycia zdolności) nigdy się nie rejestrował, bo przy ładowaniu klasa jeszcze nie istniała. Teraz rejestracja po nazwie klasy (DMF ją odracza) przez multiplekser Core, wspólnie z rozliczeniem aktywacji SmartAbilities na tej samej funkcji.
- Multiplekser Core: jeden hook DMF na klasę i metodę, z wrapperami i obserwatorami w kolejności rejestracji.
- SmartPetCommander: dwa hooki `StatsManager.record_private` - drugi zastępował pierwszy (dowód kill dla doktryny Arbites). Teraz oba działają przez wspólny łańcuch.
- SmartAiming: beczki wybuchowe są natywnymi komponentami (`Components`), nie klasami, więc hook po nazwie czekał całą sesję i żadna beczka nie trafiała do celowania. Teraz hook na tabeli komponentu albo przez `hook_require`. Nic nie jest potwierdzone w grze.

# offline-142 - DEV27 R01-CONTACT pozycja 12: lejek uderzenia kolbą Boltera i Bolt pistola w logu

- Ścieżka bezpośredniego uderzenia (Bolter, Bolt pistol `action_push`) prześledzona w kodzie od oferty do potwierdzenia: oferta, żądanie, zapis wejścia w Core, natywny start `ActionSweep` w nowym kontekście akcji, potwierdzenie (`sweep_receipt143`) z kontaktem, końcem okna obrażeń, zakończeniem akcji i stanem magazynka. Hooki `ActionSweep` pod tożsamością Core nie mają duplikatów, które DMF by po cichu zastąpił.
- Liczniki tego lejka były zbierane, ale nigdy nie trafiały do logu. Nowa linia `SMARTCONTACT_FUNNEL27`: oferta, przytrzymanie, wysłane wejście, natywny start, start potwierdzenia, start niezaobserwowany oraz oferty według broni. Wysłane wejście niczego nie potwierdza. Nic nie jest potwierdzone w grze.

# offline-142 - R7: Strzykawka obraca kamerę na rannego lub powalonego sojusznika

- Strzykawka w grze trafia tylko sojusznika, w którego celuje kamera (natywny precyzyjny wybór celu: 0,5-3 m bez lunge, 1-21 m z lunge). Teraz, gdy nikt nie jest pod celownikiem, wybierany jest najlepszy widoczny sojusznik w tym zasięgu: powalony pod dowolnym kątem (Strzykawka go podnosi), z mniej niż połową zdrowia do 120 stopni, inaczej do 60 stopni. Po dobyciu strzykawki kamera obraca się na jego tułów i kończy dokładnym wycelowaniem, potem LPM. Ruch myszy gracza, inny właściciel kamery, utrata widoczności albo limit czasu przerywają obrót. Widok nie jest potem przywracany.
- Naprawiona niespójność: przy LPM Strzykawka wymagała jeszcze zdrowia sojusznika poniżej 65%, choć od R5 jest proponowana do 80% (w walce) i 95% (pełna Wiara). Po dobyciu strzykawki taki sojusznik był odrzucany. Teraz próg to 95%, jak w regule.
- Bicz zostawia Wiarę na Strzykawkę także dla sojusznika, na którego można się obrócić. Nowa linia `SMARTSYRINGE_R7` (wycelowania, powody przerwania obrotu, opłacone użycia bicza i drona). Opis ustawienia EN/PL zaktualizowany. Nic nie jest potwierdzone w grze.

# offline-142 - R6: kolizja hooków DMF, spóźniony blok, licznik obrotu 360 w melee

- Integracja IO dla strzałów automatu: w logu `hitscan_calls=0` przy 105 automatycznych strzałach. Przyczyna: SmartAbilities i SmartMelee działają pod tożsamością DMF SmartCombatCore, a DMF trzyma jeden hook na mod, funkcję i typ. Hook `_shoot` z rozliczenia Weterana i pocisków (instalowany z opóźnieniem) zastępował obserwator strzału IO. Tak samo jeden z dwóch hooków `DefaultPlayerOrientation.pre_update` (widok F/G i widok noży Shivs) ginął. Nowy multiplekser `mod._smart_hook_mux146` w SmartCombatCore rejestruje jeden hook DMF na funkcję i wywołuje wszystkich właścicieli po kolei.
- Blok w melee (PPM): przy zagrożeniu oznaczonym jako "za późno" (38 z 92 okien w misji) obrona nie robiła nic, a przy hordzie unik też był wstrzymany. W grze blok działa od pierwszej klatki akcji (`ActionBlock.start`), a czasy heurystyczne są ostrożne, więc teraz, jeśli łańcuch gry pozwala zablokować od razu i nie wykonano uniku, blok startuje mimo prognozy. Nowa linia `SMARTBLOCK_R6`. Okno uzbrojenia bloku dla zagrożeń z dokładnym lub przewidywanym czasem ma tylko 45-55 ms, stąd tak wiele "za późno".
- Melee 360: nowa linia `SMART360_R6` liczy, dlaczego wspólny obrót na cel poza kamerą się wstrzymał (sprint, obrona, inny właściciel wejścia, fizyczny przycisk, ruch myszy, brak wroga w zasięgu). W logu SmartMelee odmówił 1931 klatek "cel poza kamerą", a asystent kamery zadziałał w 15 klatkach - następny log wskaże właściwą bramkę.
- Dron Siostry: spadek Wiary po wysłanym wejściu liczy się jako opłacone użycie (jak bicz), więc niepotwierdzona transakcja nie wyzwala szybkiego ponowienia.
- Sprawdzone, bez zmian: przytrzymanie LPM bez zwolnienia nie zawiesza broni (natywny ciężki atak kończy się sam po 0.35 s), Strzykawka czekała na Wiarę i na natywną zgodę akcji broni (prawdziwe limity). Nic nie jest potwierdzone w grze.

# offline-142 - R5: bicz bez sztucznych reguł, Strzykawka, dociąganie strzału, najlepszy punkt celu, przegląd zdolności

- Bicz: decyzja z wartości wyliczonej z mechaniki gry (20 Wiary, stagger ignorujący odporność i dłuższy x1.5, porażenie 2 s, siła maleje z odległością). Każdy wróg w stożku ma wagę: elita lub specjal więcej, atakujący gracza więcej; wróg nadal porażony biczem liczy się słabo, bo gra nie nakłada porażenia ponownie. Usunięte: licznik 6 s i reguła "tylko grupa". Przy pełnej Wierze próg jest niższy (regeneracja się marnuje), przy zagrożeniu też.
- Strzykawka (75 Wiary, 100 złotego zdrowia dla sojusznika): używana przy połowie zdrowia sojusznika, przy niższym zdrowiu w walce albo przy pełnej Wierze. Bicz nie zjada Wiary potrzebnej na Strzykawkę, gdy ranny sojusznik jest pod celownikiem. Strzykawka w grze celuje precyzyjnie w sojusznika pod celownikiem - automatyczny obrót na sojusznika jest następnym krokiem.
- Celowanie: przed automatycznym strzałem (z biodra i z ADS, poza ogniem ciągłym, śrutem, strumieniem i pociskami) celownik jest najpierw dociągany do wybranej strefy, najwyżej 0.30 s, potem strzał pada. Nowa linia `SMARTPULL_R5`.
- Celowanie: po przechwyceniu celu najlepszy punkt (np. głowa) jest szukany w obrębie sylwetki tego celu, a nie tylko w FOV - koniec ze strzałami w nogę, bo głowa była poza krawędzią FOV.
- Przegląd zdolności wszystkich klas: dron Siostry i pole stymulantów Brokera nie wymagają już sojusznika obok (gra buffuje też właściciela). Pozostałe reguły sprawdzone, opis w `docs/COMBAT142.md`. Nic nie jest potwierdzone w grze.

# offline-142 - DEV27 R01-CONTACT: przegląd kandydatów kontaktu i profili ciężkich

- Każdy kandydat kontaktu z `docs/special_routes143.csv` ma porównanie bezpośrednie, ofertę Gauntleta, trasę Staffa, powód tylko-obrona (dopisany Shotgun P2: raniące uderzenie, ale śrutowy zwykły strzał) albo jest czystym natywnym pchnięciem (Flamer, Meltagun, Laspistol). Wartość kontaktu czyta własny natywny profil akcji (ciężkie uderzenie i specjal Bolt pistola nie są wyprowadzane z lekkiego). Bez zmian w kodzie, DEV27 9/29.

# offline-142 - R4: poprawki po logu z gry 2026-12-17

- Strzał automatyczny: zwłoki (jednostka w ragdollu) przed żywym celem nie blokują już strzału; natywny HitScan przepuszcza przez nie pocisk bez zużycia masy trafienia (sojusznicy byli już przepuszczani). Nowa linia `SMARTAIM PASS_THROUGH_R4`.
- Bicz Siostry: tylko na grupę (3+ wrogów w natywnym stożku lub 2+ z bliskim zagrożeniem / priorytetem / niebezpieczeństwem) albo na priorytetowy cel, którego nie smagano w ostatnich 6 s. Jeden zwykły wróg nie wystarcza, ten sam Hound nie dostaje bicza trzy razy pod rząd.
- Bicz: spadek Wiary po wysłanym wejściu liczy się jako zapłacone użycie (natywnie koszt jest pobierany na starcie zamachu). Wcześniej każda transakcja kończyła się jako niepotwierdzona i szybki ponów smagał ten sam cel znowu.
- Melee 360: profil Własny (Custom) może obracać się poza stożek jak Semi Rage i Rage (wcześniej tylko te dwa); Legit zostaje w stożku. Opisy EN/PL zaktualizowane.
- IO: integracja działa (raporty IO, obrażenia, przypisanie automatycznego melee). Przypisanie strzałów automatu do IO było zerowe; nowa linia `SMARTHIT13_STAGES_R4` pokaże, na którym etapie strzał hitscan ginie. Nic nie jest potwierdzone w grze.

# offline-142 - DEV27 R01-CONTACT: uderzenie Boltera i Bolt pistola w porównaniu kontaktu

- Bolter (p1 m1/m2) i Bolt pistol (p1 m1/m2) dołączają do istniejącego porównania "zwykły strzał z biodra vs natywne uderzenie" (te same bramki co rewolwer, Galvanic i dual-autopistole: dopuszczony start, profil uderzenia, powrót do strzału, ten sam cel). Porównanie działa tylko, gdy eksplozja pocisku nie może się uzbroić w zasięgu kontaktu (natywnie od 5 m razy mnożnik z talentów), bo zwykły strzał nie wycenia tej eksplozji. Phosphor pozostaje poza porównaniem (podpalenie zwykłego strzału nie jest wyceniane). Whip dual-autopistoli i uderzenie Galvanic sprawdzone z 1.14.3, latarka Galvanic nie jest trasą kontaktu. Nic nie jest potwierdzone w grze.

# offline-142 - DEV27 R01-CONTACT: natywne pchnięcie broni dystansowej (Flamer)

- Geometria pchnięcia z broni dystansowej (Flamer i każda broń z natywnym `push`) odpowiada natywnemu PushAttack: cel w kącie wewnętrznym lub zewnętrznym (każdy z własnym modyfikatorem), a przy słabym pchnięciu (stamina poniżej kosztu) bez sprawdzania kąta. Wcześniej cel poza kątem zewnętrznym był odrzucany, choć gra by go trafiła. Pchnięcie nie jest wyceniane jako obrażenia ani oferowane jako atak ofensywny. Nowa linia `SMARTPUSH_BRANCH27`. Trasy Staffów i Lasguna P2 sprawdzone z 1.14.3 - bez zmian. Nic nie jest potwierdzone w grze.

# offline-142 - P1 Horde Awareness: wspólny kontekst hordy

- SmartCombatCore odczytuje natywne zapowiedzi hordy (pre-stinger i stinger z HordePacing, host i klient) i udostępnia fazy: zapowiedź, zbliżanie, obecność, koniec, wygaśnięcie. Nowa linia `SMARTHORDE_REV2` na koniec misji. SmartAbilities używa kontekstu tylko do rozstrzygania remisów między zdolnościami grupowymi, które już mają bieżący powód; nic nie jest blokowane ani odkładane. Nic nie jest potwierdzone w grze.

# offline-142 - REV2 Siostra: Banner bez wymogu sojusznika

- Na polecenie użytkownika prace idą dalej bez logu z gry. Banner Siostry może być użyty przy dużej lokalnej presji także bez sojusznika w pobliżu, bo natywny bonus wytrzymałości obejmuje właściciela. Pozostałe zdolności Siostry przejrzane bez zmian. Nic nie jest potwierdzone w grze.

# offline-142 - REV2 scenariusze następnego testu w grze

- Na początku `validation/LIVE_TEST_PLAN.md` dodano listę scenariuszy REV2 10/10.1 z oczekiwanym zachowaniem i liniami logu do odczytu. Nic nie jest potwierdzone w grze. P1 Horde Awareness czeka na potwierdzenie P0 w grze (REV2 9, 11.6).

# offline-142 - REV2 F/G nie są już głodzone przez budżet opcjonalny

- Zwykła prognoza F/G była liczona wyłącznie w opcjonalnym, wspólnym budżecie 3 ms i pod obciążeniem nie dochodziła do skutku (log REV2: 0 propozycji F/G przy tysiącach odmów budżetu). Jeżeli budżet odmawia przez 0,5 s, prognoza wykonuje się raz poza nim, z własnym limitem 1,5 ms; częściowy wynik jest odrzucany. Limity budżetu bez zmian. Bez testów i weryfikacji w grze.
- Ten sam ogranicznik dla wyboru celu rozkazu psa (SmartPetCommander). Porównanie kontaktu rękawicy pozostaje opcjonalne, bo zwykły strzał jest zawsze dostępny.

# offline-142 - REV2 przegląd speciali i dokumentacja obszarów

- Automatyczne wyłączanie speciala dotyczy tylko maula z trybem łuku; aktywne speciale innych broni nie są ponownie naciskane, przełączanie trybów tylko przez wybraną krawędź. `docs/COMBAT142.md` zawiera tabelę zmian REV2 według obszarów. Pozostałe punkty P0 wymagają nowego logu z gry.

# offline-142 - REV2 speciale melee: powody odmowy w podsumowaniu misji

- Nowa linia `SMARTMELEE SPECIAL_REFUSAL_REV2` na koniec misji: najczęstsze powody, dla których zaplanowany special melee nie został uruchomiony (wcześniej nigdzie nie raportowane). Wyłączanie trybu łuku maula sprawdzone: tylko po okresie spokoju, bez oscylacji. Bez zmian w decyzjach, bez testów.

# offline-142 - REV2 melee: powody odrzuceń w podsumowaniu misji

- Nowa linia `SMARTMELEE TRIGGER_DENY_REV2` na koniec misji: 10 najczęstszych powodów, dla których automatyczny atak wręcz nie zadziałał, oraz powody braku planu. Wcześniej dostępne tylko komendą konsoli. Bez zmian w decyzjach. Kolejne poprawki melee wymagają nowego logu z gry.

# offline-142 - REV2 przegląd celowania (P0-E)

- Bez zmian w kodzie: ranking strzelców już daje rangę prewencyjną bez dowodu strzału; ograniczenia pola widzenia i obrotu 360 wynikają z ustawień użytkownika; `counter_shots=0` to telemetria nieużywanej trasy spustu. Wiersze audytu w `docs/COMBAT142.md`. Następny krok: melee (P0-C).

# offline-142 - REV2 obrona przy broni dystansowej

- Brak bloku przy broni dystansowej to ograniczenie natywne (żaden szablon dystansowy 1.14.3 nie ma akcji bloku); licznik pozostaje, ścieżka przechodzi do pchnięcia i uniku. Bez automatycznej zmiany broni (REV2 6.1).
- Dostępny unik nie blokuje już natywnego pchnięcia bronią dystansową przy zwykłej hordzie i Houndzie atakującym gracza. Elity, bossy i pełne przeładowanie bez zmian. Bez testów i weryfikacji w grze.
- Przegląd P0-D zamknięty: Mutant odrzucany jako nielokalny i odrzucanie uniku przy hordzie pokrywa już `486fa97`. Wiersze audytu w `docs/COMBAT142.md`. Następny krok: celowanie (P0-E).

# offline-142 - REV2 pomiar InformationOverload zamknięty

- Istniejące podsumowania misji obejmują wszystkie kategorie z 8.1. Zamiast dublującego wiersza `docs/COMBAT142.md` zawiera mapę linii logu dla każdej kategorii. Następny krok: osłona przy broni dystansowej.

# offline-142 - REV2 pomiar InformationOverload, część 2a

- Raporty trafień ranged na kliencie (wysyłane przez serwer przez RPC) łączą się z ostatnim dokładnym lokalnym trafieniem tego samego celu i profilu (do 1,5 s) i otrzymują identyfikator strzału z osobnym oznaczeniem pochodzenia. Ścieżka hosta bez zmian. Bez zmian w strzelaniu i decyzjach. Liczniki w podsumowaniu `SMARTDAMAGE44`. Bez testów i weryfikacji w grze.

# offline-142 - zasada regularnego commit i push

- `AGENTS.md` i `validation/NEXT_ACTION.md`: commit i push na `offline-142` po każdej większej, logicznie zakończonej zmianie, bez czekania na koniec planu i bez każdorazowej zgody użytkownika. Obowiązuje Claude Code i Codex.

# offline-142 - REV2 pomiar InformationOverload, część 1

- Raporty obrażeń melee na kliencie przychodzą z serwera przez RPC, poza synchronicznym zakresem kontaktu, więc wszystkie pozostawały nieprzypisane. Teraz łączą się z ostatnim dokładnym lokalnym kontaktem (ten sam cel, profil i epoka, do 1,5 s) z osobnym oznaczeniem pochodzenia. Niejednoznaczne przypadki pozostają nieznane. Bez zmian w decyzjach walki i w InformationOverload.
- Podsumowania misji `SMARTDAMAGE44` i `SMARTMELEE REPORT_SCOPE143` pokazują trafienia automatu z RPC klienta i ręczne. Pierwszy wiersz audytu blockerów w `docs/COMBAT142.md`. Bez testów i weryfikacji w grze. Ta sama luka dotyczy raportów ranged na kliencie: następny krok.

# offline-142 - REV2 i organizacja repozytorium

- `38c265c` do `de39294`: poprawki P0 AUTONOMOUS COMBAT RECOVERY REV2 (Crowbar, F/G Dauntless, zamachy, sieci i Mutant, sprint, pchnięcie i Poxburster, celowanie, chainsword). Lista: `validation/WORK_STATE.md`. Brak potwierdzenia w grze. Pierwszy kolejny krok: pomiar InformationOverload (korelacja melee automatu i podsumowanie per misja).
- Wspólne instrukcje agentów w `AGENTS.md` (`CLAUDE.md` importuje je). Aktualne polecenie w `validation/NEXT_ACTION.md`, stan prac w `validation/WORK_STATE.md`. Wcześniejsze instrukcje, stan i raporty OFF137-141 w `docs/history/`. Pełna treść polecenia REV2 dosłownie w `validation/NEXT_ACTION.md` wraz z uzupełnieniami. `native_source/` wyłączone z domyślnych wyszukiwań (`.ignore`). Bez zmian w kodzie produkcyjnym, testach i źródłach natywnych.

# offline-142 - źródła 1.14.3 i walka

- `00396dd4` aktualizuje drzewo Darktide i manifest źródeł.
- `5278713d` do `741ee673` poprawiają ocenę przebicia i pancerza, ochronę trwającej aktywacji, utrzymanie celu zamachu oraz wybór przeciwnika z przodu.
- `11fe5983`, `f3b358ca` i `59118f6e` uruchamiają Banner, Buff Drone, Whip i Syringe przez wyposażone F/G i wspólną pulę Faith.
- `54fa8885`, `4b816556` i `b1be60c3` poprawiają odczyt rzeczywistych strzałów, obsługę Melty i obserwację pocisku Brokera.
- `aa39aa88`, `98acd213` i `8da65adf` sprawdzają trasy speciali, rozszerzają ciężkie zwolnienia i rozdzielają czas pchnięcia, bloku oraz zamachu.
- `180d8e09`, `ef22976c` i `f93d14b9` dodają porównanie uderzenia z ogniem z biodra, w tym serie P3, oraz obserwację kontaktu i końca akcji.
- [Wyniki offline i ograniczenia](COMBAT142.md). Bez zmian w BetterInventory i SmartRecoil. Brak potwierdzenia w grze po poprawkach.

# offline-142 po imporcie OFF142

- GitHub przechowuje pełny import w `aeffb684`, a tagi `archive/…` zachowują sześć poprzednich gałęzi. Gałąź `main` pozostała bez zmian.
- SmartAbilities i SmartPetCommander uwzględniają tempo odnowienia, stan puli i dostępne cele. Gwizdek działa domyślnie przy braku zapisanego ustawienia.
- SmartDefense i SmartCombatCore odkładają zwykłą reakcję na hordę, jeżeli istnieje kolejna legalna okazja do obrony. Zatwierdzony unik zachowuje kierunek już przed wysłaniem wejścia.
- SmartMelee sprawdza aktualny stan speciala i koszty, obsługuje pojedynczy start wyładowania maula oraz chroni ładowanie naboju specjalnego. Planer uwzględnia zegary akcji, koszt przytrzymania i zakończenie poprzedniego zamachu.
- SmartAiming weryfikuje zagrożenie przy ADS. Ręczne i automatyczne zamachy korzystają z odczytu fazy i pozostałego toru ruchu.
- [Katalogi i wyniki weryfikacji](COMBAT142.md) obejmują źródła 1.14.2. Brakuje potwierdzenia w grze. Kod BetterInventory pozostał zgodny z importem.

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
