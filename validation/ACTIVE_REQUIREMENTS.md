# ACTIVE REQUIREMENTS - offline-142 (read on demand)

Binding requirement text for the current work. The start documents (`AGENTS.md`, `validation/WORK_STATE.md`, `validation/NEXT_ACTION.md`) only point here. Read only the section the current task needs, with its dependencies. Newer sections take precedence where they conflict; nothing is withdrawn unless a newer section says so. Further binding sources: `validation/requirements_b18/` (50 requirements, 60 batches, 63 units, deferred penances) and `docs/COMBAT142.md`.

- R21. 2026-12-19 - mouse movement is never an action blocker (verbatim). Referenced as "R21".
- R20. 2026-12-19 - log c624baaa: full autonomy, grenades and melee still fail (plasma dodge, approach, next to an enemy, horde) (verbatim). Referenced as "R20".
- R19. 2026-12-19 - melee: attack while closing in, no long wait next to an enemy; automatic weapon switching deferred (verbatim). Referenced as "R19".
- R18. 2026-12-19 - log 2026-12-19 follow-up: melee, mouse look never a blocker, terrain, budget, sword defense, attack as defense, BetterInventory masteries (verbatim). Referenced as "R18".
- R16. 2026-12-18 - attacks and abilities against boss shields, then continue R11 4 and later items without a log (verbatim). Referenced as "R16".
- R15. 2026-12-18 - sprint never blocks a needed dodge; movement into disablers blocked (verbatim). Referenced as "R15".
- R14. 2026-12-18 - enable block counter and horde push (verbatim). Referenced as "R14".
- R13. 2026-12-18 - native source over guides (verbatim). Referenced as "R13".
- R12. 2026-12-18 - follow-through on large mouse moves, Psyker staff strategies, Havoc 40 Psyker guide (amends R11, verbatim). Referenced as "R12 n".
- A. 2026-12-18 - P0 AUTONOMOUS COMBAT RECOVERY & CONTEXT ECONOMY (R11), verbatim. Referenced as "R11 n.m".
- B. 2026-12-18 - Psykhanium shooting range like a normal mission (R10).
- C. Amendments of 2026-12-17 (R1-R9), newest first. "Section 2" inside them means section D.
- D. REV2 original command of 2026-12-17, verbatim. Referenced as "REV2 n.m".

## R21. 2026-12-19 - mouse movement never blocks an action (verbatim)

```text
Ruch myszki nigdy nie ma być blokerem akcji
```

Scope: every Smart family action (melee, ranged trigger, F/G, shivs, pet). Mouse movement may end camera steering (manual control wins) but never cancels, vetoes or delays an action; the action continues or re-selects from the player's view.

## R20. 2026-12-19 - log c624baaa: autonomy, grenades, melee (verbatim)

The log path is shortened (private upload path); the text is verbatim.

```text
@"/root/.claude/uploads/.../c624baaa-console-2026-12-19-10.54.50-....log" Pełna autonomia, granaty, melee dalej zawodzi
Nie dodguje strzału centralnego plasmy
Nie atakuje melee jak dobiegam
Granatem nie rzucił
Nie atakuje melee jak stoje przy przeciwniku
Po środku chordy nie wie jak się zachować
Jest ciut lepiej ale dalej tragedia
```

## R19. 2026-12-19 - melee approach attack and wait next to an enemy (verbatim)

Triki z autonomiczna zmiana broni np podczas braku amunicji i przeładowania jeśli jest mniej niż 50 procent animacji skończone w celu zablokowania ciosu dodamy jak uznam że melee jest perfekcyjne. Póki co czekamy na logi czy coś jeszcze w melee jest do poprawienia? Nawet nie robi ataku podczas dochodzenia do przeciwnika to widać w poprzednim logu a na atak czasem czeka tak długo przy przeciwnika ze mnie zaatakuje raz albo kilka razy

Note: automatic weapon switching (to melee when out of ammo, or during a reload under 50% to block) is deferred by the user until melee is judged perfect; do not implement it before that.

## R18. 2026-12-19 - log 2026-12-19 follow-up (verbatim)

A melee i błędy są poprawione?
Planer melee dziala jak mam wyciągnięte ranged?
Co z terenem i budżetem?
Ruch myszy nie powinien być blokersem, co najwyżej szukać najlepszej okazji w nowej pozycji
Na pewno przejrzałeś cały kod i zrobiłeś poprawki?
Defense i blokowania mieczem
Atak najlepszą obroną jeśli nie stracimy hp
Sprawdź raz jeszcze.
I dodawania masterek w better inventory

Note: the last line is an explicit user command naming BetterInventory, so the BetterInventory freeze is lifted for the mastery-adding path only.

## R16. 2026-12-18 - boss shields, then continue without a log (verbatim)

Sent after R11 4 part 1 (native stagger interrupt credit).

I jeszcze ataki w tarcze bossów sprawdź, np shock maul, chainswordy, ogólnie wszystkie bronie i abilities. Blitzy też. Kiedy warto coś użyć na tarcze a kiedy jak zejdzie. Np chordclaw warto użyć na raw hp. Po tym kontynuuj bez loga następne paczki czyli r11 4 i kolejne

## R15. 2026-12-18 - sprint and dodge, movement into disablers (verbatim)

The user quoted the R11 8 sprint note and answered:

Świadomy sprint: w grze unik podczas sprintu jest niemożliwy, więc automatyczne żądanie uniku tylko wygasało. Teraz unik jest zlecany tylko wtedy, gdy sprint faktycznie nie trwa. Blok, push i reakcje na groźne specjale działają jak dotąd. - ma przerywać sprint w celu uniku. A następnie pozwalać na ponowną aktywację, nawet jeśli cały czas trzymam klawisz sprintu. Moje trzymanie sprintu nie powinno być blokerem. Ponadto jeśli mój sprint będzie przyczyna wejścia w disablera, w sensie w stan disabled, net trap, hound na mnie skoczy jak dalej będę iśc w tym kierunku, lub charger, to chwilowo zablokuj movement w tą stronę i daj unik jeśli trzeba. Poza tym Dalej R11 3

## R14. 2026-12-18 - enable block counter and horde push (verbatim)

Answer to the question whether to enable by default the smart block counter (`defense_counter_while_blocking`) and the automatic horde push (`defense_auto_horde_push`), both set off by the HOTFIX75 one-time migration.

Włącz oba

## R13. 2026-12-18 - native source over guides (verbatim)

Sent by the user during R11 item 8, after R12 3 was applied.

Poradnik jest poradnikiem, ale my mamy wiedzę o source code i musimy mieć najlepsze możliwe rozwiązanie

## R12. 2026-12-18 - amendment to the current plan (verbatim)

Supplied by the user on 2026-12-18 during R11 stage 2. It does not replace earlier commands.

Uzupełnij aktualny plan o poniższe wymagania. Nie zastępują one dotychczasowych poleceń.

### 1. Melee Attack Follow-Through – R11.6

Prowadzenie rozpoczętego ataku w SmartAimingMeleeAssist.lua nie może ograniczać się wyłącznie do drobnych ruchów myszy.

Ma działać również przy większych ruchach, podobnie jak SmartAiming podczas strzelania.

Jeżeli użytkownik przesunie celownik w innym kierunku, a dostępny jest odpowiedni przeciwnik w zasięgu aktualnej akcji, system powinien płynnie dostosować celowanie, doprowadzić rozpoczęty atak do kontaktu i kontynuować bieżące combo.

Nie resetuj combo, nie przerywaj ofensywy i nie wprowadzaj dodatkowego oczekiwania wyłącznie z powodu ruchu myszy lub zmiany celu. Zachowaj możliwość świadomego wyłączenia automatyki.

### 2. Kompleksowa analiza staffów Psykera

Przeanalizuj dotychczasową implementację staffów przygotowaną przez juniora. Uwzględnij wszystkie rodziny, Mk, profile ataków, akcje podstawowe, ładowane, częściowo ładowane i ciągłe.

Sprawdź, czy obecna logika rzeczywiście wybiera najskuteczniejszą strategię dla każdej broni.

Przykładowo dla Inferno ustal, kiedy korzystniejsze jest kontynuowanie ataku na tym samym przeciwniku, a kiedy rozprowadzanie podpalenia na kolejnych przeciwników i wykorzystanie obrażeń okresowych.

Uwzględnij rzeczywisty TTK, obrażenia grupowe, kumulowanie efektów, stagger, czas ładowania, Peril, pancerz, priorytety celów oraz synergie talentów.

Nie ograniczaj analizy do Inferno. Każdy staff powinien otrzymać strategię odpowiadającą jego rzeczywistym natywnym mechanikom, zamiast stosowania jednej uniwersalnej polityki.

Wykorzystuj InformationOverload jako główne źródło oceny rzeczywistych rezultatów.

### 3. Analiza zaawansowanej rozgrywki Psykerem

Przeanalizuj poradnik:

https://darktide.gameslantern.com/builds/a0a667cd-4d49-4f68-8cf8-2f1ee57eab29/in-depth-havoc-40-melee-psyker-guide-2-builds

Wyciągnij z niego praktyczne zasady skutecznej walki Psykerem na Havoc 40, w szczególności dotyczące combo, talentów, synergii, zarządzania Peril, priorytetów przeciwników, ofensywy i obrony.

Porównaj te zasady z aktualną implementacją SmartTide. Wykorzystaj wartościowe rozwiązania do poprawienia istniejącej logiki, po sprawdzeniu ich zgodności z natywnymi mechanikami gry.

Nie ograniczaj się do dwóch buildów opisanych w poradniku i nie wprowadzaj zależności od konkretnego buildu.

### Zasady wykonania

Włącz powyższe wymagania do aktualnego planu i wykonaj potrzebne poprawki funkcjonalne. Nie rozpoczynaj projektu od nowa.

Zachowaj oszczędne wykorzystanie tokenów i kontekstu, native source READ ONLY / ON DEMAND, ochronę BetterInventory oraz zakaz testów, walidacji i kompilacji.

Po każdej większej logicznej zmianie wykonuj commit i push zgodnie z obowiązującymi zasadami repozytorium.

## A. 2026-12-18 - P0 AUTONOMOUS COMBAT RECOVERY & CONTEXT ECONOMY (R11)

Supplied by the user on 2026-12-18. It supersedes earlier amendments about context economy (in C: "repository organization for alternating Claude Code / Codex work" and "regular commit and push", where they conflict) and the user's live-problem report of 2026-12-18 quoted after it. Everything else in B-D stays binding.

SMARTTIDE – P0 AUTONOMOUS COMBAT RECOVERY & CONTEXT ECONOMY
Kontynuuj aktualny plan projektu na gałęzi `offline-142`.
Niniejsze polecenie zastępuje wcześniejsze uzupełnienia dotyczące oszczędzania kontekstu oraz problemów stwierdzonych podczas rozgrywki 18.12.2026.
Wszystkie dotychczasowe wymagania REV2, późniejsze ustalenia, 60 paczek implementacyjnych i 63 jednostki pracy pozostają obowiązujące.
Najważniejszym celem jest rzeczywista skuteczność, szybkość, inteligencja i płynność działania całej rodziny Smart.

ETAP 1 – OGRANICZENIE ZUŻYCIA TOKENÓW I KONTEKSTU
Przygotuj repozytorium do oszczędnej, naprzemiennej pracy Claude Code i Codex.
Obecnie AGENTS.md, WORK_STATE.md i NEXT_ACTION.md zajmują łącznie około 132 KB. Ich pełne odczytywanie podczas każdej sesji niepotrzebnie zużywa kontekst.

1.1. Organizacja dokumentacji
Uporządkuj dokumentację:

* `AGENTS.md` – wyłącznie krótkie, stałe, wspólne zasady pracy. Docelowo około 3–5 KB.
* `CLAUDE.md` – import `@AGENTS.md`, bez powielania instrukcji.
* `validation/WORK_STATE.md` – aktualny stan, ukończone etapy, otwarte problemy i dokładne miejsce kontynuacji. Docelowo około 2–4 KB.
* `validation/NEXT_ACTION.md` – aktualne zadanie, priorytety, kolejność prac i odwołania do właściwych sekcji wymagań. Docelowo około 2–4 KB.
* Pełne wymagania REV2 oraz wszystkie późniejsze obowiązujące uzupełnienia przenieś do osobnego dokumentu aktywnych wymagań, dostępnego na żądanie.
* Dokumentację historyczną przechowuj w `docs/history/`.

Podane rozmiary są orientacyjne, nie stanowią podstawy do usuwania wymagań.
Nie skracaj merytorycznie pełnych wymagań. Nie usuwaj istniejących ustaleń ani nie oznaczaj aktywnych wymagań jako historycznych.
Nie powielaj tych samych informacji w kilku dokumentach.
Zachowaj pierwotny plan implementacyjny, wszystkie jednostki pracy, wymagania i historię.

1.2. Oszczędna praca agentów
Zapisz w AGENTS.md wspólne zasady obowiązujące Claude Code i Codex:

* Przy rozpoczynaniu sesji odczytuj wyłącznie krótkie AGENTS.md, WORK_STATE.md i NEXT_ACTION.md.
* Szczegółowe wymagania odczytuj w zakresie aktualnego zadania, uwzględniając ich zależności.
* Nie analizuj ponownie całego repozytorium.
* Nie odczytuj ponownie całej historii projektu.
* Nie powtarzaj wykonanych wcześniej analiz, jeżeli ich wyniki pozostają aktualne.
* Używaj ukierunkowanego wyszukiwania nazw funkcji, klas, symboli i konkretnych zakresów linii.
* Nie wczytuj wielokrotnie całych dużych plików Lua.
* Korzystaj z istniejących katalogów mechanik, dokumentacji i historii commitów.
* Analizuj różnice względem poprzedniego stanu zamiast ponownie analizować wszystkie komponenty.
* Nie twórz rozbudowanych raportów po każdej zmianie.
* Nie powtarzaj w odpowiedziach pełnej treści wymagań.
* Zapisuj istotne ustalenia w repozytorium, aby kolejny agent nie musiał ich ponownie odkrywać.
* Nie utrzymuj kilku niezależnych planów implementacyjnych.

Duże logi analizuj lokalnie poprzez filtrowanie, agregację liczników i wyciąganie istotnych zdarzeń wraz z numerami linii.
Nie wczytuj wielokrotnie pełnych logów do kontekstu. Zachowuj możliwość odczytania dowolnego potrzebnego fragmentu i nie pomijaj istotnych zdarzeń.
Nie publikuj surowych prywatnych logów w repozytorium.
Oszczędzanie kontekstu nie może powodować pomijania obowiązujących wymagań ani niezbędnych zależności kodu.

1.3. Native Source – READ ONLY / ON DEMAND
Zachowaj pełny katalog `native_source/` w repozytorium.

* Nie analizuj wszystkich natywnych źródeł podczas rozpoczynania sesji.
* Nie indeksuj ponownie całego katalogu.
* Domyślnie wykluczaj native_source z ogólnego wyszukiwania.
* Sięgaj do konkretnych natywnych funkcji, szablonów, klas i ich zależności wyłącznie wtedy, kiedy jest to potrzebne.
* Jeżeli rzeczywista mechanika gry nie jest znana, obowiązkowo sprawdź ją w natywnych źródłach zamiast zgadywać.
* Uwzględniaj zgodność wersji źródeł z wersją gry.
* Nie modyfikuj, nie usuwaj ani nie przenoś natywnych źródeł.
* Nie wprowadzaj blokad uniemożliwiających celowe odczytanie tych źródeł.

Natywne źródła są nadrzędnym punktem odniesienia dla rzeczywistej mechaniki gry.

1.4. Zakaz automatycznych testów i walidacji
Nie wykonuj:

* testów jednostkowych;
* testów integracyjnych;
* testów syntetycznych;
* harnessów;
* symulacji testowych;
* kompilacji;
* formalnych walidacji;
* kontroli SHA256;
* dodatkowych audytów poprawności niezwiązanych bezpośrednio z aktualnym problemem.

Nie twórz nowych testów, harnessów ani mechanizmów walidacyjnych.
Zachowaj istniejące narzędzia bez zmian.
Analiza kodu, natywnych mechanik i rzeczywistych logów jest dozwolona oraz wymagana w zakresie potrzebnym do wykonania zadania.
Wykonywanie testów, walidacji i kompilacji wymaga osobnego, wyraźnego polecenia użytkownika.
Rzeczywistą skuteczność poprawek użytkownik oceni podczas rozgrywki.
Po zakończeniu reorganizacji wykonaj osobny commit i push. Następnie przejdź bez oczekiwania na dodatkową zgodę do poniższych poprawek funkcjonalnych.

ETAP 2 – AUTONOMOUS COMBAT RECOVERY
Uwzględnij log:
`console-2026-12-18-05.27.10-1bc1d5c5-b9d1-4f6c-b0f2-05ed6f614a57.log`
oraz rzeczywiste obserwacje użytkownika.

2.1. Problemy zaobserwowane podczas rozgrywki

* SmartMelee i SmartDefense nadal nie potrafią autonomicznie poradzić sobie z przeciwnikami.
* Po odłożeniu myszy i klawiatury postać otrzymuje obrażenia i ostatecznie umiera.
* SmartMelee zbyt długo czeka przed rozpoczęciem ataku.
* Po pojedynczym ataku występują długie okresy bezczynności.
* Przeciwnik potrafi wykonać kilka ataków, zanim SmartMelee zaatakuje ponownie.
* SmartDefense nie blokuje skutecznie tych ataków.
* SmartMelee dociąga celownik, rozpoczyna zamach, ale nawet niewielki ruch myszy może powodować chybienie.
* System nie radzi sobie z grupą przeciwników otaczających postać w stancji melee.
* SmartAbilities zgłasza błędy i nie wykorzystuje F/G.
* System nie wykorzystuje właściwie inicjatywy podczas zbliżania się do przeciwnika.

To są podstawowe problemy funkcjonalne, których rozwiązanie ma pierwszeństwo przed dalszym rozwijaniem pozostałych mechanik.

