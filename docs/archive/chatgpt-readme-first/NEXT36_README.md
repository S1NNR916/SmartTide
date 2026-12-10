# NEXT36 - kandydat PARTIAL / LIVE_UNVERIFIED

Pełna kopia produkcyjnej bazy NEXT35 z poprawkami wielu modułów. Szczegółowy zakres i regresja w oddzielnej walidacji. Nie jest to zatwierdzone wydanie FULL PRO. Zachowano pozostałe moduły i zasady ekonomii. Nie uruchamiano gry ani rzeczywistych operacji konta.

Przed wdrożeniem zamknij grę; zachowaj pełną kopię obecnych plików gry, ustawień DMF i zapisu. Instaluj zgodnie z INSTALL.md; nie usuwaj dzienników transakcji i nie wymuszaj ponownego POST. Do powrotu użyj oryginalnego NEXT35, nie nakładaj wybranych starych modułów na nowe. Uwaga: zapisane migracje pozostają stanem konta; nie cofaj ich plikiem moda. Najpierw testuj na kopii lokalnej i sprawdź raport walidacji. Nie resetuj ręcznie H40 ani SmartPokuty. Release gate PARTIAL: szczegółowe wyniki LuaJIT w walidacji; LIVE niepotwierdzone.

Znacznik NEXT36_SOURCE_ID; zachowano wcześniejszą telemetrię, zachowano FPS35_STALL. Zachowano historyczne liczniki. Sam znacznik startup jest identyfikatorem pakietu, nie niezależną walidacją wszystkich plików na dysku; sprawdź manifest.
