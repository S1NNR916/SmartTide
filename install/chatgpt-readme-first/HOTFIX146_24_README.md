# HOTFIX146_24 — bliskie 360° + tarcza / słaby punkt

Wydanie oparte na pełnym HOTFIX146_23 z Information Overload PL.

- SmartMelee: wykrywa wroga za plecami/bokiem, w zasięgu aktualnie trzymanej broni melee; bez przełączania broni. Obraca kamerę legalnie, a atak wciąż wymaga natywnego ActionHandler, rzeczywistego zamachu i zasięgu.
- SmartAiming: przy trafieniu promieniem w tarczę nie zatrzymuje wyboru celu, jeśli drugi niezależny natywny promień potwierdza odsłoniętą głowę. Dotyczy frontu i 360° do 4 m. Nie strzela przez tarczę ani osłony.
- Information Overload 1.1.0 locale_pl: wszystkie 148 plików zachowane bez zmian. `vt2_scoreboard` pozostaje usunięty.
- Pozostałe mody, ustawienia użytkownika i kolejność 50 modów niezmienione. Brak kopii poprzednich instalatorów i rollbacków.

**Status: PRELIVE**. Testy źródłowego kodu Lua offline potwierdzają wybór celu, zmianę orientacji i natywne bramki trafienia. Rzeczywiste sukcesy uderzeń/strzałów w kliencie gry pozostają UNKNOWN do nowej sesji LIVE.