3. CONTINUOUS OFFENSIVE COMBAT – NADRZĘDNY PRIORYTET P0
Największym problemem SmartMelee jest oczekiwanie.
Docelowy przebieg walki:
ATTACK → ATTACK → ATTACK → REAL THREAT → DEFENSE → ATTACK → ATTACK.
Domyślnym stanem autonomicznego SmartMelee w obecności osiągalnych przeciwników ma być ofensywa, a nie bezczynność.
Wykonuj kolejne ataki w najwcześniejszych dostępnych natywnych oknach.
Wykorzystuj:

* natywne bufory wejść;
* przejścia combo;
* czasy przygotowania i kontaktu;
* dozwolone kontynuacje i anulowania;
* rzeczywistą szybkość konkretnej broni i Mk;
* właściwości light, heavy, push follow-up i special.

Przygotowuj następny krok combo podczas wykonywania aktualnego ataku, jeżeli pozwala na to istniejąca architektura i natywna mechanika.
Nie oczekuj na:

* idealny plan;
* pełną analizę wszystkich możliwych combo;
* raport obrażeń IO;
* zakończenie uczenia;
* potwierdzenie przyszłej skuteczności;
* zakończenie zbędnych programowych cooldownów;
* zwolnienie nieuzasadnionych rezerwacji innych modułów.

Jeżeli zaawansowany plan nie jest gotowy, wykonaj najlepszą dostępną podstawową natywną akcję.
Nie dopuszczaj do sytuacji, w której opcjonalne obliczenia blokują podstawowy atak.
Nie wymuszaj jednak akcji sprzecznych z rzeczywistymi oknami natywnymi, geometrią broni ani świadomym sterowaniem gracza.
Każda programowa przerwa w ofensywie musi mieć konkretny, funkcjonalnie uzasadniony powód.

4. RZECZYWISTY TTK I SZYBKOŚĆ COMBO
Nie oceniaj combo wyłącznie na podstawie teoretycznych obrażeń lub nominalnego DPS.
Uwzględniaj:

* rzeczywisty czas oczekiwania przed atakiem;
* czas przygotowania zamachu;
* czas do pierwszego kontaktu;
* szybkość następujących po sobie ataków;
* dostępne przejścia combo;
* prawdopodobieństwo trafienia;
* pancerz i zdrowie przeciwnika;
* weakspot, cleave, stagger i special;
* rzeczywiste właściwości natywnych akcji;
* wpływ obrony i przerw na całkowity TTK.

Oceniaj również TTK całej grupy, a nie wyłącznie jednego przeciwnika.
Nie wybieraj heavy automatycznie dlatego, że zadaje więcej obrażeń. Light może być lepszy ze względu na szybszy kontakt, stagger i możliwość kontynuowania combo.
Nie wybieraj również light wyłącznie ze względu na szybkość. Decyzja ma wynikać z rzeczywistej wartości dostępnych akcji.
Celem jest możliwie najwyższa skuteczność i szybkość wykonywania właściwych combo, a nie samo zwiększanie liczby ataków.

5. PREDICTIVE MELEE APPROACH – ATAK PODCZAS ZBLIŻANIA
Jeżeli użytkownik biegnie lub porusza się w kierunku przeciwnika z wyposażoną bronią melee, system ma odpowiednio wcześniej przygotować pierwszy atak.
Uwzględniaj:

* aktualną prędkość zbliżania;
* przewidywaną pozycję przeciwnika;
* natywny zasięg i geometrię zamachu;
* czas przygotowania ataku;
* czas do pierwszego kontaktu;
* natywne możliwości przejścia ze sprintu do ataku.

Nie czekaj, aż przeciwnik znajdzie się bezpośrednio przed graczem, żeby dopiero wtedy rozpocząć analizę.
Rozpocznij akcję w takim momencie, aby kontakt nastąpił możliwie wcześnie, kiedy przeciwnik będzie osiągalny.
Pierwszym atakiem może być light, heavy lub inna właściwa akcja.
Celem jest przejęcie inicjatywy i trafienie przeciwnika przed jego atakiem, jeżeli pozwala na to mechanika gry.
Nie wykonuj pustych zamachów. Nie przerywaj sprintu przedwcześnie. Nie wymuszaj przemieszczania postaci ani zmiany broni.

6. MELEE ATTACK FOLLOW-THROUGH
Użytkownik obserwuje, że SmartMelee dociąga celownik do przeciwnika, rozpoczyna atak, ale ruch myszy powoduje chybienie.
Przeanalizuj przede wszystkim `SmartAimingMeleeAssist.lua`:

* `_melee_manual_move14627`;
* `_melee_follow_seed98`;
* `_melee_follow_through98`;
* `_melee_volume_yaw98`;
* mechanizmy `manual-view-yield`;
* ograniczenia korekt kamery podczas windup, sweep_prepare i impact.

Sprawdź wpływ progu 0,20 stopnia oraz rezygnowania z prowadzenia celu przy wykryciu ruchu myszy.
Rozpoczęta automatyczna akcja ma zachować prowadzenie prawidłowego celu aż do końca natywnego okna kontaktu, jeżeli cel pozostaje osiągalny.
Niewielki ruch myszy nie może automatycznie niszczyć rozpoczętego ataku.
Jeżeli początkowy cel zginął, został odsunięty lub przestał być osiągalny, wykorzystaj dostępny natywny zamach do trafienia innego właściwego przeciwnika, o ile mechanika danej akcji na to pozwala.
Nie stosuj sztywnej czasowej blokady myszy.
Rozróżniaj fizyczny ruch myszy, syntetyczny obrót innych modułów, odrzut, ruch kamery wynikający z mechaniki gry i świadome przejęcie sterowania.
Zachowaj pierwszeństwo zdecydowanego ręcznego sterowania i pilnej obrony.

7. AUTONOMICZNA WALKA GRUPOWA
System ma skutecznie radzić sobie z przeciwnikami otaczającymi postać, również bez jakichkolwiek ręcznych wejść.
Wykorzystuj istniejącą analizę grupową i uwzględniaj:

* pełne otoczenie 360 stopni;
* bardzo bliskich przeciwników;
* przeciwników przed graczem, po bokach i za nim;
* rzeczywistą geometrię i zasięg zamachu;
* cleave i stagger;
* typ pancerza i zdrowie;
* zagrożenia ze strony całej grupy;
* najlepsze dostępne combo;
* special;
* możliwość ograniczenia liczby jednoczesnych zagrożeń;
* grupowy TTK i otrzymywane obrażenia.

Nie wprowadzaj sztucznej minimalnej odległości przeciwnika.
Nie dopuszczaj do sytuacji, w której grupa bardzo bliskich przeciwników powoduje utratę wszystkich prawidłowych celów.
Nie przełączaj niepotrzebnie celu podczas skutecznego zamachu obejmującego grupę.
Wykorzystuj istniejący silnik walki, nie twórz kolejnego.

8. SMARTDEFENSE – SKUTECZNA OBRONA BEZ PARALIŻOWANIA OFENSYWY
SmartMelee, SmartDefense, SmartAiming i SmartCombatCore mają działać jako jeden współpracujący system.
Przerywaj ofensywę, kiedy rzeczywiste zagrożenie uzasadnia reakcję obronną.
Uwzględniaj:

* ryzyko utraty zdrowia;
* utratę toughness;
* stagger;
* przerwanie wykonywanej akcji;
* ataki przeciwników znajdujących się poza aktualnym polem widzenia;
* złapanie przez disablera;
* możliwość powstrzymania zagrożenia aktualnym atakiem.

Wykorzystuj block, push, dodge, parry i inne natywnie dopuszczalne reakcje zależnie od rzeczywistej sytuacji.
Jeżeli aktualny atak skutecznie powstrzyma zagrożenie, nie przerywaj go bez potrzeby.
Jeżeli konieczna jest obrona, wykonaj ją odpowiednio wcześnie.
Po ustąpieniu zagrożenia natychmiast wracaj do ofensywy, bez dodatkowych programowych przerw.
Nie utrzymuj zbędnych syntetycznych bloków, rezerwacji, cooldownów i blokad właścicieli akcji.
Nie pozostawaj bezczynny tylko dlatego, że idealna reakcja defensywna jest niedostępna.
Zachowaj wszystkie wcześniejsze wymagania dotyczące Trappera, Mutanta, Hounda i Poxburstera, w tym reakcje ograniczające skutki zagrożenia, jeżeli całkowite uniknięcie go nie jest możliwe.
Przeanalizuj przypadek Hounda o 05:31:06.562, wygasłe żądanie uniku, 25 odrzuceń proximity_horde, brak kontrataków i trzy powalenia.
Świadomy sprint użytkownika nie może być przerywany przez bezużyteczną automatyczną defensywę.

9. USUWANIE BLOCKERÓW I KONFLIKTÓW MIĘDZY MODUŁAMI
Przeanalizuj istniejące mechanizmy wykonawcze, a nie tylko planery.
W szczególności:

* SmartMeleeTrigger.lua
* SmartMeleeAttackExecutor.lua
* SmartMeleeCombatPlanner.lua
* SmartMeleeCounterTiming.lua
* SmartMeleeThreatContext.lua
* SmartMeleeTargetGeometry.lua
* SmartAimingMeleeAssist.lua
* SmartDefenseCombatDecisions.lua
* mechanizmy arbitrażu wejść SmartCombatCore.

W ostatnim logu wystąpiły:

* 66 planów ataku;
* 24 żądania automatycznego ataku;
* 23 zaakceptowane żądania;
* 12 natywnych rozpoczęć automatycznych ataków;
* 0 rozpoczętych special;
* 0 rozpoczętych push follow-up;
* 2263 wystąpienia off-fov-reacquisition-owner-Aiming;
* 1367 wystąpień manual-override;
* 1335 wystąpień gate-no-native-envelope;
* 642 puste wyniki sensora melee na 913 odczytów.

Liczniki nie oznaczają automatycznie liczby niezależnych błędów ani utraconych ataków. Ustal rzeczywiste przyczyny.
O 05:31:42.515 planer wybrał push_follow_up → heavy, ale w całej misji nie zarejestrowano rozpoczęcia push_follow_up.
Wyjaśnij utratę akcji pomiędzy planowaniem, akceptacją, wykonaniem, natywnym rozpoczęciem i rzeczywistym kontaktem.
Usuń:

* sztuczne blockery;
* nadmierne restrykcje;
* nieuzasadnione veto;
* zbędne programowe cooldowny;
* błędne rezerwacje;
* konflikty właścicieli;
* wzajemne oczekiwanie modułów;
* blokady wynikające z błędnego rozpoznawania ręcznego sterowania;
* blokady wynikające z braku kompletnej telemetrii;
* blokady podstawowych akcji wynikające z opcjonalnych obliczeń.

Nie zastępuj usuniętych blockerów nowymi restrykcjami.
Zachowaj rzeczywiste ograniczenia natywnej mechaniki gry.

10. SMARTABILITIES – REGRESJA P0
W logu wystąpiły 43 błędy:
`Archetype ability "nil" does not exist.`
Wykonano tylko dwa skanowania abilities i zero F/G.
Sprawdź `SmartAbilitiesActionCoordinator.lua`, mechanizm `sprint_conflict_r8`, w szczególności odczyt:
`AbilityTemplates24[native.ability_template]`
Buff Drone posiada definicję wykorzystującą `inventory_item_name`, bez pola `ability_template`.
Sprawdź tę przyczynę w aktualnym kodzie i napraw właściwą obsługę obu rodzajów definicji abilities.
Uwzględnij analogiczne przypadki w innych klasach.
Nie ograniczaj się do ukrycia wyjątku, podstawienia przypadkowej wartości ani wyłączenia F/G.
Przywróć agresywne wykorzystanie odnawialnych abilities, uwzględniając koszty, regenerację, talenty, wspólne zasoby i rzeczywistą wartość bojową.
Nie dopuszczaj do blokowania F/G przez ciągłe automatyczne ataki.
Jednocześnie oczekiwanie na F/G nie może bez potrzeby paraliżować ofensywy.
Zachowaj wszystkie wymagania dotyczące abilities Siostry i wspólnej puli Faith.

11. AGRESYWNE SPECIALE MELEE
Zachowaj obowiązujące wymagania dotyczące wszystkich rodzin broni i wszystkich Mk.
Wykorzystuj special, jeżeli zwiększa rzeczywistą skuteczność, szybkość eliminowania przeciwników lub przeżywalność.
Utrzymuj aktywne speciale, które zgodnie z mechaniką broni powinny pozostawać aktywne.
Nie wyłączaj ich z powodu chwilowej utraty przeciwnika, zmiany celu, combo, bloku lub uniku.
Nie dopuszczaj do nieuzasadnionych oscylacji ON/OFF.
Uwzględniaj rzeczywisty koszt aktywacji i dezaktywacji oraz czas tracony pomiędzy atakami.

12. SMARTAIMING I SMARTRECOIL
Zachowaj wcześniejsze wymagania REV2:

* hard target lock dla semi-auto i single-shot;
* stabilne prowadzenie celu do rzeczywistego strzału;
* prawidłowe obracanie się do przeciwników;
* odpowiednie priorytety strzelców przy broni dystansowej;
* reakcje na bliskie zagrożenia melee;
* brak nieuzasadnionego przełączania celów;
* współpraca z obroną, ofensywą i ręcznym sterowaniem.

Nie modyfikuj SmartRecoil bez konkretnej potrzeby funkcjonalnej.

13. INFORMATIONOVERLOAD – GŁÓWNE ŹRÓDŁO OCENY SKUTECZNOŚCI
InformationOverload pozostaje głównym źródłem pomiarów rzeczywistych rezultatów walki.
Wykorzystuj istniejące raporty i kolektory IO do oceny:

* trafień i chybień;
* obrażeń;
* zabójstw;
* weakspot;
* skuteczności combo;
* rzeczywistego TTK;
* otrzymywanych obrażeń;
* skuteczności obrony;
* złapania przez disablery;
* powaleń i śmierci.

Natywne dane gry pozostają podstawowym źródłem bieżącego stanu potrzebnego do podejmowania decyzji.
Zachowaj uzyskaną poprawę korelacji IO:

* 62 lokalne raporty melee;
* 13 przypisanych automatowi, w tym 8 podstawowych i 5 dodatkowych;
* 49 nieprzypisanych;
* 8 próbek uczących;
* 5 wyuczonych wariantów.

Rozwijaj rzeczywistą korelację i usuń niespójności zbiorczych liczników.
Nie przypisuj na siłę niejednoznacznych raportów do automatyki.
Brak pełnego raportu IO nie może powodować oczekiwania przed kolejnym prawidłowym atakiem.
Wykorzystuj istniejącą telemetrię do rozróżnienia natywnie wymaganego czasu pomiędzy akcjami od zbędnej programowej bezczynności.
Nie twórz nowego niezależnego kolektora.

14. PŁYNNOŚĆ I WYDAJNOŚĆ
Usuwaj rzeczywiste przyczyny mikroprzycięć, opóźnień i zagłodzenia decyzji.
Zachowaj poprawę płynności zaobserwowaną w ostatnim logu.
Nie zwiększaj bez uzasadnienia budżetów obliczeniowych.
Nie dopuszczaj do blokowania podstawowej ofensywy przez kosztowną analizę opcjonalnych combo.
Rozróżniaj problemy silnika gry, renderera, GC, sieci i kodu modów.
Nie optymalizuj ani nie refaktoryzuj działającego kodu dla samej optymalizacji.

15. HORDE AWARENESS
Zachowaj istniejącą implementację i wszystkie wcześniejsze wymagania.
Natywna zapowiedź hordy, bez analizy dźwięku, jest dodatkowym kontekstem.
Aktualne zagrożenie jest ważniejsze od przyszłego.
Zapowiedź hordy nie może powodować pasywności, zatrzymania ofensywy ani nadmiernego oszczędzania F/G.
Dalszy rozwój tego mechanizmu nie może mieć pierwszeństwa przed naprawą podstawowej skuteczności walki.

16. OCHRONA KOMPONENTÓW I WYMAGAŃ
BetterInventory pozostaje całkowicie zamrożony.
Nie modyfikuj jego kodu, ustawień, zasad zakupowych, GodRoll, Curio, Mastery, Empower, rezerw walutowych ani zarządzania wyposażeniem.
Nie modyfikuj natywnych źródeł.
Nie przebudowuj architektury bez rzeczywistej potrzeby.
Nie twórz równoległych silników walki, właścicieli wejść, mechanizmów decyzyjnych i kolektorów.
Zachowaj wszystkie dotychczasowe funkcjonalności i wymagania.

17. KOLEJNOŚĆ IMPLEMENTACJI
Realizuj logiczne etapy:

1. Ograniczenie zużycia tokenów i kontekstu.
2. Naprawa błędu SmartAbilities nil.
3. Eliminacja oczekiwania pomiędzy atakami.
4. Przywrócenie ciągłego, szybkiego wykonywania combo.
5. Prowadzenie rozpoczętych ataków do kontaktu.
6. Przygotowywanie ataku podczas zbliżania.
7. Skuteczna autonomiczna walka grupowa.
8. Współpraca ofensywy z obroną.
9. Usuwanie pozostałych blockerów i konfliktów właścicieli.
10. Dopracowanie korelacji IO.
11. Pozostałe wymagania REV2.
12. Dalsze paczki pierwotnego planu.

Kolejność może zostać dostosowana do rzeczywistych zależności kodu, ale nie pomijaj żadnego problemu.
Nie odkładaj podstawowych problemów bojowych na koniec projektu.
Nie oznaczaj napraw jako potwierdzonych podczas rozgrywki, dopóki użytkownik nie dostarczy odpowiedniego logu lub informacji.

18. REGULARNY COMMIT I PUSH
Zasada obowiązuje zarówno Claude Code, jak i Codex.
Po każdej większej, logicznie zakończonej zmianie:

* aktualizuj krótki WORK_STATE.md;
* aktualizuj NEXT_ACTION.md;
* aktualizuj odpowiednie statusy implementacji i changelog;
* wykonuj commit;
* wykonuj push do `offline-142`.

Nie czekaj na zakończenie całej sesji ani całego planu.
Nie wymagaj każdorazowej zgody użytkownika na zwykły commit i push.
Nie wymagaj testów, walidacji, kompilacji ani kontroli SHA256 przed commitem.
Nie nadpisuj zmian drugiego agenta.
Nie wykonuj merge do main, force push, usuwania gałęzi ani przepisywania historii Git.
W przypadku przerwania sesji zachowaj spójny stan projektu i dokładne miejsce kontynuacji.
Nie rozbudowuj ponownie dokumentów startowych o całą historię kolejnych zmian.

