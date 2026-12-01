> Archiwalna architektura 146_17. Wydanie produkcyjne: HOTFIX146_21.

# HOTFIX146_17 — właściciele decyzji

Jeden globalny arbiter `SmartCombatInputArbitration` pozostaje w SmartCombatCore. SmartMelee analizuje istniejący Core-cache 360 i przekazuje pilne zagrożenie SmartDefense bez tworzenia niezależnego skanera lub drugiego arbitra. SmartAiming pozostaje niezależnym właścicielem własnych zapisanych presetów; SmartMelee ma własne prefiksy ustawień i pamięć Custom. F/G używa starych natywnych bramek. Sam REQUEST nie oznacza NATIVE START.

## SmartAbilities native G chain guard
Policy.begin/step remains the single transaction. Native graph and clock checks are pure helpers in SmartAbilitiesPenanceBallistics; the single SmartCombatCore arbiter remains the only input owner. Physical mouse/camera actions still preempt the transaction.

## SmartMelee po bloku

Core zachowuje krótkie okno po natywnie zaobserwowanym starcie automatycznego bloku. SmartAiming odczytuje aktualną broń i skan Core, a istniejący hook orientacji może stopniowo wykonać obrót. Po potwierdzeniu aktualnej powierzchni i zasięgu istniejący trigger 23 nadal sprawdza wejście i geometrię natywnego ciosu bezpośrednio przed zatwierdzeniem.
