# Smart Family NEXT25 — instalacja

Wydanie z 21 listopada 2026 r., bezpośrednio na produkcyjnym NEXT24.
Kandydat do LIVE: sprawdzany źródłowo/offline, bez deklaracji uruchomienia tej
wersji w Darktide ani potwierdzenia efektów przez serwer.

## Instalacja

1. Zamknij grę i zachowaj kopię obecnego modpacku oraz własnych ustawień.
2. Rozpakuj pełny ZIP. Zawartość katalogu
   `MODPACK_HOTFIX146_27_VALUE_BASED_MELEE_COOPERATIVE_TURN_IO_PL_FULL_INSTALL`
   skopiuj do istniejącego katalogu gry, zgodnie ze strukturą NEXT24.
   Nadpisz dostarczane pliki; nie twórz dodatkowego nadrzędnego folderu w grze.
3. Zachowaj dostarczony `mods/mod_load_order.txt`. Jest bajtowo taki sam jak NEXT24.
   Loader i binaria również są niezmienione. Walidacji nie kopiuj do instalacji.
4. Zmienione komponenty: SmartAbilities 4.7.10.51, SmartAiming 4.7.10.107,
   SmartCombatCore 4.7.10.52, SmartDefense 4.7.10.51. Inne mody zachowano bajtowo.
5. Po starcie sprawdź marker `SMART FAMILY NEXT25 — SmartAbilities` oraz marker
   SmartDefense NEXT25. Stare nazwy poleceń diagnostycznych pozostają kompatybilne.

## Zachowanie i ograniczenia

Granaty mają osobne native admission wyposażenia, aim i rzutu. Anulowanie
overhand używa rzeczywistego block_cancel; samo puszczenie LMB oznacza rzut.
Potwierdzenie native release nadal nie oznacza pocisku, kontaktu ani efektu serwera.
Awaryjny ranged Special jest wybierany wyłącznie przez Defense, a sekwencję wejść
prowadzi istniejący Core. Jeżeli własny windup utraci legalne okno light,
źródłowo dopuszczony cancel może przełączyć do rzeczywiście wyposażonej melee.
Nie ma automatycznego powrotu po tym awaryjnym cancel. Manual i pilny Dodge nadal
mogą przejąć wejścia. To zachowanie należy sprawdzić w planie LIVE.

Nie zmieniono domyślnych ustawień, planera Light/Heavy ani polityki zasobów.
Nie wszystkie rozpoznane Special/alternate modes są autonomicznie wybierane:
szczegóły PARTIAL są w osobnej walidacji. Brak LIVE nie został zastąpiony ACK klienta.

## Diagnostyka i powrót

`smartabilities_native_bridge146 on` włącza istniejące szczegóły, a `off` je
wyłącza. Domyślnie są wyłączone; bufor ma 48 wpisów. Native start, local release,
resource spent i effect są osobnymi etapami. Dokładny plan sesji znajduje się
w `NEXT25_LIVE_TEST_PLAN.md` w ZIP-ie walidacji.

Manifest `chatgpt-readme-first/MANIFEST_SHA256.txt` obejmuje każdy plik oprócz siebie.
Do odtworzenia testów użyj osobnego `run_next25.py`. Aby wrócić, przywróć pełną
kopię NEXT24; nie mieszaj pojedynczych plików Core i Defense między wydaniami.