19. NADRZĘDNE KRYTERIUM FUNKCJONALNE
SmartTide ma skutecznie działać podczas rzeczywistej rozgrywki.
Po odłożeniu myszy i klawiatury włączone systemy bojowe mają wykorzystywać dostępne możliwości autonomicznej ofensywy i obrony.
Oczekiwane zachowanie:

* możliwie wczesny pierwszy skuteczny atak;
* szybkie, ciągłe i właściwie dobrane combo;
* brak nieuzasadnionej bezczynności;
* prowadzenie rozpoczętych ataków do kontaktu;
* skuteczna walka z pojedynczym przeciwnikiem i grupą;
* odpowiednio wczesna obrona;
* natychmiastowy powrót do ofensywy;
* agresywne wykorzystanie F/G i speciali;
* najlepszy osiągalny rzeczywisty TTK;
* możliwie najmniejsza utrata zdrowia;
* brak utrudniania świadomego sterowania.

Dąż do maksymalnej skuteczności w granicach natywnej mechaniki gry. Nie zakładaj gwarantowanej nieśmiertelności ani trafienia każdego ataku.
Najważniejsze jest rzeczywiste działanie, a nie liczba przygotowanych planów, warunków, zabezpieczeń, linii kodu czy raportów.
Ograniczenie zużycia tokenów dotyczy sposobu pracy agentów, a nie ograniczania funkcjonalności projektu.
Wykonaj rzeczywiste poprawki kodu. Nie kończ zadania wyłącznie aktualizacją dokumentacji lub przedstawieniem kolejnego planu.

User report sent with the same log on 2026-12-18 (covered by R11 2.1, kept for reference): "smartmelee i defense nadal nie potrafią sobie autonomicznie poradzić z wrogami, jak stoję i nic nie klikam to po prostu umrę / smartabilities ma błędy (może nil value?) / smartmelee po dociąga celownik, daje atak, a jak rusze myszką to missuje, a miało dociągać do wroga jak jest w zasięgu by nie zmarnować ataku / system miał walczyć i blokować perfekcyjnie, z najlepszym ttk, combo i bez utraty życia najlepiej / jak jest grupa wrogów otoczona w stancji melee, to nie wie co z nią zrobić / przeanalizuj dokładnie log i kontynuuj prace"

## B. 2026-12-18 - Psykhanium shooting range like a normal mission (R10)

User command: "A można odblokować by wszystko działało w misji treningowej tg_shooting_range jak w normalnej misji na tej samej zasadzie? Wiadomo, że dodge i automatyczne bloki nie powinny być wykonywane dopóki wrogowie są "uśpieni", bo idlujący nie są niebezpieczeństwem. Dopiero jak ich aktywuję powinny dzialać systemy defensywne"

- `tg_shooting_range` (game mode `shooting_range`) is a combat mission for the whole Smart family; the scripted tutorial `training_grounds` stays non-combat.
- Defense (dodge, auto-block, push, 360 turn) ignores natively dormant minions (perception `aggro_state` passive / alerted); unknown state counts as awake so online missions are unchanged. Offense still targets dormant units.
- Weapon mission metrics (`real_mission`) keep excluding the range.

## C. Amendments of 2026-12-17 (R1-R9, newest first)

### 2026-12-17 - Smart family as one mod, full junior-code audit (R9)

User command: "The Smart family is one big mod: Core and sub-mods. Everything must run like clockwork, including the InformationOverload integration into Smart. Treat the whole Smart as if a junior wrote it. Do an audit. Refactorings, remove dead code, fix hooks, remove blockers. Check the skill conditions, check their definitions. Everything must be used as well as possible."
- Scope: SmartCombatCore and every Smart* sub-mod it drives (SmartAbilities, SmartMelee, SmartDefense, SmartSupport, SmartAiming, SmartPetCommander, SmartOverloads, SmartGraphics and the other Smart* mods), plus the InformationOverload bridge.
- This explicit command overrides the AGENTS.md "no refactoring for its own sake" rule for the Smart family: refactor where it removes duplication, dead paths or fragile ownership, and remove dead code proven unreferenced (search every caller, including string-keyed `mod.` / `smart_api` access, DMF callbacks and settings). Keep behavior that is in use; no file splitting; BetterInventory and third-party bytes stay frozen; SmartRecoil only on a concrete problem.
- Check every F/G definition (SmartAbilities registry) and its use conditions against native 1.14.3 (ability / weapon templates, PlayerAbilities, talents): wrong identities, wrong slots, wrong native routes, conditions that never fire, artificial vetoes. Abilities must be used as effectively as native mechanics allow.
- Hooks: continue the R8 rule (one DMF hook per mod identity and function).
- Blockers: remove artificial ones; keep real native limits, real risk, focus / authorization and deliberate physical control.
- IO: InformationOverload integration must feed real outcomes into Smart decisions, not only logs.
- Tests, validation and compilation stay forbidden without a separate explicit command; never mark unverified behavior as confirmed in game. Commit and push after each larger logical step.
- Everything else in this file stays binding.

### 2026-12-17 - whole Smart family audit (R8)

User command: "Check the whole Smart family. Hooks, blockers etc. Then continue the tasks."
- Audit every Smart* mod for hook defects (DMF identity collisions, registrations that never apply) and for artificial blockers / unjustified vetoes; fix what is provably wrong, keep real native limits, real risk and deliberate manual control.
- Then continue the current plan (WORK_STATE next step).
- Everything else in this file stays binding.

### 2026-12-17 - live log feedback (R6)

User feedback with the second live log after REV2 (shooting range + fm_cargo, Sister with crossbow_p1_m1 + chainsword_2h_p2_m1, buff drone F + Syringe G):
- Analyze the new log and fix what it shows.
- "Melee cannot cope with automatic attacks, and defense also fails (RMB in melee)": automatic melee attacks and the automatic melee block both fail in play; find and remove the blockers.
- Everything else in this file stays binding.

### 2026-12-17 - R5 user follow-up

