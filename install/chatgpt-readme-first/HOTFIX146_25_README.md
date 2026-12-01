# HOTFIX146_25 — SmartMelee: wcześniejsze 360° i właściwy priorytet

Zbudowano wyłącznie na pełnym HOTFIX146_24 z Information Overload 1.1.0 PL.

**Nowe wykrywanie:** przy obecnie trzymanej broni melee w Rage/Semi Rage z aktywnym automatycznym SmartMelee czujnik widzi o 0,45–0,80 m dalej niż natywny maksymalny zasięg zamachu. Przykład: native reach = 3,50 m, wstępne wykrycie = 4,20 m. Zasięg ataku **nie został zwiększony**.

**Priorytety:** (1) przeciwnicy w natywnym zasięgu bieżącej broni, (2) dopiero gdy takich dostępnych celów brak — wrogowie w rozszerzonej strefie wczesnego wykrycia. W danej grupie najpierw świeżo potwierdzony agresor, niebezpieczny unieruchamiający, potem koszt dystansu/kąta i wyspecjalizowani przeciwnicy; zachowany krótki lock-hysteresis.

**Bezpieczeństwo:** sensor nie uruchamia ataku ani nie przełącza broni. Przed natywnym LMB nadal wymagane są rzeczywiste ActionHandler, LOS i kolizja zamachu. Trwa priorytet ręcznego wejścia, SmartDefense i aktywnych F/G. Scanning: 64 tanie kandydatury i najwyżej 16 natywnych kontroli promieni na update, fairness w zatłoczonym otoczeniu.

**Pozostałe mody i Information Overload PL bez zmian.** Wszystkie 50 modów nadal w tej samej kolejności. Brak `vt2_scoreboard`, kopii rollback i innych instalatorów ZIP.

**Status PRELIVE:** testy uruchamiają produkcyjny kod Lua z kontrolowanymi natywnymi interfejsami. Nie wykonano Darktide LIVE, więc rzeczywista szybkość obrotu i trafienia pozostają do potwierdzenia w grze.
