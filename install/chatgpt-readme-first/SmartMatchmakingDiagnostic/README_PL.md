# SmartMatchmakingDiagnostic 1.2.0 • NEXT68.1 R4

Mod działa z dotychczasowym DMF. W pełnej paczce znajduje się już w kolejności ładowania. W hubie wpisz `/smm_diag status`. Możesz rozpocząć nowy zapis poleceniem `/smm_diag start`. Polecenia `snapshot` i `stop` wykonują lokalną migawkę i kończą zapis.

## Dołączenie do końcówki misji

Zwykły Quickplay przyjmuje `challenge`, `resistance`, `auric` i `category`. Serwer przydziela sesję. Hot join korzysta z konkretnej sesji wskazanej już przez grę. W źródle Darktide 1.13.4 brak klientowego kryterium, które kierowałoby Quickplay do finału. Niektóre cele, np. kontrola laboratorium w cm_raid, mają ustawienie `turn_off_backfill`.

W zwykłej misji kooperacyjnej po pierwszej zsynchronizowanej migawce możesz zobaczyć komunikat **„W chwili synchronizacji aktywny jest główny cel finałowy.”** Potwierdza go aktywny cel główny oznaczony przez grę jako `end_event`. W logu pojawia się `ENTRY_OBJECTIVES|main_end_event=OBSERVED`. Brak potwierdzenia daje `UNKNOWN`. Cel poboczny, środek wydarzenia, zegar oraz procent przebytej trasy nie uruchamiają komunikatu. Oznaczenia wydarzeń w Ekspedycji mogą dotyczyć pojedynczej lokacji.

## Jak czytać pojedynczą próbę

- Grupuj rekordy od ATTEMPT_BEGIN do ATTEMPT_END w obrębie jednej sesji logowania. Zachowaj kolejność seq. Po ponownym załadowaniu moda sekwencja może zacząć się od początku.
- SESSION_ASSIGNED powstaje jednokrotnie przy obserwacji prawidłowego przydziału na natywnej ścieżce. SCHEMA rozdziela fazę lokalnej gry i assignment_observation. NOT_OBSERVED oznacza, że rejestrator dotąd nie widział przydziału. Późne uruchomienie diagnostyki może pominąć wcześniejsze zdarzenia.
- CLOCK_SYNC dotyczy czasu symulacji. GAMEPLAY_ENTER rozpoczyna lokalny pomiar. SNAPSHOT ENTER i SYNC zależą od kolejności wejścia i synchronizacji. Pierwsza migawka okresowa po 5 s, następne domyślnie co 15 s. Kolejne OBJECTIVE opisują bieżące cele. GAMEPLAY_EXIT i ROUND_SCORE opisują opuszczenie gry i ekran wyniku.
- W duo PARTY_VOTE wskazuje inicjatora głosowania. PARTY_ROSTER porównuje składy, a SNAPSHOT po wejściu porównuje pierwotnych towarzyszy z listą lokalnych graczy. Porównanie wymaga identyfikacji lokalnego gracza i kompletnej listy identyfikatorów. Tożsamości służą wyłącznie do chwilowego porównania.
- Menu poprzednich graczy korzysta z zapisanej obecności. Szacowane wolne miejsca i natywne Dołącz dotyczą tej obserwacji. Przy zwykłym udanym dołączeniu nowa grupa może zastąpić dotychczasową. Sprawdzenie przycisku nie wymaga klikania.
- Maksymalnie 3000 rekordów na zapis i 400 zwykłych rekordów na próbę. Liczniki narastające porównuj różnicą w obrębie próby.

## Odczyt istniejącego logu

W PowerShellu otwórz katalog zawierający ten plik i uruchom poniższe polecenie. Wynik trafia na standardowe wyjście. Ekstraktor obsługuje wersje 1.0.0, 1.1.0, 1.1.1 i 1.2.0.

```powershell
powershell.exe -NoProfile -File .\Extract-SmartMatchmakingDiagnostic.ps1 -Latest 1
```

Dla konkretnego pliku użyj parametru `-LogPath "C:\Logs\console-session.log"`. Znacznik wersji paczki odczytaj z wiersza `NEXT68.1_SOURCE_ID` w oryginalnym logu. Walidacja LIVE tego wydania wymaga rzeczywistej sesji.
