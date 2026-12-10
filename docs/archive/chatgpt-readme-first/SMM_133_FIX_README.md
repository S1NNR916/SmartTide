# Smart Family NEXT68.1 R9 SMM 1.3.3 FIX

1. Zamknij grę. Zachowaj kopię katalogu mods i ustawień DMF (user_settings.config).
2. Przenieś stary folder mods/SmartMatchmakingDiagnostic poza katalog mods, do kopii zapasowej. Nie usuwaj danych użytkownika. Nie utrzymuj dwóch wpisów load order.
3. Rozpakuj pełny instalator, skopiuj jego mods do aktywnego katalogu gry, nadpisując zgodne pliki, w tym mod_load_order.txt. Nie twórz mods/mods.
4. Przy pierwszym uruchomieniu migracja kopiuje tylko brakujące ustawienia SMM i zachowuje stan wyłączenia starego moda na czystej przestrzeni nowej nazwy. Istniejące nowe ustawienia mają pierwszeństwo.
5. Zweryfikuj marker R9_SMM_133_FIX_B1, source_sha256=8444e5823f876c1c726b7fa3b22b329af26d2707a58b6a70eb1bc0ccd7a506b0. Zobacz LIVE_TEST_PLAN.md w SmartFamily_NEXT68.1_R9_SMM_133_FIX_VALIDATION.zip.
6. Wycofanie: po zamknięciu gry przywróć kopię mods i (jeśli potrzebne) ustawień. Nie resetuj modeli.

PARTIAL - brak testu LIVE nowego kodu. Nie zmieniano natywnych plików gry.
