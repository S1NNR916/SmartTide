# HOTFIX146_27 - wartościowy atak, bez sztucznego locka i agresywnych obrotów

Wydanie oparte **wyłącznie** na `HOTFIX146_26_MELEE_TARGET_LOCK_SWEEP_BUDGET_IO_PL_FULL_INSTALL.zip` z zachowaniem pełnego Information Overload 1.1.0 PL.

## Rzeczywista polityka walki

- Wybór celu **bez** timerów `0.20 s`, `0.55 s`, dwell i starego celu tylko dlatego, że był poprzedni. Aktualny plan natywnego ActionHandler na wroga w zasięgu **wybranego zamachu** wygrywa z luźnym wyborem z sensora.
- Priorytet obrony jest odrębny: tylko świeże `committed=true,target_me=true` może spowodować szybki duży obrót za plecy; etykieta `special/elite/disabler` bez tego nie wystarcza.
- Zwykły atak: cele w rzeczywistym zasięgu broni i w sensownym kącie do 100°; preferuj natywny plan, bliskość oraz mały koszt korekty. Zwykły obrót ograniczony do 210°/s. Poza zasięgiem melee można co najwyżej wstępnie korygować do 25° i z prędkością do 120°/s; nie wolno atakować ani gwałtownie śledzić odległych wrogów.
- Ruch myszy w dowolnym kierunku na bieżącej klatce oddaje sterowanie użytkownikowi; nie ma dodatkowej czasowej blokady myszy. Precyzyjne melee w natywnym FOV ograniczono do 240°/s.
- Zatrzymano dodatkowe obracanie kamery przez crowd-sweep, gdy Core ma już plan ataku na rzeczywisty cel. Nie zmieniono mechaniki natywnego sweep, InputService, rzeczywistego zasięgu broni ani uzbrojenia.
- SmartMelee **nie przełącza broni**. Informacja o wykryciu wroga nie jest dowodem wejścia natywnego ciosu ani obrażeń.

## Kontrola w grze

W logu szukaj `HOTFIX146_27 MELEE`, `SMARTMELEE14627 STARTUP`, `SMARTNATIVE146 release=HOTFIX146_27...`.
Komenda diagnostyczna (tylko odczyt): `/smartmelee_value14627_status`.
Zweryfikuj cel najbliższy z przodu, specjalistę z tyłu bez agresji, potwierdzony atak zza pleców i ręczne przesunięcie celownika.

## Status

`PRELIVE_CANDIDATE_WITH_EXPLICIT_OPEN_GAPS`: zestaw testów offline i składnia przeszły; test w uruchomionym Darktide nie został wykonany. Poprzedni log dotyczył 146_24, nie 146_27.
