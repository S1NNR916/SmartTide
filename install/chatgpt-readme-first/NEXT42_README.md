# NEXT42 — PARTIAL / LIVE_UNVERIFIED

Kandydat offline na bazie NEXT41. Nie jest zatwierdzonym pełnym wydaniem. Zmiany w BetterInventory, SmartPuzzleSolver, SmartMortis, SmartPetCommander i PenanceAdvisor. Weryfikacja i ograniczenia w osobnym SmartFamily_NEXT42_CLEAN_VALIDATION.zip.

**BetterInventory**: brak journalu / brak tożsamości / nieprawidłowy journal blokuje automatyczne operacje zapisu. Brak dowodu odróżniającego pierwszy start od utraty journalu. Nie resetować journalu. Komenda `bi42_journal_status` pokazuje stan (read-only); potrzebny wiarygodny zapis account/save i istniejący journal lub potwierdzona historia z SaveManager. Odczyt DMF nie dowodzi trwałego zapisu na dysk.

**Puzzle / Servo**: niepotwierdzone intencje pozostają w kwarantannie po zmianie opcji i ponownym wejściu w ten sam obiekt. W przypadku niejednoznaczności manual fallback; nie gwarantuje samoczynnego odzyskania automatyzacji. Bez zmian natywnych RPC.

Nie uruchamiano gry, nie wykonywano operacji na rzeczywistym koncie. SmartMelee, SmartDefense, SmartAiming i pozostałe niezmienione moduły nie mają nowej pełnej regresji. Brak dawnej CLEAN_VALIDATION oraz oryginalnego Excela Mortis. Nie zaleca się traktowania tego kandydata jako gotowego wdrożenia produkcyjnego.