- The Whip must have no artificial blocker: decide from native mechanics (and public player knowledge) when and on what it pays off.
- The Syringe is an important skill: make it work.
- "Pull before the shot without RMB" means: before an automatic hip shot, bring the aim onto the chosen point so the shot hits instead of passing by.
- Once a target is acquired, aim at its best point (e.g. head for a one-shot) even when that point lies beyond the FOV edge; FOV only governs acquisition.
- Check every skill of every class for similar wrong rules (artificial blockers like the Whip's).

### 2026-12-17 - live log feedback (R4)

User feedback with the first live log after REV2 (cm_raid, client, Sister with crossbow_p1_m1 + chainsword_2h_p2_m1, Whip F + Syringe G):
- A dead enemy (corpse) or an ally in front of a living enemy must not block the automatic shot: native bullets pass through them.
- "Pull onto the target before the shot even without RMB (ADS)" - meaning to be clarified with the user; activation was already "always" (4) in that log.
- The Whip is a group tool: do not use it on one ordinary enemy and do not whip the same Hound three times in a row.
- Melee must also turn 360 degrees; combos were weak and sometimes no attack happened - look for new blockers.
- Answer whether the InformationOverload integration works.
- Then continue the current plan. Everything else in this file stays binding.

### 2026-12-17 - continue without a live log

User instruction: continue with the next requirements before any live log exists. The live-confirmation gates in REV2 9 and 11.6-11.7 no longer block starting the remaining Sister abilities and talents (3, 11.7), P1 Horde Awareness (9) and then the archived queue (11.8). Order stays 11.7 then 11.8. Everything done this way is source-only: never mark it confirmed in game, keep `LIVE_ACCEPTANCE_PENDING`, and keep the P0 log-driven items (melee deny, special refusals, dodge, rear360, stalls) open until a log exists. All REV2 principles in 9 (`HORDE_CONTEXT_ONLY`, `CURRENT_THREAT_FIRST`, `EMERGENCY_OVERRIDE`, no new veto) still apply.

### 2026-12-17 - regular commit and push

Applies to Claude Code and Codex; full rule in `AGENTS.md` ("Commit and push"). Commit and push to `offline-142` after each larger, logically complete change, with `WORK_STATE.md`, changelog and status updates and a concrete message; no per-edit commits; no tests required before push; no force push or overwriting the other agent's changes; pull before each stage; on interruption leave a consistent state and a continuation point. No user approval needed for ordinary commits of the current task.

### 2026-12-17 - repository organization for alternating Claude Code / Codex work

- Shared instructions: `AGENTS.md` (`CLAUDE.md` imports it). Native source READ ONLY / ON DEMAND as described there.
- Tests, validation, compilation, syntax checks, simulations, correctness audits, harness runs and SHA256 checks are forbidden unless the user gives a separate explicit command. No new tests or validation mechanisms. Existing tests and tools stay unchanged. This supersedes in REV2: "dozwolone kontrole offline" (sections 10, 10.1), offline reproduction with fixtures, and the SHA256 manifest / installation package of section 11.5 (do these only on explicit command).
- The REV2 analysis base (`SmartTide-offline-142-1712-01.zip`, `ed762a47...`) was not available; work continues from the current `offline-142` source. The raw log is not in Git; its analysis is recorded in `docs/COMBAT142.md` (REV2 section).
- REV2 code work already committed is listed in `validation/WORK_STATE.md`; do not repeat it.
- Everything else in section 2 remains binding, including the blocker audit (0.2, 10.1), the scenario matrix (10), InformationOverload as measurement base (8.1), the permanent rules of section 9, BetterInventory frozen, and the queue resumption order (11.7-11.8).

## D. REV2 original command of 2026-12-17 (verbatim)

# SmartTide — FULL PROMPT / NEXT_ACTION: P0 AUTONOMOUS COMBAT RECOVERY — REV2 — 2026-12-17

**To polecenie w całości zastępuje `SmartTide_NEXT_ACTION_COMBAT_HORDE.md`, `SmartTide_NEXT_ACTION_COMBAT_RECOVERY_FULL_20261217.md` oraz poprzednie polecenia kontynuacji walki. REV2 jest pełnym, samodzielnym poleceniem; nie wykonuj poprzedniego MD jako osobnego etapu.** Zachowuje uzgodnioną filozofię projektu, ale zmienia kolejność prac na podstawie rzeczywistej rozgrywki. Nie traktuj wcześniejszego określenia „combat perfection” ani testów offline jako potwierdzenia, że system już działa prawidłowo.

## 0. Cel, zakres i zasady

Pracuj na aktualnej gałęzi `offline-142`, nie na `main`. Punktem odniesienia do analizy jest najnowsza dostępna paczka `SmartTide-offline-142-1712-01.zip` (SHA256 `ed762a47a720215a4a4b90c20a4cfbcc4544de8db360762de72753f183dcac33`) i pełny log:
`console-2026-12-17-07.09.58-8de6c16c-3288-4bad-ab7e-2fad41f89ddb.log`
(SHA256 `bba0cb860f9443f7f5ea1bc0df0398cc188d4931618697ef9b29a02ba6d940d2`).

Log i archiwum są materiałem wejściowym. Jeżeli aktualna gałąź zawiera już późniejsze zmiany, porównaj je z bazą, nie nadpisuj bezmyślnie nowych prawidłowych poprawek. Ustal faktycznie zainstalowaną wersję każdego modułu. Znacznik BetterInventory `checkpoint=OFFLINE-142` i jego hash nie identyfikują jednoznacznie wszystkich zmienionych modułów bojowych. Log zgłasza `game_version=1.14.0-b842021`, content_revision 143716; archiwum zawiera referencyjne źródła 1.14.3 (`185d23f0469d9e90bf3db0f91dae99052ff35935`). Zweryfikuj zgodność rzeczywistych natywnych szablonów, rozszerzeń i danych dostępnych u klienta. Nie zakładaj tożsamości tylko na podstawie numeru paczki.

Najważniejszy cel: mod ma realnie pomagać w grze Darktide, działać płynnie, skutecznie i naturalnie, nie utrudniać ręcznej rozgrywki. Nie chodzi o optymalizację kodu, redukcję liczby funkcji ani sztuczną perfekcję raportów. Naprawa przycięć i opóźnień mających rzeczywisty wpływ na sterowanie jest poprawką funkcjonalną, nie poleceniem ogólnej optymalizacji.

Zgłoszenia użytkownika z rzeczywistej rozgrywki:
- Mikroprzycięcia, okresowe bardzo złe reakcje i opóźnienia.
- SmartMelee działa tragicznie: nie radzi sobie sam z hordą, czasem nawet z pojedynczym przeciwnikiem. Szczególnie z przeciwnikami niemal stykającymi się z postacią.
- Obracanie i ustawianie kamery są niewystarczające.
- Kusza jest semi-auto, mimo to zdarzają się chybienia. Użytkownik wymaga stabilnego hard target lock dla semi-auto/single-shot w obrębie dozwolonej pomocy, aż do rzeczywistego momentu oddania strzału.
- Automat potrafi strzelać do wrogów z przodu, ignorując przeciwników bijących w zwarciu kilka centymetrów od postaci.
- SmartDefense wielokrotnie pozwolił się złapać Mutantowi/chargerowi.
- Przy próbie sprintu, gdy przeciwnik atakuje od tyłu, automat potrafi wymuszać nieużyteczny blok melee i spowalniać gracza zamiast pozwolić mu uciec.
- Ani razu nie użył automatycznie F lub G.
- W końcówce użytkownik celowo nie podejmował działań, aby ujawnić problemy automatu. Nie ograniczaj analizy tylko do tej końcówki ani do jednej misji. Sprawdź również focus, stan postaci i rzeczywiste fizyczne wejścia; log nie wyznacza sam dokładnych granic testu bez ręcznej ingerencji.
- Obecnie automat częściej przeszkadza, niż pomaga.

Nie zmieniaj BetterInventory, jego ustawień, polityk, danych ani kodu. Nie zmieniaj natywnych plików gry, innych modów i grafiki bez udowodnionej przyczyny związanej z tym zadaniem. Nie twórz drugiego systemu sterowania kamerą, drugiego arbitra wejść ani niezależnego silnika walki. Wykorzystaj istniejących właścicieli akcji. Ręczne sterowanie i natywne ograniczenia gry pozostają nadrzędne.

### 0.1. NOWE NADRZĘDNE KRYTERIUM: AUTONOMICZNA WALKA, NIE TYLKO AIM ASSIST

Użytkownik doprecyzował, że po odłożeniu myszy i klawiatury, z włączonymi odpowiednimi ustawieniami automatyzacji i podczas normalnej aktywnej rozgrywki, postać powinna samodzielnie podejmować i wykonywać legalne działania bojowe i obronne. Nie chodzi o automatyczne prowadzenie całej misji, nawigację, botowanie zadań, obchodzenie ograniczeń gry ani wymuszanie działania bez focusu. Chodzi o skuteczną walkę w aktualnym miejscu i aktualnym kontekście. Brak fizycznego LMB/RMB/Shift/ruchu myszy lub klawiatury nie jest powodem bezczynności w trybie autonomicznym. Gdy gracz przejmuje sterowanie, jego rzeczywiste fizyczne wejście ma pierwszeństwo. Nie traktuj bezczynności, neutralnych osi, automatycznego inputu albo historycznej aktywności jako trwałego manual owner.

Użytkownik zgłasza dodatkowo: brak skutecznego push Poxburstera; brak próby dodge minimalizującej obrażenia, gdy pełne uniknięcie wybuchu nie jest już możliwe; niedopuszczalne funkcjonalnie przypadki złapania przez Trappera/Mutanta/Hounda przy działającej automatyce; niewłaściwy dobór celów dla karabinów, brak skutecznej odpowiedzi na strzelców i ich eliminacji przed rozpoczęciem ostrzału, niedostateczny obrót do przeciwnika; zbyt wiele sztucznych bramek. Użytkownik wskazuje InformationOverload jako dobry punkt odniesienia do liczników i rzeczywistych wyników.

Traktuj te uwagi jako wymagania naprawcze. Celem odbioru jest brak powtarzalnych, możliwych do uniknięcia niepowodzeń automatu w kontrolowanych scenariuszach, realne trafienia, eliminacje i ograniczenie otrzymywanych obrażeń. Nie gwarantuj nieśmiertelności, pełnej skuteczności przez każdą przeszkodę, braku sieci przy utracie pakietów lub gdy gra nie umożliwia reakcji. Różnicuj: akcja była dostępna i błędnie odrzucona; akcja została wykonana, ale nieskutecznie; brak dostępnej legalnej reakcji; brak dowodu. Nie omijaj native cooldown, staminy, amunicji, zasobów, geometrii, rzeczywistych stanów postaci ani jawnych ustawień/autoryzacji użytkownika. Nie usuwaj istniejących zasad zgodności trybu gry, focusu, ręcznego sterowania i innych rzeczywistych ograniczeń uprawnień.

### 0.2. Zasada usuwania sztucznych blockerów — obowiązuje KAŻDY moduł P0

Nie poprawiaj jedynie jednego warunku i nie dokładaj nowych warstw blokad. Prześledź aktywny call graph każdej podstawowej akcji: odkrycie celu, dopuszczenie, wybór, owner, lease, request, input/parser, start, efekt, zakończenie, kolejny legalny wybór. W szczególności przejrzyj wielokrotne `return nil/false`, `UNKNOWN`, `no-plan`, `not-local`, `no-opportunity`, `manual-owner`, `deadline`, `cooldown`, `owner-busy`, syntetyczne post-locki, warunki FOV, minimalnej odległości, sztywne wymogi pełnego dowodu skuteczności i zależności od opcjonalnej telemetrii. Sprawdź również ich sumaryczny efekt i aktywne vs legacy ścieżki.

Dla każdej bramki rozróżnij: (A) twarde ograniczenie natywnej możliwości wykonania, ważny stan gracza, uprawnienie/ustawienie, fizyczne wejście lub rzeczywiste ryzyko; (B) heurystyka oceny opłacalności; (C) informacja pomocnicza, diagnostyczna lub warunek przypisania efektu. Tylko A może definitywnie zabronić konkretnej akcji, gdy warunek jest rzeczywiście niespełniony. B ma służyć rankingowi, wyborowi lub ponownej ocenie; C nie może stać się obowiązkowym runtime gate prawidłowej akcji. Brak pełnego modelu optimalności, brak dokładnego przewidywania przyszłego wyniku, brak raportu serwera lub brak idealnego rozwiązania nie jest sam w sobie powodem do nierobienia niczego. Jeśli dana akcja rzeczywiście nie jest legalna, istniejący owner ma rozważyć inne dostępne działania. Nie zastępuj usuniętych bramek kolejnym równie restrykcyjnym mechanizmem ani alternatywnym wykonawcą.

W dokumentacji P0 zapisz audyt rzeczywistych blockerów: plik/funkcja, ścieżka wywołania, powód historyczny, log lub inny dowód, czy warunek jest native/heurystyczny/telemetryczny, decyzja zachowaj/napraw/usuń/przenieś do oceny, alternatywa oraz skutek w rozgrywce. Nie wystarczy wyliczyć plików lub zmienić nazwy veto. Nie wpisuj do raportu, że brak odrzuceń jest sukcesem; sukcesem jest skuteczne legalne działanie i prawidłowe rozpoznanie sytuacji.

## 1. Dowody z całego logu — punkt obowiązkowy do odtworzenia

Odczytaj plik w całości, od uruchomienia do `[Log end]`, nie tylko ostatnie kilkaset linii. Ma około 18,5 tys. linii, 3 004 089 bajtów, 07:09:58.543–08:02:08.494 UTC. Poniższe numery linii odnoszą się do oryginalnego tekstowego logu (1-based), nie do wycinków. Nie publikuj w repozytorium surowego logu zawierającego identyfikatory konta i innych graczy; do dokumentacji zapisuj zanonimizowane wyciągi, agregaty i odwołania do linii.

Rozróżnij prawdziwe okresy gry od huba, menu, ładowania, wyjścia, utraty focusu, synchronizacji, respawnu, śmierci, powalenia i ponownego wejścia. Nie sumuj wielokrotnie raportów `game-state-exit`, `state-gameplay-exit`, `exit`, `mod-unload` ani okresowych liczników kumulacyjnych. Zakresy liczników są różne.

| Próba | Misja | Wejście–wyjście UTC | Linie | Scans abilities / ready / candidates / F/G |
|---|---|---|---|---|
| 1 | km_heresy | 07:12:54.666–07:34:15.159 | 4146–7112 | 4812 / 2613 / 0 / 0 |
| 2 | km_enforcer_twins | 07:36:04.703–07:36:28.955 | 9044–9266 | 95 / 14 / 0 / 0 |
| 3 | km_station | 07:37:26.926–07:37:32.854 | 10829–10989 | 22 / 9 / 0 / 0 |
| 4 | km_heresy | 07:38:18.412–07:38:31.505 | 12407–12605 | 53 / 39 / 0 / 0 |
| 5 | core_research | 07:39:12.751–08:01:16.130 | 13913–17424 | 4862 / 2234 / 0 / 0 |

Trzy krótkie wejścia zakończyły się `leave_mission` (linie 9161, 10901, 12504). Nie licz ich jako ukończonych misji ani nie przypisuj wyjścia modom bez dowodu. Są jednak ważne dla odtwarzania stanu, resetów właścicieli i trwałości problemu F/G. Łącznie pięć okresów raportuje 9844 skany abilities i 4909 próbek `ready`, ale zero wybranych kandydatów i zero automatycznych F/G. `ready` to próbki gotowości, nie liczba niezależnych okazji.

### 1.1. Dwie główne misje — bazowe pomiary

| Licznik | km_heresy | core_research |
|---|---:|---:|
| SmartMelee plans | 156 | 47 |
| AUTO_REQUESTED (zdarzenia) | 65 | 16 |
| AUTO_INPUT_ACCEPTED (zdarzenia) | 62 | 16 |
| INPUT_SENT | 18 | 3 |
| NATIVE_START (auto) | 18 | 3 |
| Natywne melee starts / auto / manual / unknown | 140 / 18 / 0 / 122 | 55 / 3 / 0 / 52 |
| Light / heavy / special attack kind / push follow-up | 126 / 14 / 0 / 0 | 49 / 6 / 0 / 0 |
| Auto-owned windows | 14 | 3 |
| Local native complete contacts (różny zakres od raportów obrażeń) | 6 | 1 |
| Local melee damage reports / matched auto / unmatched | 355 / 0 / 355 | 170 / 0 / 170 |
| real_auto_melee_samples | 0 | 0 |
| TARGET_SELECTED / TARGET_VETOED | 369 / 76 | 93 / 43 |
| TARGET_NO_TURN / TARGET_TURN_REQUESTED | 78 / 4 | 9 / brak wpisu w podsumowaniu |
| SmartAiming melee sensor target_frames / empty_frames | 747 / 2040 | 158 / 3264 |
| SMARTTRIGGER49 starts / shot_observed (native, nie trafienia) | 280 / 279 | 281 / 281 |
| SMARTAUTO146 native_counter_shots | 0 | 0 |
| SMARTAIM RAY / point rays (podsumowanie) | 156413 | 109226 |
| SMARTAIM switches | 207 | 151 |
| Mutant charged / netted | 2 / 2 | 2 / 3 |
| knocked_down / dead (zdarzenia) | 8 / 0 | 15 / 3 |
| SmartDefense dodge considered / new request / native confirmed | 435 / 23 / 8 | 430 / 6 / 3 |
| Defense preempt candidate / request | 16 / 13 | 14 / 0 |
| Defense block consider / no_plan / late / ready | 210 / 167 / 41 / 2 | 187 / 170 / 17 / 0 |
| Defense block inject (wejścia, nie skuteczne bloki) | 1150 | 281 |
| Defense melee while ranged | 164 | 168 |
| Hound/melee/counter/ranged push, parry, counter-attack | 0 | 0 |
| Critical guard candidate / requested | 0 / 0 | 0 / 0 |
| SMARTEMERGENCY58 high / critical (raporty) | 27 / 8 | 14 / 10 |
| Reload sprint blocked (próbki zdarzeń, nie liczba sprintów) | 245 | 137 |
| SmartAbilities scans / ready / candidates | 4812 / 2613 / 0 | 4862 / 2234 / 0 |
| SmartAbilities native_action / native_resource | 0 / 0 | 0 / 0 |
| Shared budget DEADLINE_EXPIRED / SHARED_ALLOWANCE_EXHAUSTED | 7727 / 4007 | 4377 / 2817 |
| Main stalls >=100 ms / >=500 ms | 48 / 30 | 99 / 52 |
| PlayerUnitDataExtension Panic started | 37 | 63 |

Dowody: linie 7037–7112, 7134–7166, 17346–17424, 17446–17480. Liczniki pipeline opisane są jako `EVENTS_NOT_UNIQUE_ACTIONS`; `special=0` dotyczy klasyfikacji ataków, nie dowodzi braku wszystkich aktywacji; `aborted` jest historycznym połączeniem niepełnej obserwacji i przerwania, nie wolno utożsamiać wszystkich z przerwanymi atakami. Raporty damage z klienta mogą pochodzić z nieprzypisanych działań: `UNKNOWN` nie oznacza zera obrażeń, ale nie jest też dowodem skuteczności automatu.

Zwróć uwagę, że łącznie wykryto 525 lokalnych raportów obrażeń melee, ale 0 przypisanych automatowi, a oba okresy mają `real_auto_melee_samples=0`. To zarówno problem małej liczby wykonanych automatycznych działań, jak i niewystarczającego powiązania wykonania z efektem. Nie rozwiązuj tego przez sztuczne przypisywanie wszystkich obrażeń do auto.

### 1.2. Obowiązkowe odtworzenie przykładowych incydentów z obu misji

- 07:13:21, pierwsza misja: `melee-collapse`, close=3, hp=0.79, toughness=0.22, już wtedy F/G=0. Problemy nie zaczęły się dopiero na końcu.
- 07:23:03.916 (5395–5396): `mutant_charged`, `dodge-request-preempt`, przewidywane TTI 0.061, dystans 2.23; żądanie 0.204 s przed zdarzeniem, potwierdzony wcześniejszy dodge sprzed 3.965 s. Rozdziel request, delivery, start i skutek.
- 07:23:15.470 (5453–5454): ponowny `mutant_charged`, rzeczywiście rozpoczęty dodge około 0.322 s wcześniej, ale złapanie nadal wystąpiło. Sam native start nie jest dowodem uniknięcia.
- 07:27:21 i 07:28:26: powalenia po okresach silnej presji melee; w flight recorder występuje brak bieżącego zagrożenia albo bardzo późny/heurystyczny odczyt. Wciąż zero F/G.
- 07:38:31 (12576–12588): krótka próba 4, obie zdolności z 39 próbkami ready_combat, nadal bez kandydata. Syringe odrzucone 39 razy przez slot-transition; Whip 38 razy jako no-useful-opportunity i raz defense-window.
- 07:47:03.949 (14908–14909): `mutant_charged`, dystans 0.97, TTI 0.035, `target=false`, `runtime=true`, `reject-not-local-impact146`. Brak niedawnego żądania. Bardzo ważny przypadek fałszywego odrzucenia rzeczywistego zagrożenia.
- 07:51:05.493 (15682–15683): `mutant_charged`, `native-dodge-in-progress`, dystans 1.06, TTI 0.035, dodge rozpoczęty 0.160 s wcześniej. Zweryfikuj, dlaczego bieżący ruch nie był skutecznym wyjściem z zagrożenia.
- 07:52:41.238 (15956): `netted`, latched trapper, dystans 11.20, `seen-not-active`, ostatni request 67.137 s wcześniej.
- 07:54:26 (16177 w okolicy): wysoka presja, HP 0.12, nadal zero kandydatów F/G, następnie powalenie.
- 07:57:25 (16655): `melee-collapse`, sześciu bliskich przeciwników, hp=0.39. 07:58:01 (16686): pięciu, hp=0.30, toughness=0.25. 07:58:03 (16691) powalenie, 07:58:27 (16792) dead.
- 07:59:08–10 (16910–16939): dwa potwierdzenia rozpoczęcia bloku, plan chainsword `heavy_1 > light_2 > light_1`, ale nie jest to dowód wykonania combo. 07:59:18 (16961): critical, dwóch bliskich, hp=0.10, toughness=0.24; 07:59:19 (16974) powalenie.
- 07:59:48 (17058): sześciu bliskich, 07:59:50 (17062) zmiana celu 1.7 m -> 2.2 m, 07:59:51.845 (17064) `netted`, trapper 1.94 m, `seen-not-active`. Dalej powalenia 07:59:58 i 08:00:31; 08:01:11 dead. Raport na końcu wciąż F/G=0.
- Końcowe fragmenty zawierają również zmiany focusu (`SMARTFOCUS65`, 07:59:28.468 false, 07:59:43.934 true, 07:59:46.344 false, 08:01:14.450 true), a wcześniej inne takie przejścia. Nie pomijaj okresów bez focusu, ale nie uznawaj ich bezwarunkowo za test automatyki przy aktywnej grze. Zweryfikuj, czy po powrocie focusu, respawnie lub zmianie misji stan właścicieli wraca natychmiast do poprawnego stanu.

W raportach nie używaj sztucznych wniosków o 100% skuteczności. Zdarzenie zagrożenia, wybrana akcja, zapis wejścia, natywny start, kontakt, obrażenia, efekt, rzeczywiste uniknięcie to różne etapy.

### 1.3. REV2 — dodatkowe ustalenia z ponownego odczytu całej sesji

Ponowne odczytanie 18 525 wierszy tekstu (narzędzie plikowe może liczyć także końcowy pusty wiersz jako 18 526) obejmuje również uruchomienie, wszystkie pięć prób, huby i zamykanie. Poniższe dodatkowe liczby pochodzą z jednorazowych podsumowań dwóch długich okresów, nie są sumą duplikowanych podsumowań na exit. W trzech krótkich próbach dodatkowo zarejestrowano 3 odrzucenia proximity_horde i 6 not_local; nie mieszaj ich z porównaniem dwóch długich misji.

| Licznik | km_heresy | core_research | Razem |
|---|---:|---:|---:|
| Rozważenia dodge | 435 | 430 | 865 |
| no_request | 405 | 422 | 827 |
| proximity_horde | 222 | 197 | 419 |
| not_local | 50 | 213 | 263 |
| preempt candidate / request | 16 / 13 | 14 / 0 | 30 / 13 |
| native dodge start | 8 | 3 | 11 |
| guard considered / no_plan / late / ready | 210 / 167 / 41 / 2 | 187 / 170 / 17 / 0 | 397 / 337 / 58 / 2 |
| guard inject / ACK (różny zakres) | 1150 / 65 | 281 / 14 | 1431 / 79 |
| hard_retry / 360 dodge / critical guard request | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |
| push i counter-attack (liczniki każdej z istniejących ścieżek) | 0 | 0 | 0 |
| melee_counter_frames / melee_counter_assist | 2787 / 14 | 3422 / 0 | 6209 / 14 |
| TARGET_TURN_REQUESTED | 4 | nie występuje w podsumowaniu | nie sumuj braku wpisu jako gwarantowanego zera |
| IO kanał raportów | 14863 | 19667 | 34530 |
| IO raporty lokalne | 945 | 601 | 1546 |
| lokalne melee_candidate reports / matched auto | 355 / 0 | 170 / 0 | 525 / 0 |
| incoming_reported (nie unikalne HP) | 3694 | 9322 | nie używaj jako bezpośrednio ubytku HP |

Źródła: linie 7037–7072, 7134–7165, 17346–17381, 17446–17477. Odrzucone rozważenia to nie liczba rzeczywistych ataków, a guard inject może obejmować wielokrotny hold. `ACK`, `native_started` i `CONTACT` mają różne zakresy i nie potwierdzają skutku w postaci uniknięcia obrażeń. Z tego względu nie obliczaj procentu skutecznie obronionych ciosów przez dzielenie ACK przez inject.

W logu oba długie podsumowania pokazują `critical_guard[candidate=0 requested=0]` mimo wielu `SMARTEMERGENCY58 grade=critical` (8 i 10). `SMARTMELEE49 R8` raportuje 308/204 calls, eligible=0, accepted=0; `rejected_native_action_unknown=97/27`. Są to konkretne przykłady ścieżek, które wymagają audytu dopuszczenia, a nie automatycznego wyłączenia ochrony. `SMARTAUTO146` raportuje counter_shots=0; ten licznik dotyczy konkretnego źródła natywnej obserwacji, nie można go traktować jako dowodu, że żaden strzelec nie został trafiony. `SMARTAIM GUIDE` tylko 398/1730 oraz 275/1414 arrivals/starts, lecz to liczniki prowadzenia, nie accuracy.

**Trapper:** pięć zdarzeń `netted`: linie 6143–6144 (07:28:15.431), 6770–6771 (07:33:24.653), 15717–15718 (07:51:11.350), 15955–15956 (07:52:41.238), 17063–17064 (07:59:51.845). Wszystkie pięć `seen-not-active`, `runtime=false`, `current=none/none`. Cztery mają latch Trappera; 07:51:11 ma latch Mutanta, czyli ostatni latch nie jest wiarygodnym jednoznacznym sprawcą siatki. Ostatnie żądanie dodge było stare lub brak świeżego potwierdzenia. Ostatni incydent jest w okresie, gdy okno było nieaktywne (od 07:59:46.340 do 08:01:14.448), zatem nie jest izolowanym dowodem nieskuteczności automatu przy aktywnym focusie; pozostałe przypadki wymagają analizy własnych okien focusu. Nie ignoruj ich jednak i nie przypisuj całej regresji focusowi.

**Hound:** podsumowanie `dog=0` w obu długich misjach, brak potwierdzonego `state=pounced` w całym pliku. Jest m.in. `knocked_down` z latch Hounda o 07:28:26.201 (6156, `seen-not-active`, `target=false`) oraz 07:39:30.419 (14016, `target=true`, odległość 32.43, runtime=false). Nie przypisuj tych powaleń Houndowi bez dowodu. Wymaganie skutecznej obrony przed Houndem jest pełnoprawnym wymaganiem funkcjonalnym użytkownika, niezależnie od braku potwierdzonego pounce w tym konkretnym logu.

**Poxburster:** w całym tekście jedynym dopasowaniem `burster|chaos_poxwalker_bomber` jest deklaracja `BURSTER_NATIVE_PUSH_ESCAPE` przy starcie (822). Nie ma zapisanego zdarzenia push/escape/explosion tego przeciwnika, zatem nie da się rzetelnie policzyć incydentów Poxburstera lub przypisać mu konkretnych obrażeń. Brak dowodu może wynikać z braku zdarzenia, jego niedopuszczenia lub warunkowego debug logowania. Zgłoszenie użytkownika o faktycznej nieskuteczności obowiązuje; zbadaj i popraw wykonanie oraz pomiar, nie wymyślaj przebiegu, którego log nie zawiera. Patrz nowe P0-D poniżej.

**Inne zdarzenia:** poza wymienionymi wcześniej stallami i błędami zasobów występuje 11 ostrzeżeń o niezarejestrowanym `rpc_resend_mission_seed_request`, osiem błędów title request/backend z retry, ostrzeżenia/rozłączenia sieci i brak `party_connection`, m.in. przy krótkich wejściach i przejściach. Zbadaj ich związek z resetem świata, focusu oraz ownerów; nie uznawaj automatycznie za błąd SmartDefense lub przyczynę całej regresji. Zakończenie `[Log end]` jest obecne; nie znaleziono błędu `[MOD][Smart...][ERROR]` wyjaśniającego całość. Zwykła cisza logu nie oznacza poprawności.

## 2. P0-A — SmartCombatCore: odzyskanie wspólnej koordynacji i pierwszeństwo gracza

Przed dokładaniem kolejnych polityk zbadaj istniejący przepływ wspólnych danych i arbitraż. Obecny system ma dużo decyzji, lecz mało skutecznych działań. Priorytety mogą się wzajemnie blokować, a niektóre odrzucenia mają charakter wspólny dla różnych modułów.

Pliki pierwszego wyboru (pełna ścieżka w `install/mods/SmartCombatCore/scripts/mods/SmartCombatCore/`):
- `SmartCombatInputArbitration.lua`, `SmartCombatInputRequests.lua`, `SmartCombatManualOverrides.lua`, `SmartCombatMeleeContracts.lua`
- `SmartCombatRuntimeHooks.lua`, `SmartCombatRuntimeServices.lua`, `SmartCombatSharedRuntime.lua`, `SmartCombatSharedState.lua`, `SmartCombatActionLifecycle.lua`
- `SmartCombatContextProvider.lua`, `SmartCombatThreatSelection.lua`, `SmartCombatThreatPrediction.lua`, `SmartCombatThreatGuards.lua`, `SmartCombatDodgeAxes.lua`, `SmartCombatTime.lua`
- `SmartCombatPerformanceBudget.lua`, `SmartCombatAbilityCompatibility.lua`, `SmartCombatMeleeEvidence.lua`, `SmartCombatNativeShotHooks.lua`, `SmartOutcomeBridge.lua`, `SmartCombatOutcomeVerifier.lua`, `SmartDamageEvidence.lua`.

Właściciel wejścia musi jednoznacznie odróżniać: fizyczny input użytkownika, delegowany input SmartMelee, syntetyczny input SmartDefense, SmartAiming i SmartAbilities, a także natywny stan akcji. Nie klasyfikuj syntetycznego LMB/RMB jako świadomej ręcznej blokady F/G. Nie dopuszczaj z kolei automatycznej akcji kosztem rzeczywistego ręcznego sterowania.

Prześledź każdą ścieżkę od sensora i decyzji przez autoryzację, parser, rzeczywisty natywny start aż do efektu. Wspólne lease/epoch/clock/slot/weapon powinny być świeże i spójne. Nie dopuść do wielokrotnej rejestracji, osieroconych holdów, oczekiwania na cudzy owner, błędnego resetu po zmianie broni, focusu, powrocie z menu, respawnie, wejściu/wyjściu z misji, przywróceniu kontroli i końcu akcji.

Rozdziel krytyczną reakcję na aktualne zagrożenie od opcjonalnej analizy przyszłego combo. Nie pozwól, aby kosztowne opcjonalne obliczenia jednego modułu permanentnie pozbawiały drugi moduł podstawowej możliwości działania. Nie usuwaj natywnych zabezpieczeń ani nie twórz nowego arbitra. Sprawdź prawdziwą drogę wywołania istniejących API, a nie tylko obecność ich definicji.

## 3. P0-B — SmartAbilities: napraw F/G, które nie działają wcale

To krytyczny defekt, nie temat do dalszego kosmetycznego strojenia.

### 3.1. Konkretny błąd Syringe w dostarczonym ZIP

W `SmartCombatAbilityCompatibility.lua:94–98` lista `no_switch_kinds12` NIE zawiera `dauntless_syringe`. W `equipment_transition12` (102–160), nieznany `action.kind` powoduje `return nil` w linii 153. W `api:equipment_transition12` (168–198) wynik mapuje się na `native-slot-transition-unknown12`, a `automation_slot12` odrzuca tę zdolność przed jej wykonaniem.

Natywny szablon `native_source/Darktide-Source-Code-1.14.3/scripts/settings/ability/ability_templates/dauntless_syringe_ability.lua` zawiera akcję `action_activate.kind="dauntless_syringe"`. Klasa `scripts/extension_systems/ability/actions/action_dauntless_syringe.lua` sprawdza dedykowany slot `slot_combat_ability` lub `slot_grenade_ability`; trzeba prześledzić jej relację z wyposażeniem i natywnym itemem Syringe. Jest to konkretny defekt statyczny w ZIP, zgodny z komunikatem logu. Nie zakładaj bez dodatkowego dowodu, że każdy runtime reject pochodził z tej jednej gałęzi; inne returny w liniach 172/178 mogą dawać ten sam kod.

Napraw właściwą klasyfikację tego natywnego rodzaju, a nie ogólne pomijanie walidacji nieznanych akcji. Prześledź cały natywny przebieg wybranego F/G, dedykowany przedmiot, equip, target_ally, wybór close/lunge, użycie, koszt Faith, efekt u odpowiedniego członka drużyny i powrót do poprzedniego wyposażenia. Nie fałszuj samoleczenia, jeżeli natywna akcja wymaga sojusznika; zweryfikuj wersję i talenty.

### 3.2. Whip i polityka agresywnego użycia

Raporty SMARTFG144: linie 7082–7094 i 17391–17403.
- Syringe: `native-slot-transition-unknown12` 1257 + 1569; gotowe próbki bojowe 1217 + 1307; zero kandydatów.
- Whip: `no-useful-opportunity` 1270 + 1262; `MANUAL_OWNER` 687 + 615; gotowe próbki bojowe 1920 + 1606; zero kandydatów.
- Oba rodzaje także w krótkich wejściach zachowują się tak samo.
- `ready_seconds` ma zakres próbkowanego bieżącego/ostatniego kontekstu, nie traktuj jako pełnego czasu gotowości.
- 74 ostrzeżenia Wwise o `play_dauntless_ability_pray_explosion_husk` nie są dowodem użycia lokalnego F/G; mogą dotyczyć husków/innych postaci.

W `SmartAbilitiesPolicy.lua:916–945` `faith_opportunity143` dla Whip wymaga prawidłowego `whip_range143`/`whip_dot143` i istotnego celu lub co najmniej dwóch niekontrolowanych przeciwników w stożku. W `candidate`, linie 949–955, dynamiczne abilities mają bezwarunkowe odrzucenie `s.attack_hold or s.block_hold => MANUAL_OWNER`. Zweryfikuj źródła obu flag przed i po arbitrażu; obecna blokada jest podejrzana przy delegowanym melee/auto-fire. W linii 1785 ogólne agresywne `Resource142.proactive` wyklucza `def.faith_action`. Zapewnij równoważną, dostosowaną do Faith politykę aktywnego wykorzystania, nie sztuczne odpalenie przy każdej gotowości.

W `SmartAbilitiesActionCoordinator.lua` sprawdź odczyt wariantu Whip po talentach (około 600–620 i 683–700), faktyczny stożek, zasięg, współrzędne celów, nabycie danych, `automation_slot12` (890–913), gotowość, właściwe źródło kosztu, natywny slot i wykrycie okazji. W `SmartAbilitiesPolicy.lua:611–627` sprawdź filtr `usable`, dystans i dot; bardzo bliskie zagrożenie i presja nie mogą znikać na skutek wadliwego sensora. Przy Syringe przeanalizuj wybór sojusznika `syringe_ally143` w Coordinator (około 1205–1316).

Doprowadź do rzeczywistego wykonania F/G. W stanach, w których zdolność jest natywnie dostępna i przynosi konkretną korzyść, automat ma móc użyć jej w trakcie normalnej walki, przy delegowanym ataku oraz w kryzysie. Zajętość natywnej akcji respektuj, ale wykorzystuj najbliższe rzeczywiste legalne okno, nie czekaj na idealny stan, który w walce nigdy nie występuje. Przy rzeczywistym ręcznym sterowaniu gracz zachowuje kontrolę. Nie próbuj omijać niemożliwego natywnego startu.

### 3.3. Pliki odpowiedzialne

`SmartAbilities/`:
`SmartAbilitiesPolicy.lua`, `SmartAbilitiesActionCoordinator.lua`, `SmartAbilitiesResource.lua`, `SmartAbilitiesSensors.lua`, `SmartAbilitiesUsageContext.lua`, `SmartAbilitiesCombatDecisions.lua`, `SmartAbilitiesCadence.lua`, `SmartAbilitiesInputCommit.lua`, `SmartAbilitiesInputRuntime.lua`, `SmartAbilitiesNativeSettlement.lua`, `SmartAbilitiesOutcomeVerifier.lua`, `SmartAbilitiesRetry.lua`, `SmartAbilities_data.lua` i lokalizacja tylko jeśli faktycznie potrzebne.

`SmartCombatCore/`:
`SmartCombatAbilityCompatibility.lua`, `SmartCombatAbilityPetState.lua`, `SmartCombatInputArbitration.lua`, `SmartCombatInputRequests.lua`, `SmartCombatManualOverrides.lua`, `SmartCombatActionLifecycle.lua`, `SmartCombatRuntimeHooks.lua`.

`SmartPetCommander` tylko przy rzeczywistych kolizjach F/G i istniejących właścicielach zdolności companion. Testowana Siostra nie miała commandable companion, więc jej zerowych liczników pet nie uznawaj za defekt pet.

Zasady obowiązujące dla WSZYSTKICH klas i wszystkich F/G:
- Odnawialne F i G wykorzystuj agresywnie przy rzeczywistej korzyści; nie trzymaj ich przez większość misji w gotowości.
- Odnawialne wieloładunkowe zdolności, Cybermastiff itd. zachowują wcześniej uzgodnione zasady rezerwy ostatniego ładunku i wyjątku awaryjnego; pełny zapas powinien być wykorzystywany, by nie marnować regeneracji.
- Faith jest wspólną pulą. Koszt, regenerację, pauzy, talenty, aktywny buff i możliwości czytaj z rzeczywistej gry. Nie zakładaj osobnego cooldownu dla F i G.
- Whip ma realnie odpowiadać na korzystny bliski kontakt, zagrożenie, presję grupy, istotnego pojedynczego przeciwnika, a nie wyłącznie statystycznie dużą grupę.
- Syringe ma wykonywać legalne działania wspierające/ratunkowe przy rzeczywistej potrzebie i odpowiednim celu, a nie wydawać Faith na niepotrzebne akcje.
- Zachowaj wszystkie sześć umiejętności Dauntless: Prayer, Holy Grenade, Whip, Banner, Buff Drone, Syringe; zweryfikuj obie pozycje F/G, właściwe talenty i właściwy owner. Nie ogranicz poprawki do pary użytej w tym logu.
- Przejście: decyzja -> request -> accepted -> input -> native start -> native resource/effect -> zakończenie -> odtworzenie poprzedniego stanu. Loguj konkretną przyczynę każdego zatrzymania. Zero native starts przy tysiącach ready i rzeczywistej presji jest niedopuszczalne jako „gotowa implementacja”.

## 4. P0-C — SmartMelee: przywrócenie skutecznego podstawowego ataku i bardzo bliski kontakt

Nie zaczynaj od ponownego katalogowania 670 zamachów. Najpierw ustal, dlaczego lokalny automat rzadko przechodzi od planu do natywnego ataku, i czy sensor poprawnie widzi przeciwnika znajdującego się tuż przy postaci. W obu głównych misjach aktywnym szablonem melee był `chainsword_2h_p2_m1`; to podstawowy przypadek regresji, nie jedyny docelowy przypadek.

W `SmartMeleeTargetGeometry.lua` widać konkretne miejsca wymagające kontroli:
- 282–286: odległość >0.10 i test forward dla grupy.
- 369–384: przy d<0.1 geometria podstawowego celu staje się nieznana.
- 408–414: dodatkowi przeciwnicy dopuszczeni od dist>=0.18 i przy konkretnym forward bearing.
- Są to odległości od obliczonego origin/kamery, nie dowód, że realny przeciwnik zgłoszony przez użytkownika został odrzucony dokładnie przez te progi. Jednak przy bardzo bliskim kontakcie, kolizji brył i wyprzedzaniu kamery trzeba zweryfikować tę ścieżkę.

W `SmartAimingMeleeAssist.lua:195–213` kandydat jest odrzucany przy nieprawidłowym dystansie i niektórych kątach; przy 519–548 ochrona natywnej fazy i wyniki sweep mogą wstrzymać obrót. Sprawdź, czy nie ma sytuacji „cel jest w zasięgu, ale nigdy nie otrzymuje prawidłowego kierunku/ataku”, oraz czy `native-sweep-already-covers-target` odpowiada rzeczywistemu osiągalnemu celowi, a nie tylko oszacowaniu. W `SmartMeleeAttackExecutor.lua:500–542` i 1336–1365 zweryfikuj ścieżkę owner cleanup, sprint, reset przez blok i natywną bramkę kolejnego ataku. Istnieje syntetyczny `smart-melee-block-cancel`; nie zakładaj, że wszystkie niechciane bloki pochodzą z niego.

Wymagana poprawa:
- Samodzielny automat ma potrafić legalnie wyprowadzić kolejne podstawowe ataki na prawidłowego przeciwnika, także stojącego niemal w styku z postacią, bez wymogu ciągłego ręcznego LMB.
- Użyj natywnie dostępnych granic/hitzone, zasięgu i geometrii kontaktu. Nie odrzucaj w całości bliskiego zagrożenia tylko dlatego, że wektor do punktu root jest zbyt krótki, kąt zdegenerowany albo głowa poza klasycznym stożkiem; nie dziel przez zero i nie deklaruj trafienia przez nieznaną geometrię. Dobierz legalny, osiągalny punkt i akcję.
- Odróżniaj odległość od kamery, pozycję ciała, powierzchnię hitzone i rzeczywisty zasięg zamachu. Rozpoznawaj bliski kontakt z przodu, boków i tyłu w ramach istniejącego wspólnego sensora. Wąski FOV dla zwykłego aim assist nie może unieważniać istnienia natychmiastowego zagrożenia.
- Usuwaj błędne veto/ponawianie planów, które nie prowadzą do działania. Jeśli złożony planer nie ma wiarygodnego optymalnego combo, nadal może wykonać istniejącą, legalną podstawową akcję z natywnego grafu, o ile odpowiedni owner, stan i cel są potwierdzone. Nie buduj drugiego silnika ani obejścia natywnych bramek. Nie używaj UNKNOWN jako zgody na trafienie.
- Po zakończeniu ataku od razu podejmuj kolejną korzystną decyzję w natywnym oknie. Nie opóźniaj podstawowego ruchu dla opcjonalnego przeliczania wielu przyszłych kombinacji. Nie zostawiaj przeterminowanych planów, holdów i anulowań.
- Combo ma być rzeczywiście używane, nie tylko raportowane: light/heavy/special, push/follow-up, przejścia i powtarzalność. Dobór zależy od natywnych właściwości Mk, aktualnej grupy, pancerza, zasięgu, czasu do trafienia, dostępnych zasobów i przewidywanej wartości. Nie stosuj sztucznie identycznej sekwencji dla wszystkich broni.
- Dokończ rozpoczęte legalne zamachy, również długie i ciężkie, jeżeli nie występuje istotna bieżąca konieczność obrony. Chwilowa utrata celu nie uzasadnia automatycznego bloku/resetu. Nie przedłużaj bezużytecznego charge/hold.
- Zamiast permanentnej defensywy umożliwiaj skuteczną ofensywę, zachowując możliwość natychmiastowej reakcji na rzeczywiste zagrożenie.
- Po uwolnieniu, podniesieniu, zmianie broni, respawnie, ręcznej interwencji lub powrocie focusu automat ma odzyskiwać zdolność prawidłowego ataku bez starych blokad.

Pliki do prześledzenia w `SmartMelee/`:
`SmartMelee.lua`, `SmartMeleeTrigger.lua`, `SmartMeleeAttackExecutor.lua`, `SmartMeleeNativeInputPrimitives.lua`, `SmartMeleePlanLifecycle.lua`, `SmartMeleeTargetGeometry.lua`, `SmartMeleeReach.lua`, `SmartMeleeThreatContext.lua`, `SmartMeleeCombatScene.lua`, `SmartMeleeCombatPlanner.lua`, `SmartMeleeCombatDecisions.lua`, `SmartMeleeDecisionEngine.lua`, `SmartMeleeNativeActionGraph.lua`, `SmartMeleeNativeChainRouting.lua`, `SmartMeleeChainSearch.lua`, `SmartMeleeTTKPlanner.lua`, `SmartMeleeNativeDamageCache.lua`, `SmartMeleeActionTiming.lua`, `SmartMeleeChargeAndExecutionState.lua`, `SmartMeleeSwingTelemetry.lua`, `SmartMeleeMotion.lua`, `SmartMeleeTempo.lua`, `SmartMeleeEconomy.lua`, `SmartMeleeNativeCoverage.lua`.
W `SmartAiming/`: `SmartAimingMeleeAssist.lua`, `SmartAimingMeleeSweep.lua`, `SmartAimingMeleeTrigger.lua`, `SmartAimingTargetSelection.lua`.
W Core: `SmartCombatMeleeContracts.lua`, `SmartCombatMeleeEvidence.lua`, `SmartCombatInputRequests.lua`, `SmartCombatInputArbitration.lua`, `SmartCombatThreatSelection.lua`, `SmartCombatPerformanceBudget.lua`.

Telemetria: sprawdź korelację exact native contact i raportów klienta. Dla sytuacji, gdzie serwerowego efektu nie można powiązać, zachowaj UNKNOWN; raportuj oddzielnie faktycznie obserwowany native start, natywny kontakt, lokalny raport obrażeń i udowodniony efekt automatu. Wskaźniki `matched_auto=0`, `special=0` i `aborted` nie wystarczą jako samodzielna diagnoza.

### 4.1. REV2 — bez minimalnej odległości jako warunku kwalifikacji przeciwnika

Usuń sztuczny dodatni próg minimalnej odległości jako warunek istnienia lub dopuszczenia prawidłowego celu melee. Dotyczy między innymi `SmartMeleeTargetGeometry.lua:284,371,376,410`, `SmartAimingMeleeAssist.lua:195–213`, `SmartAimPriority.lua:30` oraz wszystkich dalszych konsumentów distance/normalizacji. Rozróżnij zero lub bardzo mały dystans od błędnej, NaN/nieskończonej lub brakującej danej. Nie zamieniaj 0.10 na 0.01 i nie kończ zadania. Epsilon ma służyć wyłącznie bezpiecznemu liczeniu kierunku, kąta i normalizacji, nie odrzuceniu przeciwnika. Przy rzeczywistym kontakcie/nałożeniu hitzone użyj wiarygodnej natywnej geometrii lub istniejącego modelu osiągalności; jeżeli wektor jest nieokreślony, sam cel pozostaje ważny, a owner wykorzystuje legalną reakcję niewymagającą tego konkretnego obliczenia. Nie deklaruj zasięgu, widoczności ani trafienia bez potwierdzenia.

Sprawdź `decision_forward_extras`, `decision_targets`, `_melee_flat_geometry146`, `primary_target_next22`, `frontier_geometry28` oraz `secondary_rank_next15` w `SmartMeleeTargetGeometry.lua`. Sprawdź także skan sąsiadów i realne natywne ograniczenie maksymalnego zasięgu dla konkretnego Mk, a nie jeden arbitralny promień. Szczególnie brak celu z kamery/root nie może unieważnić aktualnego zagrożenia obronnego. Przy jednym przeciwniku bez sensownego combo nie czekaj na idealną analizę kilku akcji: doprowadź dostępną podstawową legalną akcję do wykonania, potem kontynuuj istniejący graf.

Wymagaj działania zarówno po bezczynności gracza jak i podczas jego ręcznego ataku. Bez fizycznego LMB nie ma być potrzebna dodatkowa aktywacja sensora lub planera, jeżeli automatyka jest jawnie włączona. Zweryfikuj sytuacje: 0–10 cm względem używanego punktu, 10–18 cm, normalny zasięg, bok i tył, przy ścianie, kilka brył jednocześnie, po chwilowym stracie informacji, powrocie focusu i uwolnieniu. Zachowaj prawdziwe bariery natywnej mechaniki. Raportuj pojedynczy powód rzeczywistego odrzucenia, a nie ukrywaj braku akcji za nazwą `UNKNOWN`.

## 5. P0-D — SmartDefense, obrót, sprint i rzeczywista reakcja na zagrożenia

### 5.1. Mutant, Trapper i pozostałe disablery

W `SmartDefenseCombatDecisions.lua:3680–3693`:
- `disabler_path = rec.hard_disabler==true and rec.intersects==true`
- warunek odrzuca przy `rec.target_me==false` również przypadki, w których wiarygodna kolizja/path mogłaby niezależnie wykazać rzeczywiste lokalne zagrożenie.

Przypadek 07:47:03.949 daje dokładnie `reject-not-local-impact146`, `target=false`, aktywny close window i złapanie. To konkretne miejsce do zweryfikowania. Nie zamieniaj każdego pobliskiego Mutanta w fałszywy alarm. Rozróżnij potwierdzone zagrożenie innego gracza, brak/nieaktualną replikację targetu, wiarygodny lokalny przebieg natywnego zagrożenia i niespójny snapshot. Popraw klasyfikację na podstawie natywnych danych, a nie usuwania wszystkich veto.

W pierwszej i ostatniej misji wystąpiły zarówno zbyt późne/brakujące żądania, jak i złapanie już po rzeczywistym rozpoczęciu dodge. Sprawdź całą ścieżkę od sensora do natywnego efektu: rozpoznanie aktywnej fazy, świeżość danych, `seen-not-active`, TTI, request, preempt, input, osie, teren, cooldown, faktyczny ruch, dalsze istnienie zagrożenia. Nie traktuj `native-dodge-in-progress` jako dowodu, że zagrożenie zostało usunięte. Jeżeli sytuacja nadal jest niebezpieczna i gra pozwala na kolejną legalną reakcję, dokonaj ponownej oceny, nie powtarzaj bezmyślnie tego samego inputu.

W logu podsumowanie ostatniej misji pokazuje `considered=430`, `no_request=422`, `not_local=213`, `proximity_horde=197`, `preempt[candidate=14 request=0]`, 6 nowych requestów, 3 native starts, 3 expired. Sprawdź każdy dominujący powód w odpowiednim kontekście. `proximity_horde` nie musi oznaczać konieczności dodge; samo istnienie bliskiego przeciwnika nie uzasadnia ciągłych uników. Chodzi o trafną reakcję, a nie zwiększenie licznika.

### 5.1a. REV2 — pełne zabezpieczenie disablerów i koniec bezczynności pod presją

Trapper, Mutant, Hound i Poxburster to obowiązkowa część P0, nie opcjonalny przyszły batch. W dwóch głównych misjach obserwujemy 4 `mutant_charged`, 5 `netted`, zero udowodnionych pounce Hounda, brak oddzielnej telemetrii Poxburstera, 23 zdarzenia knocked_down i 3 dead. Właściwa reakcja to rzeczywisty wynik w grze, nie samo przyjęcie requestu.

- `SmartDefenseTrapper.lua:12–76`: prześledź `tti`, `flight`, `should_dodge`, brak danych native shoot clock, świeżość i warunki committed/intersects, a następnie wszystkie konsumujące je ścieżki w `SmartDefenseCombatDecisions.lua` i Core. Pięć faktycznych sieci w logu nigdy nie zostało ujęte jako aktualna aktywna akcja. Ustal, czy klient odczytuje właściwy stan i potrafi zareagować wcześniej, oraz czy sygnał projektile/akcji nie jest tracony przez skan, zmianę celu lub arbitraż. Nie utożsamiaj ostatnio widzianego disablera ze sprawcą. Nie wymuszaj fałszywych uników na podstawie samej nazwy przeciwnika.
- `SmartDefenseDisablerWindow.lua:40–110,119–270`: klasyfikacja Hound/Mutant, `non-attack-leaf`, `windup-not-at-player`, `no-current-attack-evidence`, fazy, natywne eventy, brak danych i wznowienie obserwacji. `SmartDefenseCombatDecisions.lua:3684–3692` zawiera sprzeczność: nawet prawdziwy `disabler_path` nie chroni przed odrzuceniem, gdy `target_me==false`. Popraw zależność między aktualnym path/intersection a flagą targetu; nie utożsamiaj niepełnej replikacji z bezpieczną sytuacją. Potwierdzone zagrażające przecięcie nie może być ignorowane tylko z powodu flagi celu. Nadal odróżniaj faktycznie nieszkodliwy atak na innego gracza.
- Wszystkie rodziny: istniejący owner musi ocenić legalne dostępne akcje, również F/G, obronę, pchnięcie lub przerwanie przeciwnika, gdy gra na to pozwala. Jeżeli wybrana reakcja jest niemożliwa albo nie dochodzi do natywnego startu, usuń martwy stan tej transakcji i oceń inną aktualnie dostępną reakcję. Nie traktuj `dodge in progress` jako gwarancji usunięcia zagrożenia. Nie wymagaj wyłącznie idealnego przewidywania przyszłego wyniku, nie powtarzaj bezmyślnie inputów.
- `SmartDefenseCombatDecisions.lua:3713–3720` odrzuca proximity-horde-pulse jako powód dodge. Sam bliski przeciwnik nie uzasadnia spamu uników, ale ten heurystyczny filtr nie może wyłączyć całej odpowiedzi obronnej, szczególnie gdy faktyczne obrażenia/presja i dostępne ruchy wskazują konieczność reakcji. Zbadaj 419 odrzuceń, 337 no_plan, 58 late, 2 ready, brak krytycznej ścieżki i brak push/counter. Popraw natywne dopuszczenie obrony, uwzględnij inną legalną akcję zamiast powtarzania bezużytecznego bloku. Użytkownik nie chce permanentnej obrony ani stania bezczynnie w hordzie.

### 5.1b. REV2 — Poxburster: napraw istniejącą ścieżkę Push/Escape i reakcję ograniczającą szkodę

W dostarczonym ZIP-ie istnieje `SmartDefenseBursterWindow.lua` (554 linie), więc nie buduj nowej konkurencyjnej polityki. Zweryfikuj, czy jest faktycznie zainstalowana i wywoływana. `SmartDefenseCombatDecisions.lua:5354–5362` zapisuje `_sd_burster27_installed` i powód instalacji, ale sama deklaracja build przy starcie nie potwierdza aktywacji helpera. `SmartDefenseBursterWindow.lua:12–25` ma zależność od native settings; 32–59 od kompletnego kontekstu i świeżości; 81–102 emituje szczegółowe eventy do flight recorder tylko przy `SmartDefense debug=true` oraz dostępnym `_sg_flight_event`. Niezależnie od debug trzeba mieć lekki licznik rzeczywistych przypadków i terminalnych decyzji. Nie włączaj ciężkiego debug dla każdej klatki.

Najważniejsze blokery do sprawdzenia i usunięcia błędnych zależności:
- `escape()` 214–272 wymaga gotowości dodge, projekcji ruchu, świeżości captured axes, właściwej geometrii oraz przejścia preflight. Neutralne osie przy odłożonej klawiaturze nie mogą być uznawane za brak ruchu uniemożliwiający wszystkie legalne reakcje. Rozróżnij neutralny fizyczny input od faktycznego braku wiarygodnych danych i od jawnej komendy gracza.
- `plan()` 307–395: jeśli `escape()` zwróci nil, linia 331 kończy całą decyzję przed oceną push. Linie 336–342 również zatrzymują ocenę push z powodu pending dodge/post-lock; 345–386 wymagają całego zestawu dowodów fazy, fuse, contact, closing i okna. Rozdziel realne natywne ograniczenia pchnięcia od możliwości późniejszej ucieczki. Nie wykluczaj wszystkich innych legalnych akcji tylko dlatego, że pełnego wyjścia poza obszar obrażeń nie da się zaplanować lub dowieść. Brak możliwości bezpiecznego push nie oznacza braku możliwości ograniczenia skutków wybuchu; brak pełnego modelu ucieczki nie jest sam w sobie powodem, aby pominąć natywnie dostępną, korzystną reakcję. Jednocześnie nie wykonuj pchnięcia, które według wiarygodnego stanu gry zwiększy ryzyko, ani nie zakładaj gwarantowanego stagger/knockback.
- `tick()` 420–453 zależy od `mod._summary.direct_dodge` i od aktualnej fazy. Sprawdź, czy istotny Poxburster nie znika z tej jednej wybranej obserwacji przed przekazaniem do istniejącego ownera i czy właściwa reakcja jest rozpatrywana także z bliska. `tick()` 503–533 oraz `_choose_dodge_direction` 535–543 uzależniają dalsze wykonanie od `escape()`; odrzucona pełna ścieżka nie powinna bezwarunkowo odbierać możliwości legalnego ruchu ograniczającego obrażenia. Nie kończ na `NO_SAFE_ACTION_PROVEN`, jeżeli istnieje wiarygodna korzystna reakcja o niepełnej skuteczności. Rozróżnij pełne uniknięcie, ograniczenie ekspozycji, brak legalnej akcji i nieznany wynik.
- Sprawdź wszystkie definicje i konsumentów `_burster_push_profile_proven97`, `_request_ranged_push`, `_target_in_push_cone`, `_geometry_clear`, `_sd_burster_plan27`, `_sd_burster_commit27`, `_sd_burster_tick27`, `_sd_burster_radial27`, `_sd_burster_escape27`, `_sd_burster_push_input27` i `_choose_dodge_direction`. Przejdź do istniejącego wykonawcy Core; nie dopisuj drugiego ownera push/dodge. Zweryfikuj natywne możliwości aktualnej broni, legalny dystans/kąt, stamina, czas, aktualną fazę oraz rzeczywisty skutek. Wykonanie push nie oznacza, że wybuch już nie zagraża.

Wymagany wynik: Poxburster wykryty w odpowiednim czasie, możliwa i uzasadniona reakcja wykonana, po pchnięciu dalsza ocena zagrożenia, a gdy pełna ochrona nie jest możliwa — dostępna legalna reakcja ograniczająca obrażenia, zamiast pasywnej śmierci. Uwzględnij brak idealnych danych, brak pełnego miejsca do ucieczki, brak gotowego dodge, broń melee oraz broń dystansową z odpowiednią natywną możliwością. Nie deklaruj pełnego uniknięcia ani pchnięcia, którego nie potwierdza gra. Nie strzelaj automatycznie do Poxburstera, jeżeli jego eksplozja zaszkodzi lokalnej postaci lub drużynie; zachowaj istniejące native/team-safe zasady.

Logowanie per epizod: widziany/kwalifikowany, stan/faza, dostępna akcja, przyczyna odrzucenia, request, input, native start, obserwowany kontakt/stagger, wybuch, rzeczywiste obrażenia i ich przypisanie lub UNKNOWN. Potwierdź działanie push i ograniczanie szkody w osobnych scenariuszach. Brak wpisów Poxburstera w tym logu nie jest podstawą do oznaczenia go jako PASS.

### 5.2. Sprint, blok od tyłu i kontrola ręczna

Użytkownik chce biec, a automat nie może przeszkadzać bezużytecznym blokowaniem. Przy fizycznym sprincie:
- Nie wymuszaj zwykłego bloku, resetu combo, ataku, obrotu ani zwolnienia, jeżeli gracz świadomie ucieka i dana automatyczna akcja nie daje rzeczywistej korzyści.
- Nie zakładaj, że blok od tyłu jest zawsze niemożliwy: sprawdź natywną mechanikę kąta, staminy, faktycznego zablokowania ciosu, utraty prędkości i wyników. Gdy blok nie poprawi bieżącej sytuacji, nie przerywaj sprintu. Realne, pilne zagrożenie obsługuj tylko legalnymi akcjami, które faktycznie pomagają.
- Po ustąpieniu obrony zwalniaj wyłącznie syntetyczny hold. Nigdy nie kasuj fizycznego Shift/RMB/WASD; nie pozostawiaj starego auto-holdu.
- Sprawdź fizyczny zamiar sprintu już przed natywnym przejściem w `sprinting`, bo gate czekający dopiero na stan `sprinting` może nie zabezpieczyć rozpoczęcia biegu.
- Przeanalizuj istniejący sprint exit kontrakt `SmartCombatMeleeContracts.lua:67–91`, `SmartMeleeTrigger.lua` sprint_preflight i `SmartMeleeAttackExecutor.lua:528–542`. Sprawdź także SmartDefense i SmartSupport, które mogą mieć niezależne decyzje o bloku i ochronie reload.
- `reload_sprint_blocked=245/137` dotyczy SmartSupport/reload guard, a nie dowodzi, że dokładnie te zdarzenia są tylnym blokiem melee. Mimo to prześledź `SmartSupportConsumableTransactions.lua` (`note_raw_sprint_input`, `raw_sprint_is_held`, `arm_sprint_resume`, `mark_sprint_blocked`) i `SmartSupportResourcePolicies.lua`, by ustalić czy jawny sprint gracza nie jest niepotrzebnie blokowany podczas ochrony przeładowania. Nie likwiduj pożytecznej ochrony reload wbrew ustalonym wymaganiom; napraw konflikt z rzeczywistą intencją i bezpiecznym natywnym przejściem.

### 5.3. Moduły do zmian

`SmartDefense.lua`, `SmartDefenseCombatDecisions.lua`, `SmartDefenseDisablerWindow.lua`, `SmartDefenseTrapper.lua`, `SmartDefenseAttackTaxonomy.lua`, `SmartDefenseAttackFamilyAdaptation.lua`, `SmartDefenseLearningModel.lua`, odpowiednio istniejące `SmartDefenseBursterWindow.lua` / `SmartDefenseCaptainWindow.lua` przy udowodnionym związku.

Core: `SmartCombatThreatSelection.lua`, `SmartCombatThreatPrediction.lua`, `SmartCombatThreatGuards.lua`, `SmartCombatThreatTypes.lua`, `SmartCombatSurvival.lua`, `SmartCombatDodgeAxes.lua`, `SmartCombatInputArbitration.lua`, `SmartCombatInputRequests.lua`, `SmartCombatManualOverrides.lua`, `SmartCombatMeleeContracts.lua`, `SmartCombatTime.lua`.

SmartMelee: `SmartMeleeTrigger.lua`, `SmartMeleeAttackExecutor.lua`, `SmartMeleeThreatContext.lua`, `SmartMeleeCounterTiming.lua`. SmartAiming: istniejący owner kamery i melee aim. SmartSupport: wyłącznie konkretne problemy sprint/reload/consumable owner.

## 6. P0-E — SmartAiming: priorytet bliskiego zagrożenia, obrót i hard lock semi/single-shot

### 6.1. Priorytety i współdziałanie

Najważniejsze jest aktualne, rzeczywiste zagrożenie. Nie może istnieć sytuacja, w której SmartAiming kontynuuje serię oddzielnych strzałów do zwykłego odległego celu, podczas gdy w bezpośrednim kontakcie gracz jest atakowany, a inne moduły nie potrafią zareagować. Nie wystarczy wyliczyć wyższy priorytet celu — musi on wpłynąć na wspólnego ownera, przerwanie niekorzystnego automatycznego holda w dozwolonym oknie i przekazanie sterowania odpowiedniej akcji.

`SMARTCLOSE146` pokazuje pewne przełączenia (np. 07:58:02 z 22.1 m na 2.2 m, 07:59:50 z 1.7 na 2.2 m). Nie dowodzi to pełnej obsługi najbliższych zagrożeń. W obu misjach `melee_while_ranged=164/168`. Sensor musi uwzględniać aktualne zagrożenie także poza zwykłym stożkiem celowania, bez wymuszania dowolnego obrotu o 180 stopni, nadmiernego przeskakiwania i ignorowania ręcznego kierunku gracza. Przy zmianie sytuacji wybierz istniejącą legalną reakcję; nie wprowadzaj nowego domyślnego automatycznego przełączania broni. Jeśli istniejąca opcja gry/modu dopuszcza zmianę, zachowaj ustalony zakres i pierwszeństwo gracza.

Sprawdź `SmartAimingTargetSelection.lua:1000–1075`: porównanie incumbent/candidate, stickiness, urgent threat, FOV i świeżość odczytu. Właściwy cel musi najpierw zostać zauważony, nie tylko wygrywać punktację w zbiorze, z którego bardzo bliski przeciwnik już wypadł.

### 6.1a. REV2 — karabiny, strzelcy i samodzielny obrót do właściwego celu

SmartAiming dla karabinów i innych właściwych natywnych trybów dystansowych ma skutecznie odpowiadać na aktualny ostrzał i eliminować dostępnych strzelców, zanim rozpoczną ostrzał, gdy gra daje taką możliwość. Nie może ograniczać się do aktualnie najbliższego celownika lub reagowania dopiero po otrzymaniu obrażeń. Nie chodzi o bezwzględne pierwszeństwo każdego odległego strzelca nad realnym zagrożeniem kontaktowym. Rozpoznaj cel zgodnie z rzeczywistą sytuacją, właściwościami broni, dostępnością legalnego strzału i natywną reakcją obronną. Nie zmieniaj natywnych obrażeń, mechaniki trafień, spread, amunicji lub szybkostrzelności. Wymagaj faktycznej skuteczności w grze, a nie zmiany samego score.

W dostarczonym ZIP-ie `SmartAimPriority.lua:35–76` rozpoznaje shooter, sniper, disabler itd. `SmartAimPriority.lua:163–193` zawiera natywne klasy priorytetu, część zależy od potwierdzonej native ranged action/LOS; `195–225` klasyfikuje okno odpowiedzi i może zwrócić UNKNOWN przy brakującym TTI/efekcie. Zweryfikuj, czy użyteczny kandydat prewencyjny nie jest odrzucany z powodu braku pełnego dowodu, że już rozpoczął strzał, oraz czy istniejące korzyści nie giną w końcowym selektorze, FOV, stickiness, aktywacji, firegate lub owner arbitration. `SMARTAUTO146 counter_shots=0/0`, `SMARTAIM GUIDE starts/arrivals=1730/398,1414/275` i 207/151 switches to sygnały do audytu, a nie statystyki realnych trafień/uniknięć strzału.

Obrót do przeciwnika jest podstawowym wymaganiem autonomicznej walki zarówno melee, jak i dystansowej. Sprawdź `SmartAimingTargetSelection.lua:199–260` (`rear360_permission`), `383–655` (`rear360_candidate`), `657–698` (`_rear360_prefer146`) oraz `SmartAimingMeleeAssist.lua:195–213,292–315,519–580`. Istnieje odrębna ścieżka rear360, ale m.in. może odrzucać przy fizycznym/manual attack, ADS, trybie, release, braku wiarygodnej geometrii albo uprawnienia. Rozdziel syntetyczne i rzeczywiste fizyczne wejścia, prawdziwą jawnie wybraną politykę uprawnień od błędnej/niepotrzebnej bramki obliczeniowej, i popraw ciągłość aktualnej ścieżki. Nie usuwaj istniejących ograniczeń związanych z rzeczywistym uprawnieniem/ustawieniami, nie obchodź spectator/trust/trybów gry, nie wymuszaj sterowania poza aktywnym gameplay. W dozwolonym trybie autonomicznym, przy neutralnym wejściu, ważny cel z boku lub tyłu nie może zostać ignorowany tylko dlatego, że kamera wskazuje przód lub zwykłe aim-assist FOV jest małe. Skuteczna odpowiedź ma rzeczywiście przejść do istniejącego ownera kamery, a następnie legalnej akcji. Nie twórz drugiego systemu obrotu.

Wymagaj stabilności celu w obrębie jednej wykonywanej akcji, ale nie trwałego locka na mało istotnym celu, gdy aktualne zagrożenie wymaga innej reakcji. Rozróżnij dozwolone aktywne obracanie przy automatyce bez wejść od współpracy z fizycznym ruchem myszy. Weryfikuj rzeczywiste zachowanie: jeden cel z przodu/boku/tyłu, strzelec przygotowujący ostrzał, strzelec już atakujący, drugi strzelec, bliski wróg w trakcie ADS, zasłonięty cel, manual takeover i aktualna obrona. Licz potwierdzone zdarzenia, a nie sam kąt obrotu lub liczbę wybranych celów.

### 6.2. Kusza i wszystkie natywnie półautomatyczne/jednostrzałowe tryby

Nie ograniczaj poprawki do jednego Mk. W referencyjnym natywnym `crossbow_p1_m1.lua` oba tryby `action_shoot_hip` i `action_shoot_zoomed` są `shoot_hit_scan`, a profil strzału ma `fire_mode="semi_auto"` (okolice linii 935/940). W logu oba tryby zostały rzeczywiście rozpoznane jako hitscan (7160–7161, 17472–17473).

Wymagany jest **stabilny hard target lock dla automatycznego semi-auto/single-shot**, odrębny od pełnego auto i zwykłego krótkiego prowadzenia kamery:
- Zachowaj wybrany prawidłowy cel i poprawny, dostępny punkt w trakcie przygotowania pojedynczego strzału aż do rzeczywistego natywnego momentu oddania strzału. Nie zmieniaj celu lub regionu z powodu minimalnej różnicy punktacji w trakcie tej transakcji.
- Nie oddawaj syntetycznego strzału tylko dlatego, że cel został wybrany lub kamera rozpoczęła korektę. Sprawdź aktualne wyrównanie, prawidłową natywną gotowość, widoczność/pierwszy kontakt i rzeczywisty tryb.
- Po strzale obsłuż natywną kadencję, release, kolejne uzasadnione nabycie celu; nie udawaj full-auto ani nie przyspieszaj natywnej szybkostrzelności. Dla broni pociskowych/ładowanych zachowaj ich odrębne semantyki, nie traktuj ich jak kuszy hitscan.
- Prawdziwe ręczne sterowanie, zmiana broni, utrata wiarygodnego celu, przeszkoda, stan obronny, śmierć celu i pilne aktualne zagrożenie są warunkami zwolnienia lub ponownej oceny locka. Nie twórz blokady kamery sprzecznej z decyzją gracza.
- Nie zmieniaj natywnego spread, obrażeń, generowania trafień, amunicji ani serwera; nie deklaruj gwarantowanego trafienia. Celem jest eliminacja chybień spowodowanych przez własny automat i utratę stabilności przed strzałem.

Log: `SMARTTRIGGER49` pierwsza misja 280 starts/279 shot_observed, ostatnia 281/281; `SMARTAUTO146` zero native_counter_shots; `SMARTWEAPON62` zero checks, `SMARTWEAPON63` 15457 i 15323 checks (inne ścieżki). Zweryfikuj, która jest aktualnym wykonawczym routerem, a która pozostaje legacy/diagnostyczna. Sam status `native_router=unavailable` z exit nie dowodzi, że router był niedostępny podczas misji (może wynikać z braku żywego profilu po wyjściu). Nie licz `SMARTAIM RAY miss` jako chybionych strzałów. 207 i 151 switches to zmiany celu, nie automatycznie błędne zmiany w trakcie pojedynczego strzału. `SMARTAIM GUIDE` starts/arrivals 1730/398 i 1414/275 nie są statystyką skutecznych pocisków. W ostatniej misji występuje odczyt acquisition_fov=1.6 i na exit 18; sprawdź, czy przyczyną jest zmiana ustawień/trybu/kontekstu. Nie nadpisuj wyborów użytkownika.

### 6.3. Pliki odpowiedzialne

`SmartAiming/`: `SmartAimingTargetSelection.lua`, `SmartAimingTargetEvaluation.lua`, `SmartAimingTargetUtility.lua`, `SmartAimPriority.lua`, `SmartAimingTrackingAndFire.lua`, `SmartAimingTrackingController.lua`, `SmartAimingShotContext.lua`, `SmartAimingTriggerAndLedger.lua`, `SmartAimingNativeInput.lua`, `SmartAimingFireGate.lua`, `SmartAimingWeaponAndVisibility.lua`, `SmartAimingNativeTelemetry.lua`, `SmartAimingSpread.lua`, `SmartAimingSpreadAdapter.lua`, `SmartFireCycle.lua`, `SmartTriggerRouter.lua`, `SmartTriggerProfile.lua`, `SmartWeaponProfiles.lua`, `SmartWeaponAdmission.lua`, `SemiAutoHold.lua`, `ResponsiveTrigger.lua`, `SmartAimEconomy.lua`, `SmartAimingMeleeAssist.lua`, `SmartAimingMeleeSweep.lua`, `SmartAimingMeleeTrigger.lua`, `SmartAimingWeaponSwitch.lua` (bez dodawania nowej wymuszonej zmiany broni).

Core: `SmartCombatNativeShotHooks.lua`, `SmartCombatShotCalibration.lua`, `SmartCombatHitProbability.lua`, wspólny kontekst zagrożeń i arbiter. Użyj istniejącego właściciela kamery; nie uruchamiaj konkurencyjnych routerów i nie dodawaj nowego hooka na każde wejście tylko po to, aby rozwiązać konflikt.

## 7. P0-F — specjalne akcje melee: agresywne użycie i trwałość stanu

Zachowaj uzgodnione wymagania wcześniejszego MD dla wszystkich broni i wszystkich Mk. W tym logu `special=0` w SMARTMELEE WEAPON_RUNTIME_R3 oraz zerowe wybrane liczniki speciali nie pozwalają potwierdzić skutecznego wykorzystywania speciali, szczególnie nie dowodzą obsługi całego katalogu. Zbadaj rzeczywisty start, natywny stan i wykorzystanie `chainsword_2h_p2_m1` oraz wszystkie rodziny w `docs/specials142.csv`, nie tylko Mauler i Crowbar.

- Agresywnie wykorzystuj bezkosztowe i odnawialne speciale, gdy dają rzeczywistą przewagę. To samo dotyczy odnawialnych ładunków i regeneracji z talentów.
- Domyślna decyzja po aktywowaniu: pozostaw aktywny, jeżeli gra pozwala i nie generuje to nieuzasadnionej straty zasobu.
- Chwilowa utrata przeciwnika, zmiana celu, combo, planu, blok, unik i krótkotrwałe wahanie punktacji NIE są powodem dezaktywacji.
- Nie ponawiaj toggle, gdy special jest już aktywny lub jest w toku natywna aktywacja. Unikaj oscylacji ON/OFF/ON. Dezaktywacja tylko przy konkretnej, istotnej, utrzymującej się korzyści, naturalnym koszcie/konsekwencji lub wymaganiu natywnej mechaniki; zachowaj ręczną kontrolę.
- Rozróżniaj aktywację jednorazową, przełączane tryby, efekty czasowe, charge, hold, koszt zasobu i naturalne zużycie. Nie utrzymuj bezsensownie krótkiego kosztownego efektu ani nie zakładaj, że aktywacja zawsze jest toggle.
- Po naturalnym zużyciu rozważ kolejną legalną aktywację; nie pozostawiaj broni nieaktywnej przez cały kontakt w wyniku jednego dawnego veto.
- Integruj z natywnym grafem combo oraz realnym oknem ataku. Nie przenoś prostego rozwiązania Crowbar na wszystkie rodziny.

Pliki `SmartMeleeSpecialInputTransactions.lua`, `SmartMeleeSpecialLifecycle.lua`, `SmartMeleeSpecialPostState.lua`, `SmartMeleeSpecialResourcePolicy.lua`, `SmartMeleeSpecialSemantics.lua`, `SmartMeleeActivationPolicy.lua`, `SmartMeleePolicy.lua`, `SmartMeleeArcModeEconomy.lua`, `SmartMeleeWeaponExceptions.lua`, `SmartMeleePowerSwordCharge.lua`, `SmartMeleePowerSwordCombo.lua`, `SmartMeleeNativeActionGraph.lua`, `SmartMeleeNativeChainRouting.lua`, `SmartMeleeAttackExecutor.lua`, `SmartMeleeCombatPlanner.lua`, `SmartMeleeRangedUtility.lua` — w zależności od konkretnego native route.

## 8. P0-G — mikroprzycięcia, SmartRecoil i stabilność klatek

Cała sesja ma 379 raportów stall głównego wątku, 254 renderera i 112 par Panic started/resolved. Liczby obejmują ładowanie, focus i zamykanie. W dwóch głównych misjach łącznie 147 głównych stall, 82 >=500 ms oraz 100 Panic started. Nie sumuj czasu main i renderer jako osobnych przestojów: często opisują to samo zatrzymanie.

Rozkład końcowych ramek stosu głównego wątku:
- Pierwsza misja: 35 `RI::wait_for_fence`, 8 `Lua->update`, 2 `Application::update`, 2 `full gc`, 1 `Window::update`; max 826 ms.
- Ostatnia misja: 75 `RI::wait_for_fence`, 15 `Lua->update`, 4 `Application::update`, 5 `Window::update`; max 3233 ms (Window::update, okolice focus change). Poważne renderer/fence również w trakcie aktywnej rozgrywki, np. 07:27:27 około 650 ms, 07:59:47 około 600 ms. Nie przypisuj ich automatycznie Lua ani jednemu modowi.
- `Panic started` mówi o otrzymaniu pakietu ze stanu przyszłego po dużym stall lub braku fixed frames. Sprawdź kolejność czasów, wiek snapshotów, deadline, resimulation, poprawny reset po długiej klatce. Nie nakazuj emisji na podstawie nieaktualnego TTI i nie wznawiaj wygasłej transakcji bez aktualizacji.
- SmartAiming `direct_ok` ok. 1.75 mln i 1.57 mln w długich okresach; 156413 i 109226 point rays; osobne liczniki spread i kontekstu mają różne zakresy, nie sumuj ich bez sprawdzenia. Są to obszary do rzeczywistego profilowania, NIE dowód samodzielnej przyczyny renderer stall.
- `SmartCombatPerformanceBudget.lua:179–197`: wspólne 3 ms, subcap Core 1 ms; łącznie w dwóch misjach 12104 DEADLINE_EXPIRED i 6824 SHARED_ALLOWANCE_EXHAUSTED w podsumowaniach shared scope. Sprawdź, jakie konkretne operacje rzeczywiście odrzucono i czy podstawowy sensor/akcja nie są zależne od opcjonalnego, wygasłego budgetu. Nie zwiększaj po prostu limitów i nie obniżaj jakości rozpoznawania dla pozornej poprawy wydajności.
- Log ma okresową pracę wielu modów, np. SmartPuzzleSolver (scanner często bez celu), BetterInventory Hot-path diagnostics, SmartGore unknown profiles, SmartMatchmaking snapshots, InformationOverload. Sprawdź ich wpływ pomiarami, ale nie usuwaj żadnego niezwiązanego modułu na podstawie samej liczby wpisów. Heap `lua_kb` w diagnostyce BetterInventory dotyczy procesu Lua, nie dowodzi wycieku BetterInventory.
- 141 błędów ItemPackage dla jednego identyfikatora oraz 4 dla skina, 74 ostrzeżenia Wwise prayer husk, 205 raportów SmartGore unknown_profile w tym crossbow. Udokumentuj jako oddzielne obserwacje, nie przypisuj bez dowodu automatyce walki. `BetterInventory` ma dwie hubowe informacje o braku materiałów Curio; nie znaleziono w obu długich okresach wpisu dowodzącego automatycznego zakupu/craftingu powodującego stalle. Nie myl normalnej progresji po misji z operacjami BI. Brak `[MOD][Smart...][ERROR]` nie dowodzi poprawności działania.

Wymagana naprawa dotyczy konkretnego wpływu na grę: czas krytycznych callbacków i reakcji, wielokrotne odczyty tego samego snapshotu w jednej klatce, nieograniczone powtórzenia odrzuconych działań, nadmiarowe logowanie na gorącej ścieżce, zaległe żądania i zakleszczenia budżetu. Zmiany tylko tam, gdzie pomiar/analiza wykaże rzeczywistą przyczynę. Zachowaj świeżość, wszystkie potrzebne sygnały i pełną funkcjonalność. Nie wyłączaj czujników, żeby zniknęły liczniki; nie rób ogólnej optymalizacji kodu.

SmartRecoil w dostarczonym ZIP jest binarnie zgodny z pierwotną OFF142 (8/8 plików). Sprawdź `SmartRecoilRanged.lua`, `SmartRecoilMelee.lua`, `SmartRecoilState.lua`, `SmartAimingRecoil.lua`, `SmartAimingTrackingController.lua` i natywne offsety kamery. SmartRecoil odpowiada za wizualny odrzut; SmartAiming za istniejący mechanizm prowadzenia. Nie kompensuj dwukrotnie tej samej składowej. Zweryfikuj półautomatyczne strzały, serie, ADS/hip, heavy, zmianę broni, zakończenie strzału i ręczny ruch. Jeżeli nie ma konkretnego problemu, nie zmieniaj SmartRecoil. Nie modyfikuj native spread ani native recoil mechaniki strzału.

Zaprojektuj mało obciążający pomiar per owner (liczba wywołań, czas, rozkład czasu klatki p50/p95/p99, najgorsze przypadki, różne zegary, backlog i przyczyna veto). Koreluj stalle ze zdarzeniami i stanem focusu, nie udawaj pomiaru mikroprzycięć poniżej progu raportowania starego logu.

### 8.1. REV2 — InformationOverload jako istniejąca podstawa pomiarów

Użytkownik uważa liczniki InformationOverload za dobrze zbudowane. Nie pisz od zera drugiego kolektora statystyk i nie zmieniaj InformationOverload bez udowodnionej konieczności. W ZIP-ie istnieją `InformationOverload/collector_damage.lua` (m.in. party_kill 92–104, weapon_report, collect_team_damage 148–175, damage_snapshot), `smart_damage_report_adapter.lua`, `combat_timeline.lua` (hit/kill/heartbeat, oś misji), `collector_class_events.lua` i istniejące kolektory statystyk gry. `SmartCombatCore/SmartDamageEvidence.lua:80–95,152–195,229–270` integruje adapter, istniejącego właściciela `AttackReportManager`, synchroniczne `attack_added`/`attack_processed`, przekazuje dane do SmartMelee/ability/pet/SmartWeaponReports i zachowuje bounded ring. W logu widać aktywne hooki InformationOverload do `AttackReportManager`, natywnych strzałów, melee i stanów postaci (517–590), a Core raportuje IO=14863/19667, fallback=0/0. To jest rzeczywiście istniejące źródło raportów, nie hipotetyczna propozycja.

Wykorzystaj istniejące zdarzenia i metody zliczania InformationOverload jako punkt odniesienia, korelując je z istniejącymi natywnymi obserwacjami i identyfikatorem legalnej akcji automatu. Nie przypisuj wszystkich obrażeń do auto. W szczególności `SmartDamageEvidence.lua:154–167` obecnie przypisuje melee tylko po exact match przez `_sms.record_melee_report`, co w tej sesji daje 0/525, mimo 21 zarejestrowanych auto native starts. Sprawdź dlaczego korelacja nie działa (w tym client vs host reports, scope/epoch, `ActionSweep` obserwacje, exact-contact wrappers oraz lifecycle rekordu). Rozdziel naprawę korelacji od naprawy samego wykonania. Brak dokładnej korelacji ma obniżać pewność statystyki, nie zabraniać działania, gdy natywna akcja jest dostępna. Zachowaj `UNKNOWN`, jeśli nie można uczciwie potwierdzić sprawstwa.

W raporcie per aktywny odcinek misji, z rzeczywistym czasem, rozróżnij jeśli źródła to obsługują:
- Ranged: faktyczne native shots, potwierdzone trafienia, liczba pocisków/akcji wg rodziny, słabe punkty, zabójstwa, obrażenia użyteczne, chybienia tylko gdy możliwe do wiarygodnego zidentyfikowania. Nie dziel liczby wszystkich raycast misses przez strzały ani liczby trafień wielu pelletów przez pojedyncze strzały.
- Melee: rzeczywiste starty i zakończenia, trafienia, kontakt, liczba przeciwników, obrażenia i eliminacje, auto/manual/unknown; porównuj zachowanie różnych Mk, nie tylko liczbę planów.
- Defense: incydenty `mutant_charged`, `netted`, `pounced`, Poxburster z potwierdzonym zdarzeniem, powalenia, śmierci; próby, rozpoczęcia, faktycznie zablokowane ciosy, pchnięcia i kontrataki oraz znane/nieznane uniknięcie skutku; ubytek życia i toughness mierz odpowiednim źródłem, nie prostą sumą wszystkich incoming report.
- F/G: gotowość, rzeczywiste wykonanie, zużycie i efekt, niewykonane korzystne okazje i prawdziwy powód, bez utożsamiania każdego skanu gotowości z odrębną okazją.
- Kontekst: prawdziwe fizyczne vs syntetyczne wejścia, focus, aktywny gameplay, manual takeover, działający profil i build każdego modułu, istotne stalle i powrót z nich. Pozwala to odróżnić test bez klawiatury/myszy od zwykłej gry i okresu bez focusu.

Weryfikuj liczniki na podstawie natywnych zdarzeń i zgodności z InformationOverload dla ich właściwego zakresu. Nie duplikuj hooków, nie zwiększaj kosztu gorącej ścieżki poprzez logowanie każdego odczytu, nie zmieniaj kodu innych modów na zapas. Jeżeli InformationOverload nie posiada szczegółowego licznika, wykorzystaj istniejącego Smart ownera do minimalnego uzupełnienia dowodu; nie udawaj, że brak informacji jest zerem. Raport ma wykazać jakość gry, a nie ją zastępować.

## 9. P1 — Horde Awareness dopiero po przywróceniu podstawowej walki

Nie usuwaj wcześniej uzgodnionej funkcjonalności, lecz odłóż jej rozszerzanie do chwili, gdy podstawowe problemy P0 zostaną poprawione i potwierdzone w zakresie dostępnym offline, a użytkownik będzie mógł wykonać kontrolę live. Horda nie może dodać kolejnej warstwy veto do już nieskutecznych F/G i melee.

Analizuj natywne Pre-Stinger, Horde Pacing, rzeczywiście dostępne klientowi zdarzenia (w tym właściwie potwierdzone natywne zdarzenie wywołujące ostrzeżenie Wwise; nie mikrofon, nie analiza dźwięku). W `SmartCombatCore` udostępnij wspólny lekki kontekst: zapowiedź, zbliżanie, potwierdzona obecność, koniec/wygaśnięcie. Nie czytaj niedostępnego planu serwera ani nie zakładaj stałego czasu przybycia. `SmartMeleeThreatContext.lua:426` obecnie `incoming_horde` oznacza bieżące zagrożenie melee, nie natywną zapowiedź przyszłej hordy.

Trwałe zasady:
- `CURRENT_THREAT_FIRST`: aktualne zagrożenie i rzeczywista korzystna okazja ważniejsze od przyszłości.
- `AGGRESSIVE_RENEWABLE_USAGE`: agresywne odnawialne F/G, zachowanie uzgodnionej rezerwy tylko tam, gdzie ma sens; żadnego globalnego oszczędzania.
- `AGGRESSIVE_MELEE_SPECIAL_USAGE`, `SPECIAL_STATE_PERSISTENCE`, `NO_SPECIAL_OSCILLATION`, `JUSTIFIED_SPECIAL_DEACTIVATION`: agresywne, trwałe i świadome speciale.
- `HORDE_CONTEXT_ONLY`: zapowiedź jedynie pomocniczym kontekstem, nie blokadą. Wpływa na decyzję przy porównywalnych korzyściach albo bezkosztowe przygotowanie, nie ma pierwszeństwa przed realnym zagrożeniem.
- `EMERGENCY_OVERRIDE`: nie odkładaj ratującego/korzystnego F/G, bo za chwilę może nadejść horda.
- `NO_RESOURCE_WASTE`, `NO_PREMATURE_ACTIVATION`: unikaj marnowania regeneracji, kosztownych zasobów i krótkotrwałego efektu bez odpowiedniego celu.
- `NO_COMBAT_INTERRUPTION`, `NATIVE_EVENT_CONFIDENCE`: nie przerywaj skutecznych akcji bez powodu, opieraj decyzje na wiarygodnych danych gry.

Właściciele: SmartCombatCore dostarcza kontekst; SmartMelee, SmartAbilities, SmartPetCommander, SmartAiming, SmartDefense korzystają wyłącznie w odpowiednim zakresie. SmartRecoil nie reaguje na zapowiedź hordy. Nie dodawaj nowej polityki sterowania ruchem ani konkurencyjnego ownera. Przykład: jeśli teraz gracz jest otoczony, użyj odpowiedniego odnawialnego F/G teraz; jeśli brak zagrożenia, nie uruchamiaj krótkiego buffu tylko z powodu zapowiedzi; jeśli special można bezkosztowo utrzymać do użycia, przygotowanie jest dopuszczalne.

## 10. P0 — kryteria naprawy i kontrola regresji

Nie uznawaj modułu za ukończony na podstawie liczby zmian, testów syntetycznych, generowania katalogów lub braku błędów Lua. Najpierw wykonaj analizę źródeł i konkretne poprawki w aktywnej ścieżce wykonawczej. Użyj wyłącznie dozwolonych przez projekt kontroli offline; nie wykonuj samodzielnie operacji na koncie, nie uruchamiaj sesji online ani nie deklaruj wykonania testu live, którego nie było. Odtwórz konkretne zdarzenia z logu w zakresie możliwym lokalnie, zachowując oddzielnie dowody statyczne, testowe i live.

Minimalna macierz scenariuszy do naprawy/zweryfikowania:
1. Jeden zwykły przeciwnik w zasięgu melee, z automatyką włączoną, bez fizycznego LMB; kolejne legalne ataki są rzeczywiście wykonywane.
2. Przeciwnik niemal w kontakcie z bryłą postaci, z przodu i z boku, kąt/dystans zdegenerowany: brak trwałego odrzucenia; natywnie osiągalny atak i poprawny obrót.
3. Kilku przeciwników/horda, chainsword_2h_p2_m1 i inne rodziny: sprawne combo, brak bezczynności, zachowanie speciali i zdrowego balansu obrony.
4. Długi heavy podczas chwilowej utraty/zamiany celu: brak nieuzasadnionego block reset; jeśli bezpośrednie niebezpieczeństwo wymaga reakcji, poprawny natywny handoff.
5. Semi-auto kusza hip i ADS, single-shot, broń pełnoautomatyczna, ładowana i pociskowa: poprawny właściwy tryb, stabilność do momentu strzału, natywna kadencja, ręczne sterowanie, rzeczywista widoczność i weryfikacja skutku.
6. Odległy cel i bliski rzeczywisty atak przy broni dystansowej: brak ignorowania bliskiej presji, brak wymuszonej niedozwolonej zmiany broni.
7. Sprinujący użytkownik atakowany od tyłu: żadnego bezużytecznego przerywania sprintu przez syntetyczny blok/reload/atak; legalna reakcja na rzeczywiste pilne zagrożenie i natychmiastowe zwolnienie syntetycznego stanu.
8. Mutant/Trapper, także niepełne dane o target_me, nadal trwające zagrożenie mimo rozpoczętego dodge: decyzja oparta na aktualnym natywnym stanie, nie fałszywy sukces lub spam.
9. Siostra z Whip/Syringe, osobno Whip w korzystnej walce i Syringe przy legalnej okazji ratowania/wsparcia. Obie konfiguracje F/G, realne saldo Faith, talenty, legalne native start i settlement, prawidłowy powrót. Powtórz pozostałe Dauntless abilities i sprawdź regresję innych klas.
10. Special aktywny, krótka utrata celu, zmiana planu, blok/unik: nie wyłączaj; legalna i uzasadniona zmiana trybu nadal działa, żadnej oscylacji.
11. Focus off/on, śmierć/podniesienie/respawn, zmiana misji, zmiana slotu i długi stall: poprawny reset stanu, brak wygasłych żądań, brak zakleszczenia właścicieli.
12. Wysoka presja przy niskiej wydajności: najważniejsze aktualne decyzje nadal docierają do legalnego wykonania; opcjonalne obliczenia i raporty nie powodują głodzenia.
13. Po P0: Horde Awareness z rzeczywistą pilną sytuacją, sytuacją bezpieczną i mylącą/wygaśniętą zapowiedzią; żadnego blokowania przydatnych odnawialnych F/G ani niepotrzebnego wyłączania speciali.

### 10.1. REV2 — obowiązkowy odbiór autonomii i usuwania blockerów

Przed oznaczeniem P0 jako zakończonego offline zweryfikuj (statycznie oraz dozwolonymi kontrolami projektu) pełne aktywne ścieżki, nie jedynie nowe funkcje i klasyfikatory. Do przekazania użytkownikowi przygotuj wprost scenariusze kolejnego testu w grze. Podczas odbioru live z włączonymi funkcjami i aktywnym focus, bez fizycznych wejść gracza, musi być możliwe sprawne prowadzenie walki z pojedynczym przeciwnikiem i grupą/hordą w zasięgu; realne native ataki, trafienia i eliminacje, prawidłowy obrót i legalna obrona. Weryfikuj oddzielnie bardzo mały dystans, geometrie zdegenerowane, aktywny special, powrót z obrony do ofensywy, broń z przodu/boku/tyłu, strzelców przed rozpoczęciem ognia i aktywnie strzelających, bliskie zagrożenie przy karabinie/kuszy, prawidłowy semi/single-shot lock oraz manual override. Nie używaj faktycznej sesji online bez upoważnienia użytkownika ani nie deklaruj jej wykonania.

Dla Trapper/Mutant/Hound/Poxburster wymagaj usunięcia powtarzalnych możliwych do uniknięcia błędów zidentyfikowanych w logu i zgłoszeniach. Oddziel niepełną informację klienta, niemożliwą natywną reakcję i rzeczywistą awarię decyzji/wykonania. Do macierzy dopisz Poxburster: skuteczne legalne pchnięcie, dalsza reakcja na wybuch, dostępne ograniczenie szkody gdy nie istnieje w pełni bezpieczna reakcja, brak automatycznego narażania drużyny, neutralne wejścia, różne legalne warianty broni. Użytkownik chce automatu, który potrafi się obronić bez ręcznego ratowania, nie statystyk oznaczających każdą nieudaną akcję jako teoretycznie poprawną. Porównaj wyniki z bazą z pkt 1 oraz istniejącymi metrykami InformationOverload. Nie wyznaczaj sztucznego obowiązku wykonania określonej liczby uników, F/G albo obrotów. Wymagaj właściwych reakcji i obserwowalnych efektów przy odpowiednich okazjach.

Dostarcz audyt usuniętych/naprawionych blockerów i przypadków pozostałych (natywne/niezależne od automatyki). Szczególnie sprawdź, czy nie dodano nowego minimalnego dystansu, bramki 'pełna pewność wygranej', wymogu fizycznego inputu do auto, globalnego owner veto, blokady z powodu braku raportu, zbyt ścisłego target_me, oraz czy NO_SAFE_ACTION_PROVEN nie jest końcem całej decyzji przy istniejącej innej korzystnej legalnej reakcji. Nowe heurystyki nie mogą przywracać starej pasywności.

Nie ustanawiaj sztucznych wymagań „100% strzałów trafia”, „zero obrażeń w każdej misji”, „zero wszystkich stall silnika”, ani „każdy skan ready musi zakończyć się F/G”. Wymagaj natomiast usunięcia przyczyn wykazanych niepowodzeń automatu, rzeczywistych dowodów przejść i braku utrudniania ręcznej gry.

Przygotuj jednoznaczne, mało obciążające logowanie kluczowych niepowodzeń: aktualny cel i jego dostępność, powód odrzucenia bliskiego celu, owner i fizyczne vs syntetyczne wejście, request/accepted/native start/finish/contact/efekt, powód przerwania i brakujący natywny warunek, trwający sprint vs automatyczny blok, F/G i Faith, rzeczywisty powód nieużycia oraz skutek/koniec. Przy półautomatycznych strzałach odróżniaj lock, align, native shot, kontakt/obrażenie, miss jeśli dostępne z wiarygodnego źródła oraz UNKNOWN. Nie loguj wszystkiego co klatkę. Raportuj agregaty per misja i krótki flight recorder przy zdarzeniu, nie zalegający spam.

## 11. Kolejność prac, dokumentacja, commit i przekazanie

1. Na początku `validation/WORK_STATE.md` wpisz `NEXT_ACTION — P0 AUTONOMOUS COMBAT RECOVERY REV2 / LIVE REGRESSION 2026-12-17`. Wprowadź P0 jako blokujący kolejny etap projektu, nie jako dodatkowy runtime gate. Zachowaj historyczne wpisy i wcześniejsze wymagania.
2. Zapisz w `docs/COMBAT142.md` rzeczywisty stan regresji, jej udokumentowane dowody, przyczyny z kodu, nierozstrzygnięte hipotezy i powyższe trwałe zasady. Nie oznaczaj poprzednich zmian jako perfekcyjnych. Zapisz zanonimizowane odwołania do linii logu.
3. Ustal dokładne źródła i wspólną przyczynę P0-A, pracuj nad P0-B/F/G, P0-C/melee i P0-D/defense/sprint oraz P0-E/aim równolegle logicznie w istniejących właścicielach, tak aby poprawka jednego modułu nie psuła drugiego. Uwzględnij P0-F/speciale i P0-G/stalle/recoil. Nie kończ na samym raporcie i nie zmieniaj wyłącznie logowania.
4. Przy każdym obszarze udokumentuj konkretne zmienione pliki/funkcje, przyczynę, oczekiwane zachowanie, obserwowalną drogę natywnego wykonania i ograniczenia dowodu. Jeśli część jest już poprawna, pozostaw ją bez zmian.
5. Po wykonaniu P0 przygotuj kompletną paczkę instalacyjną w tej samej strukturze, nowy jednoznaczny identyfikator checkpointu dla wszystkich modułów Smart i aktualny `OFFLINE142_INSTALLATION_MANIFEST_SHA256.txt` lub jego następcę. Nie opieraj identyfikacji wersji wyłącznie na BetterInventory. Zachowaj wszystkie 111 plików BetterInventory binarnie zgodne z OFF142 (potwierdzono zgodność dostępnego ZIP-a). Nie dodawaj surowego logu, kluczy, tokenów, identyfikatorów konta ani plików środowiskowych do repo. Nie zmieniaj `main`. Commituj spójne rzeczywiste poprawki na `offline-142`; nie twórz merge/PR bez polecenia.
6. Daj użytkownikowi możliwość rzeczywistej weryfikacji nowej paczki w grze i kolejnego pełnego logu. Oznacz `P0_IMPLEMENTED_OFFLINE` / `LIVE_ACCEPTANCE_PENDING` tylko gdy jest to zgodne z faktycznym stanem. Nie przechodź do nowych, szerokich etapów P1/pozostałych batchy na podstawie samej dokumentacji lub katalogu. Nie czekaj na osobną zgodę na każdą oczywistą poprawkę P0; wykonaj całe zlecenie naprawcze. Użytkownik potwierdzi zachowanie live.
7. Po potwierdzeniu stabilnej podstawowej walki: dokończ pozostałe mechaniki/talenty wszystkich abilities Siostry oraz Horde Awareness zgodnie z pkt 9, a następnie realizuj pozostałe zaplanowane paczki aż do ukończenia projektu.
8. Wznowienie kolejki opieraj na `AGENTS.md`, `validation/WORK_STATE.md`, `validation/requirements_b18/IMPLEMENTATION_BATCHES.json`, `IMPLEMENTATION_WORK_QUEUE.json`, `IMPLEMENTATION_STATE.json`, `IMPLEMENTATION_GUIDE.md`, `MASTER_REQUIREMENTS.md`, `REQUIREMENTS_50.json`, `units/` i właściwej kolejności zależności. W poprzednim stanie odnotowano 29/60 paczek i 31/63 jednostek pracy; nie zwiększaj liczników bez faktycznego ukończenia. Nie usuwaj wcześniejszych wymagań i nie implementuj ponownie działających elementów. `DEV_27` oraz wszystkie niepotwierdzone trasy zachowują rzeczywisty status.

**Końcowe polecenie:** zrealizuj konkretne poprawki funkcjonalne całego P0 REV2. Najpierw przywróć rzeczywistą samodzielność systemu walki, skuteczne melee i F/G, reakcje na disablery i Poxburstera, legalne działania ograniczające szkody, obrót, wybór strzelców i stabilne strzały, sprint i współpracę modułów. Usuń błędne sztuczne blockery, a nie natywne ograniczenia lub uprawnienia. Wykorzystaj InformationOverload i istniejący bridge do rzeczywistej oceny wyników. Nie dodawaj kolejnych „inteligentnych” ograniczeń do automatu, który obecnie nie potrafi wykonać podstawowych akcji. Nie chodzi o optymalizację kodu. Nie zadowalaj się poprawnym wynikiem testu syntetycznego. Użytkownik ma otrzymać realnie lepiej działającą rozgrywkę, a nie jedynie nowe raporty i katalogi.

**BetterInventory pozostaje bez zmian.** Obowiązują w nim nadal poprzednie zasady GodRoll, Curio, Mastery, rezerw i bezpieczeństwa. W szczególności nie ulepszaj zwykłych Curio i nie zmieniaj sposobu ich pozbywania się po otrzymaniu GodRoll.
